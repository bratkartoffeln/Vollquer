extends RefCounted
## Extrude each track along its mapped centreline. The gauge is measured
## between rail heads. Only a separate, raised bed needs another collider.
const Bridges = preload("bridges.gd")
const Roads = preload("roads.gd")
const Circuit = preload("../drive/circuit.gd")
const Model = preload("../classic/germany/model.gd")
const ShaderSource = preload("rails.gdshader")
const HEAD := 0.07
const BED := 1
const WEB := 2
const STEEL := 3
const GROOVE := 4
const BEAM := 5
const CONCRETE := Color("928a79")
const REVEAL := Color("746e63")
const PLINTH := Color("625e56")
const COPING := Color("b9ad97")
var supports := Model.new()
var vertices := PackedVector3Array()
var ink := PackedColorArray()
var uv := PackedVector2Array()
var gauge := PackedVector2Array()
var indices := PackedInt32Array()
var deck := PackedVector3Array()
var bridges: Bridges
var land: PackedVector3Array
var height: Callable
var divisions: int
var step: float
var bounds: Rect2

class Section:
	var center: Vector3
	var across: Vector3
	var distance: float
	var half: float
	var rise: float
	var retaining := false

	func point(x: float, y: float) -> Vector3:
		return center+across*x+Vector3.UP*y

func _strip(a: Section,b: Section,left: float,right: float,y0: float,y1: float,part: int) -> void:
	var start := vertices.size()
	vertices.append_array([a.point(left,y0),b.point(left,y0),b.point(right,y1),a.point(right,y1)])
	uv.append_array([Vector2(left,a.distance),Vector2(left,b.distance),
			Vector2(right,b.distance),Vector2(right,a.distance)])
	indices.append_array([start,start+1,start+2,start,start+2,start+3])
	var color := Color(part/255.0,0,0)
	for i in 4:
		ink.append(color)
		gauge.append(Vector2(a.half,0))

func _level(p: Vector2,shared: bool) -> float:
	var y := Roads.elevation(land,p/step,divisions) if bounds.has_point(p) else float(height.call(p))
	if shared:
		y = maxf(y,Bridges.sample(bridges.grid,p,INF).y)
	return y

func _row(p: Vector2,normal: Vector2,along: float,rise: float,rail: Dictionary) -> Section:
	var row := Section.new()
	row.distance = along
	row.rise = rise
	row.half = rail.gauge*0.5
	var half := row.half+HEAD*0.5
	var shared: bool = rail.shared and rail.bridge
	var left := _level(p-normal*half,shared)
	var right := _level(p+normal*half,shared)
	row.center = Vector3(p.x,(left+right)*0.5+rise,p.y)
	row.across = Vector3(normal.x,(right-left)/(2*half),normal.y)
	return row

func _span(a: Section,b: Section,w: float,owner: bool) -> void:
	var p := a.point(-w,0.02)
	var q := b.point(-w,0.02)
	var r := b.point(w,0.02)
	var s := a.point(w,0.02)
	# Index also in the neighbouring tile. Wheels query the tile under
	# their own point, independently of the shape's midpoint owner.
	bridges.index_face(p,q,r,5)
	bridges.index_face(p,r,s,5)
	if not owner:
		return
	deck.append_array([p,q,r,p,r,s])
	_strip(a,b,-w,-w,-0.54,0.02,BEAM)
	_strip(a,b,w,w,0.02,-0.54,BEAM)
	_strip(a,b,w,-w,-0.54,-0.54,BEAM)

# Test the entire footprint, including the flared footing. Keep sidewalks,
# lower tracks and the river clear even where a viaduct crosses at an angle.
class Corridor:
	var points: PackedVector2Array
	var margin: float
	var region: Rect2

	func _init(path: PackedVector2Array, radius: float) -> void:
		points = path
		margin = radius
		region = Rect2(path[0],Vector2.ZERO)
		for p in points:
			region = region.expand(p)
		region = region.grow(margin+4)

	func blocks(p: Vector2, radius: float) -> bool:
		if not region.has_point(p):
			return false
		if margin==0 and Geometry2D.is_point_in_polygon(p,points):
			return true
		var limit := (margin+radius)*(margin+radius)
		for i in range(0 if margin==0 else 1,points.size()):
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,points[i-1],points[i]))<limit:
				return true
		return false

var corridors: Array[Corridor] = []

func _abutment(row: Section,w: float) -> void:
	var low := -row.rise-1.0
	supports.quad(row.point(-w+0.12,-0.36),row.point(w-0.12,-0.36),
			row.point(w-0.12,-0.86),row.point(-w+0.12,-0.86),PLINTH)
	supports.quad(row.point(-w+0.12,-0.86),row.point(w-0.12,-0.86),
			row.point(w+0.2,low),row.point(-w-0.2,low),REVEAL)

func _support(a: Section,b: Section,w: float,approach: bool) -> void:
	if maxf(a.rise,b.rise)<0.4:
		return
	# Measure pier spacing from the original way, never from a tile edge.
	if not approach and (minf(a.rise,b.rise)<1.5 or floori(a.distance/20)==floori(b.distance/20)):
		return
	var mid := (a.center+b.center)*0.5
	var radius := 1.15
	if approach:
		radius = a.center.distance_to(b.center)*0.5+(w+0.2)*maxf(a.across.length(),b.across.length())
	for path in corridors:
		if path.blocks(Vector2(mid.x,mid.z),radius):
			return
	if not approach:
		var base := mid-Vector3.UP*((a.rise+b.rise)*0.5+0.7)
		supports.bar(base,mid-Vector3.UP*0.53,0.64,CONCRETE,8)
		supports.cylinder(mid-Vector3.UP*0.81,1.05,0.74,COPING,8)
		supports.cylinder(base+Vector3.UP*0.58,0.87,1.16,PLINTH,8)
		return
	b.retaining = true
	# Shared rows make a continuous tapered retaining wall. Recess its
	# upper edge behind the girder to avoid coplanar faces at switches.
	for side in [-1,1]:
		var x := (w-0.12)*float(side)
		var foot := (w+0.2)*float(side)
		supports.quad(a.point(x,-0.36),b.point(x,-0.36),b.point(x,-0.86),a.point(x,-0.86),PLINTH)
		supports.quad(a.point(x,-0.86),b.point(x,-0.86),
				b.point(foot,-b.rise-1.0),a.point(foot,-a.rise-1.0),CONCRETE)

func _piece(a: Section,b: Section,embedded: bool,elevated: bool,approach: bool) -> void:
	var middle := (a.center+b.center)*0.5
	var owner := bounds.has_point(Vector2(middle.x,middle.z).snapped(Vector2.ONE/512))
	var width := a.half+0.88
	if elevated:
		_span(a,b,width,owner)
		if owner:
			_support(a,b,width,approach)
	if a.retaining!=b.retaining:
		_abutment(a,width)
	if not owner:
		return
	if not embedded:
		_strip(a,b,-width,width,0.02,0.02,BED)
	for side in [-1,1]:
		var x: float = side*(a.half+HEAD/2)
		if embedded:
			_strip(a,b,x-0.09,x+0.09,0.035,0.035,GROOVE)
			_strip(a,b,x-HEAD/2,x+HEAD/2,0.041,0.041,STEEL)
		else:
			_strip(a,b,x-HEAD/2,x-HEAD/2,0.02,0.125,WEB)
			_strip(a,b,x+HEAD/2,x+HEAD/2,0.125,0.02,WEB)
			_strip(a,b,x-HEAD/2,x+HEAD/2,0.125,0.125,STEEL)

func _track(rail: Dictionary) -> void:
	if rail.tunnel and not rail.shared:
		return
	var points: PackedVector2Array = rail.points
	var along: float = rail.offset
	var normal: Vector2 = rail.first
	var previous: Section
	var end := along
	if rail.bridge:
		for i in points.size()-1:
			end += points[i].distance_to(points[i+1])
	for i in points.size()-1:
		var a := points[i]
		var b := points[i+1]
		var next: Vector2 = rail.last
		if i+2<points.size():
			var n := b.direction_to(a).orthogonal()
			next = (n+points[i+2].direction_to(b).orthogonal()).normalized()
			next /= maxf(0.75,next.dot(n))
		var length := a.distance_to(b)
		var elevated: bool = not rail.shared and (rail.bridge or rail.rise[i]!=0 or rail.rise[i+1]!=0)
		var embedded: bool = not elevated and rail.inset[i]!=0
		var slices := maxi(1,ceili(length/(0.85 if embedded else 1.8)))
		for j in range(0 if i==0 else 1,slices+1):
			var t := float(j)/slices
			var p := a.lerp(b,t)
			if not bounds.grow(5).has_point(p):
				previous = null
				continue
			var rise := lerpf(rail.rise[i],rail.rise[i+1],t)*0.01
			var row := _row(p,normal.lerp(next,t),along+length*t,rise,rail)
			if previous:
				var approach: bool = not rail.bridge or previous.distance<3.0 or end-row.distance<3.0
				_piece(previous,row,embedded,elevated,approach)
			previous = row
		normal = next
		along += length
	if previous and previous.retaining:
		_abutment(previous,previous.half+0.88)

func build(data: Dictionary,terrain: PackedVector3Array,steps: int,size: float,source: Callable,
		decks: Bridges) -> void:
	bridges = decks
	land = terrain
	height = source
	divisions = steps
	step = size/steps
	bounds = Rect2(0,0,size,size)
	if data.rails.is_empty():
		return
	for road: Dictionary in data.get("roads",[]):
		corridors.append(Corridor.new(road.points,road.get("clearance",road.width*0.5)+1.4))
	for area: Dictionary in data.get("land",[]):
		if area.kind=="water":
			corridors.append(Corridor.new(area.points,0))
	for rail: Dictionary in data.rails:
		if not rail.bridge and not rail.tunnel and rail.rise.count(0)==rail.rise.size():
			corridors.append(Corridor.new(rail.points,rail.gauge*0.5+0.88))
	for rail: Dictionary in data.rails:
		_track(rail)
	corridors.clear()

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
	arrays[Mesh.ARRAY_COLOR] = ink
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = gauge
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var material := ShaderMaterial.new()
	material.shader = ShaderSource
	var part := MeshInstance3D.new()
	part.name = "Gleise"
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(part)
	if not supports.indices.is_empty():
		var structure := supports.node(root,"Bahndämme")
		var paint := StandardMaterial3D.new()
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.vertex_color_use_as_albedo = true
		structure.material_override = paint
	if not deck.is_empty():
		Circuit.collision(root,"Gravel",deck,1)
