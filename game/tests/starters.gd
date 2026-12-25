extends SceneTree

const Car = preload("../drive/kiesel.gd")
const Yard = preload("../drive/yard.gd")
const Data = preload("../scripts/design_data.gd")
const Runtime = preload("../scripts/runtime_check.gd")
const DT := 1.0 / 120
const TARGET := 100 / 3.6
var trace: Array = []
var failed := false

func _initialize() -> void:
	call_deferred("run")

func record() -> Array:
	# Two independent tests. Record the input map once per tick, storing changes only.
	var result := []
	for action: String in ["accelerate","brake"]:
		var segment := []
		var previous := []
		Input.action_press(action)
		for tick in (1920 if action == "accelerate" else 1440):
			var row := [Input.get_action_strength("accelerate"), Input.get_action_strength("brake"),
				Input.get_axis("steer_left","steer_right"), Input.is_action_pressed("handbrake")]
			if row != previous:
				segment.append([tick,row])
				previous = row
			await physics_frame
		Input.action_release(action)
		result.append([1920 if action == "accelerate" else 1440,segment])
	return result

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var data := Data.new()
	if args.is_empty() or not Runtime.error(self).is_empty() or not data.load_files().is_empty():
		printerr("Spurpfad, Version, Physik oder Daten fehlen")
		quit(1)
		return
	if "--record" in args:
		trace = await record()
		var out := FileAccess.open(args[0], FileAccess.WRITE)
		out.store_line(JSON.stringify(trace))
		out.close()
	trace = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	var yard := Yard.new()
	root.add_child(yard)
	yard.build()
	var fleet: Array[Car] = []
	for id: String in ["V01","V02","V03"]:
		var car := Car.new()
		car.setup(Car.EASY, data.lookup("cars",id).value)
		yard.add_child(car)
		fleet.append(car)
	await physics_frame
	var runs := 10 if "--full" in args else 1
	for run_id in runs:
		for gravel: bool in [false,true]:
			for segment in 2:
				var results := [-1.0,-1.0,-1.0]
				var start: Vector3 = Yard.GRAVEL if gravel else Yard.START
				for i in 3:
					var car := fleet[i]
					car.reset_at(Vector3(start.x + i*5, car.height,0),TARGET if segment == 1 else 0.0)
				var frame := 0
				var events: Array = trace[segment][1]
				for tick in int(trace[segment][0]):
					if frame+1 < events.size() and tick >= events[frame+1][0]:
						frame += 1
					var row: Array = events[frame][1]
					for car in fleet:
						car.step(DT,row[0],row[1],row[2],row[3])
					await physics_frame
					for i in 3:
						var car := fleet[i]
						if car.contacts != 4 or not car.linear_velocity.is_finite() or car.airborne_force:
							failed = true
						if results[i] < 0:
							if segment == 0 and car.linear_velocity.length() >= TARGET:
								results[i] = (tick+1)*DT
							elif segment == 1 and car.linear_velocity.length() <= 0.5/3.6:
								results[i] = -car.position.z
					if not results.has(-1.0):
						break
				print(JSON.stringify([run_id+1,"Schotter" if gravel else "Asphalt","m" if segment else "s",results]))
				if results.has(-1.0):
					for c in fleet:
						printerr(c.stock_id, c.position, c.linear_velocity, " rpm ", c.rpm," gear ", c.gear)
					failed = true
	quit(1 if failed else 0)
