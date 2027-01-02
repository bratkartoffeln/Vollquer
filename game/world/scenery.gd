extends RefCounted
## One mesh and one set of building walls per loaded district. All coordinates
## are local to the district, including points beyond its edges.
const Bridges = preload("bridges.gd")
const Signs = preload("transport_signs.gd")
const Passages = preload("passages.gd")
const Model = preload("../classic/germany/model.gd")
const FRONTS := [Color("f4e7ca"),Color("e9cf9d"),Color("d4d7c0"),Color("d7aa8b"),
	Color("fff0d4"),Color("e3cb9c"),Color("cad3c3"),Color("e9c6af")]
const ROOFS := [Color("924b3b"),Color("824535"),Color("ac6244"),Color("695756"),Color("575e65")]
const LEAVES := [Color("687f43"),Color("818c45"),Color("476839"),Color("536f47")]
const SLATE := Color("465663")
const STONE := Color("ceb58b")
const SUN := Vector2(-0.80,-0.60)
enum { SOLID, PLASTER, TIMBER }

static var paint: ShaderMaterial

static func focus(pos: Vector3) -> void:
	if not paint:
		paint = ShaderMaterial.new()
		paint.shader = preload("scenery.gdshader")
	paint.set_shader_parameter("driver",pos)

static func attach(root: Node3D, prepared: Dictionary) -> void:
	var model: Model = prepared.model
	if not prepared.views.is_empty():
		root.set_meta("passages",prepared.views)
	if not model.points.is_empty():
		if not paint:
			focus(Vector3.ZERO)
		var scenery := model.node(root,"Stadt")
		scenery.material_override = paint
		scenery.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	if not prepared.walls.is_empty():
		var body := StaticBody3D.new()
		body.name = "Hauswände"
		body.collision_layer = 4
		body.collision_mask = 2
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(prepared.walls)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		body.add_child(collision)
		root.add_child(body)

# The merged road polygons include intersections, tapers and turn pockets.
# Exclude raised sidewalks (7) so existing roadside rows survive.
class TreeSites:
	const MARGIN := 0.5
	var faces := []
	var roads := []
	var interior: Rect2
	var grid: Dictionary

	func _init(data: Dictionary,size: float,bridge_grid: Dictionary) -> void:
		grid = bridge_grid
		interior = Rect2(0,0,size,size).grow(-MARGIN)
		for face: Dictionary in data.get("faces",[]):
			if face.code!=7 and face.points.size()>=3:
				faces.append([Passages._bounds(face.points).grow(MARGIN),face.points])
		for road: Dictionary in data.roads:
			if road.get("buried",false) or road.points.size()<2:
				continue
			var radius: float = road.get("clearance",road.width*0.5)
			var separate: bool = road.get("bridge",false) or road.kind in ["path","steps","footway","cycleway","bridleway"]
			roads.append([Passages._bounds(road.points).grow(radius+2.6),road,radius,separate])

	func clear(p: Vector2,generated: bool) -> bool:
		if not grid.is_empty() and Bridges.sample(grid,p,INF).x!=0:
			return false
		for face: Array in faces:
			if face[0].has_point(p) and (Geometry2D.is_point_in_polygon(p,face[1]) or
					Passages.distance_to_wall(p,face[1])<MARGIN):
				return false
		# Paths and bridges have no ground polygon. At tile edges use
		# overlapping road segments to see beyond the clipped faces.
		var check_all := generated or faces.is_empty() or not interior.has_point(p)
		for entry: Array in roads:
			if not (check_all or entry[3]) or not entry[0].has_point(p):
				continue
			var road: Dictionary = entry[1]
			var line: PackedVector2Array = road.points
			for i in line.size()-1:
				var a := line[i]
				var b := line[i+1]
				if a==b:
					continue
				var near := Geometry2D.get_closest_point_to_segment(p,a,b)
				var radius: float = entry[2]
				if not generated and not road.get("profile",[]).is_empty():
					var edges := Signs._edges(road,i,near)
					radius = edges.x if a.direction_to(b).orthogonal().dot(p-near)<0 else edges.y
				if p.distance_to(near)<radius+(2.6 if generated else MARGIN):
					return false
		return true

static func prepare(data: Dictionary, height: Callable, size: float, bridge_grid := {}) -> Dictionary:
	# The shared mesh builder only holds packed arrays until attach().
	var model := Model.new()
	var walls := PackedVector3Array()
	var passages := Passages.new(data.roads)
	for building: Dictionary in data.buildings:
		_building(model,walls,building,height,data.roads,passages)
	var sites := TreeSites.new(data,size,bridge_grid)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(data.trees)
	for point: Vector2 in data.trees:
		_tree(model,point,height,rng,sites.clear(point,false))
	for area: Dictionary in data.land:
		if area.kind not in ["wood","park"]:
			continue
		var polygon: PackedVector2Array = area.points
		if polygon.size()<3:
			continue
		var bounds := Rect2(polygon[0],Vector2.ZERO)
		for p in polygon:
			bounds = bounds.expand(p)
		bounds = bounds.intersection(Rect2(Vector2.ZERO,Vector2.ONE*size))
		var step := 10 if area.kind=="wood" else 19
		for x in range(int(bounds.position.x),int(bounds.end.x),step):
			for y in range(int(bounds.position.y),int(bounds.end.y),step):
				var point := Vector2(x,y)+Vector2(rng.randf(),rng.randf())*step
				if bounds.has_point(point) and Geometry2D.is_point_in_polygon(point,polygon) and _clear(point,data,sites):
					_tree(model,point,height,rng,true)
	return {"model":model,"walls":walls,"views":passages.views}

static func _clear(p: Vector2, data: Dictionary, sites: TreeSites) -> bool:
	for other: Vector2 in data.trees:
		if p.distance_squared_to(other)<25.0:
			return false
	for building: Dictionary in data.buildings:
		if Geometry2D.is_point_in_polygon(p,building.points):
			return false
	for rail: Dictionary in data.rails:
		if rail.tunnel:
			continue
		var track: PackedVector2Array = rail.points
		for i in track.size()-1:
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,track[i],track[i+1]))<7:
				return false
	return sites.clear(p,true)

static func _tree(model: Model,p: Vector2,height: Callable,rng: RandomNumberGenerator,visible: bool) -> void:
	# Consume the same two draws even for a rejected OSM point so that
	# neighbouring trees keep their original silhouettes and colours.
	var h := rng.randf_range(5.2,10.8)
	var tint: Color = LEAVES[rng.randi_range(0,LEAVES.size()-1)]
	if not visible:
		return
	var pos := Vector3(p.x,height.call(p),p.y)
	model.tile = Model.PAINT
	model.cylinder(pos+Vector3.UP*(h*.22-.2),.19,h*.44+.4,Color("71513b"),4)
	model.cylinder(pos+Vector3.UP*h*.54,h*.18,h*.37,tint.darkened(.17),5,h*.31)
	model.cylinder(pos+Vector3.UP*h*.86,h*.31,h*.27,tint,5,h*.13)

static func _building(model: Model,walls: PackedVector3Array,building: Dictionary,height: Callable,roads: Array,passages: Passages) -> void:
	var points: PackedVector2Array = building.points
	var kind: String = building.kind
	if points.size()<3 or kind in ["roof","bridge","carport","canopy"]:
		return
	var centre := Vector2.ZERO
	var axis := Vector2.ZERO
	var low := INF
	var high := -INF
	for i in points.size():
		var edge := points[i]-points[i-1]
		if edge.length_squared()>axis.length_squared():
			axis = edge
		centre += points[i]
		var y: float = height.call(points[i])
		low = minf(low,y)
		high = maxf(high,y)
	if axis.length_squared()<.01:
		return
	centre /= points.size()
	axis = axis.normalized()
	if building.has("deck"):
		low = building.deck
		high = low
	var across := axis if building.get("across",false) else axis.orthogonal()
	if building.has("bearing"):
		# OSM counts clockwise from north. Map south points along +Z.
		var angle := deg_to_rad(building.bearing)
		across = Vector2(sin(angle),-cos(angle))
	if kind in ["shelter","platform_canopy"]:
		_shelter(model,walls,building,low,high,across,roads)
		return
	var church := kind in ["church","cathedral","chapel"]
	var shed := kind in ["garage","garages","shed","hut","greenhouse"]
	var industrial := kind in ["industrial","warehouse","factory"]
	var seed_value := hash(points)
	var h: float = building.height
	if h<=0:
		h = 9+3*(seed_value%3)
		if shed or kind in ["allotment_house","bungalow"]:
			h = 3
		elif industrial or kind=="house":
			h = 7
		elif church:
			h = 27 if kind!="chapel" else 13
	var top := high+clampf(h,1.5,120)
	var wall: Color = STONE if church else FRONTS[seed_value%FRONTS.size()]
	var roof: Color = SLATE if church else ROOFS[seed_value%ROOFS.size()]
	var shape: String = building.roof
	var flat := shape=="flat" or (shape=="" and (industrial or shed or (h>23 and not church)))
	var rise := minf(h*.31,8.0 if church else 4.0)
	rise = 0.0 if flat else clampf(building.get("rise",rise),0.0,maxf(0,h-1.5))
	var base := low if building.has("deck") else low-2.0
	var eaves := top-rise
	var floors := maxf(1,roundf(building.get("levels",(eaves-high)/(6 if church else 3.2))))
	var style := TIMBER if seed_value%5==1 and not church else PLASTER
	if shed or industrial:
		style = SOLID
	var opening := passages.cut(points,height)
	if not opening.is_empty():
		_passage(model,walls,opening,points,base,high,wall,style)
		base = opening.level
		eaves = maxf(eaves,base+0.35)
		rise = maxf(0,top-eaves)
	for i in points.size():
		var a := Vector3(points[i-1].x,base,points[i-1].y)
		var b := Vector3(points[i].x,base,points[i].y)
		if a.distance_squared_to(b)>=.001:
			_panel(model,walls,a,b,high,eaves,wall,style,floors)
	_roof(model,points,across,wall,roof,eaves,rise,shape,building.has("bearing") or building.has("across"))
	if church and kind!="chapel" and Geometry2D.is_point_in_polygon(centre,points):
		var landmark: bool = kind=="cathedral" or "Severi" in building.name or "Dom " in building.name
		var tower := Vector3(centre.x,top,centre.y)
		_spire(model,tower,1.3 if landmark else 1.0)
		if landmark:
			for side in [-1,1]:
				_spire(model,tower+Vector3(axis.x,0,axis.y)*8.0*side,1.0)

static func _passage(model: Model,walls: PackedVector3Array,opening: Dictionary,
		outline: PackedVector2Array,base: float,high: float,wall: Color,style: int) -> void:
	var level: float = opening.level
	model.tile = Model.PAINT
	for solid: PackedVector2Array in opening.solids:
		for i in solid.size():
			var p := solid[i-1]
			var q := solid[i]
			if p.distance_to(q)<0.001:
				continue
			var a := Vector3(p.x,base,p.y)
			var b := Vector3(q.x,base,q.y)
			if Passages.distance_to_wall((p+q)*0.5,outline)<0.01:
				_panel(model,walls,a,b,high,level,wall,style,(level-high)/3.2)
			else:
				var c := Vector3(q.x,level,q.y)
				var d := Vector3(p.x,level,p.y)
				var foot := d-Vector3.UP*(Passages.CLEARANCE-0.65)
				var end := c-Vector3.UP*(Passages.CLEARANCE-0.65)
				var cornice := Vector3.UP*0.2
				model.quad(a,b,end,foot,wall.darkened(0.56))
				model.quad(foot,end,c-cornice,d-cornice,wall.darkened(0.32))
				model.quad(d-cornice,c-cornice,c,d,wall.darkened(0.46))
				model.beam(foot,end,0.07,wall.darkened(0.18))
				walls.append_array([a,b,c,a,c,d])
	for ceiling: PackedVector2Array in opening.ceilings:
		var triangles := Geometry2D.triangulate_polygon(ceiling)
		for j in range(0,triangles.size(),3):
			var p := ceiling[triangles[j]]
			var q := ceiling[triangles[j+1]]
			var r := ceiling[triangles[j+2]]
			var a := Vector3(p.x,level,p.y)
			var b := Vector3(q.x,level,q.y)
			var c := Vector3(r.x,level,r.y)
			model.tri(a,b,c,wall.darkened(0.55))
			walls.append_array([a,b,c])

	# Space the fixtures along the whole centreline, independent of how
	# many intermediate vertices the mapper added to the passage.
	for axis: Array in opening.axes:
		var line: PackedVector2Array = axis[0]
		var length := 0.0
		for i in range(1,line.size()):
			length += line[i-1].distance_to(line[i])
		var spacing := length/ceili(length/6)
		var next := spacing*0.5
		for i in range(1,line.size()):
			var run := line[i-1].distance_to(line[i])
			while next<run:
				var p := line[i-1].lerp(line[i],next/run)
				var at := Vector3(p.x,level-0.04,p.y)
				var basis := Basis(Vector3.UP,-line[i-1].direction_to(line[i]).angle())
				model.box(at,Vector3(0.85,0.09,0.34),Color("47423a"),basis)
				model.box(at-Vector3.UP*0.06,Vector3(0.73,0.04,0.23),Color("fff0bc"),basis)
				next += spacing
			next -= run

static func _shelter(model: Model,walls: PackedVector3Array,building: Dictionary,low: float,
		high: float,across: Vector2,roads: Array) -> void:
	var points: PackedVector2Array = building.points
	var top := high+clampf(building.height,2.0,4.5)
	var rise := 0.0 if building.roof in ["","flat"] else minf(building.get("rise",.45),top-high-1.95)
	var eaves := top-rise
	var canopy: bool = building.kind=="platform_canopy"
	var trim := Color("356475")
	var longest := 0.0
	for i in points.size():
		longest = maxf(longest,points[i].distance_to(points[i-1]))
	# Select the long side furthest from traffic as the windbreak.
	var far := -1.0
	var back := -1
	model.tile = Model.PAINT
	for i in points.size():
		var a := points[i-1]
		var b := points[i]
		var upper := Vector3(a.x,eaves,a.y)
		model.beam(upper,Vector3(b.x,eaves,b.y),.12,trim)
		var span := a.distance_to(b)
		var posts := maxi(1,ceili(span/8))
		for j in posts:
			var p := a.lerp(b,float(j)/posts)
			model.beam(Vector3(p.x,low-.04,p.y),Vector3(p.x,eaves,p.y),.09,trim)
		if canopy or span<longest*.8 or span<1.6:
			continue
		var mid := (a+b)*.5
		var near := INF
		for road: Dictionary in roads:
			if road.kind in ["footway","cycleway","path","steps"]:
				continue
			var line: PackedVector2Array = road.points
			for j in line.size()-1:
				near = minf(near,mid.distance_squared_to(Geometry2D.get_closest_point_to_segment(mid,line[j],line[j+1])))
		if near>far:
			back = i
			far = near
	if back>=0:
		var a := Vector3(points[back-1].x,low,points[back-1].y)
		var b := Vector3(points[back].x,low,points[back].y)
		var c := Vector3(b.x,eaves,b.z)
		var d := Vector3(a.x,eaves,a.z)
		model.quad(a.lerp(d,.1),b.lerp(c,.1),b.lerp(c,.83),a.lerp(d,.83),Color("8daeb9"))
		model.beam(a.lerp(d,.4),b.lerp(c,.4),.065,trim)
		walls.append_array([a,b,c,a,c,d])
	_roof(model,points,across,trim,Color("abc6cc"),eaves,rise,building.roof,true)

static func _panel(model: Model,walls: PackedVector3Array,a: Vector3,b: Vector3,high: float,
		eaves: float,wall: Color,style: int,floors: float) -> void:
	if a.y>=eaves:
		return
	var c := Vector3(b.x,eaves,b.z)
	var d := Vector3(a.x,eaves,a.z)
	var face := Vector2(b.x-a.x,b.z-a.z).normalized().orthogonal()
	var shade := .82+.18*face.dot(SUN)
	var bays := maxf(1,roundf(a.distance_to(b)/3.2))
	var foot := (high-a.y)/3.2
	model.panel(a,b,c,d,wall*shade,style,Vector2(bays,floors+foot),Vector2(0,-foot))
	walls.append_array([a,b,c,a,c,d])

# A roof is the lower envelope of inclined planes. Clip each footprint
# triangle separately so a ridge never spans the notch in an L-shaped lot.
static func _roof(model: Model,points: PackedVector2Array,across: Vector2,wall: Color,roof: Color,
		eaves: float,rise: float,shape: String,oriented: bool) -> void:
	var ring := PackedVector3Array()
	for p in points:
		ring.append(Vector3(p.x,eaves,p.y))
	model.tile = Model.ROOF
	# Keep a common four-corner gable cheap to stream unless oriented explicitly.
	if rise>0 and not oriented and shape in ["","gabled","pitched"] and ring.size()==4 \
			and Geometry2D.segment_intersects_segment(points[0],points[2],points[1],points[3])!=null:
		var first := 0 if ring[0].distance_squared_to(ring[1])<ring[1].distance_squared_to(ring[2]) else 1
		var a := ring[first]
		var b := ring[first+1]
		var c := ring[first+2]
		var d := ring[(first+3)%4]
		var u := (a+b)*.5+Vector3.UP*rise
		var v := (c+d)*.5+Vector3.UP*rise
		model.tri(a,b,u,wall)
		model.tri(c,d,v,wall.darkened(.2))
		model.quad(b,c,v,u,roof)
		model.quad(d,a,u,v,roof.darkened(.25))
		return
	var indices := Geometry2D.triangulate_polygon(points)
	if rise<=0.0:
		for i in range(0,indices.size(),3):
			model.tri(ring[indices[i]],ring[indices[i+1]],ring[indices[i+2]],roof)
		return
	var sides := _slopes(points,across,shape)
	for i in points.size():
		# Homogeneous coordinates allow one dot product per height.
		ring[i].y = 1.0
	for plane: Vector3 in sides:
		var shade := .88+.12*Vector2(plane.x,plane.z).normalized().dot(SUN)
		model.tile = Model.ROOF
		for i in range(0,indices.size(),3):
			var part := PackedVector3Array([ring[indices[i]],ring[indices[i+1]],ring[indices[i+2]]])
			part = _facet(part,sides,plane,eaves,rise,true)
			for j in range(2,part.size()):
				model.tri(part[0],part[j-1],part[j],roof*shade)
		# Close the vertical gables, including the high end of a mono-pitch.
		model.tile = Model.PAINT
		for i in ring.size():
			var edge := _facet(PackedVector3Array([ring[i-1],ring[i]]),sides,plane,eaves,rise,false)
			if edge.size()==2 and maxf(edge[0].y,edge[1].y)>eaves+.001:
				var a := Vector3(edge[0].x,eaves,edge[0].z)
				var b := Vector3(edge[1].x,eaves,edge[1].z)
				model.quad(a,b,edge[1],edge[0],wall)

static func _slopes(points: PackedVector2Array,across: Vector2,shape: String) -> PackedVector3Array:
	var sides := PackedVector3Array()
	var pointed := shape in ["pyramidal","cone","dome","onion"]
	var hip := pointed or shape in ["hipped","half-hipped","side_hipped","side_half-hipped","mansard"]
	for i in (2 if hip else 1):
		var direction := across if i==0 else across.orthogonal()
		var low := INF
		var high := -INF
		for p in points:
			low = minf(low,p.dot(direction))
			high = maxf(high,p.dot(direction))
		var span := maxf(.01,high-low)
		var left := Vector3(direction.x,-low,direction.y)/span
		var right := Vector3.UP-left
		if shape=="skillion":
			return PackedVector3Array([right])
		var run := .5 if i==0 or pointed else .22
		for side: Vector3 in [left/run,right/run]:
			if shape in ["mansard","gambrel"]:
				sides.append(side*2.5)
				sides.append(side*.4+Vector3.UP*.6)
			elif i==1 and shape in ["half-hipped","side_half-hipped"]:
				sides.append(side*.5+Vector3.UP*.5)
			else:
				sides.append(side)
	return sides

static func _facet(part: PackedVector3Array,sides: PackedVector3Array,plane: Vector3,
		eaves: float,rise: float,closed: bool) -> PackedVector3Array:
	for other in sides:
		if other==plane:
			continue
		var cut := plane-other
		var clipped := PackedVector3Array()
		var a := part[-1] if closed else part[0]
		var u := cut.dot(a)
		for b in part:
			var v := cut.dot(b)
			if (u<0 and v>0) or (u>0 and v<0):
				clipped.append(a.lerp(b,u/(u-v)))
			if v<=0:
				clipped.append(b)
			a = b
			u = v
		if clipped.size()<(3 if closed else 2):
			return PackedVector3Array()
		part = clipped
	for i in part.size():
		part[i].y = eaves+rise*clampf(plane.dot(part[i]),0,1)
	return part

static func _spire(model: Model,at: Vector3,scale: float) -> void:
	model.tile = Model.PAINT
	model.cylinder(at,3.2*scale,16*scale,STONE,8)
	model.cylinder(at+Vector3.UP*scale*7,3.6*scale,1*scale,STONE.darkened(.3),8)
	model.cylinder(at+Vector3.UP*scale*16,3.8*scale,17*scale,SLATE,8,0.0)
	model.cylinder(at+Vector3.UP*scale*25,.2,2,Color("dfb44c"),4)
