extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")

func run() -> void:
	for variant in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",variant)
		cfg.save("user://signal-start.cfg")
		var game := Drive.new()
		game.race.save_path = "user://signal.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		if variant=="classic":
			check(game.start_glow==null,"Classic ohne Lichtschein")
			game.queue_free()
			await process_frame
			continue
		var race := game.race
		var glow := game.start_glow
		var paint := glow.material as ShaderMaterial
		var day := 0.0
		for dark in [false,true]:
			race.config.set_value("night","0",dark)
			race.mode = race.TRIAL
			race.start()
			game.car.freeze = true
			for i in range(-1,4):
				race.light = i
				race.state = race.RUNNING if i==3 else race.GRID
				race.countdown = race.duration*(3-i)/4.0
				race.time = 0.0
				game._process(0.0)
				race.queue_redraw()
				check(glow.visible==(i>0),"Lichtphase "+str(i))
				if i>0:
					check(paint.get_shader_parameter("stage")==i,"Ampelfarbe")
					var power: float = paint.get_shader_parameter("strength")
					if dark:
						check(power>day,"Nachts stärker")
					else:
						day = power
				if DisplayServer.get_name()!="headless" and i>=0:
					await process_frame
					await process_frame
					await RenderingServer.frame_post_draw
					var image := root.get_texture().get_image()
					var args := OS.get_cmdline_user_args()
					if args.size():
						image.resize(800,450)
						image.save_png(args[0]+"-%d-%d.png"%[int(dark),i])
					var c := image.get_pixel(image.get_width()/2,image.get_height()/4)
					print(dark," ",i," ",c)
			race.time = 1.38
			game._start_glow()
			check(paint.get_shader_parameter("strength")<0.001,"Grün ausgeblendet")
			for state in [race.PAUSED,race.MENU,race.RESULTS,race.FREE]:
				race.state = state
				game._start_glow()
				check(not glow.visible,"Kein Restlicht")
		game.queue_free()
		await process_frame
	print("Startlicht | Fehler ",failures)
	quit(1 if failures else 0)
