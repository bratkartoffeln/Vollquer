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
	var plate: Span

	func point(x: float, y: float) -> Vector3:
		return center+across*x+Vector3.UP*y

# The importer reserves 5.50 m (10.50 m on a second tier) where a road
# passes under a railway, including cuttings without a bridge tag on top.
# Only these anchors define the opening. The propagated ramps do not.
class Span:
	var axis: Vector2
	var cross_axis: Vector2
	var rect: Rect2
	var level: float
	var tier: int

	func local(p: Vector2) -> Vector2:
		return Vector2(axis.dot(p),cross_axis.dot(p))

	func world(p: Vector2) -> Vector2:
		return axis*p.x+cross_axis*p.y

	# Separating axes of the deck rectangle and the camera arm. The
	# continuous gap avoids a camera step at every sampled track.
	func view_gap(start: Vector2,end: Vector2) -> float:
		var arm := local(end-start)*0.5
		var delta := local(start)+arm-rect.get_center()
		var half := rect.size*0.5
		var gap := delta.abs()-arm.abs()-half
		var n := arm.orthogonal().normalized()
		return maxf(maxf(gap.x,gap.y),absf(delta.dot(n))-half.dot(n.abs()))

var spans: Array[Span] = []

static func _anchors(rails: Array,offset: Vector2,bins: Dictionary) -> void:
	for rail: Dictionary in rails:
		if rail.kind!="rail" or rail.shared or rail.tunnel:
			continue
		var tier := maxi(1,rail.layer)
		var points: PackedVector2Array = rail.points
		for i in points.size():
			if rail.rise[i]!=(1050 if tier>1 else 550):
				continue
			var p := points[i]+offset
			var axis := points[maxi(0,i-1)].direction_to(points[mini(points.size()-1,i+1)])
			var key := Vector3i(floori(p.x/20),floori(p.y/20),tier)
			if not bins.has(key):
				bins[key] = {}
			bins[key][p.snapped(Vector2.ONE*0.01)] = axis

func _group(rails: Array,context: Callable,source: Callable) -> void:
	var bins := {}
	_anchors(rails,Vector2.ZERO,bins)
	if context.is_valid():
		context.call(_anchors.bind(bins))
	# Flood parallel neighbours, including reversed OSM ways and switches.
	var keys := bins.keys()
	keys.sort()
	for key: Vector3i in keys:
		var bucket: Dictionary = bins[key]
		while not bucket.is_empty():
			var first: Vector2 = bucket.keys().min()
			var axis: Vector2 = bucket[first]
			bucket.erase(first)
			var points := PackedVector2Array([first])
			var total := axis
			var cursor := 0
			while cursor<points.size():
				var p := points[cursor]
				cursor += 1
				for x in range(floori(p.x/20)-1,floori(p.x/20)+2):
					for z in range(floori(p.y/20)-1,floori(p.y/20)+2):
						var nearby: Dictionary = bins.get(Vector3i(x,z,key.z),{})
						for q: Vector2 in nearby.keys():
							var direction: Vector2 = nearby[q]
							var dot := direction.dot(axis)
							if absf(dot)>0.86 and p.distance_squared_to(q)<=400:
								points.append(q)
								total += direction*signf(dot)
								nearby.erase(q)
			if points.size()>=2 and not total.is_zero_approx():
				_fit(points,total.normalized(),key.z,source)

func _fit(points: PackedVector2Array,axis: Vector2,tier: int,source: Callable) -> void:
	var span := Span.new()
	span.tier = tier
	span.axis = axis
	span.cross_axis = -axis.orthogonal()
	span.rect = Rect2(span.local(points[0]),Vector2.ZERO)
	var region := Rect2(points[0],Vector2.ZERO)
	for p in points:
		span.rect = span.rect.expand(span.local(p))
		region = region.expand(p)
	# Avoid roofing a whole valley or station yard on ambiguous data.
	if span.rect.size.x>150 or span.rect.size.y>125 or not region.intersects(bounds.grow(120)):
		return
	var levels := PackedFloat32Array()
	for p in points:
		levels.append(source.call(p))
	span.rect = span.rect.grow_individual(10,4,10,4)
	var center := span.world(span.rect.get_center())
	var reach := axis*(span.rect.size.x*0.5+30)
	var banks := (float(source.call(center-reach))+float(source.call(center+reach)))*0.5
	# Reject edge samples already climbing the embankment.
	levels.sort()
	var clearance := levels[floori(0.9*levels.size())]+(10.5 if tier>1 else 5.5)
	if not is_finite(clearance):
		return
	span.level = clampf(banks,clearance,clearance+2.0) if is_finite(banks) else clearance
	spans.append(span)
	_plate(span)
	_piers(span)

func _plate(span: Span) -> void:
	var a := span.rect.position
	var b := span.rect.end
	var corners := PackedVector2Array([span.world(a),span.world(Vector2(b.x,a.y)),
			span.world(b),span.world(Vector2(a.x,b.y))])
	var clip := PackedVector2Array([bounds.position,Vector2(bounds.end.x,0),bounds.end,Vector2(0,bounds.end.y)])
	for poly in Geometry2D.intersect_polygons(corners,clip):
		if Geometry2D.is_polygon_clockwise(poly):
			poly.reverse()
		var top := PackedVector3Array()
		for p in poly:
			top.append(Vector3(p.x,span.level,p.y))
		var down := Vector3.DOWN*0.85
		for i in range(2,top.size()):
			var p := top[0]
			var q := top[i-1]
			var r := top[i]
			bridges.index_face(p,q,r,5)
			deck.append_array([p,q,r])
			supports.tri(p,q,r,Color("716d67"))
			supports.tri(p+down,r+down,q+down,REVEAL)
		for i in top.size():
			var p := top[i-1]
			var q := top[i]
			# No transverse walls on a tile cut.
			if (p.x==q.x and p.x in [0.0,bounds.end.x]) or (p.z==q.z and p.z in [0.0,bounds.end.y]):
				continue
			supports.quad(p+down*0.18,q+down*0.18,q+down,p+down,CONCRETE)
			supports.quad(p,q,q+down*0.18,p+down*0.18,COPING)

# A regular grid belongs to the entire deck. Omit a pier wherever its
# footing would intrude into a street, another track or a watercourse.
func _piers(span: Span) -> void:
	var size := span.rect.size
	var bays := maxi(1,ceili((size.x-8)/28))
	var rows := maxi(1,ceili(size.y/10))
	var rotation := Basis(Vector3.UP,-span.axis.angle())
	var safe := bounds.grow(Bridges.TRACK_OVERLAP-Bridges.MAX_TRACK_RADIUS-2.3)
	for i in bays+1:
		for j in rows:
			var local := span.rect.position+Vector2(4+(size.x-8)*i/bays,size.y*(j+0.5)/rows)
			var p := span.world(local)
			if not safe.has_point(p):
				continue
			var base := _level(p,false)-0.6
			var height_m := span.level-base-0.85
			if height_m<1.6:
				continue
			var clear := true
			for path in corridors:
				if path.blocks(p,2.3):
					clear = false
					break
			if clear and Bridges.clear_faces(p,2.8,road_faces) and (
					Bridges.clear_tracks(p,tracks,2.3,0,span.level-base-0.6)):
				supports.box(Vector3(p.x,base+height_m/2,p.y),Vector3(1.3,height_m,3.2),CONCRETE,rotation)
				supports.box(Vector3(p.x,span.level-1.10,p.y),Vector3(2.2,0.55,4.0),COPING,rotation)

func _profile(row: Section,p: Vector2,normal: Vector2,rail: Dictionary,ground: float) -> void:
	var best := 85.0
	var chosen: Span
	for span in spans:
		if span.tier!=maxi(1,rail.layer) or absf(normal.normalized().dot(span.cross_axis))<0.82:
			continue
		var delta := (span.local(p)-span.rect.get_center()).abs()-span.rect.size*0.5
		var distance := maxf(delta.x,delta.y*4)
		if distance<best:
			best = distance
			chosen = span
	if not chosen:
		return
	var blend := smoothstep(0,85,best)
	row.plate = chosen if best<=0 else null
	row.center.y = lerpf(chosen.level,ground,blend)
	row.across.y *= blend
	row.rise = row.center.y-ground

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

func _row(p: Vector2,normal: Vector2,along: float,rise: float,rail: Dictionary,embedded: bool) -> Section:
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
	if rail.kind=="rail" and not rail.shared and not embedded:
		_profile(row,p,normal,rail,(left+right)*0.5)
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

var tracks := []
var road_faces := []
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
	if not Bridges.clear_tracks(Vector2(mid.x,mid.z),tracks,radius,0,(a.rise+b.rise)*0.5):
		return
	if not approach and not Bridges.clear_faces(Vector2(mid.x,mid.z),radius+0.5,road_faces):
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
	if elevated and not (a.plate and a.plate==b.plate):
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
			var row := _row(p,normal.lerp(next,t),along+length*t,rise,rail,embedded)
			if previous:
				var approach: bool = not rail.bridge or previous.distance<3.0 or end-row.distance<3.0
				var raised := elevated or (not embedded and maxf(previous.rise,row.rise)>0.04)
				_piece(previous,row,embedded,raised,approach)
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
	road_faces = data.get("faces",[])
	for road: Dictionary in data.get("roads",[]):
		corridors.append(Corridor.new(road.points,road.get("clearance",road.width*0.5)+1.4))
	for area: Dictionary in data.get("land",[]):
		if area.kind=="water":
			corridors.append(Corridor.new(area.points,0))
	tracks = data.rails
	_group(data.rails,data.get("rail_context",Callable()),data.get("rail_height",height))
	for rail: Dictionary in data.rails:
		_track(rail)
	corridors.clear()
	tracks = []
	road_faces = []

func attach(root: Node3D) -> void:
	if not spans.is_empty():
		root.set_meta("rail_spans",spans)
	if not indices.is_empty():
		_attach_tracks(root)
	if not supports.indices.is_empty():
		var structure := supports.node(root,"Bahndämme")
		var paint := StandardMaterial3D.new()
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.vertex_color_use_as_albedo = true
		structure.material_override = paint
	if not deck.is_empty():
		Circuit.collision(root,"Gravel",deck,1)

func _attach_tracks(root: Node3D) -> void:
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
