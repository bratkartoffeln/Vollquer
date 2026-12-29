extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
var game: Drive

func inspect(part: MeshInstance3D, eigen: bool) -> void:
	if eigen:
		check(part.material_override==game.level.paint,"Gemeinsame Lichtquellen")
		check(part.get_instance_shader_parameter("vehicle")==true,"Fahrzeugkoordinaten")
	else:
		check(part.material_override is StandardMaterial3D,"Classic-Lack")

func run() -> void:
	for mode in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://vehicle-light-start.cfg")
		game = Drive.new()
		game.race.save_path = "user://vehicle-light.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		for index in 7:
			game.race.config.set_value("night",str(index),true)
			check(game.choose(index,index%2==1),"Kurs")
			inspect(game.car.shell,mode=="eigen")
			for model in 11:
				var rival := Field.vehicle(game.fleet,model)
				for part: Node3D in rival.get_children():
					if part is MeshInstance3D:
						inspect(part,mode=="eigen")
						if not part.has_meta("stacks"):
							continue
					else:
						check(mode=="eigen" and model==8 and part.get_child_count()==2,"Drehbare Doppelachse")
					for detail in part.get_children():
						inspect(detail,mode=="eigen")
				rival.free()
			var tandem := game.fleet.tandem(43)
			for tyre in tandem.get_children():
				inspect(tyre,mode=="eigen")
			tandem.free()
		if mode=="eigen" and DisplayServer.get_name()!="headless":
			await pictures()
		game.queue_free()
		await process_frame
	if DisplayServer.get_name()!="headless":
		# Allow asynchronous resource loading from the last course to finish.
		OS.delay_msec(350)
		await process_frame
	print("Fahrzeuglicht | Fehler ",failures)
	quit(1 if failures else 0)

func capture_car(label: String) -> PackedByteArray:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	image.resize(480,270)
	if not folder.is_empty():
		image.save_png(folder.path_join(label+".png"))
	return image.get_data()

func pictures() -> void:
	# Hide the terrain and luminous sprites. Only the receiver can change.
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
	game.choose(4)
	game.level.hide()
	game.hud.hide()
	game.trails.hide()
	game.car.hide()
	var car := Field.vehicle(game.fleet,3)
	game.add_child(car)
	var paint := game.level.paint
	# The synthetic rig combines the volcano, lighthouse and village on
	# one stationary car. No single race material contains all three.
	paint.shader = game.Level.TERRAIN
	var point := game.austria_lights.lanterns[0]
	point.y -= 2.4
	car.position = point
	game.camera.position = point+Vector3(4,5,7)
	game.camera.look_at(point+Vector3.UP)
	game.camera.reset_physics_interpolation()
	car.reset_physics_interpolation()
	paint.set_shader_parameter("houses",false)
	paint.set_shader_parameter("elevation",Vector2(1,0))
	paint.set_shader_parameter("cutaway",true)
	paint.set_shader_parameter("driver",point)
	var base := await capture_car("ambient")
	for label in ["lantern","window","campfire","brazier","flow","cabins","headlights","tail","brake","reverse","blue","signal","cone","explosion","nitro","recovery","crater","ball"]:
		var pos := Vector4(point.x,point.y+1,point.z,1)
		var key := ""
		var count := ""
		var size := 0
		match label:
			"lantern","window","campfire","brazier","flow","cabins":
				paint.set_shader_parameter("houses",true)
				if label!="lantern":
					# Isolate one source in the same grid as the Austrian village.
					var houses := game.austria_lights.houses
					houses.lamps.clear()
					houses.panes.clear()
					if label in ["campfire","brazier"]:
						houses.lamps.append(Vector4(point.x+3,point.y+0.5,point.z,13 if label=="campfire" else 17))
						houses.panes.append(Rect2())
						paint.set_shader_parameter("campfire_power",Vector4.ONE)
					if label=="flow":
						houses.lamps.append(Vector4(point.x+3,point.y+0.5,point.z,21))
						houses.panes.append(Rect2())
					if label=="window":
						houses.lamps.append(Vector4(point.x+3,point.y+2.5,point.z,PI))
						houses.panes.append(Rect2(27,293,11,16))
					paint.set_shader_parameter("window_grid",ImageTexture.create_from_image(houses._grid()))
				if label=="cabins":
					pos.y += 3
					paint.set_shader_parameter("cabins",PackedVector4Array([pos,Vector4.ZERO]))
			"headlights","tail","brake","reverse":
				var red := 0.59 if label=="tail" else float(label=="brake")
				var axis := Vector4(0,-1,red,float(label=="reverse"))
				var axes := PackedVector4Array([axis])
				axes.resize(8)
				paint.set_shader_parameter("rear_axes",axes)
				paint.set_shader_parameter("rear_intensity",1.0)
				for front in [true,false]:
					var lamp := pos
					if front:
						lamp.z -= 5 if label=="headlights" else 60
					else:
						lamp.z += 1
					lamp.w = 0.6
					var lamps := PackedVector4Array([lamp])
					lamps.resize(8)
					paint.set_shader_parameter("headlights" if front else "rear_lamps",lamps)
				count = "rear_count"
			"blue":
				key = "beacon_lights"
				count = "beacon_count"
				size = 6
			"signal","cone":
				key = "warnings"
				count = "warning_count"
				size = 12
				pos.w = -1 if label=="signal" else 1
			"crater","ball":
				paint.set_shader_parameter("volcano",true)
				paint.set_shader_parameter("crater",point+Vector3.RIGHT*(5 if label=="crater" else 60))
				if label=="ball":
					key = "lava_balls"
					size = 2
			"explosion":
				key = "blast_lights"
				count = "flash_count"
				size = 8
				pos.w = 0.32
			"nitro","recovery":
				key = "spark_lights"
				count = "spark_count"
				size = 32
				pos.w = -1 if label=="recovery" else 1
		if size:
			var values := PackedVector4Array([pos])
			values.resize(size)
			paint.set_shader_parameter(key,values)
		if count:
			paint.set_shader_parameter(count,1)
		var after := await capture_car(label)
		var brighter := 0
		for i in range(0,base.size(),4):
			if after[i]+after[i+1]+after[i+2]>base[i]+base[i+1]+base[i+2]+12:
				brighter += 1
		print(label," | Pixel ",brighter)
		check(brighter>50,"Licht auf Fahrzeug "+label)
		paint.set_shader_parameter("houses",false)
		if count:
			paint.set_shader_parameter(count,0)
