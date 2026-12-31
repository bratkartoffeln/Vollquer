extends PanelContainer
## Bindings stay in the local Godot user directory.
const ACTIONS := {"accelerate":"Gas", "brake":"Bremse / rückwärts", "steer_left":"Links",
	"steer_right":"Rechts","handbrake":"Handbremse","boost":"Schub","use_item":"Extra",
	"look_back":"Rückblick","reset_vehicle":"Zurücksetzen","pause":"Pause"}
const FILE := "user://controls.cfg"
const RESERVED := [KEY_F1,KEY_F2,KEY_F3,KEY_F4,KEY_F5,KEY_F6,KEY_F7,KEY_F8,
	KEY_0,KEY_M,KEY_C,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_F9,KEY_ENTER,KEY_KP_ENTER,KEY_TAB,KEY_ESCAPE]
var config := ConfigFile.new()
var buttons: Dictionary = {}
var waiting := ""
var pad := false
var note := Label.new()
var zone := HSlider.new()
var options: Dictionary = {}
var path := FILE

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	position = Vector2(226,66)
	custom_minimum_size = Vector2(828,588)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("101c28")
	style.set_content_margin_all(22)
	add_theme_stylebox_override("panel",style)
	config.load(path)
	var stack := VBoxContainer.new()
	add_child(stack)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",16)
	stack.add_child(grid)
	grid.add_theme_constant_override("v_separation",8)
	for text: String in ["BEDIENUNG","TASTATUR","GAMEPAD"]:
		var title := Label.new()
		title.text = text
		title.modulate = Color("ffbc39")
		grid.add_child(title)
	for action: String in ACTIONS:
		var label := Label.new()
		label.text = ACTIONS[action]
		grid.add_child(label)
		buttons[action] = []
		for controller: bool in [false,true]:
			var button := Button.new()
			button.custom_minimum_size.x = 280
			button.pressed.connect(listen.bind(action,controller))
			grid.add_child(button)
			buttons[action].append(button)
	var aids := HBoxContainer.new()
	stack.add_child(aids)
	for option: String in ["ABS","Traktionskontrolle","Gegenlenken","Nordkamera","Auto-Gas"]:
		var check := CheckButton.new()
		check.text = option
		check.button_pressed = config.get_value("aids",option,options.size() < 3)
		check.toggled.connect(save_option.bind(option))
		aids.add_child(check)
		options[option] = check
	var bar := HBoxContainer.new()
	stack.add_child(bar)
	var caption := Label.new()
	bar.add_child(caption)
	zone.min_value = 0
	zone.max_value = 40
	zone.step = 1
	zone.value = config.get_value("input","zone",8)
	zone.custom_minimum_size.x = 220
	zone.value_changed.connect(func(value: float) -> void:
		set_zone(value,caption)
		save_option(value,"zone","input"))
	bar.add_child(zone)
	var audio := CheckBox.new()
	audio.text = "Fahrton"
	audio.button_pressed = config.get_value("aids","Fahrton",true)
	audio.toggled.connect(save_option.bind("Fahrton"))
	options["Fahrton"] = audio
	bar.add_child(audio)
	var shadows := CheckBox.new()
	shadows.text = "Schatten"
	shadows.button_pressed = config.get_value("aids","Schatten",false)
	shadows.toggled.connect(save_option.bind("Schatten"))
	options["Schatten"] = shadows
	bar.add_child(shadows)
	set_zone(zone.value,caption)
	for item: String in ["Standard","Weiter","Beenden"]:
		var button := Button.new()
		button.text = item
		bar.add_child(button)
		match item:
			"Standard": button.pressed.connect(defaults)
			"Weiter": button.pressed.connect(toggle)
			"Beenden": button.pressed.connect(get_tree().quit)
	stack.add_child(note)
	note.text = "Feld wählen und neue Eingabe drücken. Esc bricht die Belegung ab."
	apply_bindings()

func set_zone(value: float, caption: Label) -> void:
	caption.text = "Totzone   %02d %%    " % value
	for action: String in ACTIONS:
		InputMap.action_set_deadzone(action,value/100.0)

func save_option(value: Variant, key: String, section: String = "aids") -> void:
	config.set_value(section,key,value)
	if config.save(path) != OK:
		note.text = "Einstellungen konnten nicht gespeichert werden."

func defaults() -> void:
	config.clear()
	InputMap.load_from_project_settings()
	zone.value = 8
	for option: String in options:
		options[option].button_pressed = option in ["ABS","Traktionskontrolle","Gegenlenken","Fahrton"]
	config.save(path)
	apply_bindings()
	note.text = "Standardbelegung wiederhergestellt."

func toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	waiting = ""
	if visible:
		buttons.accelerate[0].grab_focus()

func listen(action: String, controller: bool) -> void:
	waiting = action
	pad = controller
	note.text = ACTIONS[action] + "   ·   " + ("Gamepad bewegen oder Taste drücken" if pad else "Taste drücken")

func apply_bindings() -> void:
	for action: String in ACTIONS:
		for controller: bool in [false,true]:
			var section := "pad" if controller else "keys"
			var entry: InputEvent = config.get_value(section,action) if config.has_section_key(section,action) else null
			var names := PackedStringArray()
			for old in InputMap.action_get_events(action):
				if (old is InputEventKey) == controller:
					continue
				if entry:
					InputMap.action_erase_event(action,old)
				else:
					names.append(describe(old))
			if entry:
				InputMap.action_add_event(action,entry)
				names.append(describe(entry))
			buttons[action][int(controller)].text = " / ".join(names)

func describe(event: InputEvent) -> String:
	if event is InputEventKey:
		return OS.get_keycode_string(event.physical_keycode if event.physical_keycode else event.keycode)
	if event is InputEventJoypadMotion:
		if event.axis == JOY_AXIS_LEFT_X:
			return "Stick links   →" if event.axis_value > 0 else "Stick links   ←"
		if event.axis == JOY_AXIS_TRIGGER_RIGHT:
			return "RT"
		if event.axis == JOY_AXIS_TRIGGER_LEFT:
			return "LT"
		return "Achse %d %s" % [event.axis,"+" if event.axis_value > 0 else "−"]
	return {0:"A",2:"X",3:"Y",6:"Menü",9:"LB",10:"RB"}.get(event.button_index,"Taste %d" % event.button_index)

func _input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if waiting.is_empty():
		if event.is_action_pressed("pause") or (event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed):
			get_viewport().set_input_as_handled()
			toggle()
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion):
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
		waiting = ""
		note.text = "Abgebrochen."
		return
	if (event is InputEventKey) == pad:
		return
	var binding: InputEvent
	if event is InputEventJoypadMotion:
		if absf(event.axis_value) < 0.65:
			return
		binding = InputEventJoypadMotion.new()
		binding.axis = event.axis
		binding.axis_value = signf(event.axis_value)
	elif not event.is_pressed() or event.is_echo():
		return
	elif event is InputEventKey:
		if event.keycode in RESERVED:
			note.text = "Für das Prüfgelände reserviert. Andere Taste wählen."
			return
		binding = InputEventKey.new()
		binding.physical_keycode = event.physical_keycode
	else:
		binding = InputEventJoypadButton.new()
		binding.button_index = event.button_index
	binding.device = -1
	for action: String in ACTIONS:
		if action != waiting and InputMap.action_has_event(action,binding):
			note.text = "Bereits belegt für " + ACTIONS[action] + ". Andere Eingabe wählen."
			return
	note.text = ACTIONS[waiting] + "   ·   " + describe(binding)
	save_option(binding,waiting,"pad" if pad else "keys")
	waiting = ""
	apply_bindings()
