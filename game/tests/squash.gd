extends "res://tests/course.gd"
## Compare the two triggers, the steering window and the release trajectory.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Duel = preload("../classic/duel.gd")
const Contact = preload("../tracks/contact.gd")
const Squash = preload("../tracks/squash.gd")
const Level = preload("../tracks/level.gd")
var drive: Drive

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func thresholds() -> void:
	var a := Contact.Body.new(drive.fleet,5)
	var b := Contact.Body.new(drive.fleet,0)
	b.pose.origin = Vector3(24*0.045,69*0.021,-24*0.045)
	check(Contact.pinned(a,b)==b,"Gleiche Fallgeschwindigkeit")
	b.down = 4
	check(Contact.pinned(a,b)==a,"Zweiter Wagen fällt")
	a.down = 6
	check(Contact.pinned(a,b)==b,"Erster Wagen fällt schneller")
	for outside in [Vector3(1.125,0,0),Vector3(0,1.48,0),Vector3(0,0,-1.125)]:
		b.pose.origin = outside
		check(not Contact.pinned(a,b),"Außerhalb "+str(outside))
	b.pose.origin = Vector3.ZERO
	b.active = false
	check(not Contact.pinned(a,b),"Unsichtbar")
	for skill in 4:
		var end := 32-9*skill
		check(Squash.reversed_ai(Squash.DURATION-(end-1)/72.0,skill),"KI vertauscht")
		check(not Squash.reversed_ai(Squash.DURATION-end/72.0,skill),"KI lenkt wieder")

func rock() -> void:
	drive.choose(1)
	drive.spawn(8)
	var car := drive.car
	var s := car.systems
	await ticks(150)
	drive.trails.random.seed = 91
	var stone := drive.level.actors.filter(func(item): return item.kind==303)[0] as Drive.Moving
	# Same test arrangement as the isolated Windows run. Move the original
	# boulder to the bus for a short interval, then remove it from the lane.
	stone.route = PackedVector3Array([car.position])
	stone.angles = PackedVector3Array([Vector3.ZERO])
	pedals(0,0,1)
	await ticks(1)
	var start := s.tick
	check(s.squashes==1 and car.flattened(),"Fels trifft Schulbus")
	check(car.steering<0 and car.shell.scale.is_equal_approx(Vector3(1.6,0.2,1.2)),"Platt und vertauscht")
	var bottom := car.shell.position.y+car.height+(car.shell as MeshInstance3D).mesh.get_aabb().position.y*Squash.SCALE.y
	check(is_equal_approx(bottom,drive.fleet.visual_mount(26).y),"Unterkante des platten Busses bleibt auf Nabenhöhe")
	check(is_equal_approx(car.rims[0].position.x,car.wheels[0].position.x*0.5),"Rad nach außen")
	await ticks(16)
	stone.hide()
	if drive.fx:
		check(drive.fx.hits.has("squash") and drive.fx.hits.has("spring"),"Beide Aufnahmen")
		check(drive.fx.impacts.any(func(v): return v.stream==drive.fx.hits.get("squash")),"Plattgeräusch")
	await ticks(138)
	check(is_zero_approx(car.wheels[0].rotation.y),"Vorderrad bleibt seitlich ausgestellt")
	check(s.squashes==1 and s.tick-start==154 and car.flattened() and car.steering<0,"Keine Wiederholung")
	check(drive.trails.puffs.size()>0 and drive.trails.dark.albedo_texture!=null,"Dunkler Rauch")
	await process_frame
	await process_frame
	capture("platt")
	await physics_frame
	await ticks(331-(s.tick-start))
	check(car.flattened() and car.steering<0,"Letzter Schritt mit vertauschter Lenkung")
	var height := car.position.y
	await ticks(1)
	print("Lenkung nach ",s.tick-start," Schritten ",car.steering)
	check(not car.flattened() and car.steering>0 and car.shell.scale.is_equal_approx(Vector3.ONE),"Lenkung nach 332 Schritten")
	check(is_equal_approx(car.shell.to_local(car.rims[0].global_position).x,car.wheels[0].position.x) and s.squashes==1,"Rad zurück")
	pedals(0,0,0)
	var peak := 0.0
	for i in 120:
		await physics_frame
		peak = maxf(peak,(car.position.y-height)/0.021)
		if i==45:
			capture("aufsprung")
	print("Scheitel über Gold Rush in Höheneinheiten ",peak)
	check(absf(peak-87)<1.5,"Scheitel nach 30 Originalschritten")
	check(car.contacts>=2 and car.visible and s.explosions==0 and car.spring_time<0,"Wieder auf der Straße")
	check(drive.trails.puffs.is_empty(),"Rauch verflogen")
	if drive.fx:
		check(drive.fx.impacts.any(func(v): return v.stream==drive.fx.hits.get("spring")),"Aufsprunggeräusch")

func landing() -> void:
	drive.choose(0)
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false)
	var car := drive.car
	var node := field.cars[1]
	var flight := field.effects[1].flight
	for i in range(2,6):
		field.cars[i].hide()
	car.transform = Transform3D(Basis.IDENTITY,node.position+Vector3.UP*car.height)
	node.position.y += 1.0
	flight.launch(0,node,Vector3.ZERO,4,0,0,0)
	field._collide(car)
	check(car.flattened() and field.effects[1].flat==0,"KI landet auf Spieler")
	drive.race.field = field
	car.systems.tick = car.systems.flattened_until
	drive._release()
	check(car.flattened(),"Erholung wartet auf freie Straße")
	node.position.x += 1.6
	car.systems.tick += 1
	drive._release()
	check(not car.flattened(),"Straße frei")
	flight.clear()
	field.travel(1,0)
	car.position = node.position+Vector3.UP*(1+car.height)
	car.flight.rate = 4
	field._collide(car,Vector3.ZERO)
	check(field.effects[1].flat>0 and not car.flattened(),"Spieler landet auf KI")
	var wheel := node.get_child(1) as Node3D
	var mount: Vector3 = wheel.get_meta("base_mount")
	check(is_equal_approx(wheel.position.x,1.5*mount.x),"Rad der KI")
	check(node.get_child(0).scale.is_equal_approx(Squash.SCALE),"Karosserie der KI")
	field._spring(1,3,car)
	check(field.effects[1].flat>0,"KI wartet")
	car.position.x = node.position.x+1.6
	field._spring(1,3,car)
	check(field.effects[1].flat==0 and node.get_child(0).scale.is_equal_approx(Vector3.ONE),"KI erholt sich")
	check(wheel.position.is_equal_approx(mount),"KI-Rad zurück")
	drive.race.field = null

func duel() -> void:
	var pair := load("res://classic/duel.tscn").instantiate() as Duel
	root.add_child(pair)
	await ticks(ceili(pair.players[0].race.duration*120)+20)
	var a := pair.players[0].car
	var b := pair.players[1].car
	b.position = a.position+Vector3.UP*0.9
	b.linear_velocity.y = -4
	await ticks(3) # The common six-car contact pass runs at 72 Hz.
	check(a.flattened() and not b.flattened(),"Treffer im Duell")
	check(pair.others[1].get_child(0).scale.is_equal_approx(Squash.SCALE),"Platter Wagen in zweiter Ansicht")
	pair.queue_free()
	await process_frame

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	thresholds()
	await rock()
	landing()
	drive.queue_free()
	await process_frame
	if Level.native():
		await duel()
	OS.delay_msec(300)
	print("Platt und zurück | Fehler ",failures)
	quit(1 if failures else 0)
