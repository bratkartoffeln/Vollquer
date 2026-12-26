extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Turbo = preload("../tracks/turbo.gd")
const Driver = preload("../tracks/rival_driver.gd")
var drive: Drive

func recharge() -> void:
	for fps: int in [30,36,72,120]:
		var gauge := Turbo.new()
		var dt := 1.0/fps
		for i in fps:
			gauge.advance(dt,true,0.4)
		check(gauge.active and gauge.charge==10,"Nach 36 Schritten")
		for i in fps*7:
			gauge.advance(dt,false,0.4)
		check(not gauge.active and is_equal_approx(gauge.charge,99.2),"Noch nicht voll")
		for i in ceili(fps*2.0/36):
			gauge.advance(dt,false,0.4)
		check(not gauge.active and gauge.charge==100,"Voll geladen")
		gauge.advance(dt,true,0.4)
		check(gauge.active and gauge.starts==2,"Neuer Impuls")
		gauge.interrupt()
		check(not gauge.active and gauge.charge==0,"Absage")
	var driver := Driver.new()
	driver.curve = 1.16
	driver.steering = -6
	driver.sight = 4
	driver.track = 0
	for k in [90,102,-156,-162]:
		check(driver.request(k,false,false,false,0.75),"Freigabe Kanada")
	for k in [91,101,-157,-161]:
		check(not driver.request(k,false,false,true,0.75),"Sperre Kanada")
	driver.track = 4
	for k in [41,53,-53]:
		check(not driver.request(k,false,false,true,0.75),"Sperre Österreich")
	driver.sight = 3
	check(not driver.request(70,false,false,false,0.75),"Sichtweite")
	driver.sight = 4
	driver.curve = 1.17
	check(not driver.request(70,false,false,false,0.75),"Kurve")
	driver.curve = 1.16
	driver.steering = 6.75
	check(not driver.request(70,false,false,false,0.75),"Lenkung")
	check(driver.request(70,false,false,true,0.75),"Sprung")
	check(not driver.request(70,true,false,true,0.75),"Bremse")
	check(not driver.request(70,false,true,true,0.75),"Fahrzeug gesperrt")

func bus(gas: bool) -> void:
	drive.choose(0)
	drive.spawn(8)
	var car := drive.car
	for tick in 100:
		await physics_frame
	if gas:
		pedals(1,0,0)
		for tick in 180:
			await physics_frame
	Input.action_press("boost")
	var samples := PackedInt32Array()
	var peak := 0.0
	for tick in 140:
		await physics_frame
		var kmh := car.linear_velocity.length()*3.6
		peak = maxf(peak,kmh)
		if tick%12==0:
			samples.append(roundi(kmh))
	check(car.systems.launches==1 and not car.systems.boosting,"Ein Impuls")
	print("Bus | Gas ",gas," | 0,1 s | km/h ",samples," | Spitze ",roundi(peak))
	pedals(0,0,0)
	if gas:
		check(absf(peak-254)<15 and samples[0]>=115,"Vollgas und Turbo")
	else:
		check(absf(peak-71)<5 and abs(samples[6]-71)<6 and abs(samples[10]-68)<6,"Schub aus dem Stand")
		for tick in 860:
			await physics_frame
		check(car.systems.launches==1 and car.systems.energy==100,"Halten verbraucht keine zweite Ladung")
	Input.action_release("boost")
	await physics_frame

func grid() -> void:
	drive.race.track = 0
	drive.race.start()
	drive.race.countdown = 0.01
	var field := drive.race.field
	var source := drive.fleet.handling
	var row := source.rival_engine
	check(row.size()==25 and source.rows[5][2]!=row[0],"Eigener Motor für den Spieler")
	for i in range(1,6):
		var motor := field.effects[i].driver.motor
		var slot := field.models[i]
		check(motor.rows[slot].slice(2,19)==row.slice(0,17),"Gemeinsamer Gegnerantrieb")
		check(motor.rows[slot][1]==source.rows[slot][1] and motor.refill_rate()==source.rows[slot][27]*36,"Masse und Ladung je Modell")
		var base := motor.max_speed()
		motor.select_class(2)
		check(is_equal_approx(motor.max_speed(),base*row[19]/row[17]),"Klassenfaktor")
		motor.select_class(0)
	var first := PackedInt32Array([-1,-1,-1,-1,-1,-1])
	pedals(1,0,0)
	for tick in 600:
		await physics_frame
		for i in range(1,6):
			var d := field.effects[i].driver
			check(d.motor.slot==field.models[i] and drive.car.handling.slot==5,"Eigenes Fahrzeug")
			if d.turbo.starts>0 and first[i]<0:
				first[i] = tick
		if tick in [60,120,180,240,360,480]:
			var speeds := [roundi(drive.car.linear_velocity.length()*3.6)]
			for i in range(1,6):
				speeds.append(roundi(field.speed[i]*3.6))
			print("Start | ",tick," | km/h ",speeds)
	print("Turbo | Erste Zündung in Ticks ",first)
	check(Array(first).max()>0,"Gegner zündet nach dem Start")
	pedals(0,0,0)
	var base := source.max_speed()
	var grip := source.grip(1)
	for skill in 4:
		drive.race.skill = skill
		drive.race.start()
		check(is_equal_approx(source.max_speed(),base*row[17+skill]),"Klasse Spielertempo")
		check(is_equal_approx(source.grip(1),grip*row[21+skill]),"Klasse Spielerhaftung")
	drive.race.menu()
	drive.race.input_key(KEY_ESCAPE)
	check(is_equal_approx(source.max_speed(),base),"Freie Fahrt ohne Klassenbonus")

func run() -> void:
	seed(27)
	recharge()
	drive = Drive.new()
	root.add_child(drive)
	await bus(false)
	await bus(true)
	await grid()
	print("Turbo | Fehler ",failures)
	quit(0 if failures==0 else 1)
