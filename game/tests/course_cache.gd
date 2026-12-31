extends "res://tests/native.gd"
## Exercise a clean menu cache in the converted project, including a change
## of selection while a dashboard or car sheet is still in flight.
const Queue = preload("../classic/course_queue.gd")
var queue := Queue.new()
var peak := 0.0

func tick(track := -1, hd := true) -> void:
	var start := Time.get_ticks_usec()
	queue.advance(track,false,true,.016,hd)
	peak = maxf(peak,(Time.get_ticks_usec()-start)*.001)

func cup_menu() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant","eigen")
	cfg.set_value("start","intro",false)
	check(cfg.save("user://cache-test-start.cfg")==OK,"Menütestprofil")
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = "user://cache-test.cfg"
	root.add_child(game)
	game.preferences.values.resolution = 3
	game.front.update_resolution()
	game.race.skill = 3
	game._process(.016)
	check(game.upcoming.target==-1,"Gemeinsame Texturen vor dem ersten Kurs")
	game.front.activate()
	game._process(.016)
	var first := game.race.cup_track(0)
	check(game.upcoming.target==first and Queue.Roads.path(first,true) in game.upcoming._files,
			"Erster Spiegelkurs schon in der Moduswahl")
	game.front.row = Main.Menu.ORDER.find(Race.SINGLE)
	game._process(.016)
	check(game.upcoming.target==-1 and game.upcoming._files.is_empty(),"Abwahl der Meisterschaft")
	game.queue_free()

func cup_layers() -> void:
	var layer := Queue.HD.PATH+"canada_layers.res"
	queue.advance(0,false,false,.016,true)
	check(layer not in queue._files,"Kein HD-Layer in Classic")
	tick(0,false)
	check(layer not in queue._files,"Kein HD-Layer bei geringer Auflösung")
	tick(Queue.Level.GERMANY)
	check(Queue.HD.PATH+"germany_layers.res" not in queue._files,"Kein HD-Layer in Autobahnland")
	tick(0)
	check(layer in queue._files and Queue.HD.PATH+"canada.res" not in queue._files,"Nur kleiner HD-Layer in der Auswahl")
	var deadline := Time.get_ticks_msec()+10000
	while Time.get_ticks_msec()<deadline and (queue._pending or not queue._files.is_empty()):
		queue.advance(0,false,true,.016,true,false)
		await process_frame
		OS.delay_msec(1)
	check(not queue._pending and queue._files.is_empty() and queue._shared_files.is_empty(),"Folgekurs ohne Menütexturen")
	if ResourceLoader.exists(layer):
		check(queue._held.has(Queue.HD.fetch("canada_layers")),"HD-Layer beim Streckenwechsel wiederverwendet")
	tick(-1,false)
	check(queue._held.is_empty(),"Nur eine Strecke vorhalten")

func run() -> void:
	root.add_child(queue)
	var available := int(OS.get_memory_info().get("available",-1))
	var files := Queue.HD.shared_files().filter(func(path): return ResourceLoader.exists(path))
	if files.is_empty() or (available>0 and available<Queue.SHARED_HEADROOM):
		print("Kein HD-Import oder zu wenig freier Speicher")
		quit()
		return
	queue.advance(-1,false,true,.025,true)
	check(not queue._pending,"Kein Vorladen im langsamen Introbild")
	for i in 4:
		tick()
		if queue._pending:
			break
	check(queue._pending==files[0] and not queue.menu_ready(),"Große Textur zu Beginn des Intros")
	var deadline := Time.get_ticks_msec()+10000
	while Time.get_ticks_msec()<deadline and queue._pending:
		tick(-1,false)
		await process_frame
		OS.delay_msec(1)
	check(queue._shared.is_empty() and not queue._pending,"Abbruch während einer Anfrage")
	for i in 45:
		queue.advance(-1,false,false,.016,true)
	for i in 45:
		tick(-1,false)
	check(not queue._pending and queue._shared_files.is_empty(),"Classic und niedrige Auflösung")
	for i in 45:
		queue.advance(-1,false,true,.025,true)
	for i in 45:
		tick(i%2)
	check(not queue._pending and queue._shared.is_empty(),"Keine Last bei langsamen Bildern und schneller Auswahl")
	for i in 32:
		tick()
		if queue._pending:
			break
	check(queue._pending in files,"Gemeinsame Textur im Menü angefordert")
	while Time.get_ticks_msec()<deadline:
		tick(0)
		if queue._pending==Queue.Level.path(0):
			break
		await process_frame
		OS.delay_msec(1)
	check(queue._pending==Queue.Level.path(0) and queue._shared.size()==1,"Ausgewählte Strecke hat Vorrang")
	while Time.get_ticks_msec()<deadline and (queue._pending or not queue._shared_files.is_empty()):
		tick()
		await process_frame
		OS.delay_msec(1)
	check(queue._held.is_empty() and queue._shared.size()==files.size() and queue.menu_ready(),"Abwahl gibt nur die Strecke frei")
	var owned := Queue.HD.prepare_race()
	for sheet in queue._shared:
		check(sheet in owned or sheet==Queue.HD.Dashboard.sheet or sheet==Queue.HD.Dashboard.awards,
				"Identische HD-Textur beim Rennstart")
	tick(-1,false)
	check(queue._shared.is_empty() and queue._shared_files.is_empty(),"Keine zusätzlichen Referenzen im Rennen")
	await cup_layers()
	cup_menu()
	print("HD-Menü | %d Texturen | längster Aufruf %.3f ms | Fehler %d" % [files.size(),peak,failures])
	queue.free()
	await create_timer(.2).timeout
	quit(1 if failures else 0)
