extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")

func inspect_island(game: Drive) -> void:
	var island := game.town_lights.island
	var paint := game.level.paint
	var mirror := game.level.reflected
	var view := Transform3D(Basis.from_scale(Vector3(1,0.045/0.021,1)),Vector3.UP*7)
	check(island.pad.size()==8 and island.lamps.size()==8,"Acht Dachleuchten")
	check(island.streets.size()==37 and island.fixtures.size()==37,"26 Ausleger und 11 Lampenköpfe")
	check(island.craft.size()==4 and island.pairs.size()==4,"Vier Hovercrafts")
	check((island.tower.x<0)==mirror and (island.pad[0].x<0)==mirror,"Standorte gespiegelt")
	for time in [0.0,0.75,2.0,3.8,6.1,8.0]:
		game.level.clock = time
		game.rear_lights.project(paint,game.level,view,null,game.trails,0,game.town_lights)
		var centre := view*island.tower
		var left := island.lenses[0].global_position-centre
		var right := island.lenses[1].global_position-centre
		var axis: Vector2 = paint.get_shader_parameter("island_axis")
		check((left+right).length()<0.001 and absf(left.y)<0.001,"Linsen horizontal gegenüber")
		check(Vector2(right.x,right.z).normalized().is_equal_approx(axis),"Strahlachse durch beide Linsen")
		check(island.shaft_box.global_position.is_equal_approx(centre),"Lichtkegel mittig")
		check(island.shaft_box.get_aabb().size.x*0.5>729,"Reichweite bis zum Kartenrand")
		var angle := TAU*float(time)/8
		check(axis.is_equal_approx(Vector2(-cos(angle) if mirror else cos(angle),-sin(angle))),"Drehung mit Spielzeit")
		var lamps: PackedVector4Array = paint.get_shader_parameter("pad_lamps")
		if time==0.0 or time==0.75:
			for i in 8:
				check((lamps[i].w>0.5)==((i%2==0)==(time==0.0)),"Wechselblitz")
	for i in island.streets.size():
		check(island.fixtures[i].position.is_equal_approx(view*island.streets[i]),"Lampenhöhe")
	check(paint.get_shader_parameter("craft_count")==4,"Vier Lichtpaare")
	var before: PackedVector4Array = paint.get_shader_parameter("craft_fronts")
	for actor in island.craft:
		actor.move(3.0,0)
		actor.reset_physics_interpolation()
	island.project(view,3.0)
	var after: PackedVector4Array = paint.get_shader_parameter("craft_fronts")
	for i in 4:
		check(before[i].distance_to(after[i])>20,"Scheinwerfer folgen dem Bug")
		var midpoint: Vector3 = (island.pairs[i].get_child(0).global_position+island.pairs[i].get_child(1).global_position)*0.5
		check(midpoint.distance_to(Vector3(after[i].x,after[i].y,after[i].z))<0.001,"Kegel an den Leuchten")
	island.craft[0].hide()
	island.project(view,3.0)
	check(paint.get_shader_parameter("craft_count")==3 and not island.pairs[0].visible,"Verdecktes Hovercraft")

func inspect(game: Drive, index: int) -> void:
	var lights := game.town_lights
	var houses := lights.houses
	print(index," sources ",houses.lamps.size()," grid ",houses._grid().get_size())
	check(not houses.lamps.is_empty(),"Lichtquellen")
	check(game.level.paint.get_shader_parameter("houses")==true,"Fenster aktiv")
	if index==2:
		inspect_island(game)
	else:
		check(not lights.island,"Inselbeleuchtung nur in der Karibik")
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
