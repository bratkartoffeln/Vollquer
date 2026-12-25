extends SceneTree
## Run with: godot --headless --path game --script tests/headless.gd

const DesignData = preload("res://scripts/design_data.gd")
const RuntimeCheck = preload("res://scripts/runtime_check.gd")
const StartScene = preload("res://scenes/start.tscn")
var checks: int = 0
var failures: int = 0
var data := DesignData.new()

func _initialize() -> void:
	call_deferred("_run")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FEHLER | ", message)

func _run() -> void:
	check(RuntimeCheck.error(self).is_empty(), RuntimeCheck.error(self))
	var reason: String = data.load_files()
	check(reason.is_empty(), "Datenimport: " + reason)
	if not reason.is_empty():
		quit(1)
		return
	print("OK | Godot-Loader | Versionen, IDs, Events, Fortschritt, Credits, Teile, Cups, Kranbogen")
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() == 2 and args[0] == "--car":
		var selected: Dictionary = data.lookup("cars", args[1])
		if not selected.ok:
			printerr("FEHLER | ", selected.error)
			quit(1)
			return
	_test_queries()
	_test_rejections()
	_test_input()
	var scene: Node3D = StartScene.instantiate()
	root.add_child(scene)
	check(scene.get_node_or_null("Testflaeche") is StaticBody3D, "Testfläche nicht erstellt.")
	check(root.get_camera_3d() != null, "Aktive Kamera fehlt.")
	check(scene.status_label.text.contains("12 im Katalog"), "Debugfeld fehlt oder unvollständig.")
	for tick in range(120):
		await physics_frame
		check(Engine.physics_ticks_per_second == 120, "Physiktakt verändert.")
	# Defer from the pre-step signal so the space is unlocked for the query.
	await process_frame
	# The origin is a material boundary. Check the actual lanes, excluding the car.
	for x: int in [-16, 16]:
		var ray := PhysicsRayQueryParameters3D.create(Vector3(x, 5, 0), Vector3(x, -2, 0), 1)
		var hit: Dictionary = root.world_3d.direct_space_state.intersect_ray(ray)
		var expected := "Testflaeche" if x < 0 else "Schotter"
		check(not hit.is_empty() and hit.collider.name == expected, "Bodenkollision fehlt auf " + expected)
	print("OK | In-Game | Kamera, Debugfeld, Bodenstrahl | 120 Physikschritte")
	await _test_drive(scene)
	scene.queue_free()
	await process_frame
	print("%s | M00 + M01 | %d Prüfungen | %d Fehler" % ["OK" if failures == 0 else "FEHLER", checks, failures])
	quit(0 if failures == 0 else 1)

func _test_queries() -> void:
	check(data.lookup("cars", "V01").value.name == "Kiesel 73", "V01 nicht geladen.")
	var bad: Dictionary = data.lookup("cars", "V99")
	check(not bad.ok and bad.error.contains("V99"), "Ungültige ID nicht verständlich abgelehnt.")
	print("OK | Negativfall | ", bad.error)
	check(not data.lookup("unknown", "V01").ok, "Unbekannte Gruppe akzeptiert.")
	check(data.build_pi("V02", ["B01"]).value == 455, "PI 455 erwartet.")
	check(data.build_pi("V02", ["B01", "B06"]).value == 467, "PI 467 erwartet.")
	check(not data.build_pi("V02", ["B01", "B02"]).ok, "Doppelter Slot akzeptiert.")
	check(not data.build_pi("V02", ["B99"]).ok, "Unbekanntes Teil akzeptiert.")
	check(not data.build_pi("V99", []).ok, "Unbekanntes Fahrzeug akzeptiert.")
	var copy: Dictionary = data.lookup("cars", "V01").value
	copy.pi = 9999
	check(data.lookup("cars", "V01").value.pi == 390, "Abfrage überschreibt Seriendaten.")

func _test_rejections() -> void:
	var original_k: Dictionary = data.catalog.duplicate(true)
	var original_t: Dictionary = data.track.duplicate(true)
	var cases: Array[String] = ["version", "duplicate", "car_id", "track_id", "chapter", "reverse",
		"time", "duel", "starter", "reward", "slot", "effect", "cup", "points", "node",
		"endpoint", "cp", "reset", "grid", "length", "coordinate", "missing", "type"]
	for name: String in cases:
		var k: Dictionary = original_k.duplicate(true)
		var t: Dictionary = original_t.duplicate(true)
		match name:
			"version": k.version = 2
			"duplicate": k.cars[1].id = "V01"
			"car_id": k.events[4].rival_car = "V99"
			"track_id": k.events[0].track = "T99"
			"chapter": k.events[0].chapter = 99
			"reverse": k.events[0].reverse = true
			"time": k.events[1].target_s = -1
			"duel": k.events[4].items = true
			"starter": k.cars[0].unlock = 2
			"reward": k.events[0].credits_first = 999
			"slot": k.parts[0].slot = "Unbekannt"
			"effect": k.parts[0].key = "Unbekannt"
			"cup": k.cups[0].tracks[0] = "T99"
			"points": k.points[0] = 999
			"node": t.split_node = 999
			"endpoint": t.shortcut[0][0] += 1
			"cp": t.cp_nodes[1] = t.cp_nodes[0]
			"reset": t.reset_nodes = []
			"grid": t.grid_rows = 5
			"length": t.main_m += 1
			"coordinate": t.loop[0][0] = INF
			"missing": k.cars[0].erase("id")
			"type": k.events[0].laps = "drei"
		var reason: String = data.load_documents(k, t)
		check(not reason.is_empty(), "Ungültige Daten akzeptiert: " + name)
		check(data.catalog.is_empty() and data.track.is_empty(), "Teilzustand nach Fehler: " + name)
	check(not data.load_documents([], null).is_empty(), "Falscher Wurzeltyp akzeptiert.")
	check(not data.load_files("res://data/fehlt.json").is_empty(), "Fehlende Datei akzeptiert.")
	check(not data.load_files("res://tests/invalid.json").is_empty(), "Kaputtes JSON akzeptiert.")
	check(data.load_documents(original_k, original_t).is_empty(), "Wiederherstellung nach ungültigem Laden scheitert.")
	print("OK | Negativdaten | ", cases.size(), " Mutationen + Wurzeltyp, fehlende Datei, JSON-Syntax")

func _test_input() -> void:
	for action: String in ["accelerate", "brake", "steer_left", "steer_right", "handbrake",
		"boost", "use_item", "look_back", "reset_vehicle", "pause"]:
		check(InputMap.has_action(action) and InputMap.action_get_events(action).size() >= 2,
			"Tastatur-/Gamepad-Belegung fehlt: " + action)
		check(is_equal_approx(InputMap.action_get_deadzone(action), 0.08), "Totzone falsch: " + action)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	check(key.is_action_pressed("accelerate") == false, "Losgelassene Taste aktiv.")
	key.pressed = true
	check(key.is_action_pressed("accelerate"), "W nicht als Gas erkannt.")
	var trigger := InputEventJoypadMotion.new()
	trigger.axis = JOY_AXIS_TRIGGER_RIGHT
	trigger.axis_value = 1.0
	check(trigger.is_action_pressed("accelerate"), "RT nicht als Gas erkannt.")

func _test_drive(scene: Node3D) -> void:
	var start: Vector3 = scene.car.position
	Input.action_press("accelerate")
	for tick in 240:
		await physics_frame
	Input.action_release("accelerate")
	check(scene.car.position.z < start.z - 4.0, "Kein Vortrieb")
	check(scene.car.contacts == 4, "Vier Radkontakte erwartet")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_2
	scene._unhandled_input(key)
	await physics_frame
	await physics_frame
	check(scene.car.wheels[0].get_collider().is_in_group("Gravel"), "Schotter verfehlt")
	var state: Dictionary = scene.car.snapshot()
	var broken := state.duplicate(true)
	broken.gear = 99
	check(not scene.car.restore(broken) and scene.car.snapshot() == state, "Ungültiger Gang übernommen")
	var transferred: Dictionary = bytes_to_var(var_to_bytes(state))
	scene.spawn()
	check(scene.car.restore(transferred) and scene.car.snapshot() == state, "Transfer auf neuen Wagen")
	key.keycode = KEY_TAB
	scene._unhandled_input(key)
	await physics_frame
	await physics_frame
	check(scene.car.model == "Advanced" and not scene.car.restore(state), "Modellwechsel/Zustandsgrenze")
	Input.action_press("accelerate")
	for tick in 180:
		await physics_frame
	Input.action_release("accelerate")
	check(scene.car.position.z < -1.0, "Kein Vortrieb auf Schotter")
	Input.action_press("reset_vehicle")
	for tick in 80:
		await physics_frame
	check(scene.car.position.z < -1.0, "Zu frühes Rücksetzen")
	for tick in 8:
		await physics_frame
	Input.action_release("reset_vehicle")
	check(absf(scene.car.position.z) < 0.1 and scene.car.contacts == 4, "Rücksetzen fehlgeschlagen")
