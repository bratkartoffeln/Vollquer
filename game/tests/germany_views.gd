extends SceneTree
## Capture the real Drive chase camera, with the same projection, atlas,
## elevation and lighting as the running game. Use a disposable save.
const Drive = preload("../tracks/drive.gd")
const Course = preload("../classic/germany/course.gd")
const STATIONS := [0,42,96,164,185,224,288,342,424,477,600,690,820,850,866,868,870,874,876,878,884,938,1043,1210,1331,1471,1630,1734,1870,1960,1972,
	2010,2028,2080,2113,2270,2284,2370,2484,2730,2930,3050,3212,3224,3392,3510,3630,3700,3760,4010,
	4129,4172,4362,4414,4554,4610,4750,4794,4937,5194,5263,5380,5500,5660,5708,5776,5840,5965,6100,6174,6304,6472,6640,6680,6752,6816,6880,6968,7064,7136,7192,7240,7304,7432,7632]
var game: Drive
var layout := Course.new()
var directory: String
var prefix: String
var mirror := false
var vehicle := -1
var sample_time := -1.0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		printerr("Godot mit Grafik starten, hinter -- Zielordner und ggf. eigen/nacht/spiegel angeben")
		quit(1)
		return
	root.unfocusable = true
	directory = args[0]
	DirAccess.make_dir_recursive_absolute(directory)
	if "postkarte" in args:
		await postcard()
		return
	mirror = "spiegel" in args
	prefix = ("nacht" if "nacht" in args else ("eigen" if "eigen" in args else "classic"))+("_m" if mirror else "")
	if "banden" in args:
		prefix += "_banden"
	for arg in args:
		if arg.begins_with("zeit="):
			sample_time = float(arg.get_slice("=",1))
		if arg.begins_with("wagen="):
			vehicle = clampi(int(arg.get_slice("=",1)),0,10)
			prefix += "_wagen%d"%vehicle
	await start_drive()
	game.preferences.values.debug_rails = int("banden" in args)
	var sample := []
	for arg in args.slice(1):
		if arg.is_valid_int():
			sample.append(int(arg))
	var full := sample.is_empty()
	if full:
		for i in [0,4]:
			open(i)
			for k in [0,game.level.route.size()/3]:
				await capture("ref_%d_%03d" % [i,k],game.level.nearest_frame(game.level.route[k]))
		sample.assign(STATIONS)
	open(7)
	for d in sample:
		await capture("%04d" % d,layout.frame(d))
	if full or "abzweige" in args:
		for branch in range(1,layout.lengths.size()):
			for part in [0.26,0.5,0.72]:
				await capture("route_%d_%02d" % [branch,roundi(part*100)],layout.frame(layout.lengths[branch]*part,branch))
	if full:
		game.overview = true
		game.camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		game.camera.size = 1460*Course.MAP_SCALE
		game.camera.position = Vector3(-218 if mirror else 218,1100,-450)*Course.MAP_SCALE
		game.camera.rotation = Vector3(-PI/2,0,0)
		await shot("gesamt")
	await close_drive()

func start_drive() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant","classic" if prefix.begins_with("classic") else "eigen")
	cfg.save("user://blitz-views-start.cfg")
	game = Drive.new()
	game.race.save_path = "user://blitz-views.cfg"
	root.add_child(game)
	await process_frame
	game.preferences.values.resolution = 3

func close_drive() -> void:
	game._release_course()
	game.queue_free()
	# Audio drivers mix engine and tyre sounds on their own thread.
	var end := Time.get_ticks_msec()+350
	while Time.get_ticks_msec()<end:
		await process_frame
		OS.delay_msec(8)
	quit()

func open(i: int) -> void:
	var start := Time.get_ticks_msec()
	game.race.config.set_value("night",str(i),prefix.begins_with("nacht"))
	if not game.choose(i,mirror,vehicle+3 if vehicle>=0 else -1):
		push_error("Fehlende Strecke %d" % i)
		quit(1)
		return
	print("Laden ",i," ",Time.get_ticks_msec()-start," ms | statischer Speicher ",OS.get_static_memory_usage()/1048576," MiB")
	game.hud.hide()

func capture(label: String, pose: Transform3D) -> void:
	var heading := pose.basis.get_euler().y
	if game.index==7 and mirror:
		pose.origin.x *= -1
		heading *= -1
	var normal := Vector3.UP
	if game.index==7 and label.is_valid_int() and int(label)>=4136 and int(label)<4152:
		var slope := tan(Course.bridge_angle(game.race.motion_time()))*Course.Y
		pose.origin.y += (int(label)-4136)*Course.MAP_SCALE*slope
		normal = Vector3(slope if mirror else -slope,1,0).normalized()
	game.place_on_road(pose.origin,normal,heading,0)
	game.camera.reset(heading)
	game.camera.ground_y = pose.origin.y
	if game.index==7 and sample_time>=0:
		game.level.clock = sample_time
		game._advance_course(0,false)
	game.car.reset_physics_interpolation()
	await shot(label)

func shot(label: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var buffer := root.get_texture().get_image()
	if buffer.save_png(directory.path_join(prefix+"_"+label+".png"))!=OK:
		quit(1)
	print(label," | ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," draw calls | ",
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," primitives")

# Only our generated landscape is visible on the country card.
func postcard() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	root.msaa_3d = Viewport.MSAA_4X
	RenderingServer.set_default_clear_color(Color("89d3ef"))
	var level := load("res://levels/germany.tscn").instantiate() as Drive.Level
	if not level.prepare(false):
		quit(1)
		return
	level.paint.set_shader_parameter("elevation",Vector2(1.0/Course.Y,0))
	level.paint.set_shader_parameter("mipmaps",true)
	root.add_child(level)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.far = 1400
	cam.fov = 22
	cam.position = Vector3(57,15,28)
	cam.look_at(Vector3(119,4,22))
	var traffic := level.get_node("Attractions") as Drive.Attractions
	traffic.setup_model()
	traffic.enabled = true
	traffic.move(6.6,0)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(872,392,Image.INTERPOLATE_LANCZOS)
	quit(0 if img.save_png(directory.path_join("preview.png"))==OK else 1)
