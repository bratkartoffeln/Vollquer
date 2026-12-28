extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const HD = preload("../tracks/hd.gd")

func run() -> void:
	check(not HD.enabled("classic",Vector2i(1920,1080)),"Classic bleibt unverändert")
	check(not HD.enabled("eigen",Vector2i(800,600)),"Grenze 800 × 600")
	check(HD.enabled("eigen",Vector2i(1280,720)),"HD ab 720p")
	var preview := preload("../classic/showroom.gd").new()
	root.add_child(preview)
	preview.setup()
	preview.set_hd(true)
	var paint_preview := preview.cars[0].material_override as ShaderMaterial
	check(paint_preview.get_shader_parameter("skin")==preview.hd_skin and preview.hd_skin!=null,"HD-Vorschau")
	preview.set_hd(false)
	check(paint_preview.get_shader_parameter("skin")==load("res://assets/menu/Menucar.png"),"Originalvorschau")
	preview.free()
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant","eigen")
	cfg.save("user://hd-start.cfg")
	var game := Drive.new()
	game.race.save_path = "user://hd.cfg"
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	for i in 7:
		game.race.config.set_value("night",str(i),true)
		game.preferences.values.resolution = 2
		check(game.choose(i,i%2==1),"Original laden")
		var paint := game.level.paint
		check(paint.get_shader_parameter("hd_road")==null,"Originalatlas bei 800 × 600")
		var mask := paint.get_shader_parameter("window_mask") as Texture2D
		var grid := paint.get_shader_parameter("window_grid") as Texture2D
		game.preferences.values.resolution = 3
		game.preferences.values.mipmap = i%2
		check(game.choose(i,i%2==1),"HD laden")
		paint = game.level.paint
		var road := paint.get_shader_parameter("hd_road") as Texture2D
		var cars := paint.get_shader_parameter("hd_cars") as Texture2D
		var original := paint.get_shader_parameter("atlas") as Texture2D
		check(road and road.get_size()==original.get_size()*HD.SCALE,"HD-Strecke "+str(i))
		check(cars and cars.get_size()==game.fleet.car_atlas.get_size()*HD.SCALE,"HD-Fahrzeuge")
		check(paint.get_shader_parameter("hd_course")==i,"Materialauswahl")
		for pair in [["window_mask",mask],["window_grid",grid]]:
			var hd := paint.get_shader_parameter(pair[0]) as Texture2D
			var old := pair[1] as Texture2D
			check(hd and old and hd.get_image().get_data()==old.get_image().get_data(),"Fenster und Projektion "+str(i)+" "+pair[0])
		print("HD ",i," ",road.get_size() if road else Vector2.ZERO)
		await process_frame
	game.race.config.set_value("night","0",false)
	game.preferences.values.resolution = 5
	check(game.choose(0) and not game.rear_lights.night and game.level.paint.get_shader_parameter("hd_course")==0,"Full HD am Tag")
	game.queue_free()
	await process_frame
	print("HD-Texturen | Fehler ",failures)
	quit(1 if failures else 0)
