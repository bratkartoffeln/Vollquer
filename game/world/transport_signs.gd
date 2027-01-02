extends RefCounted
## One unlit mesh per cell. All poles are visual and have no collision.
const Bridges = preload("bridges.gd")
const Model = preload("../classic/germany/model.gd")
const STEEL := Color("77878c")
const DARK := Color("23343c")
const PAPER := Color("fffbed")
const GREEN := Color("05643b")
const YELLOW := Color("ffdc38")
const TRAM := Color("cd3657")
const TRAIN := Color("1558b3")
const LENSES := [Color("ff4141"),Color("ffb632"),Color("2aed8a")]

static func _rect(model: Model, x: float, y: float, z: float, w: float, h: float, ink: Color) -> void:
	var c := Vector3(x,y,z)
	var a := Vector3.RIGHT*w*0.5
	var b := Vector3.UP*h*0.5
	model.quad(c-a-b,c+a-b,c+a+b,c-a+b,ink)

static func _disc(model: Model, c: Vector3, radius: float, ink: Color, sides := 12) -> void:
	var a := c+Vector3.RIGHT*radius
	for i in range(1,sides+1):
		var angle := TAU*i/sides
		var b := c+Vector3(cos(angle),sin(angle),0)*radius
		model.tri(c,a,b,ink)
		a = b

static func _light(model: Model) -> void:
	model.box(Vector3(0,2.95,0),Vector3(0.58,1.44,0.26),DARK)
	_rect(model,0,2.95,0.14,0.54,1.40,Color("c7d1ca"))
	_rect(model,0,2.95,0.15,0.49,1.35,Color("121c21"))
	for i in 3:
		var y := 3.38-i*0.43
		_disc(model,Vector3(0,y,0.16),0.17,LENSES[i])
		model.box(Vector3(0,y+0.19,0.22),Vector3(0.42,0.045,0.18),DARK)

static func _bus(model: Model) -> void:
	model.cylinder(Vector3(0,2.9,0),0.53,0.10,GREEN,20,-1,Model.along(Vector3.BACK))
	for side: int in [-1,1]:
		_disc(model,Vector3(0,2.9,side*0.06),0.45,YELLOW,20)
		for x: float in [-0.16,0.16]:
			_rect(model,x,2.9,side*0.07,0.12,0.55,GREEN)
		_rect(model,0,2.9,side*0.07,0.22,0.12,GREEN)

static func _rail(model: Model, tram: bool) -> void:
	var face := TRAM if tram else TRAIN
	model.box(Vector3(0,2.9,0),Vector3(1.05,1.12,0.10),PAPER)
	for side: int in [-1,1]:
		_rect(model,0,2.9,side*0.06,0.97,1.04,face)
		var lift := -0.07 if tram else 0.03
		_rect(model,0,2.93+lift,side*0.07,0.62,0.58,PAPER)
		_rect(model,0,3.01+lift,side*0.08,0.51,0.27,face)
		_rect(model,0,3.01+lift,side*0.09,0.04,0.27,PAPER)
		for x: int in [-1,1]:
			_disc(model,Vector3(x*0.18,2.76+lift,side*0.08),0.06,face,8)
			model.beam(Vector3(x*0.14,2.63+lift,side*0.08),
					Vector3(x*0.28,2.47,side*0.08),0.052,PAPER)
			if tram:
				# The pantograph distinguishes the tram even without colour.
				var elbow := Vector3(x*0.14,3.26,side*0.08)
				model.beam(elbow,Vector3(0,3.16,side*0.08),0.044,PAPER)
				model.beam(elbow,Vector3(0,3.36,side*0.08),0.044,PAPER)

static func _edges(road: Dictionary, i: int, center: Vector2) -> Vector2:
	if road.profile.is_empty():
		return Vector2.ONE*road.width*0.5
	var a: Vector2 = road.points[i]
	var first: Array = road.profile[i]
	var last: Array = road.profile[i+1]
	var t := a.distance_to(center)/a.distance_to(road.points[i+1])
	return Vector2(-first[0],first[-1]).lerp(Vector2(-last[0],last[-1]),t)*0.01

# Cached OSM markers already carry an approach direction and a nominal
# offset. Match the right edge, not the nearest centreline across a median.
static func _approach(item: Dictionary, roads: Array) -> Dictionary:
	var best := 36.0
	var result := {}
	for road: Dictionary in roads:
		if road.tunnel or road.kind in ["footway","steps","cycleway","path","bridleway","pedestrian"]:
			continue
		var line: PackedVector2Array = road.points
		for i in line.size()-1:
			var a := line[i]
			var b := line[i+1]
			if a==b:
				continue
			var axis := a.direction_to(b)
			var sign_x := signf(axis.dot(item.direction))
			if road.oneway:
				sign_x = road.oneway
			var dir := axis*sign_x
			var alignment := dir.dot(item.direction)
			if alignment<0.6:
				continue
			var center := Geometry2D.get_closest_point_to_segment(item.point,a,b)
			var edges := _edges(road,i,center)
			if sign_x<0:
				edges = Vector2(edges.y,edges.x)
			var pole := center-dir.orthogonal()*(edges.x+0.55)
			var score := pole.distance_squared_to(item.point)+16*(1-alignment)
			if score<best:
				best = score
				result = {"center":center,"dir":dir,"edges":edges,"bridge":road.bridge,
						"repeat":road.oneway!=0 and maxi(road.forward,road.backward)>=3}
	return result

# Clearance for the pole and housing, including the corners of side
# streets. Code 7 is the raised footway, not a lane paved with slabs.
static func _near(p: Vector2, path: PackedVector2Array, radius: float, closed: bool) -> bool:
	if closed and Geometry2D.is_point_in_polygon(p,path):
		return true
	for i in range(0 if closed else 1,path.size()):
		if Geometry2D.get_closest_point_to_segment(p,path[i-1],path[i]).distance_squared_to(p)<radius*radius:
			return true
	return false

static func _site(p: Vector2, data: Dictionary, height: Callable, grid: Dictionary,
		on_bridge: bool, reference: float, size: float) -> float:
	if not Rect2(0,0,size,size).grow(-0.5).has_point(p):
		return -INF
	var deck := Bridges.sample(grid,p,INF)
	var y: float = height.call(p)
	if on_bridge:
		# A mast needs solid paving all around its foot on the same slab.
		if deck.x!=3 or absf(deck.y-reference)>0.8:
			return -INF
		for i in 8:
			var test := Bridges.sample(grid,p+Vector2.from_angle(i*PI/4)*0.45,INF)
			if test.x!=3 or absf(test.y-deck.y)>0.12:
				return -INF
		y = deck.y
	else:
		if deck.x and deck.y-y<4.2:
			return -INF
		var paving := false
		for face: Dictionary in data.faces:
			if face.code==7:
				if Geometry2D.is_point_in_polygon(p,face.points):
					paving = true
			elif _near(p,face.points,0.45,true):
				return -INF
		if paving:
			y += 0.075
		for area: Dictionary in data.land:
			if area.kind=="water" and Geometry2D.is_point_in_polygon(p,area.points):
				return -INF
	# Concrete carriageways and footways can share material 3.
	# Check neighbouring lanes even where a tile clips the junction polygon.
	for road: Dictionary in data.roads:
		if road.bridge!=on_bridge or road.get("buried",false) or road.kind in ["footway","path","steps","bridleway","pedestrian"]:
			continue
		var line: PackedVector2Array = road.points
		for i in line.size()-1:
			if line[i]==line[i+1]:
				continue
			var closest := Geometry2D.get_closest_point_to_segment(p,line[i],line[i+1])
			var left := line[i].direction_to(line[i+1]).orthogonal()
			var widths := _edges(road,i,closest)
			var offset := widths.x if left.dot(p-closest)<0 else widths.y
			if closest.distance_to(p)<offset+0.65:
				return -INF
	if not Bridges.clear_tracks(p,data.rails,0.35):
		return -INF
	for building: Dictionary in data.buildings:
		if _near(p,building.points,0.45,true):
			return -INF
	return y

static func placements(data: Dictionary, height: Callable, grid: Dictionary, size: float) -> Array:
	var result := []
	for item: Dictionary in data.signs:
		if item.kind!="light":
			continue
		var road := _approach(item,data.roads)
		if road.is_empty():
			continue
		var dir: Vector2 = road.dir
		var right := -dir.orthogonal()
		var center: Vector2 = road.center
		var reference: float = Bridges.sample(grid,center,INF).y if road.bridge else height.call(center)
		if not is_finite(reference):
			continue
		var placed_at := -INF
		for side: int in [1,-1]:
			if side<0 and is_finite(placed_at) and not road.repeat:
				continue
			var edge: float = road.edges.x if side>0 else road.edges.y
			var found := false
			# Move upstream out of flared junctions before considering the
			# opposite verge. Never fall back to an unchecked OSM point.
			for back: float in [0,1,2.5,4,6,8,10,12]:
				if is_finite(placed_at) and absf(placed_at-back)>1.5:
					continue
				var station := center-dir*back
				for gap: float in [0.7,1.05,1.45,1.95,2.5]:
					var p := station+right*side*(edge+gap)
					var y := _site(p,data,height,grid,road.bridge,reference,size)
					if not is_finite(y):
						continue
					var base := Vector3(p.x,y,p.y)
					if result.any(func(other): return other.base.distance_squared_to(base)<1.0):
						continue
					# Aim at approaching traffic, not across the intersection.
					var target := station-dir*30.0
					if not road.repeat:
						target += right*edge*0.5
					result.append({"id":item.id,"base":base,"direction":target.direction_to(p),"bridge":road.bridge})
					placed_at = back
					found = true
					break
				if found:
					break
	return result

static func prepare(data: Dictionary, height: Callable, grid := {}, size := 250.0) -> Dictionary:
	var model := Model.new()
	var labels := {}
	for light: Dictionary in placements(data,height,grid,size):
		var dir: Vector2 = light.direction
		model.transform = Transform3D(Basis.looking_at(Vector3(dir.x,0,dir.y)),light.base)
		model.cylinder(Vector3(0,1.1,0),0.075,2.5,STEEL,8)
		model.cylinder(Vector3(0,0.14,0),0.12,0.32,DARK,8)
		model.transform.origin.y -= 0.25 # Lower edge of green lens at 2.10 m.
		_light(model)
	for item: Dictionary in data.signs:
		if item.kind=="light":
			continue
		var p: Vector2 = item.point
		var y: float = height.call(p)
		if not Bridges.clear_tracks(p,data.rails,0.55):
			# Some stops are mapped on the track axis. Search both sides
			# for a free platform without moving the actual transit node.
			y = -INF
			var normal: Vector2 = item.direction.orthogonal().normalized()
			if normal.is_zero_approx():
				normal = Vector2.RIGHT
			for gap: float in [1.0,2.0,3.0,4.0,5.0,6.0]:
				for side: float in [-1,1]:
					var candidate := p+normal*side*gap
					if not Bridges.clear_tracks(candidate,data.rails,0.55):
						continue
					y = _site(candidate,data,height,grid,false,0.0,size)
					if is_finite(y):
						p = candidate
						break
				if is_finite(y):
					break
			if not is_finite(y):
				continue
		var base := Vector3(p.x,y,p.y)
		var dir: Vector2 = item.direction
		# Local +Z faces the approaching driver. Stops have two faces.
		var rotation := Basis.IDENTITY if dir.is_zero_approx() else Basis.looking_at(Vector3(dir.x,0,dir.y))
		model.transform = Transform3D(rotation,base)
		model.cylinder(Vector3(0,1.11,0),0.075,2.68,STEEL,6)
		model.cylinder(Vector3(0,0.14,0),0.12,0.32,DARK,6)
		if item.kind=="bus":
			_bus(model)
		else:
			_rail(model,item.kind=="tram")
		if not item.name.is_empty() and not labels.has(item.name):
			labels[item.name] = base+Vector3.UP*3.94
	return {"model":model,"labels":labels}

static func attach(root: Node3D, prepared: Dictionary) -> void:
	var model: Model = prepared.model
	if model.points.is_empty():
		return
	var mesh := model.node(root,"Ampeln und Haltestellen")
	var paint := StandardMaterial3D.new()
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	mesh.material_override = paint
	for stop: String in prepared.labels:
		var label := Label3D.new()
		label.text = stop
		label.position = prepared.labels[stop]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 30
		label.pixel_size = 0.014
		label.outline_size = 8
		label.outline_modulate = DARK
		label.visibility_range_end = 36
		label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.add_child(label)
