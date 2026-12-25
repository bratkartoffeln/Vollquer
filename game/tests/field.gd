extends "res://tests/course.gd"
const Director = preload("../race/director.gd")
const Frame = preload("../race/input_frame.gd")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var offset := int(args[0]) if args.size() else 0
	var count := int(args[1]) if args.size() > 1 else 1
	if args.size() > 2:
		folder = args[2]
	scene = Start.new()
	scene.controls.path = "user://field-test.cfg"
	root.add_child(scene)
	await process_frame
	scene.controls.defaults()
	var invalid := Frame.new(100,2)
	check(invalid.valid(100,2) and not invalid.valid(100,3) and not invalid.valid(99,2),"Sitz und Tick")
	invalid.gas = NAN
	check(not invalid.valid(100,2),"Gas NaN")
	invalid.gas = 0.0
	invalid.reset = true
	invalid.item = true
	check(not invalid.valid(100,2),"Doppelte Aktion")
	scene.race_ui.choices[0] = 2
	scene.session.automate = true
	for run_id in range(offset,offset+count):
		await race_test(run_id)
		if failures:
			break
	key(KEY_8)
	await process_frame
	check(scene.session.cars.is_empty() and scene.session.bots.is_empty(),"Fahrerfeld abgebaut")
	print("M05 | Fehler ",failures)
	quit(int(failures > 0))

func race_test(id: int) -> void:
	key(KEY_8)
	await process_frame
	var session := scene.session
	var race := session.race
	var reverse := id >= 20
	session.start_seed = id%20+1
	check(scene.race_ui.choices[0] == 2 and scene.race_ui.choices[3] == 2,"Club mit drei Runden")
	scene.race_ui.choices[2] = int(reverse)
	scene.race_ui._refresh()
	if folder:
		await process_frame
		capture("auswahl")
	key(KEY_ENTER)
	await physics_frame
	await physics_frame
	check(session.cars.size() == 8 and race.target == 3,"Startfeld")
	print("START ",id," ",Time.get_ticks_msec())
	if failures:
		return
	if folder:
		await process_frame
		await process_frame
		capture("start")
	while race.phase != Director.Phase.RESULT and race.tick < 300*120:
		await physics_frame
		if race.tick == 6*120:
			capture("feld")
	check(race.results.size() == 8 and scene.race_ui.result.visible,"Ergebnis")
	if failures:
		return
	if folder:
		await process_frame
		await process_frame
		capture("ziel")
	var rows := []
	for bot in session.bots:
		var d := race.drivers[bot.slot]
		check(d.dnf or (d.laps.size() == 3 and d.finish <= race.deadline),"Zielzeit")
		check(d.resets == bot.reset_nodes.size(),"Resetprotokoll")
		var row := bot.report(d)
		row.car = session.cars[bot.slot].stock_id
		rows.append(row)
	print("RESULT ",JSON.stringify({"id":id,"seed":session.start_seed,"reverse":reverse,"drivers":rows}))
