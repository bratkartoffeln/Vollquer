extends Node3D
## Compile in the race viewport. A separate world can select different
## OpenGL variants, leaving a stall on the first tyre smoke or skid.

static var compiled := {}
var pending: Array[Shader] = []

static func prepare(drive) -> void:
	if drive.seat==2 or DisplayServer.get_name()=="headless":
		return
	var view := new()
	view.position = Vector3.FORWARD*10
	view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# Compile only programs used by this course. Never submit the real
	# particle meshes to prime OpenGL, even for the first frame.
	if drive.attractions:
		view._program(preload("../classic/germany/mist.gdshader"))
	if drive.rear_lights:
		# Tyre marks and rear lights are shared by all Eigen courses.
		if not compiled.has(preload("rear_lights.gdshader")):
			view._sample(drive.trails.rubber,false)
		view._program(preload("rear_lights.gdshader"))
		view._program(preload("rear_glow.gdshader"))
		view._program(preload("fire.gdshader"))
		view._program(preload("volume_smoke.gdshader"),true)
		if drive.rear_lights.night:
			view._program(preload("lighthouse.gdshader"))
		if drive.trails.cone_glow or drive.road_flashes:
			view._program(preload("cone_glow.gdshader"))
		if drive.shower or not drive.weather.precipitation.pairs.is_empty():
			view._program(preload("precipitation.gdshader"))
		if drive.weather.precipitation.showers or (drive.shower and drive.shower.flakes.showers):
			view._program(preload("snow_shower.gdshader"),true)
	if view.get_child_count()==0:
		view.free()
		return
	drive.camera.add_child(view)
	RenderingServer.frame_post_draw.connect(view._done,CONNECT_ONE_SHOT)

func _program(shader: Shader, instanced := false) -> void:
	if compiled.has(shader):
		return
	pending.append(shader)
	var paint := ShaderMaterial.new()
	paint.shader = shader
	_sample(paint,instanced)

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
	for shader in pending:
		compiled[shader] = true
	queue_free()
