extends "res://tests/course.gd"
## Verify the imported table data, actor materials and a complete wave cycle.
const Drive = preload("../tracks/drive.gd")
const Level = preload("../tracks/level.gd")
const COUNTS := [24,381,925,782,404,119,959]
const CYCLES := [4,8,16,56,1,4,1]
const POINTS := [Vector3(-36,-3,172),Vector3.ZERO,Vector3(-229,-38,76),Vector3(40,0,-162),
	Vector3(-142,2,-185),Vector3(-3,7,-141),Vector3(-51,-2,-189)]
var drive: Drive

func verify(index: int, layers: Level.Layers) -> void:
	var count := 0
	for ids in layers.groups.values():
		count += ids.size()
	check(count==COUNTS[index],"Schattierte Dreiecke %d" % index)
	check(layers.frames.get_height()==CYCLES[index],"Bildfolge %d" % index)
	check(layers.frame_at(CYCLES[index]*layers.ticks_per_frame/36.0)==0,"Wiederholung")
	if index==0:
		check(layers.colors.get_pixel(0,213).is_equal_approx(Color8(255,224,0)),"Feuer statt roter Systemfarbe")
		check(layers.colors.get_pixel(255,213).is_equal_approx(Color8(255,224,0)),"Deckender Feuerkern")
		check(layers.colors.get_pixel(0,220)!=layers.colors.get_pixel(255,220),"Durchscheinender Rand")
	if index==1:
		check(layers.ticks_per_frame==20,"USA-Intervall")
	if index==2:
		check(layers.ticks_per_frame==2 and layers.frame_at(1.0)==2,"18 Wasserbilder pro Sekunde")
		check(layers.colors.get_pixel(104,46).is_equal_approx(Color8(3,63,75)),"SHD über Blau")
		var tiles := layers.frames.get_data()
		var seen := {}
		for i in 16:
			var at := (16+6+layers.frames.get_width()*i)*2
			seen[tiles[at]+tiles[at+1]*16] = true
		check(seen.size()==16,"Alle Karibikbilder")

func picture(index: int) -> void:
	var level := drive.level
	var point: Vector3 = POINTS[index]
	if index==1:
		for actor in level.actors:
			if actor.kind==302:
				point = actor.position
				var mesh: Mesh = actor.get_child(0).mesh
				check(mesh.get_surface_count()==2 and mesh.surface_get_material(1)==level.shade
					and mesh.surface_get_array_index_len(1)==124*3 and mesh.surface_get_array_index_len(0)==6,
					"Tornado mit zwei Kontaktflächen und 124 schattierten Dreiecken")
	level.paint.set_shader_parameter("overview",true)
	drive.camera.position = point+Vector3(8,21,14)
	drive.camera.look_at(point)
	drive.camera.reset_physics_interpolation()
	var images := {}
	for i in 17 if index==2 else 1:
		level.clock = i*level.layers.ticks_per_frame/36.0
		level.update_layers()
		await process_frame
		RenderingServer.force_draw()
		var view := root.get_texture().get_image()
		if i==0:
			check(view.save_png(folder.path_join("lagen-%d.png" % index))==OK,"Bild")
		if index==2:
			var id := hash(view.get_data())
			if i==16:
				check(images.get(id,-1)==0,"Welle wieder am Anfang")
			images[id] = i
	if index==2:
		check(images.size()==16,"16 unterschiedliche Renderbilder, gesehen %d" % images.size())

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	drive.set_physics_process(false)
	drive.set_process(false)
	drive.hud.hide()
	for mirror in [false,true]:
		for i in 7:
			check(drive.choose(i,mirror),"Strecke")
			drive.car.hide()
			var level := drive.level
			var layers := level.layers
			if not Level.native() and DisplayServer.get_name()=="headless":
				layers = Level.Layers.new()
				check(layers.read(Level.path(i).get_basename()+".vqs"),"Tabellen")
			else:
				check(level.shade!=null,"Material %d" % i)
				var fire := drive.trails.flashes
				check(fire!=null and fire.get_shader_parameter("shades")==level.shade.get_shader_parameter("shades"),"Effekttabelle %d" % i)
			if not layers:
				continue
			verify(i,layers)
			if not folder.is_empty() and not mirror:
				await picture(i)
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("Schattierung | Fehler ",failures)
	quit(1 if failures else 0)
