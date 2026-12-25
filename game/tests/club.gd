extends "res://tests/course.gd"
## Short integration tests, including a driver blocked on its grid position.
const Club = preload("../race/club.gd")
const Director = preload("../race/director.gd")

func run() -> void:
	scene = Start.new()
	scene.controls.path = "user://club-test.cfg"
	root.add_child(scene)
	await process_frame
	scene.controls.defaults()
	key(KEY_8)
	key(KEY_LEFT)
	key(KEY_LEFT)
	check(scene.race_ui.choices[0] == 2,"Club pur")
	key(KEY_ENTER)
	await physics_frame
	await physics_frame
	var session := scene.session
	var race := session.race
	check(session.bots.size() == 8 and session.bots[0] == null,"Mensch auf Startplatz eins")
	var d := race.drivers[1]
	var car := session.cars[1]
	var test := Club.new(1,session.start_seed,session.lines,car.position)
	var twin := session.bots[1]
	check(test.response == twin.response and test.factor == twin.factor and test.line == twin.line,
		"Gleicher Startwert")
	for line in session.lines:
		check(absf(line.spacing-2.0) < 0.01 and line.entry < line.exit_index,"Stützpunkte")
		check(Array(line.limits).min() > 0 and Array(line.limits).min() < Array(line.limits).max(),"Kurvenprofil")
		for i in line.size:
			var v := line.limits[i]
			var next := line.limits[(i+1)%line.size]
			check(v*v <= next*next+12*line.spacing+0.001,"Bremsweg")
	for i in 5*Director.HZ+1:
		var frame := test.input(i+test.response,d,session.cars,session.lines)
		check(frame.reset == (i == 5*Director.HZ),"Regulärer Reset erst nach fünf Sekunden")
		if i == 2*Director.HZ:
			check(frame.brake > 0 and test.jams.size() == 1,"Rangieren nach zwei Sekunden")
		if i == 3*Director.HZ:
			check(frame.gas > 0,"Zweiter Anfahrversuch")
	check(d.resets == 0 and car.freeze,"KI ändert die Rennregeln nicht")
	while race.tick < 0:
		await physics_frame
	pedals(1,0,0)
	var origin := scene.car.position
	for i in 180:
		await physics_frame
	pedals(0,0,0)
	check(scene.car.position.distance_to(origin) > 2.0,"Echte Eingabe im Club")
	var previous := race.run_id
	key(KEY_ENTER)
	await physics_frame
	await physics_frame
	check(race.run_id == previous+1 and not is_instance_valid(car),"Neustart ohne alte Gegner")
	key(KEY_8)
	key(KEY_RIGHT)
	check(scene.race_ui.choices[0] == 3,"Freies Rennen")
	key(KEY_RIGHT)
	check(scene.race_ui.choices[0] == 4,"Arcade")
	key(KEY_RIGHT)
	key(KEY_ENTER)
	await physics_frame
	await physics_frame
	check(race.trial and session.cars.size() == 1 and session.lines.is_empty(),"Wechsel zur Zeitfahrt")
	print("Club | Fehler ",failures)
	quit(int(failures > 0))
