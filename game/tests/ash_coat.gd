extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Ash = preload("../tracks/ash_coat.gd")
const Explosion = preload("../tracks/explosion.gd")
const DT := 1.0/36
const EXPECTED := [0,0,0,6,0,4,0]
var game: Drive
var shell: MeshInstance3D
var layer: Ash.Layer

func sample(point: Vector3) -> void:
	game.car.position = point+Vector3.UP*game.car.height
	game._advance_coats(DT)

func cross_at(point: Vector3) -> void:
	if game.level.reflected:
		point.x *= -1
	for step in range(-4,5):
		sample(point+Vector3.RIGHT*step*0.25)

func exposure(index: int) -> void:
	var coat := game.ash_coat
	check(coat.sources.size()==EXPECTED[index],"PLC-Aschequellen auf "+str(index))
	var start := game.level.route[10]
	for tick in 8:
		sample(start)
	check(layer.amount==0.0,"Keine Asche fernab der Quellen")
	var pool := game.trails.explosions
	pool._sprite(Explosion.DUST,start,Vector3.ZERO,300,2,102,79)
	sample(start)
	check(layer.amount==0.0,"Staub bleibt von Asche getrennt")
	pool._sprite(Explosion.DARK,start,Vector3.ZERO,300,2,102,79)
	for tick in 18:
		sample(start)
		pool.advance(DT)
	check(layer.amount>0.04,"Dunkle Explosionswolke auf Karte "+str(index))
	pool.clear()
	var before := layer.amount
	sample(start+Vector3.RIGHT*20)
	check(layer.amount==before,"Trockene Fahrt behält die Schicht")
	if index in [3,5]:
		var slot := 203 if index==3 else 117
		var point := game.level.route[slot]
		for step in 10:
			sample(point+Vector3.RIGHT*step*0.35)
		check(layer.amount>before+0.01,"Niederschlag an der Strecke "+str(index))
		var mist := game.weather.mist
		for source in mist.sources:
			if source.kind==359:
				var puff := mist.emit(source)
				mist.clouds.append(puff)
				before = layer.amount
				for tick in 9:
					sample(puff.point())
					puff.step()
				check(layer.amount>before+0.025,"Dichter Auftrag in der Aschewolke")
				mist.clouds.clear()
				break
		var copy := Field.vehicle(game.fleet,8)
		game.add_child(copy)
		game.mirror_coats(shell,copy.get_child(0))
		var other := coat.layer_for(copy.get_child(0))
		check(other.amount==layer.amount and other!=layer,"Unabhängige Kopie im Duell")
		check(other.road.wheels.size()==6,"Sechs Räder für Smoke")
		for wheel in other.road.wheels:
			check(wheel.get_instance_shader_parameter(&"ash_cover")==layer.amount,"Asche am Rad")
		copy.free()

func washing(index: int) -> void:
	var rain := game.weather.precipitation
	layer.apply(shell,0.2)
	match index:
		0:
			# Isolate the road surface from the rain above part of Canada.
			rain.course = -1
			cross_at(Vector3(-135.20,-5.04,-3.09))
			cross_at(Vector3(173.04,-3.84,-28.81))
			check(layer.amount==0.2 and layer.road.water==0 and layer.road.amount.x>0,"Kanadische Pfützen sind Matsch")
			rain.course = 0
			cross_at(Vector3(-107.1,-4.487,173.16))
			check(layer.road.raining and layer.amount<0.2,"Regionaler Regen")
			cross_at(Vector3(-65.925,-5.20,191.49))
			check(layer.amount<0.1,"Fluss")
		2:
			cross_at(Vector3(-199.845,-39.417,182.52))
			check(layer.amount<0.1,"Furt auf der Insel")
		3:
			var falls := Vector3(119.22,-23.625,179.07)
			game.jump = 0
			cross_at(falls)
			game.jump = -1
			check(layer.amount==0.2,"Kein Waschen im Sprung")
			cross_at(falls)
			check(layer.amount<0.1,"Wasserfall im Regenwald")
	layer.apply(shell,0.2)
	rain.course = 0
	rain.continuous = true
	var at := game.level.route[10]
	for tick in 80:
		sample(at)
	check(layer.amount==0.0 and shell.get_instance_shader_parameter(&"ash_cover")==0.0,"Dauerregen reinigt")
	game.car.hide()
	sample(at)
	check(not layer.road.raining and layer.road.water==0 and layer.road.distance==0,"Kein Nässezustand am unsichtbaren Wagen")

func run() -> void:
	for mode in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://ash-test-start.cfg")
		game = Drive.new()
		game.race.save_path = "user://ash-test.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		if mode=="classic":
			check(game.ash_coat==null and not game.car.shell.has_meta(&"ash_coat"),"Classic")
		else:
			for index in 7:
				for mirror in [false,true]:
					game.race.config.set_value("night",str(index),mirror)
					check(game.choose(index,mirror),"Strecke "+str(index))
					game.spawn(10)
					game.car.basis = Basis.IDENTITY
					shell = game.car.shell
					layer = game.ash_coat.layer_for(shell)
					exposure(index)
					washing(index)
		game.queue_free()
		await process_frame
	print("Fahrzeugasche | Fehler ",failures)
	quit(1 if failures else 0)
