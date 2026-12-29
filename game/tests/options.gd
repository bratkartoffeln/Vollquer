extends "res://tests/native.gd"
const Options = preload("../classic/options.gd")
const SAVE := "user://option-test.cfg"
var panel: Options

func snap(title: String) -> void:
	await shot(title)
	if folder:
		var file := FileAccess.open(folder.path_join(title+".raw"),FileAccess.WRITE)
		file.store_buffer(panel.layer())

func start() -> void:
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = SAVE
	root.add_child(game)
	panel = game.front.options
	keypress(KEY_DOWN)
	keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	check(game.front.page==Main.Menu.OPTIONS,"Optionen geöffnet")

func sound_levels() -> void:
	var prefs := panel.prefs
	var bus := Options.Preferences.effects_bus()
	var master := AudioServer.get_bus_volume_linear(0)
	check(game.front.boxes.size()==4 and panel.titles()[3]=="MUSIK-LAUTST.","Eigene Zeile im Tonmenü")
	check(panel.labels()[3]=="5" and game.front.clicks.bus==Options.Preferences.SFX,"Standard im älteren Profil")
	if game.fx:
		for voice in game.fx.get_children()+game.weather.get_children()+game.weather.precipitation.get_children():
			if voice is AudioStreamPlayer or voice is AudioStreamPlayer3D:
				check(voice.bus==Options.Preferences.SFX,"Effektkanal "+str(voice.name))
	# Start on SFX 10. Its next step must mute only the effects.
	var track := game.music.stream if game.music else null
	keypress(KEY_RIGHT)
	check(is_zero_approx(AudioServer.get_bus_volume_linear(bus)) and prefs.values.volume==0,"Effekte stumm")
	joy(JOY_BUTTON_DPAD_DOWN)
	joy(JOY_BUTTON_DPAD_DOWN)
	joy(JOY_BUTTON_DPAD_RIGHT)
	await snap("musik")
	check(panel.labels()[3]=="6" and prefs.values.volume==0,"Musik mit Steuerkreuz")
	if game.music:
		check(game.music.bus==&"Master" and is_equal_approx(game.music.volume_linear,0.6),"Musik unabhängig von SFX")
	click(game.front.boxes[3].get_center()+Vector2(40,0))
	check(prefs.values.music_volume==7,"Musik per Maus")
	for i in 3:
		keypress(KEY_RIGHT)
	check(panel.labels()[3]=="10","Musik voll")
	keypress(KEY_RIGHT)
	if game.music:
		check(is_zero_approx(game.music.volume_linear) and game.music.stream==track,"Musik stumm ohne Titelwechsel")
	keypress(KEY_LEFT)
	var saved := ConfigFile.new()
	check(saved.load(SAVE)==OK and saved.get_value("options","music_volume")==10,"Musiklautstärke gespeichert")
	keypress(KEY_UP)
	keypress(KEY_UP)
	keypress(KEY_LEFT)
	check(is_equal_approx(AudioServer.get_bus_volume_linear(0),master) and prefs.values.volume==10,"Gesamtpegel unverändert")

func course_pages(art: Main.Menu.Art) -> void:
	if art.fonts.size()<5:
		return # Older projects use the original atlas for locked rows.
	var atlas := Image.new()
	check(atlas.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/menu/courses.png"))==OK,"Kursatlas")
	# The original sheet contains precisely the seven Windows courses.
	var labels := Main.Fleet.Rules.TRACK_NAMES.slice(0,7).map(Main.Menu.Art.name_label)
	var index := 0
	for unlocked in range(5,8):
		for row in unlocked:
			var page := art.picture(art.column(34,51,labels,row,false,-1,unlocked))
			var original := atlas.get_region(Rect2i(0,200*index,320,200))
			check(page.get_data()==original.get_data(),"Kursatlas Seite "+str(index))
			index += 1
	var maps := Image.new()
	check(maps.load_png_from_buffer(FileAccess.get_file_as_bytes("res://assets/menu/course_maps.png"))==OK,"Kartenstreifen")
	for i in 7:
		labels[i] = art.course_caption("W".repeat(60),i)
	var longest := art.picture(art.column(34,51,labels,0,false,-1,7))
	var overlap := 0
	for y in 99:
		for x in 115:
			if longest.get_pixel(193+x,78+y).a>0:
				for course in 7:
					if maps.get_pixel(x,course*99+y).a>0:
						overlap += 1
	check(overlap==0,"Auch die breitesten Rahmen lassen alle sieben Karten frei")

func edited_rules(seed: ConfigFile) -> void:
	var rules := load("res://classic/rules.tres") as Main.Fleet.Rules
	var title := rules.game_title
	var laps := rules.default_laps
	var names := rules.track_names.duplicate()
	rules.game_title = "Testserie"
	rules.default_laps = 6
	rules.track_names[0] = "Ölstraße"
	rules.track_names[1] = "Über den längsten Berg der Welt"
	var legacy := PackedInt32Array(Options.Preferences.KEYS)
	legacy[2] = KEY_F
	legacy[10] = KEY_F10
	seed.set_value("options","keys",legacy)
	seed.save(SAVE)
	seed.erase_section_key("options","keys")
	start()
	var race := game.race
	var menu := game.front
	check(panel.prefs.keys==legacy and panel.prefs.fps_keys==PackedInt32Array([KEY_F10,KEY_F11]),
			"Altes Profil behält beide Gastasten")
	course_pages(panel.prefs.art)
	check(game.get_window().title=="Testserie" and race.laps==6,"Titel und Runden aus den Regeln")
	check(menu.course_labels[0]=="cLSTRASSE" and menu.course_labels[1].begins_with("hBER DEN Lb"),"LFT-Umlaute")
	check(menu.course_widths[0]<140 and menu.course_widths[1]==140 and menu.course_labels[1].ends_with("..."),"Angepasste Rahmenbreiten")
	menu.page = Main.Menu.COURSES
	menu.row = 0
	await shot("eigene-strecken")
	check(menu.course_page!=null and menu.boxes.size()==8,"Eigene Kursliste")
	check(is_equal_approx(menu.boxes[0].size.x,(menu.course_widths[0]+29)*menu.SCREEN.size.x/320),"Mausbereich des neuen Namens")
	click(menu.boxes[1].get_center())
	check(race.track==1 and race.state==Race.GRID and race.field.lap_limit==6,"Maus startet umbenannte Strecke")
	race.laps = 2
	panel.prefs.save(race)
	game.queue_free()
	await process_frame
	start()
	race = game.race
	check(race.laps==2,"Gespeicherte Wahl hat Vorrang")
	panel.prefs.reset(race)
	check(race.laps==6,"Eigene Rundenvorgabe wiederhergestellt")
	var saved := ConfigFile.new()
	check(saved.load(SAVE)==OK and saved.get_value("options","laps")==6,"Eigene Vorgabe gespeichert")
	race.start()
	check(race.field.lap_limit==6,"Rundenzahl im Rennen")
	game.queue_free()
	await process_frame
	rules.game_title = title
	rules.default_laps = laps
	rules.track_names = names
	seed.save(SAVE)

func extra_content() -> void:
	var variants := game.variants
	var base := game.fleet.rules
	var id := "test"+str(Time.get_ticks_usec()%100000000)
	var folder := Options.Variants.FOLDER.path_join(id)
	if DirAccess.dir_exists_absolute(folder):
		check(false,"Testordner bereits belegt")
		return
	variants.active = id
	variants.settings[id] = {"weather":"snow","time_of_day":"night","effects":{"tint":"#ff993320"}}
	var copy := variants.apply(base)
	copy.track_names.append("Test")
	copy.car_scenes.append(null)
	check(base.track_names.size()==8 and base.car_scenes.size()==11,"Classic behält alle Plätze")
	for category in ["Strecken","Fahrzeuge"]:
		var path := folder.path_join(category).path_join("test.json")
		var file := FileAccess.open(path,FileAccess.WRITE)
		if not file:
			check(false,"Katalogordner fehlt")
			return
		file.store_string(JSON.stringify({"name":category}))
		file.close()
	variants.apply(base)
	check(variants.extras.tracks=={"test":"Strecken"} and variants.extras.vehicles=={"test":"Fahrzeuge"},
		"Getrennte Kataloge mit gleicher Kennung")
	for mode in ["snow","rain","clear"]:
		variants.settings[id].weather = mode
		variants.apply(base)
		game.choose(2)
		var rain := game.weather.precipitation
		rain.advance(120,1)
		check(rain.amount==(0 if mode=="clear" else 50) and rain.course=={"snow":4,"rain":0,"clear":-1}[mode],
			"Eigenes Wetter in Snake Island: "+mode)
		check(game.course_tint().is_equal_approx(Color("09173780").blend(Color("ff993320"))),
			"Nacht und eigener Filter")
	variants.settings[id] = {"weather":"unknown","time_of_day":7,"effects":{"tint":"bad"}}
	variants.apply(base)
	check(variants.extras.weather=="original" and variants.extras.tint.a==0,"Ungültige Darstellung ignoriert")
	variants.active = "classic"
	variants.settings.erase(id)
	check(variants.apply(base)==base and variants.extras==null,"Keine Zusatzinhalte in Classic")
	game.choose(2)
	game.weather.precipitation.advance(120,1)
	check(game.weather.precipitation.amount==0 and game.course_tint().a==0,"Classic ohne Schnee oder Farbfilter")
	for category in ["Strecken","Fahrzeuge"]:
		var directory := folder.path_join(category)
		DirAccess.remove_absolute(directory.path_join("test.json"))
		DirAccess.remove_absolute(directory)
	DirAccess.remove_absolute(folder)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	ConfigFile.new().save(SAVE.get_basename()+"-start.cfg")
	var seed := ConfigFile.new()
	seed.set_value("cup","class",2)
	seed.set_value("cup","selected",2)
	seed.set_value("options","row0",0)
	seed.set_value("options","row1",0)
	seed.set_value("options","row2",0)
	seed.set_value("options","row3",1)
	seed.set_value("options","name0","PL1")
	seed.set_value("options","name1","PL2")
	seed.set_value("records","keep",123)
	seed.set_value("1-0-0","ghost",PackedVector4Array([Vector4.ZERO]))
	seed.save(SAVE)
	await edited_rules(seed)
	start()
	var prefs := panel.prefs
	var race := game.race
	extra_content()
	await snap("optionen")
	for i in 6:
		joy(JOY_BUTTON_DPAD_DOWN)
		await snap("optionen-"+str(i+1))
	joy(JOY_BUTTON_DPAD_DOWN)
	joy(JOY_BUTTON_A)
	await snap("spiel")
	check(panel.section==Options.GAME,"Spiel-Optionen")
	keypress(KEY_RIGHT)
	check(race.skill==0,"Höchste Stufe zurück zum Anfang")
	keypress(KEY_LEFT)
	keypress(KEY_DOWN)
	keypress(KEY_RIGHT)
	keypress(KEY_DOWN)
	keypress(KEY_LEFT)
	keypress(KEY_PAGEUP)
	check(race.laps==3,"Bild auf ändert die Rundenzahl nicht")
	joy(JOY_BUTTON_DPAD_DOWN)
	check(game.front.row==3,"Runden unter Hindernisse")
	keypress(KEY_PAGEDOWN)
	check(race.laps==3,"Bild ab bleibt auch in der Rundenzeile ohne Wirkung")
	for i in 3:
		keypress(KEY_LEFT)
	check(race.laps==9,"Rückwärts von einer auf neun Runden")
	joy(JOY_BUTTON_DPAD_RIGHT)
	check(race.laps==1,"Vorwärts von neun auf eine Runde")
	keypress(KEY_ENTER)
	keypress(KEY_RIGHT)
	await snap("runden")
	check(game.front.boxes.size()==6+int(OS.is_debug_build()) and panel.labels()[3]=="3","Rundenzahl als vierte Menüzeile")
	var box: Rect2 = game.front.boxes[3]
	click(box.get_center()-Vector2(40,0))
	check(race.laps==2,"Links klicken verringert die Rundenzahl")
	click(box.get_center()+Vector2(40,0))
	joy(JOY_BUTTON_A)
	keypress(KEY_DOWN)
	check(game.front.row==4 and panel.titles()[4]=="INTRO" and game.variants.intro,"Intro im alten Profil aktiv")
	keypress(KEY_ENTER)
	await snap("intro-aus")
	check(not game.variants.intro and panel.labels()[4]==prefs.art.words[9][0],"Intro beim nächsten Start aus")
	joy(JOY_BUTTON_DPAD_DOWN)
	check(panel.titles()[5]=="VARIANTE" and panel.labels()[5]=="CLASSIC","Classic voreingestellt")
	joy(JOY_BUTTON_DPAD_RIGHT)
	await snap("variante")
	check(panel.labels()[5]=="EIGEN","Eigene Variante per Controller")
	var next := Options.Variants.new()
	check(next.setup(SAVE)=="user://option-test-var-eigen.cfg" and not next.intro,"Eigenes Profil und gemeinsame Intro-Wahl")
	var classic_speed := game.fleet.rules.rival_speed
	next.settings.eigen = {"rival_speed":1.15,"countdown_seconds":2.5,"default_laps":1,"original_obstacle_centres":false,
		"original_return_heading":false}
	var copy := next.apply(game.fleet.rules)
	check(copy.default_laps==1 and copy.countdown_seconds==2.5 and is_equal_approx(copy.rival_speed,1.15),"Eigene Rennregeln")
	check(not copy.original_obstacle_centres and game.fleet.rules.original_obstacle_centres,
		"Kantenprüfung für Eigen lässt die Classic-Regel unverändert")
	check(not copy.original_return_heading and game.fleet.rules.original_return_heading,
		"Eigene Rückkehrrichtung lässt Classic unverändert")
	check(game.fleet.rules.rival_speed==classic_speed,"Tempo von Classic bleibt unverändert")
	check(copy!=game.fleet.rules and copy.game_title.ends_with("Eigen"),"Eigenständige Regeln")
	click(game.front.boxes[5].get_center()-Vector2(40,0))
	check(game.variants.selected=="classic","Classic per Maus")
	keypress(KEY_DOWN)
	if OS.is_debug_build():
		check(game.front.row==6 and panel.titles()[6]=="DEBUG" and prefs.values.debug_rails==0,"Debug nach Variante, anfangs aus")
		joy(JOY_BUTTON_DPAD_RIGHT)
		await snap("debug")
		check(prefs.values.debug_rails==1 and panel.labels()[6]==prefs.art.words[9][1],"Debug an")
		check(game.get_world_3d().environment.background_color==Color("243f50"),"Menü ohne rosa Hintergrund")
		game.level.show_rails(true,game.camera.terrain)
		check(game.level.debug_rails.visible,"Begrenzungen sichtbar")
		click(game.front.boxes[6].get_center())
		game.level.show_rails(false,game.camera.terrain)
		check(not game.level.debug_rails.visible and prefs.values.debug_rails==0,"Debug aus")
		keypress(KEY_DOWN)
	else:
		check(not panel.titles().has("DEBUG") and not game.level.guardrails.overlay(),"Kein Debug im Release")
	check(game.front.row==0,"Zurück zur Stufe")
	keypress(KEY_UP)
	if OS.is_debug_build():
		keypress(KEY_UP)
	keypress(KEY_UP)
	keypress(KEY_UP)
	check(game.front.row==3,"Zurück zu Runden")
	check(not race.obstacles and not race.show_ghost and race.laps==4,"Eigene Renneinstellungen")
	keypress(KEY_ESCAPE)
	await shot("optionen-spiel")
	click(game.front.boxes[1].get_center())
	await snap("grafik")
	for width in [1280,1600,1920,2560]:
		keypress(KEY_RIGHT)
		var title := "%dX%d" % [width,width*9/16]
		check(panel.labels()[0]==title,"Auflösung "+title)
		await snap("grafik-"+str(width))
		check(game.front.get_viewport().size==Vector2i(width,width*9/16),"Menüauflösung "+title)
		check(game.front.boxes[0].end.x<=game.front.SCREEN.end.x,"Rahmen für "+title)
	keypress(KEY_RIGHT)
	var monitor := Vector2i(1280,720) if DisplayServer.get_name()=="headless" else DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
	check(panel.titles()[0]=="MONITOR" and panel.labels()[0]=="%dX%d" % [monitor.x,monitor.y],"Aktueller Bildschirm")
	await snap("grafik-monitor")
	check(game.front.get_viewport().size==monitor and game.front.boxes[0].end.x<=game.front.SCREEN.end.x,"Menü auf dem aktuellen Bildschirm")
	var current := Options.Preferences.new()
	current.setup(race,0)
	check(current.values.resolution==Options.Preferences.MONITOR and current.pixels()==monitor,"Bildschirmwahl gespeichert")
	keypress(KEY_RIGHT)
	check(prefs.values.resolution==0,"Nach dem Bildschirm folgt 320 × 200")
	keypress(KEY_LEFT)
	keypress(KEY_LEFT)
	var loaded := Options.Preferences.new()
	loaded.setup(race,0)
	check(loaded.resolution_label()=="2560X1440","WQHD aus dem Profil")
	var view := SubViewport.new()
	view.size = Vector2i(640,720)
	for i in Options.Preferences.HD_WIDTHS.size():
		loaded.values.resolution = 3+i
		loaded.graphics(view,game.level.paint,game.trails)
		check(is_equal_approx(view.scaling_3d_scale,[1.0,1.25,1.5,2.0][i]),"3D-Skalierung im Duell")
	view.free()
	if DisplayServer.get_name()!="headless":
		var atlas: Texture2D = game.level.paint.get_shader_parameter("atlas")
		check(atlas.get_image().has_mipmaps() and game.level.paint.get_shader_parameter("mipmaps"),
			"Texturatlas besitzt kleinere Detailstufen")
	for i in 4:
		keypress(KEY_LEFT)
	for i in 6:
		keypress(KEY_LEFT)
		if i<5:
			keypress(KEY_DOWN)
	await snap("grafik-aus")
	keypress(KEY_ESCAPE)
	keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	await snap("sound")
	await sound_levels()
	if game.music and game.music.files.size()==6:
		check(game.music.playing==bool(prefs.values.cd),"CD-Einstellung beim Start")
		keypress(KEY_UP)
		keypress(KEY_RIGHT)
		check(game.music.playing==bool(prefs.values.cd),"CD-Schalter")
		keypress(KEY_LEFT)
		keypress(KEY_DOWN)
		keypress(KEY_DOWN)
		keypress(KEY_RIGHT)
		check(prefs.values.track==2 and panel.labels()[2]=="2","Erster Audiotitel nach der Datenspur")
		if prefs.values.cd:
			check(game.music.current==2 and game.music.playing,"Einzeltitel im Menü")
		keypress(KEY_LEFT)
		keypress(KEY_UP)
	keypress(KEY_LEFT)
	keypress(KEY_DOWN)
	keypress(KEY_LEFT)
	check(race.random_cd and prefs.values.volume==9,"Ton und Titelwahl")
	keypress(KEY_ESCAPE)
	keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	await snap("spieler1")
	keypress(KEY_ENTER)
	for code in [KEY_BACKSPACE,KEY_BACKSPACE,KEY_BACKSPACE,KEY_A,KEY_B,KEY_C,KEY_ENTER]:
		keypress(code)
	check(race.records.initials[0]=="ABC" and game.hud.panel.board.initials=="ABC","Kürzel auf der Zieltafel")
	var original := game.hud.panel.instruments.results.get_region(Rect2i(216,272,72,24))
	check(not game.hud.panel.board.texture.get_image().get_region(Rect2i(216,272,72,24)).get_data()==original.get_data(),"Zielgrafik aktualisiert")
	keypress(KEY_DOWN)
	keypress(KEY_RIGHT)
	keypress(KEY_DOWN)
	keypress(KEY_DOWN)
	keypress(KEY_RIGHT)
	keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	await snap("tasten1")
	keypress(KEY_ENTER)
	keypress(KEY_Z)
	check(panel.conflict and panel.editing,"Doppelbelegung über beide Spieler")
	await snap("belegt")
	keypress(KEY_H)
	check(not panel.editing and prefs.keys[0]==KEY_H,"Taste neu belegt")
	keypress(KEY_UP)
	check(game.front.row==8 and panel.titles()[8]=="FPS-ANZEIGE" and panel.labels()[8]=="F","FPS in der Tastaturbelegung")
	keypress(KEY_ENTER)
	for taken in [KEY_H,KEY_M,KEY_W]:
		keypress(taken)
		check(panel.conflict and panel.editing,"Fahr- und Kartentasten bleiben frei")
	keypress(KEY_L)
	check(not panel.editing and panel.labels()[8]=="L","FPS-Taste geändert")
	keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	keypress(KEY_L)
	check(panel.conflict and panel.editing,"FPS-Taste für Fahrfunktionen gesperrt")
	keypress(KEY_ESCAPE)
	keypress(KEY_ESCAPE)
	keypress(KEY_ESCAPE)
	keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	await snap("spieler2")
	check(panel.owner==1 and prefs.names[1]=="PL2","Spieler zwei")
	for i in 4:
		keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	await snap("tasten2")
	keypress(KEY_UP)
	check(panel.titles()[8]=="FPS DUELL" and panel.labels()[8]=="F10","FPS im Duell")
	keypress(KEY_ENTER)
	keypress(KEY_F)
	check(panel.conflict and panel.editing and prefs.keys[10]==KEY_F,"Gas von Spieler zwei hat Vorrang")
	keypress(KEY_F11)
	keypress(KEY_ESCAPE)
	keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	await snap("kalibrieren")
	keypress(KEY_ESCAPE)
	keypress(KEY_ESCAPE)
	game.queue_free()
	await process_frame
	start()
	prefs = panel.prefs
	race = game.race
	check(not game.variants.intro and game.variants.active=="classic","Intro und Variante neu geladen")
	check(game.front.row==4 and not race.obstacles and not race.show_ghost and race.laps==4,"Gespeicherte Einstellungen")
	check(prefs.keys[0]==KEY_H and prefs.names[0]=="ABC" and race.random_cd,"Profil neu geladen")
	check(prefs.keys.size()==16 and prefs.fps_keys==PackedInt32Array([KEY_L,KEY_F11]),"FPS-Tasten separat gespeichert")
	keypress(KEY_ESCAPE)
	keypress(KEY_UP)
	keypress(KEY_UP)
	keypress(KEY_ENTER)
	keypress(KEY_F)
	keypress(KEY_ENTER)
	keypress(KEY_ENTER)
	check(game.race.state==Race.FREE,"Testfahrt mit gewählten Einstellungen")
	keypress(KEY_F)
	check(not game.hud.fps.visible,"Alte Taste ohne Wirkung")
	keypress(KEY_L)
	check(game.hud.fps.visible and game.hud.fps_key==KEY_L,"Neue FPS-Taste und Kartenhilfe")
	keypress(KEY_L)
	if OS.is_debug_build():
		game.preferences.values.debug_rails = 1
		await process_frame
		await process_frame
		check(game.get_world_3d().environment.background_color==Color("ff1493"),"Mesh-Lücken rosa")
		game.preferences.values.debug_rails = 0
		await process_frame
		check(game.get_world_3d().environment.background_color==Color("243f50"),"Normaler Hintergrund wiederhergestellt")
	check(not game.trails.show_marks and not game.trails.show_smoke,"Reifen und Rauch aus")
	game.trails.track(1,Vector3.ZERO,Vector3.RIGHT)
	game.trails.track(1,Vector3.FORWARD,Vector3.RIGHT)
	game.trails.dust(Transform3D.IDENTITY,AABB(),0,0,20,false,true)
	check(game.trails.marks.is_empty() and game.trails.clouds.is_empty(),"Keine neuen Spuren und Staubwolken")
	check(game.level.paint.get_shader_parameter("affine") and not game.level.paint.get_shader_parameter("mipmaps"),"Texturprojektion")
	check(is_equal_approx(game.get_viewport().scaling_3d_scale,0.4375),"Reduzierte 3D-Auflösung")
	check(game.camera.resolution==1,"Kamera für 640 × 480 nach dem Laden")
	await shot("fahrt-reduziert")
	var frame := Main.Frame.new(0,0)
	prefs.control(frame,game.car,true)
	check(frame.gas==1 and game.car.handling.manual,"Dauergas und Schaltung")
	var engine := game.car.handling
	engine.shift(1)
	engine.advance(1.0,0,1)
	check(engine.gear==2,"Manuell im hohen Gang bleiben")
	engine.shift(-1)
	engine.shift(-1)
	game.car.drive_input(0.01,1,0,0,false)
	check(game.car.reversing,"Manueller Rückwärtsgang")
	engine.shift(1)
	game.car.drive_input(0.01,0,0,0,false)
	check(not game.car.reversing,"Manuell in den ersten Gang")
	keypress(KEY_ESCAPE)
	keypress(KEY_ESCAPE)
	keypress(KEY_ESCAPE)
	keypress(KEY_ESCAPE)
	keypress(KEY_DOWN)
	keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	await snap("reset")
	check(panel.section==Options.CONFIRM and game.front.row==1,"Nein vorausgewählt")
	keypress(KEY_ENTER)
	check(prefs.names[0]=="ABC","Nein belässt das Profil")
	keypress(KEY_ENTER)
	keypress(KEY_UP)
	keypress(KEY_ENTER)
	check(game.variants.intro,"Zurücksetzen aktiviert den Vorspann")
	check(prefs.fps_keys==PackedInt32Array([KEY_F,KEY_F10]) and game.hud.fps_key==KEY_F,"FPS-Tasten zurückgesetzt")
	check(race.laps==3,"Drei Runden im unveränderten Projekt")
	check(prefs.values.volume==10 and prefs.values.music_volume==5 and prefs.values.resolution==0 and race.obstacles and race.skill==0 and race.unlock>=2,"Standardwerte und Fortschritt")
	check(race.config.has_section("1-0-0"),"Geister separat")
	var tape := Race.Trial.new()
	tape.begin(SAVE,0,3,false)
	tape.record(0.1,Vector3.ZERO,Vector3.ZERO,true,0)
	tape.finish(0.1,0,"PL1")
	check(FileAccess.file_exists(tape.path),"Geisterdatei vor dem Zurücksetzen")
	var normal := game.hud.panel.board.texture.get_image().get_region(Rect2i(216,272,72,24))
	check(normal.get_data()==original.get_data(),"Kürzel auf der Zieltafel wiederhergestellt")
	keypress(KEY_DOWN)
	keypress(KEY_ENTER)
	await snap("geist-reset")
	keypress(KEY_UP)
	keypress(KEY_ENTER)
	check(not race.config.has_section("1-0-0") and race.config.get_value("records","keep")==123,"Nur Ghost gelöscht")
	check(not FileAccess.file_exists(tape.path),"GST nach Bestätigung gelöscht")
	game.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("Optionen | Fehler ",failures)
	quit(1 if failures else 0)
