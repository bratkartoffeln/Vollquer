extends RefCounted
## Crash effects advance at 36 Hz. Once released, the car falls at 72 Hz.
const Flight = preload("flight.gd")
const Explosion = preload("explosion.gd")
var blast: Explosion.Source
const STEP := 1.0/36
const DURATION := 80*STEP
# 0x4177b4 places previously released cars before 0x4177d2
# processes new releases. +0x350 skips physics until that placement.
const DROP_START := DURATION+STEP
const FINAL_SAMPLE := 39.0/40
# World coordinates are float32. Allow for a few ulps when two
# converted positions are exactly 120 map units apart.
const ROUND_OFF := 0.00004
var waiting := false
const RISE := 245*Flight.UNIT # 250 map units above the centre minus the body datum.
const CLEAR_XZ := 120*0.045
const CLEAR_Y := 120*Flight.UNIT
var water := false
var avalanche := false
var avalanche_y := 0.0
var snow_burst := false
const SNOW_CUE := 61.0/36-1e-8
var elapsed := 0.0
var released := false
var landing_tick: int
var origin: Transform3D
var road: Transform3D
var top: Vector3
var approach: Vector3
var target: int
var samples: PackedByteArray
var initial_yaw := 0.0
var turn := NAN
var tilt: Basis

func _init(from: Transform3D, pose: Transform3D, index: int, center_y: float, curve: PackedByteArray,
		level: Flight.Level = null) -> void:
	origin = from
	road = pose
	target = index
	top = Vector3(pose.origin.x,center_y+RISE,pose.origin.z)
	landing_tick = _contact_tick(center_y,road.origin.y)
	approach = top
	samples = curve
	if level and level.original_return_heading and index>=0:
		_start_turn(level.reflected)

# Windows compares the target with target minus one revolution
# (0x42f908, 0x43197b, 0x432835). It never tries target plus one.
# Convert to the unmirrored +X heading before choosing the turn.
func _start_turn(mirrored: bool) -> void:
	var direction := 1.0 if mirrored else -1.0
	initial_yaw = atan2(origin.basis.z.x,origin.basis.z.z)
	var final_yaw := atan2(road.basis.z.x,road.basis.z.z)
	var start := fposmod(direction*initial_yaw-PI/2,TAU)
	var finish := fposmod(direction*final_yaw-PI/2,TAU)
	# A float32 basis can put an exact zero just below the seam.
	if TAU-start<1e-7:
		start = 0
	if TAU-finish<1e-7:
		finish = 0
	var delta := finish-start
	turn = direction*(delta-TAU if delta>PI else delta)
	tilt = Basis(Vector3.UP,-initial_yaw)*origin.basis.orthonormalized()

# Restore integer map heights lost in the float32 world conversion.
# Keep fractional road heights on slopes.
static func _height(y: float) -> float:
	var units := y/Flight.UNIT
	return roundf(units) if absf(units-roundf(units))<0.0001 else units

# 0x423a9e stores speed and height separately on every step. At
# exactly 245 units the last rounding bit decides between 49 and 50.
static func _contact_tick(center_y: float, road_y: float) -> int:
	var y := _height(center_y)+250
	var floor_y := _height(road_y)+5
	var down := 0.0
	var tick := 0
	while y>=floor_y:
		down += Flight.GRAVITY
		y -= down
		tick += 1
	return maxi(1,tick)

# Windows effect 10 uses a single 80-step clock for the ride and
# recovery. X/Z follow the slide, but 0x4327bf reads the initial Y.
func after_avalanche(age: float, start_y: float) -> void:
	avalanche = true
	avalanche_y = start_y
	elapsed = age

func camera_lift() -> float:
	if water or not blast or blast.lift.is_empty():
		return 0
	var tick := floori(elapsed*36+1e-8)
	return blast.lift[mini(tick,blast.lift.size()-1)] if tick>=0 and tick<20 else 0.0

# Effect 10 creates ten type-11 sprites together. Consume the burst
# only once, even if several display frames show the same race tick.
func take_sparks(regular: bool) -> int:
	if not avalanche:
		return int(regular and elapsed>=68.0/36)
	if elapsed<SNOW_CUE or snow_burst:
		return 0
	snow_burst = true
	return 10

# 0x42f9e1, 0x431a54 and 0x43290e compare the last hidden pose
# before moving the car to the final, possibly offset road position.
func near(other: Vector3) -> bool:
	var gap := (_point(FINAL_SAMPLE)-other).abs()
	return gap.x<CLEAR_XZ-ROUND_OFF and gap.y<CLEAR_Y-ROUND_OFF and gap.z<CLEAR_XZ-ROUND_OFF

func fraction(t: float) -> float:
	if samples.is_empty():
		return smoothstep(0,1,t)
	var i := clampf(200*t,0,200)
	var j := mini(199,floori(i))
	return lerpf(samples[j],samples[j+1],i-j)/200

func _point(t: float) -> Vector3:
	var point := origin.origin.lerp(approach,fraction(t))
	point.y = lerpf(avalanche_y if avalanche else origin.origin.y,top.y,t)
	return point

func placed() -> bool:
	return released and elapsed>=DROP_START-1e-8

func pose() -> Transform3D:
	if placed():
		var p := top
		p.y = maxf(road.origin.y,top.y-Flight.fall(0,maxf(0,elapsed-DROP_START)/Flight.STEP))
		return Transform3D(road.basis,p)
	# Effect 10 first updates the hidden car at counter 41, i.e.
	# after 42 completed steps. Keep the final slide pose until then.
	var ticks := elapsed*36
	if avalanche and ticks<42-1e-8:
		return origin
	var t := FINAL_SAMPLE if waiting else clampf((ticks-(41 if avalanche else 40))/40,0,FINAL_SAMPLE)
	if is_finite(turn):
		var facing := Basis(Vector3.UP,initial_yaw+turn*t)*tilt.slerp(Basis.IDENTITY,t)
		return Transform3D(facing,_point(t))
	return Transform3D(origin.basis.orthonormalized().slerp(road.basis,t),_point(t))

# The restart sound and ten type-11 particles are triggered at
# counter 60 in effect 10 (0x4323ad). Report the crossing only once.
func advance(dt: float, occupied: bool) -> bool:
	var cue := SNOW_CUE if avalanche else 40.0/36-1e-8
	var before := elapsed
	elapsed += dt
	if not released and elapsed>=DURATION-1e-8:
		waiting = occupied
		if occupied:
			# Windows decrements the effect counter from 80 to 79.
			# Keep fractional physics time until the next 36 Hz check.
			elapsed = DURATION-STEP+fmod(maxf(0,elapsed-DURATION),STEP)
		else:
			released = true
			elapsed = maxf(DURATION,elapsed)
	return before<cue and elapsed>=cue

func landed() -> bool:
	return released and elapsed>=DROP_START+landing_tick*Flight.STEP-1e-8

# Windows 0x4362eb marks the reset car airborne. Its first impact
# uses the same rebound as a jump (0x423b13).
func touchdown(flight: Flight, y: float) -> void:
	flight.touchdown(y,Flight.GRAVITY*landing_tick)
