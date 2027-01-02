extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Lights = Drive.RearLights
const Duel = preload("../classic/duel.gd")
const Network = preload("../classic/network.gd")
const Race = Drive.Competition
const SAVE := "user://rear-lights-test.cfg"

func _check_rival(node: Node3D, expected: bool, eigen: bool, label: String) -> void:
	var shell := node.get_child(0) as MeshInstance3D
	var paint := shell.material_overlay as ShaderMaterial
	var pair := shell.get_node_or_null("RearLights") as Node3D
	if expected or eigen:
		check(pair and pair.visible and pair.get_child(0).visible and pair.get_child(1).visible,
				"Beide KI-Rücklichter sichtbar "+label)
		check(paint and paint.get_shader_parameter("braking")==expected,"KI-Bremssignal "+label)
	else:
		check(not paint and (not pair or not pair.visible),"KI-Bremslicht aus "+label)

func _rivals(game: Drive, mode: int) -> void:
	var race := game.race
	race.mode = mode
	race.skill = 3 if mode==Race.CUP else 1
	race.track = 0 if mode==Race.SINGLE else Drive.Level.GERMANY
	race.cup_round = race.cup_length()-1
	race.start()
	var field := race.field
	var eigen := game.variants.active=="eigen"
	check(field.cars.size()==6 and field.first_cpu==1,"KI-Startfeld")
	for i in range(field.first_cpu,field.cars.size()):
		var driver := field.effects[i].driver
		driver.zone_command(80,35)
		driver.engine_step(1.0/36,35)
		check(driver.brake>0 and not driver.locked,"Teilbremsung ohne blockierende Räder")
	game._process(0)
	for i in range(field.first_cpu,field.cars.size()):
		_check_rival(field.cars[i],false,eigen and game.rival_lights.night,"Startaufstellung")
	race.state = Race.RUNNING
	for active in [true,false]:
		game._process(0)
		for i in range(field.first_cpu,field.cars.size()):
			_check_rival(field.cars[i],active,eigen,"%s, Wagen %d" % [game.variants.active,field.models[i]])
			field.effects[i].driver.zone_command(80,17)
	var driver := field.effects[1].driver
	driver.backing = true
	driver.brake = 100
	driver.engine_step(1.0/36,0)
	game._process(0)
	check(driver.reverse_gear and game.rival_lights.rival(field,1)==Lights.REVERSE,"Rückwärtsgas der KI")
	_check_rival(field.cars[1],false,eigen,"Rückwärtsgas")
	driver.engine_step(1.0/36,3.8)
	game._process(0)
	_check_rival(field.cars[1],true,eigen,"Erneut bremsen in R")

func _duel(network: bool) -> void:
	set_meta("duel",[Drive.Level.GERMANY,0,4,1,true,2,Race.SINGLE])
	if network:
		set_meta("lan",Network.Link.new())
	var path := "network" if network else "duel"
	var pair := load("res://classic/%s.tscn"%path).instantiate() as Duel
	root.add_child(pair)
	remove_meta("duel")
	var field := pair.field
	var i := field.first_cpu
	for game in pair.players:
		game.race.state = Race.RUNNING
	var eigen := pair.players[0].variants.active=="eigen"
	for step in 3:
		var brake := step==1
		if network:
			# Guests see the existing velocity snapshots, not pedal inputs.
			field.bodies[i].velocity = Vector3.FORWARD*(35.0 if step==0 else 20.0)
			var net := pair as Network
			check(net.replica.accept(Network.State.encode(pair,120+step*2)),"LAN-Bewegungsdaten")
			net._remote_lights()
		else:
			field.effects[i].driver.zone_command(80,35 if brake else 17)
			pair.players[0]._process(0)
			_check_rival(field.cars[i],brake,eigen,"Duell rechts")
		pair._sync()
		_check_rival(pair.rivals[0],brake,eigen,path+" zweite Ansicht")
	pair.free()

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
	for setup: Array in [["classic",Race.SINGLE],["eigen",Race.CUP],["classic",Race.PURSUIT]]:
		var id: String = setup[0]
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
					for j in [0,2]:
						var left: Vector3 = pair.get_child(j).position
						var right: Vector3 = pair.get_child(j+1).position
						check((left*Vector3(-1,1,1)).distance_to(right)<0.001,"Symmetrische Heckleuchten "+str(model))
					check(body.material_overlay.get_shader_parameter("braking")==bool(state&1),"Bremslicht "+str(model))
				lights.show_on(body,model,Lights.OFF)
				check(body.material_overlay==null and body.material_override==paint,"Lack erhalten")
				body.free()
		else:
			check(not shell.has_node("RearLights") and shell.material_overlay==null,"Classic unverändert")
		check(shell.material_override==original,"Originalmaterial unverändert")
		pedals(0,0,0)
		_rivals(game,setup[1])
		game.queue_free()
		await process_frame
		await process_frame
	_duel(false)
	_duel(true)
	print("Heckleuchten | Fehler ",failures)
	quit(int(failures!=0))
