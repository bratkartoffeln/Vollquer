extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Lights = Drive.RearLights
const SAVE := "user://rear-lights-test.cfg"

func police(game: Drive) -> void:
	var shell := game.fleet.part(15)
	game.add_child(shell)
	var lamps := Lights.new()
	var paint := ShaderMaterial.new()
	paint.shader = preload("../tracks/terrain.gdshader")
	lamps.show_on(shell,3,Lights.BRAKE)
	for phase in 8:
		game.trails.lights(shell,true,100-5*phase)
		lamps.project(paint)
		var pulses: PackedVector4Array = paint.get_shader_parameter("beacon_lights")
		check(paint.get_shader_parameter("beacon_count")==1 and paint.get_shader_parameter("rear_count")==1,
				"Dachlicht und Bremslicht gleichzeitig")
		check((pulses[0].w<0)==(phase<4) and (pulses[0].x<0)==(phase<4),"Lichtfarbe und Seite %d" % phase)
	game.trails.lights(shell,false,0)
	lamps.project(paint)
	check(paint.get_shader_parameter("beacon_count")==0,"Blaulicht erlischt")
	shell.free()
	lamps.project(paint)
	check(paint.get_shader_parameter("rear_count")==0,"Entfernter Wagen ohne Beleuchtung")

func run() -> void:
	var frame := Drive.Frame.new(0,0)
	var lights := Lights.new()
	frame.brake = 1
	lights.input(frame,false,false,true)
	check(lights.player(false)==Lights.BRAKE,"Bremsen vor dem Rückwärtsgang")
	lights.input(frame,true,false,false)
	check(lights.player(true)==Lights.REVERSE,"Rückwärtsgas ohne Bremslicht")
	lights.input(frame,true,true,false)
	check(lights.player(true)==3,"Manuelles Bremsen in R")
	frame.brake = 0
	frame.handbrake = true
	lights.input(frame,false,false,false)
	check(lights.player(false)==Lights.BRAKE,"Handbremse")
	for id in ["classic","eigen","classic"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",id)
		cfg.save(SAVE.get_basename()+"-start.cfg")
		var game := Drive.new()
		game.race.save_path = SAVE
		root.add_child(game)
		check(game.variants.active==id and (game.rear_lights!=null)==(id=="eigen"),"Variante "+id)
		game.race.mode = game.race.TRIAL
		game.race.start()
		game.race.countdown = 0.01
		for i in 12:
			await physics_frame
		var shell := game.car.shell as MeshInstance3D
		var original := shell.material_override
		pedals(1,0,0)
		for i in 100:
			await physics_frame
		await process_frame
		await process_frame
		if id=="eigen":
			check(game.rear_state()==0 and shell.material_overlay!=null,"Rückleuchten in Fahrt")
		pedals(0,1,0)
		var red := false
		var white := false
		for i in 180:
			await physics_frame
			if game.rear_state()==Lights.BRAKE:
				red = true
			if game.car.reversing and game.rear_state()==Lights.REVERSE:
				white = true
				break
		await process_frame
		await process_frame
		if id=="eigen":
			check(red and white,"Bremsen bis zum Wechsel in R")
			check(shell.material_overlay and shell.material_overlay.get_shader_parameter("reversing"),"Weiße Leuchten am Wagen")
			police(game)
			for model in 11:
				var body := game.fleet.part(model*5)
				var paint := body.material_override
				for state in [0,1,2,3]:
					lights.show_on(body,model,state)
					var pair := body.get_node("RearLights")
					check(pair.get_child_count()==4 and pair.get_child(2).visible==bool(state&2),"Lichtpaar "+str(model))
					check(body.material_overlay.get_shader_parameter("braking")==bool(state&1),"Bremslicht "+str(model))
				lights.show_on(body,model,Lights.OFF)
				check(body.material_overlay==null and body.material_override==paint,"Lack erhalten")
				body.free()
		else:
			check(not shell.has_node("RearLights") and shell.material_overlay==null,"Classic unverändert")
		check(shell.material_override==original,"Originalmaterial unverändert")
		pedals(0,0,0)
		game.queue_free()
		await process_frame
		await process_frame
	print("Heckleuchten | Fehler ",failures)
	quit(int(failures!=0))
