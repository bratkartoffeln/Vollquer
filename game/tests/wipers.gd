extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Blades = preload("../tracks/wipers.gd")
const DT := 1.0/36
var game: Drive

func model(id: int) -> void:
	game.spawn(id+3)
	var shell := game.car.shell as MeshInstance3D
	var blades := shell.get_node("Wipers") as Blades
	var rig := blades.rig
	var rear := id not in [2,8]
	check(rig.front.normal.z<0 and rig.front.stride!=0,"Frontscheibe %d" % id)
	check((rig.rear!=null)==rear,"Heckscheibe %d" % id)
	if rear:
		check(rig.rear.normal.z>0 and (rig.rear.stride!=0)==(id in [5,6]),"Heckteilung %d" % id)
	check(blades.get_blend_shape_count()==rig.STEPS,"Wischbewegung %d" % id)
	check(not game.fleet.meshes[id*5].has_meta(&"wiper_mesh"),"Originalmesh %d" % id)
	var copy := Field.vehicle(game.fleet,id)
	game.add_child(copy)
	var other := copy.get_child(0).get_node("Wipers") as Blades
	check(blades.mesh==other.mesh and other.phase==0,"Gemeinsame Geometrie, getrennte Bewegung")
	var road := game.mud_coat.layer_for(shell)
	road.previous = Vector3.ZERO
	blades.advance(road,-1,0,DT)
	check(blades.elapsed<0,"Trocken geparkt")
	road.apply(shell,Vector2(0.65,0.28))
	for tick in 12:
		blades.advance(road,-1,0,DT)
	check(blades.phase>0.4 and blades.phase<0.7 and blades.phase==blades.cleared,"Belag startet Wischer")
	game.mirror_coats(shell,copy.get_child(0))
	check(other.phase==blades.phase and other.cleared==blades.cleared,"Wischspuren im Splitscreen")
	for tick in 40:
		blades.advance(road,-1,0,DT)
	check(blades.phase==0 and blades.cleared==1 and other.phase>0,"Rücklauf und unabhängige Spuren")
	for i in rig.STEPS:
		check(blades.get_blend_shape_value(i)==0,"Ruhelage %d" % i)
	road.apply(shell,Vector2.ZERO)
	blades.advance(road,-1,0,DT)
	check(blades.cleared==0,"Saubere Scheibe")
	road.raining = true
	blades.advance(road,-1,0,DT)
	check(blades.phase>0,"Regen startet Wischer")
	copy.free()

func picture() -> PackedByteArray:
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_data()

func rendered() -> void:
	# Compare the same parked arm before and after the pass. A moving
	# mesh alone must not be enough to pass the glass test.
	game.hud.hide()
	game.level.hide()
	game.trails.hide()
	game.car.freeze = true
	game.car.reset_physics_interpolation()
	var shell := game.car.shell as MeshInstance3D
	var blades := shell.get_node("Wipers") as Blades
	var ash := game.ash_coat.layer_for(shell)
	for z in [-1,1]:
		game.camera.position = shell.global_position+game.car.basis*Vector3(0,2.4,4*z)
		game.camera.look_at(shell.global_position)
		game.camera.reset_physics_interpolation()
		var clean := await picture()
		for kind in 3:
			ash.apply(shell,0.8 if kind==0 else 0.0)
			ash.road.apply(shell,Vector2.ONE if kind==1 else Vector2.ZERO)
			shell.set_instance_shader_parameter("snow_cover",0.9 if kind==2 else -1.0)
			blades.pose(0,0)
			var covered := await picture()
			blades.pose(0,1)
			var wiped := await picture()
			check(covered!=wiped and wiped!=clean,"Wischbogen und Rand, Belag %d, Seite %d" % [kind,z])
		shell.set_instance_shader_parameter("snow_cover",-1.0)
		blades.pose(0,0)
		check(await picture()==clean,"Reinigung bis zum ursprünglichen Lack")

func run() -> void:
	for mode in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://wipers-start.cfg")
		game = Drive.new()
		game.race.save_path = "user://wipers.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		game.choose(0)
		if mode=="classic":
			check(not game.car.shell.has_node("Wipers"),"Classic")
		else:
			for i in 11:
				model(i)
			game.choose(4)
			game.spawn(10)
			var blades := game.car.shell.get_node("Wipers") as Blades
			game._advance_coats(DT)
			check(blades.phase>0,"Schnee startet Wischer")
			game.car.systems.boosting = true
			for i in 55:
				game._advance_coats(DT)
			check(blades.cleared==1 and game.snow_coat.layer_for(game.car.shell).amount==0,
					"Nitro lässt die Bögen im Scheibenfrost stehen")
			if DisplayServer.get_name()!="headless":
				game.choose(0)
				game.spawn(10)
				await rendered()
		game.queue_free()
		await process_frame
	print("Scheibenwischer | Fehler ",failures)
	quit(1 if failures else 0)
