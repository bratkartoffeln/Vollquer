extends RefCounted
## Eigen, Canada. Grow the trees from the original cone geometry, and the
## verge from the actual sloping triangles. Never edit the collision mesh.
const VERTICAL := Vector3.UP*(0.021/0.045)
const SUN := Vector3(-0.8,0,-0.6)
const NEEDLES := [Color("507b32"),Color("43703c"),Color("607e30"),Color("386c45")]
const LEAVES := [Color("83a431"),Color("75902c"),Color("376731"),Color("a4912f")]
const WHEAT := [213,214,215,217,230,231,254]
const MEADOW := [216,218,219,233,244,245]
const BANK := [240,241,242]
# Both cameras share the wind, independent of the racing and planting RNGs.
static var wind_seed := Time.get_ticks_usec()

# Spatial batches let the renderer cull whole stands. The shared terrain
# shader handles height projection, local lights, fog and the wind weights.
class Stand:
	var points := PackedVector3Array()
	var ink := PackedColorArray()
	var veins := PackedVector2Array()
	var tags := PackedVector2Array()
	var indices := PackedInt32Array()
	var tag := Vector2(3,0)

	func point(p: Vector3, color: Color, wind := 0.0, vein := Vector2.ZERO) -> int:
		points.append(p)
		ink.append(Color(color,wind))
		veins.append(vein)
		tags.append(tag)
		return points.size()-1

	func face(a: int, b: int, c: int) -> void:
		indices.append(a)
		indices.append(b)
		indices.append(c)

	func add(parent: Node3D, paint: ShaderMaterial) -> void:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_TEX_UV] = veins
		arrays[Mesh.ARRAY_TEX_UV2] = tags
		arrays[Mesh.ARRAY_COLOR] = ink
		arrays[Mesh.ARRAY_INDEX] = indices
		var tree := MeshInstance3D.new()
		tree.mesh = ArrayMesh.new()
		tree.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		tree.material_override = paint
		tree.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Include the maximum lateral movement of a crown in a gust.
		var bounds := tree.mesh.get_aabb().grow(1.5)
		bounds.position.y -= 32
		bounds.size.y += 64
		tree.custom_aabb = bounds
		parent.add_child(tree)

var stands: Dictionary[Vector2i,Stand] = {}
var rng := RandomNumberGenerator.new()

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	# Without the layer split RoadCurves keeps the original cones.
	if not terrain or not terrain.mesh or not level.shade or level.has_node("CanadaForest"):
		return
	var forest := new()
	forest._plant(level,terrain)

func _stand(p: Vector3) -> Stand:
	var cell := Vector2i((Vector2(p.x,p.z)/54.0).floor())
	if not stands.has(cell):
		stands[cell] = Stand.new()
	return stands[cell]

func _plant(level, terrain: MeshInstance3D) -> void:
	rng.seed = 260
	# Work in original coordinates, then reflect the entire stand including
	# the asymmetric branches. The scene and sidecar mirror at different stages.
	var parent := Node3D.new()
	parent.name = "CanadaForest"
	var flip := Basis.IDENTITY
	if level.reflected:
		flip.x.x = -1
		parent.basis = flip
	var arrays := terrain.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = Transform3D(flip,Vector3.ZERO)*terrain.transform*arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var solid: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var crowns := {}
	for i in range(0,solid.size(),3):
		var a := solid[i]
		var tile := floori(uv[a].x*16)+16*floori(uv[a].y*16)
		var b := solid[i+1]
		var c := solid[i+2]
		# Each lower cone is four or five triangles with a shared apex.
		# Tile 75 is the second, narrower cone of the same tree.
		if tile==119:
			var top := points[a]
			var edge := points[b]
			var radial := Vector2(top.x-edge.x,top.z-edge.z).length()
			var shape: Vector2 = crowns.get(top,Vector2(edge.y,radial))
			crowns[top] = Vector2(minf(shape.x,edge.y),maxf(shape.y,radial))
		elif tile in WHEAT or tile in MEADOW or tile in BANK:
			_verge(points[a],points[b],points[c],tile)
	var wind := RandomNumberGenerator.new()
	wind.seed = wind_seed
	for top: Vector3 in crowns:
		var shape: Vector2 = crowns[top]
		var root := Vector3(top.x,shape.x-0.18,top.z)
		_pine(_stand(root),root,(top.y-root.y)/VERTICAL.y*1.40,shape.y*0.76,wind.randf()*TAU)
	for group: Stand in stands.values():
		group.add(parent,level.paint)
	level.add_child(parent)

static func _radial(angle: float) -> Vector3:
	return Vector3(cos(angle),0,sin(angle))

func _ring(mesh: Stand, centre: Vector3, radius: float, bark: Color, bend: float, previous := -1) -> int:
	var start := mesh.points.size()
	for i in 7:
		var v := _radial(TAU*i/7)
		var light := 0.71+0.29*v.dot(SUN)
		mesh.point(centre+v*radius,bark*light,bend)
	if previous>=0:
		for i in 7:
			var j := (i+1)%7
			mesh.face(previous+i,previous+j,start+i)
			mesh.face(start+i,previous+j,start+j)
	return start

func _pine(mesh: Stand, root: Vector3, height: float, radius: float, wind_phase: float) -> void:
	# Negative UV2.y marks a pine. All its vertices share the same phase.
	mesh.tag.y = -1.0-wind_phase
	var bark := Color("755337")
	var lean := VERTICAL*height+_radial(rng.randf()*TAU)*radius*0.09
	var ring := _ring(mesh,root-VERTICAL*0.85,radius*0.09,bark,0.0)
	ring = _ring(mesh,root,radius*0.09,bark,0.0,ring)
	# Whorls overlap, with a different phase on every tier. The middle
	# ridge catches light while the drooping lateral sprays stay darker.
	var seed_color: Color = NEEDLES[rng.randi()%NEEDLES.size()]
	var phase := rng.randf()*TAU
	var layers := rng.randi_range(6,8)
	for layer in layers:
		var t := float(layer)/(layers-1)
		var extent := radius*pow(1.0-0.86*t,0.82)
		var h := 0.36+t*0.64
		var centre := root+lean*h
		# The entire whorl follows its attachment, including the low tips.
		var bend := h*h*minf(height/16.0,1.0)
		if layer<layers-1:
			ring = _ring(mesh,centre,radius*(0.09-0.076*h),bark*(1.0-0.75*h),bend,ring)
		var branches := 10-roundi(t*4)
		var needles := seed_color*(0.65+0.42*t)
		phase += rng.randf_range(0.25,0.65)
		var anchor := mesh.point(centre,needles*(1.35 if layer==layers-1 else 0.52),bend,Vector2(1,0))
		for j in branches:
			var v := _radial(phase+TAU*j/branches+rng.randf_range(-0.09,0.09))
			var light := (0.90+v.dot(SUN)*0.28)*rng.randf_range(0.89,1.12)
			var color := needles*light
			var out := v*extent*rng.randf_range(0.80,1.08)
			var span := v.cross(Vector3.UP)*extent*3.25/branches
			var drop := VERTICAL*height*(0.23-0.10*t)*rng.randf_range(0.85,1.11)
			var ridge := mesh.point(centre+out*0.58-drop*0.41,color*1.26,bend,Vector2(1.58,0))
			var tip := mesh.point(centre+out-drop*0.85,color*1.35,bend,Vector2(2,0))
			for side: int in [-1,1]:
				var wing := span*side
				var inner := mesh.point(centre+out*0.35+wing*0.67-drop*0.63,color*0.43,bend,Vector2(1.35,side*0.67))
				var edge := mesh.point(centre+out*0.74+wing*0.45-drop*0.81,color*0.75,bend,Vector2(1.74,side*0.45))
				var end := mesh.point(centre+out*0.76+wing-drop,color*1.10,bend,Vector2(1.76,side))
				mesh.face(anchor,ridge,inner)
				mesh.face(inner,ridge,edge)
				mesh.face(inner,edge,end)
				mesh.face(ridge,tip,edge)
	mesh.tag.y = 0.0

func _verge(a: Vector3, b: Vector3, c: Vector3, tile: int) -> void:
	# Barycentric roots on the meadow and mossy banks only. Projected
	# area naturally leaves the steep faces bare.
	var area := absf((b-a).cross(c-a).y)*0.5
	if area<0.7:
		return
	var bank := tile in BANK
	var grain := tile in WHEAT
	var clumps := mini(12, floori(area*(0.076 if bank else 0.13)+rng.randf()))
	for i in clumps:
		var u := rng.randf()
		var v := rng.randf()
		if u+v>1.0:
			u = 1-u
			v = 1-v
		var root := a+(b-a)*u+(c-a)*v
		var group := _stand(root)
		if grain:
			_wheat(group,root)
			continue
		var leaf: Color = LEAVES[rng.randi()%LEAVES.size()]
		var height := rng.randf_range(0.28,0.72)
		if bank:
			leaf *= 0.65
		var phase := rng.randf()*TAU
		var fern := rng.randf()<0.20
		for j in (9 if fern else 6):
			var dir := _radial(phase+j*2.40)
			var side := dir.cross(Vector3.UP)*height*(0.21 if fern else 0.11)
			var out := dir*height*rng.randf_range(0.42,1.2)
			var base := root+out*0.10-VERTICAL*0.11
			var color := leaf*rng.randf_range(0.70,1.18)
			var end := root+out+VERTICAL*height*rng.randf_range(0.53,1.12)
			if fern:
				var mid := root+out*0.58+VERTICAL*height*0.85
				var k := group.point(root-VERTICAL*0.1,color*0.32)
				group.point(mid-side,color*0.75,0.35)
				group.point(mid+side,color*0.63,0.35)
				group.point(end,color*1.16,0.75)
				group.face(k,k+1,k+3)
				group.face(k,k+3,k+2)
			else:
				var k := group.point(base-side,color*0.29)
				group.point(base+side,color*0.52)
				group.point(end,color*1.22,0.85)
				group.face(k,k+1,k+2)

func _wheat(mesh: Stand, root: Vector3) -> void:
	var phase := rng.randf()*TAU
	var color := Color("e4b22f")*rng.randf_range(0.82,1.15)
	for j in 7:
		var dir := _radial(phase+j*2.40)
		var width := dir.cross(Vector3.UP)*0.061
		var base := root+dir*0.10-VERTICAL*0.12
		var top := root+dir*rng.randf_range(0.15,0.51)+VERTICAL*rng.randf_range(0.72,1.28)
		var shoulder := base.lerp(top,0.74)
		var p := mesh.point(base-width,color*0.48)
		mesh.point(base+width,color*0.55)
		mesh.point(shoulder,color*0.86,0.62)
		mesh.face(p,p+1,p+2)
		var ear := shoulder.lerp(top,0.53)
		mesh.point(ear-width,color*1.24,0.83)
		mesh.point(ear+width,color,0.83)
		mesh.point(top,color*1.36,1.0)
		mesh.face(p+2,p+3,p+4)
		mesh.face(p+3,p+4,p+5)
