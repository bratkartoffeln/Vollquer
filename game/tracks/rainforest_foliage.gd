extends RefCounted
## Lost Ruins. Grow sprays along the high edge of each of the two
## overhanging canopy layers. Keep the opaque forest behind the leaves.
const Forest = preload("canada_forest.gd")
const Stand = Forest.Stand
const UP := Forest.VERTICAL
const FOLIAGE := [85,88,89,90,91]
const GREEN := [Color("347340"),Color("4e8031"),Color("718d36"),Color("2d6937"),Color("508834")]
var plants := Forest.new()
var rng := RandomNumberGenerator.new()
var wind := RandomNumberGenerator.new()

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or not level.shade or level.has_node("RainforestFoliage"):
		return
	if terrain.mesh.get_surface_count()<2:
		return
	new()._plant(level,terrain)

func _plant(level, terrain: MeshInstance3D) -> void:
	# Keep plant placement repeatable, wind phases independent of racing.
	rng.seed = 280
	wind.seed = Forest.wind_seed
	var parent := Node3D.new()
	parent.name = "RainforestFoliage"
	if level.reflected:
		parent.scale.x = -1.0
	var arrays := terrain.mesh.surface_get_arrays(1)
	var pts: PackedVector3Array = parent.transform*terrain.transform*arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0,ids.size(),3):
		var st := uv[ids[i]]
		if st.x<0:
			st.x += 2.0
		var cell := Vector2i(st*16.0)
		var tile := cell.x+16*cell.y
		if tile not in FOLIAGE:
			continue
		# Only one triangle of each panel contains the entire attachment
		# edge. The third corner gives the direction towards the light.
		var a := -1
		var b := -1
		var c := -1
		for j in 3:
			var k := ids[i+j]
			var local := (uv[k]*16.0).posmod(1.0)
			if local.y>0.5:
				c = k
			elif local.x<0.5:
				a = k
			else:
				b = k
		if mini(a,mini(b,c))>=0:
			_sprays(pts[a],pts[b],pts[c]-pts[a],tile==85)
	if plants.stands.is_empty():
		parent.free()
		return
	_verge(terrain.mesh.surface_get_arrays(0),parent.transform*terrain.transform)
	for group: Stand in plants.stands.values():
		group.add(parent,level.paint)
	level.add_child(parent)
	level.shade.set_shader_parameter("rainforest_foliage",true)

# Small bromeliads rooted in the moss on top of the low stone parapets.
# Sample the sloping surface directly, keeping both outer rims unobstructed.
func _verge(arrays: Array, pose: Transform3D) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0,ids.size(),3):
		var j := ids[i]
		if Vector2i(uv[j]*16)!=Vector2i(2,12):
			continue
		var a := pose*points[j]
		var b := pose*points[ids[i+1]]
		var c := pose*points[ids[i+2]]
		var area := absf((b-a).cross(c-a).y)*0.5
		var count := clampi(roundi(rng.randf_range(0.06,0.22)*area),0,4)
		for plant in count:
			var centre := a.lerp(b.lerp(c,rng.randf_range(0.2,0.8)),rng.randf_range(0.29,0.88))
			var mesh := plants._stand(centre)
			var size := rng.randf_range(0.45,0.95)
			var flowering := rng.randf()<0.11
			var start := rng.randf()*TAU
			mesh.tag.y = -1.0-wind.randf()*TAU
			for j2 in (11 if flowering else 8):
				var shoot := j2>=8
				var leaf := Forest._radial(start+j2*2.40)
				var colour: Color = Color("ed602a") if shoot else GREEN[j2%GREEN.size()]
				var reach := 0.39 if shoot else rng.randf_range(0.55,1.15)
				var rise := 3.8 if shoot else rng.randf_range(1.0,2.38)
				_blade(mesh,centre-UP*0.08,leaf,size*reach,0.29 if shoot else 0.17,rise,0.0,colour)

func _sprays(a: Vector3, b: Vector3, out: Vector3, golden: bool) -> void:
	var across := (b-a).normalized()
	var span := clampf(out.length(),4.0,12.0)
	var growth := out.slide(across).normalized()
	var count := clampi(roundi(a.distance_to(b)/2.8),2,8)
	for i in count:
		var base := a.lerp(b,(i+rng.randf_range(0.13,0.87))/count)
		var mesh := plants._stand(base)
		mesh.tag.y = -1.0-wind.randf()*TAU
		var tip := base+growth*span*rng.randf_range(0.35,0.67)+across*rng.randf_range(-0.65,0.65)
		var elbow := base.lerp(tip,0.43)+UP*rng.randf_range(0.62,1.73)
		_stem(mesh,base-growth*0.12,elbow,tip,across)
		var colour: Color = GREEN[rng.randi()%GREEN.size()]
		if golden:
			colour = colour.lerp(Color("da9e2f"),rng.randf_range(0.5,0.9))
		var light := (0.86+0.19*growth.dot(Forest.SUN))*rng.randf_range(0.76,1.17)
		var size := clampf(span*0.34,1.7,3.6)
		_fan(mesh,elbow,growth,across,0.13,size*0.84,colour*light*0.77)
		_fan(mesh,tip,growth,across,0.42,size,colour*light)

func _stem(mesh: Stand, base: Vector3, elbow: Vector3, tip: Vector3, side: Vector3) -> void:
	var bark := Color("58442a")
	for i in 3:
		var centre: Vector3 = [base,elbow,tip][i]
		var bend: float = [0.0,0.13,0.42][i]
		var size := 0.14-0.045*i
		var p := mesh.point(centre+UP*size,bark*1.14,bend)
		mesh.point(centre+(side-UP)*size,bark*0.72,bend)
		mesh.point(centre-(side+UP)*size,bark*0.56,bend)
		if i>0:
			for j in 3:
				var k := (j+1)%3
				mesh.face(p+j,p+k,p+j-3)
				mesh.face(p+k,p+k-3,p+j-3)

func _fan(mesh: Stand, origin: Vector3, growth: Vector3, side: Vector3, bend: float,
		size: float, ink: Color) -> void:
	# Paired curved blades spread from the same weighted node. New growth
	# rises above the older, drooping leaves on the sides.
	var wide := rng.randf_range(0.14,0.34)
	var blades := rng.randi_range(5,8)
	for i in blades:
		var angle := lerpf(-1.89,1.89,float(i)/(blades-1))+rng.randf_range(-0.23,0.23)
		var strength := cos(angle)
		var dir := growth*strength+side*sin(angle)
		var length := size*rng.randf_range(0.73,1.23)*(0.81+0.24*strength)
		var height := rng.randf_range(0.08,0.87)+0.48*strength
		var colour := ink.lerp(Color("a9c74f"),rng.randf_range(0.0,0.17))
		_blade(mesh,origin,dir,length,wide,height,bend,colour*rng.randf_range(0.78,1.21))

func _blade(mesh: Stand, base: Vector3, dir: Vector3, length: float, width: float,
		rise: float, bend: float, colour: Color) -> void:
	var span := dir.cross(Vector3.UP).normalized()
	var roll := rng.randf_range(-0.63,0.63)
	var skew := rng.randf_range(-0.21,0.21)
	var spring := clampf(length*0.42,0.2,1.0)
	var mid := mesh.point(base,colour*0.42,bend,Vector2(1,0))
	var left := mid
	var right := mid
	for i in range(1,4):
		var t := 0.25*i
		var axis := base+length*t*(dir+UP*(rise-0.98*t)+span*skew*t)
		var extent := length*width*sin(PI*t)
		var tilt := (span+UP*roll)*extent
		var edge := axis-UP*extent*0.48
		var weight := lerpf(bend,spring,t)
		var ink := colour*(0.66+t*0.53)
		var ridge := mesh.point(axis,ink*1.22,weight,Vector2(1+t,0))
		var l := mesh.point(edge-tilt*rng.randf_range(0.78,1.14),ink*(0.83-roll*0.24),weight,Vector2(1+t,-1))
		var r := mesh.point(edge+tilt*rng.randf_range(0.78,1.14),ink*(0.83+roll*0.24),weight,Vector2(1+t,1))
		mesh.face(mid,ridge,l)
		mesh.face(mid,r,ridge)
		if i>1:
			mesh.face(mid,l,left)
			mesh.face(mid,right,r)
		left = l
		right = r
		mid = ridge
	var tip := mesh.point(base+length*(dir+UP*(rise-1.08)+span*skew),colour*1.08,spring,Vector2(2,0))
	mesh.face(mid,tip,left)
	mesh.face(mid,right,tip)
