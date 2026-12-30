extends RefCounted
## A driver's sight line is limited by the inside edges of the road gates.
const Level = preload("level.gd")
const Line = preload("racing_line.gd")
const Handling = preload("handling.gd")
const Turbo = preload("turbo.gd")
var motor := Handling.new()
var turbo := Turbo.new()
var profile := PackedFloat32Array()
var sight := 0
var curve := 1.0
var steering := 0.0
var throttle := 0.0
var track := -1
const UNIT := Line.Gate.UNIT
const DRIVER_PI := 3.141596 # 0x4795b0
var origin: Line.Gate
var gates: Array[Line.Gate] = []
var grades := PackedFloat64Array()
var side := 0.0
var brake := 0
var heading_error := 0.0
var stuck := 0
var last_advance := -INF
var blocked_time := 0.0
var backing := false
var reverse_gear := false
var reverse_pressure := 0
var locked := false
var avoiding := false
var cached_section := -999
var cached_mask := -1
var surface := 0

# Lateral bias in metres and apex commitment, in fleet order. The
# wide, long chassis (5 and 8) take a shallower cut through bends.
const LINES := [
	Vector2(-2.6,.85),Vector2(3.2,1.15),Vector2(-1.25,1.0),Vector2(2.4,.95),
	Vector2(-3.45,.75),Vector2(1.45,.45),Vector2(-.55,.65),Vector2(3.65,1.2),
	Vector2(-1.95,.5),Vector2(.75,1.05),Vector2(-3.05,1.25)
]

static func racing_offset(model: int, room: float, turn: float) -> float:
	var style: Vector2 = LINES[model]
	var apex := clampf(turn*1.6,-1,1)*style.y
	return clampf(style.x*(1-.45*absf(apex))+apex,-room*.78,room*.78)

# Carry speed up to the outside rail. The loop ramp and side roads
# keep their calibrated approach. Take-off limits take precedence.
static func autobahn_target(zone: int, section: int, risk: float) -> int:
	if zone<110 or zone>=500 or section<=0:
		return zone
	return 0 if zone>=156 else zone+roundi((17+8*risk)*smoothstep(95,135,zone))

func setup(source: Handling, model: int, level: Level) -> void:
	motor.slot = model
	motor.rows = source.rows
	motor.rival_grip = source.rival_grip
	motor.rival_steering = source.rival_steering
	motor.rival_pull = source.rival_pull
	motor.rival_engine = source.rival_engine
	motor.curves = source.curves
	motor.field_size = source.field_size
	motor.human_count = source.human_count
	motor.cpu = true
	motor.surfaces = source.surfaces
	motor.speed_scales = source.speed_scales
	motor.vehicle_gears = source.vehicle_gears
	motor.shift_delays = source.shift_delays
	motor.acceleration_scales = source.acceleration_scales
	profile = level.driving_profiles.slice(9*model,9*model+9)
	track = level.course_index

func bearings(level: Level, line: Line, section: int, mask: int, lock_choice := false) -> void:
	# The road table keeps its original handedness on mirrored courses.
	mask = line.steering_mask(section,mask,-side if level.reflected else side,lock_choice)
	if section==cached_section and mask==cached_mask:
		return
	cached_section = section
	cached_mask = mask
	gates.clear()
	grades.clear()
	# Resolve each lookahead offset independently. Several offsets may
	# select the same gate, including its precomputed outgoing heading.
	origin = line.sight_gate(section,0,mask)
	surface = 0 if origin.surface in Level.AI_MARKERS else origin.surface
	for step in level.lookahead:
		gates.append(line.sight_gate(section,step,mask))
		grades.append((line.grade_height(section,step,origin)-origin.height)/(40*step))

func aim(position: Vector3, forward: Vector3, level: Level, skill: int, speed: float,
		motion: Vector3, gap := INF, axle_delta := Vector2.ZERO, other_side := 0.0,
		lane_offset := 0.0, passing := false, merge := 0.0) -> void:
	motor.select_class(skill)
	var eye := Vector2(position.x,position.z)
	var first := eye.distance_to(origin.side_a)+eye.distance_to(gates[0].side_a)
	var second := eye.distance_to(origin.side_b)+eye.distance_to(gates[0].side_b)
	side = first/maxf(0.001,second) if first>=second else -second/maxf(0.001,first)
	if level.reflected:
		side = -side
	var k := gates.size()-1
	var ray := gates[0].mid-eye
	var blocked := 0
	# When the second target is blocked, the original keeps its bearing
	# for steering but uses the first target for speed and gradient.
	while k>0:
		ray = gates[k].mid-eye
		var clear := true
		for i in k+1:
			var a := ray.angle_to(gates[k].mid-gates[i].left)
			var b := ray.angle_to(gates[k].mid-gates[i].right)
			if a*b>=0:
				clear = false
				blocked = -1 if a<0 else 1
				break
		if clear:
			break
		k -= 1
	sight = level.lookahead[k]
	var bend := 0.0
	var count := mini(k+1,gates.size()-1)
	for i in count:
		var delta := angle_difference(gates[i].heading,gates[i+1].heading)
		bend += delta*delta
	# 0x413ad9 reads effectively zero for the exceptional TRI codes.
	# Apply this only to corner planning, never to the wheels.
	var grip := 0.0 if origin.surface in Level.AI_MARKERS else motor.surfaces[surface]
	var roughness := maxf(0,(8-grip)*0.125)
	curve = 1+(0.8+roughness)*bend*(0.6+0.4*profile[6])*1.6/count
	var grade := grades[k]
	var uphill := sqrt(maxf(1,1+grade*profile[7]*1.1))
	var setting: float = profile[0]*[1.0,0.7,0.4,0.4][skill]
	var power := (0.8+0.5*setting)*uphill/(1+profile[2]*6/(k*3+6))/(1+0.4*(curve-1))
	var deficit := maxf(0,1-speed*3.6/(120+profile[3]*60))*profile[3]*1.5
	var percent := clampf((power*(1+deficit)+0.25*deficit)*100,0,100)
	throttle = int(percent)*0.01
	reverse_pressure = mini(100,int(percent*1.5))
	var facing := Vector2(forward.x,forward.z)
	# 0x413f91 wraps the signed drift for steering. 0x414033 tests the
	# unwrapped magnitude separately, subtracting it from a turn once.
	# Avoid inventing a direction for an exactly stationary Godot body.
	if motion.x!=0 or motion.z!=0:
		var sign_x := -1.0 if level.reflected else 1.0
		var heading := fposmod(atan2(forward.z,sign_x*forward.x),TAU)
		var drift := atan2(motion.z,sign_x*motion.x)-heading
		var difference := absf(drift)
		if minf(difference,2*DRIVER_PI-difference)<=DRIVER_PI/4:
			if drift< -DRIVER_PI:
				drift += 2*DRIVER_PI
			facing = facing.rotated(sign_x*drift*0.15)
	heading_error = angle_difference(facing.angle(),origin.heading)
	if lane_offset and k>0:
		# Offset the aim point, never the body. Restrict changes of
		# line to visible pavement and unwind them through hairpins.
		var edge := (gates[k].right-gates[k].left)*.5
		var width := edge.length()
		var shift := clampf(-lane_offset if level.reflected else lane_offset,-width,width)
		shift *= 1.0-smoothstep(1.05,1.9,curve)
		# Commit to the available passing lane sooner than on a normal
		# return to the preferred side, without shortening the sight line.
		var current := (eye-origin.mid).dot((origin.right-origin.left).normalized())
		var gain := clampf(ray.length()/(17.5 if passing else 22.0),1.0,4.0)
		ray += edge.normalized()*(shift+(shift-current)*(gain-1.0))
	if merge>0:
		const Highway = preload("../classic/germany/highway.gd")
		ray = ray.lerp(Highway.entry_aim(eye,level.reflected),merge)
		blocked = 0
	steering = facing.angle_to(ray)*75*(1+0.25*(curve-1))
	if track==Level.GERMANY:
		# Anticipate the turn already under way at the last 72 Hz step.
		# Map bearings and Godot yaw have opposite signs. Ease off the
		# correction at speed so a short gate cannot start a slalom.
		var fast := smoothstep(25,48,speed)
		steering = (steering+motor.yaw_travel*220*fast)*(1.28-.37*fast)
	if motor.slot in [5,8]:
		# The two long chassis have roughly twice the steering length.
		steering *= 2.1 if track==Level.GERMANY else 1.2
	steering = clampf(steering*[1.0,0.9,0.8,0.75][skill],-100,100)
	avoid(facing.angle_to(axle_delta),gap,other_side,skill)
	if blocked and k>2 and curve<2 and absf(angle_difference(origin.heading,gates[0].heading))<0.3:
		var goal := -blocked*(curve-1)*50
		steering += (goal-steering)/(2.5*maxf(1,-blocked*side))

func avoid(angle: float, gap: float, other_side: float, skill: int) -> void:
	var reach := (0.4+0.19*skill)*800*UNIT
	avoiding = gap<reach and absf(angle)<0.3
	if not avoiding:
		return
	var angle_left := (PI/2 if angle>=0 else -PI/2)-3*angle
	var goal := -40*angle_left*(1-gap/reach)
	if (other_side< -1.9 and goal<0) or (other_side>1.9 and goal>0):
		goal = -goal
	steering += (goal-steering)/curve

func zone_command(zone: int, speed: float) -> void:
	brake = 0
	if zone==500:
		throttle = 1
		reverse_pressure = 100
	if zone>0 and zone!=500:
		var excess := speed*3.6-zone
		# Modulate the throttle near a German corner target instead of
		# alternating full power and braking at successive short gates.
		if track==Level.GERMANY and excess<=7:
			throttle = minf(throttle,clampf(.62-.058*excess,0,1))
			return
		brake = clampi(int(excess*0.5),0,50)
		if brake:
			throttle = 0

# The counter at +0x60 advances once per decision in units of 36 Hz
# steps. Three local trouble spots keep a manoeuvre going after release.
func manoeuvre(section: int, forward: float, slots: int, flying := false, mirrored := false) -> void:
	var gate := absi(section)
	var special := (track==1 and gate>=85 and gate<=94 and (side>0 if mirrored else side<0)) \
			or (track==4 and section>=62 and section<=64) or (track==5 and gate>=146 and gate<=148)
	if absf(heading_error)>1.4 or (forward<25.0/3.6 and not flying) or (stuck>43.2 and special):
		stuck += slots
		if stuck>=151.2:
			stuck = 0
	else:
		stuck = 0
	# Stop reversing once the nose has room to turn. A full reverse
	# cycle can send the car 30 m back into the previous hairpin.
	if track==Level.GERMANY and backing and forward< -5:
		stuck = 102
	backing = stuck>43.2 and stuck<97.2
	if backing:
		throttle = 0
		brake = reverse_pressure
		if stuck<54:
			steering = 0
		elif special:
			steering = 100 if mirrored else -100
		else:
			steering = minf(-70,steering) if steering<0 else maxf(70,steering)
	if flying or (stuck>97.2 and stuck<108):
		steering = 0

# A body pinned sideways between the sawmill rails can rock back and
# forth without leaving the same gate. Allow a full manoeuvre and a
# second attempt, then ask for the ordinary, occupied-slot-safe return.
func needs_recovery(distance: float, dt: float) -> bool:
	if distance>=last_advance+6:
		last_advance = distance
		blocked_time = 0.0
	else:
		blocked_time += dt
	return blocked_time>=8

func reset() -> void:
	stuck = 0
	last_advance = -INF
	blocked_time = 0.0
	heading_error = 0
	backing = false
	reverse_gear = false
	locked = false
	reverse_pressure = 0
	throttle = 0
	brake = 0
	steering = 0
	turbo.interrupt()
	motor.reset()

func request(section: int, brake: bool, disabled: bool, ramp: bool, preference: float) -> bool:
	if backing or brake or disabled or turbo.charge<100 or turbo.active:
		return false
	if track==Level.GERMANY and (sight<7 or curve>1.035):
		return false
	if track==4 and absi(section)>40 and absi(section)<54:
		return false
	if track==0 and ((section>-162 and section< -156) or (section>90 and section<102)):
		return false
	return ramp or (sight>3 and curve<1.07+0.13*preference and absf(steering)<3+5*preference)

func traction() -> float:
	return motor.traction(motor.road_mean)

# 0x444d91 and 0x444e6c. All computer drivers use the twelfth steering
# row and write the angle directly. Only the visible wheels ease in.
func steer(speed: float) -> void:
	var input := int(steering)*(-0.01 if backing else 0.01)
	var row := motor.rival_steering
	var gain := 0.3+maxf(0,row.x-absf(speed)*3.6)/row.y
	motor.lock_angle = input*gain*5/maxf(0.01,motor.road_mean)
	motor.wheel_display = lerpf(motor.wheel_display,input,0.1)

func engine_step(dt: float, speed: float, backwards := false) -> float:
	var sample := motor.phase+dt*Turbo.RATE>=1-1e-8
	if sample:
		steer(speed)
	if not backing:
		reverse_gear = false
	var pedal := -brake*0.01 if reverse_gear else throttle
	var drive := motor.advance(dt,speed,pedal,not backwards,turbo)
	# 0x442178 applies the old gear's force first. 0x44224a releases
	# the brake at 2 m/s and reapplies it if a shove accelerates the
	# car forward, even while reverse remains selected.
	if sample and backing and brake>5 and not motor.brake_before_reverse():
		reverse_gear = true
	if sample or not reverse_gear:
		locked = brake>50 and (not reverse_gear or motor.brake_before_reverse())
	return drive

# XZ carry velocity in m/s. Y returns spin, with the same sign as Godot yaw.
func integrate(dt: float, velocity: Vector3, facing: Vector3, spin: float, pace: float) -> Vector3:
	# The fixed 72 Hz field step ends at or before the next motor sample.
	return motor.motion(dt,velocity,facing,spin,motor.pull*pace,traction(),locked,motor.road_mean)
