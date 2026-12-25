extends "res://tests/course.gd"
const Director = preload("../race/director.gd")
const Track = preload("../drive/kranbogen.gd")
const Ghost = preload("../race/ghost.gd")
var race: Director
var track: Track

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and not args[0].begins_with("--"):
		folder = args[0]
	scene = Start.new()
	scene.controls.path = "user://race-test.cfg"
	scene.session.folder = "user://race-test-"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(scene.session.folder)
	root.add_child(scene)
	await process_frame
	scene.controls.defaults()
	track = Track.new()
	check(track.build(scene.data.track,false).is_empty(),"T01")
	race = Director.new()
	rules()
	ghost_file()
	key(KEY_8)
	key(KEY_RIGHT)
	await process_frame
	await process_frame
	capture("auswahl")
	check(scene.race_ui.menu.visible,"Menü")
	key(KEY_DOWN)
	key(KEY_RIGHT)
	check(scene.race_ui.choices[1] == 1,"Wagenwahl")
	key(KEY_LEFT)
	scene.race_ui.choices[3] = 0
	await start()
	check(scene.session.race.phase == Director.Phase.START and scene.car.freeze,"Start gesperrt")
	pedals(1,0,1)
	var before := scene.car.position
	for i in 270:
		await physics_frame
	check(scene.car.position.is_equal_approx(before) and scene.car.steering == 0,"Frühstart")
	pedals(0,0,0)
	await process_frame
	capture("ampel")
	await green()
	Input.action_press("reset_vehicle")
	for i in 87:
		await physics_frame
	Input.action_release("reset_vehicle")
	var driver := scene.session.race.drivers[0]
	check(driver.resets == 1 and not driver.valid and scene.car.freeze and scene.car.collision_layer == 0,"Rücksetzung")
	for i in 183:
		await physics_frame
	print("Reset | ",driver.resets," ",driver.reason," Tick ",scene.session.race.tick," bis ",driver.hold_until," Schutz ",driver.protected_until," Position ",scene.car.position)
	check(not scene.car.freeze and scene.car.collision_layer == 0,"Schutzfrist")
	for i in 60:
		await physics_frame
	check(scene.car.collision_layer == 2,"Schutz abgelaufen")
	if "--quick" not in args:
		for reverse: bool in [false,true]:
			for yard: bool in [false,true]:
				scene.race_ui.choices[2] = int(reverse)
				scene.race_ui.choices[0] = 0 if not yard else 1
				await start()
				await green()
				await lap(yard,reverse)
				if not yard:
					await start()
					check(scene.session.ghost.best < INF,"Geist erneut geladen")
					await green()
					for i in 100:
						await physics_frame
					check(scene.session.shadow.visible,"Geist spielt ab")
					if not reverse:
						await process_frame
						capture("geist")
		scene.race_ui.choices = [0,0,0,1]
		await start()
		await green()
		await lap(false,false,true)
	key(KEY_8)
	key(KEY_ESCAPE)
	await physics_frame
	await physics_frame
	check(not scene.session.running and not scene.car.freeze and scene.canvas.visible,"Freie Fahrt")
	print("M04 | Fehler ",failures)
	quit(0 if failures == 0 else 1)

func start() -> void:
	var previous := scene.session.race.run_id
	key(KEY_ENTER)
	await physics_frame
	await physics_frame
	check(scene.session.running and scene.session.race.run_id == previous+1,"Neustart")
	check(scene.session.race.results.is_empty() and scene.session.race.drivers[0].laps.is_empty(),"Alte Signale")

func green() -> void:
	for i in 365:
		if scene.session.race.phase == Director.Phase.RUNNING:
			break
		await physics_frame
	check(not scene.car.freeze and scene.session.race.phase == Director.Phase.RUNNING,"Startfreigabe")

func lap(yard: bool, reverse: bool, double := false) -> void:
	var live := scene.session.race
	var d := live.drivers[0]
	var line := scene.circuit.track.route(yard)
	if double:
		line.append_array(scene.circuit.track.route(true).slice(1))
	var index := 0
	var captured := false
	for i in 11500*live.target:
		var car := scene.car
		var aim := index
		while aim < line.size()-1 and line[aim].distance_to(line[index]) < 12:
			aim += 1
		var local := car.to_local(line[aim])
		var steer := clampf(atan2(local.x,-local.z)*1.3,-1,1)
		var speed := car.linear_velocity.length()
		pedals(clampf((20-speed)*0.45,0,1),clampf((speed-20)*0.22,0,1),steer)
		await physics_frame
		for j in range(index+1,mini(index+8,line.size())):
			if car.position.distance_squared_to(line[j]) < car.position.distance_squared_to(line[index]):
				index = j
		if not double and not folder.is_empty() and not captured and not reverse and not yard and index >= 320:
			captured = true
			await process_frame
			capture("fahrt")
		if d.resets > 0 or live.phase == Director.Phase.RESULT:
			break
	pedals(0,0,0)
	print("T01 | Gegenrichtung ",reverse," | Gießhof ",yard," | Index ",index," | Sektor ",d.sector,
		" | Reset ",d.resets," ",d.reason," | Zeit ",Director.clock(d.finish)," | Geist ",scene.session.ghost.message)
	check(d.resets == 0 and live.phase == Director.Phase.RESULT and d.laps.size() == live.target and d.best < INF,"Ziel")
	if double:
		check(d.laps.size() == 2 and d.laps[1] > 0 and d.best == d.laps[1],"Zwei Äste im selben Lauf")
	if live.trial:
		check(scene.session.ghost.best == d.best and scene.session.ghost.message.is_empty(),"Geist gesichert")
	if not reverse and not yard and not double:
		await process_frame
		await process_frame
		capture("ziel")

func ready_race(count := 1, trial := false, laps := 1) -> void:
	var starts := PackedVector3Array()
	for i in count:
		starts.append(track.grid[i].origin)
	race.setup(track,trial,laps,starts)
	for i in Director.LIGHTS:
		race.advance([])
	check(race.tick == 0 and race.phase == Director.Phase.RUNNING,"Ampeldauer")

func cross_gate(index: int, backwards := false) -> void:
	var gate := race.gates[index]
	var direction := gate.basis.z*(-1 if backwards else 1)
	race.drivers[0].previous = gate.origin+direction
	race.advance([{"marker":gate.origin-direction}])

func rules() -> void:
	ready_race()
	var d := race.drivers[0]
	cross_gate(4)
	check(d.laps.is_empty() and d.resets == 0 and d.started,"Erste Querung")
	for i in 5:
		cross_gate(i,true)
	check(d.sector == 0 and d.laps.is_empty(),"Rückwärtsfahrt")
	var gate := race.gates[0]
	for miss: Vector3 in [Vector3(8,0,0),Vector3(0,6,0)]:
		d.previous = gate*(miss+Vector3.BACK)
		race.advance([{"marker":gate*(miss+Vector3.FORWARD)}])
	check(d.sector == 0,"Tor verfehlt")
	cross_gate(0)
	cross_gate(2)
	check(d.sector == 1 and d.resets == 1 and d.laps.is_empty(),"Ausgelassenes Tor")
	var anchor := race.anchor(d,func(p: Transform3D) -> bool: return p.origin == gate.origin)
	check(is_equal_approx(anchor.origin.distance_to(gate.origin),3.0),"Ersatzanker")
	for i in 180:
		cross_gate(1)
	check(d.sector == 1 and race.tick == d.hold_until,"Sperre bei laufender Uhr")
	for i in range(1,5):
		cross_gate(i)
	check(d.laps.size() == 1 and d.finish < INF,"Sektor nach Reset")
	ready_race(1,true,2)
	d = race.drivers[0]
	for i in 359:
		race.advance([{"marker":Vector3.LEFT,"outside":true}])
	check(d.off == 359 and d.resets == 0,"Korridor vor Frist")
	race.advance([{"marker":Vector3.LEFT,"outside":true}])
	check(not d.valid and d.resets == 1,"Korridor ab 3 s")
	for i in 180:
		race.advance([{"marker":Vector3.LEFT}])
	for lap_id in 2:
		for i in 5:
			cross_gate(i)
	check(d.laps[0] < 0 and d.best == d.laps[1] and d.finish < INF,"Nur gültige Bestzeit")
	ready_race()
	d = race.drivers[0]
	race.gates[0] = Transform3D(Basis.IDENTITY,Vector3(0,0,2))
	race.gates[1] = Transform3D(Basis.IDENTITY,Vector3(0,0,1))
	d.previous = Vector3(0,0,3)
	race.advance([{"marker":Vector3.ZERO}])
	check(d.sector == 2 and is_equal_approx(d.last_gate,2.0/3),"Zwei Tore zwischen Ticks")
	for backwards: bool in [true,false]:
		var course := Track.new()
		check(course.build(scene.data.track,backwards).is_empty(),"Richtungswechsel")
		race.setup(course,false,1,PackedVector3Array([Vector3.ZERO]))
		var main: Dictionary = race.sectors[2][0]
		var yard: Dictionary = race.sectors[2][1]
		for node in [track.split,track.merge]:
			var point := track.main[node]
			check(is_equal_approx(main.values_at[main.points.find(point)],yard.values_at[yard.points.find(point)]),"Astfortschritt")
	photo_finish()
	print("Regeln | Start, Richtung, Breite, Höhe, Sektor, Ersatzanker, Korridor, Reset, Doppelquerung")

func photo_finish() -> void:
	ready_race(6)
	var frames := []
	for d in race.drivers:
		d.previous = Vector3(-1,0,0)
		d.sector = 4
		d.last_gate = 0.1 if d.slot == 2 else 0.2
		frames.append({"marker":Vector3(1.001 if d.slot == 3 else 1,0,0)})
	for i in [4,5]:
		race.drivers[i].sector = 1 if i == 4 else 2
		frames[i].marker = Vector3(-1,0,0)
	race.advance(frames)
	check(race.phase == Director.Phase.AFTER,"Nachlauf")
	for i in 3599:
		race.advance(frames)
	check(race.results.is_empty(),"Kein verfrühtes Ergebnis")
	race.advance(frames)
	var order := race.results.map(func(d): return d.slot)
	check(order == [3,2,0,1,5,4] and race.results[4].dnf and race.results[5].dnf,"Fotofinish und DNF")
	var old_tick := race.tick
	race.advance([])
	check(old_tick == race.tick and race.results.size() == 6,"Ergebnis nur einmal")
	print("Fotofinish | Plätze nach Startindex ",order," | Δ ms ",(race.results[1].finish-race.results[0].finish)*1000/120)
	ready_race(2,true)
	race.drivers[0].previous = Vector3.LEFT
	race.drivers[0].sector = 4
	for i in 3602:
		race.advance([{"marker":Vector3.RIGHT},{"marker":Vector3.LEFT}])
	check(race.phase == Director.Phase.RUNNING,"Zeitfahrt ohne Nachlauf")

func ghost_file() -> void:
	var ghost := Ghost.new()
	ghost.open_file(scene.session.folder,"test")
	ghost.begin(Transform3D.IDENTITY)
	var end := Transform3D(Basis.IDENTITY,Vector3.RIGHT*3)
	check(ghost.finish(3,end) and not ghost.finish(4,end),"Geistvergleich")
	ghost.open_file(scene.session.folder,"test")
	check(ghost.best == 3 and ghost.playback(1.5).origin.x == 1.5,"Geistinterpolation")
	var file := FileAccess.open(ghost.path,FileAccess.WRITE)
	file.store_var({"version":999})
	file.close()
	ghost.open_file(scene.session.folder,"test")
	check(ghost.best == INF and not ghost.message.is_empty(),"Unbekannte Geistversion")
