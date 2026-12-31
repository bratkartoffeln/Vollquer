extends "res://drive/yard.gd"

const Level = preload("../tracks/level.gd")
const Data = preload("design_data.gd")
const Runtime = preload("runtime_check.gd")
const Car = preload("../drive/kiesel.gd")
const Art = preload("../drive/visuals.gd")
const RaceUI = preload("../race/display.gd")
const Frame = preload("../race/input_frame.gd")
const Session = preload("../race/session.gd")
const Circuit = preload("../drive/circuit.gd")
const Eight = preload("../drive/eight.gd")
const Controls = preload("controls.gd")
const Chase = preload("../drive/chase.gd")
const STATIONS := [START, GRAVEL, CIRCLE, RAMP, Eight.CENTER]
const IDS := ["V01","V02","V03"]
var race_ui := RaceUI.new()
var session := Session.new()
var race_pending := false
var area_keys: Label
var help_panel: ColorRect
var circuit: Circuit
var yard_nodes: Array[Node] = []
var selection := 0
var path := Eight.new()
var controls := Controls.new()
var hints: Label
var wheel_labels: Array[Label] = []
var standard_hud: Array[CanvasItem] = []
var warning: Label
var driver := ""
var auto_gas := false
var switch_car := false
const INK := Color("111d29ed")
const AMBER := Color("ffbc39")
var data := Data.new()
var art := Art.new()
var car: Car
var camera := Chase.new()
var canvas := CanvasLayer.new()
var status_label: Label
var speed: Label
var telemetry: Label
var station := 0
var reset_hold := 0.0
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
	add_child(camera)
	build_hud()
	add_child(race_ui)
	session.data = data
	add_child(session)
	race_ui.start_requested.connect(_queue_race)
	race_ui.menu_requested.connect(open_menu)
	race_ui.leave_requested.connect(leave_race)
	if "--kranbogen" in OS.get_cmdline_user_args() or "--rennen" in OS.get_cmdline_user_args():
		station = 5
	spawn()
	if get_tree().get_meta("back_to_menu",false) or "--rennen" in OS.get_cmdline_user_args():
		open_menu()
	if "--import" in OS.get_cmdline_user_args() and not get_tree().get_meta("back_to_menu",false):
		get_tree().change_scene_to_file.call_deferred("res://scenes/tracks.tscn")
	print("OK | Startszene | Jolt | ", Engine.physics_ticks_per_second, " Hz | 1 aktiv | ",
		data.catalog.cars.size(), " im Katalog | ", active)

func open_menu() -> void:
	if session.running:
		session.stop()
	if not race_ui.menu.get_child_count():
		var track := Circuit.Track.new()
		if not track.build(data.track,false).is_empty():
			push_error("Ungültige Streckenvorschau")
			return
		race_ui.build_menu(track)
	session.start_seed = randi()
	race_ui.open_menu(selection,station == 6)
	car.freeze = true
	canvas.hide()

func leave_race() -> void:
	if session.running:
		session.stop()
	race_ui.menu.hide()
	race_ui.result.hide()
	car.freeze = false
	canvas.show()
	restart = true

func _queue_race() -> void:
	race_pending = true

func _start_race() -> void:
	race_pending = false
	if session.running:
		session.stop()
	station = 5+race_ui.choices[2]
	selection = race_ui.choices[1]
	reset_hold = 0.0
	switch_car = false
	change_model = false
	spawn()
	session.start(car,circuit,race_ui,[controls.options["ABS"].button_pressed,
		controls.options["Traktionskontrolle"].button_pressed,
		controls.options["Gegenlenken"].button_pressed,controls.options["Auto-Gas"].button_pressed])
	if session.equipment and DisplayServer.get_name() != "headless":
		session.instruments = Session.Instruments.new()
		race_ui.hud.add_child(session.instruments)
		session.add_child(session.instruments.scenery)
		session.instruments.setup(session.equipment,circuit.track,session.lines,controls.buttons)
	canvas.show()
	follow(0.0)

func _build_yard() -> void:
	var existing := get_children()
	build()
	art.yard(self)
	art.mark_eight(self,path)
	for child in get_children():
		if not child in existing:
			yard_nodes.append(child)

func _select_area() -> bool:
	if circuit and (station < 5 or circuit.track.reverse != (station == 6)):
		circuit.free()
		circuit = null
	if station < 5:
		if yard_nodes.is_empty():
			_build_yard()
		return true
	if circuit:
		return true
	for node in yard_nodes:
		node.free()
	yard_nodes.clear()
	art.gates.clear()
	circuit = Circuit.new()
	add_child(circuit)
	var error := circuit.build(data.track,station == 6)
	if error:
		push_error(error)
		get_tree().quit(1)
		return false
	return true

func spawn() -> void:
	if car:
		car.free()
	car = Car.new()
	var stock: Dictionary = data.lookup("cars",IDS[selection]).value
	driver = stock.name.to_upper() + "  ·  " + stock.drive
	car.setup(active,stock)
	add_child(car)
	art.body(car)
	reset_car()

func _show_area() -> void:
	if circuit:
		var direction := "Gegenrichtung" if circuit.track.reverse else "Normalrichtung"
		status_label.text = "T01   /   Kranbogen   ·   %s\nF9   Prüfpunkte, Belag & Tangente" % direction
		return
	status_label.text = "Godot %s\nJolt  %d Hz  ·  1 aktiv / %d im Katalog" % [
		Engine.get_version_info().string, Engine.physics_ticks_per_second, data.catalog.cars.size()]

func reset_car() -> void:
	path.index = 0
	if not _select_area():
		return
	_shadows(controls.options["Schatten"].button_pressed)
	_show_area()
	var at: Vector3
	var tangent := path.direction(0)
	var yaw := atan2(-tangent.x,-tangent.z) if station == 4 else 0.0
	if circuit:
		var slot := circuit.track.grid[0]
		var hit := circuit.ground(slot.origin)
		if hit.is_empty():
			push_error("Kein Boden unter dem Startfeld.")
			get_tree().quit(1)
			return
		at = hit.position + Vector3.UP*car.height
		yaw = slot.basis.get_euler().y
	else:
		at = STATIONS[station]
		at.y = car.height
	car.reset_at(at,0.0,yaw)
	camera.reset(yaw)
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

func panel(at: Vector2, size: Vector2, color: Color = INK) -> ColorRect:
	var rect := ColorRect.new()
	rect.position = at
	rect.size = size
	rect.color = color
	canvas.add_child(rect)
	return rect

func build_hud() -> void:
	add_child(canvas)
	panel(Vector2(24,24),Vector2(314,96))
	panel(Vector2(24,24),Vector2(6,96),AMBER)
	label(Vector2(46,32),23,AMBER,"VOLLQUER    /    0.0.10")
	status_label = label(Vector2(46,67),14,Color.WHITE,"")
	help_panel = panel(Vector2(24,624),Vector2(807,72))
	area_keys = label(Vector2(42,632),16,Color.WHITE,"")
	hints = label(Vector2(42,662),15,AMBER,"")
	panel(Vector2(914,576),Vector2(342,120))
	panel(Vector2(914,576),Vector2(342,4),AMBER)
	speed = label(Vector2(934,584),35,Color.WHITE,"")
	telemetry = label(Vector2(934,636),16,AMBER,"")
	standard_hud.assign(canvas.get_children())
	warning = label(Vector2(510,32),22,AMBER,"")
	warning.add_theme_constant_override("outline_size",6)
	for i in 4:
		var wheel := label(Vector2(916,28+i*38),16,Color.WHITE,"")
		wheel.add_theme_constant_override("outline_size",5)
		wheel.visible = false
		wheel_labels.append(wheel)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color("050e1ccc")
	shade.visible = false
	canvas.add_child(shade)
	canvas.add_child(controls)
	controls.options["Schatten"].toggled.connect(_shadows)
	controls.visibility_changed.connect(func() -> void:
		shade.visible = controls.visible
		if session.running:
			race_ui.hud.visible = not controls.visible)

func _shadows(enabled: bool) -> void:
	get_tree().set_group("track_sun","shadow_enabled",enabled)

func _physics_process(dt: float) -> void:
	if not car:
		return
	if race_pending:
		_start_race()
		return
	if race_ui.menu.visible:
		return
	if switch_car:
		spawn()
		switch_car = false
	if change_model:
		active = Car.ADVANCED if active == Car.EASY else Car.EASY
		spawn()
		change_model = false
	reset_hold = reset_hold + dt if Input.is_action_pressed("reset_vehicle") else 0.0
	var manual := reset_hold >= 0.7 and reset_hold - dt < 0.7
	if not session.running and (restart or car.position.y < -3 or manual):
		reset_car()
	car.abs_enabled = controls.options["ABS"].button_pressed
	car.traction = controls.options["Traktionskontrolle"].button_pressed
	car.assist = controls.options["Gegenlenken"].button_pressed
	camera.north = controls.options["Nordkamera"].button_pressed
	auto_gas = controls.options["Auto-Gas"].button_pressed
	if session.running:
		car.abs_enabled = session.aids[0]
		car.traction = session.aids[1]
		car.assist = session.aids[2]
		auto_gas = session.aids[3]
	var brake := Input.get_action_strength("brake")
	var gas := 1.0 if auto_gas and brake == 0 and not car.reversing else Input.get_action_strength("accelerate")
	var frame := Frame.new(session.race.tick+1,0)
	frame.gas = gas
	frame.brake = brake
	frame.steer = Input.get_axis("steer_left","steer_right")
	frame.handbrake = Input.is_action_pressed("handbrake")
	frame.reset = manual
	frame.boost = Input.is_action_pressed("boost")
	frame.item = not manual and Input.is_action_just_pressed("use_item")
	if session.running:
		var old_resets := session.race.drivers[0].resets
		var hidden := session.race.drivers[0].respawning
		var can_drive := session.step(frame,dt)
		var player := session.race.drivers[0]
		if not player.respawning and (hidden or old_resets != player.resets):
			camera.reset(car.rotation.y)
			camera.ground_y = car.position.y-car.height
		if not can_drive:
			if race_ui.result.visible:
				canvas.hide()
			return
	else:
		frame.apply(car,dt)
	if station == 4:
		path.follow(car.position)

func follow(dt: float) -> void:
	var center := car.get_global_transform_interpolated().origin
	var reverse := car.reversing or car.linear_velocity.dot(car.global_basis.z) > 0.2
	camera.arcade = car.systems != null and car.systems.arcade
	if not standard_hud.is_empty() and standard_hud[0].visible == camera.arcade:
		for field in standard_hud:
			field.visible = not camera.arcade
	if camera.arcade:
		camera.surge = 1.0 if car.systems.boosting else 0.0
		camera.preview = session.instruments.preview if session.instruments else Vector3.ZERO
	camera.follow(dt,center-Vector3.UP*car.height,car.linear_velocity,reverse,
			path if station == 4 else null,car.contacts >= 2,Input.is_action_pressed("look_back"))
	if session.running and session.cars.size() > 1 and session.race.tick < 120:
		# Frame the entire grid, then return to the chase camera by the first second.
		var grid := circuit.track.grid
		var middle := grid[0].origin.lerp(grid[-1].origin,0.5)
		var overview := middle + camera.basis.z*52
		camera.position = overview.lerp(camera.position,smoothstep(-180,120,session.race.tick))
		race_ui.mark_player(camera.unproject_position(center))
	for gate in (circuit.art.gates if circuit else art.gates):
		gate.visible = gate.global_position.distance_to(center) > 9.0
	warning.text = ""
	if circuit and circuit.debug.visible:
		warning.text = circuit.inspect(car.position)
		warning.position.x = 374
	else:
		warning.position.x = 510
	if station == 4:
		var distance := path.turn_distance()
		if distance < 85 and not camera.is_position_in_frustum(path.ahead(distance)):
			var arrow := "↰" if posmod(path.index,320) < 80 or posmod(path.index,320) > 240 else "↱"
			warning.text = "%s   Kurve in %d m" % [arrow,roundi(distance)]

func _process(dt: float) -> void:
	if not car:
		return
	follow(dt)
	help_panel.visible = session.equipment == null
	hints.visible = help_panel.visible
	area_keys.visible = help_panel.visible
	if session.instruments:
		session.instruments.driving_sound = controls.options["Fahrton"].button_pressed
		session.instruments.show_map = not wheel_labels[0].visible
	hints.text = "F4  Radwerte     Tab  Radmodell     Esc  Belegung & Fahrhilfen     %s halten  Zurücksetzen" % controls.buttons.reset_vehicle[0].text
	area_keys.text = "1–5  Prüfgelände      6 / 7  Kranbogen ±      F1–F3  Wagen      8  Rennen & Zeitfahrt      0  Erfurt"
	if session.running:
		area_keys.text = "T01    /    KRANBOGEN     ·     8   Auswahl      Enter   Neustart      Esc   Pause"
		hints.text = "F4   Radwerte     F9   Strecke     %s halten   Zurücksetzen     Fahrhilfen ab nächstem Start" % controls.buttons.reset_vehicle[0].text
	speed.text = "%03d  km/h    %s" % [roundi(car.linear_velocity.length()*3.6),"R" if car.reversing else str(car.gear)]
	telemetry.text = "%s   /   %s\n%d U/min    ·    %d/4 Räder am Boden" % [
		driver,active,roundi(car.rpm),car.contacts]
	if session.running and car.freeze:
		telemetry.text = "%s   /   %s\n%s" % [driver,active,"Am Start" if session.race.tick < 0 else "Stillstand"]
	for i in 4:
		if wheel_labels[i].visible:
			var w := car.wheels[i]
			var load_n: float = w.spring_force if w is Car.Easy else w.y_force
			var slip: Vector2 = w.slip_vector if w is Car.Easy else w.slip_vec
			wheel_labels[i].text = "%s    %4d N    %+.2f    %4d U/min" % [
				["VL","VR","HL","HR"][i],roundi(load_n),slip.y,roundi(w.spin*60/TAU)]

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if race_ui.menu.visible and event is InputEventKey and event.pressed and event.keycode == KEY_9 and Level.first() >= 0:
		get_tree().change_scene_to_file("res://scenes/tracks.tscn")
		return
	if race_ui.menu.visible or race_ui.result.visible:
		race_ui.handle(event)
		return
	if event.is_action_pressed("pause") or (event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed):
		controls.toggle()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_0 and not session.running and not controls.visible:
			get_tree().change_scene_to_file("res://world/erfurt.tscn")
			return
		if event.keycode == KEY_8:
			open_menu()
			return
		if session.running:
			if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
				_queue_race()
			if event.keycode < KEY_F4 or event.keycode > KEY_F9:
				return
		if event.keycode >= KEY_1 and event.keycode <= KEY_7:
			station = event.keycode - KEY_1
			restart = true
		elif event.keycode >= KEY_F1 and event.keycode <= KEY_F3:
			selection = event.keycode - KEY_F1
			switch_car = true
		elif event.keycode == KEY_F4:
			var show_all := not wheel_labels[0].visible
			for field in wheel_labels:
				field.visible = show_all
		elif event.keycode >= KEY_F5 and event.keycode <= KEY_F8:
			var field := wheel_labels[event.keycode-KEY_F5]
			field.visible = not field.visible
		elif event.keycode == KEY_F9 and circuit:
			circuit.debug.visible = not circuit.debug.visible
		elif event.keycode == KEY_TAB:
			change_model = true
