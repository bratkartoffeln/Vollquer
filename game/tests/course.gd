extends SceneTree
## Automated driver operates the playable scene through the same InputMap.
const Start = preload("../scripts/start.gd")
var scene: Start
var failures := 0
var folder := ""

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		printerr("FEHLER | ",message)
		failures += 1

# Only the recorded Windows runs count loading towards the lights.
# Reproduce their first sample without advancing a live game's grid.
func recorded_start(race, first_frame_ms: int) -> void:
	race.start()
	var elapsed := first_frame_ms*0.001
	race.countdown -= elapsed
	race.field.grid_delay = maxf(0,elapsed-race.field.FRAME_LIMIT)
	race.field.settle_grid(race.host.car,elapsed,race.duration,race.skill,elapsed)
	race.host._advance_course(0.0,true)

func pedals(gas: float, brake: float, steer: float) -> void:
	for action: String in ["accelerate","brake","steer_left","steer_right"]:
		Input.action_release(action)
	if gas > 0:
		Input.action_press("accelerate",gas)
	if brake > 0:
		Input.action_press("brake",brake)
	if steer != 0:
		Input.action_press("steer_right" if steer > 0 else "steer_left",absf(steer))

func key(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	scene._unhandled_input(event)

func capture(name: String) -> void:
	if not folder.is_empty():
		RenderingServer.force_draw()
		check(root.get_texture().get_image().save_png(folder.path_join(name+".png")) == OK,"Bild "+name)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
	scene = Start.new()
	scene.controls.path = "user://course-test.cfg"
	root.add_child(scene)
	await process_frame
	await process_frame
	await test_controls()
	for id in 3:
		key(KEY_F1 + id)
		key(KEY_5)
		await physics_frame
		await physics_frame
		await eight(id)
		await ramp()
	await reverse_and_drift()
	print("M02 | Fehler ",failures)
	quit(0 if failures == 0 else 1)

func test_controls() -> void:
	var controls := scene.controls
	controls.toggle()
	controls.defaults()
	await process_frame
	capture("belegung")
	controls.listen("brake",false)
	var input := InputEventKey.new()
	input.physical_keycode = KEY_K
	input.keycode = KEY_K
	input.pressed = true
	controls._input(input)
	check(input.is_action_pressed("brake"),"Tastaturbelegung")
	controls.listen("accelerate",true)
	var axis := InputEventJoypadMotion.new()
	axis.axis = JOY_AXIS_RIGHT_Y
	axis.axis_value = -1
	controls._input(axis)
	check(axis.is_action_pressed("accelerate"),"Achsenbelegung")
	var saved := ConfigFile.new()
	check(saved.load(controls.path) == OK and saved.has_section_key("keys","brake") and saved.has_section_key("pad","accelerate"),"Speichern")
	controls.defaults()
	controls.toggle()
	key(KEY_F5)
	check(scene.wheel_labels[0].visible and not scene.wheel_labels[1].visible,"Rad einzeln")
	key(KEY_F5)

func eight(id: int) -> void:
	var track := scene.path
	var car := scene.car
	var worst := 0.0
	var max_yaw := 0.0
	var slow := false
	var fast := false
	for tick in 7800:
		var old := scene.camera.heading
		var speed := car.linear_velocity.length()
		var target := track.ahead(clampf(speed*0.68,6,16))
		var local := car.to_local(target)
		var steer := clampf(atan2(local.x,-local.z)*1.2,-1,1)
		var desired := 10.0 if track.index < 145 else 20.0
		if track.index >= 180 and track.index < 219 or track.index >= 257 and track.index < 300:
			desired = 11.0
		pedals(clampf((desired-speed)*0.45,0,1),clampf((speed-desired)*0.22,0,1),steer)
		await physics_frame
		worst = maxf(worst,car.position.distance_to(track.point(track.index)))
		max_yaw = maxf(max_yaw,absf(angle_difference(old,scene.camera.heading)))
		if id == 0 and ((not slow and track.index >= 64) or (not fast and track.index >= 180)):
			await process_frame
			capture("schnell" if slow else "langsam")
			print("Bogen | km/h ",speed*3.6," | Höhe ",scene.camera.height," | Sicht bis Oberkante ab Wagen (m) ",
				scene.camera.height/tan(deg_to_rad(30))-scene.camera.height/tan(deg_to_rad(54)+atan(0.24*tan(deg_to_rad(24)))))
			if slow:
				fast = true
			slow = true
		if track.index >= track.COUNT or worst > 8:
			break
	print(car.stock_id," Acht | Index ",track.index," | Abstand max ",worst," | Kameraschritt max (°) ",rad_to_deg(max_yaw))
	check(track.index >= track.COUNT and worst < 6.5,"Acht")
	pedals(0,0,0)

func ramp() -> void:
	key(KEY_4)
	await physics_frame
	await physics_frame
	var car := scene.car
	var air := 0
	for tick in 1100:
		pedals(1 if car.position.z > -46 else 0,0,0)
		await physics_frame
		if not car.contacts:
			air += 1
	print(car.stock_id," Rampe | Flugticks ",air," | Kontakt ",car.contacts)
	check(air > 0 and not car.airborne_force and car.contacts == 4, "Rampe")
	pedals(0,0,0)

func reverse_and_drift() -> void:
	key(KEY_1)
	await physics_frame
	await physics_frame
	var car := scene.car
	pedals(0,1,0)
	for tick in 40:
		await physics_frame
	check(not car.reversing,"Zu früh im Rückwärtsgang")
	var yaw := scene.camera.heading
	for tick in 240:
		await physics_frame
	print("Rückwärts | z ",car.position.z," | Winkel ",scene.camera.heading)
	check(car.reversing and car.position.z > 2 and is_equal_approx(scene.camera.heading,yaw),"Rückwärtsfahrt")
	pedals(0,0,0)
	await physics_frame
	await physics_frame
	check(not car.reversing,"Neutralstellung")
	key(KEY_1)
	await physics_frame
	pedals(1,0,0)
	for tick in 640:
		await physics_frame
	pedals(0,0,0.8)
	Input.action_press("handbrake")
	var slip := 0.0
	var max_change := 0.0
	for tick in 120:
		var before := scene.camera.heading
		await process_frame
		var local := car.linear_velocity * car.global_basis
		slip = maxf(slip,absf(atan2(local.x,-local.z)))
		max_change = maxf(max_change,absf(angle_difference(before,scene.camera.heading))/scene.get_process_delta_time())
	print("Drift | Schlupfwinkel max ",rad_to_deg(slip)," | Kamera °/s ",rad_to_deg(max_change))
	check(slip > 0.2 and rad_to_deg(max_change) <= 90.01,"Drift")
	Input.action_release("handbrake")
	pedals(0,0,0)
