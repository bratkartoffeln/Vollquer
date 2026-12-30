extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Coat = preload("../tracks/snow_coat.gd")
const DT := 1.0/36
var game: Drive

func sample(point: Vector3, boost := false) -> void:
	if game.level.reflected:
		point.x = -point.x
	game.car.position = point+Vector3.UP*game.car.height
	game.car.systems.boosting = boost
	game._advance_course(DT,false)

func drive(index: int, mirror: bool) -> void:
	var shell: MeshInstance3D = game.car.shell
	var layer: Coat.Layer = shell.get_meta(&"snow_coat")
	var initial := layer.amount
	var geometry := layer.cap.mesh
	check(initial>0 and initial<1,"Teilweise zugeschneit")
	var coat := game.snow_coat
	var point := Vector3(-39.825,-13.377,-308.76) if index==4 else Vector3(-124.515,4.095,-219.465)
	if index==5:
		for dry in [Vector3(75.255,-12.327,190.035),Vector3(129.72,8.876,-44.79),Vector3(-36.045,-5.327,127.35)]:
			sample(dry)
			sample(dry+Vector3.RIGHT)
		check(layer.amount==initial,"Island – Asphalt, Erde und Gras bleiben trocken")
	else:
		var slope := game.level.route[35]
		var shower := coat._deposit(slope,0.5,DT)
		check(shower>coat._deposit(point,0.5,DT),"Schauer verdichtet den Belag")
	sample(point+Vector3.UP*5)
	sample(point+Vector3.UP*5+Vector3.RIGHT)
	check(layer.amount==initial,"Keine Schneespur aus der Luft oder nach Versetzen")
	for i in 12:
		sample(point+Vector3.RIGHT*(i*0.5-3.0))
	check(layer.amount>initial and layer.amount<initial+0.12,"Lokaler Aufbau auf Schnee")
	var other := Field.vehicle(game.fleet,6)
	game.add_child(other)
	var copy: MeshInstance3D = other.get_child(0)
	coat.mirror(shell,copy)
	var before := layer.amount
	sample(point,true)
	coat.mirror(shell,copy)
	check(layer.amount<before and coat.plume.active.size()==2,"Je ein Ausstoß an Original und Kopie")
	check(copy.get_instance_shader_parameter("snow_cover")==shell.get_instance_shader_parameter("snow_cover"),"Kopie im zweiten Bild")
	other.free()
	for i in 16:
		sample(point,true)
	check(layer.amount==0 and coat.plume.active.size()==2,"Eine Wolke pro Zündung")
	check(not layer.cap.visible,"Nitro räumt auch die Schneedecke ab")
	coat.plume.advance(0.0)
	check(coat.plume.active[0].age==0,"Pause hält die Wolke an")
	coat.plume.advance(0.10)
	coat.plume.advance(0.75)
	check(coat.plume.active.is_empty() and not coat.plume.flakes.get_surface_count(),"Flocken abgeklungen")
	sample(point)
	sample(point,true)
	check(coat.plume.active.is_empty(),"Kein Ausstoß ohne Schnee")
	for i in 600:
		sample(point+Vector3.RIGHT*(1.0 if i%2 else 0.0))
	check(layer.amount==1.0,"Erneuter Aufbau bis zur Sättigung")
	check(layer.cap.visible and layer.cap.mesh==geometry and layer.cap.get_instance_shader_parameter(
			&"snow_cover")==1.0,"Volle Schicht ohne erneuten Meshaufbau")
	print("Schnee ",index," | Spiegel ",mirror," | Beginn ",initial," | nach Fahrt ",before)

func picture(cover: float) -> PackedByteArray:
	var shell := game.car.shell
	game.snow_coat._apply(shell,game.snow_coat.layer_for(shell),cover)
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_data()

func compare() -> void:
	game.hud.hide()
	game.level.hide()
	game.trails.hide()
	game.car.freeze = true
	game.car.reset_physics_interpolation()
	var target := game.car.shell.global_position
	game.camera.position = target+game.car.basis*Vector3(3,5,-5)
	game.camera.look_at(target)
	game.camera.reset_physics_interpolation()
	var bare := await picture(-1)
	var frost := await picture(0)
	var snow := await picture(1)
	check(bare!=frost and frost!=snow,"Scheibenfrost und Pulverschnee getrennt sichtbar")
	check(await picture(0)==frost,"Pulverschnee entfernt, Scheibenfrost bleibt")
	game.level.show()

func mountain(mirror: bool) -> void:
	var layout := preload("../classic/germany/course.gd").new()
	check(game.choose(7,mirror),"Autobahnland laden")
	var coat := game.snow_coat
	var layer := coat.layer_for(game.car.shell)
	check(layer.amount==0 and coat.cover(layer.amount)<0,"Kein Frost beim Autobahnstart")
	check(not layer.cap and coat.jobs.is_empty(),"Trockener Start ohne Schneegeometrie oder Hintergrundarbeit")
	if not mirror:
		check(not game.car.shell.mesh.has_meta(&"packed_snow_mesh"),"Erste Bergfahrt ohne vorbereitete Dachform")
	var sheltered := layout.frame(3980).origin
	if mirror:
		sheltered.x *= -1
	check(coat._deposit(sheltered,.5,DT)==0,"Kein Neuschnee im Burgtunnel")
	for d in range(4270,4420):
		sample(layout.frame(d).origin)
	# The synthetic drive above runs without waiting for any real frames.
	for job in coat.jobs.values():
		job.join()
	sample(layout.frame(4419).origin)
	check(layer.amount>.7 and layer.cap and layer.cap.visible,"Schnee sammelt sich im Burghof")
	check(not layer.pending and coat.jobs.is_empty(),"Schneeauftrag vollständig abgeholt")
	sample(layout.frame(4420).origin,true)
	check(coat.plume.active.size()==1,"Nitro wirbelt Burgschnee auf")
	var before := layer.amount
	for d in range(4421,4870):
		sample(layout.frame(d).origin)
	check(layer.amount<before,"Bergregen taut die Schicht ab")
	for d in range(4870,5260):
		sample(layout.frame(d).origin)
	check(layer.amount==0 and not layer.cap.visible,"Im Tal wieder schneefrei")

func run() -> void:
	for mode in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://snow-coat-start.cfg")
		game = Drive.new()
		game.race.save_path = "user://snow-coat.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		if mode=="eigen":
			for mirror in [false,true]:
				mountain(mirror)
		for index in [4,5,0,1,2,3,6]:
			if mode=="classic" or index not in [4,5]:
				check(game.choose(index) and not game.snow_coat,"Ohne Schneebelag "+mode+str(index))
				check(not game.car.shell.has_meta(&"snow_coat"),"Keine Restschicht beim Streckenwechsel")
				continue
			for mirror in [false,true]:
				game.race.config.set_value("night",str(index),mirror)
				check(game.choose(index,mirror) and game.snow_coat!=null,"Winterstrecke")
				for id in 11:
					game.spawn(id+3)
					check(game.car.shell.has_meta(&"snow_coat"),"Fahrzeug "+str(id))
					var layer := game.snow_coat.layer_for(game.car.shell)
					check(layer.cap!=null and layer.cap.visible,"Schneedecke "+str(id))
					if layer.cap:
						var data := layer.cap.mesh.surface_get_arrays(0)
						var depth := 0.0
						for uv in data[Mesh.ARRAY_TEX_UV]:
							depth = maxf(depth,uv.x)
						check(depth>0.20 and depth<=Coat.PackedSnow.DEPTH,"Schneehöhe "+str(id))
					check(not game.car.wheels[0].has_meta(&"snow_coat"),"Reifen bleiben frei")
				drive(index,mirror)
				if DisplayServer.get_name()!="headless":
					game.spawn(10 if index==4 else 3)
					await compare()
		if mode=="eigen":
			game.variants.extras.weather = "snow"
			check(game.choose(2) and game.snow_coat!=null,"Schneevorgabe auf der Insel")
			var fresh := game.snow_coat.layer_for(game.car.shell)
			check(fresh.amount==0 and not fresh.cap,"Erst bei Niederschlag verschneit")
			for i in 60:
				sample(game.level.route[0]+Vector3.RIGHT*(i%2))
			check(fresh.amount>0.1,"Auch künstlich gewählter Schneefall bleibt liegen")
		game.queue_free()
		await process_frame
	if DisplayServer.get_name()!="headless":
		await create_timer(0.5).timeout
	print("Fahrzeugschnee | Fehler ",failures)
	quit(1 if failures else 0)
