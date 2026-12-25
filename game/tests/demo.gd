extends "res://tests/course.gd"
const Director = preload("../race/director.gd")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var reverse := "--reverse" in args
	if args.size() and not args[0].begins_with("--"):
		folder = args[0]
	scene = Start.new()
	scene.controls.path = "user://demo-test.cfg"
	root.add_child(scene)
	await process_frame
	scene.controls.defaults()
	var session := scene.session
	session.automate = true
	key(KEY_8)
	var arcade := "--arcade" in args
	if not arcade:
		key(KEY_LEFT)
	if reverse:
		scene.race_ui.choices[2] = 1
		scene.race_ui.choices[1] = 2
	scene.race_ui._refresh()
	session.start_seed = 73
	await process_frame
	capture("auswahl")
	var first_rows := []
	for run_id in (1 if "--once" in args else 2):
		key(KEY_ENTER)
		await physics_frame
		await physics_frame
		var race := session.race
		check(session.equipment != null and session.cars.size() == 8,"Freies Rennen")
		if failures:
			break
		if run_id == 0:
			first_rows = session.equipment.rows.duplicate(true)
		check(first_rows == session.equipment.rows,"Wiederholbare Reihen")
		for driver in race.drivers:
			var fresh := driver.systems
			check(fresh.energy == (100 if arcade else 50) and fresh.arcade == arcade and fresh.damage.max() == 0 and fresh.item == 0 and fresh.taken.is_empty(),"Neuer Lauf")
		print("Start ",race.run_id," | ",reverse," | ",first_rows)
		if folder:
			await process_frame
			await process_frame
			capture("start")
		while race.phase != Director.Phase.RESULT and race.tick < 300*120:
			await physics_frame
			if race.tick == 9*120:
				capture("fahrt")
			if arcade and race.tick == 36*120:
				capture("kurve")
			if arcade and session.car.systems.launches == 1 and race.tick == session.car.systems.kicked_at+50:
				capture("turbo")
			if race.tick == 8*120:
				capture("reihe")
		check(race.results.size() == 8 and scene.race_ui.result.visible,"Ergebnis")
		if folder:
			await process_frame
			await process_frame
			capture("ziel")
		var used := 0
		var services := 0
		for d in race.results:
			var s := d.systems
			print("Sitz ",d.slot," | ",Director.clock(d.finish)," | Extras ",s.collected,"/",s.used,
				" | Service ",s.services," | Turbo ",s.launches," | Sprünge ",s.jumps,"/",s.landings," | Treffer ",s.bumps," | Platt ",s.squashes," | Explosionen ",s.explosions," | Schubticks ",s.boosts," | Angriffe erhalten ",s.hits,
				" | Schaden ",s.damage," | Resets ",d.resets)
			check(d.laps.size() == 3 and not d.dnf,"Ziel innerhalb Nachlauf")
			check(s.collected <= 6 and s.used <= s.collected and s.services <= 3,"Reihen je Runde")
			check(s.boosts > 0,"Schub")
			used += s.used
			services += s.services
		check(used > 0 and services > 0,"Werkstatt und Extras genutzt")
		if failures:
			break
	key(KEY_8)
	await process_frame
	check(not session.equipment and session.cars.is_empty(),"Abgebaut")
	print("Arcade | Fehler " if arcade else "M06 Demo | Fehler ",failures)
	quit(int(failures > 0))
