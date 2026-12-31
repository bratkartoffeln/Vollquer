extends RefCounted
## Distances follow the sampled routes to the shared service exit.
## Keep braking, contact boxes and visuals on the same simulation clock.
const Traffic = preload("traffic.gd")
const Horns = preload("horns.gd")
const BUS_START := Traffic.CARS+Traffic.TRUCKS
const FRAME_SIZE := (BUS_START+Traffic.BUSES)*3
const GAP := 2.2
const STEP := Traffic.Highway.STEP

class Vehicle:
	var node: Node3D
	var site
	var truck: bool
	var bus := false
	var express := false
	# All regular routes share the tail from the painted gore to the depot.
	var off_ramp := 0.0
	const SPRINT := 110.0 # World m/s, including headroom over boosted rivals.
	const DECEL := 38.0
	const RAMP_DECEL := 86.0
	const YARD := 114.0 # Distance left when braking for the depot turn.
	const PASS_SPEED := 52.0

	var stop: float
	var entry: float
	var dwell := 0.0
	const WAIT := 5.0
	# Expected section averages in m/s, including the village bends and
	# following slower lorries. These set the timetable, not speed limits.
	const APPROACH := 12.0
	const VILLAGE := 10.6
	const MOTORWAY := 16.5
	const RESERVE := 50.0
	const SIGNAL := 45.0
	var cycle := 0.0
	var slot: int
	var leader: int
	var size: Vector3
	var length: float
	var tail: float
	var start: float
	var distance: float
	var offset := 0.0
	var push := 0.0
	var speed: float
	var next_speed: float
	var remaining_at_step: float
	var blocked := 0.0
	var warned := -20.0
	var braking := false
	var flashing := false
	var honking := false
	var stopped := 0.0
	var last_distance := -INF
	var indicators := 0
	var phase := 0.0

	func start_bus(index: int, count: int) -> void:
		bus = true
		size = Traffic.BUS
		stop = site.rig.get_meta("stop")
		entry = site.rig.get_meta("entry")
		var departure := stop/APPROACH+WAIT
		var merge := departure+(entry-stop)/VILLAGE
		cycle = merge+(length-entry)/MOTORWAY
		# Start 140 m before the stop so the last bus begins midway
		# between lorries. Space services by time including the halt.
		start = stop-140
		var elapsed := start/APPROACH+index*cycle/count
		if elapsed>=merge:
			start = entry+(elapsed-merge)*MOTORWAY
		elif elapsed>=departure:
			start = stop+(elapsed-departure)*VILLAGE

	func service_time() -> float:
		if distance<stop:
			return distance/APPROACH
		var elapsed := stop/APPROACH+minf(dwell,WAIT)
		if distance<entry:
			return elapsed+(distance-stop)/VILLAGE
		return elapsed+(entry-stop)/VILLAGE+(distance-entry)/MOTORWAY

	func set_route(route) -> void:
		site = route
		tail = site.poses[-2].origin.distance_to(site.poses[-1].origin)
		length = (site.poses.size()-2)*STEP+tail

	func start_express() -> void:
		var gate: Transform3D = site.sample_pose(sample_index(length-off_ramp))
		set_route(site.passing_lane(gate.origin))
		# The outside arc is longer. Find the same cross-section again
		# on the new path for the indicator and the first braking point.
		gate.basis = gate.basis.rotated(Vector3.UP,PI)
		off_ramp = length-Traffic._crossing(site.poses,gate)*(site.poses.size()-1)*STEP
		start = 2

	# Use the replicated position and brake state on both LAN peers.
	# Short braking pulses on the approach do not count as a queue.
	func signal_lights(dt: float, time: float) -> void:
		if dt<0 or dt>.3 or not braking or distance<last_distance:
			stopped = 0.0
		elif dt>0:
			stopped = stopped+dt if distance-last_distance<dt*1.1 else 0.0
		last_distance = distance
		indicators = 0
		if fposmod(time+phase,.76)>=.38:
			return
		var remaining := length-distance
		var to_gore := remaining-off_ramp
		var notice: float = Traffic.CUT_IN+70 if express else (185 if truck else 300)+site.speed*1.8
		if bus and distance>=stop-52 and distance<stop+24:
			if distance<stop:
				indicators = Traffic.RIGHT
			elif dwell<WAIT-1.0:
				indicators = Traffic.HAZARDS
			else:
				indicators = Traffic.LEFT
		elif bus and distance>entry+SIGNAL and distance<entry+157:
			indicators = Traffic.LEFT
		elif stopped>=.55:
			indicators = Traffic.HAZARDS
		elif absf(offset)>.45:
			# Signal the return to the original lane after a lateral shove.
			indicators = Traffic.RIGHT if offset>0 else Traffic.LEFT
		elif to_gore>=-35 and to_gore<=notice:
			indicators = Traffic.RIGHT
		elif remaining>=62 and remaining<=98+site.speed*1.3:
			indicators = Traffic.RIGHT

	func to_exit() -> float:
		return length-distance

	# The final segment to the yard can be shorter or longer than the
	# sample spacing. Keep bumper clearances and movement in real metres.
	func sample_index(at: float) -> float:
		var left := length-at
		if left>=tail:
			return at/STEP
		return site.poses.size()-1-maxf(left,0.0)/tail

	func pose(ahead := 0.0) -> Transform3D:
		var tr: Transform3D = site.sample_pose(sample_index(distance+ahead))
		return tr.translated_local(Vector3.RIGHT*offset) if offset else tr

var vehicles: Array[Vehicle] = []
var horns := Horns.new()
var clock := -INF
var previous := PackedVector3Array()
var speeds := PackedVector3Array()
var chased := -1
var chase_speed := 0.0
var driver_area := AABB()
var remote := PackedFloat64Array()
var bus_limits := PackedFloat32Array()

# Share one braking profile through the village and the whole loop.
# Work back from the acceleration lane at 3 m/s² lateral acceleration
# and the same comfortable deceleration as the stop approach.
func _bus_limits(site) -> void:
	var last := ceili(site.rig.get_meta("entry")/STEP)
	bus_limits.resize(last+1)
	bus_limits[last] = site.speed
	for i in range(last-1,-1,-1):
		var bend := absf(site.bends[i])
		var corner := minf(14,sqrt(3/maxf(.001,bend)))
		var next := bus_limits[i+1]
		bus_limits[i] = minf(corner,sqrt(next*next+2*2.35*STEP))

func setup(sites: Array) -> void:
	vehicles.clear()
	clock = -INF
	remote.clear()
	for site in sites:
		if site.rig.name not in [&"Motorists",&"Haulage",&"LineBus"]:
			continue
		var truck: bool = site.rig.name!=&"Motorists"
		if not truck:
			horns.setup(site.rig)
		elif site.rig.name==&"LineBus":
			# Older converted maps contain only three buses. Reuse the
			# active profile's mesh and material before assigning slots.
			for i in range(site.rig.get_child_count(),Traffic.BUSES):
				var coach: MeshInstance3D = site.rig.get_child(0).duplicate()
				coach.name = "Vehicle%d" % i
				site.rig.add_child(coach)
			_bus_limits(site)
		# Reserve the first six seconds of the grid. Stagger the vehicles
		# already on the common slip road and leave a gap at the wrap.
		var spacing := 100.0 if truck else 145.0
		var base := vehicles.size()
		var count: int = site.rig.get_child_count()
		var regular := count if truck else count-1
		for i in count:
			var v := Vehicle.new()
			v.set_route(site)
			v.truck = truck
			v.express = i==regular
			v.slot = base+i
			v.leader = base+(i+1)%regular
			v.phase = fposmod((base+i)*.293,.76)
			v.node = site.rig.get_child(i)
			v.size = Traffic.LORRY if truck else Traffic.ESTATE
			v.off_ramp = site.rig.get_meta("off_ramp",0.0)
			v.start = site.lead*(site.poses.size()-1)*STEP+spacing*i
			if v.express:
				v.start_express()
			elif i==regular-1:
				v.start = 62 if truck else 36
			if site.rig.name==&"LineBus":
				v.start_bus(i,count)
			vehicles.append(v)

func snapshot() -> PackedFloat64Array:
	var result := PackedFloat64Array()
	for v in vehicles:
		result.append(v.distance)
		result.append(v.offset)
		result.append(int(v.flashing)+2*int(v.braking)+4*int(v.honking)+(v.indicators if v.bus else 0))
	return result

func receive(values: PackedFloat64Array) -> void:
	if values.size()==FRAME_SIZE:
		remote = values

func _reset(time: float) -> void:
	previous.clear()
	chased = -1
	for v in vehicles:
		v.dwell = Vehicle.WAIT if v.bus and v.start>=v.stop else 0.0
		v.speed = 13.0 if v.bus and v.start<v.entry else v.site.speed
		if v.express:
			v.speed = 26
		v.distance = fposmod(v.start+clampf(time,0,1)*v.speed,v.length)
		v.offset = 0
		v.push = 0
		v.blocked = 0
		v.stopped = 0
		v.honking = false
		v.warned = -20
		v.flashing = false
		v.braking = false

func _show(actor, v: Vehicle) -> void:
	var old := v.node.position
	var pose := v.pose()
	v.node.transform = pose
	if actor.update_wheels(v.slot,pose.origin):
		v.site.wheels(v.node,v.sample_index(v.distance),v.distance,v.truck,v.bus)
	if old.distance_squared_to(pose.origin)>900 and v.node.is_inside_tree():
		v.node.reset_physics_interpolation()
	Traffic.warn(v.node,v.truck,v.flashing,v.braking,v.indicators)

func advance(actor, time: float) -> void:
	var dt := time-clock
	clock = time
	if actor.shared:
		# Both views share one simulation, including speed at impact.
		for i in vehicles.size():
			var source: Vehicle = actor.shared.convoy.vehicles[i]
			var copy := vehicles[i]
			copy.distance = source.distance
			copy.offset = source.offset
			copy.speed = source.speed
			copy.flashing = source.flashing
			copy.braking = source.braking
			copy.honking = source.honking
			copy.indicators = source.indicators
			_show(actor,copy)
		return
	if actor.guest and remote.size()==vehicles.size()*3:
		for i in vehicles.size():
			var v := vehicles[i]
			v.distance = clampf(remote[3*i],0,v.length)
			v.offset = clampf(remote[3*i+1],-3,3)
			v.flashing = (int(remote[3*i+2])&1)!=0
			v.braking = (int(remote[3*i+2])&2)!=0
			var horn := (int(remote[3*i+2])&4)!=0
			if v.bus:
				v.indicators = int(remote[3*i+2]) & Traffic.HAZARDS
			else:
				v.signal_lights(dt,time)
			_show(actor,v)
			if horn and not v.honking:
				horns.play(actor,v.truck,v.node.position-actor.focus)
			v.honking = horn
		return
	if dt<0 or dt>.3:
		_reset(time)
		dt = 0
	if dt>0:
		var drivers: PackedVector3Array = actor.drivers
		speeds.resize(drivers.size())
		# Most motorists are well outside the pack. Include both ends
		# of the closed 75 m range, even at the positive AABB boundary.
		if not drivers.is_empty():
			driver_area = AABB(drivers[0],Vector3.ZERO)
			for point in drivers:
				driver_area = driver_area.expand(point)
			driver_area = driver_area.grow(76)
		for i in speeds.size():
			var velocity := Vector3.ZERO
			if previous.size()==speeds.size():
				velocity = (drivers[i]-previous[i])/dt
			speeds[i] = velocity.limit_length(100)
		for v in vehicles:
			v.remaining_at_step = v.to_exit()
		for v in vehicles:
			_plan(actor,v,dt,drivers)
		for v in vehicles:
			v.speed = v.next_speed
			var next := v.distance+dt*v.speed
			if v.bus:
				if v.distance<v.stop and next>=v.stop-.01:
					next = v.stop
					v.speed = 0
					v.braking = true
				if next>=v.length:
					# Wait in the service yard if someone can see the next
					# run begin or is standing on the first stretch of road.
					for driver in actor.drivers:
						if driver.distance_squared_to(v.site.poses[0].origin)<85*85:
							next = v.length-.001
							v.speed = 0
							v.braking = true
							break
					if next>=v.length:
						v.dwell = 0
			v.distance = fposmod(next,v.length)
			v.offset = move_toward(v.offset,v.push,dt*(3.6 if v.push else .85))
			v.push = move_toward(v.push,0,dt*.63)
	previous = actor.drivers.duplicate()
	for v in vehicles:
		v.signal_lights(dt,time)
		_show(actor,v)

# Open the gap while the lanes are still separate. The hard bumper
# limit would stop a vehicle instantly if the two were side by side.
static func _merge_speed(target: float, pace: float, spare: float) -> float:
	return minf(target,maxf(0,pace+(spare-20)*.4)) if spare<30 else target

func _plan(actor, v: Vehicle, dt: float, drivers: PackedVector3Array) -> void:
	var remaining := v.remaining_at_step
	var to_gore := remaining-v.off_ramp
	# The order on each regular route is invariant, even at recirculation.
	# Store an index rather than keeping a circular chain of RefCounteds.
	var leader := vehicles[v.leader]
	var gap := fposmod(leader.distance-v.distance,v.length)-v.size.z
	var pace := leader.speed
	var truck := v.truck
	var target: float = v.site.speed
	var on_ramp := v.express and to_gore<0 and remaining>Vehicle.YARD
	if v.express:
		# Stay on the passing line through the slip road. The ordinary
		# queue runs to our right, so it isn't a longitudinal leader.
		gap = INF
		target = Vehicle.SPRINT
		if clock<6.0 and v.distance<201:
			# Leave the starting grid clear on the first approach.
			target = 32.0 if v.distance<110 else 54.0
		elif remaining<=Vehicle.YARD:
			target = 24.0
		elif on_ramp:
			target = 38.0
		if to_gore<Traffic.CUT_IN:
			for other in vehicles:
				if other==v:
					continue
				var ahead := remaining-other.remaining_at_step
				if ahead< -6 or ahead>90:
					continue
				# Carry speed past slower traffic, but abandon the pass
				# if a lateral impact has closed the narrow corridor.
				var spare := ahead-(other.size.z+v.size.z)*.5
				if ahead>0 and other.offset-v.offset>.32:
					if spare<gap:
						gap = spare
						pace = other.speed
				elif on_ramp and other.speed<Vehicle.PASS_SPEED:
					target = Vehicle.PASS_SPEED
	elif not v.bus:
		# Individual cruise speeds, still bounded by the queue below.
		target += sin(clock*.23+v.phase*TAU)*(1.0 if truck else 1.8)
	if v.bus:
		# Brake to the kerb, dwell once, then slow again for the loop ramp.
		if v.distance<v.stop:
			target = minf(13,sqrt(2*2.35*(v.stop-v.distance)))
		elif v.dwell<Vehicle.WAIT:
			v.dwell += dt
			target = 0
		elif v.distance<v.entry:
			target = bus_limits[floori(v.distance/STEP)]
		elif v.length-v.distance<120:
			target = 15
		# Ease off when catching an earlier service. Preserve the dwell,
		# corner speed and hard stopping distances even after a long queue.
		var lag := fposmod(leader.service_time()-v.service_time(),v.cycle)-v.cycle/Traffic.BUSES
		target *= clampf(1+lag*.018,.85,1.07)
	# Reserve a lorry gap in the bend, then hold it as the bus signals.
	if truck and (not v.bus or v.distance>=v.entry-Vehicle.RESERVE):
		var first := Traffic.CARS if v.bus else BUS_START
		var end := BUS_START if v.bus else vehicles.size()
		for i in range(first,end):
			var other := vehicles[i]
			if other.bus and other.distance<other.entry-Vehicle.RESERVE:
				continue
			var ahead := remaining-other.remaining_at_step
			if ahead<0 or (ahead==0 and v.bus):
				continue
			var spare := ahead-(other.size.z+v.size.z)*.5
			var coach := v if v.bus else other
			if coach.distance<coach.entry+Vehicle.SIGNAL:
				target = _merge_speed(target,other.speed,spare)
			elif spare<gap:
				gap = spare
				pace = other.speed
	# Both paths end at the same point. Order the merging queues by
	# remaining distance before the middle lane bends into the right one.
	if not v.express and to_gore<=405:
		# Cars precede all heavy vehicles, including buses, in the
		# snapshot. Check only the vehicles from the other lane.
		for i in range(0 if truck else Traffic.CARS,Traffic.CARS-1 if truck else vehicles.size()):
			var other := vehicles[i]
			var ahead := remaining-other.remaining_at_step
			if ahead<0 or (ahead==0 and truck):
				continue
			var spare := ahead-(other.size.z+v.size.z)*.5
			if to_gore>330:
				target = _merge_speed(target,other.speed,spare)
			elif spare<gap:
				gap = spare
				pace = other.speed
	var driver := -1
	var pose := v.node.transform
	var forward := pose.basis.z
	var across := pose.basis.x
	var nearby := v.express or driver_area.has_point(pose.origin)
	for i in (drivers.size() if nearby else 0):
		var delta := drivers[i]-pose.origin
		if delta.length_squared()>(190*190 if v.express else 75*75) or absf(delta.y)>4:
			continue
		var along := delta.dot(forward)
		var extent: Vector2
		var side := delta.dot(across)
		if (along>15 and (v.distance>490 or v.bus or v.express)) or (v.express and to_gore<80 and along>0):
			# Check the path at the racer, not the tangent before a bend.
			var ahead := v.pose(along)
			var local: Vector3 = ahead.affine_inverse()*drivers[i]
			if v.express and to_gore<190 and absf(local.z)>1.0:
				# One correction from the tangent to the outside arc.
				along += local.z
				ahead = v.pose(along)
				local = ahead.affine_inverse()*drivers[i]
			side = local.x
			along += local.z
			extent = actor.driver_extent(i,ahead.basis.x,ahead.basis.z)
		else:
			extent = actor.driver_extent(i,across,forward)
		var clearance := v.size.x*.5+extent.x+.12
		if on_ramp and along>0 and along<75 and side< -clearance and side> -6:
			target = Vehicle.PASS_SPEED
		if absf(along)<v.size.z*.5+extent.y and side*v.offset<0 and absf(side+v.offset)<clearance:
			# Do not steer back through a racer still alongside us.
			v.push = signf(v.offset)*maxf(absf(v.push),absf(v.offset))
		if along<=0 or absf(side)>clearance:
			continue
		var spare := along-v.size.z*.5-extent.y
		if spare<gap:
			gap = spare
			pace = maxf(0,speeds[i].dot(forward))
			driver = i
	# Comfortable time headway and a hard bumper limit for sudden stops.
	var braking := 5.2 if truck else 7.5
	var passing := v.express and remaining>Vehicle.YARD
	var racer := driver>=0
	var speed_cap := maxf(0,gap-1.6)/dt
	if v.express:
		# The 72 Hz rival poses can repeat between physics ticks. Estimate
		# pace only for the current leader, never across a lane change.
		if passing and racer and previous.size()==drivers.size():
			pace = clampf((drivers[driver]-previous[driver]).dot(forward)/dt,0,180)
			chase_speed = lerpf(chase_speed,pace,1-exp(-dt*12)) if chased==driver else pace
			pace = chase_speed
			chased = driver
		else:
			chased = -1
		braking = Vehicle.DECEL if to_gore>=0 else Vehicle.RAMP_DECEL
	if gap<(190 if passing else 80):
		if passing and racer:
			# The racer has already moved this tick. Match its speed at a
			# short bumper gap and correct spacing by relative speed only.
			var room := gap-pace*dt-GAP
			var closing := sqrt(2*braking*maxf(0,room))
			target = minf(target,pace+clampf(room*4,-minf(1,pace*.15),closing))
			# A cut-in can leave less than the usual 1.6 m. Maintain
			# rolling speed while keeping 60 cm clear even on a sudden stop.
			speed_cap = minf(maxf(0,gap-.6)/dt,maxf(speed_cap,pace))
		else:
			var clear := maxf(0,gap-GAP)
			target = minf(target,sqrt(pace*pace+2*braking*clear))
			target = minf(target,clear/(1.15 if truck else .9))
	var acceleration := 1.7 if truck else 3.2
	if passing and (v.distance>110 or clock>=6.0):
		acceleration = 26.0
	v.next_speed = move_toward(v.speed,target,dt*(braking if target<v.speed else acceleration))
	v.next_speed = minf(v.next_speed,speed_cap)
	v.braking = v.next_speed<v.speed-.001 or v.next_speed<.45
	var obstructed := racer and gap<maxf(10,v.speed*1.1) and (pace<2 or pace<v.speed+1)
	v.blocked = v.blocked+dt if obstructed else 0.0
	var cut_in := racer and gap<v.speed*.58 and v.speed>5
	if passing:
		# Short double flashes only for a slower driver directly ahead.
		# Do not keep dazzling a stopped queue or flash after passing.
		var pressing := racer and gap<maxf(54,v.speed*.8) and pace<Vehicle.SPRINT and v.speed>3 and pace<=v.speed+maxf(2,v.speed*.12)
		if pressing and clock-v.warned>1.85:
			v.warned = clock
		var elapsed := clock-v.warned
		v.flashing = pressing and (elapsed<.16 or (elapsed>.28 and elapsed<.46))
		v.honking = false
		return
	if (cut_in or v.blocked>.65) and clock-v.warned>6:
		v.warned = clock
		if not actor.guest and not actor.shared:
			horns.play(actor,truck,v.node.position-actor.focus)
	var age := clock-v.warned
	v.honking = age<.2
	v.flashing = age<.14 or (age>.23 and age<.39)

func shove(v: Vehicle, side: float) -> void:
	# Leave room for the barrier and any occupied neighbouring lane.
	var limit := 1.7 if v.truck else 2.45
	if v.distance>680 or v.bus:
		limit = 1.0
	if v.express and side>0 and v.to_exit()<v.off_ramp+90:
		# The passing line already hugs the inside guardrail at the fork.
		limit = .12
	for other in vehicles:
		if other==v:
			continue
		var delta := other.node.position-v.node.position
		if absf(delta.dot(v.node.basis.z))<(v.size.z+other.size.z)*.5+2:
			var room := side*delta.dot(v.node.basis.x)
			if room>0:
				limit = minf(limit,room-(v.size.x+other.size.x)*.5-.35)
	v.push = side*maxf(0,limit)
