extends "res://tests/course.gd"
const Field = preload("../tracks/field.gd")
const Drive = preload("../tracks/drive.gd")
const Moving = preload("../tracks/moving.gd")
var drive: Drive

func check_loop(actor: Moving) -> void:
	var size := actor.route.size()
	var source := preload("../tracks/mist.gd").Source.new(actor.kind,actor.rest,actor)
	for hz: int in [36,120]:
		var elapsed := 0.0
		# At 120 Hz some wraps fall between physics steps. Every
		# third wrap lands on a shared 36 Hz and 120 Hz boundary.
		var steps := size*hz
		for i in range(1,steps/12+1):
			elapsed += 1.0/hz
			if (i*36)%steps!=0:
				continue
			actor.move(elapsed,1.0/hz)
			check(actor.position==actor.route[0] and source.point(elapsed)==actor.route[0],
				"Bahnanfang bei %d Hz, Länge %d, Schritt %d" % [hz,size,i])
	actor.move((size-0.01)/Moving.FPS,0.0)
	check(actor.position==actor.route[-1],"Kein vorzeitiger Sprung zum Bahnanfang")
	actor.move((size+0.5)/Moving.FPS,0.0)
	check(actor.position.is_equal_approx(actor.route[0].lerp(actor.route[1],0.5)),
		"Interpolation nach dem Umlauf")

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func park(at: Vector3, yaw := 0.0) -> void:
	var car := drive.car
	car.reset_at(at+Vector3.UP*(car.height+0.12),0,yaw)
	drive.camera.reset(yaw)
	drive.camera.ground_y = at.y
	drive.air = 0
	car.systems.shield_until = car.systems.tick+50

func nearest(at: Vector3) -> Vector3:
	var best := INF
	var point := Vector3.ZERO
	for v in drive.level.points:
		if v.distance_squared_to(at) < best:
			best = v.distance_squared_to(at)
			point = v
	return point

func run() -> void:
	nearby_rivals()
	var args := OS.get_cmdline_user_args()
	if args.size() and not args[0].begins_with("--"):
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	if not drive.imported or not drive.fleet.physical or not drive.level or drive.level.actors.is_empty():
		printerr("Importe fehlen")
		quit(1)
		return
	var animated := 0
	var props := 0
	var round_models := 0
	for i in 7:
		check(drive.choose(i),"Strecke "+str(i))
		await ticks(6)
		for a in drive.level.actors:
			if a.get_child_count():
				var mesh := a.get_child(0) as MeshInstance3D
				var round_body := a.kind in [303,304,357] or (i==5 and a.kind==300)
				if round_body:
					var size := mesh.mesh.get_aabb().size*mesh.scale
					check(size[size.max_axis_index()]<1.25*size[size.min_axis_index()],"Proportionen "+str(i))
					round_models += 1
				check(mesh.scale.is_equal_approx(Vector3(1,0.045/0.021,1)) and
					mesh.global_basis.y.length_squared()>2,"Maßstab vor der Drehung")
				var before := mesh.basis*mesh.mesh.get_aabb().size
				var rotation := Basis.from_euler(Vector3(PI/2,0.6,PI/4))
				check(is_equal_approx(before.length(),(rotation*before).length()),"Starre Drehung")
			if a.route.size():
				animated += 1
				check_loop(a)
				a.move(1.0,0.0)
				check(a.position.is_equal_approx(a.route[36]),"36 POS-Schritte pro Sekunde")
				check(a.route[0].is_equal_approx(a.rest),"Start am PLC-Ursprung")
			elif a.kind >= 150 and a.kind <= 154:
				props += 1
		check(drive.trails.cones.size()==[22,0,24,0,0,0,53][i],"Warnleuchten %d" % i)
		check(drive.level.surfaces.size()*3 == drive.level.road.size(),"Belag je Dreieck")
	if drive.level.native() or DisplayServer.get_name()!="headless":
		check(round_models==25,"Alle Fels- und Schneebrocken")
	print("POS ",animated," | Objekte ",props," | Brocken ",round_models)
	var plane := drive.level.actors.filter(func(a): return a.kind == 300)[0] as Moving
	check(plane.marked.size() == 15,"Kontaktflächen Flugzeug")
	var hit := (plane.marked[0]+plane.marked[1]+plane.marked[2])/3
	var box := AABB(-Vector3.ONE*0.6,Vector3.ONE*1.2)
	check(plane.touches(plane.transform.translated_local(hit),box),"Treffer auf Tragfläche")
	var wing := plane.transform.translated_local(Vector3(10,hit.y,-10))
	check(plane.touches(wing,box),"Windows-Treffer außerhalb der markierten Flächen")
	var miss := plane.transform.translated_local(Vector3(20,hit.y,-10))
	check(not plane.touches(miss,box),"Freiraum neben Tragfläche")
	plane.original_centres = false
	check(not plane.touches(wing,box),"Kantenprüfung verwendet die markierten Flächen")
	plane.original_centres = true
	check(animated == 73 and props == 148,"Bahnen und Objekte")
	await surfaces()
	await train()
	await snow()
	await markers()
	await weather()
	await effects()
	await rivals()
	drive.queue_free()
	await process_frame
	# With --fixed-fps, simulated time can elapse before the audio mixer
	# releases its final block. Yield real time when the renderer is active.
	if DisplayServer.get_name() != "headless":
		var until := Time.get_ticks_msec()+250
		while Time.get_ticks_msec() < until:
			await process_frame
			OS.delay_msec(8)
	print("Streckenphysik | Fehler ",failures)
	quit(1 if failures else 0)

func surfaces() -> void:
	var readings := []
	for i in [0,4,6]:
		drive.choose(i)
		await ticks(92)
		var car := drive.car
		var sum := 0.0
		for wheel in car.wheels:
			var body := wheel.get_collider()
			check(body != null and body.has_meta("surface_code"),"SRF-Radkontakt")
			if body:
				sum += car.handling.grip(body.get_meta("surface_code"))
		check(is_equal_approx(car.road_grip,sum/4),"Haftung aus allen vier Rädern")
		readings.append(car.road_grip)
	print("Beläge | Kanada, Österreich, Japan ",readings)
	check(readings[1] < readings[0] and readings[0] < readings[2],"Schnee, Erde, Asphalt")

func train() -> void:
	drive.choose(0)
	var train := drive.level.actors.filter(func(a): return a.kind == 300 and a.bounds.size.x > 20)[0] as Moving
	var crossing := train.route[319]
	var at := nearest(crossing)
	at.z = crossing.z
	park(at)
	drive.level.clock = 285.0/Moving.FPS
	await ticks(58)
	await process_frame
	capture("zug")
	await ticks(94)
	check(drive.car.systems.explosions == 1,"Zug trifft Wagen auf dem Gleis")
	var burst := drive.trails.explosions
	check(burst.pieces.size()==15 and burst.sources.size()==1,"Zug löst eine Explosion aus")
	await process_frame
	capture("zug-feuer")
	check(drive.hud.info == "Hindernis getroffen","Ursache am Gleis")
	await ticks(78)
	await process_frame
	capture("zug-splitter")
	await ticks(312)
	check(drive.car.visible and drive.car.contacts >= 2,"Rückkehr nach Zugkontakt")
	print("Zug | Treffer ",train.hits," | Explosionen ",drive.car.systems.explosions)

func snow() -> void:
	drive.choose(4)
	var rock := drive.level.actors.filter(func(a): return a.kind == 304)[3] as Moving
	var at := nearest(rock.route[52])
	park(at)
	drive.level.clock = 0.75
	for i in 190:
		await physics_frame
		if drive.snow:
			break
	var s := drive.car.systems
	var first := drive.car.position
	var start := drive.snow_start.origin
	await ticks(36)
	check(drive.snow != null and drive.car.position.distance_to(first)>4,"Lawine reißt das Auto mit")
	await process_frame
	capture("lawine")
	for i in 210:
		await physics_frame
		if s.explosions:
			break
	print("Lawine | Strecke ",first.distance_to(s.crash_position))
	check((s.crash_position-start).distance_to(Vector3(11.475,-3.57,11.475))<0.001,
		"Spieler erreicht das Ende der Lawinenbahn")
	check(s.squashes == 0 and s.explosions == 1 and not drive.car.visible,"Lawine blendet den Wagen aus")
	check(drive.hud.info == "Von der Lawine erfasst","Ursache Lawine")
	await ticks(32)
	await process_frame
	check(drive.returning and drive.returning.avalanche and drive.returning.blast==null,
		"Rückkehr ohne Feuerball")
	check(drive.returning and drive.returning.elapsed>1.1,"Lawinenfahrt zählt zur Rückkehrzeit")
	capture("lawine-rueckkehr")
	await ticks(385)
	check(drive.car.visible and drive.car.contacts >= 2 and s.explosions == 1,"Rückkehr nach der Lawine")

func markers() -> void:
	var masks := drive.trails.cone_masks()
	check(masks!=null and masks.get_size()==Vector2i(192,64),"Drei Warnbilder")
	for i in 16:
		for tick in 60:
			var step := (tick+4*(i%8))%30
			var expected: int = [0,1,1,1,1,2][step] if step<6 else -1
			check(drive.trails.warning_frame(tick,i)==expected,"Warnlicht und Folgeversatz")
	drive.choose(6)
	var cone := drive.level.actors.filter(func(a): return a.kind == 154)[0] as Moving
	var start := cone.rest+Vector3.UP*(drive.car.height-0.2)+Vector3.BACK*(1.25-drive.footprint.position.z)
	drive.car.reset_at(start,22)
	drive.camera.reset(0)
	drive.camera.ground_y = cone.rest.y
	# Keep the trajectory fixture at its original 2.453 units per step.
	cone.launch_rng.seed = 6142
	drive.car.systems.shield_until = 0
	await ticks(13)
	check(cone.hits == 1 and cone.position.distance_to(cone.rest)>0.75,"Markierung fliegt")
	await process_frame
	capture("huetchen")
	await ticks(47)
	print("Wurf nach rund 0,5 s ",cone.position-cone.rest)
	check(absf(cone.position.distance_to(cone.rest)-6.59)<0.15,"Weg der Markierung bei 36 Hz")
	# Keep the returning car from delivering a second blow.
	drive.car.systems.shield_until = drive.car.systems.tick+500
	await ticks(443)
	check(cone.hits==1 and not cone.thrown and absf(cone.position.distance_to(cone.rest)-9.48)<0.15,"Markierung bleibt versetzt")
	for kind in [150,152,153,154]:
		var prop := Moving.new()
		prop.kind = kind
		prop.launch_rng.seed = 77
		var pose := Transform3D(Basis.IDENTITY,Vector3.BACK*(1.25-drive.footprint.position.z))
		check(not prop.scatter(pose,drive.footprint,Vector3.BACK*20,0),"Trennende Bewegung")
		check(prop.scatter(pose,drive.footprint,Vector3.FORWARD*20,0),"Gegenstand getroffen")
		check(prop.tumble==30,"Drehung aus Aufpralltempo")
		var launch := prop.travel
		check(launch.y==2.035400390625,"Nur ein Zufallswert pro Treffer")
		var speed: float = 30.0/(1+{150:0.03,152:2.5,153:0.2,154:0.03}[kind])
		check(is_equal_approx(-launch.z*0.045*72,speed),"Masse %d" % kind)
		prop.move(0,1.0/36)
		check(is_equal_approx(prop.travel.z,launch.z*0.99) and is_equal_approx(prop.travel.y,launch.y-0.4),"Wurfschritt")
		prop.free()
	# Japan, cone 23. Replay two successive throws with the same random
	# vertical impulses. The second keeps the first horizontal impulse.
	var marker := Moving.new()
	marker.kind = 154
	marker.grid = drive.level.surface_grid
	marker.position = Vector3(2789*0.045,-315*0.021,2965*0.045)
	for toss in [
		[Vector3.LEFT,17.857422,-13.824778,Vector3(-13.069184,0,9.6357),-0.78123845,
			Vector3(-17.76576,2.120972,0),115,Vector3(2649.05938,-300.93605,2986.58324),825.88943],
		[Vector3.BACK,-23.866399,26.486283,Vector3(-12.538583,0,9.752251),0,
			Vector3(-17.76576,2.328979,17.454957),160,Vector3(2058.58643,-315.907,3566.41157),1967.64023]]:
		# Synthetic seeds reproducing the two recorded 14-bit draws.
		marker.launch_rng.seed = 5309 if marker.hits==0 else 10848
		check(marker._launch(toss[0],toss[1],toss[2],toss[3],toss[4]),"Treffer auf die Markierung")
		check(marker.travel.distance_to(toss[5])<0.001 and marker.tumble==toss[6],"Abflug der Markierung")
		for tick in 1000:
			marker.move(0,1.0/36)
			if not marker.thrown:
				break
		var end: Vector3 = toss[7]*Vector3(0.045,0.021,0.045)
		check(not marker.thrown and marker.position.distance_to(end)<0.002,"Endpunkt der Markierung")
		check(absf(marker.prop_angle-toss[8]*PI/1800)<0.001,"Drehwinkel der Markierung")
	marker.free()

func weather() -> void:
	drive.choose(0)
	var w := drive.weather
	check(w.storm.size()==177 and w.bolt.marked.size()==6,"PLC-Ursprünge und Trefferflächen")
	check(w.impact_point(46,0,0.5,0.5)==w.storm[45] and w.impact_point(119,3,0.5,0.5)==w.storm[121],"Gewitterabschnitt")
	var at := w.road[66]
	park(at)
	w.random.seed = 123
	await ticks(66)
	w.strike(drive.car.position-Vector3.UP*drive.car.height)
	await ticks(4)
	await process_frame
	capture("blitz")
	check(w.struck == 1 and drive.flipping,"Blitz startet Salto")
	check(drive.trails.explosions.pieces.size()==1,"Ein Splitter beim Blitz")
	await ticks(63)
	check(drive.car.basis.y.y < -0.98 and drive.car.position.y > w.target.y+3,"Salto über Kopf")
	check(not w.bolt.visible and w.struck==1,"Blitz nach sechs Bildern vorbei")
	await process_frame
	capture("salto")
	await ticks(112)
	check(not drive.flipping and drive.car.contacts >= 2 and drive.car.systems.explosions == 0,"Salto landet")
	w.enabled = false
	w.strike(drive.car.position)
	await ticks(10)
	check(w.struck==1 and not w.bolt.visible,"Hindernisse aus")
	drive.choose(0,true)
	w = drive.weather
	check(w.road[66].is_equal_approx(at*Vector3(-1,1,1)),"Gewitter gespiegelt")
	w.random.seed = 35
	for i in range(1,1001):
		w.advance(drive.car,i/36.0,PackedInt32Array([45,120,-66]))
	check(w.remaining==0 and w.target==Vector3.ZERO,"Kein Blitz außerhalb des Gewitters")
	for i in range(1001,3001):
		w.advance(drive.car,i/36.0,PackedInt32Array([66]))
		if w.remaining:
			break
	var found := false
	for i in range(65,69):
		var delta := (w.target-w.storm[i])/0.045
		if delta.y==0 and absf(delta.x)<=100.001 and absf(delta.z)<=100.001:
			found = true
	check(w.remaining==6 and found,"Blitz aus Streckenverlauf")
	check(not w.hit(drive.car.transform,drive.footprint),"Vorbeifahrt ohne Treffer")
	drive.choose(5)
	w = drive.weather
	check(w.vents.size()==5 and w.phase(4)==32,"Fünf versetzte Krater")
	park(w.vents[2].rest)
	await ticks(64)
	check(w.struck==0,"Krater ruht noch")
	await ticks(28)
	await process_frame
	capture("lava")
	check(w.struck==1 and drive.flipping and drive.car.systems.explosions==0,"Geysir schleudert hoch")
	check(drive.trails.explosions.pieces.size()==1,"Ein Splitter beim Geysir")
	check(drive.hud.info == "Geysir!","Ursache Geysir")
	await ticks(150)
	check(not drive.flipping and drive.car.contacts>=2 and w.struck==1,"Landung nach Geysir")
	drive.choose(3)
	check(drive.weather.mist.sources.size()==25,"Alle brasilianischen Quellen")
	park(nearest(drive.weather.mist.sources[6].point()))
	await ticks(100)
	check(drive.weather.mist.clouds.any(func(p): return p.kind==358),"Sprühnebel")
	await process_frame
	capture("nebel")
	drive.safe = 0
	drive.restore()
	await ticks(115)
	check(not drive.weather.mist.obscured(drive.car.position),"Kein pauschaler Tiefennebel")
	drive.choose(5)
	check(drive.weather.mist.sources.size()==14,"Island Dampf")
	park(nearest(drive.weather.mist.sources[4].point()))
	await ticks(90)
	await process_frame
	capture("dampf")

func effects() -> void:
	drive.choose(0)
	var trails := drive.trails
	await ticks(60)
	drive.car.reset_at(drive.car.position,9,drive.car.rotation.y)
	pedals(0,0,0)
	await ticks(24)
	check(trails.marks.is_empty() and trails.clouds.is_empty() and drive.car.contacts==4,"Keine Bremsspur beim Rollen")
	drive.restore()
	await ticks(20)
	pedals(1,0,0)
	await ticks(80)
	check(not trails.marks.is_empty() and not trails.clouds.is_empty(),"Gummi und Staub beim Anfahren")
	Input.action_press("boost")
	await ticks(38)
	Input.action_release("boost")
	await process_frame
	capture("turbo")
	check(trails.stars.size()>=12 and trails.stars.size()<=26,"Turbo mit Sternen")
	await ticks(150)
	check(not drive.car.systems.boosting and not trails.stars.is_empty(),"Sternspur nach Schubende")
	await ticks(42)
	check(trails.stars.is_empty(),"Sterne abgelaufen")
	# Test braking on the straight, away from side slip in the first bend.
	drive.safe = 0
	drive.restore()
	await ticks(120)
	pedals(0,1,0)
	await ticks(34)
	await process_frame
	capture("bremsen")
	check(trails.marks.size()>12 and trails.last.size()==2,"Beide Hinterräder bremsen")
	check(trails.clouds.any(func(c): return c.drag==0.5 and trails.now-c.time<0.08),"Reifenrauch beim Bremsen")
	var n := trails.marks.size()
	pedals(0,0,0)
	await ticks(4)
	check(not trails.last.is_empty(),"Kurzer Nachlauf nach dem Bremsen")
	await ticks(16)
	check(trails.last.is_empty(),"Spur endet nach zehn Originaltakten")
	Input.action_press("handbrake")
	pedals(0,0,0.6)
	await ticks(20)
	await process_frame
	capture("drift")
	check(trails.marks.size()>n,"Handbremse zeichnet")
	Input.action_release("handbrake")
	pedals(0,0,0)
	drive.restore()
	await ticks(10)
	for m in trails.marks:
		check(m.a.distance_to(m.d)<2,"Keine Spur über Reset hinweg")
	print("Bremsen | ",trails.marks.size()," Segmente")
	trails.advance(9)
	check(trails.marks.is_empty(),"Gummi verblasst")

func nearby_rivals() -> void:
	var level := Drive.Level.new()
	var field := Field.new()
	for x in [200,0,20]:
		var car := Node3D.new()
		car.position.x = x
		level.add_child(car)
		field.cars.append(car)
	for kind in [150,154,300,302,304,300]:
		var actor := Moving.new()
		actor.kind = kind
		actor.position.x = 200
		level.add_child(actor)
		level.actors.append(actor)
	var actors := level.actors
	actors[0].position.x = 29
	actors[2].position.x = -40
	actors[4].probing = true
	actors[4].probe_pose.origin.x = 60
	field._nearby(level,true)
	check(field.nearby_props==[actors[0]],"Hütchen beim letzten Gegner")
	check(field.nearby_traffic==[actors[2],actors[3],actors[4]],"Randkontakte, Trichter und letzte POS-Probe in Reihenfolge")
	actors[0].prop_tick = false
	field._nearby(level,false)
	check(field.nearby_props.is_empty() and field.nearby_traffic.is_empty(),"Kein veralteter Kontakt")
	level.free()

func rivals() -> void:
	drive.choose(0)
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false)
	var node := field.cars[1]
	# Keep the landing spot clear for the separate lightning and rock checks.
	# tests/squash.gd covers landing on top of a rival.
	for i in range(2,6):
		field.cars[i].hide()
	drive.weather.strike(node.position)
	field.hazards(drive.level,drive.weather,drive.trails,1)
	var flight := field.effects[1].flight
	check(flight.somersault and flight.jump==flight.CREST,"Blitz trifft Gegner")
	for i in 67:
		field.advance(1.0/120,drive.level,drive.car,0,false)
	check(node.basis.y.y< -0.98 and field.bodies[1].active,"Gegner im Salto bleibt kollidierbar")
	check(node.position.y>flight.height+3.1,"Gegner über der Straße")
	for i in 90:
		field.advance(1.0/120,drive.level,drive.car,0,false)
	check(field.bodies[1].active and node.visible and flight.jump<0 and not flight.somersault,"Gegner landet")
	field.react(1,303)
	field.hazards(drive.level,drive.weather,drive.trails,2)
	check(node.visible and node.get_child(0).scale.y<0.25 and node.scale.is_equal_approx(Vector3.ONE),"Fels plättet Gegner")
	drive.choose(1)
	var funnel := drive.level.actors.filter(func(a): return a.kind==302)[0] as Moving
	drive.level.clock = 48.0/Moving.FPS
	funnel.move(drive.level.clock,0)
	var p := funnel.position
	var hit := drive.level.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP*2,1))
	check(not hit.is_empty(),"Wirbelsturm über der Straße")
	if hit.is_empty():
		return
	check(not funnel.touches(Transform3D(Basis.IDENTITY,hit.position+Vector3.UP*2),drive.footprint),"Wirbelsturm ignoriert Wagen in der Luft")
	# The body is five units above the origin. Test the actual road ray
	# as well as the isolated height comparison in strikes.gd.
	for height in [49.99,50.0,50.01]:
		var origin: Vector3 = hit.position+Vector3.UP*((height-5)*0.021)
		check(funnel.touches(Transform3D(Basis.IDENTITY,origin),drive.footprint)==(height<50),
			"Wirbelsturm über der Straße bei Höhe %s" % height)
	park(hit.position)
	drive.car.systems.shield_until = 0
	seed(1988)
	await ticks(3)
	check(drive.tornado==funnel and drive.car.systems.explosions==0,"Wirbelsturm hebt an")
	check(drive.car.flight.spin>=2.5 and drive.car.flight.spin<4,"Drehimpuls des Wirbelsturms")
	check(drive.drop<= -4.5 and drive.drop> -7.5,"Hub des Wirbelsturms")
	check(not drive.car.flight.somersault,"Drehung um die Hochachse")
	await ticks(40)
	await process_frame
	capture("wirbelsturm")
	await ticks(95)
	check(funnel.hits==1 and not drive.tornado and not drive.flipping and drive.car.systems.explosions==0,"Wirbelsturm lässt nach einem Hub los")
