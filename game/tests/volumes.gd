extends "res://tests/mist.gd"
## Exercise the same render queue on every course, even without a GPU.
const Volume = preload("../tracks/volume_smoke.gd")

func inspect_volumes(index: int, night: bool) -> void:
	var t := drive.trails
	var v := t.volume
	var camera := drive.camera
	var at := drive.car.position
	t.terrain = Transform3D.IDENTITY
	check(v.night==night and v.course==index,"Licht und Kurs")
	check(v.multimesh.visible_instance_count==0,"Leere Warteschlange beim Wechsel")
	camera.position = at+Vector3(0,8,12)
	camera.look_at(at)
	t.show_smoke = true
	t.last[0] = at
	t.wheel_cloud(0,at,0,0,0)
	var state := t.random.state
	t.gather_volumes(camera)
	check(t.random.state==state,"Keine neuen Zufallszahlen beim Zeichnen")
	check(v.entries.size()==1,"Reifenqualm")
	if not v.entries.is_empty():
		var item := v.entries[0]
		var expected: Color = (Volume.NIGHT if night else Volume.DAY)[Volume.TYRE]
		check(item.tint.b==expected.b and item.tint.a>0,"Reifenfarbe")
		check(item.pose.basis.determinant()>0,"Räumliche Ausdehnung")
		v.begin(camera)
		v.puff(Volume.TYRE,at+camera.basis.x*60,1,0.5,at)
		check(v.entries.is_empty(),"Qualm außerhalb des Sichtfelds")
		v.puff(Volume.TYRE,at,1,0.5,at)
		v.puff(Volume.MIST,at-camera.basis.z*5,1,0.5,at)
		v.finish()
		check(v.entries.size()==2 and v.entries[1]==item and v.entries[0]!=item,"Wiederverwendete Einträge bleiben tiefensortiert")
		var mark := preload("../tracks/trails.gd").Mark.new()
		mark.radius = 1.0
		var planes: Array[Plane] = [Plane(Vector3.RIGHT,0)]
		check(mark.outside(Vector3(3,0,0),2,planes) and not mark.outside(Vector3(1,0,0),2,planes),
				"Reifenspuren am Bildrand bleiben sichtbar")
	t.show_smoke = false
	t.gather_volumes(camera)
	check(v.multimesh.visible_instance_count==0,"Reifenqualm aus")
	t.clear()
	t.show_smoke = true
	var pool := t.explosions
	for kind in [pool.DARK,pool.DUST,pool.EMBER]:
		pool._sprite(kind,at,Vector3.ZERO,100,2,409,19)
	t.gather_volumes(camera)
	check(v.entries.size()==2,"Explosionsrauch und Staub ohne Funken")
	t.show_smoke = false
	t.gather_volumes(camera)
	check(v.entries.size()==1,"Staub aus, dunkler Explosionsrauch bleibt")
	t.clear()
	var sim := drive.weather.mist
	for source in sim.sources:
		sim.clouds.clear()
		var puff := sim.emit(source)
		sim.clouds.append(puff)
		camera.position = puff.point()+Vector3(0,8,12)
		for smoke in [false,true]:
			t.show_smoke = smoke
			t.gather_volumes(camera)
			check(v.entries.size()==int(puff.visible(smoke)),"Quelle %d auf Kurs %d" % [source.kind,index])
	sim.clear()
	var weather := drive.weather
	weather.enabled = true
	for vent in weather.vents:
		vent.show()
		weather.frame = 6
		weather.plumes.append(Drive.Weather.Plume.new(vent,0,vent.position,weather.random))
		camera.position = vent.position+Vector3(0,8,12)
		t.gather_volumes(camera)
		check(v.entries.size()==1,"Geysir")
		weather.plumes.clear()

func tyre_waves(view: Transform3D) -> void:
	var trails := drive.trails
	var wake := trails.wake
	var level := drive.level
	var ford := Vector3(-199.845,-39.417,182.52)
	if level.reflected:
		ford.x = -ford.x
	var step := Vector3.RIGHT*0.25
	var dt := 1.0/36
	trails.show_marks = true
	drive.spawn(11) # Smoke has two rear axles.
	drive.car.basis = Basis.IDENTITY
	var shell := drive.car.shell
	level.clock = 3.0
	drive._coat(shell,ford,true,false,dt)
	drive._coat(shell,ford,true,false,dt)
	drive._coat(shell,ford-step,false,false,dt)
	check(wake.rings.is_empty(),"Keine Reifenwellen im Stand oder im Sprung")
	drive._coat(shell,ford,true,false,dt)
	check(wake.rings.size()==6,"Sechs Reifen am Wasserspiegel")
	for ring in wake.rings:
		check(wake.ripples.area.has_point(Vector2(ring.x,ring.y)) and ring.w>0,"Welle in der Furt")
	wake.project(3.0,view,false)
	check(wake.visible and wake.shade.get_shader_parameter("tyre_waves"),"Wellen ohne Hovercraft")
	var camera := drive.camera
	camera.position = view*ford+Vector3.UP*30
	camera.look_at(camera.position+Vector3.UP,Vector3.BACK)
	wake.project(3.0,view,false,null,true,camera.get_frustum())
	check(not wake.visible and wake.rings.size()==6,"Wellen unter der Kamera nur simulieren")
	camera.look_at(view*ford,Vector3.BACK)
	wake.project(3.0,view,false,null,true,camera.get_frustum())
	check(wake.visible,"Wellen wieder im Bild")
	wake.project(3.1,view,true)
	check(not wake.visible,"Keine Reifenwellen in der Übersicht")
	drive._coat(shell,level.route[0],true,false,dt)
	drive._coat(shell,level.route[0]+step,true,false,dt)
	check(wake.rings.size()==6,"Keine Verbindung beim Versetzen oder auf Asphalt")
	wake.project(3.3,view,false)
	check(wake.visible,"Spur nach der Ausfahrt")
	wake.project(3.0+wake.LIFE+dt,view,false)
	check(not wake.visible and wake.rings.is_empty(),"Wellen abgeklungen")
	trails.show_marks = false
	drive._coat(shell,ford,true,false,dt)
	drive._coat(shell,ford-step,true,false,dt)
	check(wake.rings.is_empty(),"Reifenspuren deaktiviert")
	trails.show_marks = true

func inspect_wake(night: bool) -> void:
	var trails := drive.trails
	var wake := trails.wake
	var camera := drive.camera
	var volume := trails.volume
	var view := Transform3D(Basis.from_scale(Vector3(1,0.045/0.021,1)),Vector3.UP*17)
	var state := trails.random.state
	check(wake.craft.size()==4 and wake.mesh.get_surface_count()==1,"Vier Hovercrafts und Wasserfläche")
	check(wake.shade.get_shader_parameter("wake_night")==night,"Schaum bei Tag und Nacht")
	trails.terrain = view
	trails.show_smoke = true
	for actor in wake.craft:
		actor.move(2.5,0)
		actor.reset_physics_interpolation()
		actor.hide()
	await physics_frame
	await physics_frame
	for actor in wake.craft:
		actor.show()
		wake.project(2.5,view,false)
		check(wake.hulls.size()==1 and wake.shade.get_shader_parameter("wake_count")==1,"Nur sichtbares Luftkissen")
		var hull := wake.hulls[0]
		var at := view*hull.origin
		camera.position = at+Vector3(0,20,20)
		camera.look_at(at)
		check(wake._wet(hull.origin) and absf(hull.origin.y+39.459)<0.001,"Wasser an der Schürze")
		var motion := actor.route_position(78)-actor.route_position(72)
		check(hull.basis.z.dot(motion.normalized())< -0.99,"Heck entgegen Fahrtrichtung")
		var poses: PackedVector4Array = wake.shade.get_shader_parameter("wake_hulls")
		check(poses[0]==Vector4(at.x,at.z,hull.basis.z.x,hull.basis.z.z),"Schaum am Rumpf")
		trails.gather_volumes(camera)
		var skirt := false
		var stern := false
		var colour: Color = (Volume.NIGHT if night else Volume.DAY)[Volume.SPRAY]
		for item in volume.entries:
			var behind := (item.pose.origin-at).dot(hull.basis.z)
			skirt = skirt or absf(behind)<3
			stern = stern or behind>8
			check(item.tint.b==colour.b and item.pose.origin.y>at.y,"Gischt über dem Wasser")
		check(skirt and stern,"Nebel an der Schürze und in der Heckspur")
		var spray := ImmediateMesh.new()
		wake.spray(spray,trails.rubber,camera,view)
		check(spray.get_surface_count()==1,"Wassertropfen")
		camera.look_at(camera.position+(camera.position-at))
		wake.project(2.5,view,false,null,true,camera.get_frustum())
		check(not wake.visible and wake.hulls.is_empty(),"Abgewandte Kamera ohne Schaum und Gischt")
		actor.hide()
	var sign_x := -1.0 if drive.level.reflected else 1.0
	check(wake._wet(Vector3(-204*sign_x,0,184)),"Wasser in der Furt")
	check(wake._wet(Vector3(-196*sign_x,0,280)),"Gischt auf der verlängerten Anfahrt")
	check(wake._wet(Vector3(-226*sign_x,0,-25)),"Gischt auf der verlängerten Ausfahrt")
	check(not wake._wet(Vector3(-175*sign_x,0,174)),"Keine Gischt auf der Straße")
	tyre_waves(view)
	for actor in wake.craft:
		actor.show()
	wake.project(2.5,view,true)
	trails.gather_volumes(camera)
	check(not wake.visible and volume.entries.is_empty(),"Keine Gischt in der Übersicht")
	check(trails.random.state==state,"Keine Zufallszahlen aus dem Rennen")

func inspect_falls(index: int, night: bool) -> void:
	var trails := drive.trails
	var falls := trails.falls
	var expected := [1,0,0,10,0,2,0]
	check((falls!=null)==(expected[index]>0),"Wasserfälle auf Kurs "+str(index))
	if not falls:
		return
	check(falls.edges.size()==expected[index],"Alle Aufprallkanten auf Kurs "+str(index))
	var state := trails.random.state
	var camera := drive.camera
	var view := Transform3D(Basis.from_scale(Vector3(1,0.045/0.021,1)),Vector3.UP*17)
	var colour: Color = (Volume.NIGHT if night else Volume.DAY)[Volume.SPRAY]
	var crossings := 0
	for edge in falls.edges:
		if edge.strength<1:
			crossings += 1
		var at := view*edge.centre
		camera.position = at+edge.flow*12+Vector3.UP*5
		camera.look_at(at)
		trails.show_smoke = true
		falls.project(camera,view,3.0,false)
		check(edge.visible and edge.position.is_equal_approx(at),"Gischt vor der Kamera")
		check((edge.curtain!=null)==(index==5),"Räumliche Wasserbahn nur auf Cape Thor")
		if edge.curtain:
			var sheet := edge.curtain
			check(sheet.visible and sheet.transform==view,"Wasserfall folgt der Geländeprojektion")
			var bounds := sheet.get_aabb()
			check(bounds.position.y<edge.centre.y and bounds.size.y>24.0,"Quelle bis unter den Wasserspiegel")
			check((bounds.get_center().x<0)!=drive.level.reflected,"Wasserfall auf der richtigen Talseite")
			check(falls.water.get_shader_parameter("night")==night,"Tageszeit am Wasserfall")
			falls.project(camera,view,3.0+1.0/60,false)
			check(is_equal_approx(falls.water.get_shader_parameter("clock"),3.0+1.0/60),
					"Zwischenbild innerhalb des ersten Viertelsekundentakts")
		check(edge.multimesh.instance_count>0 and edge.multimesh.use_custom_data,"Wassertropfen am Wasserfall")
		check(edge.basis.x.is_equal_approx(view.basis*edge.span),"Gischt entlang der Aufprallkante")
		trails.gather_volumes(camera)
		var spray := false
		for item in trails.volume.entries:
			var offset := item.pose.origin-at
			if offset.length()<4 and offset.y>0 and offset.dot(edge.flow)>0 and item.tint.b==colour.b:
				spray = true
		check(spray,"Sprühnebel am Fuß des Wasserfalls")
		falls.project(camera,view,3.1,false)
		check(is_equal_approx(falls.paint.get_shader_parameter("clock"),3.1),"Spritzer folgen der Rennzeit")
		if edge.curtain:
			var middle := view*edge.curtain.get_aabb().get_center()
			camera.position = middle+edge.flow*9.0
			camera.look_at(middle)
			falls.project(camera,view,3.1,false)
			check(edge.curtain.visible and not edge.visible,"Wasser läuft auch bei verdecktem Becken")
		if index==5 and absf(edge.centre.x)<200:
			var road := view*drive.level.route[27]
			camera.position = road+Vector3.UP*18
			camera.look_at(at)
			falls.project(camera,view,3.1,false)
			trails.gather_volumes(camera)
			check(camera.position.distance_to(at)>80 and edge.visible and not trails.volume.entries.is_empty(),
					"Gischt im tiefen isländischen Becken")
	check(crossings==(4 if index==3 else 0),"Flache Gischt an den vier Querungen")
	trails.show_smoke = false
	trails.gather_volumes(camera)
	check(trails.volume.entries.is_empty(),"Sprühnebel ausgeschaltet")
	falls.project(camera,view,3.2,true)
	for edge in falls.edges:
		check(not edge.visible,"Keine Gischt in der Übersicht")
		check(not edge.curtain or not edge.curtain.visible,"Keine Wasserbahn bei ausgeblendeten Effekten")
	camera.position = Vector3.UP*500
	falls.project(camera,view,3.2,false)
	for edge in falls.edges:
		check(not edge.visible,"Entfernte Wasserfälle ausgeblendet")
	check(trails.random.state==state,"Gischt unabhängig vom Rennzufall")

func run() -> void:
	var cfg := ConfigFile.new()
	for mode in ["classic","eigen"]:
		cfg.set_value("start","variant",mode)
		cfg.save("user://volumes-start.cfg")
		drive = Drive.new()
		drive.race.save_path = "user://volumes.cfg"
		root.add_child(drive)
		drive.set_physics_process(false)
		drive.set_process(false)
		for i in 7:
			if mode=="classic":
				check(drive.choose(i) and not drive.trails.volume and not drive.trails.wake and not drive.trails.falls,"Classic")
				check(not drive.trails.cone_glow,"Classic nutzt die Palettenüberlagerung für Blinkhütchen")
				continue
			for night in [false,true]:
				drive.race.config.set_value("night",str(i),night)
				for mirror in [false,true]:
					check(drive.choose(i,mirror),"Strecke")
					check((drive.trails.cone_glow!=null)==(i in [0,2,6]),"Blinkhütchen vor dem Nebel auf Kurs "+str(i))
					check((drive.trails.wake!=null)==(i==2),"Gischt nur auf der Insel")
					inspect_volumes(i,night)
					inspect_falls(i,night)
					if i==2:
						await inspect_wake(night)
		drive.queue_free()
		await process_frame
	print("Rauchvolumen | Fehler ",failures)
	quit(1 if failures else 0)
