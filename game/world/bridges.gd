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
		# A road beneath the deck never interrupts its parapet. Only
		# remove a section where another road actually joins the span.
		if not other.bridge and not (road.points.has(line[0]) or road.points.has(line[-1])
				or line.has(road.points[0]) or line.has(road.points[-1])):
			continue
		if road.kind=="motorway" and other.kind=="motorway" and road.oneway and other.oneway:
			var axis: Vector2 = road.points[0].direction_to(road.points[-1])*road.oneway
			if axis.dot(line[0].direction_to(line[-1])*other.oneway)< -0.9:
				continue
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

# Include the entire footing and a safety margin. Faces capture junction
# corners, while overlapping ways also cover the far side of a tile cut.
static func clear_faces(p: Vector2, radius: float, faces: Array) -> bool:
	for face: Dictionary in faces:
		var ring: PackedVector2Array = face.points
		if Geometry2D.is_point_in_polygon(p,ring):
			return false
		for i in ring.size():
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,ring[i-1],ring[i]))<=radius*radius:
				return false
	return true

# Game clearance from the centreline, including the space beside the
# outer rail. Test every branch at switches, also beyond the tile edge.
const TRACK_OVERLAP := 4.0
const RAIL_MARGIN := 1.65
const MAX_TRACK_RADIUS := 1.435*0.5+RAIL_MARGIN

static func track_radius(track: Dictionary) -> float:
	return track.gauge*0.5+(1.25 if track.get("kind")=="tram" else RAIL_MARGIN)

static func clear_tracks(p: Vector2, tracks: Array, extra: float, structure := 0,
		deck_rise := INF) -> bool:
	for track: Dictionary in tracks:
		if track.get("tunnel",false) and not track.get("shared",false):
			continue
		if structure and track.get("structure",0)==structure:
			continue
		var limit := track_radius(track)+extra
		var line: PackedVector2Array = track.points
		for i in line.size()-1:
			var near := Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1])
			if p.distance_squared_to(near)>limit*limit:
				continue
			# A railway bridge must clear lower tracks, including the low
			# end of a ramp, while still supporting its own raised track.
			if is_finite(deck_rise) and track.has("rise"):
				var t := line[i].distance_to(near)/maxf(0.001,line[i].distance_to(line[i+1]))
				var rise := lerpf(track.rise[i],track.rise[i+1],t)*0.01
				if rise>0 and rise>=deck_rise-0.85:
					continue
			return false
	return true

static func _pier_clear(top: Vector3, radius: float, roads: Array, data: Dictionary,
		owner: Dictionary, structure := 0, bounds := Rect2()) -> bool:
	var p := Vector2(top.x,top.z)
	var margin := radius+0.5
	# Ways overlap tiles by four metres. The owner is chosen by the
	# midpoint of a pair, so an outer leg can leave the known area.
	if bounds.has_area() and not bounds.grow(TRACK_OVERLAP-MAX_TRACK_RADIUS-margin).has_point(p):
		return false
	if not clear_faces(p,margin,data.get("faces",[])):
		return false
	if not clear_tracks(p,data.get("rails",[]),margin,structure):
		return false
	for way: Dictionary in roads:
		if is_same(way,owner) or (structure and way.get("structure",0)==structure) or way.get("buried",false):
			continue
		var limit: float = way.get("clearance",way.width*0.5)+margin
		var line: PackedVector2Array = way.points
		for i in line.size()-1:
			var near := Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1])
			if p.distance_squared_to(near)<=limit*limit:
				return false
	return true

func _supports(structure: Dictionary, data: Dictionary, bounds: Rect2, height: Callable) -> void:
	var beams: PackedVector3Array = structure.girders
	for i in range(2,beams.size()):
		var first := beams[i-2]+Vector3.DOWN
		var second := beams[i]+Vector3.DOWN
		var center := (first+second)*0.5
		if bounds.has_point(Vector2(center.x,center.z)):
			fixtures.beam(first,second,1.2,GIRDER)
	var points: PackedVector3Array = structure.supports
	for i in range(0,points.size(),2):
		var a := points[i]+Vector3.DOWN*2.35
		var b := points[i+1]+Vector3.DOWN*2.35
		var mid := (a+b)*0.5
		if not bounds.has_point(Vector2(mid.x,mid.z)):
			continue
		var legs := []
		for top: Vector3 in [a,b]:
			var p := Vector2(top.x,top.z)
			var depth: float = top.y-height.call(p)
			if depth<1:
				continue
			if _pier_clear(top,1.05,data.roads,data,{},structure.id,bounds):
				legs.append([top,depth+1])
		if legs.size()==2:
			fixtures.beam(a,b,1.8,GIRDER)
			for leg: Array in legs:
				fixtures.cylinder(leg[0]+Vector3.DOWN*leg[1]*0.5,1.05,leg[1],GIRDER,12)

# Project short markings on the common plate after indexing its triangles.
func _viaduct_paint(lines: Array, bounds: Rect2) -> void:
	var patches: Array[PackedVector2Array] = []
	for line: Array in lines:
		var stripe := Markings.Stripe.new(0,line[0],true,0)
		Markings._stripe(patches,{"points":line[1]}, {},bounds,stripe)
	for patch in patches:
		if not bounds.has_point(((patch[0]+patch[2])*0.5).snapped(Vector2.ONE*0.001)):
			continue
		var vertices := PackedVector3Array()
		for p in patch:
			var hit := sample(grid,p,INF)
			if hit.x!=1:
				break
			vertices.append(Vector3(p.x,hit.y,p.y)+PAINT_LIFT)
		if vertices.size()==4:
			stripes.append_array([vertices[0],vertices[2],vertices[1],vertices[0],vertices[3],vertices[2]])

# One mesh for the entire outline. A neighbouring cell indexes the same
# faces for tyre probes, but only the owner creates their Jolt collision.
func add_decks(data: Dictionary, size: float, height := Callable()) -> void:
	var bounds := Rect2(Vector2.ZERO,Vector2.ONE*size)
	for structure: Dictionary in data.decks:
		if junctions.is_empty():
			junctions = Markings.junctions(data.roads)
		var paint: Array[PackedVector2Array] = []
		for road: Dictionary in data.roads:
			if road.structure==structure.id and not structure.has("supports"):
				Markings.paint_road(paint,road,junctions,bounds.grow(5))
		var regions: Array[Rect2] = []
		for patch in paint:
			regions.append(Rect2(patch[0],Vector2.ZERO).expand(patch[1]).expand(patch[2]).expand(patch[3]))
		if structure.has("supports") and height.is_valid():
			_supports(structure,data,bounds,height)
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
		if structure.has("lines"):
			_viaduct_paint(structure.lines,bounds)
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
		u0: float, u1: float, v: Vector2, w: Vector2) -> void:
	var lower := PackedVector3Array()
	var upper := PackedVector3Array()
	var prev := Vector2(u0,v.y)
	for p: Vector2 in [Vector2(u0,v.x),Vector2(u1,w.x),Vector2(u1,w.y),Vector2(u0,v.y)]:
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

static func _band(offset: float, half: float, k: int) -> Vector2:
	return ((Vector2.ONE*offset+Vector2(-1,1)*Markings.HALF_PAINT)/half+Vector2.ONE*(2-k)).clampf(0,1)

func _paint(previous: PackedVector3Array, row: PackedVector3Array, widths: Vector2,
		from: PackedFloat32Array, to: PackedFloat32Array,
		start: float, length: float, layout: Array[Markings.Stripe]) -> void:
	for i in layout.size():
		var stripe := layout[i]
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
			var left := _band(from[i],widths.x,k)
			var right := _band(to[i],widths.y,k)
			if left.x<left.y or right.x<right.y:
				_patch(previous[k],row[k],row[k+1],previous[k+1],u0,u1,left.lerp(right,u0),left.lerp(right,u1))

# Some bridges fork or change road classification above the river. Use
# the far banks of all joining spans for one common junction elevation.
class Joint:
	var height := -INF
	var fork := false
	var split := false
	var shift := Vector2.ZERO
	var separation := Vector2.ZERO
	var inner := 0
	var normal := Vector2.ZERO
	var half := 0.0
	var target := PackedFloat32Array()
	var plane: Plane

	func level(p: Vector2) -> float:
		var n := plane.normal
		return (plane.d-n.x*p.x-n.z*p.y)/n.y

# Two spans meeting at a bend share exactly one cross-section. The slab
# uses the wider carriageway. The markings follow the narrower approach.
static func _join_spans(joint: Joint, road: Dictionary, other: Dictionary, at: Vector2,
		layout: Array[Markings.Stripe]) -> void:
	if road.get("structure",0) or other.get("structure",0):
		return
	var line: PackedVector2Array = road.points
	var far: PackedVector2Array = other.points
	var dir := line[0].direction_to(line[1]) if at==line[0] else line[-2].direction_to(line[-1])
	var onward := at.direction_to(far[1] if far[0]==at else far[-2])
	if at==line[0]:
		onward = -onward
	if dir.dot(onward)<0.75 or road.kind!=other.kind:
		return
	var tangent := (dir+onward).normalized()
	joint.normal = tangent.orthogonal()/tangent.dot(dir)
	joint.half = maxf(road.width,other.width)*0.5
	if road.width<=other.width:
		return
	var count: int = road.forward+road.backward+road.both
	var retained: int = other.forward+other.backward+other.both
	var half: float = other.width*0.5
	for stripe in layout:
		var offset: float = stripe.side*other.width/road.width
		if not stripe.interior:
			offset = signf(stripe.side)*(half-0.26)
		elif road.oneway and other.oneway and count==retained+1 and retained>0:
			# Collapse the extra lane on the driver's right at the seam.
			var slot := stripe.slot-1 if road.oneway>0 else stripe.slot
			offset = clampf(slot*other.width/retained-half,-half,half)
		joint.target.append(offset)

# The OSM axis of a motorway with a third lane often remains on the
# original two lanes. Reserve the median for the opposing carriageway.
# Only move the added width, and only where the two decks would overlap.
static func _median(at: Vector2, normal: Vector2, half: float, road: Dictionary, roads: Array) -> Vector2:
	if road.kind!="motorway" or not road.oneway or half<=3.5:
		return Vector2.ZERO
	var left: Vector2 = normal.normalized()*road.oneway
	var gap := 2*(half+1.7)
	for other: Dictionary in roads:
		if not other.bridge or other.kind!="motorway" or not other.oneway or other.get("name","")!=road.get("name",""):
			continue
		var line: PackedVector2Array = other.points
		for i in line.size()-1:
			var dir: Vector2 = line[i].direction_to(line[i+1])*other.oneway
			if dir.orthogonal().dot(left)> -0.94:
				continue
			var delta := Geometry2D.get_closest_point_to_segment(at,line[i],line[i+1])-at
			if delta.dot(left)>delta.length()*0.95:
				gap = minf(gap,delta.length())
	return -normal*road.oneway*minf(half-3.5,half+1.7-gap*0.5)

# One common cut through a motorway fork. The through carriageway and
# the slip road each inherit their portion of the wide end, even when
# the three OSM ways are stored in different directions.
static func _fork_cut(joint: Joint, road: Dictionary, arms: Array, at: Vector2, roads: Array) -> void:
	var main := []
	var link := {}
	for arm: Dictionary in arms:
		if not arm.oneway or arm.get("structure",0):
			return
		if arm.kind in ["motorway","trunk"]:
			main.append(arm)
		elif arm.kind in ["motorway_link","trunk_link"]:
			link = arm
	if main.size()!=2 or link.is_empty() or main[0].kind!=main[1].kind:
		return
	var wide: Dictionary = main[0] if main[0].width>main[1].width else main[1]
	var narrow: Dictionary = main[1] if is_same(wide,main[0]) else main[0]
	var lanes: int = wide.forward+wide.backward
	if link.forward+link.backward!=1 or lanes!=narrow.forward+narrow.backward+1:
		return
	var dirs: Array[Vector2] = []
	var flows := []
	for arm: Dictionary in [wide,narrow,link]:
		var points: PackedVector2Array = arm.points
		var first := points[0]==at
		dirs.append(at.direction_to(points[1] if first else points[-2]))
		flows.append(arm.oneway if first else -arm.oneway)
	if flows[0]==flows[1] or flows[1]!=flows[2] or dirs[0].dot(dirs[1])> -0.94 or dirs[1].dot(dirs[2])<0.7:
		return
	var tangent := (dirs[1]-dirs[0]).normalized()
	var left := tangent.orthogonal()
	var angle := dirs[2].dot(dirs[1].orthogonal())
	var side := signf(angle)
	if absf(angle)<0.025:
		return
	var exits := not is_same(road,wide)
	var along := tangent if exits else -tangent
	joint.normal = along.orthogonal()*(1 if road.points[0]==at else -1)
	joint.half = wide.width*0.5
	joint.split = true
	joint.shift = _median(at,left*(-flows[0]),joint.half,wide,roads)
	if exits:
		var lane: float = wide.width/lanes
		var branch := is_same(road,link)
		joint.half = lane*0.5 if branch else (wide.width-lane)*0.5
		joint.shift += left*side*((wide.width-lane)*0.5 if branch else -lane*0.5)
		# The mapped ramp starts on the axis. Keep the two inner
		# edges together until their original axes have diverged.
		if branch:
			joint.separation = left*side*minf(1.6,maxf(0,(narrow.width+link.width)*0.5-18*absf(angle)))
		joint.inner = int(side*(-1 if branch else 1)*(1 if road.points[0]==at else -1))

static func _joint(at: Vector2, road: Dictionary, roads: Array, height: Callable,
		layout: Array[Markings.Stripe]) -> Joint:
	var joint := Joint.new()
	var banks := PackedVector3Array()
	var total := 0.0
	var weights := 0.0
	var connected := -INF
	var neighbour := {}
	var arms := []
	for other: Dictionary in roads:
		if not other.bridge:
			continue
		var line: PackedVector2Array = other.points
		if line[0]!=at and line[-1]!=at:
			continue
		arms.append(other)
		if not is_same(road,other):
			neighbour = other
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
	if banks.size()==2 and not neighbour.is_empty():
		_join_spans(joint,road,neighbour,at,layout)
	if banks.size()==3:
		# The two outgoing branches can overlap for metres. Fit a shared
		# plane through their three banks, rejecting near-collinear data.
		joint.plane = Plane(banks[0],banks[1],banks[2])
		joint.fork = absf(joint.plane.normal.y)>0.98
		if joint.fork:
			_fork_cut(joint,road,arms,at,roads)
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

func add(road: Dictionary, roads: Array, height: Callable, size: float, surface: Color, pavement: Color,
		data := {}) -> void:
	var line: PackedVector2Array = road.points
	var path: bool = road.kind in ["footway","cycleway","path","steps","bridleway"]
	var half := maxf(0.65,road.width*0.5)
	var shoulder := 0.16 if path else (1.55 if road.kind in ["motorway","trunk"] else 1.35)
	var bounds := Rect2(0,0,size,size)
	var length := 0.0
	for i in line.size()-1:
		length += line[i].distance_to(line[i+1])
	if length<0.01:
		return
	var layout := Markings.layout(road)
	for stripe in layout:
		stripe.side = stripe.lateral(road.get("profile",[]),0)
	var entry := _joint(line[0],road,roads,height,layout)
	var exit := _joint(line[-1],road,roads,height,layout)
	var joined_start := entry.normal!=Vector2.ZERO
	var joined_end := exit.normal!=Vector2.ZERO
	var reach := minf(35.0,length*0.5)
	var levels: Vector2 = road.get("levels",Vector2(-INF,-INF))
	var start := maxf(maxf(entry.height,levels.x),height.call(line[0]))
	var end := maxf(maxf(exit.height,levels.y),height.call(line[-1]))
	var before := 1.0
	var after := 1.0
	if is_finite(levels.x) and not is_finite(entry.height):
		before = _overlap(line[0],line[1].direction_to(line[0]),start,height)
	if is_finite(levels.y) and not is_finite(exit.height):
		after = _overlap(line[-1],line[-2].direction_to(line[-1]),end,height)
	var source_distance := float(road.get("offset",0.0))
	if (entry.fork and not entry.split) or (exit.fork and not exit.split):
		layout.clear()
	if not layout.is_empty():
		if junctions.is_empty():
			junctions = Markings.junctions(roads)
		for p in line:
			if (entry.split and p==line[0]) or (exit.split and p==line[-1]):
				continue
			if junctions.get(p,[]).size()>2:
				layout.clear()
				break
	var rise := minf(0.20,length*0.003) if is_finite(levels.x) else minf(4.6,length*0.018)
	var previous := PackedVector3Array()
	var travelled := 0.0
	var side := entry.normal if joined_start else line[0].direction_to(line[1]).orthogonal()
	var previous_half := half
	var previous_paint := PackedFloat32Array()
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
		elif joined_end:
			next = exit.normal
		# Only real banks need extensions. At internal joints a second
		# overlapping end would dip to terrain and leave a visible seam.
		var first := (0 if joined_start else -1) if i==0 else 1
		var last := bays+1 if i==line.size()-2 and not joined_end else bays
		for j in range(first,last+1):
			var t := clampf(float(j)/bays,0,1)
			var extra := -before if j<0 else (after if j>bays else 0.0)
			var at := a.lerp(b,t)+a.direction_to(b)*extra
			var normal := side.lerp(next,t)
			var s := travelled+distance*t
			var head := 1-smoothstep(0,reach,s)
			var tail := 1-smoothstep(0,reach,length-s)
			var inward := s<=length*0.5
			var shared := entry if inward else exit
			# Preserve the original plane on a non-motorway fork.
			if entry.fork and not entry.split:
				shared = entry
			elif exit.fork and not exit.split:
				shared = exit
			var weight := head if inward else tail
			var span := s if inward else length-s
			var paved := half+maxf(0,entry.half-half)*head+maxf(0,exit.half-half)*tail
			if shared.split:
				paved = lerpf(half,shared.half,weight)
			at += _median(at,normal,paved,road,roads)
			var outer := paved+lerpf(shoulder,1.55,weight) if shared.split else paved+shoulder
			var edge_a := outer
			var edge_b := outer
			if shared.split:
				var origin := line[0] if inward else line[-1]
				var away := shared.normal.orthogonal()*(-1 if inward else 1)
				at = at.lerp(origin+shared.shift+away*span,weight)
				at += shared.separation*(4*weight*(1-weight))
				normal = normal.lerp(shared.normal,weight)
				# Keep a small asphalt overlap beneath the divider.
				if shared.inner<0:
					edge_a = paved+lerpf(shoulder,0.12,weight)
				elif shared.inner>0:
					edge_b = paved+lerpf(shoulder,0.12,weight)
			var paint := PackedFloat32Array()
			for n in layout.size():
				var lateral := layout[n].side
				if shared.split:
					lateral = lateral*paved/half if layout[n].interior else signf(lateral)*(paved-0.26)
				if not entry.target.is_empty():
					lateral = lerpf(lateral,entry.target[n],head)
				if not exit.target.is_empty():
					lateral = lerpf(lateral,exit.target[n],tail)
				paint.append(lateral)
			var fraction := s/length
			var blend := smoothstep(0,0.4,minf(fraction,1-fraction))
			var level := lerpf(start,end,fraction)+blend*rise
			var row := PackedVector3Array()
			var bank: float = height.call(at)
			for offset: float in [-edge_a,-paved,0.0,paved,edge_b]:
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
				var surface_y := level+camber
				if shared.fork:
					var influence := weight if shared.split else 1.0
					surface_y = lerpf(surface_y,shared.level(p),influence)
				var y := maxf(ground,surface_y)+0.02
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
					var border := k==0 or k==3
					var inner := (k==0 and shared.inner<0) or (k==3 and shared.inner>0)
					var sidewalk := not shared.fork or (shared.split and (not inner or span>=minf(20,reach)))
					var code := pavement.a8 if sidewalk and border else surface.a8
					index_face(previous[k],row[k],row[k+1],code,owner)
					index_face(previous[k],row[k+1],previous[k+1],code,owner)
				if owner:
					var rail := not extra and (joined_start or s-distance/bays>1.0) and (joined_end or length-s>1.0)
					var split_gap := shared.split and span<minf(20,reach)
					_side(previous[0],row[0],road,roads,rail and not (split_gap and shared.inner<0),not path)
					_side(previous[4],row[4],road,roads,rail and not (split_gap and shared.inner>0),not path)
					if not layout.is_empty() and j>0 and not extra and distance>0:
						_paint(previous,row,Vector2(previous_half,paved),previous_paint,paint,
								source_distance+s-distance/bays,distance/bays,layout)
					if length>35 and int(s/22)>int((s-distance/bays)/22) and length-s>6 and (
							_pier_clear(row[1],0.38,roads,data,road,0,bounds) and
							_pier_clear(row[3],0.38,roads,data,road,0,bounds)):
						for k in [1,3]:
							fixtures.cylinder(row[k]+Vector3.DOWN*5,0.38,9.8,GIRDER,8)
			previous = row
			previous_paint = paint
			previous_half = paved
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

# Continue the slab grade into the embankment, fading to the ordinary
# roadbed beyond the abutment. Keep lower crossings beneath the span.
func fit_banks(data: Dictionary, heights: PackedFloat32Array, step: float, steps: int) -> void:
	var banks := []
	for structure: Dictionary in data.decks:
		banks.append_array(structure.get("banks",[]))
	if banks.is_empty():
		return
	for z in range(-1,steps+2):
		for x in range(-1,steps+2):
			var k := (z+1)*(steps+3)+x+1
			var point := Vector2(x,z)*step
			var best := 0.0
			var target := heights[k]
			for bank: Array in banks:
				var delta: Vector2 = point-bank[0]
				var axis: Vector2 = bank[1]
				var s := delta.dot(axis)
				var lateral := absf(delta.cross(axis))
				var weight := smoothstep(-12,-3,s)*(1-smoothstep(7,48,s))
				weight *= 1-smoothstep(bank[4],bank[4]+9,lateral)
				if weight>best:
					best = weight
					target = bank[2]+s*bank[3]-0.03
			heights[k] = lerpf(heights[k],target,best)
			var hit := sample(grid,point,INF)
			if hit.x:
				heights[k] = minf(heights[k],hit.y-0.03)
