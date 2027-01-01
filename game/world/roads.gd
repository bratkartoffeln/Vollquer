extends RefCounted
## Each junction is one outline per material. The painted mesh follows the
## exact terrain triangles used by the wheels, without a second collider.
const Markings = preload("markings.gd")
const ShaderSource = preload("roads.gdshader")
const PLANES := [Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]
const EPS := 0.0001
var vertices := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var openings := {}
var terrain: PackedVector3Array
var steps: int
var step: float
var width: float

static func elevation(land: PackedVector3Array, point: Vector2, steps: int) -> float:
	var corner := Vector2i(point).clampi(0,steps-1)
	var f := point-Vector2(corner)
	var stride := steps+1
	var k := corner.y*stride+corner.x
	if f.x+f.y<=1:
		return land[k].y*(1-f.x-f.y)+land[k+1].y*f.x+land[k+stride].y*f.y
	return land[k+stride+1].y*(f.x+f.y-1)+land[k+stride].y*(1-f.x)+land[k+1].y*(1-f.y)

func _point(p: Vector2, lift: float) -> Vector3:
	return Vector3(p.x,elevation(terrain,p/step,steps)+lift,p.y)

func _polygon(poly: PackedVector2Array, code: int, lift: float) -> void:
	# The terrain and the draped road share the same triangles. In
	# particular a rounded asphalt end must not close a cut portal.
	if not openings.is_empty():
		var center := Vector2.ZERO
		for point in poly:
			center += point
		center /= poly.size()*step
		var cell := center.floor()
		var index := (int(cell.y)*steps+int(cell.x))*2
		if center.x+center.y-cell.x-cell.y>1:
			index += 1
		if openings.has(index):
			return
	var start := vertices.size()
	var ink := Color(code/255.0,0,0)
	for p in poly:
		vertices.append(_point(p,lift))
		colors.append(ink)
	for i in range(2,poly.size()):
		indices.append(start)
		indices.append(start+i-1)
		indices.append(start+i)

# Split a convex patch along grid rows, columns and finally diagonals.
# Each resulting fan lies on one plane of the collision mesh. Splitting
# at the middle grid line bounds recursion even on a long straight road.
func _drape(poly: PackedVector2Array, code: int, lift: float, axis := 0) -> void:
	if poly.size()<3:
		return
	while axis<3:
		var normal: Vector2 = PLANES[axis]
		var lo := INF
		var hi := -INF
		for point in poly:
			var d := point.dot(normal)
			lo = minf(lo,d)
			hi = maxf(hi,d)
		if axis<2 and (hi<=0 or lo>=width):
			return
		var first := floori((lo+EPS)/step)
		var last := floori((hi-EPS)/step)
		if first>=last:
			axis += 1
			continue
		var cut := floorf((first+last+1)*0.5)*step
		var low := PackedVector2Array()
		var high := PackedVector2Array()
		var a := poly[-1]
		var da := a.dot(normal)-cut
		for b in poly:
			var db := b.dot(normal)-cut
			if da*db<0:
				var p := a.lerp(b,da/(da-db))
				low.append(p)
				high.append(p)
			if db<=0:
				low.append(b)
			if db>=0:
				high.append(b)
			a = b
			da = db
		_drape(low,code,lift,axis)
		_drape(high,code,lift,axis)
		return
	_polygon(poly,code,lift)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,code: int) -> void:
	var first := vertices.size()
	vertices.append_array([a,b,c,d])
	var ink := Color(code/255.0,0,0)
	for i in 4:
		colors.append(ink)
	indices.append_array([first,first+1,first+2,first,first+2,first+3])

# The road union excludes junction mouths. Join the raised kerb at each
# bend, with a dark strip just outside it for the drainage channel.
func _kerb(line: PackedVector2Array) -> void:
	var normal := line[0].direction_to(line[1]).orthogonal()
	var left := _point(line[0]-normal*0.08,0.115)
	var right := _point(line[0]+normal*0.08,0.115)
	var down := Vector3.DOWN*0.12
	for i in line.size()-1:
		var a := line[i]
		var b := line[i+1]
		var dir := a.direction_to(b).orthogonal()
		var joint := dir
		if i+2<line.size():
			joint = (dir+b.direction_to(line[i+2]).orthogonal()).normalized()
			joint /= maxf(0.65,joint.dot(dir))
		var count := maxi(1,ceili(a.distance_to(b)/1.6))
		for j in count:
			var t := float(j+1)/count
			var p := a.lerp(b,t)
			var n := normal.lerp(joint,t)*0.08
			var l := _point(p-n,0.115)
			var r := _point(p+n,0.115)
			_quad(left,right,r,l,8)
			_quad(left,l,l+down,left+down,9)
			_quad(right,right+down,r+down,r,9)
			left = l
			right = r
		_drape(PackedVector2Array([a+normal*0.22,b+joint*0.22,b-joint*0.22,a-normal*0.22]),11,0.017)
		normal = joint

static func triangles(poly: PackedVector2Array) -> PackedInt32Array:
	# A centimetre-sized sliver at the far end of a tile may have zero
	# signed area at float precision. Measure it relative to its first point.
	if poly.size()==3:
		if (poly[1]-poly[0]).cross(poly[2]-poly[0])<0:
			return PackedInt32Array([0,2,1])
		return PackedInt32Array([0,1,2])
	return Geometry2D.triangulate_polygon(poly)

func build(data: Dictionary, land: PackedVector3Array, divisions: int, size: float) -> void:
	terrain = land
	steps = divisions
	width = size
	step = size/steps
	for face: Dictionary in data.faces:
		var poly: PackedVector2Array = face.points
		var order := triangles(poly)
		var lift := 0.075 if face.code==7 else 0.01
		for i in range(0,order.size(),3):
			var tri := PackedVector2Array([poly[order[i]],poly[order[i+1]],poly[order[i+2]]])
			_drape(tri,face.code,lift)
	for line: PackedVector2Array in data.kerbs:
		_kerb(line)
	for patch in Markings.paint(data.roads,size):
		patch.reverse()
		_drape(patch,10,0.025)

func attach(root: Node3D) -> void:
	if indices.is_empty():
		return
	var normals := PackedVector3Array()
	normals.resize(vertices.size())
	normals.fill(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var material := ShaderMaterial.new()
	material.shader = ShaderSource
	var part := MeshInstance3D.new()
	part.name = "Straßen"
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(part)
