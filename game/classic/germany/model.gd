extends RefCounted
## Indexed mesh builder shared by the diorama and the mechanical attractions.
## UV holds repeating coordinates in metres, UV2 selects a tile or a sign.
const Y := 0.021/0.045
enum {PAINT, ASPHALT, SETTS, BOARDS, STONE, ROOF, PASTURE, GRAVEL, FOLIAGE, ROCK,
	PLASTER, WATER, FIELD, STEEL, BARK, FABRIC, GLASS, FOAM, STRAW, FLAG, SHADE, WINDOW, WILDFLOWERS, FIREFLY}
const BEER := 24 # six tiles across the three wooden road panels
const TEXT := 32
static var signs: Array[String] = []
var transform := Transform3D.IDENTITY
var tile := PAINT
var size := 3.2
var points := PackedVector3Array()
var uv := PackedVector2Array()
var tags := PackedVector2Array()
var ink := PackedColorArray()
var indices := PackedInt32Array()

static func glow(color: Color) -> Color:
	return Color(color,0.2)

func _face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color,kind: int,
		s: Vector2,t: Vector2,u: Vector2,v: Vector2,triangle := false) -> void:
	var j := points.size()
	points.append(transform*a)
	points.append(transform*b)
	points.append(transform*c)
	uv.append(s)
	uv.append(t)
	uv.append(u)
	indices.append_array([j,j+1,j+2])
	if not triangle:
		points.append(transform*d)
		uv.append(v)
		indices.append_array([j,j+2,j+3])
	for i in (3 if triangle else 4):
		tags.append(Vector2(3,kind))
		ink.append(color)

func panel(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color,kind: int,
		repeats: Vector2,offset := Vector2.ZERO) -> void:
	_face(a,b,c,d,color,kind,offset,offset+Vector2(repeats.x,0),offset+repeats,offset+Vector2(0,repeats.y))

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color) -> void:
	panel(a,b,c,d,color,tile,Vector2(a.distance_to(b),a.distance_to(d))/size)

func tri(a: Vector3,b: Vector3,c: Vector3,color: Color) -> void:
	var edge := (b-a).normalized()
	var tip := Vector2(edge.dot(c-a),edge.cross(c-a).length())/size
	_face(a,b,c,c,color,tile,Vector2.ZERO,Vector2(a.distance_to(b)/size,0),tip,tip,true)

func box(center: Vector3,dimensions: Vector3,color: Color,rot:=Basis.IDENTITY) -> void:
	var x := rot.x*dimensions.x*0.5
	var y := rot.y*dimensions.y*0.5
	var z := rot.z*dimensions.z*0.5
	for edge: int in [1,-1]:
		var p := center+x*edge
		quad(p-z-y,p+z-y,p+z+y,p-z+y,color)
		p = center+z*edge
		quad(p-x-y,p+x-y,p+x+y,p-x+y,color)
		p = center+y*edge
		quad(p-x-z,p+x-z,p+x+z,p-x+z,color)

func cylinder(center: Vector3,radius: float,height: float,color: Color,sides:=10,top:=-1.0,rot:=Basis.IDENTITY) -> void:
	if top<0:
		top = radius
	var base := center-rot.y*height*0.5
	var lid := center+rot.y*height*0.5
	var previous := rot.x
	for i in range(1,sides+1):
		var angle := TAU*i/sides
		var spoke := rot.x*cos(angle)+rot.z*sin(angle)
		var a := base+previous*radius
		var b := base+spoke*radius
		var c := lid+spoke*top
		var d := lid+previous*top
		if top>0:
			quad(a,b,c,d,color)
			tri(c,d,lid,color)
		else:
			tri(a,b,lid,color)
		tri(a,b,base,color)
		previous = spoke

static func along(v: Vector3) -> Basis:
	var up := v.normalized()
	var x := up.cross(Vector3.RIGHT if absf(up.x)<0.8 else Vector3.FORWARD).normalized()
	return Basis(x,up,x.cross(up))

func bar(a: Vector3,b: Vector3,radius: float,color: Color,sides:=6) -> void:
	if a!=b:
		cylinder((a+b)*0.5,radius,a.distance_to(b),color,sides,-1,along(b-a))

func beam(a: Vector3,b: Vector3,width: float,color: Color) -> void:
	if a!=b:
		box((a+b)*0.5,Vector3(width,a.distance_to(b),width),color,along(b-a))

func label(center: Vector3,text: String,width: float,height: float,color: Color,rot:=Basis.IDENTITY) -> void:
	var index := signs.find(text)
	if index<0:
		index = signs.size()
		signs.append(text)
	var x := rot.x*width*0.5
	var y := rot.y*height*0.5
	panel(center-x+y,center+x+y,center+x-y,center-x-y,color,TEXT+index,Vector2.ONE)

func mesh() -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_COLOR] = ink
	data[Mesh.ARRAY_TEX_UV] = uv
	data[Mesh.ARRAY_TEX_UV2] = tags
	data[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return result

func node(parent: Node3D,title: String,at:=Transform3D.IDENTITY) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = title
	part.mesh = mesh()
	part.transform = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part
