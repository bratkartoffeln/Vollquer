extends RefCounted
## Four body probes in map units, sampled at the original 72 Hz.
const Level = preload("level.gd")
const STEP := 1.0/72.0
const UNIT := 0.021
const STEP_UP := 35*UNIT
const GRAVITY := 0.2
const TRAVEL := preload("handling.gd").TRAVEL
const NOSE_RATE := 0.01
var corners := PackedVector3Array()
var ramp := -1
var shortened := false
var previous := Vector3.ZERO
var phase := 0.0
var ground := NAN
var rocks := 0
var rail_side := 0 # Same bit order as the two rear probes.
var landing_step := 0
var released := false
var bottom := NAN
var rate := 0.0
var yaw := 0.0
var spin := 0.0
var pitch := 0.0
var bank := 0.0

func configure(box: AABB) -> void:
	# Original local +X points forward. The vehicle importer turns it
	# into -Z. Start at the rear left and walk around the body.
	corners = PackedVector3Array([
		Vector3(box.position.x,0,box.end.z)*1.1,Vector3(box.end.x,0,box.end.z)*1.1,
		Vector3(box.end.x,0,box.position.z)*1.1,Vector3(box.position.x,0,box.position.z)*1.1])

func reset() -> void:
	released = false
	ramp = -1
	shortened = false
	phase = 0
	ground = NAN
	bottom = NAN
	rate = 0

static func limit(down: float, kmh: float) -> float:
	if (kmh<50 and absf(down)>4) or down>kmh*0.05:
		return 0
	return down

static func height_range(kmh: float) -> float:
	return (100+kmh*0.5)*UNIT

func _probe(space: PhysicsDirectSpaceState3D, at: Vector3, heading: float, kmh: float, landing_y := -INF) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO,Vector3.ZERO,1|Level.CROSSING)
	var heights := PackedFloat64Array([0,0,0,0])
	var invalid := 0
	var reach := height_range(kmh)
	# If the body is already below the far edge, the front probes
	# must still see the road above it when checking a short jump.
	var landing := is_finite(landing_y)
	var above := maxf(reach,landing_y-at.y)+STEP_UP if landing else 2.0
	var scale := 1+kmh/220
	var compact := false
	# If any probe leaves the upper road, retry all four at half reach.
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
		# Angles in the original use unscaled map heights.
		var longitudinal := (heights[0]+heights[1]-heights[2]-heights[3])*0.5
		var lateral := (heights[0]+heights[3]-heights[1]-heights[2])*0.5
		var length := maxf(0.001,(corners[0].z-corners[3].z)*scale)
		var width := maxf(0.001,(corners[1].x-corners[0].x)*(0.5 if compact else 1.0))
		pitch = move_toward(pitch,asin(clampf(longitudinal*0.045/(UNIT*length),-0.95,0.95)),0.1)
		bank = move_toward(bank,asin(0.6*clampf(lateral*0.045/(UNIT*width),-0.95,0.95)),0.1)
	if invalid==15 or not is_finite(y):
		return false
	if not is_finite(ground):
		bottom = y
	else:
		rate += GRAVITY
		bottom -= rate*UNIT
		if bottom<y:
			bottom = y
			# A change of probe spacing must not act like a vertical step.
			rate = 0 if shortened!=compact else limit((ground-y)/UNIT,kmh)
	ground = y
	shortened = compact
	return true

func approach(space: PhysicsDirectSpaceState3D, index: int, point: Vector3, prior: Vector3, heading: float,
		speed: float, dt: float) -> bool:
	if ramp!=index:
		reset()
		pitch = 0
		bank = 0
		ramp = index
		previous = prior
		_probe(space,prior,heading,speed*3.6)
		# A restart can put the front probes beyond the lip on the very
		# first sample. Recover a short run-up along the current heading.
		if shortened:
			var stride := Vector3.FORWARD.rotated(Vector3.UP,heading)*speed*STEP*TRAVEL
			ground = NAN
			for i in range(6,-1,-1):
				_probe(space,prior-stride*i,heading,speed*3.6)
	phase += dt
	while phase>=STEP-1e-8:
		phase -= STEP
		var at := previous.lerp(point,1-phase/dt)
		if released:
			rate += GRAVITY
			bottom -= rate*UNIT
			return true
		if not _probe(space,at,heading,speed*3.6) and is_finite(bottom):
			# Advance the inherited height through the unsupported step.
			rate += GRAVITY
			bottom -= rate*UNIT
			released = true
	previous = point
	return false

func redirect(rate_after: float, elapsed: float) -> void:
	# Continue rotating from the current heading, even in mid-air.
	yaw += (spin-rate_after)*elapsed
	spin = rate_after

func start(heading: float, rotation_rate: float, nose: float, roll: float) -> void:
	reset()
	landing_step = 0
	rail_side = 0
	rocks = 0
	yaw = heading
	spin = rotation_rate
	pitch = nose
	bank = roll

func hits_rock(space: PhysicsDirectSpaceState3D, at: Vector3, heading: float, speed: float,
		tick: int, down: float, landing_y: float) -> bool:
	if tick<=landing_step:
		return false
	landing_step = tick
	rate = down
	var prior := ground
	var was_on_rock := rear_on_rock()
	if not _probe(space,at,heading,speed*3.6,landing_y) or at.y>ground:
		return false
	# Windows 0x423bc0 also checks for a rise of more than 35 units.
	# Require a real rock contact across seams in the imported mesh.
	# When the rear clears the face between samples the centre may
	# already be too far below the road for the short landing ray.
	var deep := was_on_rock and ground-at.y>STEP_UP
	return rear_on_rock() or (((rocks & 3)!=0 or deep) and is_finite(prior) and ground-prior>STEP_UP)

# At a landing the nose can already have brushed a rail while the
# centre of the body is clear. The velocity changes before touchdown.
func rail(space: PhysicsDirectSpaceState3D, road: Vector3, heading: float, velocity: Vector3,
		elapsed: float) -> Vector3:
	var base := road+Vector3.UP*(30*UNIT)
	var ray := PhysicsRayQueryParameters3D.create(base,base,4)
	var reach := 1+velocity.length()*3.6/220
	for i in [2,3]:
		var side: int = 1<<(3-i) # Map the front corner to its rear partner.
		if rail_side & side:
			continue
		ray.to = base+corners[i].rotated(Vector3.UP,heading)*reach
		var hit := space.intersect_ray(ray)
		if not hit:
			continue
		var normal: Vector3 = hit.normal
		var speed := -velocity.dot(normal)
		if speed<=0:
			continue
		# Estimated from the three Canadian bus runs. Resolve the
		# normal component only and keep the heading continuous.
		var before := velocity
		velocity += normal*speed*0.92
		var angle := before.signed_angle_to(velocity,Vector3.UP)
		var turn := angle*8.0
		redirect(spin+turn,elapsed)
		rail_side |= side
		break
	return velocity

func rear_on_rock() -> bool:
	# After a side impact the trailing corner on that side can still
	# catch the edge, even if the other corner has cleared the gap.
	return (rocks & 3)==3 or (rocks & rail_side)!=0

# Closed form of d += 0.2, y -= d, interpolated between 72 Hz ticks.
static func fall(drop: float, steps: float) -> float:
	return (drop+GRAVITY*(steps+1)*0.5)*steps*UNIT

func nose_at(steps: float) -> float:
	# Test the previous angle before adding the last increment.
	return pitch+NOSE_RATE*minf(steps,maxf(0,ceilf((PI/4-pitch)/NOSE_RATE)))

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
