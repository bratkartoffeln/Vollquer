extends RefCounted
## One mesh and one set of building walls per loaded district. All coordinates
## are local to the district, including points beyond its edges.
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

static func prepare(data: Dictionary, height: Callable, size: float) -> Dictionary:
	# The shared mesh builder only holds packed arrays until attach().
	var model := Model.new()
	var walls := PackedVector3Array()
	for building: Dictionary in data.buildings:
		_building(model,walls,building,height,data.roads)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(data.trees)
	for point: Vector2 in data.trees:
		_tree(model,point,height,rng)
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
				if bounds.has_point(point) and Geometry2D.is_point_in_polygon(point,polygon) and _clear(point,data):
					_tree(model,point,height,rng)
	return {"model":model,"walls":walls}

static func _clear(p: Vector2, data: Dictionary) -> bool:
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
	for road: Dictionary in data.roads:
		var margin: float = road.clearance+2.6
		var line: PackedVector2Array = road.points
		for i in line.size()-1:
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1]))<margin*margin:
				return false
	return true

static func _tree(model: Model,p: Vector2,height: Callable,rng: RandomNumberGenerator) -> void:
	var pos := Vector3(p.x,height.call(p),p.y)
	var h := rng.randf_range(5.2,10.8)
	var tint: Color = LEAVES[rng.randi_range(0,LEAVES.size()-1)]
	model.tile = Model.PAINT
	model.cylinder(pos+Vector3.UP*(h*.22-.2),.19,h*.44+.4,Color("71513b"),4)
	model.cylinder(pos+Vector3.UP*h*.54,h*.18,h*.37,tint.darkened(.17),5,h*.31)
	model.cylinder(pos+Vector3.UP*h*.86,h*.31,h*.27,tint,5,h*.13)

static func _building(model: Model,walls: PackedVector3Array,building: Dictionary,height: Callable,roads: Array) -> void:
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
	if axis.length_squared()<.25:
		return
	centre /= points.size()
	axis = axis.normalized()
	var church := kind in ["church","cathedral","chapel"]
	var shed := kind in ["garage","garages","shed","hut"]
	var industrial := kind in ["industrial","warehouse","factory"]
	var seed_value := hash(points)
	var h: float = building.height
	if h<=0:
		h = 9+3*(seed_value%3)
		if shed:
			h = 3
		elif industrial or kind=="house":
			h = 7
		elif church:
			h = 27 if kind!="chapel" else 13
	var top := high+clampf(h,1.5,120)
	var wall: Color = STONE if church else FRONTS[seed_value%FRONTS.size()]
	var roof: Color = SLATE if church else ROOFS[seed_value%ROOFS.size()]
	var shape: String = building.roof
	var flat := shape=="flat" or industrial or shed or (shape=="" and h>23 and not church)
	var rise := 0.0 if flat else minf(h*.31,8.0 if church else 4.0)
	var base := low-2.0
	var eaves := top-rise
	var floors := maxf(1,roundf((eaves-high)/(6 if church else 3.2)))
	var style := TIMBER if seed_value%5==1 and not church else PLASTER
	if shed or industrial:
		style = SOLID
	# The Krämerbrücke passes under the Ägidienkirche. Cut only where both
	# ends of the mapped passage are actual vertices of the same church.
	var portals := {}
	if church:
		for road: Dictionary in roads:
			var line: PackedVector2Array = road.points
			if road.tunnel and line.size()==2 and points.has(line[0]) and points.has(line[1]):
				for p in line:
					portals[p] = road.width*.5+.1
	for i in points.size():
		var a := Vector3(points[i-1].x,base,points[i-1].y)
		var b := Vector3(points[i].x,base,points[i].y)
		if a.distance_squared_to(b)<.001:
			continue
		if portals.has(points[i-1]) or portals.has(points[i]):
			var first := portals.has(points[i-1])
			var radius: float = portals[points[i-1] if first else points[i]]
			# Preserve the pier when the next wall node is further away.
			if a.distance_to(b)>radius+.05:
				var cut := (a if first else b).move_toward(b if first else a,radius)
				_panel(model,walls,cut if first else a,b if first else cut,high,eaves,wall,style,floors)
				if first:
					b = cut
				else:
					a = cut
			a.y = high+4.5
			b.y = a.y
		_panel(model,walls,a,b,high,eaves,wall,style,floors)
	_roof(model,points,axis.orthogonal(),wall,roof,eaves,rise,shape)
	if church and kind!="chapel" and Geometry2D.is_point_in_polygon(centre,points):
		var landmark: bool = kind=="cathedral" or "Severi" in building.name or "Dom " in building.name
		var tower := Vector3(centre.x,top,centre.y)
		_spire(model,tower,1.3 if landmark else 1.0)
		if landmark:
			for side in [-1,1]:
				_spire(model,tower+Vector3(axis.x,0,axis.y)*8.0*side,1.0)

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

static func _roof(model: Model,points: PackedVector2Array,across: Vector2,wall: Color,roof: Color,
		eaves: float,rise: float,shape: String) -> void:
	# A four-sided parcel supports a complete ridge. For irregular old-town
	# footprints follow the concave outline rather than covering courtyards.
	var ring := PackedVector3Array()
	for p in points:
		ring.append(Vector3(p.x,eaves,p.y))
	model.tile = Model.ROOF
	if rise>0 and ring.size()==4 and Geometry2D.segment_intersects_segment(points[0],points[2],points[1],points[3])!=null:
		var first := 0 if ring[0].distance_squared_to(ring[1])<ring[1].distance_squared_to(ring[2]) else 1
		var a := ring[first]
		var b := ring[first+1]
		var c := ring[first+2]
		var d := ring[(first+3)%4]
		var u := (a+b)*.5+Vector3.UP*rise
		var v := (c+d)*.5+Vector3.UP*rise
		var hip := .5 if shape=="pyramidal" else (.18 if shape in ["hipped","half-hipped"] else 0.0)
		var left := u.lerp(v,hip)
		var right := v.lerp(u,hip)
		model.tri(a,b,left,roof if hip>0 else wall)
		model.tri(c,d,right,roof if hip>0 else wall.darkened(.2))
		model.quad(b,c,right,left,roof)
		model.quad(d,a,left,right,roof.darkened(.25))
		return
	var indices := Geometry2D.triangulate_polygon(points)
	if rise<=0.0:
		for i in range(0,indices.size(),3):
			model.tri(ring[indices[i]],ring[indices[i+1]],ring[indices[i+2]],roof)
		return
	# Run the ridge parallel to the longest wall. Split the triangles along
	# that line, keeping the roof inside even an L-shaped or stepped lot.
	var offsets := PackedFloat32Array()
	var low := INF
	var high := -INF
	for p in points:
		var offset := p.dot(across)
		offsets.append(offset)
		low = minf(low,offset)
		high = maxf(high,offset)
	for i in points.size():
		offsets[i] -= (high+low)*.5
		ring[i].y += rise*(1.0-absf(offsets[i])/maxf(.01,(high-low)*.5))
	model.tile = Model.PAINT
	for i in ring.size():
		var a := ring[i-1]
		var b := ring[i]
		if maxf(a.y,b.y)>eaves+.001:
			model.quad(Vector3(a.x,eaves,a.z),Vector3(b.x,eaves,b.z),b,a,wall)
		if offsets[i-1]*offsets[i]<0.0:
			model.tri(a,b,_crest(a,b,offsets[i-1],offsets[i],eaves+rise),wall)
	model.tile = Model.ROOF
	for i in range(0,indices.size(),3):
		var a := indices[i]
		var b := indices[i+1]
		var c := indices[i+2]
		if (offsets[a]<0)==(offsets[b]<0) and (offsets[b]<0)==(offsets[c]<0):
			model.tri(ring[a],ring[b],ring[c],roof if offsets[a]<0 else roof.darkened(.25))
			continue
		if (offsets[a]<0)==(offsets[b]<0):
			a = indices[i+2]
			c = indices[i]
		elif (offsets[a]<0)==(offsets[c]<0):
			a = indices[i+1]
			b = indices[i]
		var u := _crest(ring[a],ring[b],offsets[a],offsets[b],eaves+rise)
		var v := _crest(ring[a],ring[c],offsets[a],offsets[c],eaves+rise)
		model.tri(ring[a],u,v,roof if offsets[a]<0 else roof.darkened(.25))
		model.quad(ring[b],ring[c],v,u,roof if offsets[a]>=0 else roof.darkened(.25))

static func _crest(a: Vector3,b: Vector3,p: float,q: float,top: float) -> Vector3:
	var ridge := a.lerp(b,p/(p-q))
	ridge.y = top
	return ridge

static func _spire(model: Model,at: Vector3,scale: float) -> void:
	model.tile = Model.PAINT
	model.cylinder(at,3.2*scale,16*scale,STONE,8)
	model.cylinder(at+Vector3.UP*scale*7,3.6*scale,1*scale,STONE.darkened(.3),8)
	model.cylinder(at+Vector3.UP*scale*16,3.8*scale,17*scale,SLATE,8,0.0)
	model.cylinder(at+Vector3.UP*scale*25,.2,2,Color("dfb44c"),4)
