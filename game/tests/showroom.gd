extends "res://tests/native.gd"
## Exercise the same keyboard, mouse and controller routes as a real race.
const Fleet = preload("../tracks/fleet.gd")

func check_exhaust(view: Main.Menu.Showroom) -> void:
	for id in view.cars.size():
		var truck := view.cars[id]
		var mount := truck.get_node_or_null("Exhaust") as Node3D
		check((mount!=null)==(id==8),"Auspuff nur bei Smoke")
		if not mount:
			continue
		var roof := truck.get_aabb().end.y
		var mouths := PackedVector3Array()
		for part: MeshInstance3D in mount.get_children():
			check(part.material_override==truck.material_override,"Gemeinsame Menüprojektion")
			var center := mount.transform*part.position
			if center.y>roof and part.get_instance_shader_parameter("metal")==Color("141318"):
				mouths.append(center)
		check(mouths.size()==2,"Zwei offene Rohrenden über dem Dach")
		if mouths.size()==2:
			check(mouths[0].is_equal_approx(Vector3(10,55,22)) and mouths[1].is_equal_approx(Vector3(10,55,-22)),"Beidseits hinter dem Fahrerhaus")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = "user://showroom-test.cfg"
	root.add_child(game)
	var menu := game.front
	var race := game.race
	race.unlock = 0
	race.skill = 0
	race.config.set_value("cup","mirror_complete",false)
	keypress(KEY_ENTER)
	keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	var view := menu.preview
	check(race.mode==Race.SINGLE and menu.selection_skill()=="ANFbNGER","Stufe beim Einzelrennen")
	check(view.available==[0,2,3,4,5,7,8] and view.selected==5,"Siebenerfeld")
	check(view.cars.size()==11 and view.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"Aktive Vorschau")
	check_exhaust(view)
	var saved: int = game.preferences.values.resolution
	game.preferences.values.resolution = 5
	menu.update_resolution()
	check(view.size==Vector2i(1728,594),"Fahrzeugvorschau in Full HD")
	await shot("wagen-hd")
	game.preferences.values.resolution = saved
	menu.update_resolution()
	for i in 6:
		await process_frame
	await shot("wagen")
	click(menu.boxes[2].get_center())
	check(view.selected==7 and view.previous==5,"Monster übersprungen")
	joy(JOY_BUTTON_DPAD_LEFT)
	check(view.selected==5,"Zurück zum Bus")
	await create_timer(view.DURATION).timeout
	check(view.progress==1 and view.angles[5]>0,"Drehung und Wechsel")
	click(menu.boxes[1].get_center())
	check(menu.page==Main.Menu.COURSES and menu.count()==5,"Streckenliste")
	check(menu.selection_skill().is_empty(),"Keine Stufe über der Kursliste")
	check(view.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Vorschau aus")
	keypress(KEY_UP)
	check(menu.row==4,"Gesperrte Strecken übersprungen")
	await shot("kurse-anfang")
	check(menu.boxes.size()==5,"Nur fünf anklickbar")
	joy(JOY_BUTTON_DPAD_DOWN)
	check(menu.row==0,"Erste Strecke")
	keypress(KEY_ESCAPE)
	for level in range(1,4):
		race.unlock = level
		race.skill = level
		menu.choose_car(0)
		check(menu.selection_skill()==["","AMATEUR","PROFI","GESPIEGELT"][level],"Stufe nach Wechsel")
		check(view.available.size()==7+level and view.available.has([0,1,6,9][level]),"Freischaltung")
		keypress(KEY_ENTER)
		check(menu.count()==[5,6,8,8][level],"Streckenzahl")
		keypress(KEY_ESCAPE)
	race.skill = 0
	race.config.set_value("cup","mirror_complete",true)
	menu.choose_car(0)
	check(menu.selection_skill()=="ANFbNGER","Gewählte Stufe unabhängig von der Freischaltung")
	check(view.available.size()==11,"Spiegelklasse gewonnen")
	for i in 11:
		joy(JOY_BUTTON_DPAD_RIGHT)
		view.advance(1)
		check(Fleet.ORDER[race.slot]==(i+6)%11,"Reihenfolge der Modelle")
		if view.selected==8 and not folder.is_empty():
			menu.set_process(false)
			menu.queue_redraw()
			for angle in [30,135,270]:
				view.angles[8] = angle
				view.advance(0)
				await shot("lkw-"+str(angle))
			menu.set_process(true)
		if view.selected==9 and not folder.is_empty():
			await shot("lkw-links")
		if i==4:
			await shot("wagen-elf")
	race.track = 7
	joy(JOY_BUTTON_A)
	await shot("kurse")
	check(menu.row==7 and menu.boxes.size()==8 and menu.course_labels[7]=="AUTOBAHNLAND","Letzter Kurs")
	check(menu.boxes[7].end.y<=menu.SCREEN.end.y,"Klickfläche für Autobahnland")
	var card := Main.Menu.Minimap.germany_classic
	check(card and card.get_size()==Main.Menu.Minimap.SIZE,"Autobahnland im Classic-Kartenformat")
	if card:
		var pixels := card.get_image()
		check(pixels.get_pixel(0,0).a==0 and pixels.get_pixel(56,47).a==1,"Freigestellte Rundkarte")
		check(Main.Menu.Minimap.classic_germany_map(menu.images.course_maps)==card,"Classic-Karte wiederverwenden")
		check(Main.Menu.Minimap.artwork(7).get_size()==Main.Menu.Minimap.SIZE*8,"HD-Karte bleibt unverändert")
	click(menu.boxes[1].get_center())
	check(race.state==Race.GRID and game.index==1 and game.model==8,"Start mit gewähltem Wagen")
	check(view.render_target_update_mode==SubViewport.UPDATE_DISABLED,"Keine Vorschau im Rennen")
	game.enter_menu()
	menu.open_setup(false,true)
	joy(JOY_BUTTON_DPAD_RIGHT)
	joy(JOY_BUTTON_A)
	check(menu.player==1 and Fleet.ORDER[race.slot]==6 and view.selected==0,"Spielerwechsel")
	check(menu.selection_skill()=="ANFbNGER","Gleiche Stufe für Spieler zwei")
	await shot("spieler-zwei")
	joy(JOY_BUTTON_DPAD_LEFT)
	joy(JOY_BUTTON_A)
	check(menu.page==Main.Menu.COURSES and Fleet.ORDER[menu.second]==10,"Wagen zwei")
	joy(JOY_BUTTON_B)
	check(menu.player==1 and view.selected==10,"Zurück zu Spieler zwei")
	joy(JOY_BUTTON_B)
	check(menu.player==0 and view.selected==6,"Zurück zu Spieler eins")
	joy(JOY_BUTTON_B)
	check(menu.page==Main.Menu.MODES and menu.row==1,"Zurück zur Split-Screen-Moduswahl")
	joy(JOY_BUTTON_B)
	joy(JOY_BUTTON_B)
	race.unlock = 0
	race.config.set_value("cup","mirror_complete",false)
	joy(JOY_BUTTON_DPAD_UP)
	joy(JOY_BUTTON_A)
	joy(JOY_BUTTON_DPAD_UP)
	joy(JOY_BUTTON_A)
	check(menu.free_mode and view.available.size()==11,"Alle Fahrzeuge in der freien Fahrt")
	check(menu.selection_skill().is_empty(),"Freie Fahrt ohne Stufe")
	keypress(KEY_RIGHT)
	check(Fleet.ORDER[race.slot]==7,"Freie Fahrzeugwahl")
	keypress(KEY_ENTER)
	check(menu.page==Main.Menu.COURSES and menu.count()==8,"Acht freie Strecken")
	keypress(KEY_UP)
	keypress(KEY_UP)
	check(menu.row==7,"Deutschland ohne Freischaltung")
	keypress(KEY_UP)
	check(menu.row==6,"Japan ohne Freischaltung")
	keypress(KEY_ENTER)
	check(race.state==Race.FREE and game.index==6 and game.model==10 and not race.field,"Freie Fahrt ohne Gegner")
	race.obstacles = false
	keypress(KEY_8)
	check(game.index==7 and game.model==10 and not game.weather.enabled,"Freie Fahrt in Deutschland ohne Hindernisse")
	keypress(KEY_ESCAPE)
	check(menu.page==Main.Menu.COURSES and menu.row==7,"Zurück zur gewählten Strecke")
	keypress(KEY_ESCAPE)
	check(menu.page==Main.Menu.CARS and view.selected==7,"Zurück zum gewählten Wagen")
	keypress(KEY_ESCAPE)
	check(menu.page==Main.Menu.MODES and menu.row==Main.Menu.FREE_ROW and not menu.free_mode,"Freie Fahrt verlassen")
	keypress(KEY_UP)
	keypress(KEY_ENTER)
	check(menu.page==Main.Menu.CARS and menu.world_mode and view.available.size()==11
			and menu.selection_skill().is_empty(),"Alle elf Fahrzeuge ohne Stufenwahl in Erfurt")
	keypress(KEY_ESCAPE)
	check(menu.page==Main.Menu.MODES and menu.row==Main.Menu.WORLD_ROW
			and not menu.world_mode and not menu.free_mode,"Erfurter Wagenwahl verlassen")
	keypress(KEY_F)
	check(menu.free_mode and not menu.world_mode,"F führt auch vom Erfurt-Eintrag zur freien Fahrt")
	keypress(KEY_ESCAPE)
	keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	check(view.available.size()==7 and race.unlock==0,"Reguläre Freischaltungen bleiben erhalten")
	check(race.mode==Race.CUP and menu.selection_skill()=="ANFbNGER","Stufe vor der Meisterschaft")
	keypress(KEY_ENTER)
	check(race.state==Race.GRID and race.mode==Race.CUP and game.index==0,"Meisterschaft ohne Kursmenü")
	game.queue_free()
	await process_frame
	# Allow the audio mixer to release the menu and engine samples.
	OS.delay_msec(300)
	await process_frame
	print("Wagen und Strecken | Fehler ",failures)
	quit(1 if failures else 0)
