extends RefCounted
## Worker-local bridge geometry. Jolt, the renderer and the Classic tyre
## probes share the exact same deck triangles, including the approaches.
const Circuit = preload("../drive/circuit.gd")
const Model = preload("../classic/germany/model.gd")
const Markings = preload("markings.gd")
const ShaderSource = preload("roads.gdshader")
const BAY := 3.0
const BUCKET := 16.0
const GIRDER := Color("55544f")
const EDGE := Color("aea28e")
const RAIL := Color("344e55")
const CAP := Color("d6cfbc")
const PAINT_LIFT := Vector3.UP*0.015
var fixtures := Model.new()
var deck := PackedVector3Array()
var colors := PackedColorArray()
var stripes := PackedVector3Array()
var junctions := {}
var barriers := PackedVector3Array()
var grid := {}

class Face:
	var inverse: Transform2D
	var elevation: Vector3
	var code: int

# A bridge can span multiple streaming tiles. Every touched tile indexes
# its own local triangles, but only the tile containing a bay's midpoint
# owns that bay's mesh and physics shapes.
func index_face(a: Vector3, b: Vector3, c: Vector3, code: int, owner := false) -> void:
	var p := Vector2(a.x,a.z)
	var u := Vector2(b.x,b.z)
	var v := Vector2(c.x,c.z)
	var basis := Transform2D(u-p,v-p,p)
	if absf(basis.determinant())<0.00001:
		return
	var face := Face.new()
	face.inverse = basis.affine_inverse()
	face.elevation = Vector3(a.y,b.y-a.y,c.y-a.y)
	face.code = code
	var first := Vector2i((p.min(u).min(v)/BUCKET).floor())
	var last := Vector2i((p.max(u).max(v)/BUCKET).floor())
	for z in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var key := Vector2i(x,z)
			if not grid.has(key):
				grid[key] = []
			grid[key].append(face)
	if owner:
		if basis.determinant()>0:
			deck.append_array([a,b,c])
		else:
			deck.append_array([a,c,b])
		for i in 3:
			colors.append(Color(code/255.0,0,0))

static func sample(grid: Dictionary, p: Vector2, y: float) -> Vector2:
	# Return the highest reachable deck. A car below an overpass keeps
	# using the lower road. A spawn from above sees the upper surface.
	var result := Vector2(0,-INF)
	var key := Vector2i((p/BUCKET).floor())
	if grid.has(key):
		for face: Face in grid[key]:
			var f := face.inverse*p
			if f.x< -0.0001 or f.y< -0.0001 or f.x+f.y>1.0001:
				continue
			var h := face.elevation.dot(Vector3(1,f.x,f.y))
			if h<=y+0.75 and h>result.y:
				result = Vector2(face.code,h)
	return result

# Keep guardrails out of crossing streets, neighbouring carriageways
# and the ends of the bridge. Narrow footbridges have no solid barrier.
static func _clear(p: Vector2, road: Dictionary, roads: Array) -> bool:
	for other: Dictionary in roads:
		if is_same(other,road) or (not other.bridge and other.kind in ["footway","cycleway","path","steps"]):
			continue
		var line: PackedVector2Array = other.points
		var margin: float = other.get("clearance",other.width*0.5)+0.6
		for i in line.size()-1:
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1]))<margin*margin:
				return false
	return true

func _side(a: Vector3, b: Vector3, road: Dictionary, roads: Array, rail: bool, solid: bool) -> void:
	_rim(a,b,rail and _clear(Vector2((a.x+b.x)*0.5,(a.z+b.z)*0.5),road,roads),solid)

func _rim(a: Vector3, b: Vector3, rail: bool, solid: bool, posts := true) -> void:
	var low := Vector3.DOWN*0.48
	fixtures.quad(a,b,b+low,a+low,GIRDER)
	if not rail:
		return
	var edge := Vector3.UP*0.13
	fixtures.quad(a,b,b+edge,a+edge,EDGE)
	var top := Vector3.UP*0.95
	if posts:
		fixtures.beam(a+edge,a+top,0.11,RAIL)
		fixtures.beam(b+edge,b+top,0.11,RAIL)
	fixtures.beam(a+top*0.52,b+top*0.52,0.07,RAIL)
	fixtures.beam(a+top,b+top,0.11,CAP)
	if solid:
		barriers.append_array([a,b,b+top,a,b+top,a+top])

# One mesh for the entire outline. A neighbouring cell indexes the same
# faces for tyre probes, but only the owner creates their Jolt collision.
func add_decks(data: Dictionary, size: float) -> void:
	var bounds := Rect2(Vector2.ZERO,Vector2.ONE*size)
	for structure: Dictionary in data.decks:
		if junctions.is_empty():
			junctions = Markings.junctions(data.roads)
		var paint: Array[PackedVector2Array] = []
		for road: Dictionary in data.roads:
			if road.structure==structure.id:
				Markings.paint_road(paint,road,junctions,bounds.grow(5))
		var regions: Array[Rect2] = []
		for patch in paint:
			regions.append(Rect2(patch[0],Vector2.ZERO).expand(patch[1]).expand(patch[2]).expand(patch[3]))
		var points: PackedVector3Array = structure.points
		var faces: PackedInt32Array = structure.faces
		var low := Vector3.DOWN*0.48
		for i in range(0,faces.size(),4):
			var a := points[faces[i]]
			var b := points[faces[i+1]]
			var c := points[faces[i+2]]
			var mid := (a+b+c)/3
			var owner := bounds.has_point(Vector2(mid.x,mid.z).snapped(Vector2.ONE*0.001))
			index_face(a,b,c,faces[i+3],owner)
			if owner:
				fixtures.tri(a+low,b+low,c+low,GIRDER)
				_paint_face(a,b,c,paint,regions)
		var edges: PackedInt32Array = structure.edges
		var posts: Array[Vector3] = []
		for i in range(0,edges.size(),3):
			var a := points[edges[i]]
			var b := points[edges[i+1]]
			var rail := edges[i+2]!=0
			var mid := (a+b)*0.5
			if bounds.has_point(Vector2(mid.x,mid.z).snapped(Vector2.ONE*0.001)):
				_rim(a,b,rail,true,false)
			# Surface cuts can split a railing into centimetre-long pieces.
			# Choose the same posts in every cell before testing ownership.
			if rail:
				for p: Vector3 in [a,b]:
					if not posts.any(func(q: Vector3): return p.distance_squared_to(q)<1.5*1.5):
						posts.append(p)
		for p in posts:
			if bounds.has_point(Vector2(p.x,p.z)):
				fixtures.beam(p+Vector3.UP*0.13,p+Vector3.UP*0.95,0.11,RAIL)

# Clip each lane's markings against the actual deck triangles. A long
# stripe must follow the crown instead of disappearing inside the bridge.
func _paint_face(a: Vector3, b: Vector3, c: Vector3, paint: Array[PackedVector2Array],
		regions: Array[Rect2]) -> void:
	var p := Vector2(a.x,a.z)
	var q := Vector2(b.x,b.z)
	var r := Vector2(c.x,c.z)
	var area := Rect2(p,Vector2.ZERO).expand(q).expand(r)
	var plane := Plane(a,b,c)
	if absf(plane.normal.y)<0.1:
		return
	for i in regions.size():
		if not area.intersects(regions[i]):
			continue
		for piece in Geometry2D.intersect_polygons(PackedVector2Array([p,q,r]),paint[i]):
			var polygon := PackedVector3Array()
			for point in piece:
				var y := (plane.d-plane.normal.x*point.x-plane.normal.z*point.y)/plane.normal.y
				polygon.append(Vector3(point.x,y,point.y)+PAINT_LIFT)
			for j in range(2,polygon.size()):
				stripes.append_array([polygon[0],polygon[j-1],polygon[j]])

# In each half of a bay u runs along the bridge and v across it. Split
# the paint rectangle at u=v and interpolate on the two actual deck faces.
func _patch(a: Vector3, b: Vector3, c: Vector3, d: Vector3,
		u0: float, u1: float, v0: float, v1: float) -> void:
	var lower := PackedVector3Array()
	var upper := PackedVector3Array()
	var prev := Vector2(u0,v1)
	for p: Vector2 in [Vector2(u0,v0),Vector2(u1,v0),Vector2(u1,v1),Vector2(u0,v1)]:
		var before := prev.x-prev.y
		var after := p.x-p.y
		if before*after<0:
			var cross := prev.lerp(p,before/(before-after))
			var point := a.lerp(c,cross.x)+PAINT_LIFT
			lower.append(point)
			upper.append(point)
		if after>=0:
			lower.append(a*(1-p.x)+b*after+c*p.y+PAINT_LIFT)
		if after<=0:
			upper.append(a*(1-p.y)-d*after+c*p.x+PAINT_LIFT)
		prev = p
	for poly: PackedVector3Array in [lower,upper]:
		for i in range(2,poly.size()):
			stripes.append_array([poly[0],poly[i],poly[i-1]])

func _paint(previous: PackedVector3Array, row: PackedVector3Array, half: float,
		start: float, length: float, layout: Array[Markings.Stripe]) -> void:
	for stripe in layout:
		var u0 := 0.0
		var u1 := 1.0
		if stripe.dashed:
			# A bay is shorter than the gap between consecutive dashes.
			var phase := fposmod(start+Markings.PERIOD*0.5,Markings.PERIOD)
			var dash := -phase if phase<Markings.DASH else Markings.PERIOD-phase
			u0 = maxf(0,dash/length)
			u1 = minf(1,(dash+Markings.DASH)/length)
			if u0>=u1:
				continue
		# A centre stripe straddles both halves of the cambered deck.
		for k in [1,2]:
			var offset: float = stripe.side-(k-2)*half
			var v0 := maxf(0,(offset-Markings.HALF_PAINT)/half)
			var v1 := minf(1,(offset+Markings.HALF_PAINT)/half)
			if v0<v1:
				_patch(previous[k],row[k],row[k+1],previous[k+1],u0,u1,v0,v1)

# Some bridges fork or change road classification above the river. Use
# the far banks of all joining spans for one common junction elevation.
class Joint:
	var height := -INF
	var fork := false
	var plane: Plane

	func level(p: Vector2) -> float:
		var n := plane.normal
		return (plane.d-n.x*p.x-n.z*p.y)/n.y

static func _joint(at: Vector2, roads: Array, height: Callable) -> Joint:
	var joint := Joint.new()
	var banks := PackedVector3Array()
	var total := 0.0
	var weights := 0.0
	var connected := -INF
	for other: Dictionary in roads:
		if not other.bridge:
			continue
		var line: PackedVector2Array = other.points
		if line[0]!=at and line[-1]!=at:
			continue
		var p := line[-1] if line[0]==at else line[0]
		var levels: Vector2 = other.get("levels",Vector2(-INF,-INF))
		var y := maxf(height.call(p),levels.y if line[0]==at else levels.x)
		connected = maxf(connected,levels.x if line[0]==at else levels.y)
		banks.append(Vector3(p.x,y,p.y))
		var weight := 1.0/maxf(1,p.distance_to(at))
		total += y*weight
		weights += weight
	if banks.size()>1:
		joint.height = maxf(height.call(at),connected if is_finite(connected) else total/weights)
	if banks.size()==3:
		# The two outgoing branches can overlap for metres. Fit a shared
		# plane through their three banks, rejecting near-collinear data.
		joint.plane = Plane(banks[0],banks[1],banks[2])
		joint.fork = absf(joint.plane.normal.y)>0.98
		if joint.fork:
			if is_finite(connected):
				joint.plane.d = joint.plane.normal.dot(Vector3(at.x,joint.height,at.y))
			else:
				joint.height = joint.level(at)
	return joint

# Close to an underpass, the terrain mesh must already descend to the
# lower road. Carry the last metres of the approach above that cutting.
static func _overlap(at: Vector2, away: Vector2, target: float, height: Callable) -> float:
	for d: float in [1.0,3.0,5.0,7.0,9.0]:
		if height.call(at+away*d)>=target-0.065*d-0.05:
			return d
	return 9.0

func add(road: Dictionary, roads: Array, height: Callable, size: float, surface: Color, pavement: Color) -> void:
	var line: PackedVector2Array = road.points
	var path: bool = road.kind in ["footway","cycleway","path","steps","bridleway"]
	var half := maxf(0.65,road.width*0.5)
	var outer := half+(0.16 if path else 1.15)
	var bounds := Rect2(0,0,size,size)
	var offsets := [-outer,-half,0.0,half,outer]
	var length := 0.0
	for i in line.size()-1:
		length += line[i].distance_to(line[i+1])
	if length<0.01:
		return
	var entry := _joint(line[0],roads,height)
	var exit := _joint(line[-1],roads,height)
	var levels: Vector2 = road.get("levels",Vector2(-INF,-INF))
	var start := maxf(maxf(entry.height,levels.x),height.call(line[0]))
	var end := maxf(maxf(exit.height,levels.y),height.call(line[-1]))
	var before := 1.0
	var after := 1.0
	if is_finite(levels.x) and not is_finite(entry.height):
		before = _overlap(line[0],line[1].direction_to(line[0]),start,height)
	if is_finite(levels.y) and not is_finite(exit.height):
		after = _overlap(line[-1],line[-2].direction_to(line[-1]),end,height)
	var shared := entry if entry.fork else exit
	var layout := Markings.layout(road)
	# Individual lanes on a deck need not be equally wide.
	for stripe in layout:
		stripe.side = stripe.lateral(road.get("profile",[]),0)
	var source_distance := float(road.get("offset",0.0))
	if shared.fork:
		layout.clear()
	if not layout.is_empty():
		if junctions.is_empty():
			junctions = Markings.junctions(roads)
		for p in line:
			if junctions.get(p,[]).size()>2:
				layout.clear()
				break
	var rise := minf(0.20,length*0.003) if is_finite(levels.x) else minf(4.6,length*0.018)
	var previous := PackedVector3Array()
	var travelled := 0.0
	var side := line[0].direction_to(line[1]).orthogonal()
	for i in line.size()-1:
		var a := line[i]
		var b := line[i+1]
		var distance := a.distance_to(b)
		var bays := maxi(2,ceili(distance/BAY))
		var next := a.direction_to(b).orthogonal()
		if i+2<line.size():
			var joint := (next+b.direction_to(line[i+2]).orthogonal()).normalized()
			if joint!=Vector2.ZERO:
				next = joint/maxf(0.82,joint.dot(next))
		# Extend the abutments into the bank. This also covers the
		# triangular gap where two bridge sections join at an angle.
		for j in range(-1 if i==0 else 1,bays+(2 if i==line.size()-2 else 1)):
			var t := clampf(float(j)/bays,0,1)
			var extra := -before if j<0 else (after if j>bays else 0.0)
			var at := a.lerp(b,t)+a.direction_to(b)*extra
			var normal := side.lerp(next,t)
			var s := travelled+distance*t
			var fraction := s/length
			var blend := smoothstep(0,0.4,minf(fraction,1-fraction))
			var level := lerpf(start,end,fraction)+blend*rise
			var row := PackedVector3Array()
			var bank: float = height.call(at)
			for offset: float in offsets:
				var p := at+normal*offset
				var ground: float = height.call(p)
				# Carry the road between banks instead of dipping into
				# the riverbed. Match the approach's camber at the ends.
				var camber := (ground-bank)*(1-blend)
				if is_finite(levels.x):
					camber = clampf(camber,-absf(offset)*0.035,absf(offset)*0.035)
				if is_finite(entry.height):
					camber *= smoothstep(0,0.2,fraction)
				if is_finite(exit.height):
					camber *= smoothstep(0,0.2,1-fraction)
				var y := maxf(ground,shared.level(p) if shared.fork else level+camber)+0.02
				if extra:
					var abutment := entry.height if extra<0 else exit.height
					y = maxf(ground,abutment)-0.03
				# Snap in binary fractions of a metre, shared across tile
				# origins. Adjacent owners must agree on every edge vertex.
				p = p.snapped(Vector2.ONE/512)
				row.append(Vector3(p.x,y,p.y))
			if not previous.is_empty() and bounds.grow(outer*1.3+maxf(BAY,after)).has_point(at):
				var mid := (previous[2]+row[2])*0.5
				var owner := bounds.has_point(Vector2(mid.x,mid.z).snapped(Vector2.ONE*0.001))
				for k in 4:
					var code := pavement.a8 if not shared.fork and (k==0 or k==3) else surface.a8
					index_face(previous[k],row[k],row[k+1],code,owner)
					index_face(previous[k],row[k+1],previous[k+1],code,owner)
				if owner:
					var rail := minf(s-distance/bays,length-s)>1.0
					_side(previous[0],row[0],road,roads,rail,not path)
					_side(previous[4],row[4],road,roads,rail,not path)
					if not layout.is_empty() and j>0 and not extra and distance>0:
						_paint(previous,row,half,source_distance+s-distance/bays,distance/bays,layout)
					if length>35 and int(s/22)>int((s-distance/bays)/22) and length-s>6:
						for k in [1,3]:
							fixtures.cylinder(row[k]+Vector3.DOWN*5,0.38,9.8,GIRDER,8)
			previous = row
		travelled += distance
		side = next

func attach(root: Node3D) -> void:
	if not grid.is_empty():
		root.set_meta("bridge_grid",grid)
	if deck.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	# Only the visual mesh includes the road shader's paint material.
	var ink := PackedColorArray()
	ink.resize(stripes.size())
	ink.fill(Color(10.0/255.0,0,0))
	arrays[Mesh.ARRAY_VERTEX] = deck+stripes
	arrays[Mesh.ARRAY_COLOR] = colors+ink
	var normals := PackedVector3Array()
	normals.resize(deck.size()+stripes.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var material := ShaderMaterial.new()
	material.shader = ShaderSource
	var surface := MeshInstance3D.new()
	surface.name = "Brücken"
	surface.mesh = mesh
	surface.material_override = material
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	root.add_child(surface)
	Circuit.collision(root,"Tarmac",deck,1)
	var trim := fixtures.node(root,"Geländer")
	var paint := StandardMaterial3D.new()
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	trim.material_override = paint
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	if not barriers.is_empty():
		Circuit.collision(root,"Brückengeländer",barriers,4)
