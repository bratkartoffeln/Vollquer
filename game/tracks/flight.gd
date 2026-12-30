extends RefCounted
## Four body probes in map units, sampled at the original 72 Hz.
const Random = preload("classic_random.gd")
const Impact = preload("impact.gd")
const Level = preload("level.gd")
const STEP := 1.0/72.0
const RAIL_STEP := 2*STEP
const UNIT := 0.021
const STEP_UP := 35*UNIT
const GRAVITY := 0.2
const FLOAT_EPSILON := 1.0/8388608.0
const Handling = preload("handling.gd")
const TRAVEL := Handling.TRAVEL
const NOSE_RATE := 0.01
const ALIGN_RATE := Handling.ALIGN_RATE
const FLIP_RATE := 0.078
const FLIP_STEPS := 80
var somersault := false
var hull := AABB()
var corners := PackedVector3Array()
var rear_contacts := PackedVector3Array()
var road_slots := PackedInt32Array()
var steering_slot := Level.SurfaceGrid.NO_SLOT
var landing_samples := 0
var grid: Level.SurfaceGrid
var reflected := false
var previous_road := Vector3.INF
var previous_heading := 0.0
var previous_forward := 0.0
var upper := false
var rail_contact := false
var contact_upper := false
var rail_upper := false
var rail_start := Vector3.INF
var rail_heading := 0.0
var codes := PackedInt32Array([-1,-1,-1,-1])
var elevations := PackedFloat64Array([0,0,0,0])
var ramp := -1
var ski_ramp := false
var shortened := false
var previous := Vector3.ZERO
var previous_speed := 0.0 # Last physics frame.
var probe_speed := 0.0 # Last 72 Hz sample.
var phase := 0.0
var ground := NAN
var rocks := 0
var rail_phase := 0.0
var rail_rebound := false
var rail_kmh := NAN
var next_footprint_kmh := NAN
var rail_side := 0 # Same bit order as the two rear probes.
var landing_step := 0
var landing_mean := NAN
var rear_over_gap := false
var over_water := false
var landing_compact := false
var landed_on_grid := false
var landing_remainder := -1.0
var landing_origin_y := NAN
var crossing_point := Vector3.INF
var exit_point := Vector3.INF
var landing_gap := 0.0
var prior_kmh := NAN
var landing_rail_contact := false
var landing_kmh := 0.0
var landing_dust := false
var bounce_time := -1.0
var bounce_rate := 0.0
var bounce_y := 0.0
var bounce_gap := 0.0
var touchdown_pitch := NAN
var released := false
var bottom := NAN
var step_bottom := NAN
var step_lift := 0.0
var ramp_lift := 0.0
var rate := 0.0
var yaw := 0.0
var spin := 0.0
var pitch := 0.0
var bank := 0.0

# Windows 0x42288f compares body Y against mean road height plus 30.
# Resting body Y already includes five map units (0x423ac2).
const CREST := 32 # A course has at most 32 numbered ramps (0..31).
const CLEARANCE := (30-5)*UNIT
var hill_phase := 0.0
var hill_ground := NAN
var hill_y := NAN
var hill_from := NAN
var lift_from := 0.0
var hill_rate := 0.0
var hill_compact := false
var tyre_compact := false

func reset_hill() -> void:
	hill_ground = NAN
	hill_y = NAN
	hill_from = NAN
	lift_from = 0.0
	hill_rate = 0
	hill_phase = 0

# Only continuous driving surfaces can launch a car over a crest. The
# numbered ramps and the separate open-edge check own gaps in the grid.
func hill_sample(at: Vector3, heading: float, kmh: float) -> float:
	var deck := upper
	hill_compact = measure(at+Vector3.UP*(5*UNIT),heading,1+kmh/220)
	upper = deck
	return hill_mean()

func hill_mean() -> float:
	var total := 0.0
	var bridge := false
	var below := false
	for i in 4:
		var code := codes[i]
		if code<0 or code>=30:
			return NAN
		bridge = bridge or (code>=10 and code<20)
		below = below or code>=20
		total += elevations[i]
	# A bridge can carry a crest. Never average it with the lower crossing.
	return NAN if bridge and below else total*0.25

func hill_lift() -> float:
	return maxf(0,hill_y-hill_ground) if is_finite(hill_y) else 0.0

# The airborne flag changes the driving model only after 25 units.
# Before that, the suspension can already carry all four tyres clear.
# Interpolate clearance on the same clock as the underside, including
# the last fraction of a hop when hill_lift() has already reached zero.
func ride_lift(progress := 1.0) -> float:
	if bounce_time>=0:
		return maxf(0,bounce_gap)
	if ramp>=0:
		return ramp_lift
	if not is_finite(hill_from):
		return hill_lift()
	return lerpf(lift_from,hill_lift(),clampf(progress,0,1))

# A single map unit of tolerance avoids flickering tyre effects on
# nearly flat surfaces. The handling flag still uses CLEARANCE.
func tyres_clear(progress := 1.0) -> bool:
	return ride_lift(progress)>UNIT

# The player drives through Jolt ticks that may end between tyre samples.
# Use the same pre-motion road mean as the rivals, once per 72 Hz step.
func ride_height(sampled: bool, progress: float, bottom_y: float) -> float:
	if sampled:
		var y := hill_mean()
		if not is_finite(y) or absf(y-bottom_y)>STEP_UP:
			reset_hill()
			return NAN
		lift_from = hill_lift()
		hill_from = hill_y if is_finite(hill_y) else bottom_y
		hill_step(y,rail_kmh,hill_compact!=tyre_compact)
		hill_compact = tyre_compact
	if not is_finite(hill_from):
		return NAN
	# Extrapolate only the fraction beyond the boundary. The next tyre
	# sample replaces this estimate before the next full step.
	if progress>1:
		return hill_y-(progress-1)*hill_rate*UNIT
	return lerpf(hill_from,hill_y,progress)

func supports_descent(axle_y: float, travel: float) -> bool:
	if upper or tyre_compact or not grid:
		return false
	# On the unnumbered snow strip the centre can be substantially
	# lower than the long footprint, even with both axles on the road.
	var ski := landed_on_grid and codes.count(19)==4
	if not ski and (contact_upper or absf(hill_ground-axle_y)>STEP_UP):
		return false
	var lowest := INF
	var highest := -INF
	for i in 4:
		if not ski and (codes[i]<0 or codes[i]>=10):
			return false
		lowest = minf(lowest,elevations[i])
		highest = maxf(highest,elevations[i])
	return axle_y>=lowest-travel and axle_y<=highest+travel

func hill_step(y: float, kmh: float, resized := false) -> bool:
	if not is_finite(y) or not is_finite(hill_ground) or absf(hill_ground-y)>STEP_UP:
		hill_rate = 0
		hill_ground = y
		hill_y = y
		return false
	hill_rate += GRAVITY
	hill_y -= hill_rate*UNIT
	if hill_y<y:
		hill_y = y
		# 0x425de4 substitutes the new road mean for the previous one.
		# This only changes the rate on contact (0x423b00). A body
		# already above the road continues its arc through the resize.
		hill_rate = 0 if resized else limit((hill_ground-y)/UNIT,kmh)
	hill_ground = y
	return hill_y>y+CLEARANCE

func crest(prior: Vector3, at: Vector3, old_heading: float, heading: float, kmh: float, dt: float) -> bool:
	# Ignore teleports and remote repositioning between samples.
	if not grid or (prior-at).slide(Vector3.UP).length()>110*dt+0.6:
		reset_hill()
		return false
	hill_phase += dt
	while hill_phase>=STEP-1e-8:
		hill_phase -= STEP
		var t := 1-hill_phase/dt
		var compact := hill_compact
		var y := hill_sample(prior.lerp(at,t),lerp_angle(old_heading,heading,t),kmh)
		if hill_step(y,kmh,compact!=hill_compact):
			return true
	return false

# 0x41e3a2 expands the shell around the model origin, excluding wheels.
# These corners also serve contacts with other cars and loose props.
static func contact_hull(box: AABB) -> AABB:
	return AABB(box.position*1.1,box.size*1.1)

func configure(box: AABB, level: Level = null) -> void:
	if level:
		grid = level.surface_grid
		reflected = level.reflected
	# Original local +X points forward. The vehicle importer turns it
	# into -Z. Start at the rear left and walk around the body.
	hull = contact_hull(box)
	corners = PackedVector3Array([
		Vector3(hull.position.x,0,hull.end.z),Vector3(hull.end.x,0,hull.end.z),
		Vector3(hull.end.x,0,hull.position.z),Vector3(hull.position.x,0,hull.position.z)])

func reset(keep_section := false) -> void:
	previous_road = Vector3.INF
	if not keep_section:
		steering_slot = Level.SurfaceGrid.NO_SLOT
		landing_samples = 0
	rear_contacts.clear()
	road_slots.clear()
	somersault = false
	landing_dust = false
	crossing_point = Vector3.INF
	exit_point = Vector3.INF
	landing_gap = 0.0
	rear_over_gap = false
	over_water = false
	landed_on_grid = false
	landing_remainder = -1.0
	bounce_time = -1
	reset_hill()
	upper = false
	rail_contact = false
	contact_upper = false
	rail_upper = false
	rail_start = Vector3.INF
	released = false
	ramp = -1
	ski_ramp = false
	shortened = false
	phase = 0
	rail_phase = 0
	rail_rebound = false
	rail_kmh = NAN
	next_footprint_kmh = NAN
	ground = NAN
	bottom = NAN
	step_bottom = NAN
	step_lift = 0
	ramp_lift = 0
	rate = 0

static func limit(down: float, kmh: float) -> float:
	if (kmh<50 and absf(down)>4) or down>kmh*0.05:
		return 0
	return down

static func height_range(kmh: float) -> float:
	return (100+kmh*0.5)*UNIT

# SRF codes 10..19 enter the upper route. An ordinary road clears
# the flag only within 20 height units. Crossing a low road (20..29)
# cannot switch a jumping car onto it. The two passes share this flag.
func measure(at: Vector3, heading: float, scale: float, track_rear := false, support := false,
		track_finish := false) -> bool:
	if track_rear:
		rear_contacts.clear()
	if track_rear or track_finish:
		road_slots.clear()
	var axes := Basis(Vector3.UP,heading)
	var compact := false
	rail_contact = false
	for pass_index in 2:
		for i in 4:
			var point := at+axes*corners[i]*scale
			var sample := grid.contact(point,reflected,support)
			if (track_rear or track_finish) and pass_index==0 and grid.slot_count:
				road_slots.append(int(sample.z))
			var code := int(sample.x)
			codes[i] = code
			elevations[i] = sample.y
			# Retain the full rear footprint even if a barrier at the front
			# forces a second, smaller set of probes for the suspension.
			if track_rear and pass_index==0 and i<2 and code>=0 and code<100:
				rear_contacts.append(Vector3(point.x,sample.y,point.z))
			if code>=10 and code<20:
				upper = true
			elif code>=0 and code<10 and at.y<sample.y+20*UNIT:
				upper = false
			if pass_index==0 and code>19:
				compact = true
			# Both rear probes can still be on a bridge while one front
			# corner sees a lower road and the other sees its cliff. The
			# probe order must not turn that cliff into a mirrored rail.
			var leaving_deck := i>=2 and codes[0]>=10 and codes[0]<20 and codes[1]>=10 and codes[1]<20
			if Level.SurfaceGrid.blocks_car(code,upper or leaving_deck):
				rail_contact = true
		# 0x425097 and 0x426f91 check the full footprint. A smaller
		# suspension pass must not turn a cliff into a new steering gate.
		if track_rear and pass_index==0:
			if landing_samples>0:
				landing_samples -= 1
			elif road_slots.size()==4 and road_slots[0]==road_slots[1] and road_slots[0]!=Level.SurfaceGrid.NO_SLOT \
					and codes[0]>=0 and codes[0]<100 and codes[3]>=0:
				steering_slot = road_slots[0]
		if not compact:
			break
		scale *= 0.5
	# Tyre and rebound callers restore the flight state after sampling.
	# Keep the deck belonging to this contact alongside its flag.
	contact_upper = upper
	return compact

# Grounded cars share the flight probes, including the half-size pass.
# Keep the approach's deck flag separate from these tyre samples.
func tyres(motor: Handling, road: Vector3, heading: float, speed: float, dt: float) -> bool:
	# A 120 Hz physics tick may straddle a 72 Hz sample. Evaluate the
	# footprint at that boundary, including the speed-dependent baseline.
	var sampled := motor.road_phase>=1-1e-8
	if sampled:
		motor.road_phase = maxf(0,motor.road_phase-floorf(motor.road_phase+1e-8))
		# The first supported tick can follow a reset or a landing.
		# Start the next rail check at the actual tyre sample boundary.
		rail_phase = motor.road_phase*STEP
		# A rebound changes speed instantly. Never interpolate a tyre
		# sample across the impulse and the separation displacement.
		if rail_rebound and motor.road_phase>1e-8:
			_read_tyres(motor,rail_start,rail_heading,rail_kmh/3.6)
		elif motor.road_phase>0 and previous_road.is_finite() and dt>0:
			var late := clampf(motor.road_phase*STEP/dt,0,1)
			_read_tyres(motor,road.lerp(previous_road,late),lerp_angle(heading,previous_heading,late),
					lerpf(speed,previous_forward,late))
		else:
			_read_tyres(motor,road,heading,speed)
	rail_rebound = false
	previous_road = road
	previous_heading = heading
	previous_forward = speed
	motor.road_phase += dt/STEP
	return sampled

func _read_tyres(motor: Handling, road: Vector3, heading: float, speed: float) -> void:
	# 0x422636 sizes the footprint before 0x40e60d measures speed.
	# 0x42329c saves that pre-motion speed for the next 72 Hz sample.
	# The road and the subsequent wall test use the same hull, even
	# if the car has accelerated or rebounded in the meantime.
	var deck := upper
	var current := absf(speed)*3.6
	var kmh := next_footprint_kmh if is_finite(next_footprint_kmh) else current
	next_footprint_kmh = current
	rail_kmh = kmh
	rail_start = road
	rail_heading = heading
	var scale := 1+kmh/220
	var compact := measure(road+Vector3.UP*(5*UNIT),heading,scale,true)
	tyre_compact = compact
	upper = deck
	motor.read_road(codes)
	# A barrier or a road on another level must not tilt the car.
	var heights := elevations.duplicate()
	for i in 4:
		if codes[i]<0 or codes[i]>=80 or absf(heights[i]-road.y)>height_range(kmh):
			heights[i] = road.y
	motor.grade = angles(heights,scale*0.5 if compact else scale,compact,motor.grade)

func angles(heights: PackedFloat64Array, scale: float, compact: bool, prior: Vector2) -> Vector2:
	# Windows 0x425b79. Speed extends the longitudinal baseline only.
	var longitudinal := (heights[0]+heights[1]-heights[2]-heights[3])*0.5
	var lateral := (heights[0]+heights[3]-heights[1]-heights[2])*0.5
	var length := maxf(0.001,(corners[0].z-corners[3].z)*scale)
	var width := maxf(0.001,(corners[1].x-corners[0].x)*(0.5 if compact else 1.0))
	return Vector2(move_toward(prior.x,asin(clampf(longitudinal*0.045/(UNIT*length),-0.95,0.95)),ALIGN_RATE),
			move_toward(prior.y,asin(0.6*clampf(lateral*0.045/(UNIT*width),-0.95,0.95)),ALIGN_RATE))

func _probe(space: PhysicsDirectSpaceState3D, at: Vector3, heading: float, kmh: float, landing_y := -INF) -> bool:
	var heights := PackedFloat64Array([0,0,0,0])
	var invalid := 0
	var reach := height_range(kmh)
	var landing := is_finite(landing_y)
	var scale := 1+kmh/220
	var compact := false
	rocks = 0
	if grid:
		compact = measure(at+Vector3.UP*(5*UNIT),heading,scale,false,true)
		if compact:
			scale *= 0.5
		for i in 4:
			heights[i] = elevations[i]
			if codes[i]==110:
				rocks |= 1<<i
			if codes[i]<0 or codes[i]>=80 or (is_finite(ground) and absf(heights[i]-ground)>reach):
				invalid |= 1<<i
	else:
		var ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.ZERO,1|Level.CROSSING)
		var above := maxf(reach,landing_y-at.y)+STEP_UP if landing else 2.0
		for pass_index in 2:
			invalid = 0
			rocks = 0
			for i in 4:
				var p := at+corners[i].rotated(Vector3.UP,heading)*scale
				ray.from = p+Vector3.UP*above
				ray.to = p-Vector3.UP*40
				var hit := space.intersect_ray(ray)
				var y: float = hit.position.y if hit else NAN
				if not hit or hit.collider.has_meta("contact_code") or hit.normal.y<0.45 \
						or (is_finite(ground) and absf(y-ground)>reach):
					invalid |= 1<<i
				if hit and hit.collider.get_meta("contact_code",0)==110:
					rocks |= 1<<i
				heights[i] = y
			if invalid==0 or pass_index==1:
				break
			compact = true
			scale *= 0.5
	if invalid!=15:
		for i in 4:
			if invalid & (1<<i):
				heights[i] = ground-rate*UNIT if is_finite(ground) else at.y
	var y := (heights[0]+heights[1]+heights[2]+heights[3])*0.25
	if landing:
		ground = y
		return is_finite(y)
	if is_finite(y):
		var grade := angles(heights,scale,compact,Vector2(pitch,bank))
		pitch = grade.x
		bank = grade.y
	if invalid==15 or not is_finite(y):
		return false
	if not is_finite(ground):
		bottom = y
	else:
		rate += GRAVITY
		bottom -= rate*UNIT
		if bottom<y:
			# The interpolated Vector3 can differ by one float step at
			# a grazing contact. Snap to the surface without turning
			# that rounding error into a new upward launch velocity.
			var grazing := rate<0 and y-bottom<=at.length()*FLOAT_EPSILON
			bottom = y
			# A change of probe spacing must not act like a vertical step.
			# An oblique run-up can switch from a lower surface to the
			# ramp within one sample. That step is not a launch slope.
			if shortened!=compact or y-ground>STEP_UP:
				rate = 0
			elif not grazing:
				rate = limit((ground-y)/UNIT,kmh)
	ground = y
	shortened = compact
	return true

# At the start of ramp tracking there is no previous ground mean yet.
# Recover one sample along the incoming path. On a descent, starting with
# zero fall speed would leave the car floating above the narrowing probes.
func entry_drop(at: Vector3, heading: float, kmh: float) -> float:
	var axes := Basis(Vector3.UP,heading)
	var scale := 1+kmh/220
	var sum := 0.0
	for i in 4:
		var sample := grid.contact(at+axes*corners[i]*scale+Vector3.UP*(5*UNIT),reflected,true)
		# Never inherit a drop from a different deck or a reduced footprint.
		if sample.x<0 or sample.x>=20 or codes[i]<0 or codes[i]>=20 \
				or (sample.x>=10)!=(codes[i]>=10) or absf(sample.y-elevations[i])>STEP_UP:
			return 0
		sum += sample.y
	return limit(maxf(0,(sum*0.25-ground)/UNIT),kmh)

func approach(space: PhysicsDirectSpaceState3D, index: int, point: Vector3, prior: Vector3, heading: float,
		speed: float, dt: float, grade := Vector2.ZERO, prior_phase := 0.0, sampled := false) -> bool:
	# A driven rival advances exactly one movement step per tyre sample.
	# Its two positions already have matching speeds, including on entry.
	var next_kmh := next_footprint_kmh if sampled else NAN
	if ramp!=index:
		var entry_kmh := rail_kmh if sampled else speed*3.6
		var entry_heading := previous_heading if sampled else heading
		reset(true)
		phase = prior_phase
		pitch = grade.x
		bank = grade.y
		ramp = index
		previous = prior
		previous_speed = speed
		probe_speed = speed
		_probe(space,prior,entry_heading,entry_kmh)
		# A restart can put the front probes beyond the lip on the very
		# first sample. Recover a short run-up along the current heading.
		if shortened:
			var stride := Vector3.FORWARD.rotated(Vector3.UP,heading)*speed*STEP*TRAVEL
			ground = NAN
			for i in range(6,-1,-1):
				_probe(space,prior-stride*i,heading,speed*3.6)
			if landing_samples>0:
				# The reconstructed run-up predates touchdown. The previous
				# tyre step already aligned the chassis once after impact.
				pitch = grade.x
				bank = grade.y
		elif grid and is_finite(ground) and dt>0:
			var stride := (point-prior).slide(Vector3.UP)*(STEP/dt)
			rate = entry_drop(prior-stride,heading,speed*3.6)
	phase += dt
	while phase>=STEP-1e-8:
		phase -= STEP
		var fraction := 1-phase/dt
		var at := previous.lerp(point,fraction)
		step_bottom = bottom
		step_lift = maxf(0,bottom-ground) if is_finite(bottom) and is_finite(ground) else 0.0
		if released:
			# The previous probe already integrated height and gravity
			# for the last driven step (0x42286b). This sample ends its
			# horizontal travel. The next fall step belongs to flight.
			return true
		# The positions use the current sample, the footprint its previous
		# speed. A shorter baseline can miss the lip one step too early.
		var kmh := next_kmh if is_finite(next_kmh) else probe_speed*3.6
		probe_speed = lerpf(previous_speed,speed,fraction)
		if not _probe(space,at,heading,kmh) and is_finite(bottom):
			# Advance the inherited height through the unsupported step.
			rate += GRAVITY
			bottom -= rate*UNIT
			released = true
		elif bottom>ground+CLEARANCE:
			# 0x42288f also sets the air flag on a numbered ramp when
			# the road is still in probe range but has fallen away.
			return true
	previous = point
	previous_speed = speed
	return false

# The ramp probes run before Jolt moves the chassis. Target the end of
# this physics tick, including the last driven step beyond the lip.
func ramp_height(dt: float, predicted: float) -> float:
	ramp_lift = 0
	if not is_finite(step_bottom) or not is_finite(bottom):
		return NAN
	var progress := (phase+dt)/STEP
	var y := bottom-(progress-1)*rate*UNIT if progress>1 else lerpf(step_bottom,bottom,progress)
	# A shortened footprint on a steep face can place the probe mean
	# far below the chassis. Never pull the car through the ramp.
	if absf(y-predicted)>(STEP_UP if ski_ramp else UNIT):
		return NAN
	ramp_lift = lerpf(step_lift,maxf(0,bottom-ground),minf(1,progress))
	return y

# Stop at each 72 Hz boundary, even if a frame spans several steps.
static func substep(elapsed: float, end: float) -> float:
	var next := (floorf(elapsed/STEP+1e-8)+1)*STEP
	return minf(end,next)-elapsed

# Windows 0x423ac2 compares the new underside to the mean sampled
# before moving. The probe spacing uses the previous forward speed.
func sample_landing(at: Vector3, velocity: Vector3, elapsed: float, drop: float) -> void:
	if not grid or absf(elapsed/STEP-roundf(elapsed/STEP))>1e-8:
		return
	var axes := Basis(Vector3.UP,yaw+spin*elapsed)
	var kmh := absf(velocity.dot(axes.z))*3.6
	landing_kmh = prior_kmh if is_finite(prior_kmh) else kmh
	var scale := 1+landing_kmh/220
	prior_kmh = kmh
	var prior := exit_point if exit_point.is_finite() else crossing_point
	crossing_point = Vector3.INF
	exit_point = Vector3.INF
	landing_mean = NAN
	rear_over_gap = false
	over_water = false
	landing_origin_y = at.y
	if corners.size()!=4:
		return
	var deck := upper
	landing_compact = measure(at+Vector3.UP*(5*UNIT),yaw+spin*elapsed,scale,false,false,true)
	upper = deck
	landing_rail_contact = rail_contact
	if deck and _sample_crossing(at,prior,drop+GRAVITY*roundf(elapsed/STEP)):
		return
	# All four probes over the same hazard. Resolve the height before
	# horizontal travel, then classify rock or water (0x423b90, 0x423c65).
	if deck and codes[0] in [110,131] and codes.count(codes[0])==4:
		var down := drop+GRAVITY*(roundf(elapsed/STEP)+1)
		var surface := (elevations[0]+elevations[1]+elevations[2]+elevations[3])*0.25
		over_water = codes[0]==131
		if down>0 and at.y-down*UNIT<surface:
			crossing_point = Vector3(at.x,surface,at.z)
		return
	# A cliff without a lower road has no crossing history. The last
	# landing probe already sampled this position, including extrapolated
	# rock heights. Resolve a rear impact before the step clears the lip.
	if deck and not prior.is_finite() and landing_step>0 and rocks==3 and codes[0]==110 and codes[1]==110 \
			and codes[2]>=10 and codes[2]<20 and codes[3]>=10 and codes[3]<20:
		var down := drop+GRAVITY*(landing_step+1)
		if down>0 and at.y-down*UNIT<ground:
			crossing_point = Vector3(at.x,ground,at.z)
			return
		# The centre can already intersect the bank while the two
		# rear probes still see rock. Keep the pre-motion result even
		# when the end-of-step probe has just cleared the lip.
		rear_over_gap = true
	var total := 0.0
	for i in 4:
		# Keep the separate crossing, rock and missing-road checks at gaps.
		if codes[i]<0 or codes[i]>=20:
			return
		total += elevations[i]
	landing_mean = total*0.25

# Windows 0x4256f9..0x425945. At a lower crossing the front probes
# may already be on the rock bank. Extrapolate only the unsupported
# corners. Once all four reach rock the raw heights apply again.
func _sample_crossing(at: Vector3, prior: Vector3, down: float) -> bool:
	# At the exit the front may already be on the upper road while the
	# first rear probe still reports rock (Windows 0x423b90). Keep the
	# previous mean through this transition, not across the takeoff lip.
	var exiting := false
	var total := 0.0
	var valid := 0.0
	var count := 0
	var reach := 100+landing_kmh*0.5
	for i in 4:
		if codes[i]>=10 and codes[i]<30:
			if codes[i]<20:
				if not prior.is_finite():
					return false
				exiting = true
			if not prior.is_finite() or int(absf(elevations[i]-prior.y)/UNIT)<=reach:
				valid += elevations[i]
				count += 1
		elif codes[i]!=110:
			return false
		total += elevations[i]
	if count==0 and not prior.is_finite():
		return false
	if count>0 and count<4 and prior.is_finite():
		total = valid+(4-count)*(prior.y-down*UNIT)
	# When the first rear probe reaches the upper road the original
	# still rejects a rise over 35 units (0x423bc0). Switching from
	# the shortened footprint to the full one clears it (0x425de4).
	var point := Vector3(at.x,total*0.25,at.z)
	if exiting:
		if not codes.has(110):
			return false
		var rise := point.y-prior.y>STEP_UP and landing_kmh>=50
		if codes[0]==110 and (codes[1]==110 or not rise):
			exit_point = point
			return false
		if not rise:
			return false
	crossing_point = point
	return true

# A descending car may reach the sampled ground and sweep into the
# opposite rock face in the same 72 Hz step. Windows settles the height
# first (0x423ac2), then tests the rear code (0x423b90). Preserve that
# decision across shorter Godot frames until missed_landing resolves it.
func ground_before_wall(drop: float, elapsed: float) -> bool:
	var point := crossing_point if crossing_point.is_finite() else exit_point
	if not point.is_finite():
		return false
	var down := drop+GRAVITY*ceilf(elapsed/STEP-1e-8)
	if down<=0 or landing_origin_y-down*UNIT>=point.y:
		return false
	crossing_point = point
	return true

# A descending car can already reach the upper deck with its front
# axle while the centre of the body intersects the steep face below.
static func clears_lip(level: Level, at: Vector3, basis: Basis, axle_z: float, kmh: float) -> bool:
	var front := at-basis.z.slide(Vector3.UP).normalized()*absf(axle_z)
	var ray := PhysicsRayQueryParameters3D.create(front+Vector3.UP*height_range(kmh),front-Vector3.UP*STEP_UP,1)
	var edge := level.get_world_3d().direct_space_state.intersect_ray(ray)
	return not edge.is_empty() and edge.normal.y>0.45 and level.deck_at(edge.position)==10

# 0x423ac2 resolves the fall before horizontal travel. If the sampled
# crossing stops this step, shorter physics frames must not show the
# car passing through the surface and snapping back at the 72 Hz tick.
# Return the stop position while keeping the impact clock unchanged.
func crossing_stop(initial_drop: float, steps: float, bottom: float) -> Vector3:
	if not crossing_point.is_finite() or not is_finite(landing_origin_y):
		return Vector3.INF
	var down := initial_drop+GRAVITY*ceilf(steps-1e-8)
	if down<=0 or landing_origin_y-down*UNIT>=crossing_point.y:
		return Vector3.INF
	return Vector3(crossing_point.x,maxf(bottom,crossing_point.y),crossing_point.z)

func awaiting_landing(y: float, elapsed: float) -> bool:
	return is_finite(landing_mean) and (absf(elapsed/STEP-roundf(elapsed/STEP))>1e-8 or y>=landing_mean)

# A long jump can reach a downhill section well below the landing marker.
# Between grid samples the underside may already be just inside the road.
func road_below(space: PhysicsDirectSpaceState3D, at: Vector3, elapsed: float) -> bool:
	if absf(landing_mean-at.y)<=STEP_UP and awaiting_landing(at.y,elapsed):
		return true
	var ray := PhysicsRayQueryParameters3D.create(at,at-Vector3.UP*40,1)
	return not space.intersect_ray(ray).is_empty()

# A rising road can catch a car before the top of its arc. As in
# 0x423ac2, compare the new underside to the last four ground probes.
# Do not pull a car up through an overpass or across a missing corner.
func uphill_contact(y: float, elapsed: float) -> bool:
	if upper or somersault or not is_finite(landing_mean) or awaiting_landing(y,elapsed):
		return false
	if landing_mean-y>STEP_UP:
		return false
	for code in codes:
		if code<0 or code>=10:
			return false
	return true

# On steep descents the extended rear probes can hold the mean above
# the centre ray's usual reach. Only accept the lower hit on the same
# ordinary road, between the measured heights and inside a sampled sector.
func _descending_road(hit: Vector3, lowest: float) -> bool:
	if upper or not grid or hit.y>=landing_mean or hit.y<lowest:
		return false
	var sample := grid.contact(hit,reflected)
	# The unnumbered ski slope has no navigation slot. Require the
	# same upper snow surface at the centre and at all four corners.
	if sample.x==19 and codes.count(19)==4:
		return absf(sample.y-hit.y)<0.12
	for code in codes:
		if code<0 or code>=10:
			return false
	return sample.x>=0 and sample.x<10 and absf(sample.y-hit.y)<0.12 \
			and sample.z!=Level.SurfaceGrid.NO_SLOT and road_slots.has(int(sample.z))

func landing_road(space: PhysicsDirectSpaceState3D, prior: Vector3, at: Vector3, elapsed: float) -> Dictionary:
	landed_on_grid = false
	# Wait for the next grid sample when a rear corner still lies
	# below the lip. The centre ray alone can already hit the road.
	if rear_over_gap or crossing_point.is_finite() or (exit_point.is_finite() and (rocks & 3)!=0):
		return {}
	var top := Vector3(at.x,prior.y+STEP_UP,at.z)
	var bottom := at
	var lowest := INF
	if is_finite(landing_mean):
		# The chassis may cross the sampled height between two 72 Hz ticks.
		# Keep the entire support band in reach until that tick finishes,
		# even when the centre of a banked mesh is higher than the mean.
		if prior.y < landing_mean and landing_mean-maxf(prior.y,landing_origin_y) <= STEP_UP:
			top.y = landing_mean+STEP_UP
		bottom.y -= STEP_UP
		if not upper and at.y<landing_mean:
			lowest = minf(minf(elevations[0],elevations[1]),minf(elevations[2],elevations[3]))
			bottom.y = minf(bottom.y,lowest-UNIT)
	var road := space.intersect_ray(PhysicsRayQueryParameters3D.create(top,bottom,1))
	if road.is_empty() or road.normal.y<=0.45:
		return {}
	# Only use the grid on the same road as the physical support.
	if is_finite(landing_mean) and (absf(road.position.y-landing_mean)<=STEP_UP or _descending_road(road.position,lowest)):
		if awaiting_landing(at.y,elapsed):
			return {}
		landing_gap = maxf(0,landing_mean-road.position.y)
		road.position.y = landing_mean
		landed_on_grid = true
	elif road.position.y<at.y:
		return {}
	return road

# Resolve tilt without rotating the horizontal heading towards the slope.
static func landing_basis(heading: float, normal: Vector3) -> Basis:
	var forward := Vector3.FORWARD.rotated(Vector3.UP,heading)
	forward.y = -forward.dot(normal)/normal.y
	return Basis.looking_at(forward,normal)

# At a side edge the chassis centre can graze a road while both
# wheels on one side are over empty space. Keep the current flight.
static func supported(space: PhysicsDirectSpaceState3D, road: Vector3, heading: float, wheels: Array) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.ZERO,1)
	for side in 2:
		var grounded := false
		for i in [side,side+2]:
			# The camera offsets the meshes for presentation. Contact
			# uses the actual hub, even when the last frame was interpolated.
			var wheel: Vector3 = wheels[i].get_meta("mount",wheels[i].position).slide(Vector3.UP)
			var point := road+wheel.rotated(Vector3.UP,heading)
			ray.from = point+Vector3.UP*STEP_UP
			ray.to = point-Vector3.UP*STEP_UP
			var hit := space.intersect_ray(ray)
			if hit and hit.normal.y>0.45:
				grounded = true
				break
		if not grounded:
			return false
	return true

# Windows 0x423b1c. Vertical rates are in map units per 72 Hz step.
static func rebound(down: float) -> float:
	return maxf(-15,-0.2*down if down>8 else 0.5*down)

# The suspension aligns to the road immediately. The flight angle only
# returns by 0.1 rad per grounded 72 Hz step (Windows 0x425c3b).
func rebound_pitch(target: float) -> float:
	if not is_finite(touchdown_pitch):
		return target
	return move_toward(touchdown_pitch,target,ALIGN_RATE*roundf(bounce_time/STEP))

func touchdown(y: float, down: float, nose := NAN, sampled := false) -> void:
	# 0x423b7d sets +0x278 to one. The four following road samples
	# see 1..4 before 0x422760 increments and clears the counter.
	landing_samples = 4
	_rebound(y,down,nose)
	landed_on_grid = sampled
	if sampled:
		# The final airborne step already measured longitudinal speed.
		# 0x423ae8 sets Y vertically above that step's four-point mean.
		next_footprint_kmh = prior_kmh
		if bounce_time<0:
			hill_ground = landing_mean
			hill_y = landing_mean
			hill_rate = bounce_rate
			hill_compact = landing_compact

func _rebound(y: float, down: float, nose := NAN) -> void:
	touchdown_pitch = nose
	landing_dust = true
	bounce_y = y
	bounce_gap = 0
	bounce_rate = rebound(down)
	bounce_time = 0 if bounce_rate<0 else -1

# The rebound starts at the four-point mean. Keep measuring its
# clearance from that same surface as long as it stays in reach.
func rebound_road(prior_y: float, fallback: float) -> float:
	var road := hill_mean()
	if is_finite(prior_y) and is_finite(road) and absf(prior_y-road)<=CLEARANCE+STEP_UP:
		return road
	return fallback

# Test the moving road against the free arc, so an uphill landing
# shortens the hop and a downhill landing extends it.
func bounce(road_y: float, dt: float) -> float:
	bounce_time += dt
	var steps := bounce_time/STEP
	var y := bounce_y-fall(bounce_rate,steps)
	if not is_finite(road_y):
		# The last axle left the surface. Keep the free arc until the
		# next flight step can probe the road again.
		bounce_gap += y-(bounce_y-fall(bounce_rate,steps-dt/STEP))
		return y
	if y>road_y:
		bounce_gap = y-road_y
		return y
	_rebound(road_y,bounce_rate+GRAVITY*steps)
	return road_y

func redirect(rate_after: float, elapsed: float) -> void:
	# Continue rotating from the current heading, even in mid-air.
	yaw += (spin-rate_after)*elapsed
	spin = rate_after

# 0x40e5be..0x40e60d projects the velocity onto the yaw axis only.
# The mesh's forward vector points backwards halfway through a flip.
func horizontal_forward(time: float) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP,yaw+spin*time)

func forward_speed(velocity: Vector3, time: float) -> float:
	return velocity.dot(horizontal_forward(time))

func start(heading: float, rotation_rate: float, nose: float, roll: float, hill := false) -> void:
	var road_y := hill_ground
	var takeoff_kmh := next_footprint_kmh if hill else NAN
	reset(true)
	landing_step = 0
	landing_mean = NAN
	landing_origin_y = NAN
	prior_kmh = takeoff_kmh
	landing_rail_contact = false
	upper = not hill
	if hill:
		ground = road_y
	rail_side = 0
	rocks = 0
	yaw = heading
	spin = rotation_rate
	pitch = nose
	bank = roll

# Types 301 and 305 share the impulse at 0x4260c2. The existing
# downward rate survives, including the gain from climbing a slope.
func strike(heading: float, angular: float, grade: Vector2, whirlwind: Random = null) -> void:
	var inherited := rate if ramp>=0 else hill_rate
	if whirlwind:
		var impulse := gust(whirlwind.draw(),whirlwind.draw())
		# Type 302 sets the air flag after the first pitch update.
		start(heading,angular+impulse.y,grade.x-NOSE_RATE,grade.y,true)
		rate = maxf(-10,inherited-impulse.x)
	else:
		start(heading,angular,grade.x,grade.y,true)
		somersault = true
		rate = maxf(-10,inherited-8)

# 0x4262c0 draws twice via 0x446220. The original yaw axis has
# the opposite sign, so subtracting from spin there adds to it here.
static func gust(lift: int, turn: int) -> Vector2:
	return Vector2(4.5+3*(lift & 0x3fff)/16384.0,2.5+1.5*(turn & 0x3fff)/16384.0)

func missed_landing(space: PhysicsDirectSpaceState3D, at: Vector3, heading: float, speed: float,
		tick: int, down: float, landing_y: float) -> bool:
	if tick<=landing_step:
		return false
	landing_step = tick
	rate = down
	# 0x423ac2 and 0x423b90 resolve the downward step before horizontal
	# travel. Keep the impact at the position used to sample the road.
	if crossing_point.is_finite() and at.y<crossing_point.y:
		return true
	var prior := ground
	var was_on_rock := rear_on_rock()
	# Keep the separate support history current even high over a
	# crossing so the next upper ramp sees the correct previous height.
	if not _probe(space,at,heading,speed*3.6,landing_y) or crossing_point.is_finite() or at.y>ground:
		return false
	# Windows 0x423bc0 also checks for a rise of more than 35 units.
	# Require a real rock contact across seams in the imported mesh.
	# When the rear clears the face between samples the centre may
	# already be too far below the road for the short landing ray.
	if grid and rocks==15 and ground-at.y<maxf(0,down)*UNIT:
		# All probes are unsupported. Allow the swept body to hit the
		# face first if it crossed the mean height in this same step.
		return false
	var deep := was_on_rock and ground-at.y>(20*UNIT if grid else STEP_UP)
	var hit := rear_on_rock() or (((rocks & 3)!=0 or deep) and is_finite(prior) and ground-prior>STEP_UP)
	if hit and exit_point.is_finite():
		if at.y<exit_point.y:
			crossing_point = exit_point
		elif (rocks & 3)!=0:
			return false
	return hit

# Squash adds its own vertical arc. Barriers still belong to the deck
# under the tyres, including at the apex above the 1.4 m rail cutoff.
func _spring_road(point: Vector3, time: float) -> Vector3:
	point.y -= preload("squash.gd").lift(maxf(time,0))
	if grid:
		var surface := grid.probe(point+Vector3.UP*(5*UNIT),reflected)
		if surface.x>=0 and surface.x<30 and absf(surface.y-point.y)<preload("rails.gd").HEIGHT:
			point.y = surface.y
	return point

# 0x4226c6 samples the road before travel. 0x422ce9 consumes that flag
# after travel on every movement step, before the 36 Hz command gate.
func guardrail(level: Level, prior: Vector3, road: Vector3, heading: float, mass: float,
		velocity: Vector3, yaw_rate: float, dt: float, acceleration := Vector3.ZERO,
		spring_time := -1.0) -> Impact:
	rail_rebound = false
	if dt<=0 or not prior.is_finite():
		return null
	if spring_time>=0:
		prior = _spring_road(prior,spring_time-dt)
		road = _spring_road(road,spring_time)
	var interval := STEP if grid else RAIL_STEP
	var start_heading := heading-yaw_rate*dt
	if rail_phase==0 or not rail_start.is_finite():
		# Include displacements from car-to-car contacts between steps.
		rail_start = prior
		rail_heading = start_heading
		if not is_finite(rail_kmh):
			rail_kmh = absf(velocity.dot(Vector3.FORWARD.rotated(Vector3.UP,start_heading)))*3.6/TRAVEL
	rail_phase += dt
	while rail_phase>=interval-1e-8:
		rail_phase = maxf(0,rail_phase-interval)
		# A Jolt frame can extend past the next 72 Hz boundary.
		var t := clampf(1-rail_phase/dt,0,1)
		# A straight interpolation overestimates travel under positive
		# acceleration by a*t*(dt-t)/2, with t in seconds.
		var at := prior.lerp(road,t)-acceleration*(0.5*rail_phase*(dt-rail_phase))
		var angle := lerp_angle(start_heading,heading,t)
		var kmh := rail_kmh
		var blocked := not grid or sample_rail(rail_start,rail_heading,kmh)
		rail_start = at
		rail_heading = angle
		rail_kmh = absf(velocity.dot(Vector3.FORWARD.rotated(Vector3.UP,angle)))*3.6/TRAVEL
		if blocked or spring_time>=0 or not level.guardrails.repairs.is_empty():
			var hit := level.guardrails.strike(at,angle,corners,mass,velocity,yaw_rate,kmh,false,not blocked,rail_upper)
			# On a tight bend the speed-expanded footprint can straddle
			# both walls. Retry with the actual hull on this same deck.
			if not hit and (spring_time>=0 or (blocked and level.rounded_roads)):
				hit = level.guardrails.contact(at,angle,corners,mass,velocity,yaw_rate,rail_upper)
			if hit:
				rail_rebound = true
				rail_start -= hit.normal*Impact.SEPARATION
				rail_kmh = absf(hit.velocity.dot(Vector3.FORWARD.rotated(Vector3.UP,angle)))*3.6/TRAVEL
				return hit
	return null

func sample_rail(road: Vector3, heading: float, kmh: float) -> bool:
	var deck := upper
	upper = rail_upper
	measure(road+Vector3.UP*(5*UNIT),heading,1+kmh/220)
	rail_upper = upper
	upper = deck
	return rail_contact

# Ordinary crests keep the barriers of the underlying road even when
# the car is several metres above them. Track the same deck through
# changes of slope instead of accepting an unrelated crossing below.
func hill_rail(level: Level, prior: Vector3, at: Vector3, velocity: Vector3,
		elapsed: float, mass: float, dt: float) -> Impact:
	# A bounce just before or after a numbered ramp counts as a crest.
	if not level.guardrails.ramp_cells.is_empty():
		var guide := rail(level,prior,at,velocity,elapsed,mass,dt,true)
		if guide:
			return guide
	if not grid:
		return null
	var point := grid.probe(at+Vector3.UP*(5*UNIT),reflected)
	# A shortcut has no destination gate. Ignore the lower road and
	# resume checking barriers on the landing slope under the jump.
	if upper:
		if point.x<0 or point.x>=20:
			return null
		at.y = point.y
		return rail(level,prior,at,velocity,elapsed,mass,dt,false,point.x>=10)
	if point.x>=0 and point.x<30 and (not is_finite(ground) or absf(point.y-ground)<height_range(velocity.length()*3.6)):
		# A probe just beyond a crest can already see the lower road.
		# Honour a flagged contact on the previous deck before dropping.
		if landing_rail_contact and is_finite(ground) and ground-point.y>level.guardrails.HEIGHT:
			var previous := Vector3(at.x,ground,at.z)
			var hit := rail(level,prior,previous,velocity,elapsed,mass,dt)
			if hit:
				return hit
		ground = point.y
	if not is_finite(ground):
		return null
	at.y = ground
	return rail(level,prior,at,velocity,elapsed,mass,dt,false,point.x==19)

# At speed a jump may clear the marked deck before touchdown. The
# Windows wall check still follows the rail on the road beyond it.
# Never pick up the barriers of a lower crossing inside the gap.
func landing_rail(level: Level, index: int, prior: Vector3, at: Vector3, velocity: Vector3,
		elapsed: float, mass: float, dt: float, rising := false) -> Impact:
	if not level.guardrails.guides.is_empty():
		var guide := rail(level,prior,at,velocity,elapsed,mass,dt,true)
		if guide:
			return guide
	if rising:
		return null
	var reach := height_range(velocity.length()*3.6)
	var landing := level.landings[index]
	if grid and (at-landing).slide(Vector3.UP).dot(landing-level.lips[index])>=0:
		var point := grid.probe(at+Vector3.UP*(5*UNIT),reflected)
		if point.x>=0 and point.x<20 and absf(point.y-landing.y)<reach and at.y>=point.y-STEP_UP:
			at.y = point.y
			return rail(level,prior,at,velocity,elapsed,mass,dt,false,point.x>=10)
	var space := level.get_world_3d().direct_space_state
	var deck := space.intersect_ray(PhysicsRayQueryParameters3D.create(
		at+Vector3.UP*0.12,at-Vector3.UP*reach,Level.DECK))
	if deck and deck.collider.get_meta("contact_code")==10:
		return rail(level,prior,deck.position,velocity,elapsed,mass,dt,false,true)
	return null

# At a landing the nose can already have brushed a rail while the
# centre of the body is clear. The velocity changes before touchdown.
func rail(level: Level, prior: Vector3, road: Vector3, velocity: Vector3,
		elapsed: float, mass: float, dt: float, over_gap := false, on_upper := upper) -> Impact:
	# Each 72 Hz movement checks its pre-travel obstacle flag,
	# including flights over ordinary crests. Gap guides have no grid.
	var interval := STEP if grid and (not over_gap or not level.guardrails.ramp_cells.is_empty()) else RAIL_STEP
	var sample := STEP+floorf((elapsed-STEP+1e-8)/interval)*interval
	if sample<=elapsed-dt+1e-8:
		return null
	var at := prior.lerp(road,clampf(1-(elapsed-sample)/dt,0,1))
	at.y = road.y
	var heading := yaw+spin*sample
	var hit: Impact
	if over_gap:
		var kmh := absf(velocity.dot(Vector3.FORWARD.rotated(Vector3.UP,heading)))*3.6
		hit = level.guardrails.strike(at,heading,corners,mass,velocity*TRAVEL,spin,kmh,true)
	elif grid:
		# The original flags the obstacle before travel and applies
		# the impulse at the advanced position, with the same hull scale.
		# The centre is already projected onto the selected landing
		# deck. High over the road the probes can still see scenery,
		# so check that deck's rails directly throughout the descent.
		if landing_rail_contact:
			hit = level.guardrails.strike(at,heading,corners,mass,velocity*TRAVEL,spin,landing_kmh,false,false,on_upper)
		if not hit:
			hit = level.guardrails.contact(at,heading,corners,mass,velocity*TRAVEL,spin,on_upper)
	else:
		var speed := absf(velocity.dot(Vector3.FORWARD.rotated(Vector3.UP,heading)))*3.6
		var kmh := rail_kmh if is_finite(rail_kmh) else speed
		rail_kmh = speed
		hit = level.guardrails.strike(at,heading,corners,mass,velocity*TRAVEL,spin,kmh)
	if hit:
		var side := hit.normal.dot(Vector3.RIGHT.rotated(Vector3.UP,heading))
		rail_side |= 2 if side>0 else 1
		redirect(hit.spin,sample)
	return hit

func rear_on_rock() -> bool:
	# After a side impact the trailing corner on that side can still
	# catch the edge, even if the other corner has cleared the gap.
	return (rocks & 3)==3 or (rocks & rail_side)!=0

# Closed form of d += 0.2, y -= d, interpolated between 72 Hz ticks.
static func fall(drop: float, steps: float) -> float:
	return (drop+GRAVITY*(steps+1)*0.5)*steps*UNIT

func nose_at(steps: float) -> float:
	# The hit sets counter 1 after the pitch update. The next update
	# uses counter 2. At 81 the original clears the rotation (0x425e62).
	if somersault:
		if steps<=1:
			return pitch
		if steps<2:
			return lerpf(pitch,2*FLIP_RATE,steps-1)
		if steps<=FLIP_STEPS:
			return steps*FLIP_RATE
		if steps<FLIP_STEPS+1:
			return lerpf(FLIP_STEPS*FLIP_RATE,TAU,steps-FLIP_STEPS)
		return NOSE_RATE*minf(steps-FLIP_STEPS-1,ceilf(PI/4/NOSE_RATE))
	# Test the previous angle before adding the last increment.
	return pitch+NOSE_RATE*minf(steps,maxf(0,ceilf((PI/4-pitch)/NOSE_RATE)))

static func projection(forward: Vector3, grade: Vector2) -> Vector3:
	var nose := tan(grade.x)
	var roll := tan(grade.y)
	var x := nose*forward.x+roll*forward.z
	var z := nose*forward.z+roll*forward.x
	return Vector3(1/sqrt(1+x*x),1,1/sqrt(1+z*z))

func travel(velocity: Vector3, start_time: float, end_time: float) -> Vector3:
	# Body velocity stays constant in the air. Resolve pitch and bank
	# along each map axis after the yaw step, as in the Windows version.
	var distance := Vector3.ZERO
	var t := start_time/STEP
	var end := end_time/STEP
	var roll := tan(bank)
	while t<end:
		var step := floorf(t)+1
		var heading := yaw+spin*step*STEP
		var x := -sin(heading)
		var z := -cos(heading)
		var nose := tan(nose_at(step))
		var grade_x := nose*x+roll*z
		var grade_z := nose*z+roll*x
		var duration := (minf(step,end)-t)*STEP*TRAVEL
		distance.x += velocity.x*duration/sqrt(1+grade_x*grade_x)
		distance.z += velocity.z*duration/sqrt(1+grade_z*grade_z)
		t = step
	return distance
