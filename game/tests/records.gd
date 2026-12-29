extends "res://tests/competition.gd"
const Main = preload("../classic/main.gd")
const Records = preload("../classic/records.gd")

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	drive._unhandled_input(event)

func check_ranking() -> void:
	var data := Records.new()
	var config := ConfigFile.new()
	for i in 5:
		check(data.insert(config,0,true,0,50.0-i),"Einfügen")
	check(not data.insert(config,0,true,1,50.0),"Gleichstand auf Platz fünf")
	check(data.insert(config,0,true,1,46.0),"Gleichstand auf Platz eins")
	var rows := data.table(config,0,true)
	check(rows.size()==5 and rows[0][0]=="PL1" and rows[1][0]=="PL2" and rows[4][1]==49.0,"Stabile Sortierung")
	check(data.table(config,0,false).is_empty() and data.table(config,1,true).is_empty(),"Getrennte Wertungen")
	var existing := data.table(config,0,true)
	var legacy: PackedByteArray = config.get_value("records","lap0")
	for key in ["lap7","total7"]:
		config.set_value("records",key,legacy)
	check(data.table(config,7,true).is_empty() and data.table(config,7,false).is_empty(),
			"Keine Rekorde der kürzeren Deutschlandstrecke übernehmen")
	check(data.insert(config,7,false,1,584.19) and data.insert(config,7,true,0,180.45),"Deutsche Wertungen")
	check(data.best(config,7,false)==584.19 and data.best(config,7,true)==180.45
		and data.table(config,0,true)==existing,"Neue und alte Wertung getrennt")
	for key in ["lap7","total7"]:
		check(config.get_value("records",key)==legacy,"Alte Wertung bleibt erhalten")
	for invalid in [0,-1,NAN,INF]:
		check(not data.insert(config,0,true,0,invalid),"Keine ungültigen Zeiten")

func menus(game: Main) -> void:
	var menu := game.front
	press(KEY_UP)
	press(KEY_ENTER)
	check(menu.page==Main.Menu.QUIT and menu.row==1,"Beenden mit Nein vorbelegt")
	await snap("beenden-menue")
	press(KEY_ENTER)
	press(KEY_UP)
	press(KEY_ENTER)
	check(menu.page==Main.Menu.RECORDS,"Rekorde öffnen")
	for kind in 2:
		for track in 8:
			check(menu.record_track==track and menu.record_lap==bool(kind),"Strecke und Zeit")
			await snap("rekord-%d-%d" % [kind,track])
			if folder:
				var path := folder.path_join("tafel-%d-%d.png" % [kind,track])
				check(menu.record_page.get_image().save_png(path)==OK,"Native Tabellenebene")
			press(KEY_RIGHT)
		press(KEY_DOWN)
		press(KEY_RIGHT)
		await snap("zeitwahl-%d" % kind)
		press(KEY_ENTER)
	check(menu.row==0 and menu.record_track==0 and not menu.record_lap,"Ringauswahl")
	press(KEY_LEFT)
	check(menu.record_track==7 and race.track==0,"Rückwärts ohne Streckenwechsel")
	press(KEY_ESCAPE)
	check(menu.page==Main.Menu.HOME and menu.row==3,"Zurück zu Rekorde")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	check_ranking()
	var game := load("res://classic/main.tscn").instantiate() as Main
	drive = game
	race = drive.race
	race.save_path = "user://test-records.cfg"
	root.add_child(game)
	race.config.clear()
	if not race.records:
		printerr("Rekordimport fehlt")
		quit(1)
		return
	await menus(game)
	race.mode = Race.SINGLE
	race.skill = 0
	race.laps = 3
	game.go(false)
	race.countdown = 0
	await ticks(3)
	await lap()
	check(race.field.completed==1 and not race.config.has_section("records"),"Keine vorzeitige Speicherung")
	check(race.record_notice(race.lap_notice),"Rundenrekord")
	await snap("rundenrekord")
	await ticks(32)
	check(not race.record_notice(race.lap_notice),"Blinkpause")
	await lap()
	await lap()
	check(race.state==Race.RESULTS and race.lap_times.size()==3,"Drei gewertete Runden")
	check(race.record_notice(race.total_notice),"Streckenrekord")
	await snap("streckenrekord")
	var saved := ConfigFile.new()
	check(saved.load(race.save_path)==OK,"Rekorde neu laden")
	check(race.records.best(saved,0,false)==race.time,"Gesamtzeit")
	var laps := race.lap_times.duplicate()
	laps.sort()
	var rows := race.records.table(saved,0,true)
	for i in 3:
		check(rows[i][0]==race.records.initials[0] and rows[i][1]==laps[i],"Einzelne Runde")
	race.start()
	check(not race.record_notice(race.total_notice) and race.fastest_lap==laps[0],"Neustart")
	race.laps = 1
	race.time = 0.1
	race.complete_lap()
	check(race.records.best(race.config,0,false)==race.records.best(saved,0,false),"Keine Kurzstreckenrekorde")
	race.laps = 3
	race.mode = Race.PURSUIT
	race.start()
	for i in 3:
		race.time += 0.1
		race.complete_lap()
	check(race.records.best(race.config,0,true)==laps[0],"Keine Rekorde im Verfolgermodus")
	game.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("Rekordtafeln | Fehler ",failures)
	quit(1 if failures else 0)
