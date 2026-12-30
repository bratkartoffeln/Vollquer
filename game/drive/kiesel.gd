extends RigidBody3D
## Shared starter drivetrain, setup 3. Local origin at the centre of mass, forward along -Z.
const Easy = preload("../vendor/easy/wheel.gd")
const Advanced = preload("../vendor/advanced/wheel.gd")
const RADIUS := 0.29
const HEIGHT := 0.48
const TRAVEL := 0.20
const SAG := 0.08
const GEARS := [3.45, 2.06, 1.39, 1.03, 0.82]
const FINAL_DRIVE := 3.92
const TORQUE := [105.0, 130.0, 147.0, 155.0, 152.0, 137.0, 108.0]
const HZ := 120
const EASY := "Easy"
const ADVANCED := "Advanced"

const Systems = preload("../race/systems.gd")
var systems: Systems
var carried_by_snow := false
const Handling = preload("../tracks/handling.gd")
var handling: Handling
var road_grip := 1.0
var surface_mean := 0.0
var rear_surface := -1
var skid_ticks := 0.0
var skidding := false
const Squash = preload("../tracks/squash.gd")
var spring_time := -1.0
var flight := preload("../tracks/flight.gd").new()
var support_tilt := Vector3.ZERO
var ratings := Vector4.ZERO
var shell: Node3D
var slide := 0.0
var before_velocity: Vector3
var ride_rate := NAN
var desired_yaw := NAN
var desired_rate := 0.0
var spin_projection := 0.0
var road_projection := Vector3.ONE
var travel_correction := Vector3.ZERO
var landing_velocity := Vector3.INF
var ramp_velocity := Vector3.INF
var boundary_motion := Vector3.INF
var boundary_yaw := 0.0
var rail_drive := 0.0
var rail_limit := 0.0
var rail_locked := false
var rail_braking := 1.0
var before_spin: Vector3
var before_position: Vector3
var model: String
var stock_id: String
var front_drive := 1.0
var height := HEIGHT
var radius := RADIUS
var travel := TRAVEL
var sag := SAG
var torque_scale := 1.0
var final_drive := FINAL_DRIVE
var drag_area := 0.64
var abs_enabled := true
var traction := true
var assist := true
var driving_forward := false
var reversing := false
var automatic_brake := false
var reverse_time := 0.0
var front_load := 0.60
var track_width := 1.47
var chassis: CollisionShape3D
var wheels: Array[RayCast3D] = []
var current_gravity := Vector3.DOWN * 9.8
var delta_time := 0.0
var gear := 1
var rpm := 950.0
var shift_left := 0
var steering := 0.0
var contacts := 0
var airborne_force := false
var rims: Array[Node3D] = []

func setup(candidate: String, stock: Dictionary) -> void:
	model = candidate
	mass = stock.kg
	stock_id = stock.id
	torque_scale = stock.kw / 86.0
	match stock.drive:
		"RWD":
			front_drive = 0.0
			front_load = 0.51
			inertia = Vector3(1380, 1570, 400)
			radius = 0.32
			height = 0.44
			track_width = 1.58
			final_drive = 3.80
			drag_area = 0.58
		"AWD":
			front_drive = 0.48
			front_load = 0.48
			inertia = Vector3(1220, 1440, 440)
			height = 0.58
			radius = 0.36
			track_width = 1.68
			travel = 0.34
			sag = 0.13
			final_drive = 4.22
			torque_scale *= 0.88 # Additional losses in the AWD driveline and off-road tires.
			drag_area = 1.02
		_:
			inertia = Vector3(950, 1160, 330)
	if stock.has("ratings"):
		ratings = stock.ratings
		track_width = stock.width
		radius = stock.radius
		height = radius+0.12
		front_load = 0.5
		sag = 0.09
		travel = Handling.SUSPENSION_TRAVEL
		var turn_mass: float = mass*(stock.length*stock.length+track_width*track_width)/12.0
		inertia = Vector3(turn_mass,turn_mass,mass*0.48)
	center_of_mass_mode = CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3.ZERO
	can_sleep = false
	continuous_cd = true
	max_contacts_reported = 8
	linear_damp_mode = DAMP_MODE_REPLACE
	angular_damp_mode = DAMP_MODE_REPLACE
	collision_layer = 2
	collision_mask = 7 # Road, cars and rails. Wheel rays only see the road.
	chassis = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(track_width + 0.16, 0.78, stock.get("length",stock.wheelbase_m + 1.27))
	chassis.shape = box
	chassis.position = Vector3(0, 0.14, stock.wheelbase_m * (front_load - 0.5))
	add_child(chassis)
	for i in 4:
		var w: RayCast3D = Easy.new() if model == EASY else Advanced.new()
		w.position = Vector3(track_width * (-0.5 if i % 2 == 0 else 0.5), radius + travel - sag - height,
				stock.wheelbase_m * (front_load - 1 if i < 2 else front_load))
		w.collision_mask = 1
		w.enabled = false # Both adapters update the ray once during step().
		w.exclude_parent = true
		w.tire_radius = radius
		w.spring_length = travel
		w.wheel_mass = 15.0
		w.ackermann = 0.0
		var share := mass * 0.5 * (front_load if i < 2 else 1.0 - front_load)
		var rate := share * 9.8 / (1000.0 * sag)
		var damping := 1.35 * sqrt(rate * 1000.0 * share) / 1000.0
		add_child(w)
		if w is Easy:
			w.wheel_node = Node3D.new()
			w.add_child(w.wheel_node)
			w.mass_over_wheel = share
			w.steering_ratio = 1.0
			w.spring_rate = rate
			w.slow_bump = damping
			w.fast_bump = damping
			w.slow_rebound = damping
			w.fast_rebound = damping
			w.braking_grip_multiplier = 0
			w.surface_type = "Tarmac"
			w.coefficient_of_friction = {"Tarmac": 1.0, "Gravel": 0.68}
			w.tire_stiffnesses = {"Tarmac": 0.20, "Gravel": 0.12}
			w.lateral_grip_assist = {"Tarmac": 0.0, "Gravel": 0.0}
			w.longitudinal_grip_ratio = {"Tarmac": 1.0, "Gravel": 1.0}
			w.rolling_resistance = {"Tarmac": 0.0, "Gravel": 0.0}
			w.initialize()
		else:
			w.spring_stiffness = rate
			w.bump = damping
			w.rebound = damping
			w.wheel_inertia = 0.5 * w.wheel_mass * radius * radius
			w.target_position = Vector3.DOWN * (travel + radius)
		wheels.append(w)

var reset_count := 0

func reset_at(at: Vector3, speed: float = 0.0, yaw: float = 0.0) -> void:
	reset_count += 1
	rail_limit = 0
	global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	before_position = at
	boundary_motion = Vector3.INF
	road_projection = Vector3.ONE
	travel_correction = Vector3.ZERO
	landing_velocity = Vector3.INF
	ramp_velocity = Vector3.INF
	ride_rate = NAN
	desired_yaw = NAN
	spin_projection = 0.0
	spring_time = -1
	if systems:
		slide = 0.0
		systems.contacts.clear()
		systems.inverted = 0
		systems.lift = -1000
		systems.reward = false
		systems.wrecked = false
		systems.wreck_reason = ""
		systems.wreck_water = false
		systems.flattened_until = 0
		systems.last_road = at
	linear_velocity = -global_basis.z * speed * (Handling.TRAVEL if handling else 1.0)
	driving_forward = false
	reversing = false
	automatic_brake = false
	reverse_time = 0.0
	angular_velocity = Vector3.ZERO
	support_tilt = Vector3.ZERO
	delta_time = 0.0
	gear = 1
	shift_left = 0
	if handling:
		rear_surface = -1
		skid_ticks = 0
		skidding = false
		handling.reset()
		flight.reset()
	rpm = 950.0
	steering = 0.0
	contacts = 0
	airborne_force = false
	reset_wheels(speed)
	reset_physics_interpolation()

func reset_wheels(speed: float) -> void:
	for w in wheels:
		w.rotation = Vector3.ZERO
		w.spin = speed / radius
		var previous: Vector3 = w.global_position - linear_velocity / HZ
		if w is Easy:
			w.previous_global_position = previous
			w.previous_compression = sag * 1000
			w.max_spring_length = travel
			w.force_vector = Vector2.ZERO
			w.slip_vector = Vector2.ZERO
			w.spin_velocity_diff = 0.0
			w.abs_enable_time = 0.0
			w.wheel_to_body_torque_multiplier = 0.0
			w.spring_force = 0.0
			w.spring_current_length = travel - sag
		else:
			w.prev_pos = previous
			w.prev_spring_load_mm = sag * 1000
			w.force_vec = Vector3.ZERO
			w.slip_vec = Vector2.ZERO
			w.y_force = 0.0
			w.spring_curr_length = travel - sag

func selected_gear() -> int:
	return 0 if reversing else gear

# Windows 0x44224a. Automatic reverse stays engaged when both pedals
# are released. Read the old gear for this sample before selecting the next.
func select_classic(gas: float, brake: float, brake_first := false) -> void:
	if handling.manual:
		reversing = handling.manual_reverse
	elif gas>0.5:
		reversing = false
	elif brake>0.05 and not brake_first:
		reversing = true
	if reversing:
		handling.gear = 1
		handling.requests = 0
	gear = handling.gear

func _front_wheels() -> void:
	var turn := 0.0 if flattened() else -handling.wheel_display
	for i in 2:
		wheels[i].steer(turn,deg_to_rad(40))

# The controls and engine sample at 36 Hz in midair too. Do not pass
# their output to motion() until the tyres have support again.
func flight_input(dt: float, velocity: Vector3, elapsed: float, gas: float, brake: float,
		steer: float, handbrake: bool) -> void:
	var forward := flight.horizontal_forward(elapsed)
	var speed := velocity.dot(forward)
	var backwards := handling.rearward(global_position-forward*wheels[2].position.z,forward,speed,flight.reflected)
	if handling.manual:
		select_classic(gas,brake)
	steering = steer
	var sample := handling.phase+dt*Handling.Turbo.RATE>=1-1e-8
	var pedal := gas
	if reversing:
		pedal = -gas if handling.manual else -brake
	handling.advance(dt,speed,0.0 if handbrake else pedal,not backwards,systems.classic_turbo,
			steering,handling.road_mean)
	if sample and not handling.manual:
		automatic_brake = handling.brake_before_reverse()
		select_classic(gas,brake,automatic_brake)
	_front_wheels()
	gear = handling.gear
	shift_left = handling.requests

func drive_input(dt: float, gas: float, brake: float, steer: float, handbrake: bool) -> void:
	if handling:
		if handling.manual:
			select_classic(gas,brake)
			step(dt,-gas if reversing else gas,brake,steer,handbrake)
		else:
			var sample := handling.phase+dt*Handling.Turbo.RATE>=1-1e-8
			# Keep the brake input available in R. A shove can restore
			# forward motion before the next 36 Hz command.
			step(dt,-brake if reversing else gas,brake,steer,handbrake)
			if sample and contacts>=2:
				select_classic(gas,brake,automatic_brake)
		return
	var forward := -linear_velocity.dot(global_basis.z)
	if reversing:
		if gas == 0 and brake == 0:
			reversing = false
			reverse_time = 0.0
	elif brake>0.1 and gas==0 and absf(forward)<2.0/3.6:
		reverse_time += dt
		if reverse_time>=0.35:
			reversing = true
			gear = 1
			shift_left = 0
	else:
		reverse_time = 0.0
	if reversing:
		var reverse_gas := -0.5*brake if forward > -9 else 0.0
		step(dt,reverse_gas,gas,steer,handbrake)
	else:
		step(dt, gas, brake, steer, handbrake)

func step(dt: float, gas: float, brake: float, steer: float, handbrake: bool = false) -> void:
	driving_forward = gas > 0 and brake == 0 and not handbrake
	delta_time += dt
	var centering := steering * (steer - steering) < 0
	var arcade := systems != null and systems.arcade
	if handling and arcade and model == EASY:
		steering = steer
		_classic(dt,gas,brake,handbrake)
		return
	var response := 0.075 if centering else 0.115
	steering = move_toward(steering, steer, dt / (response*0.68 if arcade else response))
	var speed := -linear_velocity.dot(global_basis.z)
	var max_angle := deg_to_rad(lerpf(39, 12, smoothstep(4, 33, absf(speed))))
	var correction := 0.0
	if not handbrake and speed > 5.0 and contacts >= 3:
		var slip := atan2(linear_velocity.dot(global_basis.x), speed)
		if absf(slip) > 0.10 and slip * angular_velocity.y > 0:
			# Recover excess sideslip in radians, including at reduced steering lock.
			var drift := absf(slip)-0.10
			if assist:
				correction = signf(slip)*minf(1.9,drift*3.2/max_angle)
			if traction and gas > 0:
				# Reserve rear lateral grip on power, especially for rear drive.
				gas *= 1.0 - 0.8*(1.0-front_drive)*smoothstep(0.0,0.22,drift)
	var ratio: float = GEARS[gear - 1] * final_drive
	# Slip at the driven axle must not initiate an upshift.
	var road_rpm := absf(speed) * ratio * 60 / (TAU * radius)
	var spin := lerpf(wheels[2].spin + wheels[3].spin, wheels[0].spin + wheels[1].spin, front_drive)
	rpm = maxf(950, absf(spin) * 0.5 * ratio * 60 / TAU)
	if shift_left == 0:
		if road_rpm > 6100 and gear < GEARS.size():
			gear += 1
			shift_left = 20
		elif road_rpm < 2400 and gear > 1:
			gear -= 1
			shift_left = 20
	var t := clampf(rpm / 1000.0 - 1, 0, 5.999)
	var torque := lerpf(TORQUE[int(t)], TORQUE[int(t)+1], fmod(t, 1))
	var drive := torque * torque_scale * gas * ratio * 0.90 * 0.5 if rpm < 6900 and shift_left == 0 else 0.0
	if systems:
		before_velocity = linear_velocity
		before_spin = angular_velocity
		before_position = global_position
		drive *= systems.factor(0)*(1.35 if systems.boosting else 1.0)
	shift_left = maxi(0, shift_left - 1)
	contacts = 0
	var rolling := 0.0
	for i in 4:
		var w := wheels[i]
		var front := i < 2
		w.steer(-clampf(steering + correction, -1.0, 1.0) if front else 0.0, max_angle)
		var bias := front_load + 0.08
		var braking := brake * 1750 * mass / 860 * radius / RADIUS * (bias if front else 1.0 - bias)
		var axle := front_drive if front else 1.0 - front_drive
		var wheel_drive := drive * axle
		var diff: float = w.spin * radius - speed
		if traction and w is Easy and w.is_colliding() and axle > 0.0:
			var limit: float = w.spring_force * w.current_cof * radius * 0.85
			wheel_drive = clampf(wheel_drive, -limit, limit)
		if traction and gas * diff > 2.0:
			wheel_drive *= clampf(1.0 - (absf(diff) - 2) * 0.13, 0.05, 1.0)
		if abs_enabled and absf(speed) > 3 and diff * signf(speed) < -0.18 * absf(speed):
			braking *= 0.12
		if handbrake and not front:
			braking += 450 if arcade and speed > 8 else 1400
		if systems:
			braking *= systems.factor(2)
		var moment := 0.012 * ratio * ratio if axle > 0 else 0.0
		if w is Easy:
			w.process_torque(wheel_drive, moment, braking, false, dt)
			w.process_forces(0.0, braking > 0.0, dt)
		else:
			w.apply_torque(wheel_drive, braking, moment, dt)
			w.apply_forces(0.0, dt)
		if w.is_colliding():
			contacts += 1
			var loose: bool = w.get_collider().is_in_group("Gravel")
			rolling += 0.029 if loose else 0.012
			var profile := 1.12 if systems and loose and systems.tick < systems.grip_until else 1.0
			var grip := systems.lateral() if systems else 1.0
			if profile != 1.0 or grip != 1.0:
				var tire: Vector2 = w.force_vector if w is Easy else Vector2(w.force_vec.x,w.force_vec.y)
				var correction_force := w.global_basis.x*tire.x*(profile*grip-1)+w.global_basis.z*tire.y*(profile-1)
				apply_force(correction_force,w.get_collision_point()-global_position)
			if not handbrake and not arcade:
				_corner(w,loose,speed,profile,grip)
		elif (w.force_vector if w is Easy else w.force_vec).length_squared() > 0.000001:
			airborne_force = true
	if arcade and contacts >= 2 and speed >= -0.5:
		_arcade(dt,gas,brake,handbrake,speed,rolling)
	apply_central_force(-linear_velocity * linear_velocity.length() * 0.5 * 1.225 * drag_area * (0.7 if systems and systems.tick < systems.wind_until else 1.0))
	apply_central_force(-global_basis.z * clampf(speed, -1, 1) * mass * 9.8 * rolling / 4)

# Follow the surface actually under the wheels, including the downhill side
# of a crest. The imported hills change grade faster than the short springs
# can extend at racing speed. A ramp or an open edge must still release us.
func _classic_support(dt: float, speed: float, handbrake: bool) -> void:
	var supported := contacts >= 2
	# Keep the tyre rays long enough during the small rise that precedes
	# a free flight. The 72 Hz body probes decide when support ends.
	var lift := flight.hill_lift()
	# At touchdown the four speed-dependent probes can average higher
	# than the road at the axle. Bridge that gap for the first wheel rays.
	var reach := 0.18+lift+flight.landing_gap
	if flight.bounce_time>=0:
		reach += flight.bounce_gap
	else:
		flight.landing_gap = 0.0
	if supported:
		# A sideways car crosses the slope even at zero forward speed.
		# Only extend the Jolt rays. The original probes keep using speed.
		var planar_speed := linear_velocity.slide(Vector3.UP).length()/Handling.TRAVEL
		reach += smoothstep(5,35,planar_speed)*0.48
	contacts = 0
	road_grip = 0
	surface_mean = 0
	rear_surface = -1
	skidding = false
	var normal := Vector3.ZERO
	var ground := Vector3.ZERO
	for i in 4:
		var wheel := wheels[i] as Easy
		wheel.target_position = Vector3.DOWN*(travel+radius+reach)
		wheel.force_raycast_update()
		wheel.last_collider = wheel.get_collider()
		if wheel.is_colliding() and wheel.get_collision_normal().y > 0.45 and global_basis.y.y > 0.35:
			wheel.last_collision_point = wheel.get_collision_point()
			wheel.last_collision_normal = wheel.get_collision_normal()
			wheel.spin = 0.0 if handbrake and i >= 2 else speed/radius
			normal += wheel.last_collision_normal
			ground += wheel.last_collision_point
			if not flight.grid:
				var code: int = wheel.last_collider.get_meta("surface_code",0)
				if i==2:
					rear_surface = code
				road_grip += handling.grip(code)
				surface_mean += handling.surfaces[code]
			contacts += 1
		else:
			wheel.last_collider = null
		wheel.process_suspension(0,dt)
	# On the first tick after landing, the grid already supports the
	# chassis even though the wheel rays have not yet been refreshed.
	var riding := is_finite(flight.hill_ground) and (supported or flight.landed_on_grid)
	var ride := NAN
	if flight.grid and contacts>=2:
		var heading := atan2(global_basis.z.x,global_basis.z.z)
		var sampled := flight.tyres(handling,global_position-Vector3.UP*height,heading,speed,dt)
		if not freeze and dt<=flight.STEP and flight.ramp<0 and flight.bounce_time<0:
			ride = flight.ride_height(sampled,handling.road_phase,global_position.y-height)
		surface_mean = handling.road_mean
		rear_surface = handling.rear_code
		road_grip = handling.relative_grip(surface_mean)
	elif contacts:
		road_grip /= contacts
		surface_mean /= contacts
	# Once the front axle passes the lip, the normal of the remaining
	# wheel rays alone can drive the chassis above the takeoff arc.
	var ramp_y := NAN
	if flight.grid and flight.ramp>=0 and flight.bounce_time<0 and not freeze and dt<=flight.STEP:
		ramp_y = height+flight.ramp_height(dt,global_position.y-height+linear_velocity.y*dt)
	if is_finite(ramp_y):
		linear_velocity.y = (ramp_y-global_position.y)/dt-current_gravity.y*dt
		ride_rate = -flight.rate*flight.UNIT/flight.STEP
	if contacts < 2:
		flight.previous_road = Vector3.INF
		flight.reset_hill()
		if flight.bounce_time>=0:
			var target := flight.bounce(NAN,dt)
			linear_velocity.y = (target-global_position.y)/dt-current_gravity.y*dt
		# The road alignment is a suspension correction, not free spin
		# to carry through a gap when the last supported axle lifts.
		if supported:
			angular_velocity -= support_tilt
		support_tilt = Vector3.ZERO
		return
	normal = normal.normalized()
	ground /= contacts
	# Match road-relative height and pitch without adding horizontal energy.
	var error := height+lift-(global_position-ground).dot(normal)
	var climb := -linear_velocity.slide(Vector3.UP).dot(normal)/normal.y
	var axle_y := global_position.y+(error-lift)/normal.y+climb*dt
	# Compare both road heights at the start of the 72 Hz sample.
	# On a climb the axles may already have travelled beyond it.
	var sample_y := axle_y-climb*handling.road_phase*flight.STEP
	# On landing the body is still descending. Compare its predicted
	# height with the axles at the same instant, not one tick earlier.
	var within_travel := absf(height+flight.hill_y-sample_y)<=travel
	if flight.landed_on_grid and flight.landing_samples>0:
		within_travel = within_travel or absf(height+ride-axle_y)<=travel
	# The extended footprint can still rest on the lip while the axles
	# already follow the lower surface. Continue the descent and keep
	# the axle rays in reach until the rear probes clear the lip.
	if riding and contacts==4 and is_finite(ride) and height+ride>sample_y:
		if height+ride<=global_position.y and flight.supports_descent(sample_y-height,travel):
			within_travel = true
			flight.landing_gap = maxf(0,height+flight.hill_ground-sample_y)
		elif flight.hill_rate>=0 and height+ride>global_position.y+flight.UNIT:
			# After a gap, let the damper recover instead of teleporting
			# upwards to a sample that is itself moving downwards.
			within_travel = false
	if flight.bounce_time>=0:
		# The ordinary damper would absorb the initial upward impulse.
		var road_y := global_position.y+error/normal.y+climb*dt
		if flight.landed_on_grid and not flight.upper:
			road_y = height+flight.rebound_road(global_position.y-height,road_y-height)
		var target := flight.bounce(road_y,dt)
		linear_velocity.y = (target-global_position.y)/dt-current_gravity.y*dt
	elif riding and contacts==4 and is_finite(ride) and within_travel \
			and absf(height+ride-global_position.y)<=travel:
		# Follow the four probes within the available suspension travel.
		# At a change of footprint the new mean can move even when the
		# vertical rate is zero. Keep the two quantities independent.
		linear_velocity.y = (height+ride-global_position.y)/dt-current_gravity.y*dt
		ride_rate = -flight.hill_rate*flight.UNIT/flight.STEP
	elif not is_finite(ramp_y):
		var vertical := climb+clampf(error*24,-8,8)
		var acceleration := (vertical-linear_velocity.y)*48
		if is_finite(ride) and flight.hill_lift()>0 and height+ride>=axle_y:
			# If reaching the sample would exceed the suspension force
			# limit, stay on the wheel damper instead of chasing a spike.
			var required := ((height+ride-global_position.y)/dt-linear_velocity.y)/dt
			if absf(required)<=220:
				acceleration = required
		acceleration = clampf(acceleration,-220,220)
		apply_central_force(Vector3.UP*mass*(acceleration-current_gravity.y))
	var tilt := global_basis.y.cross(normal)*24
	support_tilt = Vector3(tilt.x,0,tilt.z)
	angular_velocity = Vector3.UP*angular_velocity.y+support_tilt

# Signed speed along the body axis, in the engine's original units.
func classic_speed() -> float:
	var forwards := -global_basis.z.slide(Vector3.UP).normalized()
	return linear_velocity.dot(forwards)/Handling.TRAVEL

# The rear-left probe, slip angle and wheelspin counter drive both the
# tyre sound and the two tracks. The source counter runs at 72 Hz.
func update_skid(dt: float, speed: float, side: float, spinning: bool, braking: bool) -> void:
	skid_ticks = maxf(0,skid_ticks-dt*72)
	if spinning:
		skid_ticks = 30
	if braking:
		skid_ticks = 10
	var drift := absf(speed)*3.6>8 and absf(side)>absf(speed)*tan(PI/8)
	skidding = rear_surface>=0 and rear_surface not in [6,8] and (drift or skid_ticks>0.00001)

func _spring_ground() -> bool:
	var ray := PhysicsRayQueryParameters3D.create(position,position-Vector3.UP*(height+0.05),1)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func flattened() -> bool:
	return systems.flattened_until>systems.tick

func squash() -> void:
	if not flattened():
		systems.squash(Squash.TICKS)

func _classic(dt: float, gas: float, brake: float, handbrake: bool) -> void:
	boundary_motion = Vector3.INF
	before_velocity = linear_velocity
	before_spin = angular_velocity
	before_position = global_position
	var forward := -global_basis.z.slide(Vector3.UP).normalized()
	var velocity := linear_velocity.slide(Vector3.UP)/Handling.TRAVEL
	var speed := velocity.dot(forward)
	var backwards := handling.rearward(global_position-forward*wheels[2].position.z,forward,speed,flight.reflected)
	var last_surface := surface_mean
	# The suspension would cancel the release impulse before the wheels
	# leave the road. Follow the measured arc until we descend onto ground.
	if spring_time>=0:
		handling.slide_rate = NAN
		flight.bounce_time = -1
		var next := spring_time+dt
		if next<Squash.POP_TIME:
			var rise := Squash.lift(next)-Squash.lift(spring_time)
			if rise>0 or not _spring_ground():
				linear_velocity.y = rise/dt-current_gravity.y*dt
				spring_time = next
				skidding = false
				contacts = 0
				return
		spring_time = -1
		linear_velocity.y = 0
	_classic_support(dt,speed,handbrake)
	# 0x422852 passes the previous air flag to the horizontal step.
	# Finish it even if the Jolt wheel rays have already lost the ramp.
	var on_ramp := flight.ramp>=0
	var rear_support := on_ramp and (flight.shortened or flight.released)
	if contacts < 2 and rear_support:
		surface_mean = last_surface
	if contacts < 2 and not rear_support:
		handling.slide_rate = NAN
		skid_ticks = 0
		return
	var prior_angle := handling.lock_angle
	var support := systems.lateral()*(1.0 if rear_support or flight.grid else contacts/4.0)
	if systems.tick < systems.grip_until:
		support *= 1.12
	if on_ramp:
		handling.grade = Vector2(flight.pitch,flight.bank)
	elif not flight.grid:
		handling.grade = Vector2.ZERO
	var traction := handling.traction(surface_mean)*support
	var stopping := handling.manual or (not reversing and gas<=0.5) or automatic_brake
	var locked := (brake>0.5 and stopping) or handbrake
	driving_forward = gas>0 and (brake==0 or not stopping) and not handbrake
	# 0x442178 updates engine force before 0x442e00 locks the wheels.
	# motion() ignores drive while locked, preserving pull for release.
	var throttle := 0.0 if handbrake else gas
	var turbo := systems.classic_turbo if systems.boosting else null
	var prior_pull := handling.pull
	var to_sample := (1-handling.phase)/Handling.Turbo.RATE
	var tyre_phase := fposmod(handling.phase*2,1.0)*Handling.MOVE_STEP
	if Handling.MOVE_STEP-tyre_phase<1e-8:
		tyre_phase = 0
	handling.advance(dt,speed,throttle,not backwards,turbo,steering,surface_mean)
	_front_wheels()
	# The motor still uses the old gear. Only the part after the
	# command can roll freely when the automatic releases the brake.
	var next_locked := locked
	if not handling.manual and to_sample<=dt+1e-8:
		automatic_brake = handling.brake_before_reverse()
		next_locked = (brake>0.5 and automatic_brake) or handbrake
	var motor_dt := minf(dt,flight.STEP-flight.phase) if on_ramp and flight.released else dt
	# 0x422862 consumes the stored force before 0x4234cc updates it.
	# Split a Jolt tick at the motor boundary. Tyre grip limits each
	# part separately, including the first and last turbo impulses.
	var factor := systems.factor(0)
	if throttle==0 and not systems.boosting:
		factor = 0.7 if systems.tick<systems.wind_until else 1.0
	var drive := handling.pull*factor
	if to_sample<=dt+1e-8:
		var share := minf(1,to_sample/motor_dt)
		drive = lerpf(minf(traction,drive),minf(traction,prior_pull*factor),share)
	gear = handling.gear
	shift_left = handling.requests
	var threshold := handling.low_speed() if gear==1 else handling.max_speed()
	rpm = lerpf(950,6800,clampf(absf(speed)/threshold,0,1))
	var sliding_back := to_sample<=dt+1e-8 and throttle>0 and Handling.backward_slide(backwards,handling.command_speed)
	update_skid(dt,speed,velocity.dot(forward.cross(Vector3.UP)),not locked and drive>=traction and drive>0,
			(locked and speed>2) or sliding_back or (handbrake and speed< -2))
	var launched := velocity+forward*handling.launch_kick
	# Preserve the controls in force at the end of the tick. Both rails
	# and vehicle contacts can split movement between motor commands.
	rail_limit = traction
	rail_drive = handling.pull*factor
	rail_locked = next_locked
	rail_braking = systems.factor(2)
	var part := flight.STEP-flight.rail_phase
	var split := flight.rail_contact or flight.hill_lift()>flight.CLEARANCE
	if flight.grid and split and not on_ramp and part>1e-8 and part<dt-1e-8:
		boundary_motion = handling.motion(part,launched,forward,angular_velocity.y,prior_pull*factor,
				traction,locked,surface_mean,rail_braking,prior_angle)
		boundary_yaw = atan2(-forward.x,-forward.z)+handling.yaw_travel
	# Both steering and wheel lock can change midway through a tick.
	# A mean force alone cannot reproduce a change of heading or grip.
	var yaw_travel := 0.0
	var target: Vector3
	# Only resample steering. Straight approaches retain the existing slope correction.
	var ramp_turn := on_ramp and flight.grid!=null and dt<flight.STEP-1e-8 and motor_dt>1e-8 \
			and (prior_angle!=0 or handling.lock_angle!=0) \
			and not locked and not next_locked and absf(speed)>1.0
	var sliding := locked and next_locked and not handling.auto_finish and not on_ramp \
			and dt<flight.STEP-1e-8 and not flight.rail_contact
	if not sliding or not is_equal_approx(angular_velocity.y,desired_rate):
		handling.slide_rate = NAN
	if sliding or ramp_turn:
		var phase := tyre_phase if sliding else maxf(0,flight.phase)
		target = handling.sampled_motion(motor_dt,phase,launched,forward,angular_velocity.y,
				prior_pull*factor,traction,surface_mean,prior_angle,rail_drive,handling.lock_angle,sliding,rail_braking)
	elif locked!=next_locked or (not locked and prior_angle!=handling.lock_angle):
		var first := minf(motor_dt,to_sample)
		target = handling.motion(first,launched,forward,angular_velocity.y,prior_pull*factor,traction,
				locked,surface_mean,systems.factor(2),prior_angle)
		if motor_dt>first+1e-8:
			var spin := target.y
			yaw_travel = handling.yaw_travel
			target.y = 0
			var nose := forward.rotated(Vector3.UP,yaw_travel)
			target = handling.motion(motor_dt-first,target,nose,spin,handling.pull*factor,
					traction,next_locked,surface_mean,systems.factor(2))
	else:
		target = handling.motion(motor_dt,launched,forward,angular_velocity.y,drive,traction,
				locked,surface_mean,systems.factor(2))
	yaw_travel += handling.yaw_travel
	# Jolt turns through both portions using their mean rate. Keep
	# the final rate for the next step in _integrate_forces.
	if motor_dt>1e-8:
		spin_projection = yaw_travel/motor_dt-target.y
		desired_rate = target.y
		desired_yaw = atan2(-forward.x,-forward.z)+yaw_travel
	apply_torque(Vector3.UP*inertia.y*(target.y+spin_projection-angular_velocity.y)/dt)
	# 0x40e98c projects the travel after yaw on every slope. Keep the
	# unprojected speed for the next motor step in _integrate_forces.
	if handling.grade!=Vector2.ZERO:
		road_projection = flight.projection(forward.rotated(Vector3.UP,yaw_travel),handling.grade)
	# Both engines move at the end speed of each step. For constant
	# acceleration a, the mean travel speed therefore includes a*h/2.
	# Restore the difference between h=1/72 and Jolt's shorter tick.
	# Skip the correction near rest or during reversal.
	if sliding or ramp_turn:
		travel_correction = handling.sampled_speed-target.slide(Vector3.UP)
	else:
		travel_correction = _travel_offset(velocity,target,forward,locked,dt)
	target += travel_correction
	target *= road_projection
	target.y = 0
	# The tyre step still drives the rear axle across the ski lip.
	# Jolt may also brush the underside against the last snow triangle.
	if flight.ski_ramp and rear_support and is_finite(ride_rate):
		ramp_velocity = target*Handling.TRAVEL
	apply_central_force((target-velocity)*Handling.TRAVEL*mass/dt)

# The field can reach its next 72 Hz contact before Jolt integrates
# the player. Predict only the velocity change, without a motor tick.
func contact_velocity_change(dt: float) -> Vector3:
	if not handling or contacts<2 or rail_limit<=0:
		return Vector3.ZERO
	var forward := -global_basis.z.slide(Vector3.UP).normalized()
	var start := linear_velocity.slide(Vector3.UP)/Handling.TRAVEL
	var yaw := handling.yaw_travel
	var expected := handling.motion(dt,start,forward,angular_velocity.y,rail_drive,
			rail_limit,rail_locked,surface_mean,rail_braking)
	handling.yaw_travel = yaw
	expected.y = 0
	return (expected-start)*Handling.TRAVEL

func _travel_offset(start: Vector3, target: Vector3, forward: Vector3, locked: bool, dt: float) -> Vector3:
	if dt>=flight.STEP or dt<=0:
		return Vector3.ZERO
	# Locked wheels slow along the slide, even across the nose.
	var a := start.length() if locked else start.dot(forward)
	var b := target.slide(Vector3.UP).length() if locked else target.dot(forward)
	if (a>1 and b>1) or (a< -1 and b< -1):
		return (target.slide(Vector3.UP)-start)*(0.5*(flight.STEP/dt-1))
	return Vector3.ZERO

# The flight solver has already moved the car up to touchdown. Jolt
# still integrates a full tick, so only give it the remaining travel.
func finish_landing(dt: float, remaining: float, locked: bool) -> void:
	flight.landing_remainder = remaining
	before_position = position
	before_velocity = linear_velocity
	before_spin = angular_velocity
	boundary_motion = Vector3.INF
	var yaw := atan2(basis.z.x,basis.z.z)
	var spin := angular_velocity.y
	var travel := Vector3.ZERO
	landing_velocity = linear_velocity
	if remaining>1e-8:
		var forward := Vector3.FORWARD.rotated(Vector3.UP,yaw)
		var velocity := linear_velocity.slide(Vector3.UP)/Handling.TRAVEL
		var road := position-Vector3.UP*height
		if flight.grid:
			flight.tyres(handling,road,yaw,velocity.dot(forward),remaining)
			surface_mean = handling.road_mean
			rear_surface = handling.rear_code
		var traction := handling.traction(surface_mean)*systems.lateral()
		var result := handling.motion(remaining,velocity,forward,spin,handling.pull*systems.factor(0),
				traction,locked,surface_mean,systems.factor(2))
		spin = result.y
		result.y = 0
		yaw += handling.yaw_travel
		var projected := flight.projection(forward.rotated(Vector3.UP,handling.yaw_travel),handling.grade)
		travel = (result+_travel_offset(velocity,result,forward,locked,remaining))*Handling.TRAVEL*projected*remaining
		landing_velocity = result*Handling.TRAVEL+Vector3.UP*linear_velocity.y
		travel.y = linear_velocity.y*remaining
		if flight.bounce_time>=0:
			var floor_y := position.y
			if flight.landed_on_grid and not flight.upper:
				floor_y = height+flight.rebound_road(road.y,road.y)
			travel.y = flight.bounce(floor_y,remaining)-position.y
		elif flight.landed_on_grid:
			var ride := flight.ride_height(true,handling.road_phase,road.y)
			if is_finite(ride):
				travel.y = ride-road.y
				landing_velocity.y = -flight.hill_rate*flight.UNIT/flight.STEP
	linear_velocity = travel/dt-current_gravity*dt
	angular_velocity = Vector3.UP*angle_difference(atan2(basis.z.x,basis.z.z),yaw)/dt
	desired_rate = spin
	desired_yaw = yaw

func resume_after_rail(velocity: Vector3, spin: float, dt: float) -> void:
	# Restart lateral grip from the reflected velocity. Jolt already
	# integrated the vertical suspension over the whole tick.
	var start := velocity.slide(Vector3.UP)/Handling.TRAVEL
	var nose := Vector3.FORWARD.rotated(Vector3.UP,flight.rail_heading)
	var result := handling.motion(dt,start,nose,spin,rail_drive,rail_limit,rail_locked,surface_mean,rail_braking)
	angular_velocity.y = result.y
	result.y = 0
	linear_velocity = result*Handling.TRAVEL+Vector3.UP*linear_velocity.y
	var travel_speed := result+_travel_offset(start,result,nose,rail_locked,dt)
	var projection := flight.projection(nose.rotated(Vector3.UP,handling.yaw_travel),handling.grade)
	position = flight.rail_start.slide(Vector3.UP)+travel_speed*Handling.TRAVEL*projection*dt+Vector3.UP*position.y
	rotate_y(angle_difference(atan2(basis.z.x,basis.z.z),flight.rail_heading+handling.yaw_travel))

# Add a ground-limited turning force at the centre of mass. Wheel forces,
# suspension and collisions still run on every tick. No route or position input.
func _arcade(dt: float, gas: float, brake: float, handbrake: bool, speed: float, rolling: float) -> void:
	var gravel := clampf((rolling/contacts-0.012)/0.017,0,1)
	var loose := 0.87 if stock_id == "V03" else 0.75
	if systems.grip_until > systems.tick:
		loose = minf(1,loose*1.12)
	var surface := lerpf(1.0,loose,gravel)
	var grip := surface*systems.lateral()*contacts/4.0
	var forward := -global_basis.z.slide(Vector3.UP).normalized()
	var right := forward.cross(Vector3.UP)
	var lateral := linear_velocity.dot(right)
	var amount := smoothstep(2,10,speed)
	var pivot := handbrake and speed > 8 and absf(steering) > 0.18
	slide = move_toward(slide,1.0 if pivot else 0.0,dt*(7 if pivot else 3.5))
	var radius_factor := 1.06 if stock_id == "V01" else (0.95 if stock_id == "V03" else 1.0)
	var lateral_limit := 29.0
	if ratings != Vector4.ZERO:
		grip *= 0.72+0.04*ratings.w
		lateral_limit = 54.0
		radius_factor = 1.10
	var turn := steering*minf(2.0,lateral_limit/maxf(1,speed))*radius_factor
	var yaw := -turn*(1+0.27*slide)*grip
	# Bring the nose back towards travel as the rear breaks loose.
	var slip := atan2(lateral,maxf(speed,1))
	var allowed := 0.095+slide*0.18
	yaw -= signf(slip)*maxf(0,absf(slip)-allowed)*(5.5 if assist else 3.0)
	var damping := 16.0 if assist else 11.0
	apply_torque(Vector3.UP*inertia.y*amount*clampf((yaw-angular_velocity.y)*damping,-15,15))
	var angle := (0.045+slide*(0.26 if stock_id == "V02" else 0.20))*steering
	var side := turn*speed*0.68-(lateral+angle*speed)*5.2
	var side_limit := 24.0 if ratings == Vector4.ZERO else 48.0
	apply_central_force(right*mass*amount*grip*clampf(side,-side_limit,side_limit))
	# Short launch, gentler push at top speed. A tight bend sheds speed naturally.
	var drive := 3.55*gas*(1-smoothstep(19,38,speed))
	if systems.boosting and brake < 0.1:
		drive += 10.8*(1-smoothstep(38,51,speed))
	var scrub := smoothstep(20,40,speed)*absf(steering)*7.0
	var stop := 3.0*brake*systems.factor(2)*amount
	if ratings != Vector4.ZERO:
		# Approximate two-stage power delivery measured in a standing start.
		var top := (115.0+8.0*ratings.z)/3.6
		var thrust := lerpf(9.5,47,smoothstep(4,8,speed))
		thrust *= 1.0-0.86*smoothstep(27,32,speed)+0.34*smoothstep(34,37,speed)
		drive = gas*thrust*(0.6+0.05*ratings.x)*(1-smoothstep(top-5,top,speed))
		var surge := 11+ratings.y*1.6
		if systems.boosting and brake < 0.1:
			drive += surge*(1-smoothstep(top,top+14,speed))
		elif speed > top:
			drive -= minf(14,(speed-top)*3)
		stop += 28.0*brake*amount
		scrub *= 1.6
	apply_central_force(forward*mass*contacts/4.0*(drive*systems.factor(0)*surface-scrub-stop))

# Extra lateral response at axle height. The tyre model already applies its own
# force at the contact patch. Keep that weight transfer and leave straight-line
# traction alone. Braking and throttle consume part of the lateral budget.
func _corner(w: RayCast3D, loose: bool, speed: float, profile: float, grip: float) -> void:
	var load_n: float = w.spring_force if w is Easy else w.y_force
	var fx: float = w.force_vector.x if w is Easy else w.force_vec.x
	var fz: float = w.force_vector.y if w is Easy else w.force_vec.y
	var mu := 0.68 if loose else 1.0
	if load_n <= 0 or absf(speed) < 1:
		return
	var longitudinal := clampf(fz/(mu*load_n),-1,1)
	var gain := lerpf(1.45,2.18,smoothstep(4,23,absf(speed)))
	var limit := load_n*mu*gain*sqrt(1-longitudinal*longitudinal)
	var extra := clampf(fx*gain,-limit,limit)-fx
	var side := w.global_basis.x.slide(w.get_collision_normal()).normalized()
	apply_force(side*extra*profile*grip*smoothstep(1,5,absf(speed)),global_basis.z*w.position.z)

func approach_at(point: Vector3) -> Vector3:
	return before_velocity+before_spin.cross(point-before_position)

# The chassis may touch the lip behind the rear axle when the four
# probes land. Only the road can share support with the wheel rays.
func _road_contacts_only(state: PhysicsDirectBodyState3D, velocity: Vector3) -> bool:
	for i in state.get_contact_count():
		var body := state.get_contact_collider_object(i)
		if not body is StaticBody3D or not body.is_in_group("Tarmac"):
			return false
		var normal := state.get_contact_local_normal(i)
		if normal.y<=0.45:
			# At a step the rear can still touch a steep face. Only
			# ignore it if the contact is behind us and separating.
			var offset := state.get_contact_local_position(i)-state.transform.origin
			var motion := velocity.slide(Vector3.UP)
			if offset.dot(motion)>=0 or normal.dot(motion)<=0:
				return false
	return true

# On a downhill step the centre triangle can sit above the mean of
# the four probes. Jolt separates the embedded chassis even when its
# velocity is downward. Keep the sampled descent through touchdown.
func _settle_step(state: PhysicsDirectBodyState3D) -> void:
	if flight.bounce_time>=0 or flight.hill_rate<=0:
		return
	var bottom := before_position.y-height
	if not flight.supports_descent(bottom,travel):
		return
	# With no time remaining, the landing position is already final.
	var y := bottom
	if flight.landing_remainder<0 or flight.landing_remainder>1e-8:
		y = flight.ride_height(false,handling.road_phase,bottom)
	if not is_finite(y) or y>bottom or bottom-y>travel or state.transform.origin.y<=height+y+0.00001:
		return
	var pose := state.transform
	pose.origin.y = height+y
	state.transform = pose
	state.linear_velocity.y = -flight.hill_rate*flight.UNIT/flight.STEP

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if ramp_velocity.is_finite():
		# Preserve vertical separation. A rail, wall or vehicle must
		# retain its own collision impulse in all three axes.
		if state.get_contact_count()>0 and _road_contacts_only(state,before_velocity):
			state.linear_velocity = Vector3(ramp_velocity.x,state.linear_velocity.y,ramp_velocity.z)
		ramp_velocity = Vector3.INF
	# Both the centre ray and the grid can end a flight. Only the
	# subsequent suspension corrections depend on the sampled grid.
	var landing := landing_velocity.is_finite()
	var settling := flight.landed_on_grid and flight.landing_samples>0
	var road_only := (landing or settling) and state.get_contact_count()>0 \
			and _road_contacts_only(state,landing_velocity if landing else before_velocity)
	if landing:
		if state.get_contact_count()==0:
			state.linear_velocity = landing_velocity
		elif road_only:
			# Jolt integrated only the remainder of this tick (possibly
			# zero). Preserve vertical support and resume horizontal travel.
			state.linear_velocity = Vector3(landing_velocity.x,state.linear_velocity.y,landing_velocity.z)
		landing_velocity = Vector3.INF
	if road_only and settling and handling:
		_settle_step(state)
	# A suspension correction must not become a launch impulse at an edge.
	if is_finite(ride_rate):
		if state.get_contact_count()==0:
			state.linear_velocity.y = ride_rate
		ride_rate = NAN
	# Aligning a banked chassis with the road also rotates its nose
	# about world Y. The original handles steering independently of
	# pitch and roll. Preserve Jolt's response to a physical collision.
	if is_finite(desired_yaw):
		if state.get_contact_count()==0:
			var pose := state.transform
			var turn := angle_difference(atan2(pose.basis.z.x,pose.basis.z.z),desired_yaw)
			pose.basis = pose.basis.rotated(Vector3.UP,turn)
			state.transform = pose
			state.angular_velocity.y = desired_rate
		else:
			state.angular_velocity.y -= spin_projection
		desired_yaw = NAN
		spin_projection = 0
	# Recover the motor velocity from Jolt's actual displacement speed.
	if road_projection!=Vector3.ONE:
		state.linear_velocity /= road_projection
		road_projection = Vector3.ONE
	if travel_correction!=Vector3.ZERO:
		var restored := state.linear_velocity-travel_correction*Handling.TRAVEL
		if state.get_contact_count()>0:
			# Remove the integration offset on rolling contacts too,
			# without restarting or reversing a stopped component.
			for axis in [Vector3.AXIS_X,Vector3.AXIS_Z]:
				if restored[axis]*state.linear_velocity[axis]<=0:
					restored[axis] = 0
		state.linear_velocity = restored
		travel_correction = Vector3.ZERO
	# Jolt has already resolved the impact here. Use both poses from before the step.
	if systems:
		for i in state.get_contact_count():
			var body := state.get_contact_collider_object(i)
			if not body or not (body.is_in_group("Bande") or body.has_method("approach_at")):
				continue
			var point := state.get_contact_local_position(i)
			var v := approach_at(point)
			if body.has_method("approach_at"):
				v -= body.approach_at(point)
			var normal := state.get_contact_local_normal(i)
			var closing := -v.dot(normal)
			var local := state.transform.basis.inverse()*normal
			systems.impact(body.get_instance_id(),closing,local)
	for i in state.get_contact_count():
		var body := state.get_contact_collider_object(i)
		if not body is StaticBody3D or not body.is_in_group("Bande"):
			continue
		var normal := state.get_contact_local_normal(i)
		if absf(normal.y) > 0.35:
			continue
		normal.y = 0
		normal = normal.normalized()
		var v := state.linear_velocity
		var along := v.slide(normal)
		along.y = 0
		var forward := -state.transform.basis.z
		# A separating edge contact can have a normal nearly parallel to
		# travel. Projecting onto it would erase the speed along the wall.
		if v.dot(normal) > 2.0 and forward.dot(normal) > -0.1:
			continue
		var tangent := along.normalized()
		if along.length() >= 2:
			if forward.dot(tangent) < 0.25:
				continue
		else:
			# A nose-first stop has no usable sliding direction. Only help
			# pivot under power. Don't create any forward speed at the wall.
			if not driving_forward or forward.dot(normal) > -0.5:
				continue
			tangent = normal.cross(Vector3.UP)
			var aim := forward
			if absf(steering) > 0.25:
				aim = state.transform.basis.x*steering
			elif absf(forward.dot(tangent)) < 0.25 and body.get_parent().has_method("nearest_frame"):
				aim = -body.get_parent().nearest_frame(state.transform.origin).basis.z
			if tangent.dot(aim) < 0:
				tangent = -tangent
		var turn := forward.signed_angle_to(tangent,Vector3.UP)
		var omega := state.angular_velocity
		omega.y = clampf(turn*6,-2.5,2.5)
		state.angular_velocity = omega
		var away := clampf(v.dot(normal),0.7,1.8)
		var slide := (along + normal*away).limit_length(Vector2(v.x,v.z).length())
		state.linear_velocity = slide + Vector3.UP*v.y
		break

func wheel_state(w: RayCast3D) -> Dictionary:
	if w is Easy:
		return {"spin":w.spin, "previous_global_position":w.previous_global_position,
			"previous_compression":w.previous_compression, "max_spring_length":w.max_spring_length,
			"spring_current_length":w.spring_current_length, "force_vector":w.force_vector,
			"slip_vector":w.slip_vector, "spring_force":w.spring_force,
			"wheel_to_body_torque_multiplier":w.wheel_to_body_torque_multiplier}
	return {"spin":w.spin, "prev_pos":w.prev_pos, "prev_spring_load_mm":w.prev_spring_load_mm,
		"spring_curr_length":w.spring_curr_length, "force_vec":w.force_vec,
		"slip_vec":w.slip_vec, "y_force":w.y_force}

func snapshot() -> Dictionary:
	var states: Array[Dictionary] = []
	for w in wheels:
		states.append(wheel_state(w))
	return {"id":stock_id, "powered":driving_forward, "reverse":reversing, "hold":reverse_time, "model":model, "transform":global_transform, "linear":linear_velocity, "angular":angular_velocity,
		"gear":gear, "rpm":rpm, "shift":shift_left, "time":delta_time, "steer":steering,
		"contacts":contacts, "wheels":states}

func restore(s: Dictionary) -> bool:
	if not s.get("powered",false) is bool:
		return false
	if s.get("id") != stock_id or s.get("model") != model or not s.get("wheels") is Array or s.wheels.size() != 4:
		return false
	if not s.has_all(["reverse", "hold", "transform", "linear", "angular", "time", "gear", "rpm", "shift", "steer", "contacts"]):
		return false
	if not s.transform is Transform3D or not s.linear is Vector3 or not s.angular is Vector3 \
			or not s.transform.is_finite() or not s.linear.is_finite() or not s.angular.is_finite():
		return false
	if not s.gear is int or s.gear < 1 or s.gear > GEARS.size():
		return false
	for i in 4:
		var expected := wheel_state(wheels[i])
		if not s.wheels[i] is Dictionary or not s.wheels[i].has_all(expected.keys()):
			return false
		for key: String in expected:
			if typeof(expected[key]) != typeof(s.wheels[i][key]):
				return false
	driving_forward = s.get("powered",false)
	reversing = s.reverse
	reverse_time = s.hold
	global_transform = s.transform
	linear_velocity = s.linear
	angular_velocity = s.angular
	delta_time = s.time
	gear = s.gear
	rpm = s.rpm
	shift_left = s.shift
	steering = s.steer
	contacts = s.contacts
	for i in 4:
		for key: String in wheel_state(wheels[i]):
			wheels[i].set(key, s.wheels[i][key])
	reset_physics_interpolation()
	return true
