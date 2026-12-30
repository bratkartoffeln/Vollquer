extends RefCounted
## Physical units in the source are undocumented. Keep the original curve
## knots and relative coefficients separate from Vollquer's SI conversion.
# Internal m/s to Godot units/s. The course importer uses 0.045 per
# map unit and the original integrates 21.76 map units per metre.
const TRAVEL := 21.76*0.045
const SUSPENSION_TRAVEL := 0.25 # Metres on imported vehicles.
const Turbo = preload("turbo.gd")
const MOVE_STEP := 0.5/Turbo.RATE
const ALIGN_RATE := 0.1 # Per axis and 72 Hz tyre sample (0x425c3b).
var surfaces := PackedFloat32Array()
var rows: Array[PackedFloat32Array] = []
var slot := 0
var bus_reference := PackedFloat32Array()
var speed_scales := PackedFloat32Array()
var vehicle_gears := PackedByteArray()
var shift_delays := PackedInt32Array()
var acceleration_scales := PackedFloat32Array()

var rival_engine := PackedFloat32Array()
var rival_grip := PackedFloat32Array()
var rival_pull := PackedInt32Array()
var correction := 0
# Race state survives a vehicle reset, but never a new grid or free drive.
var place_bonus := 0.0
var sampled_at := 0.0
var field_size := 1
var human_count := 1
var cpu := false
var curves: Array[PackedInt32Array] = []
var road_mean := 0.4
var rear_code := -1
var road_phase := 1.0
var grade := Vector2.ZERO # Pitch and bank, measured in the original map units.
# Separate from grade, which still controls forces and takeoff.
var tyre_grade := Vector2.INF
var prior_tyres := Vector2.INF
var shell_grade := Vector2.INF
var prior_shell := Vector2.INF
var class_speed := 1.3
var class_grip := 1.3
var steering_rows := PackedVector3Array()
var steering_length := 1.0
var rival_steering := Vector2(40,90)
var lock_angle := 0.0
var yaw_travel := 0.0 # Angle covered in the last motion() call, in radians.
var wheel_display := 0.0

func set_rival_steering(row: Vector2) -> bool:
	if not row.is_finite() or row.x<=0 or row.x>200 or row.y<=0 or row.y>500:
		return false
	rival_steering = row
	return true

func add_steering(row: Vector3) -> bool:
	if not row.is_finite() or row.x<=0 or row.x>200 or row.y<=0 or row.y>500 \
			or row.z<2 or row.z>100 or row.z!=floorf(row.z):
		return false
	steering_rows.append(row)
	return true

# 0x42329c converts the same body +0x98 used by the engine to km/h
# for the steering gain at 0x444d61. Sample once per driver command.
func _steer(input: float, surface: float) -> void:
	var settings := steering_rows[slot] if not steering_rows.is_empty() else Vector3(40,90,10)
	var gain := 0.3+maxf(0,settings.x-absf(command_speed)*3.6)/settings.y
	var target := input*gain*5/maxf(0.01,surface)
	var delay := settings.z*0.5 if target==0 else settings.z
	# 0x444e66 writes the effective angle for the next movement.
	# 0x444d0c separately smooths the visible wheels.
	lock_angle = target if auto_finish else lock_angle+(target-lock_angle)/delay
	wheel_display = lerpf(wheel_display,input,0.1)

# Windows 0x40e560. Vertical load affects both the available tyre
# force and the rate at which the chassis can change its spin.
func traction(surface: float) -> float:
	return longitudinal(surface)*9.81*cos(grade.x)*cos(grade.y)

# Automatic finish braking keeps the tyres steerable down to rest.
var auto_finish := false

# A locked tyre samples lateral slip once per 72 Hz movement. Keep
# that end rate across shorter Jolt ticks, even as the nose turns.
var slide_rate := NAN

# XZ carry planar velocity in m/s, Y carries the new yaw rate in rad/s.
# Resolve gravity in the new heading. Locked wheels oppose the previous
# direction of motion, rolling tyres cancel slip across the new heading.
func motion(dt: float, velocity: Vector3, forward: Vector3, spin: float, drive: float,
		limit: float, locked: bool, surface: float, braking := 1.0, angle: float = lock_angle,
		sampled := false, held_rate := NAN) -> Vector3:
	# Rolling tyres steer from the speed at the start of each original
	# 72 Hz movement. Shorter steps sample accelerating cars later on
	# average. Offset the sample by half the difference in step lengths.
	var speed := velocity.dot(forward)
	var half_gap := 0.0 if sampled else 0.5*maxf(0,MOVE_STEP-dt)
	if not locked and half_gap>0:
		var offset := minf(drive,limit)*half_gap
		# A correction must never steer a standing car in reverse.
		speed = 0.0 if speed*(speed-offset)<=0 else speed-offset
	var desired := velocity.dot(forward.cross(Vector3.UP))*0.2 if locked and not auto_finish else \
			-tan(angle)*speed/steering_length
	var change := limit*rows[slot][1]/8000.0*(2 if locked else 3)
	var yaw := held_rate if is_finite(held_rate) else move_toward(spin,desired,dt*change)
	yaw_travel = yaw*dt
	# While sliding or turning at the tyre limit, yaw accelerates
	# through the step. The original applies the end rate throughout.
	if locked or absf(desired-spin)>=dt*change:
		yaw_travel += half_gap*(yaw-spin)
	var nose := forward.rotated(Vector3.UP,yaw_travel)
	var side := nose.cross(Vector3.UP)
	var gravity := 9.81 if surface>0.4 else 39.24
	var slope := (nose*sin(grade.x)+side*sin(grade.y))*gravity
	var budget := limit*class_grip*dt
	var result: Vector3
	if locked and auto_finish:
		result = (velocity+slope*dt).move_toward(Vector3.ZERO,budget*braking)
		result -= side*clampf(result.dot(side),-budget,budget)
		if result.length_squared()<0.04:
			result = Vector3.ZERO
			yaw = 0
			yaw_travel = 0
	elif locked:
		result = velocity.move_toward(Vector3.ZERO,budget*braking)+slope*dt
	else:
		result = velocity+(slope+nose*minf(drive,limit))*dt
		result -= side*clampf(result.dot(side),-budget,budget)
	result.y = yaw
	return result

# Use the 72 Hz tyre clock on ramps and during braking. The original applies the
# end velocity throughout each movement. A shorter Jolt tick may span
# two such movements with opposite slip or a new steering command.
var sampled_speed := Vector3.ZERO

func sampled_motion(dt: float, phase_at_start: float, velocity: Vector3, forward: Vector3,
		spin: float, drive: float, limit: float, surface: float, angle: float,
		next_drive: float, next_angle: float, locked := false, braking := 1.0) -> Vector3:
	var remaining := MOVE_STEP-phase_at_start
	var first := minf(remaining,dt)
	var held := slide_rate if locked and phase_at_start>1e-8 else NAN
	var target := motion(remaining,velocity,forward,spin,drive,limit,locked,surface,braking,angle,true,held)
	if locked:
		slide_rate = target.y
	var turn := target.y*first
	sampled_speed = target.slide(Vector3.UP)
	if first>=dt-1e-8:
		yaw_travel = turn
		velocity.y = spin
		return velocity.lerp(target,first/remaining)
	var tail := dt-first
	var next := motion(MOVE_STEP,sampled_speed,forward.rotated(Vector3.UP,turn),target.y,
			next_drive,limit,locked,surface,braking,next_angle,true)
	if locked:
		slide_rate = next.y
	yaw_travel = turn+next.y*tail
	sampled_speed = sampled_speed.lerp(next.slide(Vector3.UP),tail/dt)
	return target.lerp(next,tail/MOVE_STEP)

func set_rivals(values: PackedFloat32Array) -> bool:
	if values.size()!=25 or values[0]<1 or values[0]>1000:
		return false
	for value in values:
		if not is_finite(value):
			return false
	for k in [1,9]:
		if values[k]!=0 or values[k+2]<=0 or values[k+2]>=values[k+4] or values[k+4]>=199 or values[k+6]!=199:
			return false
		if values[k+1]<=0 or values[k+1]>250 or values[k+3]<=0 or values[k+3]>250 \
				or values[k+5]!=0 or values[k+7]< -100 or values[k+7]>=0:
			return false
	for k in range(17,25):
		if values[k]<0.5 or values[k]>2:
			return false
	rival_engine = values
	return true

func select_class(skill: int) -> void:
	correction = rival_pull[11*skill+slot] if cpu and rival_pull.size()==44 else 0
	class_speed = 1.3 if rival_engine.is_empty() else rival_engine[17+skill]
	class_grip = 1.3 if rival_engine.is_empty() else rival_engine[21+skill]
	if cpu and not rival_grip.is_empty():
		class_grip = rival_grip[1+11*skill+slot]

# 0x42597b. Only a complete set of road codes refreshes the mean.
# A barrier under a single corner must not change all four tyres.
func read_road(codes: PackedInt32Array) -> void:
	rear_code = codes[0]%10 if codes[0]>=0 and codes[0]<30 else -1
	var total := 0.0
	for code in codes:
		if code<0 or code>=30:
			return
		total += surfaces[code%10]
	road_mean = total*0.25

func longitudinal(surface: float) -> float:
	var coefficient := rival_grip[0] if cpu and not rival_grip.is_empty() else rows[slot][0]
	return surface*coefficient

func load_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path,FileAccess.READ)
	if not file:
		return false
	var version := file.get_buffer(4).get_string_from_ascii()
	if not ((version == "VQH1" and file.get_length() == 880) or (version == "VQH2" and file.get_length() == 1276)):
		return false
	surfaces = file.get_buffer(40).to_float32_array()
	for value in surfaces:
		if not is_finite(value) or value < 0.009 or value > 10:
			return false
	rows.clear()
	for i in 11:
		file.seek(44+76*i)
		var row := file.get_buffer(76).to_float32_array()
		if version == "VQH2":
			file.seek(880+36*i)
			row.append_array(file.get_buffer(36).to_float32_array())
			if row[27] <= 0 or row[27] > 5:
				return false
		for value in row:
			if not is_finite(value) or absf(value) > 4000:
				return false
		if row[0] < 0.25 or row[0] > 3 or row[1] < 100 or row[2] <= 0 or row[2] > 1000:
			return false
		for k in range(3,row.size()-7,8):
			if not (row[k] == 0 and row[k+2] > 0 and row[k+2] < row[k+4] and row[k+4] < 199 \
					and row[k+6] == 199 and row[k+1] > 0 and row[k+1] <= 250 and row[k+3] > 0 \
					and row[k+3] <= 250 and row[k+5] == 0 and row[k+7] < 0):
				return false
		rows.append(row)
	return true

func reference_row() -> PackedFloat32Array:
	return rows[5] if bus_reference.is_empty() else bus_reference

func grip(code: int) -> float:
	return relative_grip(surfaces[code])

func relative_grip(surface: float) -> float:
	return (class_grip/1.3)*longitudinal(surface)/(surfaces[1]*reference_row()[0])

# The two interior tangents are secants through the neighbouring knots.
# Windows stores tangents and polynomial coefficients as single precision,
# then truncates the result of the polynomial to a signed integer.
static func sample(row: PackedFloat32Array, k: int) -> PackedInt32Array:
	var slopes := PackedFloat32Array([1.2,
		(row[k+5]-row[k+1])/(row[k+4]-row[k]),
		(row[k+7]-row[k+3])/(row[k+6]-row[k+2]),0])
	var result := PackedInt32Array()
	for i in 3:
		var width := row[k+2]-row[k]
		var rise := row[k+3]-row[k+1]
		var u := slopes[i]
		var v := slopes[i+1]
		var coeff := PackedFloat32Array([((u+v)*width-2*rise)/(width*width*width),
			(3*rise-(2*u+v)*width)/(width*width)])
		while result.size()<200 and result.size()<row[k+2]:
			var t := result.size()-row[k]
			result.append(int(((coeff[0]*t+coeff[1])*t+u)*t+row[k+1]))
		k += 2
	while result.size()<200:
		result.append(int(row[k+1]))
	return result

func prepare(count: int, humans := 1) -> void:
	field_size = count
	human_count = humans
	place_bonus = 0
	sampled_at = 0
	if not curves.is_empty():
		return
	for row in rows:
		curves.append(sample(row,3))
		curves.append(sample(row,11))
		curves.append(sample(row,19) if row.size()==28 else PackedInt32Array())
	if not rival_engine.is_empty():
		curves.append(sample(rival_engine,1))
		curves.append(sample(rival_engine,9))

func own_gears() -> bool:
	return not vehicle_gears.is_empty() and vehicle_gears[slot]!=0

# Table construction checks the driver at the table index. During a race
# the lookup uses the model index, even when the player is driving it.
func shared_curve() -> bool:
	return slot>=human_count and slot<field_size and not rival_engine.is_empty() and not own_gears()

func scale() -> float:
	return class_speed*(1.0 if speed_scales.is_empty() else speed_scales[slot])

func low_speed() -> float:
	return scale()*(rival_engine[5] if shared_curve() else rows[slot][7])/3.6

func max_speed() -> float:
	return scale()*(rival_engine[13] if shared_curve() else rows[slot][15])/3.6

func boost() -> float:
	return 90.0*rows[slot][2]/rows[slot][1]

func refill_rate() -> float:
	return Turbo.RATE*rows[slot][27] if rows[slot].size() == 28 else 20.0

func curve_index(kmh: float) -> int:
	var whole := int(absf(kmh))
	var factor := scale()
	var index := int(whole/factor)
	# 0x442805 divides by a binary64 constant and truncates directly
	# from x87 extended precision. At multiples of 13, 1.3 is slightly
	# larger than 13/10, so the exact quotient is below the integer.
	if whole>0 and whole%13==0 and is_equal_approx(factor,1.3):
		index = int(whole/13.0)*10-1
	return mini(199,index)

func lookup(speed: float, high: bool, reverse: bool) -> int:
	var index := 3*slot
	if reverse:
		index += 2
	else:
		if shared_curve():
			index = 3*rows.size()
		if high:
			index += 1
	return curves[index][curve_index(speed*3.6)]

# 0x442919..0x4429ff. The clock includes the start lights. The
# rank is held for just over 182 ticks, even when overtaken.
func sample_place(clock: float, place: int) -> void:
	if cpu or place<1:
		place_bonus = 0
	elif clock>sampled_at+182.0+1e-8:
		place_bonus = (place-1)*1.5
		sampled_at = clock

func acceleration(speed: float, high := false, reverse := false, update := false) -> float:
	var row := rows[slot]
	if reverse and row.size()==19:
		return clampf((9.0-speed)*3,-15,12)
	var value := lookup(speed,high,reverse)
	if update:
		if value<=3:
			weak_steps += 1
			if weak_steps>=15+extra*8:
				extra += 1
				weak_steps = 0
		else:
			extra >>= 1
	var result := (value+correction+extra+place_bonus)*1000.0/row[1]
	if not acceleration_scales.is_empty():
		result *= acceleration_scales[slot]
	return result

# Windows uses a 0..100 dial value, independent of the traction table
# selected for a full grid. CPU drivers use the twelfth engine's knots.
var engine_load := 0.0
var dial := 0.0
var engine_phase := 0.0

func rev(dt: float, speed: float, throttle: float, free: bool, slip: bool, reverse := false) -> void:
	engine_phase += dt*Turbo.RATE
	while engine_phase>=1-1e-8:
		engine_phase -= 1
		var kmh := absf(speed)*3.6
		var index := curve_index(kmh)
		var row := rows[slot]
		var limit := row[15 if gear==2 else 7]
		if cpu and not rival_engine.is_empty() and not own_gears():
			limit = rival_engine[13 if gear==2 else 5]
		elif reverse and row.size()==28:
			limit = row[23]
		var ratio := index/limit
		if ratio<=1.5:
			if free and (not cpu or throttle>0.8):
				engine_load += (absf(throttle)*100-engine_load)/6
			else:
				engine_load = ratio*66
		if slip and kmh<60:
			engine_load += (100-engine_load)/6
		dial = minf(270,dial+(engine_load*2.7-dial)*0.25)

var weak_steps := 0
var extra := 0
var gear := 1
var manual := false
var manual_reverse := false
var requests := 0
var phase := 0.0
var pull := 0.0
var previous_speed := NAN
var half_speed := NAN
var incoming_speed := NAN
var command_speed := 0.0
var command_forward := true
var launch_kick := 0.0
var previous_rear := Vector3.INF

# Windows 0x43531e and 0x435368 move the displayed shell one quarter
# towards the tyre angles at 36 Hz. Split that decay over physics ticks.
func suspend(target: Vector2, dt: float) -> void:
	if not target.is_finite() or not shell_grade.is_finite():
		shell_grade = target
		tyre_grade = target
	prior_tyres = tyre_grade
	prior_shell = shell_grade
	if target.is_finite():
		# Spread each discrete road sample over the display physics ticks.
		# Keep the shell's input at the sampled angle, without a second lag.
		var limit := Vector2.ONE*(ALIGN_RATE*dt/MOVE_STEP)
		tyre_grade += (target-tyre_grade).clamp(-limit,limit)
		shell_grade = shell_grade.lerp(target,1.0-pow(0.75,dt*Turbo.RATE))

func shell_at(fraction: float) -> Vector2:
	return prior_shell.lerp(shell_grade,fraction) if shell_grade.is_finite() else Vector2.INF

func tyres_at(fraction: float) -> Vector2:
	return prior_tyres.lerp(tyre_grade,fraction) if tyre_grade.is_finite() else Vector2.INF

func reset() -> void:
	slide_rate = NAN
	auto_finish = false
	tyre_grade = Vector2.INF
	prior_tyres = Vector2.INF
	shell_grade = Vector2.INF
	prior_shell = Vector2.INF
	road_mean = 0.4
	rear_code = -1
	road_phase = 1.0
	grade = Vector2.ZERO
	engine_phase = 0
	engine_load = 0
	dial = 0
	lock_angle = 0
	yaw_travel = 0
	wheel_display = 0
	weak_steps = 0
	extra = 0
	gear = 1
	manual_reverse = false
	requests = 0
	phase = 0
	pull = 0
	previous_speed = NAN
	incoming_speed = NAN
	half_speed = NAN
	command_speed = 0.0
	command_forward = true
	launch_kick = 0
	previous_rear = Vector3.INF

func shift(direction: int) -> void:
	var next := clampi((0 if manual_reverse else gear)+direction,0,2)
	manual_reverse = next==0
	gear = maxi(1,next)
	requests = 0

# 0x4231be..0x42334c uses the displacement of the rear axle.
# After a side impact this can oppose the longitudinal velocity.
const AXLE_TURN := 6.2831853071796 # 0x423329

func rearward(rear: Vector3, forward: Vector3, speed: float, mirrored := false) -> bool:
	var previous := previous_rear
	previous_rear = rear
	if not previous.is_finite():
		return speed<0
	var motion := rear-previous
	# 0x4232db sets the bearing to zero when both components vanish.
	# Undo the mirrored map before comparing with the original yaw.
	var sign_x := -1.0 if mirrored else 1.0
	var bearing := 0.0 if motion.x==0 and motion.z==0 else atan2(motion.z,sign_x*motion.x)
	var yaw := fposmod(atan2(forward.z,sign_x*forward.x),AXLE_TURN)
	var angle := fposmod(bearing-yaw,AXLE_TURN)
	return angle>=AXLE_TURN/4 and angle<=3*AXLE_TURN/4

# 0x442845 reads the saved km/h, after checking the rear axle direction.
static func backward_slide(backwards: bool, speed: float) -> bool:
	return backwards and absf(speed)*3.6>2

# A ground contact is resolved before the Jolt tick. The speed at a
# midpoint already passed cannot include the new collision impulse.
func before_impact(speed: float, offset: float) -> void:
	if is_finite(half_speed):
		return
	if phase>=0.5-1e-8:
		incoming_speed = speed
	elif phase+offset*Turbo.RATE>0.5+1e-8:
		half_speed = speed

# 0x4421f5..0x44226c. Only a forward-moving rear axle and more
# than 2 m/s of signed speed keep the automatic brake engaged.
func brake_before_reverse() -> bool:
	return command_forward and command_speed>2.0

# 0x42334c stores the rear axle direction relative to yaw at +0x90.
# 0x444f17 tests that angle, independently of body pitch and roll.
func automatic_gear(speed: float, forward_motion: bool) -> int:
	if not forward_motion:
		return 1
	# 0x444ef3 uses the first pair and unscaled km/h for every model.
	# Edited gearboxes can compare the same knots that supply torque.
	var local := own_gears()
	var first := 3*slot if local else 0
	var kmh := curve_index(speed*3.6) if local else mini(199,int(absf(speed)*3.6))
	return 2 if curves[first][kmh]<=curves[first+1][kmh] else 1

func advance(dt: float, speed: float, gas: float, forward_motion := true, turbo: Turbo = null,
		steering := NAN, surface := 4.0) -> float:
	launch_kick = 0
	# 0x40e60d stores the speed before the second of two 72 Hz steps.
	# 0x44276f uses it for the next command. At 120 Hz the midpoint
	# usually falls between two readings taken at the start of a tick.
	var period := dt*Turbo.RATE
	if not is_finite(half_speed) and phase>=0.5-1e-8 and phase-period<0.5-1e-8 and is_finite(previous_speed):
		var end_speed := incoming_speed if is_finite(incoming_speed) else speed
		half_speed = lerpf(end_speed,previous_speed,clampf((phase-0.5)/period,0,1))
	incoming_speed = NAN
	previous_speed = speed
	phase += period
	while phase>=1-1e-8:
		phase = maxf(0,phase-1)
		if is_finite(half_speed):
			speed = half_speed
			half_speed = NAN
		# 0x44276f and 0x44224a both read body +0x98.
		command_speed = speed
		command_forward = forward_motion
		if is_finite(steering):
			_steer(steering,surface)
		# The player retains the previous curve for this command. For
		# a CPU the shift at 0x423483 precedes both paths to 0x442178.
		var high := gear==2
		if gas<0:
			gear = 1
			requests = 0
		elif not manual:
			var desired := automatic_gear(speed,forward_motion)
			requests = requests+1 if desired!=gear else 0
			# 0x41948b initializes the delay. 0x444fb1 waits through equality.
			var delay := 30 if shift_delays.is_empty() else shift_delays[slot]
			if requests>delay:
				gear = desired
				if cpu:
					high = gear==2
		if gas==0:
			pull = -500.0*speed/rows[slot][1]
		elif gas<0 and speed>0:
			# 0x442a50. Reverse selected while still rolling forward.
			pull = lerpf(pull,-25000.0/rows[slot][1],0.2)
		else:
			# 0x44281f. When sliding backwards under power use the
			# first knot of the selected curve, not the current speed.
			var lookup_speed := 0.0 if gas>0 and backward_slide(not forward_motion,speed) else speed
			pull = lerpf(pull,gas*acceleration(lookup_speed,high,gas<0,true),0.2)
		# The original stores BOTH forces in body +0xd8. Retain the
		# combined value for the next motor sample, even after expiry.
		if turbo and turbo.active:
			var row := rows[slot]
			var strength := rival_engine[0] if cpu and not rival_engine.is_empty() else row[2]
			pull += turbo.force(speed,strength)/row[1]
			launch_kick += turbo.kick()
	return pull
