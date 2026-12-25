extends "res://tests/course.gd"
const Director = preload("../race/director.gd")
const Equipment = preload("../race/equipment.gd")
const Systems = preload("../race/systems.gd")
const Frame = preload("../race/input_frame.gd")
var kit: Equipment
var race: Director
var driver: Director.Driver
var s: Systems

func run() -> void:
	scene = Start.new()
	scene.controls.path = "user://equipment-test.cfg"
	root.add_child(scene)
	await process_frame
	scene.controls.defaults()
	key(KEY_8)
	key(KEY_LEFT)
	key(KEY_ENTER)
	await physics_frame
	await physics_frame
	kit = scene.session.equipment
	race = scene.session.race
	driver = race.drivers[0]
	s = driver.systems
	scene.set_physics_process(false)
	scene.set_process(false)
	driver.started = true
	race.phase = Director.Phase.RUNNING
	tick(1)
	damage()
	thin_gates()
	power()
	pickups()
	await attacks()
	await airborne()
	await manual()
	print("M06 Systeme | Fehler ",failures)
	quit(int(failures > 0))

func tick(value: int) -> void:
	race.tick = value
	for d in race.drivers:
		d.systems.tick = value

func thin_gates() -> void:
	var probe := Director.new()
	var gate := kit.gates[0]
	var starts := PackedVector3Array()
	var samples := []
	for i in 200:
		var x := lerpf(-5.95,5.95,i/199.0)
		var a := gate*Vector3(x,0.5,(i+0.5)/200.0*55/120)
		var b := a-gate.basis.z*55/120
		check(is_equal_approx(Equipment.crossing(gate,a,b),x),"Dünne Reihe")
		starts.append(a)
		samples.append({"marker":b})
	probe.setup(scene.circuit.track,false,1,starts)
	probe.gates[0] = gate
	probe.tick = 0
	probe.phase = Director.Phase.RUNNING
	probe.advance(samples)
	for d in probe.drivers:
		check(d.sector == 1,"Dünnes Tor")
	print("Schnitt | 200 versetzte Tor- und Reihendurchfahrten bei 198 km/h")

func damage() -> void:
	var state := Systems.new()
	state.impact(7,20,Vector3.BACK)
	state.impact(7,25,Vector3.BACK)
	check(state.impacts == 1 and is_equal_approx(state.damage[0],27.0),"Deckel")
	state.tick = 24
	state.impact(7,30,Vector3.BACK)
	check(state.impacts == 1,"Keine 24 getrennten Ticks")
	state.tick = 49
	state.impact(7,30,Vector3.FORWARD)
	check(state.impacts == 2 and state.damage[3] == 22.5,"Neuer Kontakt am Heck")
	state.damage = [10.0,10.0,10.0,9.0]
	state.service()
	check(state.damage == [0.0,0.0,5.0,9.0],"Reihenfolge und Rest")
	state.damage = [0.0,60.0,0.0,0.0]
	check(is_equal_approx(state.lateral(),0.928),"Fahrwerk")
	state.service()
	check(is_equal_approx(state.lateral(),0.958),"Reparierte Haftung")
	state.damage.fill(100.0)
	check(is_equal_approx(state.factor(0),0.8) and is_equal_approx(state.factor(2),0.85)
		and is_equal_approx(state.factor(3),0.6),"Schadensgrenzen")

	var peak := Systems.new()
	peak.impact(1,8,Vector3.LEFT)
	peak.impact(1,13,Vector3.BACK)
	check(peak.damage == [12.0,5.0,3.0,0.0] and peak.impacts == 1,"Stärkste Berührung")

func power() -> void:
	var state := Systems.new()
	for i in 120:
		state.tick = i
		state.power(true,true,80)
	check(is_equal_approx(state.energy,10.0) and state.boosting,"Verbrauch")
	for i in range(120,240):
		state.tick = i
		state.power(false,true,80)
	check(is_equal_approx(state.energy,10.0),"Ladepause")
	state.tick = 240
	state.power(false,true,20)
	state.power(false,false,80)
	check(is_equal_approx(state.energy,10.0),"Luft und Mindesttempo")
	for i in range(240,360):
		state.tick = i
		state.power(false,true,80)
	check(is_equal_approx(state.energy,12.0),"Nachladen")

func pickups() -> void:
	var gate := kit.gates[0]
	var a := gate*Vector3(2,0.5,4)
	var b := gate*Vector3(2,0.5,-4)
	kit.rows[0][0] = [3,7,2]
	kit.collect(driver,b,a)
	check(s.item == 0,"Rückwärts")
	s.item = 1
	kit.collect(driver,a,b)
	check(s.item == 1 and s.taken.is_empty(),"Voller Slot")
	check(kit.use(driver) and s.energy == 95,"Kapsel")
	kit.collect(driver,a,b)
	check(s.item == 2 and s.collected == 1,"Schnitt und ID")
	tick(2)
	check(not kit.use(driver) and s.item == 2,"Flicken ohne Schaden")
	s.damage = [9.0,16.0,1.0,0.0]
	tick(3)
	check(kit.use(driver) and s.damage == [9.0,0.0,1.0,0.0],"Flicken")
	kit.collect(driver,a,b)
	check(s.item == 0,"Keine Doppelaufnahme")
	driver.laps.append(5000.0)
	driver.protected_until = 10
	s.item = 3
	tick(9)
	check(not kit.use(driver) and s.item == 3,"Reset blockiert Einsatz")
	s.item = 0
	kit.collect(driver,a,b)
	check(s.item == 0,"Reset blockiert Aufnahme")
	tick(10)
	kit.collect(driver,a,b)
	check(s.item > 0 and s.collected == 2,"Neue Runde")
	driver.sector = 2
	gate = kit.gates[2]
	a = gate*Vector3.BACK
	b = gate*Vector3.FORWARD
	kit.collect(driver,a,b)
	kit.collect(driver,a,b)
	check(s.services == 1 and s.damage.max() == 0,"Service einmal")
	driver.laps.append(5000.0)
	s.energy = 50
	kit.collect(driver,a,b)
	check(s.energy == 85 and s.services == 2,"Intakter Service")
	tick(11)
	s.item = 3
	check(kit.use(driver) and s.shield_until == 491,"Prallschutz")
	s.impact(1,13,Vector3.BACK)
	check(is_equal_approx(s.damage[0],6.0) and s.shield_until == 0,"Halber Schaden")
	s.item = 8
	check(not kit.use(driver),"Zweite Aktion im selben Tick")
	tick(12)
	check(kit.use(driver) and s.wind_until == 492,"Windfang")
	tick(13)
	s.item = 7
	check(kit.use(driver) and s.grip_until == 373,"Profilband")
	print("Systeme | Schaden, Schub, Service, Doppelaufnahme, Sperren, P01–P03, P07–P08")

func attacks() -> void:
	var car := kit.cars[0]
	var rival := kit.cars[1]
	var v := rival.systems
	s.item = 5
	tick(599)
	check(not kit.use(driver) and s.item == 5,"Startschutz")
	tick(600)
	check(not kit.use(driver) and s.item == 5,"Fehlschuss")
	car.reset_at(Vector3(51,0.48,0),0,-PI/2)
	rival.reset_at(Vector3(59,0.48,0),0,-PI/2)
	kit.cars[2].reset_at(Vector3(66,0.48,4),0,-PI/2)
	race.drivers[2].sector = 1
	await physics_frame
	await physics_frame
	tick(601)
	check(kit.target(driver,false) == 1 and kit.target(driver,true) == 2,"Nächstes und vorderstes Ziel")
	v.shield_until = 700
	check(kit.use(driver) and v.shield_until == 0 and v.hits == 0,"Angriff abgewehrt")
	s.item = 5
	tick(840)
	check(not kit.use(driver) and s.item == 5,"Immunität")
	tick(841)
	rival.freeze = false
	check(kit.use(driver) and v.hits == 1,"Luftstoß")
	await physics_frame
	await physics_frame
	check(absf(rival.linear_velocity.z-2.0) < 0.1,"Mittiger Treffer nach rechts")
	s.item = 6
	tick(842)
	check(kit.use(driver) and kit.cars[2].systems.jam_until == 1022,"Funkstille")
	kit.cars[2].systems.power(true,true,80)
	check(not kit.cars[2].systems.boosting,"Schubsperre")
	s.item = 4
	tick(1100)
	car.reset_at(Vector3(1,0.48,0))
	check(not kit.use(driver) and s.item == 4,"Keine Falle am Start")
	tick(1101)
	car.reset_at(Vector3(51,0.48,0),0,-PI/2)
	check(kit.use(driver) and kit.pads.size() == 1,"Pad ablegen")
	rival.freeze = true
	rival.position = Vector3(49,0.48,0)
	kit.previous[1] = Vector3(44,0.48,0)
	tick(1172)
	kit.trigger_pads()
	check(kit.pads.size() == 1,"Vorlauf")
	tick(1173)
	kit.trigger_pads()
	check(kit.pads.is_empty() and v.glue_until == 1293 and v.lateral() == 0.85,"Erster Gegner")
	tick(1293)
	check(v.lateral() == 1.0,"Haftung zurück")
	s.item = 4
	kit.use(driver)
	tick(2013)
	kit.trigger_pads()
	check(kit.pads.is_empty(),"Pad abgelaufen")
	print("Angriffe | P04–P06, Sichtkegel, Platzierung, Immunität, seitlicher Impuls")

func airborne() -> void:
	var car := kit.cars[0]
	car.reset_at(Vector3(50,10,0),20,-PI/2)
	car.freeze = false
	s.item = 1
	s.energy = 15
	var frames: Array[Frame] = []
	for d in race.drivers:
		frames.append(Frame.new(2100,d.slot))
	frames[0].boost = true
	frames[0].item = true
	tick(2100)
	kit.step(frames)
	check(s.energy == 60 and not s.boosting and s.item == 0,"Gleichzeitig Extra und Schub in Luft")
	frames[0].item = false
	for i in 45:
		tick(2101+i)
		kit.step(frames)
		frames[0].apply(car,1.0/120)
		await physics_frame
	check(car.contacts == 0 and not car.airborne_force and s.energy == 60 and not s.boosting,"Luftphase")
	print("Luftphase | 45 Ticks | Energie ",s.energy," | Kontakte ",car.contacts)

func manual() -> void:
	scene.set_physics_process(true)
	scene.set_process(true)
	key(KEY_ENTER)
	await physics_frame
	await physics_frame
	while race.tick < 10:
		await physics_frame
	var d := race.drivers[0]
	var state := d.systems
	state.item = 1
	Input.action_press("use_item")
	Input.action_press("boost")
	await physics_frame
	await physics_frame
	Input.action_release("use_item")
	Input.action_release("boost")
	print("Eingabe ",state.item," ",state.used," ",state.boosting," ",state.energy)
	check(state.item == 0 and state.used == 1 and state.boosting and state.energy > 94,
		"Gemeinsame Tasten im Spiel")
	state.item = 7
	state.damage[1] = 50.0
	scene.car.rotation.z = PI
	scene.car.linear_velocity = Vector3.ZERO
	state.inverted = 239
	await physics_frame
	check(d.resets == 1 and d.reason == "Auf dem Dach" and state.item == 7 and state.damage[1] == 50 and scene.car.freeze,
		"Dachreset erhält Schaden und Slot")
	print("InputMap | Extra und Schub gleichzeitig | Dachreset ",d.resets)
