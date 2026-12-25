extends "res://tests/handling.gd"
const Spool = preload("../race/spool.gd")
const Systems = preload("../race/systems.gd")

func run() -> void:
	check(data.load_files().is_empty(),"Daten")
	for reverse: bool in [false,true]:
		var circuit := Circuit.new()
		root.add_child(circuit)
		check(circuit.build(data.track,reverse).is_empty(),"Kranbogen")
		for site in 3:
			var zone := Spool.new(circuit.track,site)
			check(zone.side_at(31) == zone.side_at(511),"Periodisch")
			var car := spawn(["V01","V02","V03"][site],Car.EASY)
			await physics_frame
			await launch(car,zone,circuit)
			await bump(car,zone,circuit,false)
			await bump(car,zone,circuit,true)
			car.free()
		circuit.free()
	print("Trommeln | Fehler ",failures)
	quit(int(failures > 0))

func place(car: Car, zone: Spool, circuit: Circuit, x: float, z: float) -> void:
	var pose := zone.frame.translated_local(Vector3(x,0,z))
	var road := circuit.ground(pose.origin)
	car.systems = Systems.new()
	car.systems.arcade = true
	car.systems.energy = 0
	car.reset_at(road.position+Vector3.UP*car.height,25,pose.basis.get_euler().y)
	car.gear = 3

func launch(car: Car, zone: Spool, circuit: Circuit) -> void:
	place(car,zone,circuit,zone.lane,17)
	var previous := car.position
	var highest := 0.0
	for tick in 216:
		car.systems.tick = tick
		zone.step(car,previous,0,0)
		Spool.flight(car)
		previous = car.position
		car.drive_input(DT,0.5,0,0,false)
		await physics_frame
		highest = maxf(highest,car.position.y-zone.frame.origin.y-car.height)
	var s := car.systems
	print(car.stock_id," | Gegenrichtung ",circuit.track.reverse," | Höhe ",snappedf(highest,0.01)," m | Landungen ",s.landings)
	check(s.jumps == 1 and s.landings == 1 and not s.bumps and s.energy == 100,"Sprung und Belohnung")
	check(highest > 1.25 and car.contacts == 4 and car.basis.y.y > 0.95,"Bodenhaftung nach Landung")
	place(car,zone,circuit,zone.lane,13)
	car.contacts = 4
	zone.step(car,car.position+zone.frame.basis.z,0,0)
	check(not car.systems.jumps,"Keine zweite Belohnung pro Runde")
	car.linear_velocity = -zone.frame.basis.z*10
	zone.step(car,car.position+zone.frame.basis.z,0,1)
	check(not car.systems.jumps,"Langsam überrollen")
	car.systems.lift = 10
	car.systems.reward = true
	car.systems.tick = 221
	Spool.flight(car)
	check(not car.systems.reward and not car.systems.energy,"Keine dauerhafte Immunität")

func bump(car: Car, zone: Spool, circuit: Circuit, shield: bool) -> void:
	place(car,zone,circuit,0,2)
	var s := car.systems
	s.tick = posmod(120-zone.offset,480)
	if shield:
		s.shield_until = s.tick+100
	var previous := car.position
	for i in 125:
		zone.step(car,previous,1+int(shield),0)
		Spool.flight(car)
		previous = car.position
		car.drive_input(DT,0.6,0,0,false)
		await physics_frame
		s.tick += 1
	check(s.bumps == int(not shield) and not s.shield_until,"Ein Treffer oder einmal Schild")
	check(-zone.frame.basis.z.dot(car.linear_velocity) > 15 and not s.energy,"Weiterfahrt ohne Bonus")
