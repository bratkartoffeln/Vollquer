extends RefCounted
## Continuous farm circuit. Local -Z follows the race, +X leads into
## the yard. The coordinates here use true metres before map compression.
const PERIOD := 26.0
const SAMPLES := 768
const Tanker = preload("tanker.gd")
const PIN := Tanker.HITCH
const EYE := Tanker.EYE
const RADIUS := 8.0
const BEND := PI*.5*RADIUS
const HALF := 20.0+BEND+8.0+BEND
const LENGTH := 2*HALF
var axles := PackedVector3Array()
# Front, rear and tandem travel for each side of the rig.
var tracks: Array[PackedVector3Array] = [PackedVector3Array(),PackedVector3Array()]

static func height(z: float) -> float:
	return -.0668*z+.00061*z*z

static func wet(time: float) -> bool:
	var t := fposmod(time,PERIOD)
	return t>=5 and t<10.8

# Arc length parametrisation of a rounded field headland and courtyard.
static func _point(s: float) -> Vector3:
	var d := fposmod(s+10,LENGTH)
	var back := d>=HALF
	if back:
		d -= HALF
	var p := Vector3(3,0,10-d)
	if d>=20+BEND+8:
		var theta := (d-28-BEND)/RADIUS
		p = Vector3(19+RADIUS*sin(theta),0,-10-RADIUS*cos(theta))
	elif d>=20+BEND:
		p = Vector3(11+d-20-BEND,0,-18)
	elif d>=20:
		var theta := (d-20)/RADIUS
		p = Vector3(11-RADIUS*cos(theta),0,-10-RADIUS*sin(theta))
	if back:
		p = Vector3(30,0,0)-p
	p.y = height(p.z)
	return p

static func _frame(p: Vector3,forward: Vector3) -> Transform3D:
	var z := forward.normalized()
	var x := Vector3(0,1,.0668-.00122*p.z).cross(z).normalized()
	return Transform3D(Basis(x,z.cross(x),z),p)

static func _tractor(s: float) -> Transform3D:
	return _frame(_point(s),_point(s+.27)-_point(s-.27))

# Roll the tandem axle towards the next hitch location. Two warm-up
# laps remove the initial articulation error. Absolute sampling lets LAN
# peers and replays seek to any tick without running a physics loop.
func _init() -> void:
	var axle := _point(-6)
	var last_cab := Transform3D.IDENTITY
	var last_tank := Transform3D.IDENTITY
	for j in range(-2*SAMPLES,SAMPLES+1):
		var cab := _tractor(j*LENGTH/SAMPLES)
		var pin := cab*PIN
		var towards := (pin-axle).slide(Vector3.UP).normalized()
		axle = pin-towards*EYE.z
		axle.y = height(axle.z)
		if j<0:
			continue
		axles.append(axle)
		var tank := _frame(axle,pin-axle-Vector3.UP*.8)
		for i in 2:
			var side := i*2-1
			var front := Vector3(side*.99,0,Tanker.WHEELBASE)
			var rear := Vector3.RIGHT*(side*.98)
			var tandem := Vector3.RIGHT*(side*1.05)
			var distance := Vector3.ZERO
			if j:
				distance = tracks[i][-1]+Vector3(
						(cab*front).distance_to(last_cab*front),
						(cab*rear).distance_to(last_cab*rear),
						(tank*tandem).distance_to(last_tank*tandem))
			tracks[i].append(distance)
		last_cab = cab
		last_tank = tank
	# Match a whole number of revolutions across the clock wrap.
	var pitch := Vector3(Tanker.FORE,Tanker.REAR,Tanker.TANDEM)*TAU
	for track in tracks:
		var scale := (track[-1]/pitch).round()*TAU/track[-1]
		for k in track.size():
			track[k] *= scale

func pose(time: float) -> Array:
	var angle := TAU*(time-3.18)/PERIOD
	var s := LENGTH/TAU*(angle+.34*sin(angle))
	var cab := _tractor(s)
	var u := fposmod(s,LENGTH)*SAMPLES/LENGTH
	var j := mini(floori(u),SAMPLES-1)
	var axle := axles[j].lerp(axles[j+1],u-j)
	var pin := cab*PIN
	var tank := _frame(axle,pin-axle-Vector3.UP*.8)
	tank.origin = pin-tank.basis*EYE
	var steering := atan2((_point(s-1.6)-cab.origin).cross(_point(s+1.6)-cab.origin).y*(-2.9),4.096)
	var spin := PackedVector3Array()
	for track in tracks:
		spin.append(track[j].lerp(track[j+1],u-j))
	return [cab,tank,s,steering,spin]
