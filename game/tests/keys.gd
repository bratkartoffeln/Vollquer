extends "res://tests/course.gd"
## Keyboard-like on/off inputs through the local player's normal actions. No bot in seat zero.
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() and not args[0].begins_with("--"):
		folder = args[0]
	scene = Start.new()
	scene.controls.path = "user://keys-test.cfg"
	root.add_child(scene)
	await process_frame
	scene.controls.defaults()
	key(KEY_8)
	scene.race_ui.choices[3] = 0
	scene.race_ui.choices[2] = int("--reverse" in args)
	scene.session.start_seed = 73
	key(KEY_ENTER)
	await physics_frame
	await physics_frame
	if folder:
		scene.controls.toggle()
		var shadows: CheckBox = scene.controls.options["Schatten"]
		var sun := get_first_node_in_group("track_sun") as DirectionalLight3D
		check(not sun.shadow_enabled,"Schatten standardmäßig aus")
		shadows.button_pressed = true
		check(sun.shadow_enabled,"Schatten einschalten")
		shadows.button_pressed = false
		await process_frame
		await process_frame
		capture("belegung")
		scene.controls.toggle()
	var session := scene.session
	var race := session.race
	var car := session.car
	var route := session.lines[0]
	var driver := race.drivers[0]
	check(not session.bots[0] and car.systems.arcade,"Lokaler Sitz")
	var index := 0
	var hits := 0
	var drift := false
	var slide := 0.0
	var peak := 0.0
	var release := 0
	var steering := 0.0
	while race.tick < 80*120 and driver.finish == INF and not driver.dnf:
		await physics_frame
		if race.tick < 0:
			continue
		index = route.nearest(car.position,index)
		var speed := car.linear_velocity.length()
		peak = maxf(peak,speed)
		slide = maxf(slide,car.slide)
		if car.get_contact_count():
			hits += 1
		if folder and car.systems.jumps == 1 and race.tick == car.systems.lift+48:
			capture("sprung")
		if race.tick == 372:
			capture("anfahrt")
		if race.tick == 24:
			Input.action_press("boost")
		if race.tick == 36:
			Input.action_release("boost")
		if race.tick%15 == 0:
			var target_point := route.target(index,10+0.38*speed,0)
			# Approach the spring lane from the centre of the road.
			for zone in session.equipment.spools:
				var pos := zone.frame.inverse()*car.position
				if pos.z > 15 and pos.z < 65 and absf(pos.x) < 10:
					target_point += zone.frame.basis.x*zone.lane
			var local := car.to_local(target_point)
			var angle := atan2(local.x,-local.z)
			steering = signf(angle) if absf(angle) > 0.12 else 0.0
			var target := route.limits[(index+6)%route.size]*1.18
			pedals(float(speed < target),float(speed > target+4),steering)
			if not drift and absf(angle) > 0.21 and speed > 17:
				drift = true
				Input.action_press("handbrake")
				release = race.tick+40
		if drift and race.tick == release:
			capture("drift")
			Input.action_release("handbrake")
		if race.tick == 1200:
			capture("kehre")
		if race.tick == 840:
			capture("anbremsen")
	pedals(0,0,0)
	print("Tastatur | Zeit ",driver.finish/120," s | Spitze ",peak*3.6," km/h | Kontakt-Ticks ",hits,
		" | Resets ",driver.resets," | Turbo ",car.systems.launches," | Drift ",drift," | Sprünge ",car.systems.jumps,"/",car.systems.landings," | Treffer ",car.systems.bumps)
	check(driver.laps.size() == 1 and not driver.dnf and not driver.resets and not hits,"Runde ohne Berührung")
	check(car.systems.landings == 2 and not car.systems.bumps,"Beide Sprungflächen genutzt")
	check(slide > 0.5 and car.systems.launches == 1,"Drift und Turbo ausgelöst")
	key(KEY_8)
	await process_frame
	print("Tastatur | Fehler ",failures)
	quit(int(failures > 0))
