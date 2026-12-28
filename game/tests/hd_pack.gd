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
	check(menu.separate_buttons() and menu.hd and menu.Lettering.atlas.get_width()==2048,"Vektorschrift geladen")
	await picture("menu")
	game.preferences.values.resolution = 5
	menu.update_resolution()
	check(menu.hd and menu.get_viewport().size==Vector2i(1920,1080),"HD-Menü in Full HD")
	await picture("full")
	game.preferences.values.resolution = 3
	menu.update_resolution()
	menu.page = menu.OPTIONS
	for section in [menu.Options.LIST,menu.Options.GAME,menu.Options.GRAPHICS,menu.Options.SOUND,menu.Options.PLAYER,menu.Options.KEYS]:
		menu.options.open(section)
		await picture("options"+str(section))
	menu.page = menu.RECORDS
	menu.row = 0
	await picture("records")
	menu.page = menu.NETWORK
	await picture("network")
	menu.page = menu.QUIT
	await picture("quit")
	menu.page = menu.HOME
	menu.row = 0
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
	check(game.hud.minimap.hd and menu.Minimap.artwork(0).get_width()==920,"Minimap")
	check(panel.masks==HD.fetch("masks") and panel.sheet==HD.fetch("panel"),"Instrumente")
	check(game.trails.masks==HD.fetch("particles") and game.splashes.strip==HD.fetch("splash"),"Effekte")
	game.race.light = 2
	game.race.countdown = game.race.duration*0.2
	game.race.queue_redraw()
	await picture("grid")
	check(panel.hd and panel.paint.get_shader_parameter("lettering")==menu.Lettering.atlas,"HD-Instrumente")
	game.race.state = Race.PAUSED
	panel.board.pause_row = 1
	panel.queue_redraw()
	await picture("pause")
	game.set_process(false)
	game.race.light = -1
	game.race.queue_redraw()
	panel.board.pause_row = -1
	panel.board.field = game.race.field
	panel.board.age = 10
	panel.board.scores = [12,10,8,6,4,2]
	panel.queue_redraw()
	await picture("results")
	panel.board.ranking = [0,1,2,3,4,5]
	panel.board.prepare_duel_final(0,game.preferences.art,PackedStringArray(["AN1","PL2"]))
	panel.queue_redraw()
	await picture("duel")
	panel.board.duel_final = null
	panel.board.field = null
	panel.warning = 15
	panel.lap_notice = true
	panel.energy = 55
	panel.speed = 128
	panel.queue_redraw()
	await picture("wrong")
	panel.warning = 1
	panel.queue_redraw()
	await picture("turn")
	panel.board.scores = []
	game.set_process(true)
	game.race.state = Race.GRID
	game.preferences.values.resolution = 2
	menu.update_resolution()
	check(game.choose(0),"Zurück zu 800 × 600")
	check(game.level.paint.get_shader_parameter("hd_road")==null,"Kein HD unterhalb der Grenze")
	check(not game.hud.minimap.hd and panel.sheet.get_width()==1024,"Originalanzeigen")
	check(game.trails.masks.get_width()==256 and game.splashes.strip.get_width()==64,"Originaleffekte")
	check(not panel.hd and not panel.pursuit.hd,"Originalinstrumente")
	check(menu.separate_buttons() and not menu.hd and menu.images.front.get_width()==320,"Originalmenü")
	game.queue_free()
	await process_frame
	cfg.set_value("start","variant","classic")
	cfg.save("user://pack-start.cfg")
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = "user://pack.cfg"
	game.play_intro = false
	root.add_child(game)
	game.preferences.values.resolution = 5
	game.front.update_resolution()
	check(game.variants.active=="classic" and not game.front.separate_buttons() and not game.front.hd and game.front.images.front.get_width()==320,"Classic in Full HD")
	await picture("classic")
	check(game.choose(0) and not game.hud.panel.hd and game.hud.panel.board.hd_results==null,"Classic HUD in Full HD")
	game.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(350)
		await process_frame
	print("HD-Paket | Fehler ",failures)
	quit(1 if failures else 0)
