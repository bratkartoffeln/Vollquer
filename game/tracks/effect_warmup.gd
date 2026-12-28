extends SubViewport
## OpenGL compiles a shader on its first draw. Exercise the race effects
## once in a tiny separate world before the first boost or weather change.
static var ready_for_race := false

static func prepare(host: Node, rubber: Material) -> void:
	if ready_for_race or DisplayServer.get_name()=="headless":
		return
	var view := new()
	view.size = Vector2i(4,4)
	view.world_3d = World3D.new()
	view.msaa_3d = host.get_viewport().msaa_3d
	view.render_target_update_mode = UPDATE_ONCE
	view.add_child(Camera3D.new())
	view._sample(rubber,false)
	for shader: Shader in [preload("rear_lights.gdshader"),preload("rear_glow.gdshader"),
			preload("fire.gdshader"),preload("precipitation.gdshader"),preload("lighthouse.gdshader"),
			preload("snow_shower.gdshader"),preload("volume_smoke.gdshader")]:
		var paint := ShaderMaterial.new()
		paint.shader = shader
		view._sample(paint,shader==preload("snow_shower.gdshader") or shader==preload("volume_smoke.gdshader"))
	host.add_child(view)
	RenderingServer.frame_post_draw.connect(view._done,CONNECT_ONE_SHOT)

func _sample(paint: Material, instanced: bool) -> void:
	var quad := QuadMesh.new()
	quad.material = paint
	if instanced:
		var batch := MultiMeshInstance3D.new()
		var copies := MultiMesh.new()
		copies.transform_format = MultiMesh.TRANSFORM_3D
		copies.mesh = quad
		copies.instance_count = 1
		copies.set_instance_transform(0,Transform3D(Basis.IDENTITY,Vector3.FORWARD))
		batch.multimesh = copies
		add_child(batch)
	else:
		var sample := MeshInstance3D.new()
		sample.mesh = quad
		sample.position = Vector3.FORWARD
		add_child(sample)

func _done() -> void:
	ready_for_race = true
	queue_free()
