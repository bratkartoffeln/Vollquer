extends "res://drive/yard.gd"

const Data = preload("design_data.gd")
const Runtime = preload("runtime_check.gd")
const Car = preload("../drive/kiesel.gd")
const Art = preload("../drive/visuals.gd")
const STATIONS := [START, GRAVEL, CIRCLE, RAMP]
const INK := Color("111d29ed")
const AMBER := Color("ffbc39")
var data := Data.new()
var art := Art.new()
var car: Car
var camera := Camera3D.new()
var canvas := CanvasLayer.new()
var status_label: Label
var speed: Label
var telemetry: Label
var station := 0
var reset_hold := 0.0
var heading := 0.0
var active := Car.EASY
var change_model := false
var restart := false

func _ready() -> void:
	var reason := Runtime.error(get_tree())
	if reason.is_empty():
		reason = data.load_files()
	if not reason.is_empty():
		push_error(reason)
		get_tree().quit(1)
		return
	build()
	art.yard(self)
	add_child(camera)
	camera.current = true
	camera.fov = 48
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	build_hud()
	spawn()
	print("OK | Startszene | Jolt | ", Engine.physics_ticks_per_second, " Hz | 1 aktiv | ",
		data.catalog.cars.size(), " im Katalog | ", active)

func spawn() -> void:
	if car:
		car.free()
	car = Car.new()
	car.setup(active, data.lookup("cars","V01").value)
	add_child(car)
	art.body(car)
	reset_car()
	status_label.text = "Godot %s\nJolt  %d Hz  ·  1 aktiv / %d im Katalog" % [
		Engine.get_version_info().string, Engine.physics_ticks_per_second, data.catalog.cars.size()]

func reset_car() -> void:
	car.reset_at(STATIONS[station])
	heading = 0.0
	follow(0.0)
	restart = false

func label(at: Vector2, size: int, color: Color, value: String) -> Label:
	var field := Label.new()
	field.position = at
	field.add_theme_font_size_override("font_size",size)
	field.add_theme_color_override("font_color",color)
	field.text = value
	canvas.add_child(field)
	return field

func panel(at: Vector2, size: Vector2, color: Color = INK) -> void:
	var rect := ColorRect.new()
	rect.position = at
	rect.size = size
	rect.color = color
	canvas.add_child(rect)

func build_hud() -> void:
	add_child(canvas)
	panel(Vector2(24,24),Vector2(350,111))
	panel(Vector2(24,24),Vector2(6,111),AMBER)
	label(Vector2(46,32),26,AMBER,"VOLLQUER    /    M01")
	status_label = label(Vector2(46,73),14,Color.WHITE,"")
	panel(Vector2(24,610),Vector2(795,86))
	label(Vector2(44,621),18,Color.WHITE,"1   Asphalt       2   Schotter       3   Kreisbahn       4   Rampe       Tab   Modell wechseln")
	label(Vector2(44,657),16,AMBER,"WASD / Pfeile   Fahren       Leertaste   Handbremse       R halten   Zurücksetzen       Esc   Ende")
	panel(Vector2(926,574),Vector2(330,122))
	panel(Vector2(926,574),Vector2(330,4),AMBER)
	speed = label(Vector2(948,580),38,Color.WHITE,"")
	telemetry = label(Vector2(950,638),16,AMBER,"")

func _physics_process(dt: float) -> void:
	if not car:
		return
	if change_model:
		active = Car.ADVANCED if active == Car.EASY else Car.EASY
		spawn()
		change_model = false
	reset_hold = reset_hold + dt if Input.is_action_pressed("reset_vehicle") else 0.0
	if restart or car.position.y < -3 or (reset_hold >= 0.7 and reset_hold - dt < 0.7):
		reset_car()
	car.step(dt, Input.get_action_strength("accelerate"), Input.get_action_strength("brake"),
		Input.get_axis("steer_left","steer_right"), Input.is_action_pressed("handbrake"))
	for i in 4:
		var w := car.wheels[i]
		var rim := car.rims[i]
		rim.position.y = -w.spring_current_length if w is Car.Easy else -w.spring_curr_length
		rim.rotate_x(-w.spin*dt)

func follow(dt: float) -> void:
	heading = lerp_angle(heading,car.rotation.y,1.0-exp(-9*dt))
	var direction := Vector3.FORWARD.rotated(Vector3.UP,heading)
	var center := car.get_global_transform_interpolated().origin
	camera.position = center - direction * 9.5 + Vector3.UP*7.9
	camera.look_at(center + direction * 3.25)
	for gate in art.gates:
		gate.visible = gate.global_position.distance_to(center) > 8.0

func _process(dt: float) -> void:
	if not car:
		return
	follow(dt)
	speed.text = "%03d  km/h    %d" % [roundi(car.linear_velocity.length()*3.6),car.gear]
	telemetry.text = "KIESEL 73    /    %s\n%d U/min    ·    %d/4 Räder am Boden" % [
		active.to_upper(),roundi(car.rpm),car.contacts]

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_tree().quit()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_4:
			station = event.keycode - KEY_1
			restart = true
		elif event.keycode == KEY_TAB:
			change_model = true
