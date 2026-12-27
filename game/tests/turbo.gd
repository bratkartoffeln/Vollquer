extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Turbo = preload("../tracks/turbo.gd")
const Driver = preload("../tracks/rival_driver.gd")
const Handling = preload("../tracks/handling.gd")
var drive: Drive

func countdown_clicks() -> void:
	var gauge := Turbo.new()
	var clicks := [0]
	gauge.premature.connect(func(): clicks[0]+=1)
	for i in 61:
		gauge.countdown(true)
		check(clicks[0]==1+floori(i/30.0),"Klick vor Grün bei Schritt %d" % i)
	check(not gauge.active and gauge.charge==100 and gauge.starts==0,"Kein Schub vor Grün")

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
		var kmh := absf(car.classic_speed())*3.6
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
	check(drive.fleet.split_grid(5,0,2)==[5,0,9,6,1,3],"Bus und Coop im Windows-Startfeld")
	check(drive.fleet.split_grid(6,1,2)==[6,1,9,4,7,3],"Zwei Ersatzfahrer für Monster und Banana")
	for skill in 4:
		for first in 11:
			for second in 11:
				var grid := drive.fleet.split_grid(first,second,skill)
				for i in range(2,6):
					check(grid.find(grid[i])==i,"Eindeutiger KI-Wagen im Duell")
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

# 0x4232b2..0x423355 followed by 0x444eb0. The signed speed may
# disagree with the actual movement of the rear axle after a contact.
func axle_commands() -> void:
	var human := drive.fleet.handling
	human.prepare(6)
	var rival := Driver.new()
	rival.setup(human,5,drive.level)
	# A stationary rear axle has a zero map bearing in the original.
	for mirrored: bool in [true,false]:
		var east := Vector3.LEFT if mirrored else Vector3.RIGHT
		human.reset()
		human.rearward(Vector3.ZERO,east,0,mirrored)
		check(human.rearward(Vector3.ZERO,-east,30,mirrored),"Stehende Achse nach Westen")
		check(not human.rearward(Vector3.ZERO,east,-30,mirrored),"Stehende Achse nach Osten")
		check(not human.rearward(Vector3.FORWARD,east,30,mirrored),"Quer zur Fahrzeugrichtung")
		check(not human.rearward(Vector3.ZERO,east,30,mirrored),"Quer zur Gegenseite")
	for angle in [0.0,1.56,1.58,PI,4.70,4.72]:
		var backwards: bool = angle in [1.58,PI,4.70]
		for speed: float in [-30.0,30.0]:
			for gear in [1,2]:
				for motor: Handling in [human,rival.motor]:
					motor.reset()
					motor.gear = gear
					motor.requests = 30
					var forward := Vector3.FORWARD.rotated(Vector3.UP,4.072)
					motor.rearward(Vector3.ZERO,forward,0)
					var slip := motor.rearward(forward.rotated(Vector3.UP,angle),forward,speed)
					if motor.cpu:
						rival.engine_step(1.0/36,speed,slip)
					else:
						motor.advance(1.0/36,speed,1,not slip)
					var desired := 1 if backwards else 2
					check(motor.gear==desired and motor.requests==(0 if gear==desired else 31),
							"Gang und Zähler nach Achsbewegung")
	for speed: float in [-20.0,0.0,1.99,2.0,2.01,12.324437]:
		for backwards in [true,false]:
			rival.reset()
			rival.backing = true
			rival.brake = 100
			rival.engine_step(1.0/36,speed,backwards)
			var stop: bool = speed>2 and not backwards
			check(rival.locked==stop and rival.reverse_gear!=stop,"KI bremst vor R nur bei Vorwärtsbewegung")
	drive.spawn(8)
	var car := drive.car
	var motor := car.handling
	car.flight.strike(0,0,Vector2.ZERO)
	car.rotation.x = PI
	for backwards in [false,true]:
		motor.reset()
		motor.requests = 30
		var point := car.global_position-Vector3.FORWARD*car.wheels[2].position.z
		motor.previous_rear = point+Vector3.FORWARD*(1 if backwards else -1)
		car.flight_input(1.0/36,Vector3.FORWARD*30,40.0/72,1,0,0,false)
		check(car.selected_gear()==(1 if backwards else 2),"Achsrichtung beim Salto")
		motor.previous_rear = point+Vector3.FORWARD*(1 if backwards else -1)
		car.flight_input(1.0/36,Vector3.FORWARD*30,42.0/72,0,1,0,false)
		check(car.reversing==backwards,"R beim Rutschen trotz positivem Tempo")
	motor.reset()

# Repack a modified bus in memory, then exercise the normal scene loader.
# The shared rules resource must be restored before the next race.
func edited_gears() -> void:
	var rules := drive.fleet.rules
	if not rules:
		return
	var original := rules.car_scenes[5]
	var bus := original.instantiate() as Drive.Fleet.Vehicle
	check(not bus.use_vehicle_gears and bus.shift_delay_ticks==30,"Originalgetriebe als Vorgabe")
	bus.use_vehicle_gears = true
	bus.shift_delay_ticks = 2
	bus.speed_scale = 0.75
	bus.low_gear = PackedVector2Array([Vector2(0,24),Vector2(40,12),Vector2(90,0),Vector2(199,-40)])
	bus.high_gear = PackedVector2Array([Vector2(0,3),Vector2(40,42),Vector2(145,0),Vector2(199,-20)])
	var scene := PackedScene.new()
	var packed := scene.pack(bus)
	bus.free()
	check(packed==OK,"Fahrzeugszene packen")
	if packed!=OK:
		return
	var fleet := Drive.Fleet.new()
	rules.car_scenes[5] = scene
	var loaded := fleet.native_fleet()
	rules.car_scenes[5] = original
	check(loaded,"Eigene Fahrzeugwerte einlesen")
	if not loaded:
		return
	var human := fleet.handling
	human.prepare(6)
	human.slot = 5
	human.select_class(2)
	var rival := Driver.new()
	rival.setup(human,5,drive.level)
	rival.motor.select_class(2)
	for motor: Handling in [human,rival.motor]:
		var speed := 39.1/3.6
		check(motor.own_gears() and not motor.shared_curve(),"Fahrzeugkurven im Sechserfeld")
		check(motor.lookup(speed,false,false)==12 and motor.lookup(speed,true,false)==42,"Beide Stützstellen")
		check(is_equal_approx(motor.max_speed(),145*motor.scale()/3.6),"Drehzahlgrenze aus hohem Gang")
		check(motor.automatic_gear(speed,true)==2 and motor.automatic_gear(speed,false)==1,"Schaltpunkt mit Tempofaktor")
		motor.advance(1.0/36,speed,1)
		motor.advance(1.0/36,speed,1)
		check(motor.gear==1 and motor.requests==2,"Eigene Wartezeit")
		var prior := motor.pull
		var force := motor.advance(1.0/36,speed,1)
		var expected := motor.acceleration(speed,motor.cpu)
		check(motor.gear==2 and is_equal_approx(force,lerpf(prior,expected,0.2)),"Kraft und Schaltreihenfolge")
		motor.rev(1.0/36,speed,1,false,false)
		check(is_equal_approx(motor.engine_load,40.0/145*66),"Drehzahl für eigenen Gang")
		motor.manual = true
		motor.shift(-1)
		for step in 4:
			motor.advance(1.0/36,speed,1)
		check(motor.gear==1,"Handschaltung behält den gewählten Gang")
	human.slot = 4
	check(human.shared_curve() and human.automatic_gear(39.1/3.6,true)==1,"Nachbarfahrzeug unverändert")
	human.slot = 5
	human.prepare(6,2)
	check(not human.shared_curve() and human.lookup(0,false,false)==24,"Fahrzeugkurven im Duell")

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
	check(Vector2(initial.x,initial.z).distance_to(Vector2(111.94214,-35.72081))<0.001,"Startplatz Kanada")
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
			var speeds := [roundi(absf(drive.car.classic_speed())*3.6)]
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

# School Bus, class 2, German Windows release. Each row is a single
# engine update: speed, prior force, gas, gear, charge, extra, new force.
func force_samples() -> void:
	var motor := drive.fleet.handling
	var gauge := Turbo.new()
	motor.slot = 5
	motor.prepare(6)
	motor.select_class(2)
	for r in [
		[0.19444444,14000,1,1,97.5,0,243730.5625],
		[14.1889364,69500.70827,1,1,97.5,0,147586.20333],
		[38.3271462,39036.78847,1,2,97.5,0,60904.43078],
		[33.4511272,-1564.90881,1,2,70,0,25248.07295],
		[40.3533932,60967.716,0,2,30,0,-13876.69662],
		[56.6799857,551.82398,1,1,17.5,1,-3083.54081],
		[50.7887471,8331.73056,1,2,0,1,6265.38444],
	]:
		motor.reset()
		motor.gear = r[3]
		motor.extra = r[5]
		motor.pull = r[1]/1000.0
		gauge.charge = r[4]
		gauge.active = gauge.charge>0
		if r[4]==17.5:
			motor.requests = 30
		var force := motor.advance(1.0/36,r[0],r[2],true,gauge)*1000.0
		check(absf(force-r[6])<0.01,"Windows Motorkraft bei %s m/s" % r[0])
		if r[4]==17.5:
			check(motor.gear==2,"Erst Motorkraft, dann Gangwechsel")
	motor.prepare(1)
	motor.reset()

func place_samples() -> void:
	var motor := drive.fleet.handling
	motor.slot = 5
	motor.select_class(2)
	# Window clock, including the lights. A pass between samples
	# cannot grant or remove the bonus early.
	motor.prepare(6)
	motor.sample_place(182.232,1)
	motor.sample_place(364.232,6)
	check(motor.place_bonus==0,"Grenze bei genau 182 Schritten")
	motor.sample_place(364.752,3)
	motor.sample_place(388.0,1)
	check(motor.place_bonus==3,"Zuschlag nach Überholen beibehalten")
	motor.reset()
	check(motor.place_bonus==3 and motor.sampled_at==364.752,"Zuschlag nach Rückkehr")
	motor.sample_place(547.0,1)
	check(motor.place_bonus==0,"Vorsprung bei nächster Abfrage")
	# Bus after a side impact. Windows map axes projected onto XZ.
	motor.rearward(Vector3.ZERO,Vector3.FORWARD,0)
	var heading := Vector3(cos(4.072),0,sin(4.072))
	var rear := Vector3(4.272,0,-3.098)*0.045
	check(motor.rearward(rear,heading,12.324437),"Hinterachse rutscht trotz positiver Längsgeschwindigkeit zurück")
	var backwards := motor.rearward(2*rear,heading,2.0/3.6)
	check(backwards and not Handling.backward_slide(backwards,2.0/3.6),"Grenze bei 2 km/h")
	check(Handling.backward_slide(backwards,-2.01/3.6),"Schlupf über 2 km/h")
	check(not motor.rearward(rear,heading,-5),"Bewegung der Hinterachse nach vorn")
	# Place, speed, prior force, gear, slip past 90 degrees, new force.
	for r in [
		[3,44.251497,23281.78667,2,false,22625.42934],
		[3,-16.583142,31885.63398,2,true,32108.50718],
		[6,12.324437,63111.37144,2,true,57989.09715],
		[5,4.367559,76147.52213,1,false,77718.01771],
		[6,1.77181,-899.00142,1,false,15580.79887],
		[6,3.2710075,-1658.94475,1,false,15372.84420],
	]:
		motor.prepare(6)
		motor.reset()
		motor.sample_place(365,r[0])
		motor.pull = r[2]/1000.0
		motor.gear = r[3]
		var force := motor.advance(1.0/36,r[1],1,not r[4])*1000
		check(absf(force-r[5])<0.01,"Windows Motorkraft auf Platz %d bei %s m/s" % [r[0],r[1]])
	motor.prepare(1)
	motor.reset()
	check(motor.place_bonus==0 and motor.sampled_at==0,"Freie Fahrt ohne Zuschlag")

func launch(delay: int) -> void:
	# At 120 Hz, tick 29 is processed at exactly 0.25 s.
	drive.race.mode = drive.race.TRIAL
	drive.race.track = 0
	drive.race.skill = 2
	drive.race.slot = drive.fleet.ORDER.find(5)
	drive.race.start()
	drive.race.countdown = 0.12
	if delay<0:
		Input.action_press("boost")
	while drive.race.state==drive.race.GRID:
		await physics_frame
	var car := drive.car
	var gauge := car.systems.classic_turbo
	check(car.handling.place_bonus==0 and car.handling.sampled_at==0,"Zeitrennen ohne Aufholhilfe")
	check((gauge.click_wait>0)==(delay<0),"Klicken bei gehaltener Taste vor Grün")
	var total := 0.0
	var pulses := 0
	var fast := delay==16
	for tick in 180:
		if tick==delay:
			Input.action_press("boost")
		if tick==delay+8:
			Input.action_release("boost")
		if tick==delay+47:
			pedals(1,0,0)
		await physics_frame
		if car.handling.launch_kick>0:
			total += car.handling.launch_kick
			pulses += 1
			if pulses==1:
				check(is_equal_approx(car.handling.launch_kick,0.975),"Erster Startimpuls")
				check(absf(car.handling.pull*1000-2150049.74)<150,"Startkraft ohne Gas")
		if tick==delay+50:
			if drive.fx:
				check(is_equal_approx(drive.fx.boost_sample.volume_linear,1.0 if fast else 0.625),"Pegel beim Start")
			capture("turbo-start-"+str(delay))
		if gauge.starts and not gauge.active:
			break
	print("Start | Taste bei Tick ",delay," | Impulse ",pulses," | m/s ",car.classic_speed())
	check(gauge.starts==1 and not gauge.active and not gauge.fast_start,"Ein vollständiger Schub")
	check(pulses==(39 if fast else 0) and is_equal_approx(total,19.5 if fast else 0.0),"Zeitfenster für den Startturbo")
	if fast:
		check(absf(car.classic_speed()-69.183)<2,"Tempo bei leerer Anzeige im kanadischen Zeitrennen")
	else:
		check(car.classic_speed()<50,"Normaler Turbo ohne Startbonus")
	pedals(0,0,0)

func run() -> void:
	seed(27)
	recharge()
	countdown_clicks()
	drive = Drive.new()
	root.add_child(drive)
	automatic()
	edited_gears()
	force_samples()
	place_samples()
	axle_commands()
	await bus(false)
	await bus(true)
	await grid()
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	for delay in [-1,16,29,38]:
		await launch(delay)
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
		await process_frame
	print("Turbo | Fehler ",failures)
	quit(0 if failures==0 else 1)
