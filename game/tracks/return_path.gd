extends RefCounted
## Crash effects advance at 36 Hz. Once released, the car falls at 72 Hz.
const Flight = preload("flight.gd")
const Random = preload("classic_random.gd")
const SHAKE_TICKS := 20
var shake := PackedFloat32Array()
const DURATION := 80.0/36
const RISE := 245*Flight.UNIT # 250 map units above the centre minus the body datum.
const CLEAR_XZ := 120*0.045
const CLEAR_Y := 120*Flight.UNIT
var water := false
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
	# 0x42f42d..0x42f466 writes a vertical offset to this driver's
	# camera. Precompute it so rendering and LAN updates cannot reroll it.
	var rng := Random.new(hash(from.origin))
	for tick in SHAKE_TICKS:
		shake.append((SHAKE_TICKS-tick)*rng.sample()*25.0)

func camera_lift() -> float:
	var tick := floori(elapsed*36+1e-8)
	return shake[tick] if not water and tick>=0 and tick<SHAKE_TICKS else 0.0

func sparkling() -> bool:
	return elapsed>=68.0/36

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
	var t := clampf(elapsed*36/40-1,0,1)
	var point := origin.origin.lerp(approach,fraction(t))
	point.y = lerpf(origin.origin.y,top.y,t)
	return Transform3D(origin.basis.orthonormalized().slerp(road.basis,t),point)

func advance(dt: float, occupied: bool) -> void:
	elapsed += dt
	if not released and elapsed>=DURATION-1e-8:
		if occupied:
			elapsed = DURATION
		else:
			released = true
			elapsed = maxf(DURATION,elapsed)

func landed() -> bool:
	return released and top.y-Flight.fall(0,(elapsed-DURATION)/Flight.STEP)<=road.origin.y
