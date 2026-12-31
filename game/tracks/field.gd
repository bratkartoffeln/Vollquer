extends RefCounted
## Six grid positions with driven rivals and a fallback for early imports.
const Moving = preload("moving.gd")
const Weather = preload("weather.gd")
const Trails = preload("trails.gd")
const Squash = preload("squash.gd")
const Contact = preload("contact.gd")
const Car = preload("../drive/kiesel.gd")
const Fleet = preload("fleet.gd")
const Level = preload("level.gd")
const Germany = preload("../classic/germany/course.gd")
const Hazard = preload("../classic/germany/reaction.gd")
const Line = preload("racing_line.gd")
const RivalFlight = preload("rival_flight.gd")
const Driver = preload("rival_driver.gd")
const Standing = preload("standing.gd")
var racers: Array[Standing] = []
var lap_limit := 3
var placed := 0
var race_clock := 0.0
var finish_times := PackedFloat64Array([-1,-1,-1,-1,-1,-1])
const RUN_OUT_PER_CAR := 0.4
const ReturnPath = preload("return_path.gd")
signal landing_sound(at: Vector3, rebound: float)
signal restart_sound(at: Vector3)
signal rail_sound(at: Vector3, closing: float)
signal hazard_sound(at: Vector3, kind: int)
signal pressed(at: Vector3, released: bool)
signal bump(at: Vector3, closing: float, axle_step: Vector3)
signal impact(at: Vector3, water: bool)
# Nominal racing-line progress for the initial rows and older imports.
const FIRST_ROW := -330*0.045
const GRID_BACK := 200*0.045
const ROW_SPACE := 180*0.045
const SIDE := 60*0.045
var grid_center := Vector3.INF
var bodies: Array[Contact.Body] = []
var lateral := PackedFloat32Array([0])
var motion_scale := 1.0
const TRAFFIC := [300,302,303,304,357]
var nearby_props: Array[Moving] = []
var nearby_traffic: Array[Moving] = []
var line: Line
const MERGE_OFFSET := 0.65
var divided_merges: Array[Line.Road] = []
var order: Array[int] = [0]
# Driver indices stay stable across rounds. Only the starting boxes move.
var boxes := PackedInt32Array([0,1,2,3,4,5])
var models: Array[int] = []
var cars: Array[Node3D] = []
var progress := PackedFloat64Array([0])
var speed := PackedFloat32Array([0])
var lane := PackedFloat32Array([0])
var course: Level
var duel_car: Car
# The right view integrates both humans and four opponents. The left
# view observes its own laps and uses the same cars for clearance.
var first_cpu := 1
var duel_field # The primary Field, only set on the second view.
var second_velocity := Vector3.INF
var second_elapsed := 0.0
signal second_contact(body: Contact.Body)
var return_curve := PackedByteArray()
var guard := PackedFloat32Array([0])
var profiles := PackedFloat32Array()
var completed := 0
var quarters := 0
# Oldest elimination first. The first entry always owns last place.
signal knockout(driver: int, point: Vector3)
var dropped: Array[int] = []
var dropped_at: Array[float] = []
var eliminated := false
var last_driver := -1
var pace := 1.0
var axles := PackedVector2Array()
# Windows 0x4225f0 and 0x42354d consume half a 36 Hz interval per pass.
const STEP := RivalFlight.STEP
var time_left := 0.0
var physics_ticks := 0
var decision_phase := 0.0
var decision_slot := 2

var route_random := Weather.Random.new(1)
var collision_random := Weather.Random.new(1)

class RoutePlan:
	# Windows +0x64 remembers one choice across junctions and laps.
	# Wheel contacts may change the travelled path without changing it.
	var alternate := false
	var mask := 0
	var lock_choice := false
	var last_gate := -1

class Reaction extends RoutePlan:
	var reaction: Hazard
	var measured_speed := 0.0
	var before_tick := Vector3.INF
	var travel_residual := Vector3.ZERO
	var before_heading := Vector3.ZERO
	var before_lift := 0.0
	var lift_from := 0.0
	var lift_to := 0.0
	var view_from := Vector3.INF
	var view_to := Vector3.INF
	var yaw_offset := 0.0
	var flat := 0.0
	var spring_time := -1.0
	var airtime := 0.0
	var snow: Moving
	var snow_start := Transform3D.IDENTITY
	var turbo := false
	var flight := RivalFlight.new()
	var returning: ReturnPath
	var driver: Driver
	var spare_turbo: Driver.Turbo
	var trailing := false
	var braking := false
	var slip_time := 0.0
	var section := -999
	var zone := 0
	var passing := -1
	var pass_lane := 0.0
	var traffic_limit := 0
	var passing_traffic := false

	func reacting() -> bool:
		return reaction!=null and reaction.active()

var effects: Array[Reaction] = [null]

# Windows stores the grid in map units, then integrates in metres.
# The factors at 0x41e170 and 0x42313e aren't reciprocals. Apply them
# once, before the next tyre reading, without moving the finish camera.
class GridBody:
	const Flight = preload("flight.gd")
	const SCALE := Flight.TRAVEL/Contact.UNIT
	var position: Vector3
	var heading: float
	var velocity := Vector3.ZERO
	var spin := 0.0
	var down := 0.0
	var airborne := false
	var moved := false
	var dx := 0.0
	var dz := 0.0

	func _init(node: Node3D, y: float, lift := 0.0) -> void:
		position = node.position
		position.y = y
		heading = node.rotation.y
		node.position.y = y+lift
		node.reset_physics_interpolation()

	func advance(node: Node3D, flight: Flight, motor: Car.Handling, lift: float, steps: int,
			level: Level, mass: float) -> void:
		for tick in steps:
			var forward := Vector3.FORWARD.rotated(Vector3.UP,heading)
			var previous := motor.grade
			flight._read_tyres(motor,position,heading,velocity.dot(forward))
			var road := flight.hill_mean()
			if not is_finite(road):
				return
			if not moved:
				var origin := Level.SurfaceGrid.ORIGIN*Level.SurfaceGrid.XZ
				var sign_x := -1 if flight.reflected else 1
				dx = (position.x+sign_x*origin)*(SCALE-1)
				dz = (position.z+origin)*(SCALE-1)
				moved = true
			if airborne:
				# 0x425f0e advances the nose until touchdown.
				motor.grade = previous
				if motor.grade.x<PI/4:
					motor.grade.x += Flight.NOSE_RATE
			else:
				# 0x442eb3 holds the brakes throughout the countdown.
				var grip := motor.traction(motor.road_mean)
				velocity = motor.motion(Flight.STEP,velocity,forward,spin,0,grip,true,motor.road_mean)
				spin = velocity.y
				velocity.y = 0
			heading += spin*Flight.STEP
			var shift := velocity*Flight.TRAVEL*Flight.STEP*Flight.projection(forward,motor.grade)
			# Retain subpixel motion below the precision of world coordinates.
			dx += shift.x
			dz += shift.z
			var prior := position
			position.x += dx
			position.z += dz
			dx -= position.x-prior.x
			dz -= position.z-prior.z
			if flight.rail_contact or not level.guardrails.repairs.is_empty():
				var hit := level.guardrails.strike(position,heading,flight.corners,mass,
						velocity*Flight.TRAVEL,spin,flight.rail_kmh,false,not flight.rail_contact,flight.contact_upper)
				if hit:
					position -= hit.normal*Contact.SEPARATION
					velocity = hit.velocity/Flight.TRAVEL
					spin = hit.spin
			down += Flight.GRAVITY
			position.y -= down*Flight.UNIT
			if position.y<road:
				position.y = road
				down = 0
				airborne = false
			elif position.y>road+Flight.CLEARANCE:
				airborne = true
		node.position = position+Vector3.UP*lift
		node.rotation = Vector3(-motor.grade.x,heading,-motor.grade.y)

var grid_cars: Array[GridBody] = []
var grid_steps := 0
# 0x420c3d caps the first movement interval at 10.8 ticks, while
# 0x420c8a uses the full elapsed millisecond count for the lights.
const FRAME_LIMIT := 10.8/36
var grid_delay := 0.0

func begin_grid(car: Car, solo: bool) -> void:
	if not grid_center.is_finite() or not car.handling or not car.flight.grid:
		return
	# 0x41d877 / 0x41d97f set +30 or +40. Body height is five
	# units above the tyre plane at rest (0x423ac2).
	var y := grid_center.y+(35 if solo else 25)*RivalFlight.UNIT
	grid_cars.resize(cars.size())
	grid_cars[0] = GridBody.new(car,y,car.height)
	# In split screen the other view handles its own player's car.
	for i in range(first_cpu,cars.size()):
		if effects[i].driver:
			grid_cars[i] = GridBody.new(cars[i],y)
			bodies[i].pose = cars[i].transform

# 0x42348b allows decisions after light tick 170. 0x442ae4 and
# 0x44241f still hold back engine force and turbo until green.
const PREPARE_TICKS := 30

func settle_grid(car: Car, elapsed: float, duration: float, skill: int, dt: float) -> void:
	if grid_cars.is_empty():
		return
	var clock := (elapsed-grid_delay)/STEP
	var end := (duration-grid_delay)/STEP
	var target := floori(clock+1e-6)
	var green := elapsed>=duration-1e-8
	# 0x420b80 waits for one full interval. Godot can sample the
	# lights more often. Keep the last command of a partial interval
	# for the frame that changes the lights, independent of render FPS.
	var ready := end-2*PREPARE_TICKS
	if not green and (dt<2*STEP-1e-8 or absf(clock-ready)<1e-6):
		var boundary := ready if clock<=ready+1e-6 else end
		target = clampi(2*floori(boundary/2+1e-6)-1,grid_steps,target)
	# 0x423503 advances the slot on odd passes. 0x42348b reads it
	# on even passes, using the light state of the incoming frame.
	# Long manual advances can span several commands in one call.
	var start := maxi(grid_steps,ceili(ready-2-1e-6))
	if elapsed<=duration-2*PREPARE_TICKS*STEP+1e-8:
		start = target
	if green:
		# The first even pass after red releases the engines. Remaining
		# whole and fractional steps belong to the running field, while
		# the displayed race clock restarts at zero (0x420cf6).
		target = 2*maxi(grid_steps/2+1,floori(end/2+1e-6))
		time_left = maxf(0,(clock-target)*STEP)
		decision_slot = (target/2)%cars.size()
	while grid_steps<target:
		var next := mini(target,2*(maxi(grid_steps,start)/2+1))
		_move_grid(car,next-grid_steps)
		grid_steps = next
		if next>start and next%2==0 and not (green and next==target):
			var slot := (next/2)%cars.size()
			if slot>=first_cpu and grid_cars[slot]:
				navigate(slot,course)
				var motion := grid_cars[slot].velocity*motion_scale
				effects[slot].measured_speed = grid_cars[slot].velocity.dot(_heading(slot,cars[slot]))
				_decide(slot,course,car,skill,motion)

func _move_grid(car: Car, steps: int) -> void:
	grid_cars[0].advance(car,car.flight,car.handling,car.height,steps,course,bodies[0].mass)
	for i in range(first_cpu,cars.size()):
		if grid_cars[i]:
			var effect := effects[i]
			grid_cars[i].advance(cars[i],effect.flight,effect.driver.motor,0,steps,course,bodies[i].mass)
			bodies[i].pose = cars[i].transform

func release_grid(car: Car, skill: int) -> void:
	if grid_cars.is_empty():
		return
	car.before_position = car.position
	car.systems.last_road = car.position
	car.linear_velocity = grid_cars[0].velocity*motion_scale
	car.angular_velocity = Vector3.UP*grid_cars[0].spin
	car.reset_wheels(0)
	for i in range(first_cpu,cars.size()):
		if grid_cars[i]:
			bodies[i].velocity = grid_cars[i].velocity*motion_scale
			bodies[i].spin = grid_cars[i].spin
			_project(i)
			effects[i].measured_speed = grid_cars[i].velocity.dot(_heading(i,cars[i]))
			_command(i,2*STEP,i==decision_slot,course,car,skill,true)
	decision_slot = (decision_slot+1)%cars.size()
	grid_cars.clear()

static func vehicle(fleet: Fleet, slot: int, ghost := false) -> Node3D:
	var node := Node3D.new()
	var rolling := fleet.lighting!=null and not ghost
	if rolling:
		node.set_meta("wheel_roll",Fleet.Wheels.Roll.new())
	node.set_meta("tread_points",fleet.tread_points(slot))
	var lift := fleet.visual_lift(slot*5,ghost)
	node.set_meta("hub_height",Fleet.HUB_HEIGHT+lift if fleet.physical else fleet.spec(slot).radius)
	for j in 5:
		var index := slot*5+j
		var part: Node3D = fleet.tandem(index) if rolling and index in [43,44] else fleet.part(index,ghost)
		part.position = fleet.visual_mount(index,ghost)
		if j==0:
			part.set_meta("flat_base",fleet.mount(slot*5)+Vector3.UP*lift)
		if j>0:
			part.set_meta("tread",fleet.tread(slot*5+j))
		part.set_meta("mount",part.position)
		part.set_meta("base_mount",part.position)
		part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		if ghost:
			(part as MeshInstance3D).transparency = 0.58
		node.add_child(part)
	return node

func setup(level: Level, fleet: Fleet, player: int, solo: bool, skill := 0, second := -1,
		prepared_line: Line = null) -> void:
	course = level
	grid_center = level.start_center()
	return_curve = fleet.return_curve
	# Drive builds the gates for this viewport just before the race starts.
	line = prepared_line if prepared_line else Line.new(level.route,level)
	# At some merges the PLC gate spans both arms. Its centre may be
	# inside the island between them (Japan), outside the SRF pavement.
	for road in line.roads:
		if not road.bit or road.exit>=level.gate_edges.size():
			continue
		var gate := road.points[-1]
		var edge := level.gate_edges[road.exit].slide(Vector3.UP)*MERGE_OFFSET
		if level.sector_at(gate)<0 and level.sector_at(gate+edge)>=0 and level.sector_at(gate-edge)>=0:
			divided_merges.append(road)
	var split: Array[int] = []
	if second>=0:
		first_cpu = 2
		if solo:
			split = [player,second]
		else:
			split = fleet.split_grid(player,second,skill)
	var count := first_cpu if solo else 6
	if fleet.physical:
		fleet.handling.prepare(count,first_cpu)
		motion_scale = Car.Handling.TRAVEL
	if level.surface_grid and level.surface_grid.slot_count and fleet.physical:
		for i in count:
			racers.append(Standing.new(level.surface_grid.slot_count))
	progress[0] = FIRST_ROW-ROW_SPACE*floorf(boxes[0]/2.0)
	models.append(player)
	for model in fleet.names.size():
		var base := 5*model
		axles.append(Vector2(fleet.offsets[base].z-fleet.offsets[base+1].z,
				fleet.offsets[base+3].z-fleet.offsets[base].z))
	bodies.append(Contact.Body.new(fleet,player))
	cars.append(null)
	if count==1:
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
	for i in range(1,count):
		var id: int = split[i] if second>=0 else fleet.opponent(player,skill,i)
		var rival := vehicle(fleet,id)
		level.add_child(rival)
		cars.append(rival)
		models.append(id)
		bodies.append(Contact.Body.new(fleet,id))
		lateral.append(0)
		order.append(i)
		progress.append(FIRST_ROW-ROW_SPACE*floorf(boxes[i]/2.0))
		speed.append(0)
		lane.append(-SIDE if boxes[i]%2 else SIDE)
		guard.append(0)
		var state := Reaction.new()
		state.flight.configure(fleet.meshes[id*5].get_aabb(),level)
		state.flight.mass = bodies[i].mass
		state.flight.rail_sound.connect(rail_sound.emit)
		if i<first_cpu:
			effects.append(state)
			continue
		if level.course_index==Level.GERMANY:
			state.reaction = Hazard.new()
		state.driver = make_driver(fleet,id,skill)
		if not state.driver:
			state.spare_turbo = Driver.Turbo.new()
		effects.append(state)
		rival.transform = grid_pose(level,lane[i],progress[i])
		bodies[i].pose = rival.transform
	order.sort_custom(func(a,b): return boxes[a]<boxes[b])

func make_driver(fleet: Fleet, id: int, skill: int) -> Driver:
	if not fleet.physical or course.lookahead.size()!=6 or course.driving_profiles.size()!=99 \
			or course.preferences.size()!=11 or course.gate_edges.size()!=course.route.size()+course.side_route.size():
		return null
	var driver := Driver.new()
	driver.setup(fleet.handling,id,course)
	driver.motor.steering_length = fleet.steering_length(id)
	driver.motor.select_class(skill)
	return driver

func grid_pose(level: Level, side: float, distance := FIRST_ROW) -> Transform3D:
	var last := level.route.size()-1
	var pose := line.pose(distance,side)
	if last>=0 and last<level.recovery_angles.size():
		var basis := Basis(Vector3.UP,level.recovery_angles[last])
		var target := level.route[0]-basis.z*distance+basis.x*side
		# 0x41d85a and 0x41d962 use one straight grid for the full field
		# and the centred time trial. Keep the finish camera at gate one.
		if grid_center.is_finite() and distance<=FIRST_ROW:
			target = grid_center+basis.z*(GRID_BACK+FIRST_ROW-distance)+basis.x*side
			pose = Transform3D(basis,target)
		elif (target-pose.origin).slide(Vector3.UP).length()<0.75:
			pose = Transform3D(basis,Vector3(target.x,pose.origin.y,target.z))
	if not level.is_inside_tree():
		return pose
	var ray := PhysicsRayQueryParameters3D.create(pose.origin+Vector3.UP*3,pose.origin-Vector3.UP*3,1)
	var hit := level.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit and hit.normal.y>0.45:
		pose.origin = hit.position
		return pose
	if distance!=FIRST_ROW:
		return pose
	return Transform3D(Basis(Vector3.UP,level.angles[0]),level.points[0]+Basis(Vector3.UP,level.angles[0]).x*side)

func rating(i: int, key: int) -> float:
	return 0.65 if profiles.is_empty() else profiles[(i-1)*6+key]

# Earlier imports lack the signed SRF slots. Use projected gates only there.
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

static func speed_zone(level: Level, section: int) -> int:
	return level.speed_limit(section)

# At the sawmill both tyre strips overlap for the first four gates.
# A wheel can report the other arm before the divider. Honour the
# chosen lane until then. Beyond the divider the actual tyres win.
func _steering_slot(effect: Reaction) -> int:
	var slot := effect.flight.steering_slot
	if course.course_index==Level.GERMANY and effect.lock_choice:
		for branch: int in [Germany.SAWMILL,Germany.SERVICES]:
			if branch>=line.roads.size():
				continue
			var fork := line.roads[branch]
			var step := absi(slot)-fork.first
			if step>=1 and step<=(6 if branch==Germany.SERVICES else 4):
				return -absi(slot) if effect.mask & fork.bit else absi(slot)
	return slot

func navigate(i: int, level: Level) -> void:
	var effect := effects[i]
	var section := line.steering_section(_steering_slot(effect),progress[i],effect.mask)
	if section==effect.section:
		return
	effect.section = section
	effect.zone = speed_zone(level,section)
	if not effect.driver and models[i]<level.preferences.size():
		plan_route(effect,section,level.preferences[models[i]])

# 0x4134f8 checks the table on every driving command. A slow car can
# reconsider its choice, a fast one can skip the decision gate entirely.
func plan_route(plan: RoutePlan, section: int, preference: float) -> void:
	var level := course
	var gate := absi(section)
	var first := gate
	if level.course_index==Level.GERMANY:
		# A car at full boost can cross several of the 6 m gates
		# between commands. Decide once when passing the marker.
		first = maxi(plan.last_gate+1,gate-3)
		plan.last_gate = gate
	for k in range(0,level.decisions.size()-2,3):
		if level.decisions[k]<first or level.decisions[k]>gate:
			continue
		plan.lock_choice = level.decisions[k+2]!=0
		# 0x413558 draws even for the fixed 0 and 100 percent entries.
		plan.alternate = take_side(level.decisions[k+1],preference,route_random.draw())
		# A decision inside a fork applies only to upcoming junctions.
		for road in line.roads:
			if road.bit and road.first+1>gate:
				if plan.alternate:
					plan.mask |= road.bit
				else:
					plan.mask &= ~road.bit
		break

# 0x41345c resolves the current fork before reading a new decision.
# 0x413631 uses the new plan immediately only outside a divided gate.
func plan_bearings(plan: RoutePlan, section: int, driver: Driver) -> void:
	var divided := line.side_gates[absi(section)] != null
	var alternate := plan.alternate
	var locked := plan.lock_choice
	plan_route(plan,section,driver.profile[4])
	if not divided:
		alternate = plan.alternate
	var mask := (1<<(line.roads.size()-1))-1 if alternate else 0
	driver.bearings(course,line,section,mask,locked)

# Keep progress and checkpoint numbering on the shared line. Only the
# kinematic path needs to pass through the open half of a divided gate.
func _lane_point(distance: float, mask: int) -> Vector3:
	var d := fposmod(distance,line.length)
	var point := line.at(distance,mask)
	for road in divided_merges:
		var j := road.exit
		var incoming := road if mask & road.bit else line.main
		var before := road.lengths[-2] if mask & road.bit else line.lengths[j-1]
		var after := line.lengths[j+1]
		if d<before or d>after:
			continue
		var gate := line.points[j]
		var edge := course.gate_edges[j].slide(Vector3.UP)
		var side := signf((incoming.at(before)-gate).dot(edge))
		var weight := inverse_lerp(before,line.lengths[j],d) if d<line.lengths[j] else inverse_lerp(after,line.lengths[j],d)
		return point+edge*(side*weight*MERGE_OFFSET)
	return point

func _move_progress(i: int, meters: float) -> void:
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

func _road_pose(i: int) -> Transform3D:
	var mask := effects[i].mask
	if divided_merges.is_empty():
		return line.pose(progress[i],0,mask)
	var at := _lane_point(progress[i],mask)
	var ahead := _lane_point(line.move(progress[i],4,mask),mask)
	var prior := _lane_point(line.move(progress[i],-4,mask),mask)
	return Transform3D(Basis.looking_at(ahead-prior),at)

func travel(i: int, meters: float) -> void:
	_move_progress(i,meters)
	var pose := _road_pose(i)
	pose.origin += pose.basis.x*lane[i]
	cars[i].transform = pose
	_align(i)

func _align(i: int) -> void:
	var effect := effects[i]
	effect.flight.align_to_road(cars[i])
	cars[i].rotate_y(effect.yaw_offset)
	if effect.spring_time>=0:
		cars[i].position.y += Squash.lift(effect.spring_time)

# Early imports lack steering commands. Ease these cars back onto the line.
func _recover_heading(i: int, dt: float) -> void:
	var body := bodies[i]
	var effect := effects[i]
	if body.spin==0 and effect.yaw_offset==0:
		return
	var traction := 9.81
	var target := clampf(-effect.yaw_offset*4,-3,3)
	body.spin = move_toward(body.spin,target,dt*traction*body.mass/Contact.INERTIA*3)
	effect.yaw_offset = wrapf(effect.yaw_offset+body.spin*dt,-PI,PI)
	if absf(effect.yaw_offset)<0.0001 and absf(body.spin)<0.001:
		effect.yaw_offset = 0
		body.spin = 0

func _lane_axes(i: int) -> Basis:
	# A tilted body on a ramp or landing is no longer parallel to the route.
	var flight := effects[i].flight
	if flight.ramp>=0 or flight.recovery>0:
		return _road_pose(i).basis
	return cars[i].basis.orthonormalized().rotated(Vector3.UP,-effects[i].yaw_offset)

func _run_up(i: int, level: Level, prior: Vector3, dt: float, road_height := NAN) -> void:
	var local := fposmod(progress[i],line.length)
	var mask := effects[i].mask
	var flight := effects[i].flight
	var road := line.road_at(local,mask)
	var node := cars[i]
	var axes := _lane_axes(i)
	var along := -axes.z.slide(Vector3.UP).normalized()
	var planar := along*speed[i]+axes.x*lateral[i]/motion_scale
	var index: int = road.ramps.get(road.segment(local),-1)
	var driver := effects[i].driver
	if flight.bounce_time>=0:
		# The rebound already supplies the height and vertical velocity.
		# A second crest simulation would replace the arc mid-bounce.
		if flight.bounce_gap>RivalFlight.CLEARANCE:
			flight.hill_ground = node.position.y-flight.bounce_gap
			var down := flight.bounce_rate+flight.GRAVITY*flight.bounce_time/flight.STEP
			var grade := driver.motor.grade if driver else Vector2(flight.rebound_pitch(-node.rotation.x),-node.rotation.z)
			flight.launch(flight.CREST,node,planar,down,node.rotation.y,grade.x,grade.y,bodies[i].spin)
			flight.hill_sector = road.sector(road.segment(local))
	elif level.volcano_crossing and index==0 and driver and speed[i]<0 and flight.ramp<0 \
			and not is_finite(road_height) and flight.codes.count(21)==4 and flight.hill_mean()<prior.y:
		# Rolling back off the landing, all tyres see the lower road
		# beyond suspension reach. The line between the two lips is air.
		# Keep horizontal motion and let the normal crossing resolve the fall.
		var grade := driver.motor.grade
		node.position.y = prior.y
		flight.launch(index,node,planar,0.0,node.rotation.y,grade.x,grade.y,bodies[i].spin)
	elif index>=0 or flight.ramp>=0:
		flight.reset_hill()
		flight.run_up(level,index,node,prior,planar,bodies[i].spin,dt,driver.motor if driver else null)
	elif driver:
		var heading := atan2(node.basis.z.x,node.basis.z.z)
		var spin := bodies[i].spin
		var kmh := absf(planar.dot(-node.basis.z.slide(Vector3.UP).normalized()))*3.6
		var lifted: bool
		if dt==STEP and flight.previous_road.is_equal_approx(prior) and is_finite(flight.rail_kmh):
			# The original integrates height after motion (0x42286b)
			# against the same four samples taken before it (0x4226c6).
			lifted = flight.hill_step(road_height,flight.rail_kmh,flight.hill_compact!=flight.tyre_compact)
			flight.hill_compact = flight.tyre_compact
		else:
			lifted = flight.crest(prior,node.position,heading-spin*dt,heading,kmh,dt)
		# After a sampled landing the route blend can sit well above the
		# four probes. The integrated height already includes suspension
		# lift. Adding that lift to the route can produce a second hop.
		if lifted or (flight.recovery>0 and flight.landed_on_grid and is_finite(flight.hill_y)
				and absf(road_height-prior.y)<=flight.STEP_UP+flight.CLEARANCE):
			node.position.y = flight.hill_y
		else:
			node.position.y += flight.hill_lift()
		if lifted:
			var grade := driver.motor.grade
			flight.launch(flight.CREST,node,planar,flight.hill_rate,heading,grade.x,grade.y,spin)
			flight.hill_sector = road.sector(road.segment(local))
	if flight.jump>=0:
		effects[i].yaw_offset = 0

func _air_step(i: int, level: Level, dt: float, pursuit := false) -> void:
	var node := cars[i]
	var effect := effects[i]
	var flight := effect.flight
	var prior := node.position
	effect.measured_speed = flight.forward_speed(flight.velocity,flight.elapsed)
	if not effect.driver and effect.spare_turbo:
		effect.spare_turbo.advance(dt,false,0.4)
		effect.turbo = effect.spare_turbo.active
	var outcome := flight.fly(level,node,dt)
	if not racers.is_empty():
		_observe(i,flight.road_slots,true,pursuit,true)
	speed[i] = flight.velocity.length()
	var direction := line.direction(progress[i],effect.mask).slide(Vector3.UP).normalized()
	var step := (node.position-prior).dot(direction)
	progress[i] = line.move(progress[i],step,effect.mask)
	if outcome==RivalFlight.FLYING:
		return
	if outcome in [RivalFlight.MISSED,RivalFlight.WATER]:
		_crash(i,outcome==RivalFlight.WATER)
		return
	# Convert the world motion back to the new sector without steering
	# the car onto the centre line or cancelling drift and angular speed.
	var pose := _road_pose(i)
	var along := -pose.basis.z.slide(Vector3.UP).normalized()
	progress[i] = line.move(progress[i],(node.position-pose.origin).dot(along),effect.mask)
	pose = _road_pose(i)
	along = -pose.basis.z.slide(Vector3.UP).normalized()
	var facing := -node.basis.z.slide(Vector3.UP).normalized()
	effect.yaw_offset = along.signed_angle_to(facing,Vector3.UP)
	speed[i] = flight.velocity.dot(along)
	lateral[i] = flight.velocity.dot(pose.basis.x)*motion_scale
	bodies[i].spin = flight.spin
	lane[i] = (node.position-pose.origin).dot(pose.basis.x)
	pose.origin += pose.basis.x*lane[i]
	flight.rejoin(node,pose,effect.yaw_offset)
	if effect.driver:
		effect.driver.motor.road_phase = 1.0
		if is_finite(flight.touchdown_pitch):
			effect.driver.motor.grade = Vector2(flight.touchdown_pitch,flight.bank)
	landing_sound.emit(node.position,flight.bounce_rate)
	bodies[i].down = flight.bounce_rate*flight.UNIT/flight.STEP

func covered(i: int, car: Car) -> bool:
	var at := cars[i].position if i else car.position
	if duel_field:
		for j in range(duel_field.first_cpu,duel_field.cars.size()):
			if duel_field.cars[j].visible and Squash.near(at,duel_field.cars[j].position):
				return true
	if is_instance_valid(duel_car) and duel_car.visible and Squash.near(at,duel_car.position):
		return true
	for j in order:
		if i==j:
			continue
		var other: Node3D = cars[j] if j else car
		if other.visible and Squash.near(at,other.position):
			return true
	return false

func _flatten(i: int) -> void:
	var effect := effects[i]
	if effect.flat>0:
		return
	effect.flat = Squash.DURATION
	Squash.model(cars[i],true)
	pressed.emit(cars[i].position,false)

func _spring(i: int, dt: float, car: Car) -> void:
	var effect := effects[i]
	if effect.spring_time>=0:
		effect.spring_time += dt
		if effect.spring_time>=Squash.POP_TIME:
			effect.spring_time = -1
	if effect.flat<=0:
		return
	effect.flat -= dt
	if effect.flat>0:
		return
	if covered(i,car):
		effect.flat = dt
		return
	effect.flat = 0
	Squash.model(cars[i],false)
	if effect.flight.jump<0 and effect.airtime<=0:
		effect.spring_time = 0
	pressed.emit(cars[i].position,true)

# The imported tracks visit one grid slot per 36 Hz step. On Germany
# the gates are about half as far apart. Sample two opponents per step,
# retaining their grid order and the actual duration of a manoeuvre.
func _command_interval() -> int:
	return 3 if course and course.course_index==Level.GERMANY and cars.size()==6 else cars.size()

func decisions(dt: float) -> int:
	decision_phase += dt*Driver.Turbo.RATE
	var due := 0
	while decision_phase>=1-1e-8:
		decision_phase -= 1
		due |= 1<<decision_slot
		var interval := _command_interval()
		if interval<cars.size():
			var other := (decision_slot+interval)%cars.size()
			if other>=first_cpu:
				due |= 1<<other
		decision_slot = (decision_slot+1)%cars.size()
	return due

# During a somersault the nose of the model points backwards for half
# a turn. Traffic still uses the heading in the horizontal plane.
func _heading(i: int, node: Node3D) -> Vector3:
	if i>=first_cpu:
		var flight := effects[i].flight
		if flight.jump>=0:
			return flight.horizontal_forward(flight.elapsed)
	return -node.basis.z.slide(Vector3.UP).normalized()

# Keep the preferred side tied to the model across grid changes.
func _preferred_side(i: int) -> float:
	var side := signf(Driver.LINES[models[i]].x)
	return -side if course.reflected else side

# The third sight target is normally four gates (24 m) ahead. Before
# a ramp or a narrow fork, return to the driving line while there is room.
func _passing_lane(i: int, car: Car, driver: Driver, speed_mps: float) -> float:
	var effect := effects[i]
	effect.traffic_limit = 0
	effect.passing_traffic = false
	var room := INF
	for gate in [driver.origin,driver.gates[0],driver.gates[1],driver.gates[2]]:
		room = minf(room,gate.left.distance_to(gate.right)*.5)
	if driver.gates[2].mid.distance_to(driver.origin.mid)>31 or room<1.6 \
			or effect.section<0 or effect.returning or effect.flight.jump>=0:
		effect.passing = -1
		return 0
	var d := progress[i]
	var axes := _lane_axes(i)
	var center := line.at(d,effect.mask)
	var preferred := _preferred_side(i)
	var mirror := -1.0 if course.reflected else 1.0
	var turn := angle_difference(driver.origin.heading,driver.gates[2].heading)
	var home := mirror*Driver.racing_offset(models[i],room,mirror*turn)
	var nearest := INF
	var leader := -1
	var across := 0.0
	var left := -room
	var right := room
	var hold := false
	var passing_side := INF
	for j in order:
		if i==j:
			continue
		var other: Node3D = car if j==0 else (duel_car if j==1 and first_cpu==2 else cars[j])
		if not other.visible:
			continue
		var gap := wrapf(progress[j]-d,-line.length*.5,line.length*.5)
		if gap< -23 or gap>54:
			continue
		var delta := other.position-center
		if absf(delta.y)>2.8 or absf(delta.dot(axes.x))>room+4:
			continue
		var side := lane[j] if j>=first_cpu else (other.position-line.at(progress[j])).dot(axes.x)
		# Allow a fast chaser to pull out earlier. Check the same closing
		# speed behind us before cutting across another car's path.
		var pace_mps := speed[j] if j>=first_cpu else -(other as Car).linear_velocity.dot(axes.z)/motion_scale
		var closing := speed_mps-pace_mps
		var reach := clampf(speed_mps*1.1+closing*.85,24,54)
		if gap< -clampf(6-closing*.85,8,23) or gap>reach:
			continue
		# Follow the chosen side if the leader drifts across the gap.
		# Release it once the rear axle is clear or the leader pulls away.
		if j==effect.passing and (gap<12 or closing> -2):
			hold = true
			passing_side = side
			if gap>4 and absf(effect.pass_lane-side)<2.9:
				effect.pass_lane = clampf(side+signf(effect.pass_lane-side)*3.65,-room,room)
		# Reserve the occupied lane even when the cars have not yet
		# drawn level. A third car must not pull across either of them.
		var offset := absf(side-lane[i])
		if gap<4 or (gap<12 and offset>1.65) or (closing>3 and offset>2.65):
			if side<lane[i] or (is_equal_approx(side,lane[i]) and preferred>0):
				left = maxf(left,side+2.72)
			else:
				right = minf(right,side-2.72)
		elif gap<nearest and offset<=2.65 and (closing> -2 or gap<16):
			leader = j
			nearest = gap
			across = side
	if not hold or (leader>=0 and nearest<14 and leader!=effect.passing):
		effect.passing = -1
		if leader>=0:
			# When both cars start on the centre line, leave the leader
			# its preferred side instead of aiming for the same gap.
			var dir := -_preferred_side(leader) if leader>=first_cpu else preferred
			if absf(lane[i]-across)>.65:
				dir = signf(lane[i]-across)
			if across+dir*3.1<left or across+dir*3.1>right:
				dir = -dir
			if across+dir*2.52>=left and across+dir*2.52<=right:
				effect.passing = leader
				passing_side = across
				effect.pass_lane = across+dir*3.65
	var goal := effect.pass_lane if effect.passing>=0 else home
	if left>right:
		return clampf(lane[i],-room,room)
	return _motorway_lane(i,axes,center,speed_mps,clampf(goal,left,right),left,right,passing_side)

# Only the German drivers call _passing_lane. Use the same positions as
# the contact test, keeping the space already reserved by nearby rivals.
func _motorway_lane(i: int, axes: Basis, center: Vector3, pace: float, goal: float,
		left: float, right: float, passing_side := INF) -> float:
	var actor := course.get_node_or_null("Attractions")
	if not actor or not actor.traffic_active():
		return goal
	# Each interval stores lateral edges and the safe following speed
	# in world m/s. Keep gaps between vehicles, including a free middle
	# lane. A car already alongside also blocks crossing to its far side.
	var occupied: Array[Vector3] = []
	var reflect := Vector3(-1 if course.reflected else 1,Germany.Y,1)
	var half := bodies[i].bounds.size*.5
	var mask := effects[i].mask
	for slot in actor.count:
		var block = actor.blocks[slot]
		if not block.vehicle:
			continue
		var at: Vector3 = block.vehicle.position*reflect
		var gap := -(at-center).dot(axes.z)
		var closing: float = pace*motion_scale-block.motor.speed
		var length: float = block.half.z+half.z
		if gap< -length-3 or gap>length+clampf(22+closing*1.9,18,88):
			continue
		if (block.vehicle.basis.z*reflect).dot(axes.z)>-.8:
			continue
		var d := line.move(progress[i],gap,mask)
		var offset := at-line.at(d,mask)
		var side := offset.dot(axes.x)
		if absf(offset.y)>2.6 or absf(side)>11:
			continue
		var clearance: float = block.half.x+half.x+.65
		var lo := side-clearance
		var hi := side+clearance
		if gap<length+2:
			if lane[i]<side:
				hi = INF
			else:
				lo = -INF
		if hi<=left or lo>=right:
			continue
		var safe: float = block.motor.speed+maxf(0,gap-length-4)*.64
		occupied.append(Vector3(lo,hi,safe if gap>=length+2 else -1.0))
	if occupied.is_empty():
		return goal
	var effect := effects[i]
	if effect.passing>=0 and is_finite(passing_side):
		occupied.append(Vector3(passing_side-2.65,passing_side+2.65,-1))
	# The best reachable point is the requested line or an interval
	# endpoint. If boxed in, follow the fastest available queue.
	var best := goal
	var limit := -INF
	var cost := INF
	var candidates := PackedFloat64Array([goal,clampf(lane[i],left,right),left,right])
	for span in occupied:
		candidates.append(span.x)
		candidates.append(span.y)
	for target in candidates:
		if target<left or target>right:
			continue
		var safe := INF
		for span in occupied:
			if target>span.x and target<span.y:
				safe = minf(safe,span.z)
		var effort := absf(target-goal)+.55*absf(target-lane[i])
		if safe>limit or (safe==limit and effort<cost):
			best = target
			cost = effort
			limit = safe
	if limit<0:
		return clampf(lane[i],left,right)
	if is_finite(limit):
		effect.traffic_limit = maxi(1,roundi(limit*3.6/motion_scale))
	effect.passing_traffic = not is_equal_approx(best,goal)
	return best

func aim_driver(i: int, driver: Driver, car: Car, difficulty: int, speed_mps: float, motion: Vector3) -> void:
	var node: Node3D = cars[i] if i else car
	var facing := _heading(i,node)
	if i>=first_cpu and course.course_index==Level.GERMANY:
		var offset := _passing_lane(i,car,driver,speed_mps)
		# The grid and the last straight share gates. Only a car coming
		# around the loop ramp has already covered the previous lap.
		var merge := 0.0
		if progress[i]>.5*line.length:
			var d := wrapf(progress[i],-.5*line.length,.5*line.length)+Germany.VILLAGE*Germany.MAP_SCALE
			if d> -100 and d<145:
				merge = smoothstep(-100,-80,d)*(1.0-smoothstep(29,145,d))
		driver.aim(node.position,facing,course,difficulty,speed_mps,motion,INF,Vector2.ZERO,0.0,
				offset,effects[i].passing>=0 or effects[i].passing_traffic,merge)
		return
	var front := node.position+facing*axles[models[i]].x
	var nearest := INF
	var delta := Vector2.ZERO
	var side := 0.0
	# 0x4141ea visits grid slots in order and measures the horizontal
	# centre distance. Only the subsequent bearing uses the two axles.
	for j in cars.size():
		if i==j or not order.has(j):
			continue
		var other: Node3D = cars[j] if j else car
		if j==1 and first_cpu==2:
			other = duel_car
		# The player body is frozen during a manually integrated jump.
		if not other.visible:
			continue
		# 0x42313e..0x423226 publish the centre and axles of one
		# car at a time. At 0x4234b7 later slots still show the pose
		# from the previous movement, even after a physical contact.
		var pending := i>=first_cpu and j>i and effects[j].before_tick.is_finite()
		var center := effects[j].before_tick if pending else other.position
		var projected := i>=first_cpu and j<first_cpu and bodies[j].contact_time>0
		if projected:
			center = bodies[j].pose.origin
		var offset := center-node.position
		var gap := Vector2(offset.x,offset.z).length()
		if gap>=nearest:
			continue
		nearest = gap
		var heading := effects[j].before_heading if pending else _heading(j,other)
		if projected:
			heading = -bodies[j].flat().z
		var rear := center-heading*axles[models[j]].y
		delta = Vector2(rear.x-front.x,rear.z-front.z)
		side = effects[j].driver.side if j and effects[j].driver else 0.0
	driver.aim(node.position,facing,course,difficulty,speed_mps,motion,nearest,delta,side)

# Seven ordinary motorway gates already span 52.5 m. A real launch
# has a single gap of at least 24 m between take-off and landing.
static func _launch_ahead(driver: Driver) -> bool:
	var previous := driver.origin.mid
	for i in 5:
		var next := driver.gates[i].mid
		if previous.distance_squared_to(next)>=24*24:
			return true
		previous = next
	return false

# Let the driver use sight distance and throttle through ordinary bends.
# Keep the tight 62 km/h entry loop, signed side-road limits and full-gas
# markers. Traffic can still impose a lower target after this decision.
static func autobahn_target(driver: Driver, zone: int, section: int) -> int:
	if _launch_ahead(driver):
		return 150
	return 0 if section>0 and zone>=90 and zone<500 else zone

func _decide(i: int, level: Level, car: Car, difficulty: int, grid_motion := Vector3.INF) -> void:
	var effect := effects[i]
	var driver := effect.driver
	var flying := effect.flight.jump>=0
	var motion := effect.flight.velocity*motion_scale
	if grid_motion.is_finite():
		motion = grid_motion
	elif effect.before_tick.is_finite():
		# 0x423109..0x42328b measures the path including the shift
		# at a contact. The outgoing velocity is for the next step.
		motion = cars[i].position-effect.before_tick+effect.travel_residual
	elif not flying:
		var axes := _lane_axes(i)
		motion = -axes.z.slide(Vector3.UP).normalized()*speed[i]*motion_scale+axes.x*lateral[i]
	plan_bearings(effect,effect.section,driver)
	var forward := effect.measured_speed
	aim_driver(i,driver,car,difficulty,absf(forward),motion)
	driver.motor.class_speed *= pace
	# 0x413ed6 gates braking on signed forward speed, even in reverse.
	var zone := effect.zone
	if level.course_index==Level.GERMANY:
		zone = autobahn_target(driver,zone,effect.section)
	if effect.traffic_limit and (not zone or effect.traffic_limit<zone):
		zone = effect.traffic_limit
	driver.zone_command(zone,forward)
	if Squash.reversed_ai(effect.flat,difficulty):
		driver.steering *= -1
	driver.manoeuvre(effect.section,forward,_command_interval(),flying,level.reflected)

# 0x4427b3 and 0x442e23 cut throttle and apply full brake only after
# the deadline. The second viewport keeps its own clock but shares rank.
func finish_brake(i: int, elapsed: float) -> bool:
	if duel_field:
		return duel_field.finish_brake(1,elapsed)
	# _drive can run in the same step as _observe, before _rank sorts order.
	var place := racers[i].finished if not racers.is_empty() else 0
	if place==0:
		place = order.find(i)+1
	return elapsed>RUN_OUT_PER_CAR*(order.size()-place)+1e-9

# 0x4234b7 reads the field after motion and contacts. The engine and
# steering gain still use the longitudinal speed saved at 0x40e60d.
func _command(i: int, dt: float, decide: bool, level: Level, car: Car, skill: int, green := false) -> void:
	var effect := effects[i]
	var driver := effect.driver
	var node := cars[i]
	var fire := false
	if finish_times[i]>=0:
		driver.backing = false
		driver.steering = 0 if effect.flight.jump>=0 else 100*line.run_out_steer(
				node.transform,progress[i],effect.mask,effect.measured_speed,bodies[i].spin)
		driver.brake = 100 if finish_brake(i,race_clock-time_left-finish_times[i]) else 0
		driver.motor.auto_finish = true
		driver.throttle = 0.0 if driver.brake else 1.0
	elif decide or green:
		# 0x41487c and 0x4148ba suppress steering and new boost in
		# flight, after the driver has measured the lane and set the gas.
		if decide:
			if effect.section==-999:
				navigate(i,level)
			_decide(i,level,car,skill)
		if effect.flight.jump<0:
			fire = driver.request(effect.section,driver.brake>0,effect.flat>0,effect.zone==500 and skill==0,
					level.preferences[models[i]])
	driver.turbo.advance(dt,fire,driver.motor.refill_rate()/Driver.Turbo.RATE,driver.motor.phase)
	effect.turbo = driver.turbo.active
	# 0x4232f1..0x42334c samples the rear axle after contact, even
	# when the saved speed still describes forward travel.
	var facing := _heading(i,node)
	var rear := node.position-facing*axles[models[i]].y
	var backwards := driver.motor.rearward(rear,facing,effect.measured_speed,level.reflected)
	driver.engine_step(dt,effect.measured_speed,backwards)
	# 0x43d6f6 transforms the two front groups in the horizontal plane.
	var turn := Basis(Vector3.UP,-driver.motor.wheel_display*deg_to_rad(40) if effect.flat<=0 else 0.0)
	for wheel in [1,2]:
		node.get_child(wheel).set_meta("steering",turn)
		node.get_child(wheel).basis = turn

# A contact or a late turn can send the body down the other road.
# The shared entrance is still a choice. Beyond it the two rear SRF
# probes identify the occupied arm, even if the driver planned another.
func _follow_branch(i: int, point: Vector3) -> void:
	var effect := effects[i]
	var flight := effect.flight
	var slot := _steering_slot(effect)
	if slot==Level.SurfaceGrid.NO_SLOT or flight.road_slots.size()!=4 or flight.landing_samples>0:
		return
	if flight.road_slots[0]!=slot or flight.road_slots[1]!=slot:
		return
	for road in line.roads:
		if not road.bit or absi(slot)<=road.first+1 or absi(slot)>road.exit:
			continue
		if (slot<0)==bool(effect.mask & road.bit):
			return
		var sector := slot-1
		if slot<0:
			sector = road.offset+absi(slot)-road.first-2
			if sector>=road.offset+road.points.size()-2:
				return
			effect.mask |= road.bit
		else:
			effect.mask &= ~road.bit
		progress[i] = line.distance_at(sector,point,progress[i])
		return

# The racing gates describe the driver's view. A wide bend can still
# support all four tyres well beyond a gate. Only fall back to the
# route width when the road samples cannot establish a drivable plane.
func _road_height(flight: RivalFlight, prior_y: float, forward: float) -> float:
	if not flight.grid or flight.ramp>=0:
		return NAN
	var height := flight.hill_mean()
	if absf(height-prior_y)>RivalFlight.height_range(absf(forward)*3.6):
		return NAN
	return height

# Resolve the driven body in the horizontal plane. The route supplies
# progress, road height and the usable width, not the steering angle.
func _move_ground(i: int, dt: float, level: Level) -> void:
	var effect := effects[i]
	var driver := effect.driver
	var node := cars[i]
	var body := bodies[i]
	var axes := _lane_axes(i)
	var along := -axes.z.slide(Vector3.UP).normalized()
	var facing := -node.basis.z.slide(Vector3.UP).normalized()
	var velocity := along*speed[i]+axes.x*lateral[i]/motion_scale
	effect.measured_speed = velocity.dot(facing)
	if effect.flight.ramp>=0:
		driver.motor.grade = Vector2(effect.flight.pitch,effect.flight.bank)
	var chute := Germany.chute(level,effect.flight.steering_slot) if level.course_index==Level.GERMANY else Vector3.ZERO
	var lock := driver.motor.lock_angle
	if chute!=Vector3.ZERO:
		velocity = Germany.slide(velocity,chute,dt)
		driver.motor.lock_angle *= Germany.CHUTE_STEER
	elif level.course_index==Level.GERMANY and driver.motor.slot in [5,8] and progress[i]>.5*line.length:
		# The two long-wheelbase CPU vehicles need more steering
		# through the 180-degree loop. Restore the normal lock on exit.
		var approach := wrapf(progress[i],-.5*line.length,.5*line.length)+Germany.VILLAGE*Germany.MAP_SCALE
		if approach> -110 and approach< -20:
			driver.motor.lock_angle *= 1.0+.48*smoothstep(-110,-90,approach)*(1.0-smoothstep(-40,-20,approach))
	var result := driver.integrate(dt,velocity,facing,body.spin,pace)
	driver.motor.lock_angle = lock
	body.spin = result.y
	result.y = 0
	effect.braking = driver.locked and velocity.dot(facing)>2
	var prior := node.position
	# Driven cars already move from the true contact point. Only height
	# needs to blend back to the route after a landing or respawn.
	if effect.flight.recovery>0:
		effect.flight.offset = Vector3.UP*effect.flight.offset.y
	# Only the travelled distance is projected. Store the unprojected
	# velocity for the following drive step and for takeoff.
	var displacement := result*(motion_scale*dt)
	if driver.motor.grade!=Vector2.ZERO:
		var nose := facing.rotated(Vector3.UP,body.spin*dt)
		displacement *= RivalFlight.projection(nose,driver.motor.grade)
	var goal := prior+displacement
	# Subtracting two float32 world positions loses the direction of
	# short movements. Retain the low bits before contacts shift the car.
	effect.travel_residual = displacement-(goal-prior)
	var step := displacement.dot(along)
	# Inside and outside wheels cover different distances on a bend.
	# Account for the previous step's residual along the centre line.
	var center := _lane_point(progress[i],effect.mask)
	step += clampf((prior-center).dot(along),-absf(step),absf(step))
	_move_progress(i,step)
	var height := _road_height(effect.flight,prior.y,effect.measured_speed)
	if is_finite(height):
		_follow_branch(i,goal)
	var pose := _road_pose(i)
	var ahead := -pose.basis.z.slide(Vector3.UP).normalized()
	var right := pose.basis.x
	var side := (goal-pose.origin).dot(right)
	speed[i] = result.dot(ahead)
	lateral[i] = result.dot(right)*motion_scale
	if is_finite(height):
		if effect.flight.recovery<=0 and effect.spring_time<0 and not effect.flight.on_rebound():
			pose.origin.y = height
	elif not effect.flight.on_rebound() and not (effect.flight.ramp>=0 and is_finite(effect.flight.bottom)):
		# A sampled ramp supplies its own height until the last driven
		# step. Its gate points towards the landing, so clamping to that
		# width can erase sideways momentum before takeoff. Physical
		# rails still resolve in _collide, including on the approach.
		var local := fposmod(progress[i],line.length)
		var road := line.road_at(local,effect.mask)
		var j := road.segment(local)
		var next := road.exit if j+2==road.points.size() else road.sector(j+1)
		var from_width := level.gate_edges[road.sector(j)].slide(Vector3.UP).length()
		var to_width := level.gate_edges[next].slide(Vector3.UP).length()
		var weight := inverse_lerp(road.lengths[j],road.lengths[j+1],local)
		var limit := maxf(2,lerpf(from_width,to_width,weight)-0.45)
		var edge := clampf(side,-limit,limit)
		if edge!=side:
			var correction := clampf(edge-side,-dt*5,dt*5)
			if lateral[i]*side>0:
				correction = move_toward(correction,edge-side,dt*absf(lateral[i]))
				lateral[i] = 0
			goal += right*correction
			side += correction
	lane[i] = side
	effect.yaw_offset = wrapf(ahead.signed_angle_to(facing,Vector3.UP)+body.spin*dt,-PI,PI)
	pose.origin.x = goal.x
	pose.origin.z = goal.z
	node.transform = pose
	_align(i)
	# The landing blend may keep pitch and roll, but the road's change
	# of heading is already included in yaw_offset on each driven step.
	if effect.flight.recovery>0:
		var actual := -node.basis.z.slide(Vector3.UP).normalized()
		node.rotate_y(actual.signed_angle_to(facing,Vector3.UP)+body.spin*dt)
	effect.flight.settle(node,dt,prior.y)
	if effect.spring_time<0:
		_run_up(i,level,prior,dt,height)
	body.down = (prior.y-node.position.y)/dt

func advance(dt: float, level: Level, car: Car, difficulty: int, pursuit: bool,
		player_flight := Vector3.INF, player_elapsed := 0.0) -> Vector3:
	race_clock += dt
	time_left += dt
	if car.visible:
		var distance := line.project(car.position,progress[0])
		if racers.is_empty():
			track_player(distance)
		else:
			progress[0] = distance
			if time_left<STEP-1e-9:
				_observe(0,car.flight.road_slots,false,pursuit,player_flight.is_finite())
	if cars.size()==1:
		if not racers.is_empty() and car.visible and time_left>=STEP-1e-9:
			_observe(0,car.flight.road_slots,true,pursuit,player_flight.is_finite())
		time_left = fposmod(time_left,STEP)
		return player_flight
	if first_cpu==2 and duel_car.visible:
		progress[1] = line.project(duel_car.position,progress[1])
		if not racers.is_empty() and time_left<STEP-1e-9:
			_observe(1,duel_car.flight.road_slots,false,pursuit,second_velocity.is_finite())
	# A player can cross the finish line between two rival updates.
	if time_left<STEP-1e-9 and car.visible:
		_rank(pursuit)
	while time_left>=STEP-1e-9:
		time_left = maxf(0,time_left-STEP)
		physics_ticks += 1
		# Rivals have moved to the next 72 Hz boundary. Jolt still
		# exposes each human at the beginning of this physics tick.
		var contact_time := maxf(0,dt-time_left)
		player_flight = _step(level,car,difficulty,pursuit,player_flight,player_elapsed,contact_time)
		if player_flight.is_finite() and order.size()>1:
			car.flight.redirect(bodies[0].spin,player_elapsed)
		if pursuit and order.size()==1:
			break
	# Keep display positions separate from collision and road queries.
	# Never blend across the hidden part of a return to the course.
	var weight := clampf(time_left/STEP,0,1)
	for i in range(first_cpu,cars.size()):
		var effect := effects[i]
		var point := cars[i].position
		if effect.driver:
			var target := Vector2.INF
			if cars[i].visible and not (effect.returning or effect.snow or effect.flat>0 \
					or effect.flight.somersault or effect.reacting()):
				if effect.flight.jump>=0:
					target = Vector2(-cars[i].rotation.x,-cars[i].rotation.z)
				elif effect.driver.motor.shell_grade.is_finite() or absf(speed[i])>0.1 or absf(lateral[i])>0.1:
					target = effect.driver.motor.grade
			effect.driver.motor.suspend(target,dt)
		effect.lift_from = effect.lift_to
		effect.view_from = effect.view_to
		if not effect.before_tick.is_finite() or not cars[i].visible:
			effect.lift_from = 0
			effect.lift_to = 0
			effect.view_from = point
			effect.view_to = point
		else:
			effect.lift_to = lerpf(effect.before_lift,effect.flight.display_clearance(point.y),weight)
			effect.view_to = effect.before_tick.lerp(point,weight)
			if not effect.view_from.is_finite():
				effect.view_from = effect.before_tick
	return player_flight

func display_lift(i: int, fraction: float) -> float:
	if i==1 and first_cpu==2 and is_instance_valid(duel_car) and duel_car.handling:
		return duel_car.flight.ride_lift(duel_car.handling.road_phase)
	return lerpf(effects[i].lift_from,effects[i].lift_to,fraction)

func display_motor(i: int) -> Car.Handling:
	if i==1 and first_cpu==2 and is_instance_valid(duel_car):
		return duel_car.handling
	var driver := effects[i].driver
	return driver.motor if driver else null

func display_position(i: int, fraction: float) -> Vector3:
	var effect := effects[i]
	if not effect.view_to.is_finite():
		return cars[i].position
	return effect.view_from.lerp(effect.view_to,fraction)

func _step(level: Level, car: Car, difficulty: int, pursuit: bool, player_flight: Vector3,
		player_elapsed: float, contact_time: float) -> Vector3:
	var dt := STEP
	var now := physics_ticks*STEP
	var due := decisions(dt)
	var driver_slots := 0
	var hidden_returns := 0
	if not racers.is_empty() and car.visible:
		_observe(0,car.flight.road_slots,true,pursuit,player_flight.is_finite())
	if first_cpu==2 and not racers.is_empty() and duel_car.visible:
		_observe(1,duel_car.flight.road_slots,true,pursuit,second_velocity.is_finite())
	# Racing position changes during overtaking. Body updates still
	# visit the original grid slots in order (0x42262f..0x4228f4).
	for i in range(first_cpu,cars.size()):
		if not order.has(i):
			continue
		var node := cars[i]
		effects[i].before_tick = node.position if node.visible else Vector3.INF
		effects[i].travel_residual = Vector3.ZERO
		effects[i].before_heading = _heading(i,node)
		effects[i].before_lift = effects[i].flight.display_clearance(node.position.y)
		guard[i] -= dt
		var effect := effects[i]
		if effect.reacting():
			_reaction_step(i,dt)
			continue
		if effect.driver and not effect.returning:
			var driver := effect.driver
			var flying := effect.flight.jump>=0 or effect.airtime>0
			var forward := speed[i]*cos(effect.yaw_offset)-lateral[i]*sin(effect.yaw_offset)/motion_scale
			if effect.flight.jump>=0:
				forward = effect.flight.forward_speed(effect.flight.velocity,effect.flight.elapsed)
			if effect.snow and due & (1<<i):
				driver.heading_error = 0
				driver.manoeuvre(effect.section,forward,_command_interval(),true,level.reflected)
			if not flying and effect.flight.grid:
				var heading := atan2(node.basis.z.x,node.basis.z.z)
				effect.flight.tyres(driver.motor,node.position,heading,forward,dt)
				if not racers.is_empty():
					_observe(i,effect.flight.road_slots,true,pursuit)
			elif not effect.flight.grid:
				driver.motor.road_mean = driver.motor.surfaces[driver.surface]
			var traction := driver.traction()
			effect.slip_time = maxf(0,effect.slip_time-dt)
			if not flying and driver.motor.pull>=traction:
				effect.slip_time = 30.0/72
			if effect.braking:
				effect.slip_time = 10.0/72
			var pedal := driver.brake*0.01 if driver.reverse_gear else driver.throttle
			driver.motor.rev(dt,forward,pedal,flying,effect.slip_time>0 and not flying,driver.reverse_gear)
		if effect.returning:
			if effect.returning.released:
				_return_step(i,car,dt)
			else:
				hidden_returns |= 1<<i
			continue
		_spring(i,dt,car)
		if effect.snow:
			effect.airtime -= dt
			node.transform = effect.snow.avalanche_pose(effect.snow_start,Moving.AVALANCHE_TIME-effect.airtime)
			if effect.airtime<=1e-8:
				_crash(i)
			continue
		if effect.driver:
			driver_slots |= 1<<i
		var flight := effect.flight
		if flight.jump>=0:
			_air_step(i,level,dt,pursuit)
			continue
		if level.course_index==Level.GERMANY and effect.driver and finish_times[i]<0 \
				and effect.driver.needs_recovery(progress[i],dt):
			_crash(i)
			continue
		# Keep the last driven section while crossing a lower road.
		navigate(i,level)
		flight.recovery = maxf(0,flight.recovery-dt*3)
		if effect.driver:
			_move_ground(i,dt,level)
			continue
		# Early imports lack gate widths and driver tables.
		var d := progress[i]
		var f := line.direction(d,effect.mask)
		var ahead := line.direction(line.move(d,25,effect.mask),effect.mask)
		var corner := clampf(1-f.dot(ahead),0,1)
		var target := pace*(22+4*difficulty+6*rating(i,2))*(1-0.65*corner*rating(i,3)-ahead.y*rating(i,4))
		var brake := 0
		if effect.zone==500:
			target = maxf(target,pace*(22+4*difficulty+6*rating(i,2)))
		elif effect.zone>0:
			target = minf(target,effect.zone/3.6)
			brake = clampi(int((speed[i]*3.6-effect.zone)*0.5),0,50)
		var offset := 2.3*sin(now*0.68+i*4.0)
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
		if Squash.reversed_ai(effect.flat,difficulty):
			target_side *= -1
		var clear := corner<0.015 and effect.flat<=0 and not following and not brake
		var braking := finish_times[i]>=0 and finish_brake(i,race_clock-time_left-finish_times[i])
		effect.spare_turbo.advance(dt,clear and finish_times[i]<0,0.4)
		effect.turbo = effect.spare_turbo.active
		if effect.turbo:
			target += 8
		if braking:
			target = 0
			lateral[i] = 0
		else:
			lateral[i] = move_toward(lateral[i],target_side,dt*22)
			lane[i] = clampf(lane[i]+dt*lateral[i],-3.5,3.5)
		effect.braking = (brake>0 or target<speed[i]-2) and speed[i]>3
		speed[i] = move_toward(speed[i],target,dt*(10+14*rating(i,0)+brake*0.2))
		var prior := node.position
		_recover_heading(i,dt)
		travel(i,speed[i]*dt*motion_scale)
		flight.settle(node,dt)
		bodies[i].down = (prior.y-node.position.y)/dt
		if effect.spring_time<0:
			_run_up(i,level,prior,dt)
	# Query the completed physics step, including falling cars in
	# higher grid slots. Newly crashed cars start on the next step.
	if hidden_returns:
		for i in range(first_cpu,cars.size()):
			if hidden_returns & (1<<i):
				_return_step(i,car,dt)
	player_flight = _collide(car,player_flight,dt,player_elapsed,contact_time)
	for i in range(first_cpu,cars.size()):
		if driver_slots & (1<<i) and not effects[i].returning:
			_command(i,dt,(due & (1<<i))!=0,level,car,difficulty)
	_rank(pursuit)
	return player_flight

func _observe(i: int, probes: PackedInt32Array, tick: bool, pursuit: bool, airborne := false) -> void:
	var racer := racers[i]
	racer.observe(probes,tick,airborne)
	if not pursuit and not racer.finished and racer.laps>=lap_limit:
		placed += 1
		racer.finished = placed
		finish_times[i] = race_clock if i==0 else race_clock-time_left

func lap_complete() -> bool:
	if racers.is_empty():
		return progress[0]>=line.length*(completed+1)
	return racers[0].laps>completed

func _ahead(a: int, b: int) -> bool:
	var first := racers[a]
	var second := racers[b]
	if first.finished!=second.finished:
		return first.finished>0 and (second.finished==0 or first.finished<second.finished)
	var gap := first.score()-second.score()
	return a<b if gap==0 else gap>0

func _lap(i: int) -> int:
	if racers.is_empty():
		return maxi(0,floori(progress[i]/line.length))
	return racers[i].laps

func _rank(pursuit: bool) -> void:
	if racers.is_empty():
		order.sort_custom(func(a,b): return progress[a]>progress[b])
	elif physics_ticks>=Standing.GRID_TICKS or placed:
		order.sort_custom(_ahead)
	if not pursuit or order.size()<=1:
		return
	last_driver = order.back()
	# 0x423590 counts the active cars below the highest lap. When
	# two are still behind, either of them can still save their place.
	var highest := 0
	var behind := 0
	var loser := -1
	for i in order:
		highest = maxi(highest,_lap(i))
	for i in order:
		if _lap(i)<highest:
			behind += 1
			loser = i
			if behind>1:
				return
	if behind!=1:
		return
	order.erase(loser)
	dropped.append(loser)
	dropped_at.append(race_clock)
	last_driver = order.back() if order.size()>1 else -1
	if loser:
		cars[loser].hide()
		effects[loser].returning = null
		if effects[loser].reaction:
			effects[loser].reaction.clear()
	else:
		eliminated = true
	knockout.emit(loser,cars[loser].position if loser else Vector3.ZERO)

func pursuit_place(i: int) -> int:
	var out := dropped.find(i)
	return models.size()-out if out>=0 else order.find(i)+1

func pursuit_result(place: int) -> int:
	if place==1 and order.size()==1:
		return order[0]
	var index := models.size()-place
	return dropped[index] if index>=0 and index<dropped.size() else -1

func _rival_occupies(j: int, path: ReturnPath) -> bool:
	var effect := effects[j]
	var pushed := effect.reaction!=null and effect.reaction.action==Hazard.PUSH
	return cars[j].visible and not effect.snow and not pushed and path.near(cars[j].position)

func _driver_occupies(driver: Car, path: ReturnPath) -> bool:
	return driver.visible and not driver.carried_by_snow and path.near(driver.position-Vector3.UP*driver.height)

func occupied(i: int, path: ReturnPath, car: Car) -> bool:
	# Active avalanche effects (car +0x35c) do not block a release,
	# even during the first 31 frames while the model is visible.
	if duel_field:
		for j in range(duel_field.first_cpu,duel_field.cars.size()):
			if duel_field._rival_occupies(j,path):
				return true
	if is_instance_valid(duel_car) and _driver_occupies(duel_car,path):
		return true
	for j in order:
		if i==j:
			continue
		if j==0:
			if _driver_occupies(car,path):
				return true
		elif j>=first_cpu and _rival_occupies(j,path):
			return true
	return false

func _return_step(i: int, car: Car, dt: float) -> void:
	var effect := effects[i]
	var path := effect.returning
	var was_placed := path.placed()
	var node := cars[i]
	var held := not path.released and path.elapsed+dt>=ReturnPath.DURATION-1e-8 and occupied(i,path,car)
	if path.advance(dt,held):
		restart_sound.emit(node.position)
	node.transform = path.pose()
	if not path.released:
		return
	if not node.visible:
		node.show()
		node.reset_physics_interpolation()
	if not path.placed():
		return
	if not was_placed:
		effect.flight.steering_slot = line.return_slot(course,path.target)
		progress[i] = line.distance_at(path.target,path.road.origin,progress[i])
		var road := line.road_for_sector(path.target)
		effect.mask |= road.bit
		if not road.bit:
			effect.mask &= ~line.road_at(fposmod(progress[i],line.length),effect.mask).bit
		effect.section = -999
		effect.view_to = node.position
		node.reset_physics_interpolation()
	if path.landed():
		var pose := line.pose(progress[i],0,effect.mask)
		lane[i] = clampf((node.position-pose.origin).dot(pose.basis.x),-3.5,3.5)
		effect.flight.rejoin(node,line.pose(progress[i],lane[i],effect.mask))
		effect.flight.steering_slot = line.return_slot(course,path.target)
		path.touchdown(effect.flight,node.position.y)
		effect.returning = null
		guard[i] = 1.0

func _crash(i: int, water := false) -> void:
	var effect := effects[i]
	if effect.reaction:
		effect.reaction.clear()
	var local := fposmod(progress[i],line.length)
	var road := line.road_at(local,effect.mask)
	var j := road.segment(local)
	var source := road.sector(j)
	if effect.flight.hill_sector>=0:
		source = effect.flight.hill_sector
	elif effect.flight.jump>=0 and effect.flight.jump!=RivalFlight.CREST:
		source = line.ramp_sector(effect.flight.jump)
	var slot := effect.flight.steering_slot
	var target := line.return_target(course,slot,source)
	# At the shared entrance the signed section can already select the
	# second gate on the side road, before its first exclusive sector.
	if slot==Level.SurfaceGrid.NO_SLOT and road.bit and j==0 and effect.flight.jump<0:
		target = road.offset+1 if road.points.size()>3 else road.exit
	target = line.clear_return(course,target,null,0,bodies[i].bounds)
	var result = course.placement(target,null,0,bodies[i].bounds)
	if result==null:
		target = -1
		result = line.pose(progress[i],0,effect.mask)
	var center_y: float = course.centers[target].y if target>=0 else result.origin.y
	effect.returning = ReturnPath.new(cars[i].transform,result,target,center_y,return_curve,course)
	effect.returning.water = water
	if effect.snow:
		effect.returning.after_avalanche(Moving.AVALANCHE_TIME-effect.airtime,effect.snow_start.origin.y)
	else:
		impact.emit(cars[i].position,water)
	if target>=0:
		effect.returning.approach = course.centers[target]+Vector3.UP*ReturnPath.RISE
	effect.flight.clear()
	effect.yaw_offset = 0
	bodies[i].spin = 0
	effect.airtime = 0
	effect.flat = 0
	effect.spring_time = -1
	Squash.model(cars[i],false)
	effect.braking = false
	effect.passing = -1
	effect.slip_time = 0
	effect.snow = null
	if effect.driver:
		effect.driver.reset()
	else:
		effect.spare_turbo.interrupt()
	effect.turbo = false
	cars[i].hide()
	guard[i] = 0
	speed[i] = 0
	lateral[i] = 0

# The contacts happen after the field has published its velocity for
# this step. Update the contact body as well as next step's lane speeds.
func _attraction(i: int) -> void:
	var effect := effects[i]
	var reaction := effect.reaction
	match reaction.action:
		Hazard.EXPLODE:
			bodies[i].active = false
			_crash(i)
			return
		Hazard.FLAT:
			_flatten(i)
		Hazard.SLOW:
			speed[i] *= Hazard.SLOW_FACTOR
			lateral[i] *= Hazard.SLOW_FACTOR
			effect.measured_speed *= Hazard.SLOW_FACTOR
			bodies[i].velocity *= Vector3(Hazard.SLOW_FACTOR,1,Hazard.SLOW_FACTOR)
		Hazard.PUSH, Hazard.TURN:
			speed[i] = 0
			lateral[i] = 0
			effect.measured_speed = 0
			bodies[i].active = false
			bodies[i].velocity = Vector3.ZERO
			bodies[i].spin = 0
			bodies[i].down = 0
			effect.passing = -1
			effect.braking = false
			effect.slip_time = 0
			effect.turbo = false
			if effect.driver:
				effect.driver.reset()
			else:
				effect.spare_turbo.interrupt()
			return
	reaction.clear()

func _reaction_step(i: int, dt: float) -> void:
	var effect := effects[i]
	var reaction := effect.reaction
	var node := cars[i]
	var prior := node.position
	node.transform = reaction.advance(dt,course)
	if reaction.action==Hazard.TURN:
		# The body slides down the road while its heading reverses.
		var delta := node.position-prior
		_move_progress(i,-delta.dot(_road_pose(i).basis.z))
		var road := _road_pose(i)
		lane[i] = (node.position-road.origin).dot(road.basis.x)
		bodies[i].pose = node.transform
	if not reaction.finished():
		return
	if reaction.action==Hazard.PUSH:
		_crash(i)
		return
	# Keep the reversed heading in road coordinates. The normal driver
	# can now steer away from the rail and turn back towards its gates.
	var ahead := -_road_pose(i).basis.z.slide(Vector3.UP).normalized()
	effect.yaw_offset = ahead.signed_angle_to(_heading(i,node),Vector3.UP)
	effect.flight.clear(true)
	effect.flight.steering_slot = roundi(course.surface_grid.contact(node.position,course.reflected,true).z)
	reaction.clear()

func react(i: int, kind: int, actor: Moving = null) -> void:
	var effect := effects[i]
	if kind in [301,302,305]:
		var flight := effect.flight
		if flight.jump>=0:
			return
		var node := cars[i]
		var axes := _lane_axes(i)
		var heading := atan2(node.basis.z.x,node.basis.z.z)
		var grade := effect.driver.motor.grade if effect.driver else Vector2(-node.rotation.x,-node.rotation.z)
		if kind==302:
			hazard_sound.emit(node.position,kind)
		flight.strike(heading,bodies[i].spin,grade,collision_random if kind==302 else null)
		flight.jump = RivalFlight.CREST
		flight.height = node.position.y
		flight.velocity = -axes.z.slide(Vector3.UP).normalized()*speed[i]+axes.x.slide(Vector3.UP)*lateral[i]/motion_scale
		flight.drop = flight.rate
		flight.elapsed = 0
		flight.hill_sector = course.sector_at(node.position)
		effect.yaw_offset = 0
		return
	effect.flight.reset_hill()
	guard[i] = 1.5
	match kind:
		303:
			_flatten(i)
		304,357:
			hazard_sound.emit(cars[i].position,kind)
			effect.snow = actor
			effect.snow_start = cars[i].transform
			effect.airtime = Moving.AVALANCHE_TIME
		300:
			_crash(i)

# Share one broad phase between the rivals on the detailed courses.
# Keep the imported order and the exact per-car distance tests below.
func _nearby(level: Level, obstacles: bool) -> void:
	nearby_props.clear()
	nearby_traffic.clear()
	var pack := AABB(cars[first_cpu].position,Vector3.ZERO)
	for i in range(first_cpu+1,cars.size()):
		pack = pack.expand(cars[i].position)
	var props := pack.grow(10.01)
	var traffic := pack.grow(40.01)
	for actor in level.actors:
		if actor.kind>=150 and actor.kind<=154:
			if actor.prop_tick and not actor.thrown and props.has_point(actor.position):
				nearby_props.append(actor)
		elif obstacles and actor.kind in TRAFFIC:
			# The funnel must also clear the flags for cars that left it.
			if actor.kind==302 or traffic.has_point(actor.obstacle_position()):
				nearby_traffic.append(actor)

func hazards(level: Level, weather: Weather, trails: Trails, tick: int) -> void:
	if cars.size()<=first_cpu:
		return
	var attractions := level.get_node_or_null("Attractions") if level.course_index==Level.GERMANY else null
	var props := level.actors
	var traffic := level.actors
	if level.rounded_roads:
		_nearby(level,weather.enabled)
		props = nearby_props
		traffic = nearby_traffic
	for i in order:
		if i<first_cpu:
			continue
		var node := cars[i]
		var effect := effects[i]
		var box := bodies[i].bounds
		var fired := effect.turbo and not effect.trailing
		effect.trailing = effect.turbo
		if models[i]==3:
			var turbo := effect.driver.turbo if effect.driver else effect.spare_turbo
			var active := effect.turbo and effect.returning==null and effect.flat<=0
			trails.lights(node.get_child(0),active,turbo.charge if turbo else 100.0)
		if effect.returning:
			trails.interrupt(i)
			if effect.returning.take_burst():
				trails.recovery(node,0.0,level.reflected,effect.returning.elapsed-ReturnPath.CUE)
			continue
		if effect.reacting():
			trails.interrupt(i)
			continue
		var flying := effect.flight.jump>=0
		if finish_times[i]<0 and guard[i]<=0 and node.visible and effect.airtime<=0:
			if not flying:
				if attractions and weather.enabled:
					attractions.rival(self,i,box)
					if effect.reaction.action!=Hazard.NONE:
						_attraction(i)
						if effect.returning or effect.reacting():
							trails.interrupt(i)
							continue
				for prop in props:
					if prop.kind>=150 and prop.kind<=154 and prop.position.distance_squared_to(node.position)<100:
						if prop.scatter(node.transform,bodies[i].hull,bodies[i].velocity,bodies[i].spin,bodies[i].axle_step):
							bodies[i].spin += prop.yaw_impulse
			if not flying and weather.enabled and weather.hit(node.transform,box):
				react(i,301 if weather.bolt else 305)
				trails.explosions.strike(node.position)
			elif weather.enabled and (not flying or level.course_index==5):
				for actor in traffic:
					if flying and not actor.rolling_rock:
						continue
					if actor.kind not in TRAFFIC or (actor.kind!=302 and actor.obstacle_position().distance_squared_to(node.position)>1600):
						continue
					if actor.vehicle_contact(node,node.transform,box):
						react(i,actor.kind,actor)
						break
		var driving := node.visible and effect.airtime<=0
		var touching := driving and effect.flight.jump<0 and not effect.flight.tyres_clear()
		if touching and effect.flat<=0:
			trails.rival(i,node,tick,bodies[i].velocity,bodies[i].spin,
				effect.flight.codes,effect.braking or effect.slip_time>0)
		else:
			trails.interrupt(i)
		if not driving:
			continue
		if effect.flat>0:
			if effect.flight.jump<0:
				trails.soot(node.position,tick)
		else:
			if touching and effect.driver:
				var motor := effect.driver.motor
				trails.dust(node.transform,box,tick,motor.rear_code,absf(speed[i])*3.6,
					effect.flight.landing_dust,fired,node.get_child(0))
				effect.flight.landing_dust = false
			if effect.turbo:
				trails.turbo(node.transform,box,tick,node.get_child(0),bodies[i].velocity)

func _project(i: int) -> void:
	var node := cars[i]
	var body := bodies[i]
	var flight := effects[i].flight
	var axes := _lane_axes(i)
	var delta := body.pose.origin-node.position
	if effects[i].driver:
		# Preserve the actual separation and world heading for the next
		# contact pass, even when both bodies span a sector boundary.
		_move_progress(i,-delta.dot(axes.z))
		var pose := _road_pose(i)
		var along := -pose.basis.z.slide(Vector3.UP).normalized()
		var facing := -node.basis.z.slide(Vector3.UP).normalized()
		effects[i].yaw_offset = along.signed_angle_to(facing,Vector3.UP)
		node.position = body.pose.origin
		lane[i] = (node.position-pose.origin).dot(pose.basis.x)
		speed[i] = body.velocity.dot(along)/motion_scale
		lateral[i] = body.velocity.dot(pose.basis.x)
		return
	lane[i] = clampf(lane[i]+delta.dot(axes.x),-3.5,3.5)
	var height := node.position.y
	travel(i,-delta.dot(axes.z))
	if flight.ramp>=0:
		node.position.y = height
	body.pose = node.transform
	axes = _lane_axes(i)
	speed[i] = -body.velocity.dot(axes.z)/motion_scale
	lateral[i] = body.velocity.dot(axes.x)

func _collide(car: Car, player_flight := Vector3.INF, dt := RivalFlight.RAIL_STEP,
		player_elapsed := 0.0, contact_time := 0.0) -> Vector3:
	if order.size() < 2:
		return player_flight
	bodies[0].read_player(car,player_flight*motion_scale,player_elapsed,contact_time)
	if first_cpu==2:
		bodies[1].read_player(duel_car,second_velocity*motion_scale,second_elapsed,contact_time)
	for i in range(first_cpu,cars.size()):
		var body := bodies[i]
		var node := cars[i]
		var effect := effects[i]
		body.active = node.visible and not effect.returning and effect.airtime<=0 and effect.flat<=0 and not effect.reacting()
		body.pose = node.transform
		if effects[i].flight.jump>=0:
			body.velocity = effects[i].flight.velocity*motion_scale
			body.spin = effects[i].flight.spin
			var flight := effects[i].flight
			if flight.somersault:
				body.pose.basis = Basis(Vector3.UP,flight.yaw+flight.spin*flight.elapsed)
			body.down = (flight.drop+flight.GRAVITY*flight.elapsed/flight.STEP)*flight.UNIT/flight.STEP
		else:
			var axes := _lane_axes(i)
			var forward := -axes.z.slide(Vector3.UP).normalized()
			body.velocity = forward*speed[i]*motion_scale+axes.x*lateral[i]
			if body.active and car.handling:
				var yaw := atan2(node.basis.z.x,node.basis.z.z)
				var hit := effects[i].flight.ground_rail(course,effects[i].before_tick,node.position,yaw,
						body.velocity,body.spin,effects[i].measured_speed,dt,effects[i].spring_time)
				if hit:
					body.pose.origin -= hit.normal*Contact.SEPARATION
					body.velocity = hit.velocity
					body.spin = hit.spin
					_project(i)
					rail_sound.emit(node.position,hit.closing)
	var player_hit := false
	var second_hit := false
	# Keep the world-space offsets when resolving contacts with multiple cars.
	for iteration in 4:
		var changed := 0
		for i in bodies.size():
			for j in range(i+1,bodies.size()):
				var pinned := Contact.pinned(bodies[i],bodies[j]) if iteration==0 else null
				if Contact.resolve(bodies[i],bodies[j],iteration==0):
					if bodies[i].impact>0:
						bump.emit(bodies[i].point,bodies[i].impact,(bodies[i].axle_step+bodies[j].axle_step)*0.5)
					changed |= (1<<i)|(1<<j)
				if pinned:
					pinned.active = false
					if pinned==bodies[0]:
						car.squash()
					elif first_cpu==2 and pinned==bodies[1]:
						duel_car.squash()
					else:
						_flatten(i if pinned==bodies[i] else j)
		if not changed:
			break
		if changed & 1:
			player_hit = true
		if first_cpu==2 and changed & 2:
			second_hit = true
		for i in range(first_cpu,bodies.size()):
			if not (changed & (1<<i)):
				continue
			var node := cars[i]
			var body := bodies[i]
			var flight := effects[i].flight
			if flight.jump>=0:
				node.position = body.pose.origin
				flight.redirect(body.spin,flight.elapsed)
				flight.velocity = body.velocity.slide(Vector3.UP)/motion_scale
				speed[i] = flight.velocity.length()
				continue
			_project(i)
	# 0x4231be and 0x4231e2 include separation from all contacts.
	for body in bodies:
		body.sample_axles()
	if second_hit:
		second_contact.emit(bodies[1])
	if player_hit:
		if player_flight.is_finite():
			car.position = bodies[0].pose.origin+Vector3.UP*car.height
			return bodies[0].velocity.slide(Vector3.UP)/motion_scale
		bodies[0].write_player(car,car.height)
	return player_flight
