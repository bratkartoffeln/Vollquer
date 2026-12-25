extends "res://tests/handling.gd"
const Systems = preload("../race/systems.gd")

func wall(yard: Yard, at: Vector3, size: Vector3) -> void:
	var body := yard.floor_box("Bande","Bande",at,size)
	body.collision_layer = 4
	body.collision_mask = 2
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = 0.025

func drive(car: Car, gas: float, boost := false) -> void:
	var s := car.systems
	s.tick += 1
	s.power(boost,car.contacts > 0,car.linear_velocity.length()*3.6)
	car.drive_input(DT,gas,0,0,false)
	check(car.transform.is_finite() and car.linear_velocity.is_finite() and car.angular_velocity.is_finite(),"Pose")

func run() -> void:
	check(data.load_files().is_empty(),"Katalog")
	var yard := Yard.new()
	root.add_child(yard)
	yard.build()
	wall(yard,Vector3(-80,0.6,-16),Vector3(80,1.4,0.2))
	var car := spawn("V01",Car.EASY)
	await physics_frame
	var previous := 0.0
	for kmh: float in [20,40,60]:
		car.systems = Systems.new()
		car.reset_at(Vector3(-80,car.height,-13),kmh/3.6)
		for i in 45:
			drive(car,0)
			await physics_frame
		var amount := float(car.systems.damage[0])/0.60
		print("Wand ",kmh," km/h | ",car.systems.damage," | Treffer ",car.systems.impacts)
		check(amount > previous and car.systems.impacts == 1,"Frontschaden")
		check(absf(amount-0.2*pow(kmh/3.6-3,2)) < 2.0,"Stoßformel")
		previous = amount
	car.systems = Systems.new()
	car.reset_at(Vector3(-104,car.height,-14.5),20,deg_to_rad(-76))
	for i in 240:
		drive(car,0.6)
		await physics_frame
	print("Schleifen 2 s | ",car.systems.impacts," | ",car.systems.damage," | Weg ",car.position.x+104)
	check(car.systems.impacts == 1 and car.position.x > -90,"Streifkontakt")
	car.free()
	car = spawn("V02",Car.EASY)
	await physics_frame
	var nearest := INF
	var hits := 0
	for run_id in 200:
		car.systems = Systems.new()
		car.reset_at(Vector3(-99+run_id*0.19,car.height,-7.0-run_id*0.0023),55)
		car.gear = 5
		for i in 32:
			drive(car,1,true)
			await physics_frame
			nearest = minf(nearest,car.position.z)
		if car.systems.impacts > 0 and car.systems.boosts > 0:
			hits += 1
	check(hits == 200 and nearest > -16,"Dünne Bande")
	print("Bande 20 cm | 198 km/h | Schub | Treffer ",hits,"/200 | min z ",nearest)
	car.free()
	wall(yard,Vector3(-82.5,0.6,6),Vector3(0.2,1.4,44))
	wall(yard,Vector3(-77.5,0.6,6),Vector3(0.2,1.4,44))
	var field: Array[Car] = []
	for i in 8:
		car = spawn("V01",Car.EASY)
		car.systems = Systems.new()
		car.reset_at(Vector3(-81+2*(i%2),car.height,-11+6*(i/2)),12+i)
		field.append(car)
	for i in 360:
		for v in field:
			drive(v,0.8)
		await physics_frame
	var damaged := 0
	for v in field:
		if v.systems.impacts > 0:
			damaged += 1
		check(v.position.z > -16 and absf(v.position.x+80)<2.5,"Engstelle")
		v.free()
	print("Engstelle | ",damaged,"/8 mit Schaden")
	check(damaged == 8,"Karambolage")
	print("M06 Kontakt | Fehler ",failures)
	quit(int(failures > 0))
