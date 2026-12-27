extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
var game: Drive

var original := PackedVector4Array()

func windows(mirror: bool) -> void:
	var houses := game.canada_lights.houses
	var paint := game.level.paint
	check(paint.get_shader_parameter("houses")==true,"Fenster eingeschaltet")
	check(houses.lamps.size()==82 and houses.panes.size()==82,"Fenster auf den Fassaden")
	if mirror:
		check(original.size()==houses.lamps.size(),"Anzahl gespiegelter Fenster")
		for i in mini(original.size(),houses.lamps.size()):
			var a := original[i]
			var b := houses.lamps[i]
			check(Vector3(-a.x,a.y,a.z).distance_to(Vector3(b.x,b.y,b.z))<0.001,"Gespiegeltes Fenster")
			check(absf(cos(a.w)+cos(b.w))<0.001 and absf(sin(a.w)-sin(b.w))<0.001,"Lichtrichtung")
		return
	original = houses.lamps
	var mask := houses._mask(paint.get_shader_parameter("atlas").get_image())
	var tile := Vector2i(13,5)*64
	check(mask.get_pixelv(tile+Vector2i(25,15)).r>0.75,"Glas leuchtet")
	check(mask.get_pixelv(tile+Vector2i(30,15)).r==0,"Fenstersprosse ausgespart")
	check(mask.get_pixelv(tile+Vector2i(5,45)).r==0,"Holzwand dunkel")
	var grid := houses._grid()
	var stride := grid.get_width()/houses.SIDE
	for lamp in original:
		var outside := Vector2(lamp.x,lamp.z)+Vector2(cos(lamp.w),sin(lamp.w))*5
		var cell := Vector2i((outside/houses.CELL).floor())+Vector2i.ONE*(houses.SIDE/2)
		var base := Vector2i(cell.x*stride,cell.y)
		var found := false
		for i in int(grid.get_pixelv(base).r):
			var entry := grid.get_pixel(base.x+2*i+1,base.y)
			if Vector4(entry.r,entry.g,entry.b,entry.a).is_equal_approx(lamp):
				found = true
				break
		check(found,"Licht vor dem Fenster")

func crossing(mirror: bool) -> void:
	check(game.choose(0,mirror),"Kanada laden")
	windows(mirror)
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
	check(game.level.paint.get_shader_parameter("houses")!=true,"Keine Fensterbeleuchtung am Tag")
	game.queue_free()
	await process_frame
	print("Nachtverkehr | Fehler ",failures)
	quit(1 if failures else 0)
