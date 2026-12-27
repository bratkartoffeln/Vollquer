extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Signs = preload("../tracks/course_signs.gd")
const Field = preload("../tracks/field.gd")
const STEP := 1.0/36
var drive: Drive

# First car at initialization (map X, map Z, heading in radians).
func start_boxes(track: int, mirror: bool) -> void:
	var starts := [
		Vector3(28087.60317,24806.20425,3.47714409),
		Vector3(26365.14346,28522.06706,0.01463310),
		Vector3(20197.40271,30432.85658,5.60789279),
		Vector3(28823.69163,25536.86763,1.70205056),
		Vector3(22669.53138,22311.77166,5.17453734),
		Vector3(26525.12430,27855.49247,2.43479120),
		Vector3(25136.56445,29208.60984,5.50018522)]
	var first: Vector3 = starts[track]
	var field := Field.new()
	var level := drive.level
	field.setup(level,drive.fleet,5,true)
	var origin := (Vector2(first.x,first.y)-Vector2(25600,25600))*0.045
	var forward := Vector2.from_angle(first.z)
	for slot in 6:
		var side := Field.SIDE if slot%2==0 else -Field.SIDE
		var distance := Field.FIRST_ROW-Field.ROW_SPACE*floorf(slot/2.0)
		var pose := field.grid_pose(level,side,distance)
		var column := (1-slot%2) if mirror else slot%2
		var expected := origin-forward*8.1*floorf(slot/2.0)+forward.orthogonal()*5.4*column
		var heading := 1.5*PI-first.z
		if mirror:
			expected.x = -expected.x
			heading = -heading
		var actual := Vector2(pose.origin.x,pose.origin.z)
		check(actual.distance_to(expected)<0.0002,"Platz %d auf Strecke %d" % [slot,track])
		check(absf(angle_difference(heading,pose.basis.get_euler().y))<0.000001,"Ausrichtung am Start")
		check(level.sector_at(pose.origin)>=0,"Bodenkontakt %d auf Strecke %d" % [slot,track])
		if not slot and not mirror:
			check(Field.Weather.Random.grid_seed(actual.x)==int(first.x),"Startwert Strecke %d" % track)

func courses() -> void:
	for i in 7:
		for mirror in [false,true]:
			check(drive.choose(i,mirror),"Strecke")
			start_boxes(i,mirror)
			var level := drive.level
			var codes := level.sign_codes
			check(codes.size()==level.route.size()+level.side_route.size(),"Beide Spalten")
			check(codes.size()-codes.count(0)==[84,92,153,114,103,117,126][i],"Hinweise %d" % i)
			var signs := Signs.new()
			for j in codes.size():
				signs.advance(STEP,level,j,level.recovery_angles[j])
				var id := codes[j]-1
				if mirror and id>=0:
					id = [1,0,3,2,5,4,7,6,8,9,11,10,12,13,14,15][id]
				check(signs.tile==(-1 if signs.blink in [4,5,6,7,12,13,14,15,20,21,22,23] else id),"Kachel")
				check((signs.current<0)==(j>=level.route.size()),"Vorzeichen der Spalte")
			check(signs.wrong==0,"Fahrtrichtung")

func grid() -> void:
	var race := drive.race
	race.track = 0
	race.skill = 2
	race.slot = Drive.Fleet.ORDER.find(3)
	race.start()
	# Windows, immediately after placing the six cars, before suspension
	# movement during the start lights shifts them down the incline.
	var positions := [Vector2(28087.603,24806.204),Vector2(28048.088,24919.512),
		Vector2(28257.564,24865.476),Vector2(28218.050,24978.784),
		Vector2(28427.526,24924.749),Vector2(28388.011,25038.056)]
	check(race.field.route_random.seed==28087,"Windows-Startwert in Kanada")
	var solo := race.field.grid_pose(drive.level,0.0).origin
	var center := (Vector2(28067.846,24862.858)-Vector2(25600,25600))*0.045
	check(Vector2(solo.x,solo.z).distance_to(center)<0.0002,"Mittiger Start im Zeitrennen")
	for i in 6:
		var at := drive.car.position if not i else race.field.cars[i].position
		var measured := Vector2(at.x,at.z)/0.045+Vector2(25600,25600)
		var distance := measured.distance_to(positions[i])
		var relative := (at-drive.car.position)/0.045
		check(Vector2(relative.x,relative.z).distance_to(positions[i]-positions[0])<0.03,"Abstand im Feld")
		print("Startplatz ",i+1," | Abweichung ",distance)
		check(distance<0.005,"Startplatz Kanada %d" % i)
	var mask := drive.hud.panel.instruments.masks
	check(mask.get_region(Rect2i(476,352,20,24)).get_data().count(0)==307,"Strich der Zeitanzeige")
	for t in range(1,201):
		drive._physics_process(STEP)
		var arrow := (t in range(64,72) or t in range(80,88) or t in range(96,104)
			or t in range(112,120) or t in [128,129])
		check(race.show_arrow()==arrow,"Startpfeil %d" % t)
		if t in [32,86,199,200]:
			drive._process(STEP)
			check(drive.hud.panel.waiting==(t<200) and drive.hud.panel.warning<0,"Zeitfeld und Startlinie")
			if not folder.is_empty():
				await process_frame
				await process_frame
				capture("start-%03d" % t)

func contacts() -> void:
	# Player centres, heading and probe scale on the way out and back.
	var points := [Vector3(93.058,-3.7434,-42.2393),Vector3(76.6149,-3.7611,-47.9826),
		Vector3(62.8706,-3.838,-52.7941),Vector3(30.2225,-2.1791,-104.868),
		Vector3(31.0095,-2.6067,-102.1781),Vector3(30.9559,-2.6786,-101.4277),
		Vector3(30.8856,-3.1038,-97.7241)]
	var signs := Signs.new()
	var flight := drive.car.flight
	for i in points.size():
		var yaw: float = [1.23566,1.23535,1.23535,3.78043,3.74511,3.73647,3.71052][i]
		var scale: float = [1.63067,1.70443,1.83204,1.09085,1.14272,1.14726,1.01461][i]
		flight.measure(points[i],yaw,scale,true)
		var sector := signs.contact_sector(drive.level,drive.camera,flight.rear_contacts)
		print("Messpunkt ",i," | Abschnitt ",sector)
		check(sector==[0,1,2,10,10,9,9][i],"Kontakt %d" % i)

func warnings() -> void:
	var signs := drive.signs
	var level := drive.level
	var yaw := level.recovery_angles
	check(drive.camera.sector>=0 and level.sign_codes[drive.camera.sector]==0,"Kein Hinweis im Startfeld")
	check(Signs.road_slot(level,level.route.size())==-35,"Abzweigung Kanada")
	for i in 32:
		var sector := i/8
		signs.advance(STEP,level,sector,yaw[sector])
		var shown := i+1>=24 or (i+1)%8<4
		check(signs.tile==(2 if shown else -1),"Blinken über Abschnittsgrenzen")
	drive._process(0)
	check(drive.hud.panel.warning==2 and drive.race.light==3,"Hinweis schon während Grün")
	if not folder.is_empty():
		await process_frame
		await process_frame
		capture("kurve")
	signs.advance(STEP,level,9,yaw[9])
	check(signs.blink==0 and signs.tile==-1,"Hinweis beendet")
	signs.advance(25*STEP,level,10,yaw[10]+PI)
	check(signs.wrong==25 and signs.tile==5,"Keine Warnung beim Drehen")
	signs.advance(STEP,level,9,yaw[9]+PI)
	check(signs.wrong==26 and signs.tile==15 and signs.blink==24,"Falsche Richtung")
	if not folder.is_empty():
		await process_frame
		await process_frame
		capture("falschfahrt")
	signs.advance(STEP,level,9,yaw[9])
	check(signs.wrong==25 and signs.tile==-1,"Warnung endet")
	signs.advance(5.0,level,9,yaw[9]+PI)
	check(signs.wrong==120,"Begrenzung")
	signs.advance(5.0,level,9,yaw[9])
	check(signs.wrong==0,"Abbau")

# Last distinct Windows samples under the start lights, before green.
func settling() -> void:
	var race := drive.race
	race.mode = race.SINGLE
	race.slot = 0
	race.skill = 2
	var expected: Array[Vector3] = [
		Vector3(28090.143,-179.151,24808.417),Vector3(26367.611,97.345,28524.596),
		Vector3(20199.212,-1606,30435.583),Vector3(28826.274,-505,25539.156),
		Vector3(22671.134,-13.861,22314.606),Vector3(26527.995,-697.781,27858.459),
		Vector3(25138.870,-566.761,29211.174)]
	var settled: Transform3D
	for i in 7:
		race.track = i
		race.start()
		var field := race.field
		var initial := drive.car.position
		var seed_value := field.route_random.seed
		for t in 396:
			race.step(1.0/72)
			if i==4 and t==20:
				check(absf(initial.y-drive.car.position.y-46.2*0.021)<0.001,"Fall vor dem Aufsetzen")
				check(absf(drive.car.rotation.x+0.13057)<0.002,"Neigung vor dem Aufsetzen")
		check(race.state==race.GRID and drive.car.freeze and race.time==0 and field.race_clock==0,"Start gesperrt")
		check(field.route_random.seed==seed_value,"Startwert vor dem Absinken")
		var pos := drive.car.position-Vector3.UP*drive.car.height
		var target := (expected[i]-Vector3(25600,5,25600))*Vector3(0.045,0.021,0.045)
		check(pos.distance_to(target)<0.012,"Startampel Strecke %d" % i)
		if i==1:
			for j in [2,4]:
				var z := 28516.593 if j==2 else 28513.946
				check(absf(field.cars[j].position.z-(z-25600)*0.045)<0.005,"Bande am US-Startplatz %d" % j)
		if i==5:
			check(absf(drive.car.rotation.z-0.05182)<0.001,"Querneigung auf Island")
			settled = drive.car.transform
	for rate in [36,120]:
		race.track = 5
		race.start()
		race.suspend()
		race.step(1.0)
		check(race.field.grid_steps==0,"Pause hält Startampel an")
		race.resume_race()
		for t in int(5.5*rate):
			race.step(1.0/rate)
		check(race.field.grid_steps==396 and drive.car.transform.is_equal_approx(settled),"Start bei %d Hz" % rate)
		race.step(race.countdown)
		check(race.state==race.RUNNING and not drive.car.freeze and race.field.grid_steps==400,"Freigabe bei Grün")
		check(drive.car.linear_velocity.length()>0.001 and drive.car.linear_velocity.length()<0.02,"Hangbewegung bei Grün")
	race.mode = race.TRIAL
	race.track = 2
	for skill in [2,3]:
		race.skill = skill
		race.start()
		race.step(1.0)
		if skill==2:
			settled = drive.car.transform
		else:
			var mirrored := settled.origin
			mirrored.x *= -1
			check(drive.car.position.distance_to(mirrored)<0.001,"Gespiegelter Start im Zeitrennen")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	drive.set_physics_process(false)
	courses()
	await grid()
	contacts()
	await warnings()
	settling()
	drive.queue_free()
	await process_frame
	if not folder.is_empty():
		OS.delay_msec(300)
	print("Streckenhinweise und Start | Fehler ",failures)
	quit(1 if failures else 0)
