extends "res://tests/course.gd"
## Exercise car selection, the real boost button, special models and both audio sources.
const Drive = preload("../tracks/drive.gd")
const Fleet = preload("../tracks/fleet.gd")
const Effects = preload("../race/arcade_fx.gd")
const LENGTHS := [21492,63617,49921,15777,36353,35324,45889,14736,50508,46464,47873]

const Trails = preload("../tracks/trails.gd")

func smoke(trails: Trails) -> void:
	var straight := Vector3(0,0,-12)
	var drift := Vector3(2,0,-1.5)
	check(not Trails.sliding(straight,0,-1,true,1,true),"Kein Vorderradschlupf beim Anfahren")
	check(Trails.sliding(straight,0,1,false,1,true),"Antrieb hinten")
	check(not Trails.sliding(straight,0,1,false,6,true),"Keine Spur auf Belag 6")
	check(Trails.sliding(drift,0,1,false,1,false) and not Trails.sliding(drift,0,-1,true,1,false),"8 und 10 km/h")
	check(Trails.sliding(drift*2,0,-1,true,1,false),"Vorderachse im Drift")
	trails.wheel_cloud(2,Vector3.ZERO,10,1,1)
	trails.track(2,Vector3.ZERO,Vector3.RIGHT)
	trails.wheel_cloud(2,Vector3.ZERO,20,1,15)
	check(trails.clouds.is_empty(),"Spurbeginn und Belag 5 ohne Rauch")
	trails.wheel_cloud(2,Vector3.ZERO,30,1,1)
	check(trails.clouds.size()==1,"Ein Wölkchen je Rad")
	if trails.clouds:
		var puff := trails.clouds[0]
		check(puff.life>=13 and puff.life<=40 and puff.width>=50 and puff.width<=150,"Größe und Dauer")
		var delta := puff.point(2)-puff.point(1)
		check(delta.is_equal_approx(puff.drift*Vector3(0.5,1,0.5)/36),"Nur seitlich gedämpft")
	trails.advance(1.2)
	check(trails.clouds.is_empty(),"Reifenrauch abgelaufen")
	trails.dust(Transform3D.IDENTITY,AABB(),0,0,0,true,false)
	check(trails.clouds.is_empty(),"Keine Landewolke auf Belag 0")
	trails.dust(Transform3D.IDENTITY,AABB(),0,1,0,true,false)
	check(trails.clouds.size()==4 and trails.clouds[0].life==40,"Vier Landewolken")
	trails.clear()

func skid_patches(trails: Trails) -> void:
	for i in Trails.LIMIT+20:
		trails.track(1,Vector3(i-15,0,-.1),Vector3.BACK*.2)
	var count := 0
	for patch in trails.patches.values():
		count += patch.lines.size()
		for m in patch.lines:
			var box: AABB = patch.bounds.grow(.001)
			check(box.has_point(m.a) and box.has_point(m.b) and box.has_point(m.c) and box.has_point(m.d),
					"Spur über Zellengrenze vollständig erfasst")
	check(trails.marks.size()==Trails.LIMIT and count==Trails.LIMIT,"Spurlimit je Kamera")
	trails.advance_tracks(Trails.LIFE+.1)
	check(trails.marks.is_empty() and trails.patches.is_empty(),"Abgelaufene Spuren freigegeben")
	trails.clear()

func widths(drive: Drive, model: int) -> void:
	var rival := preload("../tracks/field.gd").vehicle(drive.fleet,model)
	var trails := drive.trails
	var normal := Vector3(0.3,1,0).normalized()
	var side := Vector3.RIGHT.slide(normal).normalized()
	for i in 4:
		var mesh := drive.fleet.meshes[model*5+i+1]
		var limits := mesh.get_aabb()
		for wheel: Node3D in [drive.car.wheels[i],rival.get_child(i+1)]:
			trails.clear()
			for point: Vector3 in [Vector3.ZERO,Vector3.FORWARD]:
				trails.contact(i,point,normal,wheel,Vector3.RIGHT,0,1,1,false)
			check(trails.marks.size()==1,"Reifenspur")
			if trails.marks:
				var mark := trails.marks[0]
				check(mark.a.is_equal_approx(side*limits.position.x) and mark.b.is_equal_approx(side*limits.end.x)
					and is_equal_approx(mark.c.distance_to(mark.d),limits.size.x),Fleet.NAMES[model]+" Reifen %d" % i)
	trails.clear()
	rival.free()

func after_process(drive: Drive, id: int) -> void:
	if id==3 and drive.trails.composite:
		var shell := drive.car.shell
		var lamp := shell.get_node("Beacons") as MeshInstance3D
		var point := drive.camera.unproject_position(shell.get_global_transform_interpolated()*lamp.position)
		var frames := drive.trails.composite.layers.filter(func(x): return x.tile>=Trails.SpriteBatch.LAMP)
		check(frames.size()==1 and frames[0].center.distance_to(point)<0.1,"Dachlicht am Fahrzeug")
		check(frames.size()==1 and frames[0].tile==Trails.SpriteBatch.LAMP+int(
			lamp.get_instance_shader_parameter("beacon_frame")),"Farbe passt zur Seite")
	capture("nitro-%02d" % id)

func exhaust(trails: Trails, shell: Node3D, model: int) -> void:
	# Measured local rear extents from six cars in the same Windows race.
	var ends := {3:38,9:38,6:48,1:43,4:37,5:85}
	if not ends.has(model):
		return
	var pose := Transform3D(Basis(Vector3.UP,PI/2),Vector3(10,0,13))
	for spread: int in [15,30]:
		var inward := 10 if spread==15 else 20
		for i in 12:
			var p := pose.affine_inverse()*trails.exhaust(pose,AABB(),shell,inward,spread)
			var rear := roundi(p.z/Trails.Nitro.UNIT)
			check(rear<=ends[model] and rear>=ends[model]-inward,"Karosserieheck %d" % model)
			check(absf(p.x)<=spread*Trails.Nitro.UNIT+0.001 and is_equal_approx(p.y,0.105),"Lokale Streuung")

func airborne(drive: Drive) -> void:
	# Reuse the Canadian waterfall flight from approach.gd. The last
	# half charge runs out before touchdown, including on the truck.
	drive.set_physics_process(false)
	for id in 11:
		drive.spawn(3+id)
		var car := drive.car
		var trails := drive.trails
		var s := car.systems
		var velocity := Vector3(-43.135251,0,40.589512)
		drive.takeoff = Vector3(-34.603976,6.467076,161.950635)+Vector3.UP*car.height
		car.reset_at(drive.takeoff,0,2.325799)
		drive.upper_deck = true
		drive.drop = 0.067858
		car.flight.start(2.325799,-0.000127,0.097557,-0.078168)
		drive._depart(0,velocity)
		s.energy = 50
		s.classic_turbo.active = true
		var phases := 0
		var lamp := car.shell.get_node_or_null("Beacons") as MeshInstance3D
		var expired := -1
		for tick in 80:
			drive._physics_process(1.0/120)
			if not s.boosting and expired<0:
				expired = trails.stars.size()
			if lamp and lamp.visible:
				phases |= 1<<int(lamp.get_instance_shader_parameter("beacon_frame"))
		var name: String = Fleet.NAMES[id]
		print(name," | Flug ",drive.jump," | Sterne ",trails.stars.size()," | Rauch ",trails.puffs.size()," | Licht ",phases)
		check(drive.jump==0 and drive.flight_velocity==velocity,name+" Flugbahn")
		check(expired==38 and trails.stars.size()==expired,name+" Sternpaare bis zum Nitroende")
		check(trails.marks.is_empty() and trails.clouds.is_empty(),name+" kein Bodenkontakt")
		if id==3:
			check(phases==255 and not lamp.visible,"Blaulicht im Flug animiert und abgeschaltet")
		if id==8:
			check(trails.puffs.size()==expired,"Beide Rohre rauchen im Flug")

func airborne_rivals(drive: Drive) -> void:
	var field := preload("../tracks/field.gd").new()
	field.setup(drive.level,drive.fleet,5,false,2)
	var trails := drive.trails
	trails.clear()
	var trucks := 0
	for i in range(1,6):
		var effect := field.effects[i]
		effect.flight.jump = 0
		effect.turbo = true
		if field.models[i]==8:
			trucks += 1
	field.hazards(drive.level,drive.weather,trails,10)
	check(trails.stars.size()==10 and trails.puffs.size()==2*trucks,"Nitro aller fünf Gegner im Flug")
	check(trails.last.is_empty() and trails.clouds.is_empty(),"Keine Reifenspuren oder Staub in der Luft")
	trails.clear()
	trails.show_smoke = false
	var truck := drive.fleet.part(8*5)
	trails.turbo(Transform3D.IDENTITY,AABB(),10,truck,Vector3.ZERO)
	check(trails.stars.size()==2 and trails.puffs.is_empty(),"Rauch aus lässt die Sterne sichtbar")
	truck.free()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
	var drive := Drive.new()
	root.add_child(drive)
	drive.weather.enabled = false
	smoke(drive.trails)
	skid_patches(drive.trails)
	var fx := drive.fx
	if not fx:
		fx = Effects.new()
		root.add_child(fx)
	var shadows := 0
	for actor in drive.level.actors:
		if actor.kind==300 and actor.get_child_count():
			shadows += actor.get_child(0).get_meta("shadow_faces",0)
	if drive.level.native() or drive.fx:
		check(shadows==18,"Unterseite der drei Zugteile")
	check(drive.trails.sparks_map!=null,"DIVSPR")
	if drive.fx:
		check(drive.trails.spark_shader!=null,"SHD")
	for i in 11:
		drive.safe = 0
		drive.spawn(3+i)
		widths(drive,i)
		var car := drive.car
		exhaust(drive.trails,car.shell,i)
		var title: String = Fleet.NAMES[i]
		var sound := fx.nitro[i]
		check(sound!=null,title+" Tondatei")
		if sound:
			check(sound.mix_rate==22000 and absf(sound.get_length()*22000-LENGTHS[i])<2,title+" Abtastrate")
		if not drive.fx:
			fx.motor(drive.fleet,i)
		for j in 40:
			await physics_frame
		pedals(1,0,0)
		for j in 42:
			await physics_frame
		Input.action_press("boost")
		var phases := 0
		for j in (56 if i==3 else 34):
			await physics_frame
			if i==3:
				var bar := car.shell.get_node("Beacons") as MeshInstance3D
				if bar.visible:
					var frame := int(bar.get_instance_shader_parameter("beacon_frame"))
					check((bar.position.x<0)==(frame<4),"Lichtposition")
					phases |= 1<<frame
		Input.action_release("boost")
		await process_frame
		if not drive.fx:
			fx.update(car,1.0/60)
		check(not fx.specials.is_empty() and fx.specials[0].stream==sound,title+" Ton beim Zünden")
		check(car.systems.boosting and drive.trails.stars.size()>=16,title+" Sternspur")
		check(drive.trails.clouds.size()>=10 and drive.trails.clouds.size()<=200,title+" Anfahrwolke")
		if i==3:
			check(phases==255,"Vier rote und vier blaue Masken")
		if i==8:
			check(car.shell.has_meta("stacks") and drive.trails.puffs.size()>=12,"Zwei Auspuffrohre mit Rauch")
		print(title," | Sterne ",drive.trails.stars.size()," | Rauch ",drive.trails.puffs.size()," | Wolken ",drive.trails.clouds.size())
		if not folder.is_empty():
			await create_timer(0.0).timeout
			after_process(drive,i)
		pedals(0,0,0)
		for j in 196:
			await physics_frame
		check(not car.systems.boosting and drive.trails.stars.is_empty(),title+" Ende")
		if i==3:
			check(not car.shell.get_node("Beacons").visible,"Blaulicht aus")
	airborne(drive)
	airborne_rivals(drive)
	if not drive.fx:
		fx.queue_free()
	drive.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("Nitro | Fehler ",failures)
	quit(1 if failures else 0)
