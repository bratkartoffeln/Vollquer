extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Race = preload("../tracks/competition.gd")
var drive: Drive
var race: Race

func snap(name: String) -> void:
	if not folder.is_empty():
		await process_frame
		await process_frame
		capture(name)

func place(i: int, seconds: float) -> void:
	var field := race.field
	var racer := field.racers[i]
	racer.laps = race.laps-1
	racer.last_probe = racer.count-1
	racer.quarters = 3
	field.race_clock = seconds
	field.time_left = 0
	field._observe(i,PackedInt32Array([0,0,racer.last_probe,racer.last_probe]),true,false)
	field._rank(false)
	if i==0:
		race.time = seconds
		race.finish()

func advance(seconds: float) -> void:
	race.finish_age = seconds-race.time
	race.field.race_clock = seconds
	drive._physics_process(1.0/120)
	drive._process(0)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	drive = Drive.new()
	drive.race.save_path = "user://spectator-test.cfg"
	var config := ConfigFile.new()
	config.set_value("options","name0","ABC")
	check(config.save(drive.race.save_path)==OK,"Spielerkürzel vor dem Start speichern")
	root.add_child(drive)
	drive.set_physics_process(false)
	race = drive.race
	race.skill = 0
	race.track = 0
	race.slot = 0
	race.start()
	var field := race.field
	var board := drive.hud.panel.board
	if drive.preferences:
		check(board.initials=="ABC" and board.widths.size()==board.DIGITS.length()
			and board.widths==drive.hud.panel.instruments.digit_widths,"Ziffern für gespeichertes Kürzel")
	check(drive.hud.panel.instruments.cameras.size()==105,"Drei Kameras je Strecke")
	for pair in [[2,160.194],[1,160.478],[3,161.47],[5,162.457],[0,164.81]]:
		place(pair[0],pair[1])
	advance(168.10)
	check(race.focus<0 and race.show_finish(),"Erst der eigene Zieleinlauf")
	advance(168.15)
	check(race.focus==4 and drive.watched==4 and drive.hud.focused==4,"Frontansicht und Kartenmarkierung")
	var rival := field.cars[4]
	check((drive.camera.position-rival.position).dot(-rival.basis.z)>0,"Kamera vor dem Wagen")
	check(drive.camera.basis.z.dot(-rival.basis.z)>0.5,"Blick gegen die Fahrtrichtung")
	# Let the AI actually drive while the player's clock stays stopped.
	var before := rival.position
	for tick in 720:
		drive._physics_process(1.0/120)
	drive._process(0)
	check(rival.position.distance_to(before)>10 and race.time==164.81,"Weiterfahrt im Hintergrund")
	check(board.reveal(4)==320 and board.reveal(5)==0,"Fünf gewertete Zeiten")
	await snap("front")
	place(4,175.862)
	advance(175.862)
	check(race.focus<0 and board.reveal(5)==0,"Hohe Kamera beim letzten Zieleinlauf")
	advance(176.27)
	check(board.reveal(5)>0 and board.reveal(5)<320,"Verspätete Zeile läuft ein")
	await snap("einlauf")
	advance(177)
	check(board.reveal(5)==320 and field.order==[2,1,3,5,0,4],"Vollständige Wertung")
	race.input_key(KEY_J)
	check(race.focus<0 and race.state==Race.GRID,"Neustart")
	race.mode = Race.CUP
	race.start()
	place(0,120)
	advance(124)
	check(race.focus==1 and not race.cup_scored and race.points[0]==0,"Noch keine Punkte")
	race.field.order.assign([0,3,1,2,4,5])
	for tick in 120:
		race._update_focus()
	check(race.focus==1,"Frontkamera bleibt beim überholten Wagen")
	place(3,125)
	advance(125.9)
	check(race.focus==1 and drive.watched==1,"Keine Umschaltung beim Zieleinlauf des Überholenden")
	check(board.reveal(1)==320 and board.reveal(2)==0,"Überholender erscheint vor dem beobachteten Wagen")
	await snap("ueberholt")
	place(1,126)
	advance(126)
	check(race.focus==2 and drive.watched==2,"Wechsel zum nächsten Wagen beim Zieleinlauf")
	place(2,127)
	place(5,127)
	advance(127)
	check(race.focus==4 and board.reveal(5)==0,"Zwei Wagen im gleichen Schritt")
	place(4,130)
	advance(130)
	advance(132)
	check(race.focus<0 and race.cup_scored and race.points==[10,5,3,7,1,2],"Einmalige Punkte nach Reihenfolge")
	check(board.field==race.field and board.scores.is_empty(),"Zuerst die letzten Zielzeiten")
	check(board.field.order==[0,3,1,2,5,4],"Reihenfolge der sechs Zieleinfahrten")
	var times := [120,125,126,127,127,130]
	for row in times.size():
		check(board.reveal(row)==320 and board.result_time(board.field.order[row])==times[row],
			"Zielzeit auf Platz %d" % (row+1))
	await snap("zeiten")
	race.input_key(KEY_ENTER)
	drive._process(0)
	check(board.scores==race.heat and board.ranking.is_empty(),"Streckenpunkte")
	await snap("streckenpunkte")
	race.input_key(KEY_ENTER)
	drive._process(0)
	check(board.ranking==[0,3,1,2,5,4] and board.scores==race.points,"Gesamtpunkte")
	await snap("punkte")
	race.mode = Race.SINGLE
	race.start()
	for i in [3,4,1,2,5,0]:
		place(i,140)
	advance(144)
	check(race.focus<0 and race.results_view(),"Letzter Spieler direkt zur Zielkamera")
	drive.queue_free()
	await process_frame
	if not folder.is_empty():
		OS.delay_msec(300)
	print("Zielkameras | Fehler ",failures)
	quit(1 if failures else 0)
