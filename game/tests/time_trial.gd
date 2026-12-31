extends "res://tests/competition.gd"
const Trial = preload("../tracks/time_trial.gd")
const PROFILE := "user://test-trial.cfg"

# Constant velocity and constant yaw rate give independent references
# for each GST timestamp, including the turn through +/- PI.
func sample_clock() -> void:
	var start := Vector3(-21.17,0.51,13.07)
	var speed := Vector3(44,3,-23)
	for hz: int in [30,72,120,144]:
		for mirror in [false,true]:
			var tape := Trial.new()
			tape.begin(PROFILE,0,1,mirror)
			for i in range(hz+1):
				var t := float(i)/hz
				tape.record(t,start+speed*t,Vector3(0,wrapf(3.0+t,-PI,PI),0),true,7)
			check(tape.count==Trial.HZ,"Anzahl der GST-Schritte bei %d Hz" % hz)
			tape.saved = tape.recording
			var worst := Vector3.ZERO
			var turn := 0.0
			for i in Trial.HZ:
				var t := float(i+1)/Trial.HZ
				var sample := tape.pose(i)
				worst = worst.max((sample.origin-(start+speed*t)).abs())
				turn = maxf(turn,absf(angle_difference(sample.basis.get_euler().y,3.0+t)))
			check(worst.x<=0.04501 and worst.z<=0.04501 and worst.y<=0.02101,
					"GST-Koordinaten bei %d Hz, Spiegel %s" % [hz,mirror])
			check(turn<0.00098,"GST-Winkel bei %d Hz" % hz)
	var jump := Trial.new()
	jump.begin(PROFILE,0,1,false)
	jump.record(0,Vector3.ZERO,Vector3.ZERO,true,0)
	jump.record(0.02,Vector3.RIGHT*4,Vector3.ZERO,false,1)
	jump.record(0.03,Vector3.RIGHT*8,Vector3.ZERO,true,2)
	jump.cut()
	jump.record(0.05,Vector3.RIGHT*12,Vector3.ZERO,true,3)
	jump.record(0.06,Vector3.RIGHT*80,Vector3.ZERO,true,4)
	jump.saved = jump.recording
	for i in 4:
		var at := jump.pose(i).origin
		check(absf(at.x-[4,8,12,80][i])<0.046 and (at.y>100)==(i==0),"Keine Zwischenposition beim Versetzen")
		check(jump.place(i,i)==2 and jump.place(i,i+1)==1,"Abschnitt bleibt ganzzahlig")

func codec() -> void:
	var track := 4
	var tape := Trial.new()
	tape.begin(PROFILE,track,3,false)
	var at := Vector3(2470.365*0.045,-183.78*0.021,-734.919*0.045)
	var angles := Vector3(-0.004,-PI/2-3.4765,0.003)
	for i in range(1,121):
		tape.record(i/120.0,at,angles,true,40)
	check(tape.count==72,"72 Messungen in einer Sekunde")
	check(tape.recording.decode_s16(10)==2470,"X relativ zum Kartenmittelpunkt")
	check(tape.recording.decode_s16(12)==-178 and tape.recording.decode_s16(14)==-734,"Höhe und Z aus Windows-Start")
	check(tape.recording.decode_s16(16)==4 and tape.recording.decode_s16(18)==3559 and tape.recording.decode_s16(20)==6430,"Winkel im Bogenmaß")
	tape.record(73.0/72,at,angles,false,41)
	check(tape.recording.decode_s16(12+72*14)==4821,"Unsichtbarer Wagen")
	check(tape.finish(1.019,8,"VQT")==OK,"Speichern")
	var replay := Trial.new()
	replay.begin(PROFILE,track,3,false)
	check(replay.saved.size()==302412 and replay.model==8 and replay.initials=="VQT" and is_equal_approx(replay.best,1.01),"Dateikopf")
	check(replay.saved.slice(10+72*14,24+72*14)==replay.saved.slice(-16,-2),"Letztes Bild wiederholt")
	check(replay.place(0,39)==2 and replay.place(0,40)==1,"Direkter Vergleich und Gleichstand")
	check(replay.pose(0).origin.distance_to(at)<0.06 and replay.pose(0).basis.z.distance_to(Basis.from_euler(angles).z)<0.002,"Lage des Geisterwagens")
	check(Trial.read_file(replay.path,1).is_empty(),"Falsche Strecke")
	replay.record(1,at,angles,true,0)
	replay.finish(1.02,0,"XYZ")
	check(Trial.read_file(replay.path,track)==replay.saved,"Langsamere Fahrt verworfen")
	var mirror := Trial.new()
	mirror.begin(PROFILE,track,3,true)
	var reflected := mirror.pose(0)
	check(reflected.origin.is_equal_approx(replay.pose(0).origin*Vector3(-1,1,1)) and reflected.basis.z.is_equal_approx(replay.pose(0).basis.z*Vector3(-1,1,1)),"Spiegelung")
	mirror.record(0.02,at*Vector3(-1,1,1),angles*Vector3(1,-1,-1),true,40)
	check(mirror.recording.slice(10,24)==replay.saved.slice(10,24),"Spiegel-Aufzeichnung")
	mirror.finish(0.02,5,"ABC")
	check(Trial.read_file(replay.path,track).decode_s16(0)==5,"Schnellere Fahrt übernommen")
	var long_run := Trial.new()
	long_run.begin(PROFILE,track,9,false)
	long_run.record(300,at,angles,true,0)
	long_run.finish(300,5,"ABC")
	check(long_run.count==21600 and not FileAccess.file_exists(long_run.path),"Zeitgrenze")
	DirAccess.make_dir_recursive_absolute(long_run.path.get_base_dir())
	for size in [4,302412]:
		var broken := FileAccess.open(long_run.path+".invalid",FileAccess.WRITE)
		var data := replay.saved.slice(0,size)
		data.encode_s16(0,11)
		broken.store_buffer(data)
		broken.close()
		check(Trial.read_file(long_run.path+".invalid",track).is_empty(),"Ungültiger Geisterwagen")
		DirAccess.remove_absolute(long_run.path+".invalid")

func germany_codec() -> void:
	check(Trial.filename("user://serie.cfg",7,3)=="user://Ghosts/HARZRAMPE.VQG"
			and Trial.filename(PROFILE,7,9)=="user://test-trial-Ghosts/9/HARZRAMPE.VQG",
			"Eigene Geister für den neuen deutschen Streckenverlauf")
	check(Trial.filename("user://serie.cfg",6,3)=="user://Ghosts/TOKYOBUL.GST",
			"Dateiname der bisherigen Classic-Strecke unverändert")
	var tape := Trial.new()
	tape.begin(PROFILE,7,9,false)
	var point := Vector3(610,119,-731)
	tape.record(540,point,Vector3.ZERO,true,4237)
	tape.record(540.75,point+Vector3.RIGHT,Vector3.ZERO,true,4238)
	check(tape.finish(540.75,4,"VQG")==OK,"Mehrrundengeist über fünf Minuten")
	var replay := Trial.new()
	replay.begin(PROFILE,7,9,true)
	check(replay.best==540.75 and replay.model==4 and replay.initials=="VQG","Erweiterter Zeitstempel")
	if replay.saved.is_empty():
		return
	var tick := 540*Trial.HZ+53
	check(replay.pose(tick).origin.distance_to(Vector3(-611,119,-731))<0.07,"Gespeicherte Pose nach 540 Sekunden")
	check(replay.place(tick,4237)==2 and replay.place(tick,4238)==1,"Sektionsvergleich einschließlich Gleichstand")
	check(replay.pose(tick+100)==replay.pose(tick),"Zielposition bleibt erhalten")
	check(Trial.read_file(tape.path,6).is_empty() and Trial.filename(PROFILE,7,3)!=tape.path,"Kurs und Rundenzahl getrennt")
	var broken := FileAccess.open(tape.path+".invalid",FileAccess.WRITE)
	broken.store_buffer(replay.saved.slice(0,-1))
	broken.close()
	check(Trial.read_file(tape.path+".invalid",7).is_empty(),"Unvollständige VQG-Aufnahme")
	DirAccess.remove_absolute(tape.path+".invalid")

# Compare the actual file with the car poses at the start of each
# running tick. GST step one is due at 1/72 s. At green the car rests.
func check_trace(path: String, trace: PackedVector3Array) -> void:
	var replay := Trial.new()
	replay.saved = Trial.read_file(path,0)
	if replay.saved.is_empty():
		check(false,"Gespeicherte Zeitfahrt lesen")
		return
	var maximum := Vector3.ZERO
	var total := 0.0
	for i in race.trial.count:
		var step := (i+1)*Engine.physics_ticks_per_second
		var frame := ceili(float(step)/Trial.HZ)-1
		var late := float((frame+1)*Trial.HZ-step)/Trial.HZ
		var target := trace[frame].lerp(trace[maxi(0,frame-1)],late)
		var diff := (replay.pose(i).origin-target).abs()
		maximum = maximum.max(diff)
		total += Vector2(diff.x,diff.z).length()
	print("GST | größte Abstände je Achse ",maximum," | Mittel XZ ",total/race.trial.count)
	check(maximum.x<=0.0451 and maximum.z<=0.0451 and maximum.y<=0.0211,
			"Alle drei Runden innerhalb einer GST-Einheit pro Achse")

func target_table() -> void:
	race.finish_age = Race.FINISH_SECONDS+2
	drive._process(0)
	var panel := drive.hud.panel
	check(race.results_view() and race.standings() and race.focus<0,"Zielübersicht")
	check(panel.board.field==race.field and panel.board.replay,"Zeitentabelle mit Wiederholung")
	check(race.field.models.size()==1 and race.field.order==[0],"Kein zweiter Rennteilnehmer")
	if panel.paint:
		check(race.show_table(),"Originalanzeige statt Textfenster")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	Trial.clear(PROFILE)
	sample_clock()
	codec()
	germany_codec()
	drive = Drive.new()
	drive.race.save_path = PROFILE
	root.add_child(drive)
	race = drive.race
	race.config.clear()
	race.track = 0
	race.mode = Race.TRIAL
	race.laps = 3
	race.slot = 0
	race.skill = 2
	race.obstacles = false
	race.show_ghost = true
	race.start()
	check(not race.ghost and race.trial.rank==0,"Erste Fahrt ohne Gegner")
	var car := drive.car
	var seen := 0
	var trace := PackedVector3Array()
	for tick in 36000:
		if race.state==Race.RESULTS:
			break
		if race.state==Race.RUNNING:
			trace.append(car.position-Vector3.UP*car.height)
		if race.state==Race.RUNNING and tick%4==0:
			seen |= 1<<race.field.completed
			var speed := car.linear_velocity.slide(Vector3.UP).length()
			var ahead := race.field.progress[0]+clampf(speed*0.48,8,24)
			var target := (race.field.line.at(ahead)-car.position).slide(Vector3.UP)
			var error := (-car.basis.z.slide(Vector3.UP)).signed_angle_to(target,Vector3.UP)
			pedals(1,0,clampf(-error*3.1+car.angular_velocity.y*0.17,-1,1))
		await physics_frame
		if tick%2400==0:
			print("Runden ",race.field.completed," | Meter ",race.field.progress[0]," | Sekunden ",race.time)
			check(not FileAccess.file_exists(race.trial.path),"Keine Zwischenzeit als Geist")
	pedals(0,0,0)
	check(seen==7 and race.field.completed==3,"Drei Runden mit Fahrereingaben")
	var seconds := race.time
	var path := race.trial.path
	check(race.state==Race.RESULTS and race.trial.count==floori(seconds*72+1e-6),"Gesamtes Rennen aufgezeichnet")
	if race.trial.count>0:
		check_trace(path,trace)
	print("GST ",ProjectSettings.globalize_path(path)," | ",seconds," s | ",race.trial.count," Schritte")
	var board := drive.hud.panel.board
	check(race.show_finish() and not race.results_view(),"Erst ausrollen")
	target_table()
	check(board.trial_order.is_empty() and not board.second_name,"Erste Fahrt allein")
	await snap("zeitfahren-solo")
	race.slot = 4
	drive.preferences.names[0] = "VQT"
	drive.preferences.apply(race)
	race.input_key(KEY_J)
	check(race.state==Race.GRID,"Zeitrennen wiederholen")
	check(race.ghost and race.trial.model==5 and race.trial.best>seconds-0.011,"Geisterbus bei Fahrzeugwechsel")
	if not race.ghost:
		quit(1)
		return
	race.countdown = 0
	await ticks(93)
	await snap("geist")
	var pose := race.ghost.transform
	var count := race.trial.count
	race.input_key(KEY_ESCAPE)
	await ticks(40)
	check(race.trial.count==count and race.ghost.transform==pose,"Geist in Pause")
	race.input_key(KEY_ESCAPE)
	await ticks(2000)
	drive._process(0)
	check(race.trial.rank==2 and drive.hud.panel.rank==2,"Platz zwei gegen den Geist")
	var first := race.trial.saved
	race.time = seconds+1
	race.finish()
	check(Trial.read_file(path,0)==first,"Schlechtere Gesamtzeit verworfen")
	target_table()
	check(board.trial_order==[1,0] and board.result_time(1)==race.trial.best and board.result_time(0)==race.time,"Geist schneller")
	check(board.reveal(1)==320 and board.second_name!=null and board.initials=="VQT","Beide Kürzel und Zeiten")
	await snap("zeitfahren")
	race.input_key(KEY_N)
	check(race.state==Race.MENU,"Zurück ins Menü")
	race.start()
	race.time = race.trial.best
	race.finish()
	target_table()
	check(board.trial_order==[1,0] and Trial.read_file(path,0)==first,"Gleichstand erhält den alten Geist")
	race.show_ghost = false
	race.start()
	check(not race.ghost and race.trial.rank==0 and race.trial.best<INF,"Geist ausgeschaltet, Bestzeit bleibt")
	race.time = seconds+1
	race.finish()
	target_table()
	check(board.trial_order.is_empty() and not board.second_name,"Deaktivierter Geist bleibt aus der Wertung")
	race.show_ghost = true
	if "--keep" not in args:
		race.start()
		var old := race.trial.best
		race.time = old-8
		race.ghost_step()
		race.finish()
		target_table()
		check(board.trial_order==[0,1] and board.result_time(1)==old and race.trial.best<old,"Alte Zeit trotz Verbesserung sichtbar")
		check(board.reveal(0)==320 and board.reveal(1)==0,"Langsamerer Geist noch unterwegs")
		var samples := race.trial.count
		race.step(1.0/36)
		var frame := floori((race.time+race.finish_age)*Trial.HZ+1e-6)
		check(race.ghost.visible and race.ghost.transform.is_equal_approx(race.trial.pose(frame)),"Geist fährt nach dem Spieler weiter")
		check(race.trial.count==samples and race.time==old-8,"Eigene Fahrt bleibt abgeschlossen")
		race.finish_age = 10
		drive._process(0)
		check(board.reveal(1)==320,"Spätere Vergleichszeit")
		await snap("zeitfahren-bestzeit")
		race.finish_age = 300-race.time
		race.step(1.0/36)
		check(not race.ghost.visible,"Ende der fünf Minuten")
	race.laps = 1
	race.start()
	check(race.trial.path!=path and race.trial.best==INF,"Andere Rundenzahl")
	if "--keep" not in args:
		Trial.clear(PROFILE)
		check(not FileAccess.file_exists(path) and not FileAccess.file_exists(Trial.filename(PROFILE,4,3))
				and not FileAccess.file_exists(Trial.filename(PROFILE,7,9)),"Geister zurückgesetzt")
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("Zeitfahren | Fehler ",failures)
	quit(1 if failures else 0)
