extends "res://tests/course.gd"
## Compare moving contacts and start timing to the German Windows build.
const Drive = preload("../tracks/drive.gd")
const Moving = preload("../tracks/moving.gd")
const Race = preload("../tracks/competition.gd")
var drive: Drive

func advance(ticks: int) -> void:
	for i in ticks:
		drive._physics_process(1.0/36)

func start(track: int, mirror := false) -> void:
	drive.race.track = track
	drive.race.skill = 3 if mirror else 0
	drive.race.mode = Race.TRIAL
	drive.race.start()

func traffic() -> Array[Moving]:
	return drive.level.actors.filter(func(actor): return actor.kind==300)

func train_clock() -> void:
	start(0)
	var train := traffic()[1]
	var race := drive.race
	advance(131)
	check(train.position.distance_to(Vector3(-306*0.045,-125*0.021,-3355*0.045))<0.001,"Zug bei Rot")
	check(race.light==1 and race.time==0 and drive.car.freeze,"Keine Rennzeit vor Grün")
	race.input_key(KEY_ESCAPE)
	var at := train.position
	advance(12)
	check(train.position==at and race.state==Race.PAUSED,"Pause vor der Startfreigabe")
	race.input_key(KEY_ESCAPE)
	advance(69)
	check(race.state==Race.RUNNING and race.light==3 and race.time==0,"Start bei 200")
	at = train.position
	check(at.distance_to(Vector3(-1579*0.045,-125*0.021,-3355*0.045))<0.001,"Zug bei Grün")
	advance(199)
	check(train.position==at and is_equal_approx(race.time,199.0/36),"Zug wartet auf die Rennuhr")
	advance(1)
	check(train.position.distance_to(Vector3(-1597*0.045,-125*0.021,-3355*0.045))<0.001,"Zug fährt weiter")
	advance(119)
	check(train.position.distance_to(Vector3(-3824*0.045,-125*0.021,-3355*0.045))<0.001,"Bahnübergang")
	race.input_key(KEY_ESCAPE)
	at = train.position
	advance(12)
	check(train.position==at and is_equal_approx(race.time,319.0/36),"Pause in der Fahrt")
	race.input_key(KEY_R)
	check(race.confirming and train.position==at,"Neustart wartet auf Bestätigung")
	race.input_key(KEY_J)
	check(traffic()[1].position.is_equal_approx(traffic()[1].rest) and drive.level.clock==0,"Neustart ohne alte Phase")

func vent_draws() -> void:
	var rng := Drive.Weather.Random.new(1)
	for value in [41,18467,6334,26500,19169]:
		check(rng.draw()==value,"Windows-Zufallszahl")
	check(Drive.Weather.Random.grid_seed(0)==25600 and Drive.Weather.Random.grid_seed(360)==-31936,
		"Vorzeichen des Startwerts")
	start(5)
	var weather := drive.weather
	check(weather.random.seed==Drive.Weather.Random.grid_seed(drive.car.position.x),"Startposition setzt Wetterfolge")
	weather.random.seed = 193
	var born := 0
	for tick in range(1,56):
		advance(1)
		for puff in weather.plumes:
			if puff.born!=tick:
				continue
			born += 1
			if tick==10:
				check(puff.vent==weather.vents[4] and puff.origin.is_equal_approx(puff.vent.position+Vector3(11,0,5)*0.045),
					"Versatz nach den beiden Würfen in der ersten aktiven Phase")
				check(puff.drift.is_equal_approx(Vector3(-934*0.045,10240*0.021,-666*0.045)/1024)
					and puff.width==177334 and puff.growth==3504,"Drift, Größe und Wachstum aus der Windows-Formel")
	check(born==35 and weather.random.seed==2125281412,"325 Ziehungen pro Zyklus an fünf Geysiren")
	var expected := weather.plumes.duplicate()
	weather.advance(drive.car,0,PackedInt32Array())
	weather.random.seed = 193
	weather.advance(drive.car,55.0/36,PackedInt32Array())
	check(expected.size()==weather.plumes.size() and weather.random.seed==2125281412,"Geysir bei übersprungenen Bildern")
	for i in mini(expected.size(),weather.plumes.size()):
		var actual := weather.plumes[i]
		check(expected[i].origin==actual.origin and expected[i].width==actual.width
			and expected[i].drift==actual.drift and expected[i].growth==actual.growth,"Gleicher Ausstoß nach Zeitsprung")

func vent_clock() -> void:
	start(5)
	var w := drive.weather
	var rock := traffic()[0]
	advance(199)
	check(w.phase(0)==34 and rock.position.is_equal_approx(rock.route[56]),"Island vor Grün")
	advance(1)
	for i in 5:
		check(w.phase(i)==[35,43,51,4,12][i],"Krater bei Grün")
	var at := rock.position
	var pose := Transform3D(Basis.IDENTITY,w.vents[0].position)
	var emitted := 0
	for tick in 55:
		var phase := (35+tick)%55
		check(w.phase(0)==phase and rock.position==at,"Getrennte Uhren für Felsen und Lava")
		check(w.mesh.get_surface_count()==0,"Dampf ohne zusätzliche Funken")
		for cloud in w.plumes:
			var age := w.frame-cloud.born
			check(cloud.draw_age(w.frame)==age-1,"Erstes Dampfbild einen Schritt nach dem Ausstoß")
			check(age>=0 and age<20 and cloud.tile(age)==[0,0,0,1,1,1,2,2,3,3,3,4,4,5,5,5,6,6,7,7][age],"Rauchbild")
			if cloud.vent==w.vents[0] and age==0:
				emitted += 1
				check(phase==40+2*emitted and is_equal_approx(cloud.drift.y,0.21),"Ausstoß und Aufstieg")
				check(cloud.map_width(0)>=100 and cloud.map_width(0)<250 and cloud.map_width(18)>cloud.map_width(0),"Rauchgröße")
		check(w.hit(pose,drive.footprint)==(phase>40),"Kontakt in Phase %d" % phase)
		advance(1)
	check(emitted==7,"Sieben Rauchwolken je Ausbruch")
	check(rock.touches(rock.transform,drive.footprint),"Vulkanstein am Fahrzeug")
	check(rock.original_centres and w.original_centres,"Classic prüft die Wagenmitte")
	for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
		var limit := 30*0.045 if axis!=Vector3.UP else 25*0.021
		check(rock.touches(rock.transform.translated(axis*(limit-0.01)),drive.footprint),"Stein knapp innerhalb")
		check(not rock.touches(rock.transform.translated(axis*(limit+0.01)),drive.footprint),"Stein knapp außerhalb")
	rock.original_centres = false
	w.original_centres = false
	var box := drive.fleet.footprint(5)
	var at_rock := Transform3D(Basis.IDENTITY,rock.position+Vector3.BACK*(rock.rock_radius-box.position.z-0.03))
	check(rock.touches(at_rock,box) and not rock.touches(at_rock.translated(Vector3.BACK*0.06),box),"Stein an der Busfront")
	w.frame += (42-w.phase(0)+55)%55
	var at_vent := Transform3D(Basis.IDENTITY,w.vents[0].position+Vector3.RIGHT*(w.EXTENT-box.position.x-0.03))
	check(w.hit(at_vent,box) and not w.hit(at_vent.translated(Vector3.RIGHT*0.06),box),"Krater an der Busseite")
	check(not drive.car.systems.wrecked and drive.car.systems.explosions==0,"Startfeld bleibt frei")

func original_rocks(mirror: bool) -> void:
	# Two PLC/POS paths. 0x424795 rejects equality on every axis.
	start(5,mirror)
	drive.race.state = Race.FREE
	var rocks := traffic()
	var scale := Vector3(Moving.Grid.XZ,Moving.Grid.Y,Moving.Grid.XZ)
	for tick in 151:
		drive._advance_course(1.0/36,false)
		for rock in rocks:
			if tick>=rock.route.size():
				continue
			var point := (rock.route[tick]/scale).round()-Vector3.UP*5
			for axis: Vector3 in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
				for offset: float in [-30.1,-30.0,-29.9,0.0,29.9,30.0,30.1]:
					var pose := Transform3D(Basis.IDENTITY,(point+axis*offset)*scale)
					check(rock.touches(pose,drive.footprint)==(absf(offset)<30),
						"Vulkanstein bei Schritt %d, Achse %s, Abstand %.1f" % [tick,axis,offset])
	# Both stones descend 16 units in this step. The previous location
	# hits the car, the position displayed at the end of the step misses.
	for row in [[0,93,1765,572,-1798],[1,83,1907,506,-1852]]:
		start(5,mirror)
		drive.race.state = Race.FREE
		var rock := traffic()[row[0]]
		for tick in row[1]:
			drive._advance_course(1.0/36,false)
		var point := Vector3(-row[2] if mirror else row[2],row[3]+20,row[4])*scale
		var car := drive.car
		car.reset_at(point+Vector3.UP*car.height)
		car.systems.shield_until = 0
		advance(1)
		check(car.systems.explosions==1 and rock.hits==1,"Spieler am vorherigen Bahnpunkt")
		var field := preload("../tracks/field.gd").new()
		field.setup(drive.level,drive.fleet,0,false,2)
		field.cars[1].position = point
		field.hazards(drive.level,drive.weather,drive.trails,1)
		check(field.effects[1].returning!=null,"Gegner am vorherigen Bahnpunkt")

func volcano(mirror: bool) -> void:
	for i in 2:
		start(5,mirror)
		var rock := traffic()[i]
		rock.original_centres = false # Optional full-body rule.
		for vent in drive.weather.vents:
			if vent.get_child_count():
				check(vent.visible and not vent.get_child(0).visible,"Geysir ohne sichtbare Kontaktplatte")
		var tick := 32 if i==0 else 90
		rock.move(tick/36.0,0)
		check(rock.rock_radius>1.9 and rock.rock_radius<2.2,"Kugelradius aus dem Modell")
		var scale_y := Moving.Grid.Y/Moving.Grid.XZ
		for model in 11:
			var box := drive.fleet.footprint(model)
			var roof := (box.end.y+rock.rock_radius)*scale_y
			var pose := Transform3D(Basis(Vector3.UP,0.27*model),rock.position-Vector3.UP*roof)
			check(rock.touches(pose.translated(Vector3.UP*0.03),box),"Dachkontakt")
			check(not rock.touches(pose.translated(Vector3.DOWN*0.03),box),"Kugel über dem Dach")
		var car := drive.car
		var at := rock.position-Vector3.UP*(drive.footprint.end.y+rock.rock_radius-0.2)*scale_y
		car.reset_at(at+Vector3.UP*car.height)
		car.systems.shield_until = 0
		drive.race.state = Race.FREE
		drive.level.clock = (tick-1)/36.0
		drive.last_contact = drive.level.lips[1]
		if i==0:
			drive._depart(1,Vector3.FORWARD*50)
		advance(1)
		check(rock.hits==1 and car.systems.explosions==1 and drive.returning!=null and drive.jump<0,
			"Explosion am Vulkanstein %d" % i)
		var pool := drive.trails.explosions
		check(not drive.flipping and pool.pieces.size()==15 and pool.pieces.all(func(p): return p.burning),
			"Vulkankugel löst die volle Explosion aus")
		check(drive.hud.info=="Vulkankugel getroffen","Ursache am Vulkan")
		var field := preload("../tracks/field.gd").new()
		field.impact.connect(pool.impact)
		field.setup(drive.level,drive.fleet,0,false,2)
		var node := field.cars[1]
		node.position = rock.position
		if i==0:
			field.effects[1].flight.launch(1,node,Vector3.FORWARD*50,0,0,0,0)
		drive.weather.enabled = false
		field.hazards(drive.level,drive.weather,drive.trails,1)
		check(node.visible,"Kugeln bei abgeschalteten Hindernissen")
		drive.weather.enabled = true
		field.hazards(drive.level,drive.weather,drive.trails,2)
		check(not node.visible and field.effects[1].returning!=null,"Gegnertreffer am Vulkanstein %d" % i)
		check(pool.sources.size()==2 and pool.pieces.size()==30,"Explosion für beide Wagen")

func train_contacts(mirror: bool) -> void:
	start(0,mirror)
	var actors := traffic()
	for actor in actors:
		check(actor.original_centres,"Classic am Bahnübergang")
	# Last approach and first overlapping sample for three different cars.
	var cases := [
		[364,21764.84091,-176.18607,22183.84204,-1],
		[365,21752.89817,-175.49463,22192.62748,3],
		[382,21673.20267,-173.50250,22177.62404,-1],
		[383,21670.65756,-173.07472,22188.69988,3],
		[352,21691.67642,-174.93679,22164.58433,-1],
		[353,21672.22980,-174.17608,22187.92658,2]]
	for row in cases:
		var point := Vector3((row[1]-25600)*0.045,(row[2]-5)*0.021,(row[3]-25600)*0.045)
		if mirror:
			point.x = -point.x
		var detected := -1
		for i in actors.size():
			actors[i].move(row[0]/36.0,0)
			if actors[i].touches(Transform3D(Basis.IDENTITY,point),drive.footprint):
				detected = i
		check(detected==row[4],"Wagen am Zug bei %d, Spiegel %s" % [row[0],mirror])
		if detected>=0:
			check(not actors[detected].touches(Transform3D(Basis.IDENTITY,point+Vector3.UP*6),drive.footprint),"Andere Höhe")
	print("Zug | Spiegel ",mirror," | Messpunkte ",cases.size())

# Isolated Windows centre tests after the first POS step. Positions
# are in map units, relative to the map centre and the car origin.
func traffic_edges(mirror: bool) -> void:
	var scale := Vector3(-0.045 if mirror else 0.045,0.021,0.045)
	for track in [0,6]:
		start(track,mirror)
		var actors := traffic()
		var cases := [
			[1,1861,-130,-3319,false],
			[1,2084.5,59,-3399.5,true],
			[1,2084.5,60,-3399.5,false],
			[1,2241.5,-320,-3355.5,false],
		] if track==0 else [
			[0,95,-480,2146,true],
			[0,95,-480,2147,false],
			[0,114.99,-480,2165.99,true],
			[0,115,-480,2166,false],
		]
		for row in cases:
			var actor := actors[row[0]]
			actor.move(1.0/36,0)
			var pose := Transform3D(Basis.IDENTITY,Vector3(row[1],row[2],row[3])*scale)
			check(actor.touches(pose,drive.footprint)==row[4],
				"Verkehrskante %d, Spiegel %s, Probe %s" % [track,mirror,row])

# Windows 0x4287dd with the origin from POS step 52. The test
# includes the non-colliding snow models and both sides of the Y gate.
func falling_rocks(mirror: bool) -> void:
	var counts := {303:0,304:0,357:0}
	for track in [1,3,4]:
		start(track,mirror)
		for actor in drive.level.actors:
			if actor.kind not in counts:
				continue
			counts[actor.kind] += 1
			actor.move(53.0/36,0,52.0/36)
			var origin: Vector3 = actor.route[52]
			if actor.kind!=357:
				check(actor.obstacle_position()==origin,"Kontakt am vorherigen Bahnpunkt")
			for h in [-190,-189,0,189,190]:
				var pose := Transform3D(Basis.IDENTITY,origin+Vector3.UP*((h-5)*0.021))
				var expected := actor.kind!=357 and absi(h)<190
				check(actor.touches(pose,drive.footprint)==expected,
					"Fels %d, Höhe %d, Spiegel %s" % [actor.kind,h,mirror])
			actor.original_centres = false
			actor.move(52.0/36,0)
			check(actor.touches(Transform3D(Basis.IDENTITY,origin),drive.footprint),
				"Eigen mit Kantenregel behält alle Felsmodelle")
	check(counts=={303:4,304:14,357:5},"Felsen und Lawinenmodelle")

func avalanche(mirror: bool) -> void:
	drive.race.track = 4
	drive.race.skill = 3 if mirror else 0
	drive.race.mode = Race.SINGLE
	drive.race.start()
	var field := drive.race.field
	var snow := drive.level.actors.filter(func(a): return a.kind==304)
	if snow.is_empty():
		check(false,"Lawine fehlt auf Yodel Peaks")
		return
	var rock := snow[0] as Moving
	var node := field.cars[1]
	var origin := node.position
	var sign_x := -1 if mirror else 1
	var slope := Transform3D(Basis.from_euler(Vector3(0.1,0.3,-0.05)),origin)
	var pose := rock.avalanche_pose(slope,10.0/36)
	check(pose.basis.is_equal_approx(Basis.from_euler(Vector3(-2.4,0.3,-0.05-sign_x*2))),
		"Lawine erhält den Kurs und ändert Neigung und Rollwinkel")
	var impacts := [0]
	field.impact.connect(func(_at,_water): impacts[0]+=1)
	field.react(1,304,rock)
	# Windows effect 10. Cumulative horizontal travel and vertical offset.
	var samples := {1:[10,4],10:[100,40],11:[110,30],21:[210,-70],30:[255,-160],31:[255,-170]}
	for tick in range(1,32):
		field.advance(1.0/36,drive.level,drive.car,0,false)
		if samples.has(tick):
			var distance: float = samples[tick][0]*0.045
			var offset := Vector3(sign_x*distance,samples[tick][1]*0.021,distance)
			check(node.position.distance_to(origin+offset)<0.001,"Lawinenbahn des Gegners bei %d" % tick)
		check(node.visible==(tick<31),"Lawinendauer des Gegners bei %d" % tick)

	var path := field.effects[1].returning
	check(path and path.avalanche and is_equal_approx(path.elapsed,31.0/36) and impacts[0]==0,
		"Lawine ohne Explosion und mit gemeinsamer Uhr")

func boundaries(mirror: bool) -> void:
	var total := 0
	for track in [0,1,2,6]:
		start(track,mirror)
		for actor in traffic():
			actor.original_centres = false
			actor.move(319.0/36,0)
			check(not actor.body_faces.is_empty(),"Verkehr ohne Kontaktflächen")
			for model in 11:
				var box := drive.fleet.footprint(model)
				var axes := Basis(Vector3.UP,0.27*model)
				for edge: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
					var normal := axes*edge
					var tip := Vector3.ZERO
					var reach := -INF
					for vertex in actor.body_faces:
						var p := actor.basis*vertex
						if p.dot(normal)>reach:
							reach = p.dot(normal)
							tip = p
					# Centre the tested edge on the most exposed point.
					var offset := tip-axes*(box.get_center()-edge*box.size*0.5)
					offset.y = 0
					var pose := Transform3D(axes,actor.position+offset)
					var label := "%d/%d/%s/%s" % [track,model,edge,mirror]
					check(not actor.touches(pose.translated(normal*0.03),box),"3 cm frei "+label)
					check(actor.touches(pose.translated(-normal*0.03),box),"3 cm Kontakt "+label)
					total += 1
	check(total==12*11*4,"Alle Verkehrshindernisse")
	print("Geprüfte Fahrzeugkanten ",total," | Spiegel ",mirror)

func collisions(mirror: bool) -> void:
	for i in [0,1]:
		start(0,mirror)
		var actor := traffic()[i]
		actor.original_centres = false
		actor.move(319.0/36,0)
		var at := actor.bounds.get_center()
		if i==1:
			at.x = actor.bounds.position.x-drive.footprint.end.x+0.12
			at.z = 0
		var pose := Transform3D(Basis.IDENTITY,actor.transform*at)
		if i==1:
			check(not actor._traffic(pose.origin),"Wagenmitte liegt noch vor der Lok")
			var behind := pose.translated(actor.basis.x*-0.4)
			check(not actor.touches(behind,drive.footprint),"Abstand zur Lok")
		elif actor.get_child_count():
			check(actor.get_child(0).mesh.surface_get_array_index_len(0)==116*3,"Traktor ohne Kontaktplatte")
		check(actor.touches(pose,drive.footprint),"Fahrzeugkontakt %d" % i)
		check(not actor.touches(pose.translated(Vector3.UP*7),drive.footprint),"Andere Ebene")
		var car := drive.car
		car.transform = pose.translated(Vector3.UP*car.height)
		car.systems.shield_until = 0
		drive.race.state = Race.FREE
		drive.level.clock = 318.0/36
		advance(1)
		check(actor.hits==1 and car.systems.explosions==1 and drive.returning!=null,"Explosion bei Kontakt %d" % i)
		var field := preload("../tracks/field.gd").new()
		field.setup(drive.level,drive.fleet,0,false,2)
		field.cars[1].position = actor.transform*actor.bounds.get_center()
		field.hazards(drive.level,drive.weather,drive.trails,1)
		check(field.effects[1].returning!=null,"Gegner nach Treffer %d" % i)

func gold_rush() -> void:
	# Two 351 exhaust sources followed by the 302 funnel, seed 1988.
	for smoke in [false,true]:
		var expected := {
			3: [398189458,0,0] if smoke else [1392685281,1,1],
			200: [573837018,5,15] if smoke else [1745824034,12,21],
			600: [3662755645,8,61] if smoke else [897105324,7,61],
			1201: [1382254928,5,122] if smoke else [1383866201,8,120],
		}
		for hz in [36,120]:
			drive.choose(1)
			drive.race.state = Race.FREE
			drive.trails.show_smoke = smoke
			var mist := drive.weather.mist
			var pool := drive.trails.explosions
			mist.random.seed = 1988
			var count := 0
			var step := 0
			for i in ceili(1201.0*hz/36):
				drive._advance_course(1.0/hz,false)
				if drive.weather.frame==step:
					continue
				step = drive.weather.frame
				if pool.pieces and pool.pieces.back().born==pool.clock:
					count += 1
					if count==1:
						var origin: Vector3 = (pool.pieces.back().origin/mist.SCALE).round()+Vector3(25600,0,25600)
						check(origin==(Vector3(27697,390,27626) if smoke else Vector3(27740,358,27624)),
							"Position des ersten Trümmerstücks bei %d Hz" % hz)
				if step in expected:
					check([mist.random.seed,pool.pieces.size(),count]==expected[step],
						"Gold Rush bei %d Hz, Schritt %d, Rauch %s" % [hz,step,smoke])
			check(step==1201,"Vollständiger Umlauf")
	drive.trails.show_smoke = true
	drive.race.track = 1
	drive.race.mode = Race.TRIAL
	drive.race.skill = 0
	drive.race.start()
	drive.weather.mist.random.seed = 1988
	advance(200)
	check(drive.weather.frame==200 and drive.weather.mist.random.seed==573837018
		and drive.trails.explosions.pieces.size()==5,"Trümmer bei Grün ohne Ladezeit")
	for ms: int in [28,40]:
		recorded_start(drive.race,3000)
		var weather := drive.weather
		check(weather.frame==10 and weather.source_frame==107 and drive.level.clock==3.0,
			"300 ms für Effekte und 3000 ms für die Bahn")
		check(weather.mist.random.seed==3931133381 and drive.trails.explosions.pieces.size()==3,
			"Erster Ausstoß am PLC-Ursprung")
		for i in 100:
			drive._physics_process(ms*0.001)
			if drive.race.state!=Race.GRID:
				break
		var held := 199 if ms==28 else 198
		check(drive.race.state==Race.RUNNING and weather.frame==(103 if ms==28 else 102)
			and weather.source_frame==held and is_equal_approx(drive.race.grid_motion,held/36.0),
			"Getrennte Uhren bei Grün nach Bildern von %d ms" % ms)
		drive._physics_process(ms*0.001)
		check(weather.source_frame==held,"Bahn wartet nach Grün bei %d ms" % ms)

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	drive.set_physics_process(false)
	gold_rush()
	train_clock()
	vent_draws()
	vent_clock()
	for mirror in [false,true]:
		original_rocks(mirror)
		volcano(mirror)
		train_contacts(mirror)
		traffic_edges(mirror)
		falling_rocks(mirror)
		collisions(mirror)
		boundaries(mirror)
		avalanche(mirror)
		await process_frame
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(350)
		await process_frame
	print("Streckenereignisse | Fehler ",failures)
	quit(0 if failures==0 else 1)
