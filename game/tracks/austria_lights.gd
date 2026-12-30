extends Node3D
## Eigen at night. The Austrian atlas uses several different glass palettes.
const Level = preload("level.gd")
const EffectView = preload("effect_view.gd")
const LANTERN := 147
const CABIN := 122
var houses := AlpineWindows.new()
var lanterns := PackedVector3Array()
var cabins: Array[Level.Moving] = []
var paint: ShaderMaterial

class AlpineWindows extends "house_lights.gd":
	func _init() -> void:
		grid_side = 48 # The village extends past x = -300.
		windows = {
			13:[Rect2i(25,20,13,25)],
			15:[Rect2i(18,18,12,18),Rect2i(36,18,12,18)],
			41:[Rect2i(28,19,9,23)],
			73:[Rect2i(12,16,17,19),Rect2i(34,16,17,19)],
			74:[Rect2i(12,26,17,20),Rect2i(34,26,17,20)],
			84:[Rect2i(26,24,11,17)],
			85:[Rect2i(27,23,9,14)],
			88:[Rect2i(24,18,14,17)],
			97:[Rect2i(17,35,9,9),Rect2i(38,35,9,9)],
			98:[Rect2i(17,35,9,9),Rect2i(38,35,9,9)],
			100:[Rect2i(28,25,9,20)],
			102:[Rect2i(27,24,9,21)],
			109:[Rect2i(49,33,9,10)],
			110:[Rect2i(6,33,9,10)],
			112:[Rect2i(26,31,11,16)],
			113:[Rect2i(27,31,11,16)],
			117:[Rect2i(26,26,11,16)],
			199:[Rect2i(27,20,9,12)]
		}
		for id in [25,26,40]:
			windows[id] = [Rect2i(30,19,9,23)]
		for id in [27,42]:
			windows[id] = [Rect2i(25,19,9,23)]
		for id in [43,56,68,83,96,115]:
			windows[id] = [Rect2i(27,22,11,17)]
		for id in [44,162,163]:
			windows[id] = [Rect2i(16,35,9,9),Rect2i(39,35,9,9)]
		for id in [64,80,81]:
			windows[id] = [Rect2i(27,37,11,16)]
		for id in [67,82]:
			windows[id] = [Rect2i(26,37,11,16)]
		for id in [69,70]:
			windows[id] = [Rect2i(27,21,9,14)]
		for id in [72,103,116,118]:
			windows[id] = [Rect2i(27,26,11,16)]
		for id in [86,87]:
			windows[id] = [Rect2i(27,28,9,14)]

	func _glass(id: int, p: Vector2i, pixel: Color) -> bool:
		# Narrow wooden bars have nearly the same colour as the panes.
		if id in [73,74]:
			return p.x not in [20,42] and p.y!=(25 if id==73 else 36)
		for rect: Rect2i in windows[id]:
			if rect.size.x==9 and p.x==rect.get_center().x:
				return false
		return pixel.r8+pixel.g8+pixel.b8<285

	func _mask(atlas: Image) -> Image:
		var mask := super._mask(atlas)
		transit_mask(mask)
		mask.generate_mipmaps()
		return mask

	static func transit_mask(mask: Image) -> void:
		var scale := mask.get_width()>>10
		var offset := Vector2i(LANTERN%16,LANTERN>>4)*64
		mask.fill_rect(Rect2i((offset+Vector2i(0,3))*scale,Vector2i(64,57)*scale),Color(0.94,0,0))
		# Only the upper half of the red cabin is glazed.
		offset = Vector2i(CABIN%16,CABIN>>4)*64
		for x in [3,18,33,49]:
			mask.fill_rect(Rect2i((offset+Vector2i(x,6))*scale,Vector2i(12,24)*scale),Color(0.77,0,0))

	func bind(material: ShaderMaterial) -> void:
		if material.get_shader_parameter("facade_atlas")==null:
			super.bind(material)
			return
		material.set_shader_parameter("window_grid",ImageTexture.create_from_image(_grid()))
		material.set_shader_parameter("houses",true)

func setup(level: Level) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	paint = level.paint
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	# Subdivision appends new triangles after the original window and lamp faces.
	var count := level.layers.faces*3 if level.layers else points.size()
	for i in range(0,count,3):
		var tile := Vector2i(uv[i]*16)
		houses.face(tile,terrain.transform,points,uv,i)
		if tile.x+tile.y*16==LANTERN:
			# The three glass triangles meet at the top of the post.
			var base := terrain.transform*points[i+2]
			if not lanterns.has(base):
				lanterns.append(base)
	for actor in level.actors:
		if actor.kind==200:
			cabins.append(actor)
	var quad := QuadMesh.new()
	var halo := ShaderMaterial.new()
	halo.shader = preload("rear_glow.gdshader")
	halo.set_shader_parameter("colour",Vector3(1,0.72,0.35))
	halo.set_shader_parameter("omni",true)
	halo.set_shader_parameter("diameter",4.4)
	halo.set_shader_parameter("intensity",0.48)
	quad.material = halo
	for i in lanterns.size():
		lanterns[i].y += 0.34
		var point := lanterns[i]
		# An empty pane and an angle outside [-PI,PI] denote radial light.
		houses.lamps.append(Vector4(point.x,point.y,point.z,10))
		houses.panes.append(Rect2())
		var glow := MeshInstance3D.new()
		glow.mesh = quad
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.extra_cull_margin = 2.2
		add_child(glow)
	houses.bind(paint)

func project(view: Transform3D, overview: bool, planes: Array[Plane] = []) -> void:
	visible = not overview
	if overview:
		return
	for i in lanterns.size():
		var point := view*lanterns[i]
		var glow := get_child(i) as MeshInstance3D
		glow.visible = planes.is_empty() or EffectView.sphere(planes,point,2.2)
		if glow.visible:
			glow.position = point
	var lights := PackedVector4Array()
	for cabin in cabins:
		# The window band sits 0.6 map units below the cable pivot.
		# Local height is restored only once, as in Moving.setup_model.
		var pose := cabin.get_global_transform_interpolated()
		var centre := view*pose.origin-pose.basis.y*0.6*Level.SurfaceGrid.XZ/Level.SurfaceGrid.Y
		# The cabin light in windows.gdshaderinc also reaches the snow below.
		var pool := AABB(centre-Vector3(7,16,7),Vector3(14,19,14))
		var lit := cabin.is_visible_in_tree() and (planes.is_empty() or EffectView.intersects(planes,pool))
		lights.append(Vector4(centre.x,centre.y,centre.z,float(lit)))
	if lights.size()==2:
		paint.set_shader_parameter("cabins",lights)
