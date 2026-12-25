extends SceneTree

const Car = preload("../drive/kiesel.gd")
const Yard = preload("../drive/yard.gd")
const Data = preload("../scripts/design_data.gd")
const Runtime = preload("../scripts/runtime_check.gd")
const DT := 1.0 / 120.0
const TARGET := 100.0 / 3.6
const DURATION := {"sprint": 1920, "brake": 960, "gravel": 1200, "circle": 2160, "ramp": 960}
var cars: Array[Car] = []
var data := Data.new()
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func require(valid: bool, reason: String) -> void:
	if not valid:
		failures += 1
		if failures < 10:
			printerr("FEHLER | ", reason)

func run() -> void:
	var reason := Runtime.error(self)
	if reason.is_empty():
		reason = data.load_files()
	if not reason.is_empty():
		printerr(reason)
		quit(1)
		return
	var yard := Yard.new()
	root.add_child(yard)
	yard.build()
	var args := OS.get_cmdline_user_args()
	var timing := "--timing" in args
	var runs := 1 if "--quick" in args or timing else 10
	var total := 0
	print("M01 | ", Engine.get_version_info().string, " | Jolt | ", Engine.physics_ticks_per_second, " Hz")
	for model: String in [Car.EASY, Car.ADVANCED]:
		for count: int in [1,8]:
			if timing and count != 1:
				continue
			for i in count:
				var car := Car.new()
				car.setup(model, data.lookup("cars","V01").value)
				car.collision_mask = 1 # Keep load cars independent even on the same ramp.
				yard.add_child(car)
				cars.append(car)
			await physics_frame
			await transfer_test()
			for test: String in DURATION:
				if timing and test not in ["sprint", "brake"]:
					continue
				for run_id in runs:
					total += 1
					var row: Dictionary = await trial(test)
					row.model = model
					row.count = count
					row.test = test
					row.run = run_id + 1
					print(JSON.stringify(row))
			for car in cars:
				car.free()
			cars.clear()
	print("M01 | ", total, " Läufe | ", failures, " Fehler")
	quit(0 if failures == 0 else 1)

func transfer_test() -> void:
	for i in cars.size():
		cars[i].reset_at(Yard.START + Vector3.LEFT * 5 * i)
	for tick in 120:
		require(is_equal_approx(cars[0].get_physics_process_delta_time(), DT), "Schrittweite")
		for car in cars:
			car.step(DT, 0.7, 0, 0.1)
		await physics_frame
	var car := cars[0]
	var state: Dictionary = bytes_to_var(var_to_bytes(car.snapshot()))
	require(not car.restore({"model":"fremd"}), "Fremder Zustand akzeptiert")
	car.reset_at(Yard.GRAVEL)
	require(car.restore(state) and car.snapshot() == state, "Zustandsübernahme")
	await physics_frame

func trial(test: String) -> Dictionary:
	var start := Yard.START
	var speed := 0.0
	var gas := 0.0
	var brake := 0.0
	var steer := 0.0
	match test:
		"sprint": gas = 1.0
		"brake", "gravel":
			if test == "gravel":
				start = Yard.GRAVEL
			speed = TARGET
			brake = 1.0
		"circle":
			start = Yard.CIRCLE
			speed = 11.0
			gas = 0.10
			steer = -0.23
		"ramp":
			start = Yard.RAMP
			speed = 17.0
	var car := cars[0]
	for i in cars.size():
		var offset := Vector3.RIGHT * i * (5 if test == "gravel" else -5)
		if test == "circle":
			offset = Vector3.BACK * 4.5 * i
		if test == "ramp":
			offset = Vector3.RIGHT * (i - 4) if i > 0 else Vector3.ZERO
		cars[i].reset_at(start + offset, speed)
		require(cars[i].mass == 860, "Masse")
	var costs := PackedInt32Array()
	var frames := PackedInt32Array()
	var result := -1.0
	var yaw := 0.0
	var distance := 0.0
	var prev := car.position
	var prev_yaw := car.rotation.y
	var min_contact := 4
	var air := 0
	var peak := 0.0
	for tick in int(DURATION[test]):
		var before := Time.get_ticks_usec()
		for vehicle in cars:
			vehicle.step(DT, gas, brake, steer)
		costs.append(Time.get_ticks_usec() - before)
		await physics_frame
		frames.append(Time.get_ticks_usec() - before)
		var kmh := car.linear_velocity.length() * 3.6
		peak = maxf(peak, kmh)
		distance += car.position.distance_to(prev)
		prev = car.position
		yaw += wrapf(car.rotation.y - prev_yaw, -PI, PI)
		prev_yaw = car.rotation.y
		min_contact = mini(min_contact, car.contacts)
		if car.contacts == 0:
			air += 1
		if result < 0:
			if test == "sprint" and kmh >= 100:
				result = (tick+1) * DT
			if brake > 0 and kmh <= 0.5:
				result = distance
	for vehicle in cars:
		require(vehicle.global_transform.is_finite() and vehicle.linear_velocity.is_finite()
			and vehicle.angular_velocity.is_finite() and vehicle.contacts == 4 and not vehicle.airborne_force,
			"Endzustand " + test)
	if test == "circle":
		result = distance / maxf(absf(yaw), 0.001)
		require(absf(yaw) > TAU, "Kreis nicht abgeschlossen")
	if test == "ramp":
		result = air * DT
	else:
		require(min_contact == 4, "Kontaktverlust " + test)
	require(result > 0, "Messziel verfehlt " + test)
	frames.sort()
	costs.sort()
	return {"value":result,"peak_kmh":peak,"yaw":yaw,"min_contact":min_contact,
		"p50_us":costs[(costs.size()-1)/2],"p95_us":costs[ceili(0.95 * costs.size())-1],
		"cycle_p50_us":frames[(frames.size()-1)/2],"cycle_p95_us":frames[ceili(0.95 * frames.size())-1],
		"cycle_max_us":frames[-1],"max_us":costs[-1], "end":[car.position.x,car.position.y,car.position.z,
		car.linear_velocity.length(),car.gear,car.rpm,car.contacts]}
