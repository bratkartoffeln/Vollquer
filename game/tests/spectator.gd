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

# Capture the two engine channels in isolation. An active stream can
# still be silent if the result screen has set both gains to zero.
func listen(i: int) -> void:
	var fx := drive.fx
	if not fx:
		return
	check(not fx.muted and fx.focus==i,"Ton folgt Wagen %d" % i)
	var pair := fx.motors[i]
	var motor := race.field.effects[i].driver.motor if i else drive.car.handling
	check(pair.curve==drive.fleet.engine_curves[race.field.models[i]]
		and pair.settings==Drive.Effects.Voice.mix(pair.curve,motor.engine_load,1.0),"Motorprofil und Drehzahl")
	var index := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index,"Zielkamera")
	var pcm := AudioEffectCapture.new()
	AudioServer.add_bus_effect(index,pcm)
	AudioServer.set_bus_mute(index,true)
	for voice in pair.channels:
		voice.bus = "Zielkamera"
	OS.delay_msec(75)
	pcm.clear_buffer()
	OS.delay_msec(110)
	var peak := 0.0
	for point in pcm.get_buffer(pcm.get_frames_available()):
		peak = maxf(peak,point.length())
	for voice in pair.channels:
		voice.bus = "Master"
	AudioServer.remove_bus(index)
	print("Zielkamera | Wagen ",i," | Motorspitze ",peak)
	check(peak>0.0001,"Motor hörbar bei Wagen %d" % i)
	if i>0:
		var player := fx.motors[0].settings
		check(player.y==0 and player.w==0,"Eigener Motor nach Kamerawechsel stumm")

func driving_sounds(i: int) -> void:
	var fx := drive.fx
	if not fx or not fx.bank:
		return
	var field := race.field
	var body := field.bodies[i]
	var effect := field.effects[i]
	var at := field.cars[i].position
	var saved := body.velocity
	var code := effect.flight.codes[0]
	var slip := effect.slip_time
	var pulse := effect.turbo
	body.velocity = -field.cars[i].basis.z*30
	effect.flight.codes[0] = 12
	effect.slip_time = 0.1
	effect.turbo = false
	drive._process(0.1)
	check(fx.terrain.playing and fx.terrain.stream==fx.textures[2] and fx.skids[i].playing,
		"Schlamm und Rutschen beim beobachteten Fahrer")
	check(is_equal_approx(fx.wind.pitch_scale,0.65+30*0.016),"Fahrtwind des beobachteten Fahrers")
	effect.turbo = true
	drive._process(0.1)
	check(fx.boost_sample.playing and fx.specials.size()>i and fx.specials[i].playing
		and fx.specials[i].stream==fx.nitro[field.models[i]],"Modellspezifischer Schub")
	for voice in fx.impacts:
		voice.stop()
	field.landing_sound.emit(at,-2)
	check(not fx.impacts.is_empty() and fx.impacts[0].playing and fx.impacts[0].stream==fx.hits["landing"]
		and is_equal_approx(fx.impacts[0].volume_linear,0.3125),"Landung am Kameraziel")
	body.velocity = saved
	effect.flight.codes[0] = code
	effect.slip_time = slip
	effect.turbo = pulse

# A winner enters the first bend under power. Both cars must still
# steer during braking while the camera stays at the finish line.
func run_out(track: int) -> void:
	race.mode = Race.SINGLE
	race.track = track
	race.skill = 2
	race.obstacles = false
	race.start()
	await physics_frame
	var car := drive.car
	car.freeze = false
	await physics_frame
	var field := race.field
	var line := field.line
	var rival := field.cars[1]
	var driver := field.effects[1].driver
	for i in 2:
		field.progress[i] = line.length-10-7*i
		var pose := line.pose(field.progress[i],1.8-3.6*i)
		pose.origin.y = drive.level.surface_grid.contact(pose.origin,false,true).y
		if i==0:
			drive.place_on_road(pose.origin,Vector3.UP,pose.basis.get_euler().y,32)
			car.handling.gear = 2
			car.contacts = 4
		else:
			rival.transform = pose
			field.speed[i] = 32
			field.lane[i] = -1.8
			driver.motor.gear = 2
	race.state = Race.RUNNING
	place(0,120)
	place(1,120.1)
	var distance := field.progress.duplicate()
	var error := 0.0
	var steered := false
	var rival_steered := false
	var camera := drive.camera
	var gliding := Transform3D.IDENTITY
	var settled := Transform3D.IDENTITY
	var held := true
	var frames := 0
	pedals(0,1,-1)
	for tick in 720:
		await physics_frame
		if race.rolling():
			held = held and race.finish_view() and not race.results_view() and race.focus<0
			var gate := camera.terrain*drive.level.route[-1]
			var relative := camera.transform.translated(-gate)
			if race.finish_age<0.1:
				gliding = relative
			elif race.finish_age>camera.FINISH_GLIDE+0.1:
				if not frames:
					settled = relative
				frames += 1
				held = held and settled.is_equal_approx(relative) and not camera.is_position_behind(gate)
		for i in 2:
			var p := car.position if i==0 else rival.position
			distance[i] = line.project(p,distance[i])
			error = maxf(error,(line.at(distance[i])-p).slide(Vector3.UP).length())
		if car.handling.auto_finish and absf(car.steering)>0.01 and car.classic_speed()>1:
			steered = true
		if driver.locked and absf(driver.steering)>1 and field.speed[1]>1:
			rival_steered = true
		if car.freeze and absf(field.speed[1])+absf(field.lateral[1])<0.01:
			break
	pedals(0,0,0)
	print("Zielkurve ",track," | Abstand ",error," | Sekunden ",race.finish_age)
	check(not gliding.is_equal_approx(settled),"Kameranachlauf auf Strecke %d" % track)
	check(held and frames>100 and settled.origin.dot(race.finish_grid.basis.z)>0,
		"Kamera bleibt bis zum Stillstand vor dem Ziel auf Strecke %d" % track)
	check(race.results_view() and race.focus>1 and drive.watched==race.focus,
		"Nach Stillstand zum nächsten Fahrer auf Strecke %d" % track)
	check(error<4 and steered and rival_steered,"Beide folgen der Kurve auf Strecke %d" % track)
	check(race.time==120 and car.freeze and car.linear_velocity.is_zero_approx()
		and absf(field.speed[1])+absf(field.lateral[1])<0.01,"Stillstand auf Strecke %d" % track)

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
	race.state = Race.RUNNING
	drive.car.freeze = false
	drive._process(0.1)
	var field := race.field
	var board := drive.hud.panel.board
	if drive.preferences:
		check(board.initials=="ABC" and board.widths.size()==board.DIGITS.length()
			and board.widths==drive.hud.panel.instruments.digit_widths,"Ziffern für gespeichertes Kürzel")
	check(drive.hud.panel.instruments.cameras.size()==105,"Drei Kameras je Strecke")
	for pair in [[2,160.194],[1,160.478],[3,161.47],[5,162.457],[0,164.81]]:
		place(pair[0],pair[1])
	advance(164.81)
	check(race.rolling(),"Eigener Wagen rollt beim Zieleinlauf weiter")
	listen(0)
	advance(165.19)
	check(drive.car.driving_forward,"Platz fünf behält kurz Gas")
	advance(165.23)
	check(not drive.car.driving_forward and not drive.car.reversing,"Platz fünf bremst nach 0,4 s")
	advance(166.79)
	check(race.focus<0 and race.show_finish(),"Erst der eigene Zieleinlauf")
	listen(0)
	drive.car.freeze = true
	advance(166.81)
	check(race.focus==4 and drive.watched==4 and drive.hud.focused==4,"Frontansicht und Kartenmarkierung")
	var rival := field.cars[4]
	check((drive.camera.position-rival.position).dot(-rival.basis.z)>0,"Kamera vor dem Wagen")
	check(drive.camera.basis.z.dot(-rival.basis.z)>0.5,"Blick gegen die Fahrtrichtung")
	var key_event := InputEventKey.new()
	key_event.pressed = true
	key_event.physical_keycode = KEY_QUOTELEFT
	drive._unhandled_input(key_event)
	drive._process(0)
	check(race.table_hidden and drive.hud.panel.show_points and not race.show_table(),"Tabelle mit physischer Taste aus")
	check(drive.hud.focused==4,"Markierung bleibt ohne Tabelle")
	key_event.echo = true
	drive._unhandled_input(key_event)
	check(race.table_hidden,"Keine Tastenwiederholung")
	key_event.echo = false
	key_event.keycode = KEY_TAB
	key_event.physical_keycode = KEY_TAB
	for view in 3:
		drive._unhandled_input(key_event)
		race._update_focus()
		drive._process(0)
		check(race.result_camera==view and race.focus<0 and drive.hud.focused<0,"Feste Kamera %d" % view)
		check(race.table_hidden and race.cup_page==Race.TIMES,"Ansicht unabhängig von der Tabelle")
		await snap("fest%d"%view)
	drive._unhandled_input(key_event)
	drive._process(0)
	check(race.focus==4 and drive.hud.focused==4,"Zurück zum fahrenden Wagen")
	race.input_key(KEY_ASCIICIRCUM)
	drive._process(0)
	check(not race.table_hidden and not drive.hud.panel.show_points and race.show_table(),"Tabelle wieder da")
	# Let the AI actually drive while the player's clock stays stopped.
	var before := rival.position
	for tick in 720:
		drive._physics_process(1.0/120)
	drive._process(0)
	check(rival.position.distance_to(before)>10 and race.time==164.81,"Weiterfahrt im Hintergrund")
	check(board.reveal(4)==320 and board.reveal(5)==0,"Fünf gewertete Zeiten")
	listen(4)
	driving_sounds(4)
	await snap("front")
	place(4,175.862)
	advance(175.862)
	check(race.focus==4 and board.reveal(5)==0,"Kamera bleibt beim letzten Zieleinlauf")
	listen(4)
	advance(176.27)
	check(board.reveal(5)>0 and board.reveal(5)<320,"Verspätete Zeile läuft ein")
	await snap("einlauf")
	advance(177.84)
	check(race.focus==4,"Letzten Wagen noch nach 1,98 Sekunden zeigen")
	advance(177.862)
	check(race.focus<0,"Hohe Kamera zwei Sekunden nach dem letzten Zieleinlauf")
	if drive.fx:
		var fx := drive.fx
		check(fx.muted and not fx.boost_sample.playing and not fx.terrain.playing
			and not fx.skids[4].playing,"Keine verbleibenden Fahrgeräusche")
		for pair in fx.motors:
			check(pair.settings.y==0 and pair.settings.w==0,"Motoren in der Übersicht stumm")
	check(board.reveal(5)==320 and field.order==[2,1,3,5,0,4],"Vollständige Wertung")
	for view in [1,2,0]:
		race.input_key(KEY_TAB)
		check(race.result_camera==view and race.focus<0,"Ohne Fahrer nur drei Ansichten")
	race.input_key(KEY_QUOTELEFT)
	race.input_key(KEY_J)
	check(not race.table_hidden and race.result_camera==Race.FOLLOW,"Neustart setzt Zielansicht zurück")
	check(race.focus<0 and race.state==Race.GRID,"Neustart")
	race.mode = Race.CUP
	race.start()
	race.state = Race.RUNNING
	drive.car.freeze = false
	place(0,120)
	advance(120.1)
	listen(0)
	advance(121.98)
	check(drive.car.driving_forward,"Sieger fährt zwei Sekunden weiter")
	advance(122.01)
	check(not drive.car.driving_forward and race.time==120,"Sieger bremst bei fester Zielzeit")
	check(race.finish_view() and not race.show_finish() and not race.standings() and race.focus<0,
		"Nach dem Kranz bis zum Stillstand weiter das Ziel zeigen")
	drive.car.freeze = true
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
	listen(1)
	await snap("ueberholt")
	place(1,126)
	advance(126)
	check(race.focus==1 and drive.watched==1,"Kein Wechsel direkt an der Linie")
	listen(1)
	place(2,127)
	place(5,127)
	advance(127)
	check(race.focus==1 and board.reveal(5)==0,"Zwei Wagen im gleichen Schritt")
	advance(127.6)
	var fourth := race.field.effects[2].driver
	var fifth := race.field.effects[5].driver
	check(fourth.throttle==1 and not fourth.locked and fifth.throttle==0 and fifth.locked,
		"Gleichzeitige Zieleinfahrt mit getrennten Bremszeitpunkten")
	advance(127.98)
	check(race.focus==1,"Laufende Kamerazeit trotz weiterer Zieleinläufe")
	advance(128)
	check(race.focus==4 and drive.watched==4,"Nach zwei Sekunden zum nächsten fahrenden Wagen")
	listen(4)
	place(4,130)
	advance(130)
	check(race.focus==4 and race.cup_scored,"Punkte gleich bei Ankunft, Kamera bleibt")
	advance(132)
	check(race.focus<0 and race.cup_scored and race.points==[10,5,3,7,1,2],"Einmalige Punkte nach Reihenfolge")
	if drive.fx:
		check(drive.fx.muted,"Ruhe nach dem letzten Zieleinlauf")
	check(board.field==race.field and board.scores.is_empty(),"Zuerst die letzten Zielzeiten")
	check(board.field.order==[0,3,1,2,5,4],"Reihenfolge der sechs Zieleinfahrten")
	var times := [120,125,126,127,127,130]
	for row in times.size():
		check(board.reveal(row)==320 and board.result_time(board.field.order[row])==times[row],
			"Zielzeit auf Platz %d" % (row+1))
		var id := race.field.order[row]
		var delay: float = [2.0,1.6,1.2,0.8,0.4,0.0][row]
		check(not race.field.finish_brake(id,delay) and race.field.finish_brake(id,delay+1.0/120),
			"Bremsbeginn auf Platz %d" % (row+1))
	var second := Race.Field.new()
	second.duel_field = race.field
	check(not second.finish_brake(0,1.2) and second.finish_brake(0,1.21),
		"Zweite Ansicht nutzt Platz drei im gemeinsamen Feld")
	await snap("zeiten")
	race.input_key(KEY_TAB)
	race.input_key(KEY_ASCIICIRCUM)
	check(race.cup_page==Race.TIMES and race.fixed_camera()==1,"Tab vergibt keine Punkte")
	race.input_key(KEY_ENTER)
	drive._process(0)
	check(not race.table_hidden and race.fixed_camera()==2,"Punkteseite schaltet weiter")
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
	drive.set_physics_process(true)
	for track in Drive.Level.course_count():
		await run_out(track)
	drive.queue_free()
	await process_frame
	if not folder.is_empty():
		OS.delay_msec(300)
	print("Zielkameras | Fehler ",failures)
	quit(1 if failures else 0)
