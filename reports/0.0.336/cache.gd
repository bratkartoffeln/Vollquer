extends "res://tests/native.gd"
## Render Classic or Eigen and record physics frames through the first 2 s after green.
## Arguments: output path without extension, optionally "eigen".
func run() -> void:
	root.unfocusable = true
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args.size()>2 or (args.size()==2 and args[1] not in ["classic","eigen"]):
		printerr("Aufruf mit -- AUSGABEPFAD [classic|eigen]")
		quit(1)
		return
	var path := args[0]
	var variant := args[1] if args.size()==2 else "classic"
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant",variant)
	check(cfg.save("user://336-cache-start.cfg")==OK,"Startprofil")
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = "user://336-cache.cfg"
	game.play_intro = false
	root.add_child(game)
	await RenderingServer.frame_post_draw
	var race := game.race
	race.track = 0
	race.mode = Race.SINGLE
	race.skill = 2
	race.slot = 0
	seed(2601)
	game.go(false)
	await RenderingServer.frame_post_draw
	check(game.variants.active==variant and race.state==Race.GRID,"Startaufstellung "+variant)
	check(game.loading.waiting_for_grid and race.light==0 and race.countdown==race.duration \
			and game.level.clock==0 and race.field.grid_steps==0,"Erstes Bild und Kreisblende")
	check(root.get_texture().get_image().save_png(path+".png")==OK,"Startbild")
	var file := FileAccess.open(path+".bin",FileAccess.WRITE)
	if not file:
		printerr("Ausgabe nicht beschreibbar ",path)
		quit(1)
		return
	var field := race.field
	var hits := []
	var count_hit := func(_point,_speed,_velocity): hits.append(field.physics_ticks)
	field.bump.connect(count_hit)
	var last := -1
	var lights := [0]
	var frames := 0
	var input_frames := 0
	var controls := preload("res://race/input_frame.gd").new(0,0)
	for tick in 1000:
		await physics_frame
		if game.loading.waiting_for_grid:
			continue
		game.preferences.sample(controls,true)
		if controls.gas or controls.brake or controls.steer or controls.handbrake or controls.boost \
				or Input.is_action_just_pressed("reset_vehicle"):
			input_frames += 1
		if race.light==lights.size():
			lights.append(frames)
		if race.state==Race.GRID:
			frames += 1
			continue
		if field.physics_ticks==last:
			continue
		check(field.physics_ticks==last+1,"Fortlaufender KI-Takt")
		last = field.physics_ticks
		if last in [0,12,19,20,24]:
			var cpu := field.effects[2].driver
			print(variant," Schritt ",last," | nächster Platz ",field.decision_slot,
					" | Modell ",field.models[2]," | Zähler ",cpu.stuck," | Rangieren ",cpu.backing,
					" | Spieler ",game.car.position," | Tempo ",game.car.linear_velocity," | blockiert ",game.car.freeze)
		file.store_var([last,field.grid_steps,field.decision_slot,field.order])
		for i in range(1,6):
			var cpu := field.effects[i].driver
			file.store_var([field.cars[i].transform,field.speed[i],cpu.steering,cpu.throttle,cpu.brake])
		if last==144:
			break
	file.close()
	field.bump.disconnect(count_hit)
	check(input_frames==0,"Fahrt ohne Spielereingabe")
	print(variant," Stoßmeldungen ",hits)
	print("Ampel ",lights," Gitter ",field.grid_steps," Schritt ",last," ",FileAccess.get_sha256(path+".bin"))
	check(last==144 and field.grid_steps==400 and lights==[0,334,500,667],"Ampel und Fahrzeit")
	game.queue_free()
	await process_frame
	await process_frame
	quit(int(failures!=0))
