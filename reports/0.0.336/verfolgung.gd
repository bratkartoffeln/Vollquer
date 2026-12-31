extends "res://tests/pursuit.gd"
## First elimination on the real countdown. No injected lap or vehicle states.

func run() -> void:
	await measure("classic")
	if OS.get_cmdline_user_args().has("varianten"):
		await measure("eigen")
	quit(int(failures!=0))

func measure(variant: String) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant",variant)
	check(cfg.save("user://profi-verfolgung-start.cfg")==OK,"Testprofil")
	drive = Drive.new()
	drive.race.save_path = "user://profi-verfolgung.cfg"
	root.add_child(drive)
	check(drive.variants.active==variant and Engine.physics_ticks_per_second==120,"Variante bei 120 Hz")
	print("Variante ",drive.variants.active," / Tempo ",drive.fleet.rules.rival_speed)
	race = drive.race
	seed(2601)
	race.mode = Race.PURSUIT
	race.track = 0
	race.slot = 0
	race.skill = 2
	race.start()
	var field := race.field
	var seen := {}
	for frame in 120*120:
		await physics_frame
		for i in range(1,6):
			if field.racers[i].laps>0 and not seen.has(i):
				seen[i] = field.race_clock
				print("Platz ",i," / Modell ",field.models[i]," / Uhr ",field.race_clock," / Schritt ",field.physics_ticks)
		if field.eliminated:
			break
	check(field.grid_steps==400 and seen.size()==5 and field.dropped==[0],"Volle Ampel und alle fünf Gegner vor dem Bus")
	print("Volle Ampel ",field.grid_steps," / ausgeschieden ",field.dropped," / Uhr ",field.race_clock)
	drive.queue_free()
	await process_frame
