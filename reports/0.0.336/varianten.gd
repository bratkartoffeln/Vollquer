extends "res://tests/native.gd"
## Verify the scope of the reverse fall in the converted project.
func run() -> void:
	for variant in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",variant)
		check(cfg.save("user://336-varianten-start.cfg")==OK,"Profil")
		game = load("res://classic/main.tscn").instantiate()
		game.race.save_path = "user://336-varianten.cfg"
		game.play_intro = false
		root.add_child(game)
		check(game.variants.active==variant,"Spielvariante "+variant)
		game.set_physics_process(false)
		for track in [5,7,0]:
			check(game.choose(track),"Kurs "+str(track))
			var expected: bool = variant=="classic" and track==5
			check(game.level.volcano_crossing==expected,"Rückwärtsfahrt "+variant+" "+str(track))
			print(variant," ",track," ",game.level.volcano_crossing)
			await process_frame
		game.queue_free()
		await process_frame
		await process_frame
	quit(int(failures!=0))
