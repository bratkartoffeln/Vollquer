extends SubViewport
## Daylight. One height map along the vehicle shadow direction.
## Keep it in map coordinates so changing camera elevation costs no redraw.
const Shadows = preload("vehicle_shadows.gd")
const EffectView = preload("effect_view.gd")
const SPAN := 480.0
const CAST := Shadows.SUN*(0.045/0.021)
var stones: Array[MeshInstance3D] = []
var footprints := PackedVector4Array()

static func bake(level, hooks: PackedVector4Array):
	if DisplayServer.get_name()=="headless" or not level.shade or not level.has_node("Terrain"):
		return null
	var sun := new()
	var island: bool = level.course_index==2
	var jungle: bool = level.course_index==3
	var alpine: bool = level.course_index==4
	var iceland: bool = level.course_index==5
	var tokyo: bool = level.course_index==6
	var large := island or jungle or alpine or iceland or tokyo
	var span := 800.0 if large else SPAN
	sun.name = "GoldSun"
	var plants := "GoldVegetation"
	if alpine or iceland or tokyo:
		sun.name = "TokyoSun" if tokyo else ("IcelandSun" if iceland else "AlpineSun")
		plants = "AlpineForest"
		span = 864.0
	elif island:
		sun.name = "IslandSun"
		plants = "IslandPalms"
	elif jungle:
		sun.name = "RuinsSun"
		plants = "RainforestFoliage"
	sun.world_3d = World3D.new()
	# About 20 cm per texel on the larger courses, including thin poles.
	sun.size = Vector2i.ONE*(4096 if large else 2048)
	sun.transparent_bg = true
	sun.render_target_update_mode = UPDATE_ONCE
	var camera := Camera3D.new()
	camera.set_orthogonal(span,0.1,200)
	camera.position.y = 96
	camera.rotation.x = -PI/2
	sun.add_child(camera)
	var height := ShaderMaterial.new()
	height.shader = preload("gold_sun.gdshader")
	height.set_shader_parameter("atlas",level.paint.get_shader_parameter("atlas"))
	if jungle or iceland or tokyo:
		height.set_shader_parameter("tall_terrain",true)
	elif alpine:
		height.set_shader_parameter("alpine",true)
	elif island:
		height.set_shader_parameter("island",true)
	else:
		height.set_shader_parameter("hooks",hooks)
	height.set_shader_parameter("cast_axis",CAST)
	var projection := Basis(Vector3.RIGHT,Vector3(CAST.x,1,CAST.y),Vector3.BACK)
	for path in ["Terrain",plants]:
		var group := level.get_node_or_null(path) as Node3D
		if group:
			sun._casters(group,Transform3D(projection,Vector3.ZERO),height)
	level.add_child(sun)
	level.paint.set_shader_parameter("sun_map",sun.get_texture())
	level.paint.set_shader_parameter("sun_projection",Vector3(CAST.x,CAST.y,1.0/span))
	if large:
		return sun
	sun.footprints.resize(13)
	for actor in level.actors:
		if actor.kind in [152,303] and actor.get_child_count():
			sun.stones.append(actor.get_child(0))
	return sun

# These stones can move. Project soft contact shadows onto the road near
# the driver without having to rebake the static canyon shadow map.
func project_stones(paint: ShaderMaterial, driver: Vector3, view: Transform3D, planes: Array[Plane]) -> void:
	var count := 0
	for model in stones:
		if not model.is_visible_in_tree() or model.global_position.distance_squared_to(driver)>55*55:
			continue
		var pose := model.get_global_transform_interpolated()
		var box := model.mesh.get_aabb()
		var p := pose.origin+pose.basis*box.get_center()*Vector3(1,0.021/0.045,1)
		var radius := 0.25*(box.size.x+box.size.z)
		# stone_shade casts up to 1.65 radii below the rock along CAST.
		var end := p+Vector3(CAST.x,-1,CAST.y)*1.65*radius
		if not EffectView.intersects(planes,view*AABB(p,Vector3.ZERO).expand(end).grow(radius*1.2+.3)):
			continue
		footprints[count] = Vector4(p.x,p.y,p.z,radius)
		count += 1
		if count==footprints.size():
			break
	paint.set_shader_parameter("stone_count",count)
	if count:
		paint.set_shader_parameter("stone_shadows",footprints)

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
