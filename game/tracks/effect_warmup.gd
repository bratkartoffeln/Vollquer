extends Node3D
## Compile in the race viewport. A separate world can select different
## OpenGL variants, leaving a stall on the first tyre smoke or skid.

static var ready_for_race := false

static func prepare(camera: Camera3D, rubber: Material) -> void:
	if ready_for_race or DisplayServer.get_name()=="headless":
		return
	var view := new()
	view.position = Vector3.FORWARD*10
	view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	view._sample(rubber,false)
	for shader: Shader in [preload("rear_lights.gdshader"),preload("rear_glow.gdshader"),
			preload("fire.gdshader"),preload("cone_glow.gdshader"),preload("precipitation.gdshader"),
			preload("lighthouse.gdshader"),preload("snow_shower.gdshader"),preload("volume_smoke.gdshader")]:
		var paint := ShaderMaterial.new()
		paint.shader = shader
		view._sample(paint,shader==preload("snow_shower.gdshader") or shader==preload("volume_smoke.gdshader"))
	camera.add_child(view)
	RenderingServer.frame_post_draw.connect(view._done,CONNECT_ONE_SHOT)

func _sample(paint: Material, instanced: bool) -> void:
	# Identical vertices submit a draw with no covered pixels. The explicit
	# bounds keep the renderer from culling the zero-area triangle.
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
	mesh.surface_set_color(Color.TRANSPARENT)
	mesh.surface_set_uv(Vector2.ZERO)
	mesh.surface_set_uv2(Vector2.ZERO)
	for i in 3:
		mesh.surface_add_vertex(Vector3.ZERO)
	mesh.surface_end()
	var sample: GeometryInstance3D
	if instanced:
		var batch := MultiMeshInstance3D.new()
		var copies := MultiMesh.new()
		copies.transform_format = MultiMesh.TRANSFORM_3D
		copies.use_colors = true
		copies.use_custom_data = true
		copies.mesh = mesh
		copies.instance_count = 1
		copies.set_instance_transform(0,Transform3D.IDENTITY)
		batch.multimesh = copies
		sample = batch
	else:
		var part := MeshInstance3D.new()
		part.mesh = mesh
		sample = part
	sample.custom_aabb = AABB(-Vector3.ONE,Vector3.ONE*2)
	sample.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sample)

func _done() -> void:
	ready_for_race = true
	queue_free()
