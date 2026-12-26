extends RefCounted
## Six places on the grid, with kinematic rivals using the imported AI ratings.
const Moving = preload("moving.gd")
const Weather = preload("weather.gd")
const Trails = preload("trails.gd")
const Contact = preload("contact.gd")
const Car = preload("../drive/kiesel.gd")
const Fleet = preload("fleet.gd")
const Level = preload("level.gd")
const Line = preload("racing_line.gd")
const Driver = preload("rival_driver.gd")
const FIRST_ROW := -330*0.045
const ROW_SPACE := 180*0.045
const SIDE := 60*0.045
var bodies: Array[Contact.Body] = []
var lateral := PackedFloat32Array([0])
var motion_scale := 1.0
var line: Line
var order: Array[int] = [0]
var models: Array[int] = []
var cars: Array[Node3D] = []
var progress := PackedFloat64Array([0])
var speed := PackedFloat32Array([0])
var lane := PackedFloat32Array([0])
var delay := PackedFloat32Array([0])
var guard := PackedFloat32Array([0])
var profiles := PackedFloat32Array()
var completed := 0
var quarters := 0
var cutoff := 0
var eliminated := false
var bomb := -1
var pace := 1.0

class Reaction:
	var flat := 0.0
	var airtime := 0.0
	var spin := false
	var snow: Moving
	var last := Vector3.ZERO
	var turbo := false
	var driver: Driver
	var spare_turbo: Driver.Turbo
	var braking := false
	var section := -999
	var mask := 0
	var zone := 0
	var lock_choice := false

var effects: Array[Reaction] = [null]

static func vehicle(fleet: Fleet, slot: int, ghost := false) -> Node3D:
	var node := Node3D.new()
	var radius: float = fleet.spec(slot).radius
	for j in 5:
		var part := fleet.part(slot*5+j)
		part.position = fleet.offsets[slot*5+j]+Vector3.UP*radius
		if ghost:
			part.transparency = 0.58
		node.add_child(part)
	return node

func setup(level: Level, fleet: Fleet, player: int, solo: bool, skill := 0) -> void:
	line = Line.new(level.route,level)
	if fleet.physical:
		fleet.handling.prepare(1 if solo else 6)
		motion_scale = Car.Handling.TRAVEL
	progress[0] = FIRST_ROW
	models.append(player)
	bodies.append(Contact.Body.new(fleet.footprint(player),fleet.spec(player).kg))
	cars.append(null)
	if solo:
		return
	var path := Level.path(0).get_base_dir().path_join("drivers.vqa")
	if fleet.rules:
		if fleet.rules.drivers.size()==42:
			profiles = fleet.rules.drivers.duplicate()
		pace = fleet.rules.rival_speed
	elif FileAccess.file_exists(path) and FileAccess.get_size(path) == 168:
		profiles = FileAccess.get_file_as_bytes(path).to_float32_array()
	for value in profiles:
		if not is_finite(value) or value < 0 or value > 1:
			profiles.clear()
			break
	for i in range(1,6):
		var id: int = fleet.opponent(player,skill,i)
		var rival := vehicle(fleet,id)
		level.add_child(rival)
		cars.append(rival)
		models.append(id)
		bodies.append(Contact.Body.new(fleet.footprint(id),fleet.spec(id).kg))
		lateral.append(0)
		order.append(i)
		progress.append(FIRST_ROW-ROW_SPACE*floorf(i/2.0))
		speed.append(0)
		lane.append(-SIDE if i%2 else SIDE)
		delay.append(0)
		guard.append(0)
		var state := Reaction.new()
		if fleet.physical and level.lookahead.size()==6 and level.driving_profiles.size()==99 \
				and level.preferences.size()==11 and level.gate_edges.size()==level.route.size()+level.side_route.size():
			state.driver = Driver.new()
			state.driver.setup(fleet.handling,id,level)
			state.driver.motor.select_class(skill)
		else:
			state.spare_turbo = Driver.Turbo.new()
		effects.append(state)
		rival.transform = line.pose(progress[i],lane[i])
		bodies[i].pose = rival.transform

func grid_pose(level: Level, side: float) -> Transform3D:
	var last := level.route.size()-1
	var pose := line.pose(FIRST_ROW,side)
	if last>=0 and last<level.recovery_angles.size():
		var basis := Basis(Vector3.UP,level.recovery_angles[last])
		var target := level.route[0]-basis.z*FIRST_ROW+basis.x*side
		# Follow the racing line on starts that are already curved.
		if (target-pose.origin).slide(Vector3.UP).length()<0.75:
			pose = Transform3D(basis,Vector3(target.x,pose.origin.y,target.z))
	var ray := PhysicsRayQueryParameters3D.create(pose.origin+Vector3.UP*3,pose.origin-Vector3.UP*3,1)
	var hit := level.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and hit.normal.y>0.45:
		pose.origin = hit.position
		return pose
	return Transform3D(Basis(Vector3.UP,level.angles[0]),level.points[0]+Basis(Vector3.UP,level.angles[0]).x*side)

func rating(i: int, key: int) -> float:
	return 0.65 if profiles.is_empty() else profiles[(i-1)*6+key]

# The original uses integer quarters of the section count. In particular,
# the last few sections of an uneven route do not start a new quarter.
func track_player(distance: float) -> void:
	var start := completed*line.length
	var finish := start+line.length
	var count := line.lengths.size()-1
	var width := count >> 2
	if distance >= finish:
		# Progress is continuous across the last segment, even when a
		# respawn or a low sampling rate skips the final gate position.
		if width and quarters != 3:
			distance -= line.length
		quarters = 0
	elif distance >= start and width and quarters < 3:
		var section := line.lengths.bsearch(distance-start,false)-1
		var lower := (quarters+1)*width
		if section >= lower and section < lower+width:
			quarters += 1
	progress[0] = distance

static func take_side(weight: int, preference: float, draw: int) -> bool:
	if weight==0 or weight==100:
		return weight==100
	return weight*(0.7*preference+0.3)*(draw/32768.0)*0.01>0.125

func navigate(i: int, level: Level) -> void:
	var effect := effects[i]
	var section := line.section(progress[i],effect.mask)
	if section==effect.section:
		return
	effect.section = section
	effect.zone = 0
	for k in range(0,level.speed_zones.size()-1,2):
		if level.speed_zones[k]==(section & ~1):
			effect.zone = level.speed_zones[k+1]
			break
	if models[i]>=level.preferences.size():
		return
	for k in range(0,level.decisions.size()-2,3):
		if level.decisions[k]!=absi(section):
			continue
		effect.lock_choice = level.decisions[k+2]!=0
		var side := take_side(level.decisions[k+1],level.preferences[models[i]],randi_range(0,32767))
		# A decision inside a fork applies only to upcoming junctions.
		for road in line.roads:
			if road.bit and road.first+1>absi(section):
				if side:
					effect.mask |= road.bit
				else:
					effect.mask &= ~road.bit
		break

func travel(i: int, meters: float) -> void:
	var effect := effects[i]
	var d := fposmod(progress[i],line.length)
	if meters>0 and not effect.lock_choice:
		for road in line.roads:
			if road.bit and d<road.lengths[0] and d+meters>=road.lengths[0]:
				# A shove can still change sides at the shared gate.
				if lane[i]*road.side>0:
					effect.mask |= road.bit
				elif lane[i]*road.side<0:
					effect.mask &= ~road.bit
	progress[i] = line.move(progress[i],meters,effect.mask)
	cars[i].transform = line.pose(progress[i],lane[i],effect.mask)

func advance(dt: float, level: Level, car: Car, difficulty: int, pursuit: bool) -> void:
	if car.visible:
		track_player(line.project(car.position,progress[0]))
	var now := level.clock
	for i in order:
		if i == 0:
			continue
		var node := cars[i]
		delay[i] -= dt
		guard[i] -= dt
		if delay[i] > 0:
			continue
		node.show()
		var effect := effects[i]
		if effect.snow:
			var delta := effect.snow.position-effect.last
			effect.last = effect.snow.position
			effect.airtime -= dt
			if delta.length()>3 or effect.airtime<=0:
				effect.snow = null
				_crash(i)
			else:
				node.position += delta
				node.rotate_y(dt*3)
			continue
		navigate(i,level)
		if effect.airtime>0:
			effect.airtime = maxf(0,effect.airtime-dt)
			var t := 1-effect.airtime/0.84
			travel(i,speed[i]*dt*motion_scale)
			node.position.y += (28 if effect.spin else 15)*t*(1-t)
			node.rotate_object_local(Vector3.UP if effect.spin else Vector3.RIGHT,TAU*t*(2 if effect.spin else -1))
			continue
		effect.flat = maxf(0,effect.flat-dt)
		var d := progress[i]
		var f := line.direction(d,effect.mask)
		var ahead := line.direction(line.move(d,25,effect.mask),effect.mask)
		var corner := clampf(1-f.dot(ahead),0,1)
		var target := pace*(22+4*difficulty+6*rating(i,2))*(1-0.65*corner*rating(i,3)-ahead.y*rating(i,4))
		var driver := effect.driver
		if driver:
			driver.bearings(level,line,effect.section,effect.mask)
			driver.aim(node.position,f,level,difficulty,speed[i])
			# Sight already affects the throttle. A bend far ahead must
			# not cap the speed of a car still travelling straight.
			target = pace*(driver.motor.max_speed()+maxf(0,driver.motor.correction*0.4)+2.5)/(1+0.65*corner)
			if effect.zone==500:
				driver.throttle = 1
				target = pace*driver.motor.max_speed()
		var brake := 0
		if effect.zone==500:
			if not driver:
				target = maxf(target,pace*(22+4*difficulty+6*rating(i,2)))
		elif effect.zone>0:
			target = minf(target,effect.zone/3.6)
			brake = clampi(int((speed[i]*3.6-effect.zone)*0.5),0,50)
		var offset := clampf(driver.steering*0.07,-2.3,2.3) if driver else 2.3*sin(now*0.68+i*4.0)
		var following := false
		for j in order:
			if j == i or (j and not cars[j].visible) or (not j and (not car.visible or car.freeze)):
				continue
			var gap := fposmod(progress[j]-d,line.length)
			if gap < 12:
				var delta := (cars[j].position if j else car.position)-node.position
				if delta.length_squared()>196 or absf(delta.y)>3 or delta.dot(f)<-1:
					continue
				var other := lane[i]+delta.dot(node.basis.x)
				offset = -2.6 if other>0 else 2.6
				if absf(other-lane[i]) < 2.1 and gap < 6.5:
					var lead := speed[j] if j else car.linear_velocity.dot(f)/motion_scale
					target = minf(target,maxf(0,lead+(gap-4)*rating(i,5)))
					following = true
		for road in line.roads:
			var to_fork := road.lengths[0]-fposmod(d,line.length)
			if road.bit and to_fork>0 and to_fork<32:
				offset = road.side*(2.3 if effect.mask & road.bit else -2.3)
		var target_side := clampf((offset-lane[i])*4,-2-3*rating(i,1),2+3*rating(i,1))
		if effect.flat>0:
			target_side *= -1
		if driver:
			var ramp := effect.zone==500 and difficulty==0
			var fire := driver.request(effect.section,brake>0 or following,effect.flat>0,ramp,level.preferences[models[i]])
			driver.turbo.advance(dt,fire,driver.motor.refill_rate()/Driver.Turbo.RATE)
			effect.turbo = driver.turbo.active
			if effect.turbo and not following and brake==0:
				target = maxf(target,driver.motor.max_speed()*pace+25)
		else:
			# Early imports lack gate widths and driver tables.
			var clear := corner<0.015 and effect.flat<=0 and not following and not brake
			effect.spare_turbo.advance(dt,clear,0.4)
			effect.turbo = effect.spare_turbo.active
			if effect.turbo:
				target += 8
		effect.braking = (brake>0 or target<speed[i]-2) and speed[i]>3
		lateral[i] = move_toward(lateral[i],target_side,dt*22)
		lane[i] = clampf(lane[i]+dt*lateral[i],-3.5,3.5)
		if driver:
			speed[i] = driver.accelerate(dt,speed[i],target,brake,pace)
		else:
			speed[i] = move_toward(speed[i],target,dt*(10+14*rating(i,0)+brake*0.2))
		travel(i,speed[i]*dt*motion_scale)
		for j in range(1,5):
			node.get_child(j).rotate_x(-speed[i]*dt*2.7)
	_collide(car)
	order.sort_custom(func(a,b): return progress[a]>progress[b])
	if pursuit and order.size()>1:
		if progress[order[0]] >= (cutoff+1)*line.length:
			cutoff += 1
			var loser: int = order.pop_back()
			if loser:
				cars[loser].hide()
			else:
				eliminated = true
		bomb = order.back() if order.size()>1 else -1

func _crash(i: int) -> void:
	if effects[i].driver:
		effects[i].driver.turbo.interrupt()
		effects[i].driver.motor.reset()
	else:
		effects[i].spare_turbo.interrupt()
	effects[i].turbo = false
	cars[i].hide()
	delay[i] = 1.25
	guard[i] = 3.2
	speed[i] = 0
	lateral[i] = 0

func react(i: int, kind: int, actor: Moving = null) -> void:
	var effect := effects[i]
	guard[i] = 1.5
	match kind:
		301,302,305:
			effect.airtime = 0.84
			effect.spin = kind==302
			speed[i] = minf(10,speed[i]*0.55)
		303:
			effect.flat = 1.2
			speed[i] *= 0.72
		304,357:
			effect.snow = actor
			effect.last = actor.position
			effect.airtime = 0.85
		300:
			_crash(i)

func hazards(level: Level, weather: Weather, trails: Trails, tick: int) -> void:
	for i in order:
		if not i:
			continue
		var node := cars[i]
		var effect := effects[i]
		var box := bodies[i].bounds
		if weather.enabled and guard[i]<=0 and node.visible:
			if weather.hit(node.transform,box):
				react(i,301 if weather.bolt else 305)
			else:
				for actor in level.actors:
					if actor.kind not in [300,302,303,304,357] or actor.position.distance_squared_to(node.position)>1600:
						continue
					if actor.touches(node.transform,box):
						react(i,actor.kind,actor)
						break
		if tick%4==0:
			trails.rival(i,node.transform,box,node.visible and effect.airtime<=0 and effect.braking)
		if not node.visible or effect.airtime>0:
			continue
		if effect.flat>0:
			node.scale = Vector3(1.38,0.2,1.1)
		elif effect.turbo and tick%4==0:
			trails.turbo(node.transform,box)

func _collide(car: Car) -> void:
	if order.size() < 2:
		return
	bodies[0].read_player(car,car.height)
	for i in range(1,cars.size()):
		var body := bodies[i]
		var node := cars[i]
		body.active = node.visible and delay[i] <= 0 and effects[i].airtime<=0
		body.pose = node.transform
		body.velocity = -node.basis.z*speed[i]*motion_scale+node.basis.x*lateral[i]
	var player_hit := false
	# Reproject the kinematic cars after each pass. On a bend, advancing a
	# car along its lane changes the contact axes for the next pair.
	for iteration in 4:
		var changed := 0
		for i in bodies.size():
			for j in range(i+1,bodies.size()):
				if Contact.resolve(bodies[i],bodies[j]):
					changed |= (1<<i)|(1<<j)
		if not changed:
			break
		if changed & 1:
			player_hit = true
		for i in range(1,bodies.size()):
			if not (changed & (1<<i)):
				continue
			var node := cars[i]
			var body := bodies[i]
			var delta := body.pose.origin-node.position
			lane[i] = clampf(lane[i]+delta.dot(node.basis.x),-3.5,3.5)
			travel(i,-delta.dot(node.basis.z))
			body.pose = node.transform
			speed[i] = -body.velocity.dot(node.basis.z)/motion_scale
			lateral[i] = body.velocity.dot(node.basis.x)
	if player_hit:
		bodies[0].write_player(car,car.height)
