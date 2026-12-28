extends RefCounted
## Render-only wheels. Imported axles still define the physics probes.
## One surface carries all four shader finishes.
const SEGMENTS := 32
const RUBBER := Color(0.135,0.143,0.157,1)
const SHOULDER := Color(0.18,0.19,0.205,1)
const GROOVE := Color(0.042,0.047,0.06,1)
const STEEL := Color(0.56,0.60,0.66,0.75)
const CHROME := Color(0.88,0.92,0.98,0.50)
const RECESS := Color(0.07,0.08,0.105,0.25)
# Coop, Banana, Evac, Enforcer, Redneck, School Bus, Monster, Bug, Smoke, Vegas, Ignition.
const SPOKES := [6,5,8,7,5,8,6,5,10,6,5]
const RIM := [0.61,0.74,0.58,0.69,0.60,0.60,0.49,0.56,0.63,0.64,0.73]
const EMBLEM := ["cf2924","f7ce22","cb231c","284982","bd2b23","ffb419","ca3024","d6c6a9","d5d9de","9f1521","f14917"]

# One accumulator per displayed car. Measure the signed distance before
# camera height correction, so suspension travel cannot turn a stopped tyre.
class Roll:
	var previous := Vector3.INF
	var right := Vector3.RIGHT
	var motion := Vector3.ZERO
	var yaw := 0.0
	var angles: Dictionary[MeshInstance3D,float] = {}

	static func of(node: Node3D) -> Roll:
		return node.get_meta("wheel_roll") if node.has_meta("wheel_roll") else null

	func reset() -> void:
		previous = Vector3.INF

	func sample(at: Vector3, axes: Basis, visible: bool) -> void:
		motion = Vector3.ZERO
		yaw = 0.0
		var side := axes.x.slide(Vector3.UP).normalized()
		if not visible or side.is_zero_approx():
			reset()
			return
		# Don't roll across the map on a reset or a network correction.
		if previous.is_finite() and previous.distance_squared_to(at)<100.0:
			var delta := at-previous
			var mid := (right+side).normalized()
			motion = Vector3(delta.dot(mid),0,delta.dot(mid.cross(Vector3.UP)))
			yaw = right.signed_angle_to(side,Vector3.UP)
		previous = at
		right = side

	# Apply after the steering and suspension pose has been rebuilt.
	# The outside tyre travels farther on a bend. Positive local Z is
	# reverse, so forward travel produces a negative local X rotation.
	func apply(rim: Node3D, hub: Vector3, steering: Basis, locked := false) -> void:
		var path := motion+Vector3(hub.z,0,-hub.x)*yaw
		var distance := 0.0 if locked else path.dot(steering.z)
		if rim is MeshInstance3D:
			rim.basis *= _rotation(rim,distance)
		else:
			# Smoke's tandem must turn around two stationary axle centres.
			for tyre: MeshInstance3D in rim.get_children():
				tyre.basis = _rotation(tyre,distance)

	func _rotation(tyre: MeshInstance3D, distance: float) -> Basis:
		var radius := -tyre.mesh.get_aabb().position.y
		var angle := wrapf(angles.get(tyre,0.0)+distance/radius,-PI,PI)
		angles[tyre] = angle
		return Basis(Vector3.RIGHT,angle)

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uv := PackedVector2Array()
var indices := PackedInt32Array()
var radius: float
var width: float
var centre: float
var sign_x: float

static func build(bounds: AABB, model: int, side: int) -> ArrayMesh:
	var wheel := new()
	wheel.radius = -bounds.position.y
	wheel.width = bounds.size.x*0.5
	wheel.centre = bounds.get_center().x
	wheel.sign_x = signf(side)
	return wheel._build(model)

func _point(pos: Vector3, normal: Vector3, ink: Color, angle: float) -> void:
	points.append(Vector3(centre+pos.x*sign_x,pos.y,pos.z))
	normals.append(Vector3(normal.x*sign_x,normal.y,normal.z))
	colors.append(ink)
	uv.append(Vector2(angle,0.5+0.5*pos.x/width))

# Profile coordinates are (fraction of half width, fraction of tyre radius).
# The angle offset on the tread forms a series of mirrored chevron cuts.
func _ring(x: float, r: float, tilt: float, ink: Color, skew := 0.0, tread := false) -> void:
	var start := points.size()
	var n := Vector2.from_angle(deg_to_rad(tilt))
	for j in SEGMENTS+1:
		var turn := (j+skew)/SEGMENTS
		var axis := Vector3(0,cos(turn*TAU),sin(turn*TAU))
		var cut := tread and j%2==1
		var pos := Vector3.RIGHT*x*width+axis*radius*(r-0.018 if cut else r)
		_point(pos,Vector3.RIGHT*n.x+axis*n.y,ink.darkened(0.34) if cut else ink,turn)
		if start==0 or j==0:
			continue
		var k := start+j
		var prev := k-SEGMENTS-1
		if r>0:
			indices.append_array(PackedInt32Array([prev-1,k-1,k]))
		if points[prev].y!=0 or points[prev].z!=0:
			indices.append_array(PackedInt32Array([prev-1,k,prev]))

func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ink: Color) -> void:
	var start := points.size()
	var normal := (c-a).cross(b-a).normalized()
	for p: Vector3 in [a,b,c,d]:
		_point(p,normal,ink,atan2(p.z,p.y)/TAU)
	indices.append_array(PackedInt32Array([start,start+1,start+2,start,start+2,start+3]))

func _spoke(turn: float, rim: float, wide: bool, finish: Color) -> void:
	var radial := Vector3(0,cos(turn),sin(turn))
	var tangent := Vector3.RIGHT.cross(radial)
	var root := Vector3.RIGHT*width*0.92+radial*rim*0.20
	var tip := Vector3.RIGHT*width*0.88+radial*rim*0.94
	var stem := tangent*rim*0.095
	var blade := tangent*rim*(0.175 if wide else 0.115)
	var depth := Vector3.LEFT*width*0.14
	var a := root-stem
	var b := root+stem
	var c := tip+blade
	var d := tip-blade
	_face(a,b,c,d,finish)
	_face(a,d,d+depth,a+depth,STEEL)
	_face(c,b,b+depth,c+depth,STEEL)

# Vent slots on the pressed steel ring make the wheel's motion visible
# even though the reflection in the round hubcap stays world-aligned.
func _vents(rim: float) -> void:
	for i in 10:
		var turn := TAU*i/10
		var radial := Vector3(0,cos(turn),sin(turn))
		var tangent := Vector3.RIGHT.cross(radial)
		var centre := Vector3.RIGHT*width*0.805+radial*rim*0.792
		var long := tangent*rim*0.105
		var short := radial*rim*0.055
		_face(centre-long-short,centre+long-short,centre+long+short,centre-long+short,RECESS)

func _build(model: int) -> ArrayMesh:
	var rim: float = RIM[model]
	var heavy := model in [2,5,6,8]
	# Inside cap and sidewall, rolled shoulders, two recessed rain channels.
	_ring(-0.88,0,180,RECESS)
	_ring(-0.88,rim,180,RECESS)
	_ring(-1,0.81,180,RUBBER)
	_ring(-0.96,0.94,134,SHOULDER)
	_ring(-0.84,0.99,101,RUBBER,0.7,true)
	_ring(-0.39,1,90,RUBBER,0.28,true)
	_ring(-0.33,0.96,90,GROOVE,0.24)
	_ring(-0.27,1,90,RUBBER,0.2,true)
	_ring(0,1,90,SHOULDER,0,true)
	_ring(0.27,1,90,RUBBER,0.2,true)
	_ring(0.33,0.96,90,GROOVE,0.24)
	_ring(0.39,1,90,RUBBER,0.28,true)
	_ring(0.84,0.99,79,RUBBER,0.7,true)
	_ring(0.96,0.94,46,SHOULDER)
	_ring(1,0.86,8,RUBBER)
	if model==9:
		var whitewall := Color(0.87,0.85,0.77,1)
		_ring(1,0.84,0,whitewall)
		_ring(1,0.73,0,whitewall)
		_ring(1,0.71,0,RUBBER)
	_ring(0.98,rim+0.04,-18,GROOVE)
	# Polished return lip and a deep, dark barrel behind the spokes.
	_ring(0.97,rim,-6,CHROME)
	_ring(0.96,rim*0.93,-26,CHROME)
	if model==7:
		# Domed chrome hubcap on a painted steel wheel.
		var blue := Color(0.06,0.34,0.57,0.75)
		_ring(0.79,rim*0.87,-58,blue)
		_ring(0.78,rim*0.72,0,blue)
		_ring(0.80,rim*0.69,58,RECESS)
		_ring(0.87,rim*0.66,54,CHROME)
		_ring(0.93,rim*0.56,31,CHROME)
		_ring(0.98,rim*0.35,15,CHROME)
		_ring(1,0,0,CHROME)
		_vents(radius*rim)
	else:
		_ring(0.78,rim*0.87,-74,STEEL)
		_ring(0.72,rim*0.80,0,RECESS)
		_ring(0.72,rim*0.35,0,RECESS)
		_ring(0.92,rim*0.31,55,STEEL)
		_ring(0.97,rim*0.24,18,CHROME)
		_ring(0.97,rim*0.17,0,RECESS)
		var badge := Color(EMBLEM[model])
		badge.a = 0.75
		_ring(0.99,rim*0.14,0,badge)
		_ring(1,0,0,badge)
		for i in SPOKES[model]:
			_spoke(i*TAU/SPOKES[model],radius*rim,heavy,STEEL if heavy else CHROME)
	# Godot's front face is clockwise. Restore winding after mirroring.
	if sign_x<0:
		for j in range(0,indices.size(),3):
			var first := indices[j]
			indices[j] = indices[j+1]
			indices[j+1] = first
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
