extends SubViewport
## Gold Rush daylight. One height map along the vehicle shadow direction.
## Keep it in map coordinates so changing camera elevation costs no redraw.
const Shadows = preload("vehicle_shadows.gd")
const SPAN := 480.0
const CAST := Shadows.SUN*(0.045/0.021)

static func bake(level, hooks: PackedVector4Array) -> void:
	if DisplayServer.get_name()=="headless" or not level.shade or not level.has_node("Terrain"):
		return
	var sun := new()
	sun.name = "GoldSun"
	sun.world_3d = World3D.new()
	sun.size = Vector2i(2048,2048)
	sun.transparent_bg = true
	sun.render_target_update_mode = UPDATE_ONCE
	var camera := Camera3D.new()
	camera.set_orthogonal(SPAN,0.1,200)
	camera.position.y = 96
	camera.rotation.x = -PI/2
	sun.add_child(camera)
	var height := ShaderMaterial.new()
	height.shader = preload("gold_sun.gdshader")
	height.set_shader_parameter("atlas",level.paint.get_shader_parameter("atlas"))
	height.set_shader_parameter("hooks",hooks)
	height.set_shader_parameter("cast_axis",CAST)
	var projection := Basis(Vector3.RIGHT,Vector3(CAST.x,1,CAST.y),Vector3.BACK)
	for path in ["Terrain","GoldVegetation"]:
		var group := level.get_node_or_null(path) as Node3D
		if group:
			sun._casters(group,Transform3D(projection,Vector3.ZERO),height)
	level.add_child(sun)
	level.paint.set_shader_parameter("sun_map",sun.get_texture())
	level.paint.set_shader_parameter("sun_projection",Vector3(CAST.x,CAST.y,1.0/SPAN))

func _casters(source: Node3D, parent: Transform3D, height: ShaderMaterial) -> void:
	var pose := parent*source.transform
	if source is MeshInstance3D and source.mesh:
		var caster := MeshInstance3D.new()
		caster.mesh = source.mesh
		caster.transform = pose
		caster.material_override = height
		caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(caster)
	for child in source.get_children():
		if child is Node3D:
			_casters(child,pose,height)
