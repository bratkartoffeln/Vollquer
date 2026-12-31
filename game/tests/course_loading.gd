extends "res://tests/native.gd"
## Compare menu -> grid with menu -> first rendered race image. For cold runs
## use fresh user and graphics cache directories, never clear a player's cache.
## -- day 7 7 night 7 day 7 checks restarts and lighting changes.
## -- --classic 0 7 0 checks the shared atlas and the German program.
## -- pending 7 starts while the menu still owns a request for the scene.
## -- --grafik-vorladen --cup-all measures the optional startup pass and every transition.
const Roads = preload("../tracks/road_cache.gd")
var baseline := false

func run() -> void:
	root.unfocusable = true
	var args := OS.get_cmdline_user_args()
	var classic := "--classic" in args
	if classic:
		args.remove_at(args.find("--classic"))
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant","classic" if classic else "eigen")
	cfg.save("user://load-times-start.cfg")
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = "user://load-times.cfg"
	var launch := Time.get_ticks_msec()
	root.add_child(game)
	if "--grafik-vorladen" in args:
		args.remove_at(args.find("--grafik-vorladen"))
		if not classic and DisplayServer.get_name()!="headless":
			await startup_graphics(launch)
		else:
			check(not game.loading.active,"Keine Grafikvorbereitung ohne Eigen-Bildausgabe")
	game.preferences.values.resolution = 3
	game.front.update_resolution()
	baseline = "--baseline" in args
	print(ProjectSettings.get_setting("application/config/version")," ",RenderingServer.get_video_adapter_name())
	if "--cup" in args or "--cup-all" in args:
		await cup("--cup-all" in args)
	else:
		var pending := false
		for id in (args if args.size() else ["7","0","4","7"]):
			if id=="pending":
				pending = true
				continue
			if id in ["day","night"]:
				game.race.config.set_value("night",str(Main.Level.GERMANY),id=="night")
				continue
			if not id.is_valid_int() or int(id)<0 or int(id)>=Main.Level.course_count():
				check(false,"Streckenindex ungültig")
				break
			var index := int(id)
			game.race.track = index
			game.race.skill = 2
			game.race.mode = Race.SINGLE
			game.race.slot = 1
			game.front.page = Main.Menu.COURSES
			game.front.row = index
			await process_frame
			await process_frame
			var path := Main.Level.path(index)
			if pending:
				pending = ResourceLoader.load_threaded_request(path)==OK
				check(pending,"Paralleler Ladeauftrag")
			var start := Time.get_ticks_usec()
			game.go(false)
			await measure(index,start)
			if pending:
				check(ResourceLoader.load_threaded_get(path) is PackedScene,"Ladeauftrag im Menü bleibt gültig")
				pending = false
			game.enter_menu()
	game.queue_free()
	await create_timer(.35).timeout
	print("Ladeverhalten | Fehler ",failures)
	quit(1 if failures else 0)

func startup_graphics(launch: int) -> void:
	var count := Main.Level.course_count()
	for i in count:
		check(game.loading.active and game.loading.course==i and game.loading.percent==100*i/count,
				"Fortschritt beim Vorbereiten der Grafik")
		check(not game.level and not game.front.is_processing(),"Keine aktive Strecke oder Menüanimation")
		await RenderingServer.frame_post_draw
		await process_frame
		var shader := Main.Level.terrain_program(i,false,game.night_course(i))
		check(Main.Warmup.compiled.has(shader),"Grafik für "+Main.Level.FILES[i])
	check(not game.loading.active and game.front.is_processing() and not root.disable_3d,"Menü nach Grafikvorbereitung")
	print("Grafikvorbereitung für %d Strecken in %d ms" % [count,Time.get_ticks_msec()-launch])

func measure(index: int, start: int) -> void:
	var grid := (Time.get_ticks_usec()-start)*.001
	check(game.race.state==Race.GRID and game.index==index and game.race.field.cars.size()==6,"Startfeld")
	for actor in game.level.actors:
		check(game.level.get_node_or_null(NodePath(actor.name))==actor,"Streckenobjekt im Startfeld "+str(actor.name))
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		print("%s | Startfeld %.1f ms | erstes Bild %.1f ms | %.1f MiB statisch" % [
				Main.Level.FILES[index],grid,(Time.get_ticks_usec()-start)*.001,OS.get_static_memory_usage()/1048576.0])
	else:
		print("%s | Startfeld %.1f ms" % [Main.Level.FILES[index],grid])
	# Check the actual program bound in the race, including tracks whose
	# data has already been in the background queue.
	if game.variants.active=="eigen" and index==Main.Level.GERMANY:
		var night := game.night_course(index)
		check(game.level.paint.get_shader_parameter("night")==night,"Tageszeit im Material")
	var uniforms := {}
	for item in game.level.paint.shader.get_shader_uniform_list():
		uniforms[item.name] = true
	for node in game.level.find_children("*","MeshInstance3D",true,false):
		var paint := node.material_override as ShaderMaterial
		if paint:
			check(paint.shader!=Main.Level.TERRAIN,"Kein Editor-Shader im Rennen "+str(node.get_path()))
	if game.variants.active=="classic":
		check(not uniforms.has("headlights") and not uniforms.has("hd_cars"),"Classic ohne Eigen-Effekte")
		check(uniforms.has("german_mirror")==(index==Main.Level.GERMANY),"Classic-Streckenmaterial")
		check(index==Main.Level.GERMANY or game.level.paint.shader==Main.Level.CLASSIC_TERRAIN,"Gemeinsamer Classic-Atlas")
	else:
		var lighting := "#define VQ_NIGHT %s\n" % ("true" if game.night_course(index) else "false")
		check(game.level.paint.shader.code.contains(lighting),"Grafikprogramm für gewählte Tageszeit")
		var specific := {1:"ore_hooks",2:"island_tower",3:"rock_mouths",4:"cabins",5:"lava_balls",7:"blitz_lamps"}
		for course in specific:
			check(uniforms.has(specific[course])==(course==index),"Kurseffekt "+specific[course])
		check(uniforms.has("headlights") and uniforms.has("rear_lamps"),"Fahrzeuglicht")
	await process_frame
	await process_frame

func cup(all_rounds: bool) -> void:
	var race := game.race
	var queue := game.upcoming
	race.mode = Race.CUP
	race.skill = 2
	race.slot = 1
	# A brief selection or a sustained frame budget overrun must not
	# dispatch even a single speculative request.
	for i in 30:
		queue.advance(i%2,false,true,.016)
	for i in 30:
		queue.advance(1,false,true,.025)
	check(queue._held.is_empty() and not queue._pending,"Schnelle Auswahl und langsame Bilder")
	queue.advance(-1,false,true,.016)
	check(queue._files.is_empty(),"Abwahl im Menü")
	game.go(false)
	for round_index in range(0 if all_rounds else race.cup_length()-3,race.cup_length()-1):
		if race.cup_round!=round_index:
			race.cup_round = round_index
			race.start()
		var next := race.cup_track(round_index+1)
		race.field.order.assign([0,1,2,3,4,5])
		race.field.finish_times.fill(-1)
		race.field.racers[0].finished = 1
		race.finish()
		check(queue.following(race)==next,"Folgekurs während der Zieleinfahrt")
		race.field.order.assign([1,2,3,0,4,5])
		check(queue.following(race)==-1,"Keine Vorarbeit bei Wiederholung")
		race.field.order.assign([0,1,2,3,4,5])
		await process_frame
		await process_frame
		await budget(next)
		var packed: WeakRef
		for res in queue._held:
			if res is PackedScene:
				packed = weakref(res)
		race._advance_cup()
		race._advance_cup()
		var start := Time.get_ticks_usec()
		race._advance_cup()
		await measure(next,start)
		check(queue.target==-1 and queue._held.is_empty(),"Vorladespeicher freigegeben")
		check(not packed or not packed.get_ref(),"Keine zweite Streckenszene zurückgehalten")
	race.field.order.assign([0,1,2,3,4,5])
	race.field.racers[0].finished = 1
	race.finish()
	check(not race.has_next_course() and queue.following(race)==-1,"Kein weiterer Kurs nach dem Finale")

func budget(next: int) -> void:
	var queue := game.upcoming
	# Run the same results screen and camera without dispatching a request.
	if baseline:
		queue._delay = INF
	var samples := PackedFloat64Array()
	var longest := ""
	var peak := 0.0
	var last := Time.get_ticks_usec()
	var start := last
	var before := OS.get_static_memory_usage()
	var video := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)
	while samples.size()<120 or (Time.get_ticks_usec()-start<5000000 and not baseline and not queue._files.is_empty()):
		var phase := queue._pending
		await process_frame
		var now := Time.get_ticks_usec()
		samples.append((now-last)*.001)
		if samples[-1]>peak:
			peak = samples[-1]
			longest = phase if phase else queue._pending
		last = now
		if DisplayServer.get_name()=="headless" and samples.size()>300:
			OS.delay_msec(2)
	samples.sort()
	print("Vorladen %s | %d Ressourcen | P95 %.2f ms | P99 %.2f ms | Max %.2f ms | zusätzlich %.1f MiB" % [
			Main.Level.FILES[next],queue._held.size(),samples[floori(samples.size()*.95)],
			samples[floori(samples.size()*.99)],samples[-1],(OS.get_static_memory_usage()-before)/1048576.0])
	if video>0:
		print("Videospeicher %.1f → %.1f MiB" % [video/1048576.0,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)/1048576.0])
	print("Längstes Bild während ",longest if longest else "Wartezeit ohne Ladeauftrag")
	check(queue.target==next,"Richtige Meisterschaftsstrecke")
	if baseline:
		check(not queue._pending and queue._held.is_empty(),"Kontrolllauf ohne Vorladen")
		return
	if queue._files.is_empty() and OS.get_memory_info().get("available",-1)>=queue.HEADROOM:
		check(queue._held.has(ResourceLoader.load(Main.Level.path(next))),"Streckenszene bereit")
		var layer: String = queue.HD.PATH+Main.Level.FILES[next]+"_layers.res"
		if game.variants.active=="eigen" and game.hud.panel.hd and next!=Main.Level.GERMANY and ResourceLoader.exists(layer) \
				and OS.get_memory_info().get("available",-1)>=queue.SHARED_HEADROOM:
			check(queue._held.has(ResourceLoader.load(layer)),"HD-Ebenen bereit")
	for res in queue._held:
		check(res.resource_path==Main.Level.path(next) or res.resource_path==Roads.path(next,false)
				or (next==Main.Level.GERMANY and game.variants.active=="classic" and res.resource_path==preload("../classic/germany/classic_scenery.gd").PACK)
				or res.resource_path.begins_with("res://geometry/germany_batch_")
				or res.resource_path in ["res://geometry/germany_sun.res","res://geometry/germany_lamps.res"]
				or res.resource_path.ends_with("_surface.res") or res.resource_path.ends_with("_layers.res"),"Nur Streckendaten")
