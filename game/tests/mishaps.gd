extends "res://tests/course.gd"
const Systems = preload("../race/systems.gd")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() and not args[0].begins_with("--"):
		folder = args[0]
	scene = Start.new()
	scene.controls.path = "user://mishaps-test.cfg"
	root.add_child(scene)
	await process_frame
	scene.controls.defaults()
	key(KEY_8)
	scene.race_ui.choices[2] = int("--reverse" in args)
	key(KEY_ENTER)
	await physics_frame
	await physics_frame
	var session := scene.session
	var race := session.race
	var car := session.car
	var s := car.systems
	var d := race.drivers[0]
	while race.tick < 142:
		await physics_frame
	var direction := -1 if session.circuit.track.reverse else 1
	car.reset_at(Vector3(29*direction,car.height,0),25,0)
	for i in 65:
		await physics_frame
		if d.respawning:
			break
	check(s.impacts > 0 and s.explosions == 0 and not d.respawning and car.visible,"Frontalkontakt an der Bande")
	s.wrecked = true
	await physics_frame
	check(s.explosions == 1 and d.respawning and car.freeze and not car.visible,"Gefahrentreffer")
	var start := race.tick
	for i in Systems.CRASH:
		await physics_frame
		if i == 42:
			capture("explosion")
	print("Aufprall | ",race.tick-start," Ticks | ",car.position," | Geschützt bis ",d.protected_until)
	check(car.visible and not car.freeze and car.collision_layer == 0 and not d.respawning,"Wiedereinstieg")
	check(car.position.distance_to(Vector3(29*direction,0,0)) < 7 and -car.basis.z.x*direction > 0.95,"Unfallort und Richtung")
	check(d.sector == 0 and d.laps.is_empty() and not session.circuit.ground(car.position).is_empty(),"Strecke und Wertung")
	for i in 130:
		await physics_frame
		if i == 64:
			capture("abgesetzt")
	check(car.collision_layer == 2,"Schutz beendet")
	var at := car.position
	car.position = Vector3(310,1,-200)
	car.linear_velocity = Vector3.ZERO
	for i in 220:
		await physics_frame
	print("Abflug | ",at," zurück auf ",car.position)
	check(s.explosions == 2 and car.visible and car.position.distance_to(at) < 6,"Abflug und Rückkehr")
	while race.tick < d.protected_until or race.tick%288 != 166:
		await physics_frame
	var press := session.equipment.press
	var road := session.circuit.ground(press.pose.origin)
	car.reset_at(road.position+Vector3.UP*car.height,9,press.pose.basis.get_euler().y)
	for i in 20:
		await physics_frame
	check(s.squashes == 1 and s.flattened_until > race.tick,"Fallpresse")
	pedals(0,0,1)
	for i in 12:
		await physics_frame
	check(car.steering < -0.5,"Rechts lenkt nach links")
	pedals(0,0,0)
	for i in 48:
		await physics_frame
	capture("platt")
	if folder:
		check(car.shell.scale.y < 0.3,"Karosserie geplättet")
	for i in 100:
		await physics_frame
	pedals(0,0,1)
	for i in 12:
		await physics_frame
	check(car.steering > 0.5 and s.squashes == 1,"Lenkung wieder normal")
	if folder:
		check(car.shell.scale.y > 0.9,"Karosserie wiederhergestellt")
	pedals(0,0,0)
	print("Explosionen ",s.explosions," | Platt ",s.squashes," | Fehler ",failures)
	key(KEY_8)
	await process_frame
	quit(int(failures > 0))
