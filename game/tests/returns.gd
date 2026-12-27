extends "res://tests/course.gd"
## Windows race on unmodified Moosejaw Falls and a time trial at its second jump.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const ReturnPath = preload("../tracks/return_path.gd")
const Trails = preload("../tracks/trails.gd")
const STEP := 1.0/120
var drive: Drive

func measured_path(path: ReturnPath, points: Array[Vector3], sign_x: float) -> void:
	var moved := Vector3(sign_x,1,1)
	var before := path.elapsed
	for j in points.size():
		path.elapsed = float([40,50,60,70,79][j])/36
		var distance := path.pose().origin.distance_to(points[j]*moved)
		check(distance<0.002,"Rückkehrkurve %d / %d | %.4f m" % [path.target,j,distance])
	path.elapsed = before

func opponent(field: Field, id: int, road_id: int, segment: int, point: Vector3, sign_x: float) -> ReturnPath:
	var road := field.line.roads[road_id]
	field.progress[id] = field.line.length+road.lengths[segment]+0.5
	field.effects[id].mask = road.bit
	field.cars[id].position = point*Vector3(sign_x,1,1)
	field.react(id,300)
	return field.effects[id].returning

func race(sign_x: float) -> void:
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	var car := drive.car
	var first := opponent(field,5,1,1,Vector3(-176.7347,-3.7392,-153.329),sign_x)
	check(first.target==179,"Von Abschnitt -35 nach -37")
	measured_path(first,[Vector3(-176.7347,-3.7392,-153.329),Vector3(-176.9671,-2.5314,-151.1427),
		Vector3(-177.9985,-1.3236,-141.4409),Vector3(-179.3059,-0.1158,-129.1428),
		Vector3(-179.6255,0.9712,-126.1366)],sign_x)
	var second := opponent(field,3,1,1,Vector3(-176.7368,-3.7352,-153.5911),sign_x)
	var fork := opponent(field,1,2,0,Vector3(205.6337,-3.8385,-82.6158),sign_x)
	check(fork.target==187,"Geteilte Einfahrt -156 nach -158")
	measured_path(fork,[Vector3(205.6337,-3.8385,-82.6158),Vector3(204.8718,-2.5534,-80.3805),
		Vector3(201.4909,-1.2683,-70.4615)],sign_x)
	var released := -1
	var retry := -1
	for tick in range(1,481):
		for id in [5,3,1]:
			if id==3 and tick<=26:
				continue
			if field.effects[id].returning:
				field._return_step(id,car,STEP)
		if first.released and released<0:
			released = tick
			check(field.cars[5].position.distance_to(Vector3(-179.6255*sign_x,0.9712,-126.1366))<0.002,
				"Freigabe am letzten Kurvenpunkt")
		if tick==270:
			check(field.cars[5].position.distance_to(Vector3(-179.64*sign_x,1.092,-126))<0.01,"Erstes Absetzen")
			check(field.cars[1].position.distance_to(Vector3(196.11*sign_x,1.302,-54.675))<0.01,"Zweites Absetzen")
		if second.released and retry<0:
			retry = tick
			check(field.cars[5].position.y< -1.42,"Abstand zum ersten Wagen")
		if tick==307:
			check(not field.cars[3].visible and field.cars[5].visible,"Besetztes Ziel")
		if tick==357:
			check(not field.effects[5].returning,"Landung des ersten Wagens")
			check(field.effects[5].flight.bounce_rate<0,"Gegner federt nach")
	check(released==267 and retry==330,"Wartezeit im Pulk %d / %d" % [released,retry])
	for id in [5,3,1]:
		var expected := -158 if id==1 else -37
		check(field.effects[id].flight.steering_slot==expected,"Abschnitt nach Aufsetzen %d" % id)
		check(field.progress[id]>field.line.length,"Rundenzähler behalten")
		check(field.line.section(field.progress[id],field.effects[id].mask)==expected,"Rennfortschritt %d" % id)
		check(field.cars[id].visible and not field.effects[id].returning,"Wieder auf der Straße %d" % id)
	print("Freigabe bei Tick ",released," | zweiter Wagen ",retry)

# The 72 Hz race loop must move both cars before the next 36 Hz
# clearance check, regardless of which one has the lower grid slot.
func paired_return(sign_x: float, lead: int, follower: int) -> void:
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	field.order.assign([0,lead,follower])
	var first := opponent(field,lead,1,1,Vector3(-176.7347,-3.7392,-153.329),sign_x)
	var second := opponent(field,follower,1,1,Vector3(-176.7368,-3.7352,-153.5911),sign_x)
	first.elapsed = 79.0/36
	second.elapsed = 71.0/36
	for tick in range(1,41):
		field.advance(1.0/72,drive.level,drive.car,2,false)
		check(first.released==(tick>=2) and first.placed()==(tick>=4),"Absetzen bei Schritt %d" % tick)
		check(second.released==(tick==40),"Freigabe nach 19 Effektschritten, Platz %d, Schritt %d" % [lead,tick])
		if tick in [38,40]:
			var y := -62.0 if tick==38 else -76.2
			check(absf(field.cars[lead].position.y-(y-5)*0.021)<0.0001,"Fallhöhe bei Schritt %d" % tick)

func signed_return() -> void:
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	# Disagree with both the projected race progress and the last
	# single wheel. Windows uses the stored rear pair at +0x364.
	drive.crash_sector = 0
	for row in [[-34,178],[-156,187],[175,175],[178,176],[0,1]]:
		var slot: int = row[0]
		drive.car.flight.steering_slot = slot
		check(drive._return_path().target==row[1],"Spieler ab Abschnitt %d" % slot)
		field.effects[1].flight.steering_slot = slot
		field._crash(1)
		check(field.effects[1].returning.target==row[1],"Gegner ab Abschnitt %d" % slot)
	drive.car.flight.steering_slot = Drive.Level.SurfaceGrid.NO_SLOT

# Sample the Windows angle seam in both directions. 6.2 to 0.12
# takes the long arc, while 0.12 to 6.2 uses a short turn.
func return_heading(sign_x: float) -> void:
	var level := drive.level
	for mode in 3:
		for reverse in [false,true]:
			var start := 0.12 if reverse else 6.2
			var finish := 6.2 if reverse else 0.12
			var origin := Transform3D(Basis(Vector3.UP,-sign_x*(start+PI/2)),Vector3.ZERO)
			var road := Transform3D(Basis(Vector3.UP,-sign_x*(finish+PI/2)),Vector3.ZERO)
			for classic in [true,false]:
				level.original_return_heading = classic
				var path := ReturnPath.new(origin,road,0,0,PackedByteArray(),level)
				path.water = mode==1
				path.avalanche = mode==2
				path.elapsed = (61.0 if path.avalanche else 60.0)/36
				var expected := -3.1231853071796 if classic and not reverse else 0.0184073464102
				var yaw := path.pose().basis.get_euler().y
				check(absf(angle_difference(yaw,-sign_x*(expected+PI/2)))<0.00001,"Drehung über Null")
	level.original_return_heading = true

func time_trial(sign_x: float) -> void:
	var car := drive.car
	car.reset_at(Vector3(-99.725*sign_x,-5.1107+car.height,3.1765))
	drive.crash_sector = 103
	var path := drive._return_path()
	check(path.target==105,"Abschnitt der oberen Fahrbahn")
	measured_path(path,[Vector3(-99.725,-5.1107,3.1765),Vector3(-98.6698,-1.7488,1.4319),
		Vector3(-93.9874,1.6131,-6.3094),Vector3(-88.0519,4.9751,-16.1223),
		Vector3(-86.601,8.0008,-18.521)],sign_x)
	check(path.top.distance_to(Vector3(-86.535*sign_x,8.337,-18.63))<0.002,"Oberer Absetzpunkt")
	# The top is above the last hidden pose. A car just below the
	# clearance limit relative to the top is already clear here.
	check(not path.near(path.top+Vector3(5.39,2.51,5.39)),"Abstand zum letzten Kurvenpunkt")
	check(not path.near(path.top+Vector3.UP*2.53),"Obere Ebene ist frei")

# Emulated effect 10 with a fixed, unobstructed target. Keys count
# completed calls, including the 31 visible steps of the slide.
func avalanche(sign_x: float) -> void:
	var scale := Vector3(sign_x*0.045,0.021,0.045)
	var start := Transform3D(Basis.IDENTITY,Vector3(255,-170,255)*scale)
	var road := Transform3D(Basis.IDENTITY,Vector3(200,50,500)*scale)
	var path := ReturnPath.new(start,road,0,road.origin.y,drive.fleet.return_curve)
	path.after_avalanche(31.0/36,0)
	var probes := {41:Vector3(255,-170,255),42:Vector3(254.725,7.375,256.225),
		51:Vector3(250.6,73.75,274.6),61:Vector3(231.075,147.5,361.575),
		71:Vector3(206.325,221.25,471.825)}
	for tick in range(32,81):
		var cue := path.advance(1.0/36,false)
		check(cue==(tick==61),"Lawinensignal bei %d" % tick)
		check(path.take_burst()==(tick==61) and not path.take_burst(),
			"Zehn Rückkehrsterne einmalig bei Schritt 61")
		check(path.released==(tick==80),"Freigabe nach der Lawine bei %d" % tick)
		if probes.has(tick):
			check(path.pose().origin.distance_to(probes[tick]*scale)<0.001,"Lawinenrückkehr %d" % tick)
	check(not path.placed(),"Lawine wartet auf den nächsten Effektschritt")
	path.advance(ReturnPath.STEP,false)
	check(path.pose().origin.distance_to(path.top)<0.001,"Absetzen nach der Lawine")

# 0x42f9e1, 0x431a54 and 0x43290e with the same two cars.
func clearance(sign_x: float) -> void:
	var scale := Vector3(sign_x*0.045,0.021,0.045)
	var road := Transform3D(Basis.IDENTITY,Vector3(200,50,500)*scale)
	var last := Vector3(199,287.625,497.5)*scale
	for mode in 3:
		var path := ReturnPath.new(Transform3D.IDENTITY,road,0,road.origin.y,drive.fleet.return_curve)
		path.water = mode==1
		if mode==2:
			path.after_avalanche(31.0/36,0)
		for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
			for side in [-1,1]:
				for d in [119.99,120.0,120.01]:
					var other: Vector3 = last+axis*scale*side*d
					check(path.near(other)==(d<120),"Freiraum %d, Achse %s, Abstand %s" % [mode,axis,d])
		path.elapsed = 79.0/36
		path.advance(1.0/36,true)
		check(path.pose().origin.distance_to(last)<0.0001 and not path.released,"Belegter Wartepunkt")
		path.advance(STEP,false)
		check(not path.released,"Kein vorzeitiges Absetzen bei 120 Hz")
		path.advance(1.0/36-STEP,false)
		check(path.released and path.pose().origin.distance_to(last)<0.0001,"Freigabe nach 1/36 s")
		path.advance(1.0/72,false)
		check(not path.placed() and path.pose().origin.distance_to(last)<0.0001,"Fall noch gesperrt")
		path.advance(1.0/72,false)
		check(path.placed() and path.pose().origin.distance_to(path.top)<0.0001,"Absetzen nach Freigabe")

func recovery_stars() -> void:
	for mode in 3:
		var path := ReturnPath.new(Transform3D.IDENTITY,Transform3D.IDENTITY,0,0,drive.fleet.return_curve)
		path.water = mode==1
		if mode==2:
			path.after_avalanche(31.0/36,0)
		for tick in range(32 if mode==2 else 1,81):
			check(path.advance(ReturnPath.STEP,false)==(tick==61),"Neustartton %d bei %d" % [mode,tick])
			check(path.take_burst()==(tick==61) and not path.take_burst(),"Einmalige Sterne %d bei %d" % [mode,tick])
	var trails := Trails.new()
	var anchor := Node3D.new()
	trails.explosions.collision_random.seed = 1988
	trails.recovery(anchor,0.5,false,0)
	check(trails.stars.size()==10 and trails.explosions.collision_random.seed==1427931736,"Zehn Sterne mit je zwei Zufallswinkeln")
	var star := trails.stars[0] as Trails.RecoveryStar
	var roll := {0:2369,1:2469,25:1269,59:1069}
	for n: int in roll:
		check(star.angles(n)==Vector3i(0,1430,roll[n]) and star.radius(n)==maxi(50,250-8*n),"Sternbahn bei %d" % n)
	anchor.position = Vector3(0,0.5,0)
	var first := star.point(1)
	anchor.position.x += 4.5
	check((star.point(1)-first).is_equal_approx(Vector3.RIGHT*4.5),"Sterne folgen dem Wagen")
	trails.stars.append(Trails.Star.new())
	trails.advance_tracks(59.0/36)
	check(trails.stars.size()==10 and star.width(1)==150,"Goldene Sterne laufen früher ab")
	trails.advance_tracks(1.0/36)
	check(trails.stars.is_empty(),"60 Schritte mit blauen Sternen")
	trails.recovery(anchor,0.5,false,0)
	anchor.free()
	trails.advance_tracks(STEP)
	check(trails.stars.is_empty(),"Entfernter Wagen ohne Sterne")
	trails.free()

func retries() -> void:
	for hz: int in [36,72,120]:
		var path := ReturnPath.new(Transform3D.IDENTITY,Transform3D.IDENTITY,0,0,drive.fleet.return_curve)
		var dt := 1.0/hz
		var attempts := 0
		var cues := 0
		for tick in range(1,4*hz):
			var due := path.elapsed+dt>=ReturnPath.DURATION-1e-8
			if due:
				attempts += 1
			if path.advance(dt,due and attempts<=37):
				cues += 1
			if path.released:
				check(tick==ceili(117.0*hz/36),"37 belegte Versuche bei %d Hz" % hz)
				break
		check(path.released and attempts==38 and cues==1,"Freigabe ohne zweites Signal")

func blocked_driver() -> void:
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2,1)
	var path := ReturnPath.new(Transform3D.IDENTITY,Transform3D.IDENTITY,0,0,drive.fleet.return_curve)
	var at := Vector3.UP*5
	var car := drive.car
	var other := Drive.Car.new()
	field.duel_car = other
	field.order.assign([0,1,2])
	field.cars[1].position = at # Display copy, not a third driver.
	field.cars[2].position = at
	car.position = at+Vector3.UP*car.height
	other.position = at+Vector3.RIGHT*20
	check(field.occupied(2,path,car),"Spieler blockiert die Rückkehr")
	var snow := Drive.Moving.new()
	drive.snow = snow
	check(not field.occupied(2,path,car),"Spieler in der Lawine und Anzeigekopie zählen nicht")
	other.position = at+Vector3.UP*other.height
	check(field.occupied(2,path,car),"Zweiter Spieler blockiert die Rückkehr")
	other.carried_by_snow = true
	check(field.occupied(0,path,car),"Gegner blockiert die Rückkehr")
	field.effects[2].snow = snow
	check(not field.occupied(0,path,car),"Mitgerissene Wagen geben den Platz frei")
	drive.snow = null
	other.free()
	snow.free()

# Windows 0x423a10, flat road at different heights relative to
# the section centre. Each row gives contact tick and rebound rate.
func landing() -> void:
	var cases := [[0,49,-1.96],[-9,50,-2.0],[30,46,-1.84],[50,44,-1.76],[100,38,3.8],[240,7,0.7]]
	for row in cases:
		var road := Transform3D(Basis.IDENTITY,Vector3.UP*(row[0]*0.021))
		for hz in [36,72,120]:
			var path := ReturnPath.new(road,road,0,0,PackedByteArray())
			path.advance(ReturnPath.DROP_START,false)
			var frames := ceili(row[1]*hz/72.0)
			for frame in frames:
				check(not path.landed(),"Zu frühe Landung bei %d Hz" % hz)
				path.advance(1.0/hz,false)
			check(path.landed() and path.landing_tick==row[1],"Aufsetzen bei %d Hz" % hz)
			var flight := ReturnPath.Flight.new()
			path.touchdown(flight,road.origin.y)
			check(is_equal_approx(flight.bounce_rate,row[2]),"Federung bei Höhe %d" % row[0])
			if row[0]==0:
				var samples := {1:1.76,9:8.64,18:1.08,19:0.0}
				for tick in range(1,20):
					var y := flight.bounce(0,flight.STEP)
					if samples.has(tick):
						check(absf(y-samples[tick]*flight.UNIT)<1e-6,"Federweg bei Schritt %d" % tick)
	for height in [-193,0,100,152,200,300,600]:
		var y: float = height*0.021
		var road := Transform3D(Basis.IDENTITY,Vector3.UP*y)
		var path := ReturnPath.new(road,road,0,road.origin.y,PackedByteArray())
		var tick := 50 if height in [152,200,600] else 49
		check(path.landing_tick==tick,"Ebene Fahrbahn bei Höhe %d" % height)
	# Exercise the driver's actual reset, including flight.reset().
	var at := drive._return_path().road
	at.origin.y = 0
	drive.returning = ReturnPath.new(at,at,0,at.origin.y,PackedByteArray())
	drive.returning.advance(ReturnPath.DROP_START,false)
	drive._return_step(49.0/72)
	check(drive.car.flight.steering_slot==1,"Abschnitt des Spielers nach Aufsetzen")
	check(not drive.returning and is_equal_approx(drive.car.flight.bounce_rate,-1.96),"Spieler federt nach")
	check(absf(drive.car.position.y-drive.car.height-at.origin.y)<1e-5,"Kein Höhenversatz beim Aufsetzen")

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	drive.spawn(8)
	check(drive.fleet.return_curve.size()==201,"Lokale Rückkehrkurve")
	for mirror in [false,true]:
		drive.choose(0,mirror)
		await physics_frame
		await physics_frame
		var sign_x := -1.0 if mirror else 1.0
		race(sign_x)
		paired_return(sign_x,5,3)
		paired_return(sign_x,3,5)
		signed_return()
		return_heading(sign_x)
		time_trial(sign_x)
		avalanche(sign_x)
		clearance(sign_x)
	landing()
	recovery_stars()
	retries()
	blocked_driver()
	print("Rückkehr nach Windows-Messung | Fehler ",failures)
	quit(0 if failures==0 else 1)
