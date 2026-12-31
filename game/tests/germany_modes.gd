extends "res://tests/native.gd"
## Exercise both profiles, all race starts and the three fixed cameras.
## Shorten the countdown and call the results handler after the start.
const TRACK := Main.Level.GERMANY
const Course = preload("../classic/germany/course.gd")
const Scenery = preload("../classic/germany/classic_scenery.gd")
var classic_counts := {}

func scenery(eigen: bool, title: String) -> void:
	var level := game.level
	check(level.paint.get_shader_parameter("german_classic")==(not eigen),"Classic-Material "+title)
	for building in ["Schlossberg","Houses8"]:
		var model := level.get_node_or_null("Terrain/Environment/"+building) as MeshInstance3D
		check(model and model.visible and (model.lod_bias==1.0 if eigen else model.lod_bias<.1),"Detailstufe "+building+" "+title)
	for path in ["Terrain/Environment/Fireflies","Terrain/Vegetation/Grove_0_0_7"]:
		var detail := level.get_node_or_null(path) as GeometryInstance3D
		check(detail and detail.visible==eigen,"Umgebungsdetails "+path+" "+title)
	var rig := level.get_node("Attractions/Diorama")
	check(game.attractions.classic_art!=eigen,"Hindernisse "+title)
	var models := [rig.get_node("Motorists").get_child(0),rig.get_node("Railway/ICE/Cab0"),
			rig.get_node("Tanker/Tractor"),rig.get_node("Loader/Machine"),rig.get_node("Herd/Cow0"),
			rig.get_node("Birds/Hen0/Body"),rig.get_node("Wash/Mist")]
	if ResourceLoader.exists(Scenery.PACK):
		var terrain := level.get_node("Terrain")
		check(terrain.has_meta("classic_scenery")!=eigen,"Separate Gebäudemodelle "+title)
		# Older conversions only have buildings. Compare the road and hills
		# in both profiles after switching the resolution and the direction.
		var pack := terrain.get_meta("classic_scenery",null) as Resource if not eigen else null
		if pack and pack.has_meta("terrain") or classic_counts.has("Deck_*"):
			for pattern in ["Deck_*","Roadside_*","Contour_*"]:
				var total := 0
				for strip: MeshInstance3D in terrain.find_children(pattern,"MeshInstance3D",false,false):
					total += strip.mesh.surface_get_array_index_len(0)
				if not classic_counts.has(pattern):
					classic_counts[pattern] = total
				check(total>0 and (total>2*classic_counts[pattern] if eigen else total==classic_counts[pattern]),
						"Vereinfachte Geometrie "+pattern+" "+title)
		for building in ["Schlossberg","Houses8"]:
			models.append(level.get_node("Terrain/Environment/"+building))
	for node: MeshInstance3D in models:
		var key := level.get_path_to(node)
		var count: int = node.mesh.surface_get_array_index_len(0)
		if not classic_counts.has(key) and not eigen:
			classic_counts[key] = count
		check(count>0 and (count>classic_counts[key] if eigen else count==classic_counts[key]),
				"Geometrie "+str(key)+" "+title)

func crossings(mirror: bool) -> void:
	var layout := Course.new()
	var sign_x := -1 if mirror else 1
	for d: float in [Course.station(296),Course.station(300),824,844,864,616,636,5970,884]:
		var f := layout.frame(d)
		var upper: bool = d in [616.0,636.0,5970.0,884.0]
		for rear in [false,true]:
			var arm := f.basis.z*(12.6 if not rear else -12.6)
			var reflect := Vector3(sign_x,1,1)
			var blend := game.camera._underpass(f.origin*reflect,arm*reflect)
			check(blend==0 if upper else blend>.94,"Kamerahöhe an der Brücke "+str([d,mirror,rear]))

func castle_view(mirror: bool) -> void:
	var layout := Course.new()
	var cam := game.camera
	var side := -1 if mirror else 1
	var reflect := Vector3(side,1,1)
	var path := cam.tunnel
	check(path!=null,"Führung am Burgtunnel")
	if not path:
		return
	var before := cam.position
	var rotation := cam.rotation
	var old_fov := cam.fov
	var length := 0.0
	for i in 101:
		var pose := layout.frame(cam.Tunnel.station(i))
		var p := pose.origin*reflect
		if i>0:
			length += pose.origin.distance_to(layout.frame(cam.Tunnel.station(i-1)).origin)
		var d := cam.Tunnel.distance_along(path,p,side)
		check(absf(d-i)<.25,"Station im Tunnel %d"%i)
		if i>0 and i<100:
			check(cam.Tunnel.exposure(d)==0,"Geschützte Fahrbahn %d"%i)
		cam.reset(pose.basis.get_euler().y*side)
		for rear in [false,true]:
			for x in [-5,0,5]:
				cam.present(p+pose.basis.x*reflect*x,rear)
				var eye := cam.position*reflect
				check(eye.y-p.y<6.2 and eye.distance_to(path.get_closest_point(eye))<8.9,"Freie Kamera %d"%i)
	check(absf(length-100)<.2,"100 m Tunnel entlang der Fahrbahn")
	var exit_pose := layout.frame(4066)
	cam.reset(exit_pose.basis.get_euler().y*side)
	cam.present(exit_pose.origin*reflect,false)
	check(cam.fov>70 and cam.rotation.x>-.12,"Panorama am Schlossberg")
	cam.position = before
	cam.rotation = rotation
	cam.fov = old_fov

func mountain_weather(hd: bool) -> void:
	var rain := game.shower
	var layout := Course.new()
	check((rain.flakes.showers!=null)==hd,"Alpenschauer in Eigen")
	for volume in [rain.drops,rain.flakes]:
		check(volume.course==(0 if volume==rain.drops else 4),"Classic-Niederschlag")
		volume.advance(72,0)
		var eye: Vector3 = volume.pairs[0]+volume.offset
		eye.x *= volume.mirror
		eye.y += 10
		var point: Vector3 = volume.particle_position(0,eye)
		check(point.is_equal_approx(volume.particle_position(0,eye+Vector3(3,1,-2))),"Partikel bleibt bei Kamerafahrt ortsfest")
		volume.advance(73,0)
		check(volume.particle_position(0,eye).y<point.y,"Niederschlag fällt bei laufender Zeit")
	for d in [0,1990,3230,3400,3654,4330,4772,5200]:
		var height := layout.frame(d).origin.y
		rain.update_weather(height,76,true,game.camera)
		check(rain.visible==(d in [3230,3400,3654,4330,4772]),"Niederschlag bei %d"%d)
		check((rain.snow>.95)==(d==4330),"Schneefall bei der Burg")
		rain.update_weather(height,76,false,game.camera)
		check(not rain.visible and not rain.flakes.visible and not rain.drops.visible,"Freie Sicht in der Übersicht")

func solo(variant: String) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant",variant)
	check(cfg.save("user://blitz-modes-start.cfg")==OK,"Testprofil")
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = "user://blitz-modes.cfg"
	root.add_child(game)
	var race := game.race
	var hd := variant=="eigen"
	check(game.variants.active==variant,"Variante "+variant)
	game.preferences.values.resolution = 3
	game.front.update_resolution()
	race.unlock = 3
	race.laps = 1
	race.track = TRACK
	race.show_ghost = true
	Race.Trial.clear(race.save_path)
	for mirror in [false,true]:
		var title := variant+("-spiegel" if mirror else "-normal")
		race.skill = 3 if mirror else 2
		race.config.set_value("night",str(TRACK),mirror)
		race.obstacles = false
		var menu := game.front
		menu.free_mode = true
		menu.page = Main.Menu.COURSES
		menu.row = TRACK
		menu.queue_redraw()
		await shot(title+"-auswahl")
		check(menu.count()==8 and menu.boxes.size()==8,"Kurswahl "+title)
		keypress(KEY_ENTER)
		check(race.state==Race.FREE and game.index==TRACK and game.level.reflected==mirror,"Freie Fahrt "+title)
		check(not game.weather.enabled and game.night_course(TRACK)==(hd and mirror),"Hindernisse und Tageszeit "+title)
		check(game.horizon==(Color("172438") if hd and mirror else Color("add1df")),"Himmel "+title)
		scenery(hd,title)
		mountain_weather(hd)
		castle_view(mirror)
		crossings(mirror)
		await shot(title+"-frei")
		if not mirror:
			# Switch without unloading the game. Low resolution in Eigen must
			# retain its own scenery even when the HD texture pack is off.
			check(game.choose(0),"Wechsel nach Kanada "+title)
			check(game.level.paint.get_shader_parameter("german_classic")!=true,"Kanada ohne Classic-Sondermaterial "+title)
			game.preferences.values.resolution = 0
			check(game.choose(TRACK),"Rückkehr nach Autobahnland "+title)
			scenery(hd,title+"-320")
			game.preferences.values.resolution = 3
		keypress(KEY_ESCAPE)
		race.obstacles = true
		for mode in [Race.SINGLE,Race.TRIAL,Race.PURSUIT,Race.CUP]:
			var label: String = title+"-"+Race.MODES[mode]
			race.mode = mode
			race.reset_series()
			if mode==Race.CUP:
				race.cup_round = race.cup_length()-1
			menu.hide()
			game.hud.show()
			race.show()
			race.start()
			check(game.index==TRACK and race.state==Race.GRID and game.level.reflected==mirror,"Start "+label)
			check(game.level.shade!=null and game.hud.panel.paint!=null and game.hud.panel.hd==hd,"Instrumente "+label)
			if hd:
				var paint := game.level.paint
				check(paint.get_shader_parameter("hd_cars")!=null and paint.get_shader_parameter("hd_road")
					==paint.get_shader_parameter("atlas"),"HD-Fahrzeuge und gemeinsame Geländetextur "+label)
			check(game.hud.minimap.track==TRACK and game.hud.minimap.mirror==mirror,"Karte "+label)
			check(game.weather.enabled and not game.level.rounded_roads,"Streckenaufbau "+label)
			if mode==Race.TRIAL:
				check((race.ghost!=null)==mirror and race.field.cars.size()==1,"Geist der vorigen Fahrt "+label)
			else:
				check(race.field.cars.size()==6,"Startfeld "+label)
			race.countdown = 0
			var start := game.car.position
			pedals(1,0,0)
			await split_ticks(120)
			pedals(0,0,0)
			check(race.state==Race.RUNNING and game.car.position.distance_to(start)>1,"Fahrt "+label)
			await shot(label)
			race.field.finish_times.fill(race.time+1)
			race.finish()
			game.car.freeze = true
			race.finish_age = Race.FINISH_SECONDS+1
			check(race.state==Race.RESULTS,"Ziel "+label)
			if mode==Race.SINGLE:
				await shot(title+"-ergebnis")
				keypress(KEY_ASCIICIRCUM)
				for page in 3:
					await shot(title+"-ziel"+str(page))
					check(race.fixed_camera()==page and race.table_hidden,"Zielkamera "+label)
					keypress(KEY_TAB)
			game.enter_menu()
		print("Deutschland | ",title," | alle Einzelspielermodi")
	game.queue_free()
	await process_frame

func split(mode: int) -> void:
	set_meta("duel",[TRACK,0,4,1,true,3,mode])
	var pair := load("res://classic/duel.tscn").instantiate() as Duel
	root.add_child(pair)
	remove_meta("duel")
	if mode==Race.CUP:
		pair.cup_round = pair.players[0].race.cup_length()-1
		pair._start_round()
	for player in pair.players:
		player.race.countdown = 0
	await split_ticks(84)
	for player in pair.players:
		check(player.race.state==Race.RUNNING and player.race.track==TRACK and player.level.reflected,"Duell "+Race.MODES[mode])
		check(player.hud.panel.split and player.hud.minimap.track==TRACK,"Geteilte Ansicht")
	check(pair.field.cars.size()==(2 if mode==Race.TRIAL else 6),"Gemeinsames Feld")
	await shot("duell-"+Race.MODES[mode])
	pair.queue_free()
	await process_frame

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	set_meta("classic_started",true)
	for variant in ["classic","eigen"]:
		await solo(variant)
	for mode in [Race.SINGLE,Race.TRIAL,Race.PURSUIT,Race.CUP]:
		await split(mode)
	print("Deutschland | Spielmodi | Fehler ",failures)
	quit(1 if failures else 0)
