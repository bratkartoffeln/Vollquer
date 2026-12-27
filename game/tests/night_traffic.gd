extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
var game: Drive

func crossing(mirror: bool) -> void:
	check(game.choose(0,mirror),"Kanada laden")
	var lights := game.canada_lights
	var level := game.level
	var paint := level.paint
	check(lights.signals.size()==4 and lights.train.size()==3 and lights.tractor!=null,"Vier Signale, Zug und Traktor")
	var sides := {}
	for tick in 30:
		level.clock = tick/36.0
		level.update_layers()
		game.rear_lights.project(paint,level,Transform3D.IDENTITY,lights,game.trails,tick)
		var count := 4
		for i in game.trails.cones.size():
			if Drive.CanadaLights.Trails.warning_frame(tick,i)>=0:
				count += 1
		check(paint.get_shader_parameter("warning_count")==count,"Blinkphase "+str(tick))
		var signal_light: Vector4 = paint.get_shader_parameter("warnings")[0]
		check(signal_light.w<0 and (signal_light.x>0)==mirror,"Rotes Signal auf richtiger Seite")
		sides[signal_light.x] = true
	check(sides.size()==2,"Beide roten Lampen blinken abwechselnd")
	check(paint.get_shader_parameter("rear_count")==2,"Beide Verkehrsfahrzeuge")
	var fronts: PackedVector4Array = paint.get_shader_parameter("headlights")
	var rear: PackedVector4Array = paint.get_shader_parameter("rear_lamps")
	for i in 2:
		check((fronts[i].x<rear[i].x)==(mirror if i==0 else not mirror),"Fahrtrichtung")
		check(paint.get_shader_parameter("rear_axes")[i].z>0,"Rücklicht")
	for actor in level.actors:
		actor.move(8,0)
		actor.reset_physics_interpolation()
	game.rear_lights.project(paint,level,Transform3D.IDENTITY,lights,game.trails,0)
	for i in 2:
		check(fronts[i].distance_to(paint.get_shader_parameter("headlights")[i])>25,"Front folgt Bewegung")
		check(rear[i].distance_to(paint.get_shader_parameter("rear_lamps")[i])>25,"Heck folgt Bewegung")

func stunts() -> void:
	game.spawn(6)
	var car := game.car
	var paint := game.level.paint
	var start := car.transform
	for angle in [0.0,PI/2,PI,1.5*PI,TAU]:
		car.transform = start
		game.flipping = angle>0 and angle<TAU
		game.jump = Drive.Flight.CREST if angle<TAU else -1
		if game.jump>=0:
			car.position.y += 3
			car.rotation.x = -angle
		else:
			car.squash()
			game._flat_model()
		car.reset_physics_interpolation()
		game.rear_lights.show_on(car.shell,3,game.rear_state())
		game.rear_lights.project(paint,game.level)
		var group := car.shell.get_node("RearLights")
		check(group.get_child(0).is_visible_in_tree() and group.get_child(4).is_visible_in_tree(),"Lampen "+str(angle))
		var front: Vector4 = paint.get_shader_parameter("headlights")[0]
		var rear: Vector4 = paint.get_shader_parameter("rear_lamps")[0]
		var direction := Vector3(rear.x-front.x,0,rear.z-front.z)
		check(direction.dot(start.basis.z)>2.5,"Lichtkegel bleibt in Fahrtrichtung")
		check(absf(front.y-start.origin.y)<1.3 and absf(rear.y-start.origin.y)<1.3,"Licht auf Fahrbahnhöhe")

func run() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant","eigen")
	cfg.save("user://traffic-night-start.cfg")
	game = Drive.new()
	game.race.save_path = "user://traffic-night.cfg"
	root.add_child(game)
	game.race.config.set_value("night","0",true)
	crossing(false)
	crossing(true)
	game.race.config.set_value("night","1",true)
	check(game.choose(1) and not game.canada_lights,"Nur Kanada")
	stunts()
	game.race.config.set_value("night","0",false)
	check(game.choose(0) and not game.canada_lights,"Am Tag aus")
	game.queue_free()
	await process_frame
	print("Nachtverkehr | Fehler ",failures)
	quit(1 if failures else 0)
