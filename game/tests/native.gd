extends "res://tests/course.gd"
const Main = preload("../classic/main.gd")
const Race = preload("../tracks/competition.gd")
var game: Main

func keypress(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	game._unhandled_input(event)

func joy(button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	game._unhandled_input(event)

func click(pos: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = pos
	event.pressed = true
	game._unhandled_input(event)

func retry_controls() -> void:
	var race := game.race
	race.mode = Race.CUP
	game.go(false)
	for attempt in 2:
		race.field.order.assign([1,2,3,0,4,5])
		race.field.finish_times.fill(100)
		race.time = 100
		race.finish()
		keypress(KEY_ENTER)
		keypress(KEY_ENTER)
		joy(JOY_BUTTON_DPAD_DOWN)
		check(race.retry_menu() and race.quit_selected,"Steuerkreuz wählt Beenden")
		if attempt==0:
			joy(JOY_BUTTON_DPAD_UP)
		joy(JOY_BUTTON_A)
		joy(JOY_BUTTON_A)
		for tick in 250:
			await physics_frame
		if attempt==0:
			check(race.state==Race.GRID and race.retries==2 and not game.front.visible,"Neustart über Controller")
		else:
			await process_frame
			await process_frame
			check(game.front.visible and game.front.page==Main.Menu.HOME and race.retries==2,"Zurück im Hauptmenü")

func shot(title: String) -> void:
	await process_frame
	await process_frame
	capture(title)

const Duel = preload("../classic/duel.gd")

func duel() -> void:
	var pair := load("res://classic/duel.tscn").instantiate() as Duel
	root.add_child(pair)
	check(pair.views[0].size==Vector2i(640,720) and pair.views[1].size==pair.views[0].size
		and pair.views[0].get_parent().position.x==640 and pair.views[1].get_parent().position.x==0,
		"Zwei volle Bildhöhen mit Spieler eins rechts")
	check(pair.field.cars.size()==6 and pair.rivals.size()==4 and pair.field.effects[1].driver==null,
		"Zwei Spieler und vier gemeinsame Gegner")
	for i in 2:
		var player := pair.players[i]
		check(player.hud.panel.split and player.hud.panel.is_visible_in_tree(),"Instrumente in Ansicht %d" % i)
		check(player.car.handling.field_size==6 and player.car.handling.human_count==2,"Fahrtabelle für zwei Spieler")
	var initial := pair.field.progress.duplicate()
	var shift := InputEventKey.new()
	shift.keycode = KEY_SHIFT
	shift.location = KEY_LOCATION_RIGHT
	shift.pressed = true
	pair._input(shift)
	check(pair.players[0].preferences.shift_down and not pair.players[1].preferences.shift_down,"Rechte Umschalttaste nur für Spieler eins")
	shift.pressed = false
	pair._input(shift)
	shift.location = KEY_LOCATION_LEFT
	shift.pressed = true
	pair._input(shift)
	check(not pair.players[0].preferences.shift_down and pair.players[1].preferences.shift_down,"Linke Umschalttaste nur für Spieler zwei")
	shift.pressed = false
	pair._input(shift)
	for i in ceili(pair.players[0].race.duration*120)+20:
		await physics_frame
		if i==435:
			capture("duell-start")
	check(pair.players.size()==2 and pair.players[0].race.state==Race.RUNNING,"Duell")
	check(pair.players[0].car.handling.place_bonus==0 and pair.players[1].car.handling.place_bonus==1.5,
		"Getrennte Zuschläge nach Startposition")
	for i in 2:
		var drive := pair.players[i]
		var car := drive.car
		car.reset_at(car.position,16 if i else 24,car.rotation.y)
	for i in 33:
		await physics_frame
	await shot("duell")
	check(pair.players[0].car.position.distance_to(pair.players[1].car.position)>3,"Unabhängige Wagen")
	var pause := InputEventKey.new()
	pause.keycode = KEY_ESCAPE
	pause.pressed = true
	pair._unhandled_input(pause)
	var at := pair.players[1].race.time
	for i in 12:
		await physics_frame
	check(pair.players[1].race.time==at and pair.players[0].car.freeze,"Duellpause")
	pair._unhandled_input(pause)
	var first := pair.players[0]
	check(first.race.field.duel_car==pair.players[1].car,"Duell belegt das Rückkehrziel")
	first.car.systems.wreck("Duelltest")
	for i in 84:
		await physics_frame
	await shot("duell-unfall")
	for j in 4:
		var id := j+2
		check(pair.field.effects[id].driver!=null and pair.field.progress[id]>initial[id]+10 and pair.field.speed[id]>0,"Aktiver KI-Fahrer %d" % id)
		check(pair.rivals[j].transform==pair.field.cars[id].transform and pair.rivals[j].visible==pair.field.cars[id].visible,
			"Gleiche Position und Ausrichtung in beiden Ansichten %d" % id)
	var burst := first.trails.explosions
	check(burst.pieces.size()==15 and pair.players[1].trails.other.explosions==burst,"Dieselben Splitter in beiden Ansichten")
	pair._unhandled_input(pause)
	var age := burst.clock
	for i in 12:
		await physics_frame
	check(burst.clock==age,"Explosion während Duellpause eingefroren")
	pair._unhandled_input(pause)
	check(first.returning!=null and not first.car.visible,"Rückkehr im Duell")
	for i in 310:
		await physics_frame
	check(first.car.visible and first.car.contacts>=2 and not first.returning,"Duell fortgesetzt")
	pair.players[1].car.systems.wreck("Wassertest",true)
	for i in 28:
		await physics_frame
	await shot("duell-gischt")
	for player in pair.players:
		check(player.splashes.active==1,"Gischt in beiden Ansichten")
	for i in 340:
		await physics_frame
	pair.players[1].race.finish()
	for i in 3:
		await physics_frame
	check(pair.winner==1,"Duellsieg")
	pair.queue_free()
	await process_frame

func split_race() -> void:
	set_meta("duel",[0,1,5,3,true,2])
	var pair := load("res://classic/duel.tscn").instantiate() as Duel
	root.add_child(pair)
	remove_meta("duel")
	var field := pair.field
	var first := pair.players[0]
	var second := pair.players[1]
	check(Array(field.models)==[6,1,9,4,7,3],"Windows-Startfeld Monster und Banana")
	for i in 2:
		pair.players[i].preferences.values["gas"+str(i)] = 0
	for tick in ceili(first.race.duration*120)+230:
		await physics_frame
	await shot("duell-feld")
	check(first.race.duel_place!=second.race.duel_place and field.order[0]>=2,"KI überholt die Spieler")
	var car := second.car
	var found := false
	for prop in second.level.actors:
		if prop.kind!=154 or not prop.contact_enabled:
			continue
		var at := prop.position
		car.transform = Transform3D(Basis.IDENTITY,at+Vector3(0,car.height,1.25-second.footprint.position.z))
		car.linear_velocity = Vector3.FORWARD*26
		found = prop.contact(car,second.footprint)
		if found:
			for tick in 9:
				await physics_frame
			check(prop.transform==prop.shared_prop.transform and prop.position!=at and prop.hits==1,"Ein gemeinsamer Hütchentreffer")
			break
	check(found,"Spieler zwei trifft ein Hütchen")
	var rival := field.cars[2]
	car.transform = Transform3D(Basis.IDENTITY,rival.position+Vector3.UP*(car.height+0.9))
	car.linear_velocity = Vector3.DOWN*4
	field._collide(first.car)
	pair._sync()
	check(field.effects[2].flat>0 and pair.rivals[0].get_child(0).scale.is_equal_approx(Duel.Squash.SCALE),
		"Spieler zwei landet auf dem KI-Wagen in beiden Ansichten")
	field._crash(3,true)
	pair._sync()
	check(not field.cars[3].visible and not pair.rivals[1].visible,"Gemeinsamer KI-Unfall")
	pair.queue_free()
	await process_frame

func direct_start() -> void:
	for path in ["res://levels/austria.tscn","res://cars/Coop.tscn"]:
		change_scene_to_file(path)
		for j in 6:
			await process_frame
		var active := current_scene as Main
		check(active!=null and not active.front.visible and (active.index==4 if path.contains("austria") else active.model==3),"F6 "+path)
	unload_current_scene()
	await process_frame

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() and not args[0].begins_with("--"):
		folder = args[0]
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = "user://native-test.cfg"
	root.add_child(game)
	if not game.fleet.rules or not game.level or not game.imported:
		printerr("Konvertierung fehlt")
		quit(1)
		return
	check(game.fleet.meshes.size()==55 and game.fleet.sounds.size()==22,"Modelle und Sounds")
	for sound in game.fleet.sounds:
		check(sound!=null and sound.get_length()>0,"Motor")
	check(game.front.visible,"Menü")
	await shot("hauptmenue")
	var menu := game.front
	check(menu.movie!=null and menu.film.frames.size()==1124,"Menüfilm")
	var start := menu.frame
	for i in 8:
		await process_frame
	check(menu.frame!=start,"Kamerafahrt im Menü")
	click(menu.FREE_BUTTON.get_center())
	check(menu.page==Main.Menu.SETUP and menu.free_mode,"Freie Fahrt per Mausklick")
	keypress(KEY_ESCAPE)
	await process_frame
	await process_frame
	click(Vector2(482,411))
	check(menu.page==Main.Menu.OPTIONS,"Optionen per Mausklick")
	keypress(KEY_ESCAPE)
	keypress(KEY_UP)
	keypress(KEY_UP)
	joy(JOY_BUTTON_DPAD_DOWN)
	joy(JOY_BUTTON_A)
	check(menu.page==Main.Menu.MULTI,"Mehrspieler")
	await shot("mehrspieler")
	joy(JOY_BUTTON_A)
	check(menu.page==Main.Menu.CARS and menu.duel,"Split-Screen")
	joy(JOY_BUTTON_B)
	joy(JOY_BUTTON_B)
	check(menu.page==Main.Menu.HOME and menu.row==1,"Zurück zu Mehrspieler")
	keypress(KEY_UP)
	keypress(KEY_ENTER)
	check(menu.page==Main.Menu.MODES and menu.row==0,"Meisterschaft vorausgewählt")
	await shot("rennmodi")
	for mode in [Race.CUP,Race.SINGLE,Race.TRIAL,Race.PURSUIT]:
		keypress(KEY_ENTER)
		check(menu.page==Main.Menu.CARS and game.race.mode==mode and not menu.duel,"Rennmodus")
		keypress(KEY_ESCAPE)
		keypress(KEY_DOWN)
	keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	keypress(KEY_RIGHT)
	keypress(KEY_ENTER)
	keypress(KEY_DOWN)
	check(menu.page==Main.Menu.COURSES and menu.row==1,"Streckenvorschau")
	await shot("auswahl")
	keypress(KEY_ENTER)
	check(game.race.state==Race.GRID,"Start")
	for i in ceili(game.race.duration*120)+20:
		await physics_frame
	pedals(1,0,0)
	for i in 130:
		await physics_frame
	pedals(0,0,0)
	check(game.car.linear_velocity.length()>5 and game.race.time>0,"Spielbar")
	await shot("fahrt")
	keypress(KEY_ESCAPE)
	joy(JOY_BUTTON_DPAD_UP)
	joy(JOY_BUTTON_DPAD_LEFT)
	check(game.race.random_cd and game.race.pause_row==Race.CD,"CD-Auswahl")
	joy(JOY_BUTTON_DPAD_RIGHT)
	joy(JOY_BUTTON_DPAD_UP)
	joy(JOY_BUTTON_A)
	check(game.race.confirming and game.race.pause_row==Race.LEAVE,"Rückfrage")
	joy(JOY_BUTTON_B)
	check(not game.race.confirming and game.race.state==Race.PAUSED,"Zurück zur Pause")
	keypress(KEY_8)
	joy(JOY_BUTTON_A)
	check(game.front.visible and game.race.state==Race.MENU,"Zurück zur Auswahl")
	keypress(KEY_ESCAPE)
	check(menu.page==Main.Menu.MODES and menu.row==1,"Zurück zum Einzelrennen")
	keypress(KEY_ESCAPE)
	keypress(KEY_F)
	keypress(KEY_ENTER)
	check(game.race.state==Race.FREE and not game.front.visible,"Freie Fahrt")
	for i in 7:
		check(game.choose(i),"Strecke")
		var at := game.level.points[0]
		check(game.level.get_node("Terrain").mesh!=null and game.level.route.size()>100,"Geometrie")
		check(game.choose(i,true),"Spiegel")
		check(at.is_equal_approx(game.level.points[0]*Vector3(-1,1,1)),"Spiegelposition")
		for tick in 90:
			await physics_frame
		check(game.car.contacts>=2,"Startkontakt")
	for i in 11:
		game.spawn(i+3)
		check(game.car.rims.size()==4 and game.car.handling!=null,"Fahrzeuge")
	await retry_controls()
	game.queue_free()
	await process_frame
	await duel()
	await split_race()
	await direct_start()
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("Godot Klassik | Fehler ",failures)
	quit(1 if failures else 0)
