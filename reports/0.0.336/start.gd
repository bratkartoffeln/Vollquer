extends SceneTree
# Original timestamps as used by tests/rival_clock.gd, loaded_starts().
const CANADA := [1137,4711,5534,5562]
const END := 144
var game
var race
var held: PackedScene

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	game = load("res://classic/main.tscn").instantiate()
	race = game.race
	race.save_path = "user://336-test.cfg"
	root.add_child(game)
	if game.variants.active!="classic" or not game.fleet.rules or Engine.physics_ticks_per_second!=120:
		printerr("Ein konvertiertes Classic-Projekt mit 120 Physikschritten je Sekunde ist erforderlich.")
		quit(1)
		return
	game.front.hide()
	game.set_process(false)
	game.set_physics_process(false)
	race.mode = race.SINGLE
	race.slot = 0
	race.track = 0
	race.skill = 2
	await measure(120,0)
	held = load("res://levels/canada.tscn")
	await measure(120,0)
	await measure(0,CANADA[0])
	for hz in [30,72]:
		await measure(hz,0)
	if "include_loading" in race:
		for ms in [300,600,1137,3000]:
			await measure(120,ms)
	game.enter_menu()
	game.queue_free()
	await process_frame
	await process_frame
	quit()

func grid_step(dt: float) -> void:
	race.step(dt)
	game._advance_course(dt,true)

func measure(hz: int, ms: int) -> void:
	seed(2601)
	var cached := ResourceLoader.has_cached("res://levels/canada.tscn")
	if "include_loading" in race:
		# Up to 0.0.333, inject the measured or chosen load time via the original API.
		race.call("start",ms)
	else:
		race.start()
		if hz==0:
			# Same initial interval as recorded_start() in game/tests/course.gd.
			var elapsed := ms*0.001
			race.countdown -= elapsed
			race.field.grid_delay = maxf(0,elapsed-race.field.FRAME_LIMIT)
			race.field.settle_grid(game.car,elapsed,race.duration,race.skill,elapsed)
			game._advance_course(0.0,true)
	var field = race.field
	var hits := []
	field.bump.connect(func(_point,_speed,_velocity): hits.append(race.field.physics_ticks))
	if hz==0:
		for i in range(1,4):
			grid_step((CANADA[i]-CANADA[i-1])*0.001)
	else:
		while race.state==race.GRID:
			grid_step(1.0/hz)
	# A long interval at the lights can include motion. Keep the actual tick number.
	var samples := {}
	var tick: int = field.physics_ticks
	samples[str(tick)] = sample(field)
	var result := {"hz":hz,"ms":ms,"cache":cached,"delay":field.grid_delay,
			"grid":field.grid_steps,"next":field.decision_slot,"rest_ms":1000*field.time_left,
			"steps":tick,"samples":samples,"hits":hits}
	game.set_physics_process(true)
	for i in 250:
		await physics_frame
		if field.physics_ticks==tick:
			continue
		tick = field.physics_ticks
		samples[str(tick)] = sample(field)
		if tick==END:
			break
	game.set_physics_process(false)
	if tick!=END or samples.size()!=END-result.steps+1:
		printerr("Unvollständige Messreihe")
		quit(1)
		return
	print("START ",JSON.stringify(result,"",true,true))
	await process_frame

func sample(field) -> Array:
	var row := []
	for i in range(1,6):
		var p: Vector3 = field.cars[i].position
		var effect = field.effects[i]
		var cpu = effect.driver
		row.append([p.x,p.z,field.speed[i],cpu.steering,cpu.throttle,cpu.brake,
				cpu.turbo.active,cpu.stuck,cpu.backing,effect.measured_speed])
	return row
