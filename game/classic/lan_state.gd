extends RefCounted
## Fixed schema for one six-car single race. Only the server builds these frames.
## Double precision keeps the hundredths digit at the finish identical.
const Race = preload("../tracks/competition.gd")
const Drive = preload("../tracks/drive.gd")
const Wheels = preload("../tracks/eigen_wheels.gd")
enum {TICK, CLOCK, RESULTS, AGE, START, FOCUS, WINNER, BOLT, BX, BY, BZ, ORDER, TIMES=17, HEADER=23}
enum {STATE, TIME, LAP_START, FINISH, COUNTDOWN, LIGHT, SIGN, GEAR, LOAD, DIAL, ENERGY,
	LAUNCHES, CRASHES, WATER, SQUASHES, REAR, SKID, AIR, YAW, PITCH, SPIN, SLOT, RETURN_TIME,
	CRASH_X, CRASH_Y, CRASH_Z, MESSAGE, LAPS, LAP_TIMES, DRIVER=37}
const MESSAGES := ["","Sprung!","Geysir!","Vulkankugel getroffen","Wirbelsturm!","Blitztreffer!",
	"Lawine!","Platt!   ·   Lenkung vertauscht","Von der Strecke abgekommen","Hindernis getroffen"]
enum {X, Y, Z, RX, RY, RZ, VX, VY, VZ, VISIBLE, FLAT, TURBO, STEER, WHEEL, BODY}
const VEHICLES := HEADER+2*DRIVER
const LENGTH := VEHICLES+6*BODY
const Convoy = preload("germany/convoy.gd")
const TRAFFIC := LENGTH+Drive.Attractions.CHANNELS+6
const BLITZ_LENGTH := TRAFFIC+Convoy.FRAME_SIZE
const BLITZ_BYTES := TRAFFIC*8+Convoy.FRAME_SIZE/3*4
# Centimetres. Buses traverse both the winding village and the motorway.
# Cars and lorries still start at the same western edge of the map.
const BUS_LIMIT_CM := 260000
const TRAFFIC_LIMIT_CM := 180000
var previous := PackedFloat64Array()
var frame := PackedFloat64Array()
var blend := 1.0
const RATE := 60
var scattering := {}
# A sliding car is still visible to older peers. Remember its last
# visible state across hidden snapshots, including batched receives.
const SLIDING := 2
var snow_mask := 0

# Send displaced props only while moving and once at rest.
func send_props(link, level: Drive.Level) -> void:
	for index in level.actors.size():
		var actor := level.actors[index]
		if actor.kind not in [150,152,153,154] or (not actor.thrown and not scattering.has(index)):
			continue
		if actor.thrown:
			scattering[index] = true
		else:
			scattering.erase(index)
		var p := actor.position
		var b := actor.basis
		link.send(link.PROP,PackedFloat32Array([index,int(actor.visible),p.x,p.y,p.z,
			b.x.x,b.x.y,b.x.z,b.y.x,b.y.y,b.y.z,b.z.x,b.z.y,b.z.z]).to_byte_array())

func place_prop(bytes: PackedByteArray, level: Drive.Level) -> bool:
	if bytes.size()!=14*4:
		return false
	var v := bytes.to_float32_array()
	for x in v:
		if not is_finite(x) or absf(x)>5000:
			return false
	if v[0]<0 or v[0]>=level.actors.size() or v[0]!=int(v[0]) or v[1] not in [0.0,1.0]:
		return false
	var actor := level.actors[int(v[0])]
	var b := Basis(Vector3(v[5],v[6],v[7]),Vector3(v[8],v[9],v[10]),Vector3(v[11],v[12],v[13]))
	if actor.kind not in [150,152,153,154] or absf(absf(b.determinant())-1)>0.01:
		return false
	if maxf(b.x.length_squared(),maxf(b.y.length_squared(),b.z.length_squared()))>1.02:
		return false
	actor.visible = bool(v[1])
	actor.transform = Transform3D(b,Vector3(v[2],v[3],v[4]))
	if actor.kind==152 and not actor.rock_vertices.is_empty():
		actor._support_rock()
	return true

static func encode(game, tick: int) -> PackedByteArray:
	var field: Race.Field = game.field
	var sky: Drive.Weather = game.players[0].weather
	var data := PackedFloat64Array([tick,field.race_clock,int(game.results.visible),game.board.age,
		game.board.start_time,game.players[0].race.auto_focus,game.winner,sky.remaining,sky.target.x,sky.target.y,sky.target.z])
	for id in field.order:
		data.append(id)
	data.append_array(field.finish_times)
	for player: Drive in game.players:
		var r := player.race
		var car := player.car
		var s := car.systems
		var crash := player.returning.origin.origin if player.returning else Vector3.ZERO
		var yaw := car.flight.yaw+car.flight.spin*player.elapsed_time if player.jump>=0 else car.rotation.y
		data.append_array(PackedFloat64Array([r.state,r.time,r.lap_start,r.finish_age,r.countdown,r.light,
			player.signs.tile,car.selected_gear(),car.handling.engine_load,car.handling.dial,s.energy,
			s.launches,s.explosions,int(player.returning!=null and player.returning.water),s.squashes,car.rear_surface,int(car.skidding),
			2 if player.flipping else int(player.jump>=0),yaw,car.flight.pitch,car.angular_velocity.y,player.weather.precipitation.section,
			player.returning.elapsed if player.returning else -1,crash.x,crash.y,crash.z,
			maxi(0,MESSAGES.find(player.hud.info)),r.lap_times.size()]))
		data.append_array(r.lap_times)
		data.resize(data.size()+9-r.lap_times.size())
	for i in 6:
		var node: Node3D
		var velocity: Vector3
		var flat: bool
		var turbo: bool
		var steer: float
		var wheel: float
		if i<2:
			var driver: Drive = game.players[i]
			var car := driver.car
			node = car
			velocity = driver.flight_velocity if driver.jump>=0 else car.linear_velocity
			flat = car.flattened()
			turbo = car.systems.boosting
			steer = car.wheels[0].rotation.y
			# Eigen computes each wheel locally. Never send a rolled front
			# wheel as the pivot angle for both of Smoke's rear axles.
			wheel = 0.0 if Wheels.Roll.of(node) else car.rims[0].rotation.x
		else:
			node = field.cars[i]
			velocity = field.bodies[i].velocity
			flat = field.effects[i].flat>0
			turbo = field.effects[i].turbo
			if Wheels.Roll.of(node):
				var turn: Basis = node.get_child(1).get_meta("steering",Basis.IDENTITY)
				steer = turn.get_euler().y
				wheel = 0.0
			else:
				steer = node.get_child(1).rotation.y
				wheel = node.get_child(1).rotation.x
		var sliding := game.players[i].snow!=null if i<2 else field.effects[i].snow!=null
		var visibility := SLIDING if node.visible and sliding else int(node.visible)
		var p := node.position
		var a := node.rotation
		data.append_array(PackedFloat64Array([p.x,p.y,p.z,a.x,a.y,a.z,velocity.x,velocity.y,velocity.z,
			visibility,int(flat),int(turbo),steer,wheel]))
	# Only Autobahnland needs event timestamps. The other seven
	# layouts keep their original, fixed-size network frame.
	var attractions := field.course.get_node_or_null("Attractions") as Drive.Attractions
	if attractions:
		data.append_array(attractions.events)
		for i in 6:
			var body: Node3D = game.players[i].car.shell if i<2 else field.cars[i].get_child(0)
			data.append(body.get_meta(&"spray_index",-1))
		var packet := data.to_byte_array()
		_append_traffic(packet,attractions.convoy.snapshot())
		return packet
	return data.to_byte_array()

# Leave the timing data at double precision. One extra word per vehicle
# keeps the state within the packet limit. The low 17 bits hold the
# route position, the next 12 the biased lateral offset (both in cm),
# and the high 3 bits the warning flags.
static func _append_traffic(packet: PackedByteArray, values: PackedFloat64Array) -> void:
	var start := packet.size()
	packet.resize(start+Convoy.FRAME_SIZE/3*4)
	for i in range(0,Convoy.FRAME_SIZE,3):
		var along := roundi(values[i]*100)
		var side := roundi(values[i+1]*100)
		var lights := int(values[i+2])
		# The extended motorway needs 18 distance bits for every lane.
		# Eleven bits cover ±10 m of lateral travel. Buses need only
		# nine, leaving two extra bits for their indicators.
		if i>=Convoy.BUS_START*3:
			packet.encode_u32(start+i/3*4,along | ((side+256)<<18) | (lights<<27))
		else:
			packet.encode_u32(start+i/3*4,along | ((side+1024)<<18) | (lights<<29))

func accept(bytes: PackedByteArray) -> bool:
	if bytes.size()!=8*LENGTH and bytes.size()!=BLITZ_BYTES:
		return false
	var payload := bytes.slice(0,TRAFFIC*8) if bytes.size()==BLITZ_BYTES else bytes
	var next := payload.to_float64_array()
	for value in next:
		if not is_finite(value) or absf(value)>10000000:
			return false
	if next.size()==TRAFFIC:
		for j in range(8*TRAFFIC,BLITZ_BYTES,4):
			var word := bytes.decode_u32(j)
			var bus := j>=8*TRAFFIC+Convoy.BUS_START*4
			var along := word&0x3ffff
			var side := ((word>>18)&0x1ff)-256 if bus else ((word>>18)&0x7ff)-1024
			if along>(BUS_LIMIT_CM if bus else TRAFFIC_LIMIT_CM) or absi(side)>1000:
				return false
			next.append(along*.01)
			next.append(side*.01)
			next.append(word>>27 if bus else word>>29)
		# The winner's lap timer stops at the line. Moving props still
		# follow Race.motion_time() while the other racers finish.
		var motion := next[HEADER+TIME]+next[HEADER+FINISH]
		for i in range(LENGTH,TRAFFIC-6):
			if next[i]<Drive.Attractions.REST or next[i]>motion+120:
				return false
		for i in range(TRAFFIC-6,TRAFFIC):
			if next[i]< -1 or next[i]>=Drive.Attractions.Paint.COLOURS.size() or next[i]!=int(next[i]):
				return false
	if not frame.is_empty() and (next.size()!=frame.size() or next[TICK]<=frame[TICK]):
		return false
	if next[CLOCK]<0 or int(next[FOCUS]) not in [-1,2,3,4,5] or int(next[RESULTS]) not in [0,1]:
		return false
	var seen := 0
	for i in 6:
		var id := int(next[ORDER+i])
		if id<0 or id>=6 or seen&(1<<id) or next[ORDER+i]!=id:
			return false
		seen |= 1<<id
		var base := VEHICLES+BODY*i
		if next[base+VISIBLE] not in [0.0,1.0,2.0]:
			return false
		for k in range(X,VZ+1):
			if absf(next[base+k])>5000:
				return false
	for i in 2:
		var j := HEADER+i*DRIVER
		if int(next[j+STATE]) not in [Race.GRID,Race.RUNNING,Race.RESULTS] or next[j+LAPS]<0 or next[j+LAPS]>9:
			return false
		if next[j+TIME]<0 or next[j+COUNTDOWN]<-1 or next[j+COUNTDOWN]>120 or next[j+FINISH]<0:
			return false
		if next[j+TIME]+next[j+FINISH]>next[TICK]/float(Engine.physics_ticks_per_second)+1:
			return false
		if int(next[j+LIGHT]) not in [-1,0,1,2,3] or int(next[j+GEAR]) not in [0,1,2]:
			return false
		if next[j+ENERGY]<0 or next[j+ENERGY]>100 or next[j+REAR]<-1 or next[j+REAR]>255:
			return false
		if next[j+AIR] not in [0.0,1.0,2.0] or next[j+MESSAGE]<0 or next[j+MESSAGE]>=MESSAGES.size():
			return false
	previous = next if frame.is_empty() else frame
	frame = next
	blend = 0.0
	return true

func apply(game) -> void:
	var field: Race.Field = game.field
	if frame.size()==BLITZ_LENGTH and field.course.course_index==Drive.Level.GERMANY:
		var actor := field.course.get_node_or_null("Attractions") as Drive.Attractions
		if actor:
			actor.events = frame.slice(LENGTH,TRAFFIC-6)
			for i in 6:
				var driver := game.players[i] as Drive if i<2 else game.players[0] as Drive
				var body: MeshInstance3D = driver.car.shell if i<2 else field.cars[i].get_child(0)
				driver.level.get_node("Attractions").wash._tint(body,int(frame[TRAFFIC-6+i]))
	field.race_clock = frame[CLOCK]
	game.winner = int(frame[WINNER])
	for i in 6:
		field.order[i] = int(frame[ORDER+i])
		field.finish_times[i] = frame[TIMES+i]
		var visibility := frame[VEHICLES+BODY*i+VISIBLE]
		if visibility==SLIDING:
			snow_mask |= 1<<i
		elif visibility==1:
			snow_mask &= ~(1<<i)
	for i in 2:
		var player: Drive = game.players[i]
		var j := HEADER+i*DRIVER
		var race := player.race
		var car := player.car
		var s := car.systems
		if player.fx and i==0 and race.light!=frame[j+LIGHT] and frame[j+LIGHT]>0:
			player.fx.signal_light(frame[j+LIGHT]==3)
		race.light = int(frame[j+LIGHT])
		race.state = int(frame[j+STATE])
		race.time = frame[j+TIME]
		race.lap_start = frame[j+LAP_START]
		race.countdown = frame[j+COUNTDOWN]
		race.finish_age = frame[j+FINISH]
		race.lap_times = frame.slice(j+LAP_TIMES,j+LAP_TIMES+int(frame[j+LAPS]))
		race.field.completed = race.lap_times.size()
		player.level.clock = maxf(0,race.duration-race.countdown)+race.time+race.finish_age
		player.signs.tile = clampi(int(frame[j+SIGN]),-1,15)
		player.hud.info = MESSAGES[int(frame[j+MESSAGE])]
		car.gear = maxi(1,int(frame[j+GEAR]))
		car.reversing = frame[j+GEAR]==0
		car.handling.engine_load = clampf(frame[j+LOAD],0,100)
		car.handling.dial = frame[j+DIAL]
		car.rear_surface = int(frame[j+REAR])
		car.skidding = bool(frame[j+SKID])
		car.angular_velocity = Vector3.UP*frame[j+SPIN]
		player.weather.precipitation.section = int(frame[j+SLOT])
		var sky := player.weather
		if sky.bolt:
			var target := Vector3(frame[BX],frame[BY],frame[BZ])
			if frame[BOLT]>0 and (sky.remaining<=0 or target!=sky.target):
				sky.strike(target)
			sky.remaining = clampi(int(frame[BOLT]),0,Drive.Weather.BOLT_FRAMES)
			sky.bolt.visible = sky.remaining>0
			sky._draw_strike()
		player.jump = 0 if frame[j+AIR] else -1
		player.flipping = frame[j+AIR]==2
		car.flight.somersault = player.flipping
		car.flight.yaw = frame[j+YAW]
		car.flight.pitch = frame[j+PITCH]
		car.contacts = 0 if player.jump>=0 else 4
		s.tick = int(frame[TICK])
		s.energy = frame[j+ENERGY]
		s.launches = int(frame[j+LAUNCHES])
		if frame[j+RETURN_TIME]<0:
			player.returning = null
		else:
			if not player.returning or frame[j+CRASHES]>s.explosions:
				var origin := Vector3(frame[j+CRASH_X],frame[j+CRASH_Y],frame[j+CRASH_Z])
				var pose := Transform3D(car.basis,origin)
				player.returning = Drive.ReturnPath.new(pose,pose,-1,origin.y,player.fleet.return_curve)
				player.returning.water = bool(frame[j+WATER])
				player.returning.avalanche = bool(snow_mask & (1<<i))
				if not player.returning.avalanche:
					player.returning.blast = player.trails.explosions.impact(origin,player.returning.water)
			player.returning.elapsed = frame[j+RETURN_TIME]
			player.returning.released = frame[VEHICLES+BODY*i+VISIBLE]!=0
		s.explosions = int(frame[j+CRASHES])
		s.wreck_water = bool(frame[j+WATER])
		s.squashes = int(frame[j+SQUASHES])
	if frame[RESULTS] and not game.results.visible:
		game._show_results()
	game.players[0].race.auto_focus = int(frame[FOCUS])
	game.board.age = frame[AGE]
	game.board.start_time = frame[START]
	game.results.queue_redraw()

# Blend only continuous motion. A respawn or an explosion changes pose immediately.
func present(game, dt: float) -> void:
	blend = minf(1,blend+dt*RATE)
	var field: Race.Field = game.field
	if frame.size()==BLITZ_LENGTH and field.course.course_index==Drive.Level.GERMANY:
		var actor := field.course.get_node("Attractions") as Drive.Attractions
		var vehicles := frame.slice(TRAFFIC)
		for j in range(TRAFFIC,BLITZ_LENGTH,3):
			# Snap on recirculation instead of traversing the entire road.
			if absf(frame[j]-previous[j])<10:
				vehicles[j-TRAFFIC] = lerpf(previous[j],frame[j],blend)
				vehicles[j-TRAFFIC+1] = lerpf(previous[j+1],frame[j+1],blend)
		actor.convoy.receive(vehicles)
	for i in 6:
		var j := VEHICLES+i*BODY
		var node: Node3D = game.players[i].car if i<2 else field.cars[i]
		var to := Vector3(frame[j+X],frame[j+Y],frame[j+Z])
		var from := Vector3(previous[j+X],previous[j+Y],previous[j+Z])
		var snap := frame[j+VISIBLE]!=previous[j+VISIBLE] or to.distance_squared_to(from)>100
		var t := 1.0 if snap else blend
		node.position = from.lerp(to,t)
		node.rotation = Vector3(lerp_angle(previous[j+RX],frame[j+RX],t),
			lerp_angle(previous[j+RY],frame[j+RY],t),lerp_angle(previous[j+RZ],frame[j+RZ],t))
		if snap:
			node.reset_physics_interpolation()
		var velocity := Vector3(frame[j+VX],frame[j+VY],frame[j+VZ])
		var flat := bool(frame[j+FLAT])
		var turbo := bool(frame[j+TURBO])
		var rolling := Wheels.Roll.of(node)
		if rolling and snap:
			rolling.reset()
		if i<2:
			var driver: Drive = game.players[i]
			var car := driver.car
			car.linear_velocity = velocity
			car.systems.boosting = turbo
			car.systems.flattened_until = car.systems.tick+1 if flat else 0
			driver.flight_velocity = velocity
			driver.last_contact = to-Vector3.UP*car.height
			for w in 4:
				car.wheels[w].rotation.y = frame[j+STEER] if w<2 else 0.0
				if not rolling:
					car.rims[w].rotation.x = frame[j+WHEEL]
			driver._flat_model()
			if rolling:
				# Guest physics is disabled. Drive the artwork from the
				# interpolated positions, at the same rate as the snapshots.
				driver._model_pose(Transform3D.IDENTITY)
		else:
			field.bodies[i].velocity = velocity
			field.effects[i].flat = 1.0 if flat else 0.0
			field.effects[i].turbo = turbo
			if node.visible and not frame[j+VISIBLE] and not (snow_mask & (1<<i)):
				game.players[0].trails.explosions.impact(node.position,false)
			Drive.Squash.model(node,flat)
			for w in 4:
				var steer := frame[j+STEER] if w<2 else 0.0
				if rolling:
					node.get_child(w+1).set_meta("steering",Basis(Vector3.UP,steer))
				else:
					node.get_child(w+1).rotation = Vector3(frame[j+WHEEL],steer,0)
		node.visible = bool(frame[j+VISIBLE])
