extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Board = preload("../tracks/results.gd")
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
	check(Board.clock(129.66)=="02:09:65","Gebrochene Sekunde wie in der Windows-Aufnahme")
	check(Board.clock(-1)=="--:--:--","Offene Zeit")
	drive = Drive.new()
	root.add_child(drive)
	drive.set_physics_process(false)
	var race := drive.race
	race.track = 0
	race.slot = 0
	race.skill = 2
	race.mode = race.SINGLE
	race.laps = 3
	race.start()
	var field := race.field
	var panel := drive.hud.panel
	check(panel.instruments.results.get_size()==Vector2i(320,1098),"Ergebnisgrafiken")
	check(panel.instruments.digit_widths.size()==12,"Schriftbreiten")
	# Replay the finishing times from the six slots of the Canada race.
	field.models.assign([5,9,6,1,3,4])
	race.state = race.RUNNING
	var section := field.racers[0].count-1
	for pair in [[2,129.66],[3,138.406],[4,138.605],[1,139.813],[0,140.461],[5,143.169]]:
		var i: int = pair[0]
		var current := field.racers[i]
		current.laps = 2
		current.quarters = 3
		current.last_probe = section
		field.race_clock = pair[1]
		field._observe(i,PackedInt32Array([0,0,section,section]),true,false)
		field._rank(false)
		if i==0:
			race.time = pair[1]
			race.finish()
			check(field.finish_times[5]<0 and race.show_finish(),"Sechster Wagen noch unterwegs")
		check(field.finish_times[i]==pair[1],"Zielzeit pro Wagen")
	check(field.order==[2,3,4,1,0,5],"Zielreihenfolge")
	check(is_equal_approx(field.finish_times[5]-race.time,2.708),"Später Zieleinlauf")
	var board := panel.board
	for tick in [0,1,17,32,33,60,99,150,197,230]:
		race.finish_age = race.FINISH_SECONDS+tick/36.0
		drive._process(0)
		for j in 6:
			check(board.reveal(j)==clampi((tick-33*j)*10,0,320),"Aufbau der Zeilen")
		if drive.fx:
			check(board.field==field and race.show_table(),"Tabelle im Spiel")
			if tick==60:
				await snap("aufbau")
			if tick==230:
				await snap("streckenergebnisse")
	race.input_key(KEY_J)
	drive._process(0)
	check(race.field!=field and race.field.finish_times.count(-1.0)==6 and not board.field,"Wiederholung")
	if not folder.is_empty():
		for i in range(1,7):
			race.track = i
			race.start()
			race.field.finish_times.fill(0)
			race.finish()
			race.finish_age = 10
			await snap("zielkamera-%d" % i)
	drive.queue_free()
	await process_frame
	if not folder.is_empty():
		OS.delay_msec(300)
	print("Streckenergebnisse | Fehler ",failures)
	quit(1 if failures else 0)
