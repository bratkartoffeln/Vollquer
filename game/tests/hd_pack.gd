extends "res://tests/native.gd"
const HD = preload("../tracks/hd.gd")

func picture(label: String) -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or DisplayServer.get_name()=="headless":
		return
	for i in 5:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(960,540)
	img.save_png(args[0]+"-"+label+".png")

func run() -> void:
	for folder: String in ["res://assets/","res://assets/menu/"]:
		for file in DirAccess.get_files_at(folder):
			if file.ends_with(".png"):
				var key := folder.trim_prefix("res://assets/")+file.get_basename()
				check(HD.fetch(key)!=null,"HD-Datei "+key)
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant","eigen")
	cfg.save("user://pack-start.cfg")
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = "user://pack.cfg"
	game.play_intro = false
	root.add_child(game)
	var menu := game.front
	var panel := game.hud.panel
	game.preferences.values.resolution = 3
	menu.update_resolution()
	check(menu.images.front==HD.fetch("menu/front"),"HD-Menü")
	await picture("menu")
	menu.choose_car(0)
	check(menu.preview.hd_skin==HD.fetch("menu/Menucar"),"HD-Vorschau")
	await picture("car")
	game.race.unlock = 3
	keypress(KEY_ENTER)
	menu.row = 6
	menu.queue_redraw()
	await picture("maps")
	game.race.track = 0
	game.race.config.set_value("night","0",false)
	game.go(false)
	game.set_physics_process(false)
	var paint := game.level.paint
	check(paint.get_shader_parameter("hd_road")==HD.fetch("canada"),"Gerenderte Strecke")
	check(paint.get_shader_parameter("hd_cars")==HD.fetch("cars"),"Gerenderte Wagen")
	check(game.level.shade.get_shader_parameter("indices")==HD.fetch("canada_layers"),"Palettenebene")
	check(game.hud.minimap.hd_sheet==HD.fetch("menu/Trk_spr"),"Minimap")
	check(panel.masks==HD.fetch("masks") and panel.sheet==HD.fetch("panel"),"Instrumente")
	check(game.trails.masks==HD.fetch("particles") and game.splashes.strip==HD.fetch("splash"),"Effekte")
	game.race.light = 2
	game.race.countdown = game.race.duration*0.2
	game.race.queue_redraw()
	await picture("grid")
	game.preferences.values.resolution = 2
	menu.update_resolution()
	check(game.choose(0),"Zurück zu 800 × 600")
	check(game.level.paint.get_shader_parameter("hd_road")==null,"Kein HD unterhalb der Grenze")
	check(game.hud.minimap.hd_sheet==null and panel.sheet.get_width()==1024,"Originalanzeigen")
	check(game.trails.masks.get_width()==256 and game.splashes.strip.get_width()==64,"Originaleffekte")
	check(menu.images.front.get_width()==320,"Originalmenü")
	game.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(350)
		await process_frame
	print("HD-Paket | Fehler ",failures)
	quit(1 if failures else 0)
