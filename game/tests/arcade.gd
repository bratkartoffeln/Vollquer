extends "res://tests/handling.gd"
const Systems = preload("../race/systems.gd")

func run() -> void:
	check(data.load_files().is_empty(),"Daten")
	var yard := Yard.new()
	root.add_child(yard)
	yard.build()
	for id: String in ["V01","V02","V03"]:
		var car := spawn(id,Car.EASY)
		await physics_frame
		var stock := await measure(car,false)
		var quick := await measure(car,true)
		check(quick.time < stock.time*0.8,"Antritt")
		check(quick.turn > stock.turn+5,"Kursänderung")
		check(quick.exit > 65,"Kurvenausgang")
		check(quick.turbo > stock.turbo+12,"Turboschub")
		await drift(car)
		await sustained(car)
		car.free()
	yard.free()
	var circuit := Circuit.new()
	root.add_child(circuit)
	check(circuit.build(data.track,false).is_empty(),"T01")
	for id: String in ["V01","V02","V03"]:
		var car := spawn(id,Car.EASY)
		car.systems = Systems.new()
		car.systems.arcade = true
		await physics_frame
		await hairpin(car,circuit)
		await scrape(car)
		car.free()
	pulse()
	print("Arcade | Fehler ",failures)
	quit(int(failures > 0))

func measure(car: Car, arcade: bool) -> Dictionary:
	car.systems = Systems.new()
	car.systems.arcade = arcade
	car.reset_at(Vector3(-75,car.height,0))
	var ticks := 0
	while car.linear_velocity.length() < 100/3.6 and ticks < 1500:
		car.drive_input(DT,1,0,0,false)
		await physics_frame
		ticks += 1
	var time := ticks*DT
	car.reset_at(Vector3(-75,car.height,0),25)
	car.gear = 3
	var initial := 0.0
	for i in 120:
		car.drive_input(DT,0.5,0,1,false)
		await physics_frame
		if i == 29:
			initial = -rad_to_deg(car.rotation.y)
	var turn := rad_to_deg(atan2(car.linear_velocity.x,-car.linear_velocity.z))
	var exit := car.linear_velocity.length()*3.6
	car.reset_at(Vector3(-75,car.height,0),60/3.6)
	car.gear = 2
	car.systems.energy = 100
	for i in 120:
		car.systems.tick = i
		car.systems.power(i >= 1 and i < 13,car.contacts >= 2,car.linear_velocity.length()*3.6)
		car.drive_input(DT,1,0,0,false)
		await physics_frame
	var turbo := car.linear_velocity.length()*3.6
	print("%s %s | 0–100 %.3f s | 250 ms %.1f° | 1 s %.1f° | Ausgang %.1f km/h | Turbo %.1f km/h" % [
		car.stock_id,"Arcade" if arcade else "Serie",time,initial,turn,exit,turbo])
	return {"time":time,"turn":turn,"exit":exit,"turbo":turbo}

func drift(car: Car) -> void:
	car.reset_at(Vector3(-75,car.height,0),25)
	car.gear = 3
	var angle := 0.0
	for i in 288:
		car.drive_input(DT,0.8,0,1.0 if i < 120 else 0.0,i >= 30 and i < 74)
		await physics_frame
		var v := car.linear_velocity*car.global_basis
		angle = maxf(angle,absf(rad_to_deg(atan2(v.x,-v.z))))
	var yaw := absf(rad_to_deg(car.angular_velocity.y))
	print(car.stock_id," Handbremse | max %.1f° | Restdrehung %.1f°/s" % [angle,yaw])
	check(angle > 7 and angle < 32 and yaw < 5,"Drift abfangen")

func pulse() -> void:
	var s := Systems.new()
	s.arcade = true
	s.energy = 100
	for i in 800:
		s.tick = i
		s.power(true,i > 0 and i < 20,90)
	check(s.launches == 0,"Kein Start in der Luft")
	s.power(false,true,90)
	for i in 800:
		s.tick += 1
		s.power(true,true,90)
	check(s.launches == 1 and s.boosts == 108 and s.energy == 100,"Ein Impuls, komplett nachgeladen")
	s.power(false,true,90)
	s.power(true,true,90)
	check(s.launches == 2,"Erneut auslösen")
