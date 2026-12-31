extends Node3D
## Compile in the race viewport. A separate world can select different
## OpenGL variants, leaving a stall on the first tyre smoke or skid.

static var compiled := {}
var pending: Array[Shader] = []

static func course(drive, index: int) -> void:
	var view := new()
	var terrain := preload("level.gd").terrain_program(index,false,drive.night_course(index))
	view._program(terrain)
	# Autobahnland also draws scenery in instanced batches.
	if index==preload("level.gd").GERMANY:
		view._program(terrain,true)
	_submit(view,drive,false)

static func startup(drive) -> void:
	# Submit only shared programs with the first normal window draw. The
	# intro is still on its opening black frame, before playback starts.
	if DisplayServer.get_name()=="headless" or drive.get_viewport().disable_3d or not drive.camera.is_current():
		return
	var common := preload("volume_smoke.gdshader") if drive.rear_lights else preload("level.gd").CLASSIC_TERRAIN
	if compiled.has(common):
		return
	var view := new()
	if drive.rear_lights:
		drive.trails.prepare_volume()
	elif drive.variants.active=="classic":
		view._program(preload("level.gd").CLASSIC_TERRAIN)
	view._common(drive.trails)
	_submit(view,drive,false)

func _common(trails) -> void:
	# All courses can have a skid, impact or boost on the first corner.
	if not compiled.has(preload("fire.gdshader")):
		_sample(trails.rubber,false)
	_program(preload("fire.gdshader"))
	_program(preload("spark.gdshader"))
	_program(preload("shade.gdshader"))
	# Classic also has brake lamps on the opponents. These first appear
	# after the grid, when the first driver touches the brake.
	_program(preload("rear_lights.gdshader"))
	_program(preload("rear_glow.gdshader"))
	if not trails.volume:
		return
	var smoke := preload("volume_smoke.gdshader")
	if not compiled.has(smoke):
		pending.append(smoke)
		# The box and its density texture select a different OpenGL
		# variant than a flat triangle at the first launch.
		_instance(trails.volume.multimesh.mesh,true)

static func prepare(drive) -> void:
	if drive.seat==2 or DisplayServer.get_name()=="headless":
		return
	var view := new()
	view._common(drive.trails)
	# Compile only programs used by this course, without emitting particles.
	if drive.attractions:
		view._program(preload("../classic/germany/mist.gdshader"))
	# The village lights first enter the frustum on the avalanche approach.
	if drive.level.has_node("AlpineChristmas"):
		view._program(preload("alpine_christmas.gdshader"))
	if drive.rear_lights and drive.rear_lights.night:
		view._program(preload("lighthouse.gdshader"))
	if drive.trails.cone_glow or drive.road_flashes:
		view._program(preload("cone_glow.gdshader"))
	if drive.shower or not drive.weather.precipitation.pairs.is_empty():
		view._program(preload("precipitation.gdshader"))
	if drive.weather.precipitation.showers or (drive.shower and drive.shower.flakes.showers):
		view._program(preload("snow_shower.gdshader"),true)
	_submit(view,drive,true)

static func _submit(view, drive, loading: bool) -> void:
	if view.get_child_count()==0:
		view.free()
		return
	if loading:
		drive.loading.effects()
	view.position = Vector3.FORWARD*10
	view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	drive.camera.add_child(view)
	RenderingServer.frame_post_draw.connect(view._done.bind(loading),CONNECT_ONE_SHOT)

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
	if instanced:
		_instance(mesh,false)
		return
	var sample := MeshInstance3D.new()
	sample.mesh = mesh
	sample.custom_aabb = AABB(-Vector3.ONE,Vector3.ONE*2)
	sample.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sample)

func _instance(mesh: Mesh, smoke: bool) -> void:
	var batch := MultiMeshInstance3D.new()
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.use_colors = true
	copies.use_custom_data = true
	copies.mesh = mesh
	copies.instance_count = 1
	# The smoke shader inverts this transform. Keep the box non-singular
	# and transparent, and leave the live simulation's instances untouched.
	copies.set_instance_transform(0,Transform3D.IDENTITY.scaled(Vector3.ONE*.005) if smoke else Transform3D.IDENTITY)
	copies.set_instance_custom_data(0,Color.TRANSPARENT)
	batch.multimesh = copies
	if not smoke:
		batch.custom_aabb = AABB(-Vector3.ONE,Vector3.ONE*2)
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

func _done(loading: bool) -> void:
	# A direct race start may disable 3D before the first menu frame.
	if not get_viewport().disable_3d:
		for shader in pending:
			compiled[shader] = true
	# Loading forces a draw. The first regular frame can use a different
	# viewport scale (and OpenGL tonemapping variant). Keep the invisible
	# samples for that frame without forcing another buffer swap.
	if loading:
		RenderingServer.frame_post_draw.connect(queue_free,CONNECT_ONE_SHOT)
	else:
		queue_free()
