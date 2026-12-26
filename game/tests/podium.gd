extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Race = preload("../tracks/competition.gd")
var drive: Drive

func snap(name: String) -> void:
	if not folder.is_empty():
		await process_frame
		await process_frame
		capture(name)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	drive.set_physics_process(false)
	var race := drive.race
	var panel := drive.hud.panel
	race.track = 0
	race.slot = 0
	race.mode = Race.SINGLE
	race.start()
	for digit in [1,4,7]:
		var tile := panel.instruments.masks.get_region(Rect2i(256+digit*20,352,20,24))
		check(tile.get_region(Rect2i(0,0,1,24)).get_data().count(0)==24,"Zeichen beginnt mit Abstand")
		var x := 4 if digit==1 else 1
		check(tile.get_region(Rect2i(x,0,1,24)).get_data().count(0)<24,"Zentrierung der Ziffer %d" % digit)
	check(panel.instruments.laurels.get_size()==Vector2i(267,84),"Zielgrafik")
	if drive.fx:
		check(panel.laurels!=null,"Kränze geladen")
		check(drive.fx.signals[2]!=null,"Zielton")
	race.state = Race.RUNNING
	race.light = -1
	drive._process(0)
	check(panel.lap_count()==1 and panel.lap_seconds(0)==0,"Erste Runde")
	race.time = 53.515
	race.complete_lap()
	race.time = 89.5
	drive._process(0)
	check(panel.lap_count()==2 and is_equal_approx(panel.lap_seconds(1),35.985),"Zweite Runde")
	race.time = 98.102
	race.complete_lap()
	race.time = 124.155
	drive._process(0)
	check(panel.lap_count()==3 and is_equal_approx(panel.lap_seconds(2),26.053),"Dritte Runde")
	await snap("runde-drei")
	race.time = 143.753
	race.complete_lap()
	check(race.state==Race.RESULTS and race.show_finish(),"Ziel")
	if drive.fx:
		check(drive.fx.signal_player.stream==drive.fx.signals[2],"Ton bei Platz eins")
	race.step(10.0/36)
	check(is_equal_approx(race.award_scale(),0.4),"Größe nach zehn Ticks")
	race.step(15.0/36)
	for rank in range(1,7):
		race.field.order.erase(0)
		race.field.order.insert(rank-1,0)
		drive._process(0)
		check(panel.rank==rank and panel.award_scale==(1.0 if rank<=3 else 0.0),"Kranz %d" % rank)
		check(panel.timer==143.753 and panel.lap_count()==3,"Endzeit")
		for row in 3:
			check(is_equal_approx(panel.lap_seconds(row),[53.515,44.587,45.651][row]),"Rundenzeit")
		if rank in [1,2,3,6]:
			await snap("ziel-%d" % rank)
	race.step(95.01/36)
	check(not race.show_finish(),"Ergebnisse nach 120 Ticks")
	race.input_key(KEY_J)
	check(race.state==Race.GRID and race.track==0 and race.slot==0,"Noch mal fahren")
	race.laps = 5
	drive._process(0)
	check(panel.lap_count()==1 and panel.waiting and panel.award_scale==0,"Neustart")
	race.state = Race.RUNNING
	for i in 5:
		race.time += 40+i
		race.complete_lap()
	drive._process(0)
	check(panel.lap_seconds(0)==42 and panel.lap_seconds(2)==44,"Letzte drei von fünf Runden")
	race.input_key(KEY_N)
	check(race.state==Race.MENU,"Zurück mit N")
	race.mode = Race.TRIAL
	check(not race.awarded(),"Kein Kranz im Zeitrennen")
	race.mode = Race.PURSUIT
	check(race.awarded(),"Sieger der Verfolgung")
	race.field.order.erase(0)
	check(not race.awarded(),"Ausgeschieden")
	race.start()
	race.finish()
	race.input_key(KEY_ESCAPE)
	check(race.state==Race.MENU,"Zielanzeige überspringen")
	drive.queue_free()
	await process_frame
	if not folder.is_empty():
		OS.delay_msec(300)
	print("Rundenzeiten und Zieleinlauf | Fehler ",failures)
	quit(1 if failures else 0)
