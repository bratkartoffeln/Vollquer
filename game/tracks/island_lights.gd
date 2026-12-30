extends Node3D
## Caribbean rooftop beacons and rotating two-sided lighthouse optic.
const Level = preload("level.gd")
const EffectView = preload("effect_view.gd")
const ROTATION_SECONDS := 8.0
const MARKS := [Vector2(32,5.5),Vector2(49,13),Vector2(57.5,32),Vector2(50,49),
		Vector2(32,57.5),Vector2(13.5,49),Vector2(5.5,32),Vector2(13.5,14)]
var streets := PackedVector3Array()
var fixtures: Array[Node3D] = []
var pad := PackedVector3Array()
var lamps: Array[MeshInstance3D] = []
var pad_active := true
var tower := Vector3.ZERO
var rotor := Node3D.new()
var lenses: Array[MeshInstance3D] = []
var shaft_box: MeshInstance3D
var paint: ShaderMaterial
var reflected := false
var craft: Array[Level.Moving] = []
var bows := PackedVector3Array()
var pairs: Array[Node3D] = []

static func _part(parent: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

static func _halo(parent: Node3D, at: Vector3, colour: Vector3, diameter: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	var glow := ShaderMaterial.new()
	glow.shader = preload("rear_glow.gdshader")
	glow.render_priority = -1
	glow.set_shader_parameter("omni",true)
	glow.set_shader_parameter("colour",colour)
	glow.set_shader_parameter("diameter",diameter)
	glow.set_shader_parameter("intensity",1.25)
	quad.material = glow
	var node := _part(parent,quad,at)
	node.extra_cull_margin = diameter
	return node

static func pad_points() -> PackedVector3Array:
	# CARIB tile 103 covers the roof from UV 1.918 to 62 on both axes.
	# Its two texture axes point toward decreasing map X and Z.
	var points := PackedVector3Array()
	for mark: Vector2 in MARKS:
		var uv := (mark+Vector2.ONE*0.5-Vector2.ONE*1.918)/(62.0-1.918)
		points.append(Vector3(lerpf(193.32,184.635,uv.x),-23.1,lerpf(-152.46,-162.18,uv.y)))
	return points

func setup(level: Level) -> void:
	paint = level.paint
	reflected = level.reflected
	for actor in level.actors:
		if actor.kind==300:
			_add_craft(actor)
	for point in pad_points():
		if reflected:
			point.x = -point.x
		pad.append(point)
		lamps.append(_halo(self,point,Vector3(1,0.055,0.016),1.38))
	# Centre of the four yellow faces on tile 113, inside the existing railing.
	tower = Vector3(-202.995 if reflected else 202.995,-19.446,-21.8025)
	add_child(rotor)
	var housing := CylinderMesh.new()
	housing.top_radius = 1.62
	housing.bottom_radius = 1.62
	housing.height = 2.12
	housing.radial_segments = 16
	var metal := StandardMaterial3D.new()
	metal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	metal.albedo_color = Color("394452")
	housing.material = metal
	_part(rotor,housing,Vector3.ZERO)
	# A single horizontal barrel carries both lenses. Its local X axis
	# also defines the two halves of the shader and the light on the road.
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.94
	barrel.bottom_radius = 0.94
	barrel.height = 3.6
	barrel.material = metal
	_part(rotor,barrel,Vector3.ZERO).rotation.z = PI*0.5
	var lens := SphereMesh.new()
	lens.radius = 0.88
	lens.height = 1.76
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = Color("fff3bf")
	lens.material = glass
	for side in [-1.0,1.0]:
		var mount := Vector3.RIGHT*float(side)
		var optic := _part(rotor,lens,mount*1.8)
		optic.scale.x = 0.36
		lenses.append(optic)
		_halo(rotor,mount*2.16,Vector3(1,0.9,0.63),5.0)
	var bounds := BoxMesh.new()
	bounds.size = Vector3(1700,90,90)
	var shaft := ShaderMaterial.new()
	shaft.shader = preload("lighthouse.gdshader")
	shaft.render_priority = -1
	bounds.material = shaft
	shaft_box = _part(rotor,bounds,Vector3.ZERO)

static func globe_bounds(points: PackedVector3Array) -> Array[AABB]:
	# Tile 138 has six or eight triangles per lamp. Consecutive lamps are
	# over five metres apart, whereas one globe spans at most 1.13 m.
	var result: Array[AABB] = []
	for p in points:
		if result.is_empty() or p.distance_squared_to(result[-1].get_center())>4.0:
			result.append(AABB(p,Vector3.ZERO))
		else:
			result[-1] = result[-1].expand(p)
	return result

static func street_tip(points: PackedVector3Array) -> Vector3:
	# Tile 170 includes a whole post and its arm. Only the three vertices
	# at the free end carry a lamp.
	var foot := points[0]
	for p in points:
		if p.y<foot.y:
			foot = p
	var tip := PackedVector3Array()
	for p in points:
		if (p-foot).slide(Vector3.UP).length()>1.3 and not tip.has(p):
			tip.append(p)
	if tip.size()!=3:
		return Vector3.INF
	return (tip[0]+tip[1]+tip[2])/3.0-Vector3.UP*0.08

func street_lamps(globes: PackedVector3Array, posts: PackedVector3Array) -> void:
	for bounds in globe_bounds(globes):
		streets.append(bounds.get_center())
	for i in range(0,posts.size()-29,30):
		var tip := street_tip(posts.slice(i,i+30))
		if tip.is_finite():
			streets.append(tip)
	fixtures = street_fixtures(self,streets.size())

static func project_street(nodes: Array[Node3D], points: PackedVector3Array, view: Transform3D, planes: Array[Plane]) -> void:
	# Include the 14 m shaft below the bulb and the halo above it.
	for i in nodes.size():
		var p := view*points[i]
		var bounds := AABB(p-Vector3(7,14,7),Vector3(14,16,14))
		nodes[i].visible = planes.is_empty() or EffectView.intersects(planes,bounds)
		if nodes[i].visible:
			nodes[i].position = p

static func street_fixtures(parent: Node3D, count: int) -> Array[Node3D]:
	var nodes: Array[Node3D] = []
	var bounds := BoxMesh.new()
	bounds.size = Vector3(14,14,14)
	var shaft := ShaderMaterial.new()
	shaft.shader = preload("lighthouse.gdshader")
	shaft.set_shader_parameter("street",true)
	shaft.render_priority = -1
	bounds.material = shaft
	var bulb := SphereMesh.new()
	bulb.radius = 0.22
	bulb.height = 0.36
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = Color("fff3bc")
	bulb.material = glass
	for i in count:
		var fixture := Node3D.new()
		parent.add_child(fixture)
		nodes.append(fixture)
		_part(fixture,bounds,Vector3.DOWN*7)
		_part(fixture,bulb,Vector3.ZERO)
		_halo(fixture,Vector3.ZERO,Vector3(1,0.78,0.44),3.4)
	return nodes

func _add_craft(actor: Level.Moving) -> void:
	# Two hulls use different local origins. Both bows face slightly left
	# of local -Z and share the same width across the front of the skirt.
	var long_bow := actor.bounds.position.z< -6
	bows.append(Vector3(-0.765,-0.12,-7.31) if long_bow else Vector3(-0.495,-0.39,-5.04))
	craft.append(actor)
	var pair := Node3D.new()
	pairs.append(pair)
	add_child(pair)
	for x in [-1.04,1.04]:
		_halo(pair,Vector3(x,0,0),Vector3(1,0.94,0.78),1.68)

func _headlights(view: Transform3D, planes: Array[Plane]) -> void:
	var fronts := PackedVector4Array()
	var axes := PackedVector2Array()
	for i in craft.size():
		var actor := craft[i]
		var pair := pairs[i]
		if not actor.is_visible_in_tree():
			pair.hide()
			continue
		var pose := actor.get_global_transform_interpolated()
		pose.origin = view*pose.origin
		var model := pose*(actor.get_child(0) as Node3D).transform
		var front := model*bows[i]
		var direction := (pose.basis*Vector3(-0.1,0,-1)).slide(Vector3.UP).normalized()
		pair.visible = planes.is_empty() or EffectView.sphere(planes,front+direction*9.5,16)
		if not pair.visible:
			continue
		pair.position = front
		pair.rotation.y = atan2(-direction.x,-direction.z)
		fronts.append(Vector4(front.x,front.y,front.z,1.04))
		axes.append(Vector2(direction.x,direction.z))
	paint.set_shader_parameter("craft_count",fronts.size())
	if fronts.is_empty():
		return
	fronts.resize(4)
	axes.resize(4)
	paint.set_shader_parameter("craft_fronts",fronts)
	paint.set_shader_parameter("craft_axes",axes)

# Clip a widening shaft against all six planes at once. A single axis-
# aligned box around the rotating 1,700 m mesh covers most of the island.
static func _shaft(planes: Array[Plane], a: Vector3, b: Vector3, start: float, end: float) -> bool:
	var first := 0.0
	var last := 1.0
	for plane in planes:
		var d0 := plane.distance_to(a)-start
		var d1 := plane.distance_to(b)-end
		if d0>0 and d1>0:
			return false
		if d0>0:
			first = maxf(first,d0/(d0-d1))
		elif d1>0:
			last = minf(last,d0/(d0-d1))
		if first>last:
			return false
	return true

func _beam_visible(planes: Array[Plane], axis: Vector3) -> bool:
	# lighthouse.gdshader changes aperture after the first 65 metres.
	for side: int in [-1,1]:
		var middle := rotor.position+axis*(side*65)
		var tip := rotor.position+axis*(side*850)
		if _shaft(planes,rotor.position,middle,.9,12.275) or _shaft(planes,middle,tip,12.275,39.75):
			return true
	return false

func _pad(view: Transform3D, clock: float, planes: Array[Plane]) -> void:
	var centre := view*((pad[0]+pad[4])*.5)
	var active := planes.is_empty() or EffectView.sphere(planes,centre,8)
	if active!=pad_active:
		for lamp in lamps:
			lamp.visible = active
		pad_active = active
		if not active:
			var dark := PackedVector4Array()
			dark.resize(8)
			paint.set_shader_parameter("pad_lamps",dark)
	if not active:
		return
	var bulbs := PackedVector4Array()
	for i in pad.size():
		var at := view*pad[i]+Vector3.UP*0.13
		# Alternate the two groups. A short flash followed by a softer decay.
		var phase := fposmod(clock+0.75*(i%2),1.5)
		var energy := 0.10+0.90*(1.0-smoothstep(0.09,0.32,phase))
		lamps[i].position = at
		lamps[i].mesh.material.set_shader_parameter("intensity",1.65*energy)
		bulbs.append(Vector4(at.x,at.y,at.z,energy))
	paint.set_shader_parameter("pad_lamps",bulbs)

func project(view: Transform3D, clock: float, planes: Array[Plane] = []) -> void:
	_headlights(view,planes)
	project_street(fixtures,streets,view,planes)
	_pad(view,clock,planes)
	rotor.position = view*tower
	var angle := TAU*fposmod(clock,ROTATION_SECONDS)/ROTATION_SECONDS
	rotor.rotation.y = PI-angle if reflected else angle
	var axis := rotor.basis.x
	shaft_box.visible = planes.is_empty() or _beam_visible(planes,axis)
	# The terrain shader groups the pad and the beam in one branch.
	if shaft_box.visible or pad_active:
		paint.set_shader_parameter("island_tower",rotor.position)
		paint.set_shader_parameter("island_axis",Vector2(axis.x,axis.z))
	else:
		paint.set_shader_parameter("island_axis",Vector2.ZERO)
