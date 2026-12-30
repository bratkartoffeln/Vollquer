extends "res://tests/course.gd"
## Imported models, the six-car grid, and the two separate World3D instances.
const Contact = preload("../tracks/contact.gd")
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Level = preload("../tracks/level.gd")
const Duel = preload("../classic/duel.gd")
const Race = preload("../tracks/competition.gd")

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func impulses(drive: Drive) -> void:
	var fleet := drive.fleet
	var a := Contact.Body.new(fleet,5)
	var b := Contact.Body.new(fleet,0)
	check(a.bounds.size.z>b.bounds.size.z*1.5 and a.mass>b.mass,"Bus und Coop aus MSH und Fahrwerten")
	a.pose = Transform3D.IDENTITY
	# Only a centred hit has identical rotational denominators.
	a.hull.position.x = -a.hull.size.x/2
	b.hull.position.x = -b.hull.size.x/2
	var reach := b.hull.end.z-a.hull.position.z
	print("Bus und Coop | Kontaktgrenze ",reach," m")
	b.pose = Transform3D(Basis.IDENTITY,Vector3.FORWARD*(reach+0.05))
	check(not Contact.resolve(a,b),"Abstand vor Kontakt")
	b.pose.origin = Vector3.FORWARD*(reach-0.1)
	a.velocity = Vector3(2,0,-28)
	b.velocity = Vector3(2,0,-13)
	var momentum := a.velocity*a.mass+b.velocity*b.mass
	check(Contact.resolve(a,b),"Auffahrkontakt mit langem Bus")
	check((a.velocity*a.mass+b.velocity*b.mass).distance_to(momentum)<0.01,"Impulssumme beim mittigen Stoß")
	check(a.velocity.x==2 and b.velocity.x==2 and b.velocity.z<a.velocity.z,"Längsstoß")
	check(-b.velocity.z-13>28+a.velocity.z,"Leichter Wagen reagiert stärker")
	var after := b.velocity
	b.pose.origin = a.pose.origin+Vector3.FORWARD*(reach-0.1)
	Contact.resolve(a,b)
	check(b.velocity.is_equal_approx(after),"Kein zweiter Stoß beim Trennen")
	b.pose.origin = a.pose.origin+Vector3.UP*(69*0.021)
	check(not Contact.penetration(a,b).is_zero_approx(),"Noch auf gleicher Höhe")
	b.pose.origin = a.pose.origin+Vector3.UP*(71*0.021)
	check(not Contact.resolve(a,b),"Getrennte Brückenebenen")
	b.pose = Transform3D(Basis(Vector3.UP,PI/2),a.pose.origin+Vector3.RIGHT*2.15)
	a.velocity = Vector3(7,0,-20)
	b.velocity = Vector3(0,0,-20)
	check(Contact.resolve(a,b) and b.velocity.x>0 and b.velocity.z==-20,"Querstehender Wagen")
	b.active = false
	check(not Contact.resolve(a,b),"Unsichtbarer Wagen")

func edges(drive: Drive) -> void:
	for model in 11:
		var a := Contact.Body.new(drive.fleet,model)
		var b := Contact.Body.new(drive.fleet,model)
		a.pose = Transform3D(Basis(Vector3.UP,0.79),Vector3.ZERO)
		b.pose = Transform3D(a.pose.basis*Basis(Vector3.UP,PI),Vector3.ZERO)
		for axis: Vector3 in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
			var span := 2*axis.dot(a.hull.get_center())+axis.abs().dot(a.hull.size)
			b.pose.origin = a.pose.basis*axis*(span+0.03)
			check(Contact.penetration(a,b)==Vector3.ZERO,"Abstand Modell %d" % model)
			b.pose.origin = a.pose.basis*axis*(span-0.03)
			check(is_equal_approx(Contact.penetration(a,b).length(),0.03),"Karosseriekante Modell %d" % model)

func grid(drive: Drive) -> void:
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false)
	var car := drive.car
	for i in range(1,6):
		field.cars[i].hide()
	field.cars[1].show()
	field.cars[2].show()
	for i in [1,2]:
		field.progress[i] = 14.0+i*2.5
		field.lane[i] = 0
		field.cars[i].transform = field.line.pose(field.progress[i],0)
	field.speed[1] = 34
	field.speed[2] = 9
	var at := field.cars[2].position
	field._collide(car)
	check(field.speed[1]<33 and field.speed[2]>10,"KI trifft KI")
	check(field.cars[2].position.distance_to(at)>0.05,"Überlappung wird getrennt")
	field.cars[2].hide()
	field.progress[1] = 3.8
	field.speed[1] = 8
	field.cars[1].transform = field.line.pose(3.8,0)
	car.linear_velocity = -car.basis.z*30
	field._collide(car)
	check(car.linear_velocity.length()<29 and field.speed[1]>9,"Spieler trifft KI")
	check(absf(car.linear_velocity.dot(car.basis.x))<1,"Kein pauschaler Seitenschub")
	print("Spieler und KI | m/s ",car.linear_velocity.length()," und ",field.speed[1])
	car.freeze = true
	var position := car.position
	field._collide(car)
	check(car.position==position,"Gefrorener Spieler")
	car.freeze = false

func recovery(drive: Drive) -> void:
	drive.choose(0)
	var car := drive.car
	var traffic := drive.level.actors.filter(func(actor): return actor.kind==300)
	check(traffic.size()==4 and traffic[0].contact_enabled and traffic[1].contact_enabled,"Kontaktmarkierungen Kanada")
	var tractor := traffic[0] as Level.Moving
	var pose := tractor.transform
	pose.origin = tractor.transform*tractor.bounds.get_center()
	check(tractor.marked.size()==6 and tractor.touches(pose,drive.footprint),"Traktor im Gefahrenbereich")
	pose.origin += Vector3.RIGHT*8
	check(not tractor.touches(pose,drive.footprint),"Am Traktor vorbei")
	await ticks(140)
	var start := car.position
	car.reset_at(start+Vector3.UP*22,0,car.rotation.y)
	await ticks(190)
	check(car.visible and car.systems.explosions==0,"Freier Flug über SRF-Boden")
	drive.restore()
	await ticks(100)
	car.rotate_object_local(Vector3.FORWARD,PI)
	await ticks(120)
	check(car.visible and car.systems.explosions==0 and car.contacts>=2 and car.basis.y.y>0.8,"Dachlage auf Fahrbahn")
	car.reset_at(car.position-Vector3.UP*15)
	await ticks(190)
	check(drive.hud.info=="Von der Strecke abgekommen","Ursache Absturz")
	await ticks(406)
	check(car.systems.explosions==1 and car.visible and car.contacts>=2,"Absturz und genau eine Rückkehr")

func starts(drive: Drive) -> void:
	for track in 7:
		drive.race.track = track
		drive.race.start()
		drive.race.countdown = 0.01
		var field := drive.race.field
		pedals(1,0,0)
		var worst := 0.0
		for tick in 220:
			await physics_frame
			for i in range(1,field.bodies.size()):
				for j in range(i+1,field.bodies.size()):
					var overlap := Contact.penetration(field.bodies[i],field.bodies[j])
					worst = maxf(worst,overlap.length())
		print(Level.TITLES[track]," | Überlappung KI in cm ",snappedf(worst*100,0.1))
		check(worst<0.10,"Startfeld "+Level.TITLES[track])
		check(drive.car.systems.explosions==0 and drive.car.visible,"Start "+Level.TITLES[track])
		pedals(0,0,0)

func duel() -> void:
	var pair := load("res://classic/duel.tscn").instantiate() as Duel
	root.add_child(pair)
	await ticks(ceili(pair.players[0].race.duration*120)+25)
	var a := pair.players[0].car
	var b := pair.players[1].car
	check(pair.players[0].race.state==Race.RUNNING,"Duell gestartet")
	a.reset_at(a.position,30,a.rotation.y)
	b.reset_at(a.position-a.basis.z*3.8,10,a.rotation.y)
	await ticks(8)
	print("Duell | m/s ",a.linear_velocity.length()," und ",b.linear_velocity.length())
	check(a.linear_velocity.length()<28 and b.linear_velocity.length()>12,"Duell über getrennte Welten")
	check(a.systems.explosions+b.systems.explosions==0,"Kein Explodieren beim Auffahren")
	var first := pair.players[0]
	var second := pair.players[1]
	if first.fleet.detailed_models:
		var copy := pair.others[1]
		check(a.shell.mesh==copy.get_child(0).mesh and a.rims[0].mesh==copy.get_child(1).mesh,"Gemeinsame Fahrzeuggeometrie im Duell")
		check(a.shell.material_override!=copy.get_child(0).material_override,"Getrennte Beleuchtung im Duell")
	check(first.trails.other==second.trails and second.trails.other==first.trails,"Spuren im Duell")
	# Keep both cars clear of each other and their axles inside a single
	# weather section, including the subdivided road used in Eigen.
	for player in pair.players:
		player.weather.random.seed = 35
		var section := 66 if player==first else 68
		var point := player.weather.road[section].lerp(player.weather.road[section+1],0.5)
		player.car.reset_at(point+Vector3.UP*player.car.height,0)
		player.car.systems.shield_until = 9999
	for i in 2000:
		await physics_frame
		if first.weather.remaining:
			break
	check(first.weather.remaining==6 and second.weather.remaining==6 and first.weather.target.is_equal_approx(second.weather.target),"Gleicher Blitz in beiden Ansichten")
	pair.queue_free()
	await process_frame

func run() -> void:
	var drive := Drive.new()
	root.add_child(drive)
	if not drive.imported or not drive.car or not drive.fleet.physical:
		printerr("Kanada und die importierten Fahrwerte fehlen")
		quit(1)
		return
	await ticks(100)
	impulses(drive)
	edges(drive)
	grid(drive)
	await recovery(drive)
	await starts(drive)
	drive.queue_free()
	await process_frame
	if Level.native():
		await duel()
	if DisplayServer.get_name()!="headless":
		# Let the audio thread release the two duel views before shutdown.
		OS.delay_msec(500)
		await process_frame
	print("Fahrzeugkontakte | Fehler ",failures)
	quit(1 if failures else 0)
