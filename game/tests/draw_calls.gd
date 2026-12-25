extends "res://tests/course.gd"

func run() -> void:
	scene = Start.new()
	scene.controls.path = "user://render-test.cfg"
	root.add_child(scene)
	await process_frame
	scene.controls.defaults()
	scene.session.automate = true
	scene.session.start_seed = 73
	key(KEY_8)
	key(KEY_ENTER)
	await physics_frame
	await physics_frame
	var race := scene.session.race
	var calls: Array[int] = []
	var primitives: Array[int] = []
	while race.tick < 1200:
		await physics_frame
		if race.tick >= 0 and race.tick%30 == 0:
			RenderingServer.force_draw()
			calls.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			primitives.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	calls.sort()
	primitives.sort()
	print("Bilder ",calls.size()," | Draw calls median ",calls[calls.size()/2]," max ",calls.max(),
			" | Primitives median ",primitives[primitives.size()/2]," max ",primitives.max())
	key(KEY_8)
	await process_frame
	await process_frame
	quit()
