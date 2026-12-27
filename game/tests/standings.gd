extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Standing = preload("../tracks/standing.gd")
const Field = preload("../tracks/field.gd")
const Grid = preload("../tracks/surface_grid.gd")

func at(racer: Standing, slot: int) -> void:
	racer.observe(PackedInt32Array([slot,slot,slot,slot]),true)

func checkpoints() -> void:
	var racer := Standing.new(179)
	at(racer,178)
	at(racer,0)
	check(racer.laps==0,"Startdurchfahrt")
	at(racer,88)
	at(racer,132)
	at(racer,178)
	at(racer,0)
	check(racer.laps==0 and racer.quarters==0,"Übersprungenes Viertel")
	at(racer,-43)
	check(racer.quarters==0,"Letzter Abschnitt vor dem Viertel")
	at(racer,-44)
	at(racer,88)
	at(racer,-132)
	check(racer.quarters==3,"Absoluter Abschnitt auf einem Nebenweg")
	at(racer,175)
	at(racer,0)
	check(racer.laps==0,"Letzter Abschnitt fehlt")
	at(racer,178)
	check(racer.laps==0,"Rückwärts über die Linie")
	racer.observe(PackedInt32Array([178,178,0,0]),true)
	check(racer.laps==1 and racer.section==178 and racer.quarters==0,"Vorderer Kontakt am Ziel")
	check(racer.score()==189*30+1,"Kein doppelter Fortschritt am Ziel")
	at(racer,0)
	at(racer,178)
	at(racer,0)
	check(racer.laps==1,"Kein Pendeln")
	at(racer,4)
	racer.observe(PackedInt32Array([4,5,5,5]),true)
	check(racer.section==4 and racer.age==1,"Geteilte Hinterachse")
	for i in 45:
		at(racer,4)
	check(racer.age==29,"Zeit im Abschnitt")
	at(racer,5)
	check(racer.age==0 and racer.score()==194*30,"Abschnitt vor Zeit")

func positions(field: Field) -> void:
	for i in 6:
		at(field.racers[i],i+1)
	field.physics_ticks = 99
	field._rank(false)
	check(field.order==[0,1,2,3,4,5],"Aufstellung nach Grün")
	field.physics_ticks += 1
	field._rank(false)
	check(field.order==[5,4,3,2,1,0],"Positionen ab Schritt 250")
	at(field.racers[0],6)
	at(field.racers[5],6)
	field._rank(false)
	check(field.order[0]==5,"Länger im selben Abschnitt")
	at(field.racers[0],6)
	field._rank(false)
	check(field.order[0]==0,"Gleichstand nach Startplatz")
	field.lap_limit = 1
	var count := field.racers[0].count
	var width := count>>2
	for i in [3,2]:
		for s in [width,2*width,3*width,count-1,0]:
			field._observe(i,PackedInt32Array([s,s,s,s]),true,false)
		field._rank(false)
	check(field.order[0]==3 and field.order[1]==2,"Zielreihenfolge bleibt erhalten")

# Optional local recording. Read the six raw car states and compare all
# positions, without inferring the section or age from the observed rank.
func replay(path: String) -> void:
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string(path))
	var field := Field.new()
	field.order.assign([0,1,2,3,4,5])
	for i in 6:
		field.racers.append(Standing.new(179))
	var matches := 0
	var lag := 0
	for row: Array in data[2]:
		var expected := [0,0,0,0,0,0]
		field.physics_ticks = maxi(0,floori((row[3]-200)*2))
		for i in 6:
			var c: Array = row[2][i]
			var racer := field.racers[i]
			racer.section = int(c[3])
			racer.laps = int(c[7])
			racer.quarters = int(c[8])
			racer.age = int(c[14])
			expected[int(c[9])-1] = i
		var prior := field.order.duplicate()
		field._rank(false)
		if expected==field.order:
			matches += 1
		elif expected==prior:
			lag += 1
	print("Windows | identisch ",matches," | vorherige Reihenfolge ",lag," | gesamt ",data[2].size())
	check(matches+lag==data[2].size() and matches>0.99*data[2].size(),"Platzierungen")

func catch_up(drive: Drive) -> void:
	var race := drive.race
	race.save_path = "user://test-standing.cfg"
	race.mode = race.CUP
	race.cup_boxes = PackedInt32Array([5,4,3,2,1,0])
	race.start()
	var motor := drive.car.handling
	check(motor.place_bonus==1.0 and motor.sampled_at==0,"Anfangswert vor Ampel")
	for tick in ceili(race.duration*120):
		race.step(1.0/120)
	check(race.state==race.RUNNING and motor.place_bonus==7.5,"Letzte Startbox in der Meisterschaft")
	var sampled := motor.sampled_at
	check(sampled>182 and sampled<183,"Erste Messung während Rot-Gelb")
	for i in range(1,6):
		var cpu := race.field.effects[i].driver.motor
		cpu.sample_place(365,6)
		check(cpu.place_bonus==0,"Kein Platzbonus für die KI")
	race.input_key(KEY_ESCAPE)
	for tick in 610:
		race.step(1.0/120)
	check(motor.sampled_at==sampled and race.time==0,"Aufholhilfe pausiert")
	race.input_key(KEY_ESCAPE)
	race.field.order.assign([0,5,4,3,2,1])
	race.time = (sampled+182)/36-race.duration-1.0/120
	race.step(1.0/120)
	check(motor.place_bonus==7.5,"Zuschlag bis zum Ablauf")
	race.step(1.0/120)
	check(motor.place_bonus==0,"Zuschlag nach Wechsel an die Spitze")
	race.mode = race.PURSUIT
	race.start()
	check(motor.sampled_at==0 and motor.place_bonus==1,"Neustart ohne vorherigen Zuschlag")
	for tick in ceili(race.duration*120):
		race.step(1.0/120)
	race.field.order.assign([1,2,0,3,4,5])
	race.time = 4.7
	race.step(1.0/120)
	check(motor.place_bonus==3,"Dritter im Verfolgermodus")
	race.mode = race.TRIAL
	race.start()
	check(motor.place_bonus==0 and motor.sampled_at==0,"Wechsel zum Zeitfahren")

func airborne_finish(drive: Drive) -> void:
	# A crest after the long Brazilian jump can carry the car over the
	# whole finish strip. No wheel touches the road while passing slot 0.
	var race := drive.race
	race.mode = race.TRIAL
	race.track = 3
	race.laps = 1
	race.slot = 0
	race.start()
	race.countdown = 0
	race.step(1.0/120)
	var racer := race.field.racers[0]
	racer.quarters = 3
	racer.last_probe = 207
	racer.section = 207
	var car := drive.car
	var origin := Vector3(149,-10.71,-16)
	drive.place_on_road(origin,Vector3.UP,PI,45)
	drive.takeoff = car.position
	drive.drop = -3
	car.flight.hill_ground = origin.y
	car.flight.start(PI,0,0,0,true)
	drive._depart(drive.Flight.CREST,Vector3.BACK*45)
	drive.set_physics_process(true)
	for tick in 42:
		await physics_frame
	check(drive.jump>=0 and race.rolling() and racer.laps==1 and racer.section==207,"Brasilien im Flug gewertet")
	var finish := race.time
	for tick in 60:
		await physics_frame
	check(drive.jump<0 and not car.freeze and car.position.z>0,"Landung nach der Ziellinie")
	check(racer.laps==1 and race.time==finish and race.field.finish_times[0]==finish,"Keine doppelte Zeitnahme")
	drive.set_physics_process(false)
	# Repeat on the opponent's independent 72 Hz clock. The finish
	# can be reached with a single front corner before landing.
	var field := Field.new()
	field.lap_limit = 1
	field.setup(drive.level,drive.fleet,5,false,2)
	var other := field.racers[1]
	other.quarters = 3
	other.last_probe = 207
	other.section = 207
	field.progress[1] = field.line.length-16
	var node := field.cars[1]
	node.position = origin
	var flight := field.effects[1].flight
	flight.hill_ground = origin.y
	flight.launch(flight.CREST,node,Vector3.BACK*45,-3,PI,0,0)
	for step in 24:
		field.race_clock += Field.STEP
		field._air_step(1,drive.level,Field.STEP)
	check(flight.jump>=0 and field.finish_times[1]>0 and other.finished==1,"Gegner im Flug platziert")
	check(field.placed==1 and other.laps==1 and other.section==207,"Ein Zielkontakt ohne Bodenwechsel")

func drive_lap(drive: Drive) -> void:
	var race := drive.race
	race.save_path = "user://test-standing.cfg"
	race.config.clear()
	race.track = 0
	race.slot = 0
	race.mode = race.TRIAL
	race.laps = 1
	race.skill = 2
	race.obstacles = false
	race.start()
	drive.set_physics_process(true)
	var line := race.field.line
	var car := drive.car
	var seen := 0
	for tick in 12600:
		if race.state==race.RESULTS:
			break
		seen |= 1<<race.field.racers[0].quarters
		if tick%4==0 and race.state==race.RUNNING:
			var speed := car.linear_velocity.slide(Vector3.UP).length()
			var ahead := race.field.progress[0]+clampf(speed*0.48,8,24)
			var target: Vector3 = (line.at(ahead)-car.position).slide(Vector3.UP)
			var error := (-car.basis.z.slide(Vector3.UP)).signed_angle_to(target,Vector3.UP)
			pedals(1,0,clampf(-error*3.1+car.angular_velocity.y*0.17,-1,1))
		await physics_frame
	pedals(0,0,0)
	print("Bus | Sekunden ",race.time," | Meter ",race.field.progress[0]," | Viertel ",seen,
		" | Runden ",race.field.completed," | Explosionen ",car.systems.explosions)
	check(seen==15 and race.state==race.RESULTS and race.field.completed==1,"Kanada mit Fahrereingaben")
	check(race.field.progress[0]<line.length and race.field.progress[0]>line.length-30,"Zielkontakt vor Tor 1")

	var finish := car.position
	var duration := race.time
	var initial := car.classic_speed()
	var stopped := -1.0
	for tick in 408:
		await physics_frame
		if tick%24==0 and tick<=192:
			print("Ausrollen ",tick," | Tempo ",car.classic_speed()," | Weg ",finish.distance_to(car.position))
		if stopped<0 and absf(car.classic_speed())<0.25:
			stopped = race.finish_age
	check(race.time==duration and race.field.finish_times[0]==duration,"Spielerzeit eingefroren")
	check(stopped>0.4 and stopped<3 and car.freeze,"Gebremst und angehalten")
	check(initial>1 and finish.distance_to(car.position)>5,"Ausrollen statt Sofortstopp")

func run() -> void:
	checkpoints()
	var drive := Drive.new()
	root.add_child(drive)
	drive.set_physics_process(false)
	for i in 7:
		for mirror in [false,true]:
			drive.choose(i,mirror)
			var grid := drive.level.surface_grid
			check(grid.slot_count==[179,143,209,208,206,178,242][i],"Tabellenlänge")
			check(grid.slots.size()*Grid.STRIDE==grid.strips.size(),"Abschnitte aller Streifen")
			check(grid.slots.has(0) and grid.slots.has(grid.slot_count-1),"Zielkontakt")
			check(grid.slots.has(-drive.level.forks[0]-2),"Nebenstrecke")
			for j in range(0,drive.level.forks.size(),4):
				var entrance := drive.level.forks[j]+1
				check(grid.slots.has(-entrance) and not grid.slots.has(entrance),"Vorzeichen an der Einfahrt")
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false)
	positions(field)
	var args := OS.get_cmdline_user_args()
	if args.size():
		replay(args[0])
	catch_up(drive)
	await airborne_finish(drive)
	await drive_lap(drive)
	drive.queue_free()
	await process_frame
	print("Runden und Plätze | Fehler ",failures)
	quit(1 if failures else 0)
