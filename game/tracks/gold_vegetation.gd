extends RefCounted
## Gold Rush. The original saguaros have squared stems and arms.
## Use their footprints for new fluted stems and plant the actual slopes.
const Forest = preload("canada_forest.gd")
const Stand = Forest.Stand
const UP := Forest.VERTICAL
const RIBS := 16
const SAGUARO := 97
const BUSH := 103
const SAND := [6,153,154,166,167,172,173,174,175,181,188]
const LEDGE := [191,192,193,194,195,196,197,198,199,200,201,202,203,216,217,218,219,229,232,233,240,241,242,243,246,247]
const STRAW := [Color("cba85a"),Color("c98b45"),Color("a78848")]
const SAGE := [Color("9baf61"),Color("82a472"),Color("718a54")]
var plants := Forest.new()
var rng := RandomNumberGenerator.new()
var wind := RandomNumberGenerator.new()

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or not level.shade or level.has_node("GoldVegetation"):
		return
	var desert := new()
	desert._build(level,terrain)

func _build(level,terrain: MeshInstance3D) -> void:
	rng.seed = 273
	wind.seed = Forest.wind_seed
	var parent := Node3D.new()
	parent.name = "GoldVegetation"
	if level.reflected:
		parent.scale.x = -1.0
	var arrays := terrain.mesh.surface_get_arrays(0)
	var xyz: PackedVector3Array = parent.transform*terrain.transform*arrays[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var signs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var solid: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# RoadCurves replaces the index but retains the original vertices.
	# Join each plant along coincident vertices across atlas seams.
	var links := {}
	var bushes := {}
	for i in range(0,level.layers.faces*3,3):
		var tile := _tile(coords[i])
		if tile!=SAGUARO and tile!=BUSH:
			continue
		for j in 3:
			var p := xyz[i+j]
			if tile==BUSH:
				bushes[p] = true
			if not links.has(p):
				links[p] = []
			links[p].append(xyz[i+(j+1)%3])
	for start: Vector3 in links.keys():
		if not links.has(start):
			continue
		var queue: Array[Vector3] = [start]
		var cluster: Array[Vector3] = []
		while not queue.is_empty():
			var p: Vector3 = queue.pop_back()
			if links.has(p):
				queue.append_array(links[p])
				links.erase(p)
				cluster.append(p)
		if bushes.has(start):
			var bounds := AABB(start,Vector3.ZERO)
			for p in cluster:
				bounds = bounds.expand(p)
			_brush(plants._stand(bounds.get_center()),bounds,false)
		elif cluster.size()>=4:
			_saguaro(cluster)
	# Plant after tessellation so plants cannot float above a curved bank.
	for i in range(0,solid.size(),3):
		var a := solid[i]
		var tile := _tile(coords[a])
		if signs[a].x>2 or (tile not in SAND and tile not in LEDGE):
			continue
		_scrub(xyz[a],xyz[solid[i+1]],xyz[solid[i+2]],tile in SAND)
	for group: Stand in plants.stands.values():
		group.add(parent,level.paint)
	level.add_child(parent)
	for actor in level.actors:
		if actor.kind==153 and actor.get_child_count():
			_tumbleweed(actor.get_child(0),level.paint)

static func _tile(uv: Vector2) -> int:
	return floori(16*uv.x)+16*floori(16*uv.y)

# Tile 70 belongs to the loose scrub. Replace only the visual mesh, in
# local map units. Moving.setup_model still handles the pivot and Y scale.
func _tumbleweed(model: MeshInstance3D, paint: ShaderMaterial) -> void:
	if not model or not model.mesh:
		return
	var coords: PackedVector2Array = model.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	if coords.is_empty() or _tile(coords[0])!=70:
		return
	var mesh := Stand.new()
	_brush(mesh,model.mesh.get_aabb(),true)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = mesh.points
	arrays[Mesh.ARRAY_TEX_UV2] = mesh.tags
	arrays[Mesh.ARRAY_COLOR] = mesh.ink
	arrays[Mesh.ARRAY_INDEX] = mesh.indices
	var visual := ArrayMesh.new()
	visual.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	model.mesh = visual
	model.material_override = paint

# Fan the branches out over a dome for rooted brush, a whole sphere for
# loose plants. Only the rooted tips sway, the others tumble with the actor.
func _brush(mesh: Stand, bounds: AABB, loose: bool) -> void:
	mesh.tag.y = 1.0 if loose else -1.0-TAU*wind.randf()
	var centre := bounds.get_center()
	var root := centre if loose else Vector3(centre.x,bounds.position.y-0.18,centre.z)
	var radius := bounds.size*0.5
	var phase := rng.randf()*TAU
	var color := Color("a0863d") if loose else Color("7c8738")
	var count := 72 if loose else 49
	for i in count:
		var t := (i+0.5)/count
		var h := lerpf(-1.0 if loose else -0.5,1.0,t)
		var dir := Forest._radial(phase+i*2.40)
		var limb := dir*sqrt(1.0-h*h)+Vector3.UP*h
		var side := dir.cross(Vector3.UP)*radius*0.16
		var tip := centre+limb*radius*rng.randf_range(0.79,1.02)
		var fork := root.lerp(tip,0.64)
		var ink := color*(0.62+0.42*t+0.23*limb.dot(Forest.SUN))*rng.randf_range(0.77,1.28)
		var k := mesh.point(root,ink*0.30)
		mesh.point(fork-side,ink*0.65,0.10)
		mesh.point(fork+side,ink*0.79,0.10)
		mesh.point(tip,ink*1.35,0.21)
		mesh.face(k,k+1,k+2)
		mesh.face(k+1,k+3,k+2)
		for sign_x: int in [-1,1]:
			var end := fork.lerp(tip,0.55)+side*sign_x*1.53
			var p := mesh.point(end,ink*1.06,0.19)
			mesh.face(k+1 if sign_x<0 else k+2,k+3,p)

func _saguaro(cluster: Array[Vector3]) -> void:
	cluster.sort_custom(func(a: Vector3,b: Vector3): return a.y<b.y)
	var root := (cluster[0]+cluster[1]+cluster[2]+cluster[3])*0.25
	var height := (cluster[-1].y-root.y)/UP.y
	if height<1.0:
		return
	var axis := Vector3.ZERO
	for p in cluster:
		var arm := p-root
		arm.y = 0
		if arm.length_squared()>axis.length_squared():
			axis = arm
	var reach := axis.length()*0.79
	axis = axis.normalized()
	var mesh := plants._stand(root)
	mesh.tag.y = -1.0-TAU*wind.randf()
	var green := Color("709346")*rng.randf_range(0.85,1.10)
	var radius := clampf(height*0.058,0.28,0.46)
	# The original foot sometimes sits above the terrain. Sink the lower
	# ring far enough to intersect the slope even on the downhill side.
	var ring := _section(mesh,root-UP*2.7,radius*0.85,green*0.32,0.0)
	ring = _section(mesh,root,radius,green*0.56,0.0,ring)
	ring = _section(mesh,root+UP*height*0.55,radius*1.04,green,0.046,ring)
	_cap(mesh,root+UP*height,radius*0.91,green,0.14,ring)
	# Turn each side shoot upwards through a rounded elbow.
	for side: int in [-1,1]:
		var outward := axis*side
		var across := outward.cross(Vector3.UP)
		var t := rng.randf_range(0.26,0.39) if side==1 else rng.randf_range(0.47,0.59)
		var base := root+UP*height*t
		var length := reach*rng.randf_range(0.88,1.04)
		var curve := length*0.48
		var branch := radius*0.71
		var bend := 0.14*t*t
		ring = _section(mesh,base,branch,green*0.65,bend,-1,across,outward)
		for j in 5:
			var angle := j*PI/8
			var centre := base+outward*(length-curve+curve*sin(angle))+UP*(curve*(1-cos(angle)))
			var tangent := outward*cos(angle)+Vector3.UP*sin(angle)
			ring = _section(mesh,centre,branch,green*0.84,bend,ring,across,tangent)
		var high := maxf(height*rng.randf_range(0.25,0.40),curve+branch*1.45)
		_cap(mesh,base+outward*length+UP*high,branch,green,bend+0.07,ring,across)

# Work in display proportions before compressing heights to map space.
# Keep one axis fixed from the elbow to the cap to avoid twisting the ribs.
func _section(mesh: Stand, centre: Vector3, radius: float, ink: Color, bend: float,
		previous := -1, u := Vector3.RIGHT, tangent := Vector3.UP) -> int:
	var first := mesh.points.size()
	var v := tangent.cross(u)
	for i in RIBS:
		var n := u*cos(TAU*i/RIBS)+v*sin(TAU*i/RIBS)
		var ridge := i%2==0
		var brightness := (0.85+0.37*n.dot(Forest.SUN)+0.25*n.y)*(1.12 if ridge else 0.70)
		n.y *= UP.y
		mesh.point(centre+n*radius*(1.0 if ridge else 0.91),ink*brightness,bend)
		if previous>=0:
			var j := (i+1)%RIBS
			mesh.face(previous+i,previous+j,first+i)
			mesh.face(first+i,previous+j,first+j)
	return first

func _cap(mesh: Stand, top: Vector3, radius: float, ink: Color, bend: float, ring: int,
		across := Vector3.RIGHT) -> void:
	ring = _section(mesh,top-UP*radius,radius,ink,bend,ring,across)
	ring = _section(mesh,top-UP*radius*0.25,radius*0.65,ink*1.12,bend,ring,across)
	var apex := mesh.point(top,ink*1.37,bend)
	for i in RIBS:
		mesh.face(ring+i,ring+(i+1)%RIBS,apex)

func _scrub(a: Vector3,b: Vector3,c: Vector3,sand: bool) -> void:
	var normal := (b-a).cross(c-a)
	var area := absf(normal.y)*0.5
	if area<0.015 or absf(normal.y)<0.88*normal.length():
		return
	var count := floori(area*(0.058 if sand else 0.018)+rng.randf())
	for i in count:
		var u := rng.randf()
		var v := rng.randf()
		if u+v>1.0:
			u = 1-u
			v = 1-v
		var root := a+(b-a)*u+(c-a)*v
		var mesh := plants._stand(root)
		mesh.tag.y = -1.0-TAU*wind.randf()
		var yucca := rng.randf()<0.22
		var palette := SAGE if yucca else STRAW
		var color: Color = palette[rng.randi()%palette.size()]
		var height := rng.randf_range(0.45,0.90) if yucca else rng.randf_range(0.22,0.58)
		var phase := rng.randf()*TAU
		for j in (11 if yucca else 7):
			var dir := Forest._radial(phase+j*2.40)
			var spread := rng.randf_range(0.27,1.0)
			var side := dir.cross(Vector3.UP)*height*(0.11 if yucca else 0.062)
			var tip := root+(dir*spread+UP*(1.22-spread*0.72))*height
			var leaf := color*rng.randf_range(0.75,1.10)
			var k := mesh.point(root-side-UP*0.07,leaf*0.30)
			mesh.point(root+side-UP*0.07,leaf*0.52)
			mesh.point(tip,leaf*1.22,height*(0.13 if yucca else 0.32))
			if yucca:
				mesh.point(root.lerp(tip,0.51)+UP*height*0.18,leaf*0.93,height*0.06)
				mesh.face(k,k+1,k+3)
				mesh.face(k,k+3,k+2)
				mesh.face(k+3,k+1,k+2)
			else:
				mesh.face(k,k+1,k+2)
