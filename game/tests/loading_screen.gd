extends "res://tests/native.gd"
## Optional: -- /tmp/ladebilder saves one intermediate frame per start.
const Loading = preload("../classic/course_loading.gd")
const Warmup = preload("../tracks/effect_warmup.gd")
var steps: Array[int] = []
var screenshot: Image

func run() -> void:
	if DisplayServer.get_name()=="headless":
		print("Ladeanzeige | Grafiktest ohne Bildausgabe übersprungen")
		quit()
		return
	if Main.Level.course_count()!=8:
		printerr("Ladeanzeige benötigt das konvertierte Projekt mit allen acht Strecken")
		quit(1)
		return
	root.unfocusable = true
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
		if DirAccess.make_dir_recursive_absolute(folder)!=OK:
			printerr("Bildordner nicht verfügbar | ",folder)
			quit(1)
			return
	for variant in ["classic","eigen"]:
		await solo(variant)
	var pair := load("res://classic/duel.tscn").instantiate() as Duel
	set_meta("duel",[0,0,1,3,true,2,Race.SINGLE])
	exercise(pair,0,"duell-canada",root.add_child.bind(pair))
	remove_meta("duel")
	check(pair.players.size()==2,"Beide Ansichten nach dem Laden")
	await RenderingServer.frame_post_draw
	pair.queue_free()
	await create_timer(.35).timeout
	print("Ladeanzeige | Fehler ",failures)
	quit(1 if failures else 0)

func solo(variant: String) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant",variant)
	cfg.set_value("start","intro",false)
	check(cfg.save("user://loading-screen-start.cfg")==OK,"Testprofil")
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = "user://loading-screen.cfg"
	root.add_child(game)
	check(game.variants.active==variant,"Variante "+variant)
	game.preferences.values.resolution = 3
	game.front.update_resolution()
	await RenderingServer.frame_post_draw
	var common := Main.Level.CLASSIC_TERRAIN if variant=="classic" else preload("../tracks/volume_smoke.gdshader")
	check(not game.variants.intro and game.front.visible and not game.front.intro,"Direkt ins Menü "+variant)
	check(Warmup.compiled.has(common) and Warmup.compiled.has(preload("../tracks/spark.gdshader")),
		"Gemeinsame Grafik ohne Intro "+variant)
	check(Warmup.compiled.has(preload("../tracks/rear_lights.gdshader")) and Warmup.compiled.has(preload("../tracks/rear_glow.gdshader")),
		"Bremslichter vor der ersten Kurve "+variant)
	if variant=="classic":
		check(not Warmup.compiled.has(preload("../tracks/volume_smoke.gdshader")),"Kein Eigen-Rauch in Classic")
	game.race.mode = Race.SINGLE
	game.race.skill = 2
	for index in Main.Level.course_count():
		# Every course gets a race in one variant and a free drive in the other.
		var free_mode := index%2==int(variant=="eigen")
		var title := "%s-%s-%s" % [variant,Main.Level.FILES[index],"frei" if free_mode else "rennen"]
		game.race.track = index
		game.front.page = Main.Menu.COURSES
		game.front.row = index
		game.front.free_mode = free_mode
		await process_frame
		# A restart can begin during a physics tick with a cached scene.
		var cached: PackedScene
		if index==1:
			cached = load(Main.Level.path(index))
			await physics_frame
			check(cached!=null,"Vorgeladene Strecke "+title)
		exercise(game,index,title,game.go.bind(free_mode))
		check(game.index==index and game.race.state==(Race.FREE if free_mode else Race.GRID),"Start "+title)
		await RenderingServer.frame_post_draw
		check(not game.front.visible and game.hud.visible,"Freie Sicht "+title)
		game.enter_menu()
	game.queue_free()
	await process_frame

func exercise(host: Node, index: int, title: String, start: Callable) -> void:
	steps.clear()
	screenshot = null
	var was_disabled := root.disable_3d
	var observe := sample.bind(host,index,title)
	RenderingServer.frame_post_draw.connect(observe)
	start.call()
	RenderingServer.frame_post_draw.disconnect(observe)
	var loading: Loading = host.loading
	check(not loading.active and not loading.visible,"Ladeanzeige ausgeblendet "+title)
	check(root.disable_3d==was_disabled,"3D-Ausgabe wiederhergestellt "+title)
	check(steps.size()>=4 and steps[0]==0 and Loading.GRAPHICS in steps and steps[-1]==100,"Ladephasen bis zum ersten 3D-Bild "+title)
	if title=="classic-germany-rennen":
		check(steps[-2]==Loading.EFFECTS,"Erstes 3D-Bild vor dem Sprühnebel")
		check(Warmup.compiled.has(preload("../tracks/cone_glow.gdshader")) and Warmup.compiled.has(preload("../tracks/precipitation.gdshader")),
			"Warnleuchten und Niederschlag auch in Classic")
	print(title," | ",steps)
	if not folder.is_empty():
		check(screenshot!=null and screenshot.save_png(folder.path_join(title+".png"))==OK,"Bild "+title)
		if screenshot:
			# Check the first gold segment in window coordinates. An interpolated
			# canvas transform can otherwise leave the HUD visible around it.
			var pixel := Vector2(screenshot.get_size())*Vector2(96,144)/Loading.SCREEN.size
			var ink := screenshot.get_pixelv(Vector2i(pixel))
			check(ink.r>.85 and ink.g>.6 and ink.b<.3,"Balken in Fenstergröße "+title)
			if title.begins_with("classic-"):
				var scale_by := Vector2(screenshot.get_size())/Loading.SCREEN.size
				var background := screenshot.get_pixelv(Vector2i(Vector2(15,50)*scale_by))
				var flag := screenshot.get_pixelv(Vector2i(Vector2(15,60)*scale_by))
				check(background==screenshot.get_pixelv(Vector2i(Vector2(305,170)*scale_by))
						and flag.b>background.b,"Schachbrettband auf ruhigem Grund "+title)

func sample(host: Node, index: int, title: String) -> void:
	# Read the frame already drawn by the game. capture() would trigger another draw.
	var loading: Loading = host.loading
	if not loading or not loading.active:
		return
	check(loading.visible and loading.course==index,"Sichtbare Strecke "+title)
	var percent := loading.percent
	check(root.disable_3d==(percent<=Loading.GRAPHICS),"3D-Ausgabe erst nach dem Aufbau der Strecke "+title)
	if not steps.is_empty() and steps[-1]==percent:
		return
	check(steps.is_empty() or steps[-1]<percent,"Steigender Fortschritt "+title)
	steps.append(percent)
	if not folder.is_empty() and percent==Loading.GRAPHICS:
		screenshot = root.get_texture().get_image()
