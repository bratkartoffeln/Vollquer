extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const COUNTS := [12,0,0,56,45,36,0]
var original: Array[Transform3D] = []

func inspect(game: Drive, mirror: bool, dark: bool) -> void:
	var fog := game.alpine_fog
	check(fog.panels.size()==COUNTS[fog.course] and fog.night==dark,"Nebelvolumen auf Karte %d" % fog.course)
	check(game.level.shade.get_shader_parameter("alpine_fog")==true,"Alte Flächen ausgeblendet")
	var view := Transform3D(Basis.from_scale(Vector3(1,0.045/0.021,1)),Vector3.UP*8)
	for i in fog.panels.size():
		var panel := fog.panels[i]
		var at := view*panel.origin
		if mirror and i<original.size():
			var p := original[i].origin
			check(panel.origin.distance_to(Vector3(-p.x,p.y,p.z))<0.001,"Gespiegelte Lage")
		check(panel.basis.determinant()>1,"Volumen mit positiver Orientierung")
		game.camera.position = at+Vector3(0,20,10)
		game.camera.look_at(at)
		fog.project(game.camera,view,3,false)
		var found := false
		for entry in fog.entries:
			if entry.pose.origin.is_equal_approx(at):
				found = true
				check(entry.pose.basis.y.length()==panel.basis.y.length(),"Konstante Dicke")
				check((entry.tint.r<0.7)==dark,"Farbtemperatur")
		check(found,"Volumen an Originalposition")
	original = fog.panels
	var wind: Vector3 = fog.paint.get_shader_parameter("wind")
	view.origin.y += 5
	fog.project(game.camera,view,3,false)
	var shifted: Vector3 = fog.paint.get_shader_parameter("wind")
	check(shifted.is_equal_approx(wind-Vector3.UP*5),"Höhenversatz ausgeglichen")
	fog.project(game.camera,view,6,false)
	check(fog.paint.get_shader_parameter("wind")!=shifted,"Wind folgt Spieluhr")
	var last: Vector3 = fog.paint.get_shader_parameter("wind")
	# Isolate one patch to keep other banks out of the reversed view.
	fog.panels = [original.back()]
	var heading := game.camera.basis
	game.camera.look_at(game.camera.position+Vector3(0,20,10))
	fog.project(game.camera,view,9,false)
	check(not fog.visible and fog.multimesh.visible_instance_count==0,"Kein Nebel hinter der Kamera")
	check(fog.paint.get_shader_parameter("wind")==last,"Wind ruht außerhalb des Bilds")
	game.camera.basis = heading
	fog.project(game.camera,view,12,false)
	check(fog.visible and fog.paint.get_shader_parameter("wind")!=last,"Nebel folgt nach dem Schwenk wieder der Spieluhr")
	fog.panels = original
	fog.project(game.camera,view,6,true)
	check(not fog.visible,"Übersicht frei")

func run() -> void:
	for mode in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://fog-start.cfg")
		var game := Drive.new()
		game.race.save_path = "user://fog.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		for index in COUNTS.size():
			for dark in [false,true]:
				game.race.config.set_value("night",str(index),dark)
				for mirror in [false,true]:
					check(game.choose(index,mirror),"Strecke laden")
					if mode=="eigen" and COUNTS[index]>0:
						inspect(game,mirror,dark)
					else:
						check(not game.alpine_fog and game.level.shade.get_shader_parameter("alpine_fog")!=true,"Originaldarstellung")
					await process_frame
		game.queue_free()
		await process_frame
	print("Höhennebel | Fehler ",failures)
	quit(1 if failures else 0)
