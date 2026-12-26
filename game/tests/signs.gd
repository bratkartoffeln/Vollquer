extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Signs = preload("../tracks/course_signs.gd")
const STEP := 1.0/36
var drive: Drive

func courses() -> void:
	for i in 7:
		for mirror in [false,true]:
			check(drive.choose(i,mirror),"Strecke")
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
	var positions := [Vector2(28090.13,24808.43),Vector2(28050.60,24921.74),
		Vector2(28260.09,24867.70),Vector2(28220.57,24981.01),Vector2(28430.06,24926.97),Vector2(28390.55,25040.29)]
	for i in 6:
		var at := drive.car.position if not i else race.field.cars[i].position
		var measured := Vector2(at.x,at.z)/0.045+Vector2(25600,25600)
		var distance := measured.distance_to(positions[i])
		var relative := (at-drive.car.position)/0.045
		check(Vector2(relative.x,relative.z).distance_to(positions[i]-positions[0])<0.03,"Abstand im Feld")
		print("Startplatz ",i+1," | Abweichung ",distance)
		check(distance<1.0,"Startplatz Kanada %d" % i)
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
	drive.queue_free()
	await process_frame
	if not folder.is_empty():
		OS.delay_msec(300)
	print("Streckenhinweise und Start | Fehler ",failures)
	quit(1 if failures else 0)
