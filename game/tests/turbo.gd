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

func automatic() -> void:
	var motor := drive.fleet.handling
	for skill in 4:
		for player in 11:
			var slots := [player]
			for i in range(1,6):
				var rival := drive.fleet.opponent(player,skill,i)
				check(not slots.has(rival) and rival<10,"Eindeutige Gegner")
				slots.append(rival)
		motor.select_class(skill)
		for rate: int in [36,72,120]:
			motor.reset()
			for i in rate:
				motor.advance(1.0/rate,59.9/3.6,1)
			check(motor.gear==1 and motor.requests==0,"Niedriger Gang")
			for i in roundi(30.0*rate/36):
				motor.advance(1.0/rate,60.1/3.6,1)
			check(motor.gear==1 and motor.requests==30,"Wartezeit")
			motor.advance(1.0/36,0,1)
			check(motor.requests==0,"Unterbrochene Schaltfolge")
			for i in 31:
				motor.advance(1.0/36,60.1/3.6,1)
			check(motor.gear==2,"Hochschalten")
			for i in 31:
				motor.advance(1.0/36,59.9/3.6,1)
			check(motor.gear==1,"Herunterschalten")

	motor.reset()
	for i in 15:
		motor.advance(1.0/36,70,1)
	check(motor.extra==1 and motor.weak_steps==0,"Kraftreserve nach 15 Schritten")
	motor.advance(1.0/36,0,1)
	check(motor.extra==0,"Kraftreserve nach Anfahren")

func grid() -> void:
	drive.race.track = 0
	drive.race.skill = 2
	drive.race.start()
	drive.race.countdown = 0.01
	var field := drive.race.field
	var source := drive.fleet.handling
	var row := source.rival_engine
	check(row.size()==25 and source.rows[5][2]!=row[0],"Eigener Turbo für den Spieler")
	check(field.models==[5,9,6,1,3,4],"Profi mit Ersatz für Bus")
	check(source.shared_curve(),"Schulbus im Sechserfeld")
	var initial := drive.car.position
	check(Vector2(initial.x,initial.z).distance_to(Vector2(112.06,-35.62))<0.1,"Startplatz Kanada")
	for i in range(1,6):
		var delta := field.cars[i].position-initial
		check(absf(delta.dot(drive.car.basis.z)-8.1*floorf(i/2.0))<0.6,"Reihenabstand")
		check(absf(delta.dot(drive.car.basis.x)+(5.4 if i%2 else 0.0))<0.8,"Seitlicher Abstand")
	for i in range(1,6):
		var motor := field.effects[i].driver.motor
		var slot := field.models[i]
		check(motor.correction==source.rival_pull[22+slot] and source.correction==0,"KI-Zuschlag")
		check(motor.shared_curve()==(slot in range(1,6)) and motor.cpu,"Kennlinie nach Tabellenplatz")
		check(motor.rows[slot][1]==source.rows[slot][1] and motor.refill_rate()==source.rows[slot][27]*36,"Masse und Ladung je Modell")
		var base := motor.max_speed()
		motor.select_class(0)
		check(is_equal_approx(motor.max_speed(),base*row[17]/row[19]),"Klassenfaktor")
		motor.select_class(2)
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
			if tick==240:
				check(abs(speeds[0]-179)<8 and speeds.slice(1).min()>160,"Feldtempo nach zwei Sekunden")
	print("Turbo | Erste Zündung in Ticks ",first)
	check(Array(first).max()>0,"Gegner zündet nach dem Start")
	pedals(0,0,0)
	var base := source.max_speed()
	var grip := source.grip(1)
	for skill in 4:
		drive.race.skill = skill
		drive.race.start()
		check(is_equal_approx(source.max_speed(),base*row[17+skill]/row[19]),"Klasse Spielertempo")
		check(is_equal_approx(source.grip(1),grip*row[21+skill]/row[23]),"Klasse Spielerhaftung")
	drive.race.menu()
	drive.race.input_key(KEY_ESCAPE)
	check(not source.shared_curve() and is_equal_approx(source.max_speed(),source.rows[5][15]*row[19]/3.6),"Einzelner Bus")

func run() -> void:
	seed(27)
	recharge()
	drive = Drive.new()
	root.add_child(drive)
	automatic()
	await bus(false)
	await bus(true)
	await grid()
	print("Turbo | Fehler ",failures)
	quit(0 if failures==0 else 1)
