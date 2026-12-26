extends "res://tests/native.gd"

class Pedals extends Main.Preferences:
	var shift := 0

	func held(action: int) -> bool:
		return (action==4 and shift==1) or (action==5 and shift==-1)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = "user://transmission-test.cfg"
	root.add_child(game)
	var prefs := Pedals.new()
	prefs.keys = PackedInt32Array(Main.Preferences.KEYS)
	prefs.values = Main.Preferences.DEFAULTS.duplicate()
	game.preferences = prefs
	game.race.mode = Race.TRIAL
	game.race.skill = 2
	game.race.slot = game.fleet.ORDER.find(5)
	game.go(false)
	await ticks(14)
	var car := game.car
	var engine := car.handling
	var start := car.global_transform
	var fx := game.fx
	prefs.values.auto0 = 0
	prefs.shift = 1
	await ticks(10)
	check(car.selected_gear()==2 and car.freeze,"HI vor Grün")
	if fx:
		check(fx.hits.has("gear") and fx.impacts.size()==1,"Ein Schaltgeräusch")
		if fx.impacts.size():
			var voice := fx.impacts[0]
			check(voice.stream==fx.hits.gear and is_equal_approx(voice.volume_linear,0.8125),"Schaltton und Pegel")
			check(is_equal_approx(voice.pitch_scale*22050,22000),"Schaltfrequenz")
	prefs.shift = -1
	await ticks(18)
	check(car.selected_gear()==1,"Gehaltene Taste schaltet nur einmal")
	prefs.shift = 0
	await ticks(5)
	prefs.shift = -1
	await ticks(12)
	check(car.selected_gear()==0 and car.freeze,"R vor Grün")
	prefs.shift = 0
	prefs.values.gas0 = 1
	pedals(0,1,0)
	await ticks(80)
	check(engine.engine_load<3 and car.selected_gear()==0,"Handschaltung bremst ohne Dauergas")
	prefs.values.auto0 = 1
	prefs.values.gas0 = 0
	pedals(1,0,0)
	await ticks(10)
	check(car.selected_gear()==1,"Automatik geht mit Gas auf LO")
	pedals(0,1,0)
	await ticks(100)
	check(engine.engine_load>98 and car.selected_gear()==0 and car.freeze,"Automatik dreht im Rückwärtsgang hoch")
	await shot("start-rueckwaerts")
	game.race.countdown = 0.01
	await ticks(154)
	var speed := car.classic_speed()
	print("Bus nach 1,27 s in R | ",speed)
	check(absf(speed+21.7)<2,"Rückwärtsstart wie im Zeitfahren")
	pedals(0,0,0)
	await ticks(84)
	print("Bus nach 0,7 s Rollen | ",car.classic_speed())
	check(car.selected_gear()==0 and absf(car.classic_speed()+15.5)<2,"In R ausrollen")
	car.select_classic(0.5,0,-15)
	check(car.reversing,"Halbgas hält R")
	prefs.values.gas0 = 1
	await ticks(8)
	check(car.selected_gear()==1,"Dauergas wechselt nach LO")
	await ticks(112)
	check(car.classic_speed()>0,"Wieder vorwärts")
	prefs.values.auto0 = 0
	prefs.shift = -1
	await ticks(6)
	check(car.reversing and car.classic_speed()>0,"R während der Vorwärtsfahrt")
	var frame := Main.Frame.new(0,0)
	pedals(1,1,0)
	prefs.control(frame,car,true)
	check(frame.gas==1 and frame.brake==1,"Beide Pedale werden einzeln übertragen")
	# Windows time trial. With both pedals down the manual brake holds
	# the bus still, but the engine continues to build force in either gear.
	prefs.values.gas0 = 0
	prefs.shift = 0
	var mass := engine.rows[engine.slot][1]
	var previous := engine.pull*mass
	for tick in 16:
		var phase := engine.phase
		await physics_frame
		if engine.phase<phase:
			previous = lerpf(previous,-25000,0.2)
	check(car.classic_speed()>0 and absf(engine.pull*mass-previous)<1,"R bremst bei Vorwärtsfahrt mit beiden Pedalen")
	car.reset_at(start.origin,0,start.basis.get_euler().y)
	prefs.shift = -1
	pedals(0,1,0)
	await ticks(24)
	prefs.shift = 0
	print("R an der Startlinie | m/s ",car.classic_speed())
	check(car.reversing and absf(car.classic_speed())<0.05,"Handschaltung hält den Bus in R")
	pedals(1,1,0)
	var samples := 0
	for tick in 46:
		var phase := engine.phase
		await physics_frame
		if engine.phase<phase:
			samples += 1
			if samples==13:
				break
	print("Beide Pedale in R | Schritte ",samples," | N ",engine.pull*mass," | m/s ",car.classic_speed())
	check(samples==13 and absf(engine.pull*mass+28350.72)<5 and absf(car.classic_speed())<0.05,
			"R baut trotz stehender Räder Kraft auf")
	prefs.shift = 1
	await ticks(100)
	print("Beide Pedale in LO | N ",engine.pull*mass," | m/s ",car.classic_speed())
	check(car.selected_gear()==1 and absf(car.classic_speed())<0.05 and absf(engine.pull*mass-95000)<300,
			"LO baut trotz stehender Räder Kraft auf")
	prefs.shift = 0
	pedals(1,0,0)
	await ticks(12)
	var launch := car.classic_speed()
	print("Nach Lösen der Bremse | m/s ",launch)
	check(launch>4 and launch<5.5,"Beim Lösen der Bremse liegt die volle Zugkraft an")
	pedals(1,1,0)
	prefs.values.auto0 = 1
	var peak := 0.0
	var low := INF
	for tick in 120:
		await physics_frame
		if tick>=30:
			peak = maxf(peak,car.classic_speed())
			low = minf(low,car.classic_speed())
	print("Beide Pedale mit Automatik | m/s ",low," bis ",peak," | N ",engine.pull*mass)
	check(car.selected_gear()==1 and peak>2.5 and peak<4.5 and low<1.4 and low> -0.05 and engine.pull*mass>90000,
			"Automatik wechselt um 2 m/s zwischen Bremsen und Anfahren")
	pedals(0,0,0)
	await ticks(6)
	game.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("Schaltung | Fehler ",failures)
	quit(1 if failures else 0)
