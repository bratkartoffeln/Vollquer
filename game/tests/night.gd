extends "res://tests/native.gd"
const PROFILE := "user://night-test.cfg"

func open_courses(mode: String) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant",mode)
	cfg.save(PROFILE.get_basename()+"-start.cfg")
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = PROFILE
	root.add_child(game)
	game.front.free_mode = true
	game.front.page = Main.Menu.COURSES
	game.front.row = 0
	await shot("courses-"+mode)

func lamps() -> void:
	var lights := Main.RearLights.new()
	var paint := ShaderMaterial.new()
	paint.shader = preload("../tracks/terrain.gdshader")
	for model in 11:
		var shell := game.fleet.part(model*5)
		game.add_child(shell)
		lights.night = true
		lights.show_on(shell,model,0)
		var pair := shell.get_node("RearLights")
		check(pair.get_child_count()==6,"Scheinwerferpaar "+str(model))
		lights.project(paint)
		var front: Vector4 = paint.get_shader_parameter("headlights")[0]
		var rear: Vector4 = paint.get_shader_parameter("rear_lamps")[0]
		var tail: float = paint.get_shader_parameter("rear_axes")[0].z
		check(front.z<0 and front.w>0 and rear.z>0,"Ausrichtung "+str(model))
		check(pair.get_child(4).position.x<0 and pair.get_child(5).position.x>0,"Getrennte Lampen")
		lights.show_on(shell,model,1)
		lights.project(paint)
		check(tail>0.24 and tail<paint.get_shader_parameter("rear_axes")[0].z,"Rot zwischen Tag und Bremse")
		lights.night = false
		lights.show_on(shell,model,0)
		lights.project(paint)
		check(not pair.get_child(4).visible and not pair.get_child(5).visible and not paint.get_shader_parameter("night"),"Tag")
		shell.free()

func run() -> void:
	ConfigFile.new().save(PROFILE.get_basename()+"-var-eigen.cfg")
	await open_courses("eigen")
	var menu := game.front
	game.variants.extras.time_of_day = "original"
	check(game.night_course(6) and not game.night_course(0),"Tokio startet nachts")
	check(menu.boxes.size()==8 and menu.night_button.has_area(),"Acht Strecken und Tageszeit")
	for box in menu.boxes:
		check(not box.intersects(menu.night_button),"Freie Kartenwahl")
	keypress(KEY_RIGHT)
	check(game.night_course(0) and menu.row==0,"Tastatur")
	joy(JOY_BUTTON_DPAD_LEFT)
	check(not game.night_course(0),"Gamepad")
	menu.row = 6
	click(menu.night_button.get_center())
	check(not game.night_course(6) and menu.row==6 and menu.visible,"Tag in Tokio per Maus")
	keypress(KEY_ENTER)
	check(game.index==6 and not game.rear_lights.night and game.level.paint.get_shader_parameter("tokyo"),"Tokio bei Tag")
	check(game.level.shade.get_shader_parameter("tokyo_day"),"Laternen bei Tag aus")
	lamps()
	game.queue_free()
	await process_frame
	await open_courses("eigen")
	check(game.race.config.has_section_key("night","6") and not game.night_course(6),"Gespeicherte Wahl")
	for track in Main.Level.course_count():
		game.front.row = track
		if not game.night_course(track):
			keypress(KEY_RIGHT)
		check(game.choose(track,track%2==1) and game.rear_lights.night,"Nacht auf Strecke "+str(track))
		check(game.level.paint.get_shader_parameter("tokyo")==bool(track==6),"Tokio-Farben nur in Japan")
		if track==6:
			check(not game.level.shade.get_shader_parameter("tokyo_day"),"Laternen bei Nacht an")
	game.race.track = 6
	game.race.mode = Race.SINGLE
	game.go(false)
	await shot("night-grid")
	game.rear_lights.project(game.level.paint)
	check(game.level.paint.get_shader_parameter("rear_count")==6,"Licht für sechs Wagen im Startfeld")
	game.queue_free()
	await process_frame
	await open_courses("classic")
	keypress(KEY_RIGHT)
	check(not game.front.night_button.has_area() and not game.race.config.has_section("night"),"Classic unverändert")
	game.queue_free()
	await process_frame
	print("Tageszeit | Fehler ",failures)
	quit(int(failures!=0))
