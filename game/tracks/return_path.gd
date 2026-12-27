extends RefCounted
## Crash effects advance at 36 Hz. Once released, the car falls at 72 Hz.
const Flight = preload("flight.gd")
const Explosion = preload("explosion.gd")
var blast: Explosion.Source
const DURATION := 80.0/36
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
var origin: Transform3D
var road: Transform3D
var top: Vector3
var approach: Vector3
var target: int
var samples: PackedByteArray

func _init(from: Transform3D, pose: Transform3D, index: int, center_y: float, curve: PackedByteArray) -> void:
	origin = from
	road = pose
	target = index
	top = Vector3(pose.origin.x,center_y+RISE,pose.origin.z)
	approach = top
	samples = curve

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

func near(other: Vector3) -> bool:
	var gap := (top-other).abs()
	return gap.x<CLEAR_XZ and gap.y<CLEAR_Y and gap.z<CLEAR_XZ

func fraction(t: float) -> float:
	if samples.is_empty():
		return smoothstep(0,1,t)
	var i := clampf(200*t,0,200)
	var j := mini(199,floori(i))
	return lerpf(samples[j],samples[j+1],i-j)/200

func pose() -> Transform3D:
	if released:
		var p := top
		p.y = maxf(road.origin.y,top.y-Flight.fall(0,(elapsed-DURATION)/Flight.STEP))
		return Transform3D(road.basis,p)
	# Effect 10 first updates the hidden car at counter 41, i.e.
	# after 42 completed steps. Keep the final slide pose until then.
	var ticks := elapsed*36
	if avalanche and ticks<42-1e-8:
		return origin
	var t := clampf((ticks-(41 if avalanche else 40))/40,0,1)
	var point := origin.origin.lerp(approach,fraction(t))
	point.y = lerpf(avalanche_y if avalanche else origin.origin.y,top.y,t)
	return Transform3D(origin.basis.orthonormalized().slerp(road.basis,t),point)

# The restart sound and ten type-11 particles are triggered at
# counter 60 in effect 10 (0x4323ad). Report the crossing only once.
func advance(dt: float, occupied: bool) -> bool:
	var cue := SNOW_CUE if avalanche else 40.0/36-1e-8
	var before := elapsed
	elapsed += dt
	if not released and elapsed>=DURATION-1e-8:
		if occupied:
			elapsed = DURATION
		else:
			released = true
			elapsed = maxf(DURATION,elapsed)
	return before<cue and elapsed>=cue

func landed() -> bool:
	return released and top.y-Flight.fall(0,(elapsed-DURATION)/Flight.STEP)<=road.origin.y
