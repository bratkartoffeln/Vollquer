extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")

func inspect(game: Drive, index: int) -> void:
	var lights := game.town_lights
	var houses := lights.houses
	print(index," sources ",houses.lamps.size()," grid ",houses._grid().get_size())
	check(not houses.lamps.is_empty(),"Lichtquellen")
	check(game.level.paint.get_shader_parameter("houses")==true,"Fenster aktiv")
	if index!=1:
		return
	print("USA ",lights.lanterns.size()," ",lights.signals.size()," ",lights.mines.size()," ",lights.trucks.size())
	check(lights.lanterns.size()==12 and lights.signals.size()==12,"Laternen und Ampeln")
	check(lights.mines.size()==1,"Warnlicht")
	check(lights.trucks.size()==2,"Zwei Sattelzüge")
	var phases := []
	for frame in game.level.layers.frames.get_height():
		game.level.texture_frame = frame
		var fronts := PackedVector4Array()
		lights.project(game.level,Transform3D.IDENTITY,fronts,PackedVector4Array(),PackedVector4Array())
		check(fronts.size()==2,"Lkw-Fronten")
		check(game.level.paint.get_shader_parameter("warning_count")==12,"Seitenleuchten")
		phases.append(game.level.paint.get_shader_parameter("signal_power").x)
	check(phases.has(1.0) and phases.has(0.0),"Blinkphasen")

func run() -> void:
	for mode in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://town-start.cfg")
		var game := Drive.new()
		game.race.save_path = "user://town.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		for index in [1,2,3,5,6]:
			for night in [true,false]:
				game.race.config.set_value("night",str(index),night)
				for mirror in [false,true]:
					check(game.choose(index,mirror),"Karte laden")
					if mode=="eigen" and night:
						inspect(game,index)
					else:
						check(not game.town_lights,"Classic und Tag")
					await process_frame
		game.queue_free()
		await process_frame
	print("Stadt bei Nacht | Fehler ",failures)
	quit(1 if failures else 0)
