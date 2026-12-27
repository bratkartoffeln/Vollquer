extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
var original := PackedVector4Array()

func inspect(lights: Drive.AustriaLights, mirror: bool) -> void:
	var lamps := lights.houses.lamps
	check(lights.lanterns.size()==25 and lights.get_child_count()==25,"Alle Laternen")
	check(lamps.size()-lights.lanterns.size()==146,"Fenster")
	check(lights.cabins.size()==2,"Beide Gondeln")
	var grid := lights.houses._grid()
	var stride := grid.get_width()/grid.get_height()
	for i in lamps.size():
		var lamp := lamps[i]
		var cell := Vector2i((Vector2(lamp.x,lamp.z)/16).floor())+Vector2i.ONE*(grid.get_height()/2)
		var base := Vector2i(cell.x*stride,cell.y)
		var found := false
		for j in int(grid.get_pixelv(base).r):
			var entry := grid.get_pixel(base.x+2*j+1,base.y)
			if Vector4(entry.r,entry.g,entry.b,entry.a).is_equal_approx(lamp):
				found = true
				break
		check(found,"Quelle im Lichtraster")
		if mirror and i<original.size():
			var a := original[i]
			check(Vector3(-a.x,a.y,a.z).distance_to(Vector3(lamp.x,lamp.y,lamp.z))<0.001,"Spiegelung")
	original = lamps
	var mask := lights.houses._mask(lights.paint.get_shader_parameter("atlas").get_image())
	var tile := Vector2i(0,4)*64
	check(mask.get_pixelv(tile+Vector2i(29,39)).r>0.75,"Glas")
	check(mask.get_pixelv(tile+Vector2i(32,39)).r==0,"Fensterkreuz")
	check(mask.get_pixel(645,460).r>0.7 and mask.get_pixel(645,490).r==0,"Nur Gondelglas")
	var view := Transform3D(Basis.from_scale(Vector3(1,2,1)),Vector3.UP*7)
	lights.project(view,false)
	for i in lights.lanterns.size():
		check(lights.get_child(i).position.is_equal_approx(view*lights.lanterns[i]),"Höhe der Laterne")
	var before: PackedVector4Array = lights.paint.get_shader_parameter("cabins")
	for cabin in lights.cabins:
		cabin.move(4.0,1.0/36)
		cabin.reset_physics_interpolation()
	lights.project(view,false)
	var after: PackedVector4Array = lights.paint.get_shader_parameter("cabins")
	for i in lights.cabins.size():
		check(before[i].distance_to(after[i])>1 and after[i].w==1,"Mitfahrende Lichtquelle")
	lights.project(view,true)
	check(not lights.visible,"Übersicht ohne Lichtkränze")

func run() -> void:
	for mode in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://alps-start.cfg")
		var game := Drive.new()
		game.race.save_path = "user://alps.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		for night in [true,false]:
			game.race.config.set_value("night","4",night)
			for mirror in [false,true]:
				check(game.choose(4,mirror),"Österreich laden")
				if mode=="eigen" and night:
					inspect(game.austria_lights,mirror)
				else:
					check(not game.austria_lights and game.level.paint.get_shader_parameter("houses")!=true,"Classic und Tag")
		game.queue_free()
		await process_frame
	print("Österreich bei Nacht | Fehler ",failures)
	quit(1 if failures else 0)
