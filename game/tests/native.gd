extends "res://tests/course.gd"
const Main = preload("../classic/main.gd")
const Race = preload("../tracks/competition.gd")
const World = preload("../world/erfurt.gd")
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
	var hotkey := InputEventKey.new()
	hotkey.pressed = true
	hotkey.keycode = KEY_F
	pair._unhandled_input(hotkey)
	check(not pair.fps.visible and pair.players[1].preferences.keys[10]==KEY_F,"F bleibt im Duell Gas")
	hotkey.keycode = KEY_F10
	pair._unhandled_input(hotkey)
	check(pair.fps.is_visible_in_tree() and pair.fps.get_parent()==pair.overlay,"Gemeinsame FPS-Anzeige")
	pair._unhandled_input(hotkey)
	for i in 2:
		var player := pair.players[i]
		check(player.race.field.route_random==pair.field.route_random,"Gemeinsame Wegwahl in Ansicht %d" % i)
		check(player.trails.explosions.collision_random==pair.field.collision_random
			and player.race.field.collision_random==pair.field.collision_random,"Gemeinsame Kollisionsfolge in Ansicht %d" % i)
		check(player.hud.panel.split and player.hud.panel.is_visible_in_tree(),"Instrumente in Ansicht %d" % i)
		check(player.car.handling.field_size==6 and player.car.handling.human_count==2,"Fahrtabelle für zwei Spieler")
	# Steering is on the ray parent, not the rim itself.
	for i in 2:
		var wheel := pair.players[i].car.wheels[0]
		wheel.rotation.y = -0.3 if i else 0.2
		pair._sync()
		check(pair.others[1-i].get_child(1).basis.is_equal_approx(wheel.basis),"Lenkeinschlag in Gegenansicht %d" % i)
		wheel.rotation.y = 0
	pair._sync()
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
	# The pool may also contain fragments from contacts between rivals.
	check(burst.pieces.filter(func(p): return p.burning).size()==15
		and pair.players[1].trails.other.explosions==burst,"Dieselben brennenden Splitter in beiden Ansichten")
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
	cross_line(pair,1)
	for i in 3:
		await physics_frame
	check(pair.winner<0 and pair.players[1].race.state==Race.RESULTS and first.race.state==Race.RUNNING,
		"Spieler eins fährt nach dem zweiten Fahrer weiter")
	pair._unhandled_input(pause)
	var age_before := pair.players[1].race.finish_age
	for i in 12:
		await physics_frame
	check(pair.players[1].race.finish_age==age_before,"Zieluhr in Pause")
	pair._unhandled_input(pause)
	cross_line(pair,0)
	for i in 3:
		await physics_frame
	check(pair.winner==1 and not pair.results.visible,"Duellsieg vor der gemeinsamen Tafel")
	if first.fx:
		await process_frame
		await process_frame
		for player in pair.players:
			var own := player.fx.motors[0]
			check(player.race.rolling() and not player.fx.muted and own.settings.y+own.settings.w>0,
				"Beide Motoren während der eigenen Zieleinfahrt")
	# Check the order when the camera selects a driver. A later overtake
	# must not pull the camera off that driver before the finish.
	var selected := -1
	var switched_early := false
	for tick in 425:
		await physics_frame
		if first.race.rolling() or pair.players[1].race.rolling():
			switched_early = switched_early or pair.results.visible or first.race.focus>=2
		if selected<0 and first.race.focus>=2:
			selected = first.race.focus
			check(selected==first.race.next_racer(),"Kamera wählt den nächsten Gegner")
	check(not switched_early and pair.results.visible and pair.views[0].size==Vector2i(1280,720)
		and not pair.views[1].get_parent().visible,"Gemeinsame Zielkamera erst nach beiden Stopps")
	var watched := first.race.focus
	check(watched>=2 and watched==selected,"Kamera folgt nachkommendem Gegner")
	duel_key(pair,KEY_ASCIICIRCUM)
	duel_key(pair,KEY_TAB)
	check(pair.results.visible and first.race.table_hidden and first.race.focus<0,"Duell ohne Ergebnistafel")
	for i in 3:
		duel_key(pair,KEY_TAB)
	duel_key(pair,KEY_ASCIICIRCUM)
	check(first.race.focus==watched and not first.race.table_hidden,"Duell zurück zur Verfolgung")
	if watched>=2:
		if first.fx:
			await process_frame
			await process_frame
			var motor := first.fx.motors[watched]
			# A wreck is silent until the car returns to the road.
			if pair.field.effects[watched].returning:
				check(motor.settings.y+motor.settings.w==0,"Kein Motor während der Rücksetzung")
				for tick in 480:
					if not pair.field.effects[watched].returning:
						break
					await physics_frame
				await process_frame
				await process_frame
			check(not first.fx.muted and first.fx.focus==watched and motor.channels[0].playing
				and motor.settings.y+motor.settings.w>0,"Gemeinsame Kamera mit laufendem Motor")
			check(pair.players[1].fx.muted,"Zweite Ansicht bleibt stumm")
		cross_line(pair,watched)
		await split_ticks(228)
		check(first.race.focus==watched,"Gemeinsame Kamera noch nach 1,9 Sekunden")
		await split_ticks(17)
		check(first.race.focus!=watched and first.race.focus>=2,"Nächster Fahrer")
	for id in range(2,6):
		if pair.field.finish_times[id]<0:
			cross_line(pair,id)
	await split_ticks(245)
	check(first.race.focus<0,"Übersicht nach dem letzten Fahrer")
	pair.queue_free()
	await process_frame

func cross_line(pair: Duel, id: int) -> void:
	var field := pair.field
	var racer := field.racers[id]
	racer.quarters = 3
	racer.last_probe = racer.count-1
	if pair.mode!=Race.PURSUIT:
		racer.laps = field.lap_limit-1
		if id<2:
			pair.players[id].race.field.completed = racer.laps
	field._observe(id,PackedInt32Array([racer.count-1,racer.count-1,0,0]),true,pair.mode==Race.PURSUIT)
	field._rank(pair.mode==Race.PURSUIT)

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
		for tick in 4:
			if prop.shared_prop.prop_tick:
				break
			await physics_frame
		var at := prop.position
		car.transform = Transform3D(Basis.IDENTITY,at+Vector3(0,car.height,1.25-car.flight.hull.position.z))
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

func duel_key(pair: Duel, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	pair._unhandled_input(event)

func duel_button(pair: Duel, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	pair._unhandled_input(event)

func split_ticks(count: int) -> void:
	for tick in count:
		await physics_frame

func split_modes() -> bool:
	for mode in [Race.TRIAL,Race.PURSUIT,Race.CUP]:
		change_scene_to_file("res://classic/main.tscn")
		await scene_changed
		game = current_scene as Main
		var menu := game.front
		game.race.laps = 1
		game.race.track = 1
		game.race.skill = 2
		keypress(KEY_DOWN)
		keypress(KEY_ENTER)
		keypress(KEY_ENTER)
		for j in Main.Menu.ORDER.find(mode):
			keypress(KEY_DOWN)
		keypress(KEY_ENTER)
		keypress(KEY_ENTER)
		keypress(KEY_ENTER)
		if mode!=Race.CUP:
			check(menu.page==Main.Menu.COURSES,"Kurswahl nach dem zweiten Fahrer")
			keypress(KEY_UP)
			keypress(KEY_ENTER)
		await scene_changed
		var pair := current_scene as Duel
		if not pair or pair.players.size()!=2:
			return false
		check(pair.mode==mode and pair.players[0].race.track==(4 if mode==Race.CUP else 0),"Menü startet "+Race.MODES[mode])
		var field := pair.field
		for i in 2:
			var race := pair.players[i].race
			race.save_path = "user://split-test.cfg"
			race.countdown = 0
			check(race.skill==2 and race.mode==mode and race.laps==1,"Gleiche Renneinstellungen")
			pair.players[i].preferences.values["gas"+str(i)] = 1
		check(pair.players[0].car.position.distance_to(pair.players[1].car.position)>5,"Nebeneinander am Start")
		await split_ticks(150)
		await shot("duell-"+str(mode))
		if mode==Race.TRIAL:
			check(field.models.size()==2 and pair.rivals.is_empty(),"Zeitrennen mit zwei Wagen")
			for player in pair.players:
				check(player.car.handling.field_size==2 and player.car.handling.place_bonus==0 and not player.race.ghost,"Zeitrennen ohne Aufholhilfe und Einzelgeist")
			cross_line(pair,0)
			await split_ticks(420)
			check(pair.players[0].race.state==Race.RESULTS and pair.players[1].race.state==Race.RUNNING and pair.winner<0,"Spieler zwei kann das Zeitrennen beenden")
			check(field.race_clock>4,"Die gemeinsame Zeit läuft weiter")
			cross_line(pair,1)
			await split_ticks(670)
			check(pair.winner==0 and pair.results.visible and field.finish_times[1]>field.finish_times[0],"Beide Zielzeiten")
			await shot("duell-zeit")
			duel_key(pair,KEY_J)
			check(pair.field.models.size()==2 and pair.players[0].race.state==Race.GRID,"Wiederholen")
		elif mode==Race.PURSUIT:
			for i in 2:
				var panel := pair.players[i].hud.panel
				check(panel.pursuit.field==field and panel.pursuit.seat==i+1,"Gemeinsamer Wegstreifen")
			for id in [0,2,3,4,5]:
				cross_line(pair,id)
			await split_ticks(5)
			check(field.dropped==[1] and not pair.players[1].car.visible and pair.players[0].car.visible,"Spieler zwei scheidet zuerst aus")
			check(pair.players[1].car.systems.explosions==1 and pair.winner<0,"Verfolgung läuft weiter")
			await shot("duell-aus")
			for lap in 4:
				for id in range(0,5-lap):
					if id!=1:
						cross_line(pair,id)
				await split_ticks(3)
			check(field.order==[0] and field.dropped==[1,5,4,3,2] and pair.winner==0,"Letzter aktiver Wagen gewinnt")
			await split_ticks(415)
			await shot("duell-verfolgung")
			check(pair.results.visible,"Verfolgertabelle")
			duel_key(pair,KEY_J)
			for player in pair.players:
				player.race.countdown = 0
			await split_ticks(10)
			for id in [1,2,3,4,5]:
				cross_line(pair,id)
			await split_ticks(6)
			check(pair.field.dropped==[0] and pair.players[1].race.state==Race.RUNNING,"Spieler zwei bleibt im Rennen")
			for id in [2,3,4,5]:
				cross_line(pair,id)
			await split_ticks(8)
			check(pair.field.dropped==[0,1] and pair.winner==1,"Beide Spieler ausgeschieden")
		else:
			var menu_race := pair.players[0].race
			var stamp := field.race_clock
			duel_button(pair,JOY_BUTTON_START)
			await shot("duell-pause")
			check(pair.pause_layer.visible and pair.board.has_pause() and not pair.results.visible,"Gemeinsames Pausenmenü")
			duel_button(pair,JOY_BUTTON_DPAD_DOWN)
			duel_button(pair,JOY_BUTTON_A)
			await shot("duell-neustart")
			check(menu_race.confirming and menu_race.pause_row==Race.RESTART,"Neustart bestätigen")
			duel_button(pair,JOY_BUTTON_B)
			check(pair.paused and not menu_race.confirming and pair.retries==3,"Abbruch ohne Verbrauch")
			duel_key(pair,KEY_UP)
			duel_button(pair,JOY_BUTTON_DPAD_UP)
			duel_button(pair,JOY_BUTTON_DPAD_LEFT)
			check(pair.random_cd and menu_race.pause_row==Race.CD,"CD-Auswahl")
			check(field.race_clock==stamp and pair.field==field,"Rennzeit und Gegner pausiert")
			for player in pair.players:
				check(player.race.state==Race.PAUSED and player.car.transform==player.race.held_pose,"Beide Wagen angehalten")
			duel_key(pair,KEY_P)
			check(not pair.paused and not pair.pause_layer.visible,"Weiter mit P")
			for id in [2,3,1,4,0,5]:
				cross_line(pair,id)
				await split_ticks(3)
			await split_ticks(415)
			check(pair.results.visible and pair.winner==1 and field.order==[2,3,1,4,0,5],"Meisterschaft mit Spieler zwei auf Platz drei")
			duel_key(pair,KEY_ENTER)
			check(pair.page==Race.HEAT and pair.players[0].race.qualified and pair.board.scores==[2,5,10,7,3,1],"Qualifikation durch Spieler zwei")
			await shot("duell-punkte")
			duel_key(pair,KEY_ENTER)
			check(pair.page==Race.TOTAL and pair.board.next_course,"Gesamtstand")
			duel_key(pair,KEY_ENTER)
			await split_ticks(4)
			check(pair.boxes==PackedInt32Array([1,3,5,4,2,0]) and pair.field.order==[5,0,4,1,3,2],"Umgekehrte Startreihenfolge")
			check(pair.players[0].race.track==3 and pair.players[1].race.field.progress[0]==pair.field.progress[1],"Zweiter Kurs und Startreihe")
			await shot("duell-zweiter-kurs")
			for player in pair.players:
				player.race.countdown = 0
			await split_ticks(6)
			for id in [2,3,4,5,1,0]:
				cross_line(pair,id)
				await split_ticks(3)
			await split_ticks(415)
			duel_key(pair,KEY_ENTER)
			duel_key(pair,KEY_ENTER)
			check(pair.page==Race.REVIEW and pair.board.retries==3,"Beide Fahrer außerhalb der ersten drei")
			await shot("duell-wiederholen")
			duel_key(pair,KEY_ENTER)
			check(pair.retries==2 and pair.points==[2,5,10,7,3,1] and pair.field.order==[5,0,4,1,3,2],"Wiederholung erhält Punkte und Startplätze")
			for left in [1,0]:
				duel_key(pair,KEY_P)
				duel_key(pair,KEY_R)
				check(pair.retries==left+1 and pair.players[0].race.confirming,"Rückfrage ohne Verbrauch")
				duel_button(pair,JOY_BUTTON_A)
				await split_ticks(4)
				check(pair.retries==left and pair.cup_round==1 and not pair.paused,"Ein gemeinsamer Versuch")
				for player in pair.players:
					check(player.race.random_cd and player.race.track==3 and player.race.state==Race.GRID,"Neustart auf derselben Strecke")
			duel_key(pair,KEY_ESCAPE)
			duel_key(pair,KEY_R)
			duel_key(pair,KEY_DOWN)
			check(pair.players[0].race.pause_row==Race.LEAVE and not pair.players[0].race.confirming,"Gesperrten Neustart überspringen")
			await shot("duell-keine-reifen")
			duel_key(pair,KEY_ESCAPE)
		duel_key(pair,KEY_ESCAPE)
		duel_key(pair,KEY_8)
		check(pair.paused and pair.players[0].race.confirming,"Beenden bestätigen")
		duel_key(pair,KEY_J)
		await scene_changed
		check(current_scene is Main,"Zurück ins Hauptmenü")
	unload_current_scene()
	await process_frame
	return true

func split_final() -> void:
	set_meta("duel",[0,0,4,1,false,2,Race.CUP])
	change_scene_to_file("res://classic/duel.tscn")
	await scene_changed
	var pair := current_scene as Duel
	pair.cup_round = Race.CUP_TRACKS[2].size()-1
	pair.points = [22,32,28,30,18,8]
	pair._start_round()
	var first := pair.players[0]
	var saved := first.race.config.encode_to_text()
	for player in pair.players:
		player.race.countdown = 0
	await split_ticks(12)
	for id in 6:
		cross_line(pair,id)
		await split_ticks(3)
	for player in pair.players:
		player.car.freeze = true
		player.race.finish_age = Race.FINISH_SECONDS
	await split_ticks(4)
	duel_key(pair,KEY_ENTER)
	duel_key(pair,KEY_ENTER)
	check(pair.page==Race.TOTAL and not pair.board.next_course,"Letzter Gesamtstand")
	duel_button(pair,JOY_BUTTON_A)
	var board := pair.board
	check(pair.page==Race.DUEL_FINAL and board.duel_final!=null,"Eigene Abschlusstafel für zwei Spieler")
	if not board.duel_final:
		return
	await shot("duell-finale")
	check(board.scores==[32,39,33,33,20,9] and board.ranking==[1,2,3,0,4,5],"Zweiter Spieler gewinnt die Serie")
	var image := board.duel_final.get_image()
	var atlas := board.ceremony.data.results
	for row in 2:
		var rank := 0 if row==0 else 3
		var actual := image.get_region(Rect2i(70,210+180*row,29,24))
		check(actual.get_data()==atlas.get_region(Rect2i(227,80+rank*24,29,24)).get_data(),
			"Platzierung im gesamten Feld")
		var trophy := image.get_region(Rect2i(6,144+188*row,63,135))
		if row==0:
			check(trophy.get_data()==board.ceremony.data.ceremony.get_region(Rect2i(0,198,63,135)).get_data(),
				"Goldpokal der Profiklasse")
		else:
			check(trophy.get_data().count(0)==63*135,"Kein Pokal auf Platz vier")
	check(not first.race.celebration() and first.race.config.encode_to_text()==saved,
		"Keine Einzelspieler-Ehrenrunde oder Freischaltung")
	duel_key(pair,KEY_ENTER)
	await scene_changed
	check(current_scene is Main,"Zurück ins Hauptmenü nach der Ehrung")
	unload_current_scene()
	await process_frame

func direct_start() -> void:
	for path in ["res://levels/austria.tscn","res://levels/germany.tscn","res://cars/Coop.tscn"]:
		change_scene_to_file(path)
		for j in 6:
			await process_frame
		var active := current_scene as Main
		var valid := active!=null and not active.front.visible
		check(valid and (Main.Level.path(active.index)==path if path.contains("levels") else active.model==3),"F6 "+path)
	unload_current_scene()
	await process_frame

# Optional complete lap. Only throttle and steering change after the start.
class SplitPilot extends "res://classic/preferences.gd":
	var steer := 0.0

	func control(frame, _car, _single: bool) -> bool:
		frame.gas = 1.0
		frame.brake = 0.0
		frame.steer = steer
		return false

	func throttle(_single: bool, _brake: float) -> float:
		return 1.0

func split_lap() -> void:
	set_meta("duel",[0,0,4,1,false,2,Race.TRIAL])
	change_scene_to_file("res://classic/duel.tscn")
	await scene_changed
	var pair := current_scene as Duel
	var line := pair.field.line
	var seen := [0,0]
	for player in pair.players:
		player.preferences = SplitPilot.new()
		player.preferences.setup(player.race,player.seat)
	for tick in 13500:
		await physics_frame
		if pair.results.visible:
			break
		for i in 2:
			var player := pair.players[i]
			if player.race.state!=Race.RUNNING:
				continue
			seen[i] |= 1<<pair.field.racers[i].quarters
			if tick%4==0:
				var car := player.car
				var speed := car.linear_velocity.slide(Vector3.UP).length()
				var ahead := pair.field.progress[i]+clampf(speed*0.48,8,24)
				var target := (line.at(ahead)-car.position).slide(Vector3.UP)
				var error := (-car.basis.z.slide(Vector3.UP)).signed_angle_to(target,Vector3.UP)
				var pilot := player.preferences as SplitPilot
				pilot.steer = clampf(-error*3.1+car.angular_velocity.y*0.17,-1,1)
		if tick in [460,825,1100,6600]:
			capture("kanada-"+str(tick))
	for i in 2:
		var player := pair.players[i]
		var race := player.race
		print("Spieler ",i+1," | Zeit ",race.time," | Runden ",race.field.completed," | Explosionen ",player.car.systems.explosions)
		check(race.field.completed==1 and seen[i]==15 and race.state==Race.RESULTS and race.time==pair.field.finish_times[i],"Ziel mit allen Vierteln")
	check(pair.results.visible,"Gemeinsame Tafel")
	await split_ticks(270)
	await shot("kanada-ziel")
	unload_current_scene()
	await process_frame

func intro_playback() -> void:
	change_scene_to_file("res://classic/main.tscn")
	await scene_changed
	game = current_scene as Main
	var menu := game.front
	check((menu.intro!=null)==(game.play_intro and game.variants.intro),"Gespeicherte Wahl beim ersten Start")
	if not menu.intro:
		keypress(KEY_I)
		check(menu.intro!=null,"Vorspann trotz Direktstart manuell verfügbar")
	if menu.intro:
		check(menu.intro.frames.size()==362 and menu.boxes.is_empty(),"Sechs CDP-Teile ohne Menüeingabe")
		check(menu.intro_voice.bus==&"SFX" and absf(menu.intro_voice.stream.get_length()-22.988)<0.01,"Originalton")
		if game.music and game.music.current!=0:
			check(game.music.stream_paused,"CD während Vorspann pausiert")
		menu.set_process(false)
		menu.advance_intro(3)
		check(menu.intro_image!=null and menu.intro_frame in range(32,36),"Bild nach drei Sekunden")
		if DisplayServer.get_name()!="headless":
			check(menu.intro_voice.playing,"Ton läuft zum Film")
		keypress(KEY_ENTER)
		check(not menu.intro and not menu.intro_voice.playing and menu.page==Main.Menu.HOME,"Enter überspringt nur den Vorspann")
		if game.music and game.music.current!=0:
			check(not game.music.stream_paused,"CD wird fortgesetzt")
		keypress(KEY_I)
		joy(JOY_BUTTON_A)
		check(not menu.intro and menu.page==Main.Menu.HOME,"Controller überspringt")
		keypress(KEY_I)
		click(Vector2(400,270))
		check(not menu.intro and menu.page==Main.Menu.HOME,"Klick überspringt")
		keypress(KEY_I)
		menu.advance_intro(0.7)
		check(menu.intro!=null and menu.intro_frame==-1,"Vorlauf")
		menu.advance_intro(10.2)
		check(menu.intro_frame==151,"Wechsel zum zweiten Teil")
		menu.advance_intro(10)
		check(menu.intro_frame==302,"Wechsel zum dritten Teil")
		menu.advance_intro(5.6)
		check(not menu.intro and not menu.intro_voice.playing,"Automatisches Ende")

func world_selection() -> void:
	var prefs := game.preferences
	var hd := game.front.hd
	var eigen := game.variants.active=="eigen"
	keypress(KEY_ENTER)
	keypress(KEY_UP)
	keypress(KEY_UP)
	keypress(KEY_ENTER)
	check(game.front.page==Main.Menu.CARS and game.front.world_mode,"Wagenwahl vor Erfurt")
	joy(JOY_BUTTON_DPAD_RIGHT)
	var model := game.front.preview.selected
	joy(JOY_BUTTON_A)
	if current_scene:
		check(false,"Direkter Start ohne Streckenwahl")
		return
	await scene_changed
	var world := current_scene as World
	if not world:
		check(false,"Erfurt gestartet")
		return
	var deadline := Time.get_ticks_msec()+15000
	while world.loading.visible and Time.get_ticks_msec()<deadline:
		await process_frame
	check(not world.loading.visible and world.car and world.vehicle.model==model and model==6,
			"Gewähltes Fahrzeug statt Menüplatz in Erfurt")
	check(world.instruments and world.instruments.panel.hd==hd and world.preferences==prefs
			and (world.vehicle.fleet.lighting!=null)==eigen,"Darstellung und Steuerung übernommen")
	check(world.car.handling and world.car.handling.slot==model and world.car.systems.classic_turbo
			and world.fx.bank and world.fx.motors.size()==1,"Erfurt mit Antrieb und Klang des gewählten Wagens")
	var trails := world.driving.effects.trails
	check((trails.volume!=null)==eigen and (world.vehicle.rear_lights!=null)==eigen
			and trails.show_marks==bool(prefs.values.marks) and trails.show_smoke==bool(prefs.values.smoke),
			"Erfurt übernimmt Effekte und Grafikoptionen")
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.pressed = true
	root.push_input(event,true)
	if current_scene:
		check(false,"Esc beendet die Erfurt-Fahrt")
		return
	await scene_changed
	game = current_scene as Main
	check(game.front.page==Main.Menu.MODES and game.front.row==Main.Menu.WORLD_ROW
			and not game.front.intro,"Rückkehr zur Erfurt-Karte im Einzelspielermenü")
	keypress(KEY_ENTER)
	check(game.front.preview.selected==model,"Wagen bei Rückkehr behalten")
	for key in ["world_return","world_car","world_eigen","world_hd","world_preferences"]:
		check(not has_meta(key),"Entfernte Auswahl "+key)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() and not args[0].begins_with("--"):
		folder = args[0]
	if args.has("--split-lap"):
		await split_lap()
		print("Splitscreen-Fahrversuch | Fehler ",failures)
		quit(1 if failures else 0)
		return
	await intro_playback()
	await world_selection()
	unload_current_scene()
	await process_frame
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = "user://native-test.cfg"
	root.add_child(game)
	if not game.fleet.rules or not game.imported:
		printerr("Konvertierung fehlt")
		quit(1)
		return
	check(game.fleet.meshes.size()==55 and game.fleet.sounds.size()==22,"Modelle und Sounds")
	for sound in game.fleet.sounds:
		check(sound!=null and sound.get_length()>0,"Motor")
	check(game.front.visible and not game.front.intro,"Menü ohne erneuten Vorspann")
	check(not game.level and not game.car and not game.fx,"Hauptmenü ohne Streckenaufbau")
	await shot("hauptmenue")
	var menu := game.front
	check(menu.movie!=null and menu.film.frames.size()==1124,"Menüfilm")
	check(menu.images.front.get_height()==(menu.SOLO_PAGE+5)*200,"Alle fünf Einzelspieleransichten importiert")
	var start := menu.frame
	for i in 8:
		await process_frame
	check(menu.frame!=start,"Kamerafahrt im Menü")
	click(Vector2(640,671))
	check(menu.page==Main.Menu.HOME and menu.boxes.size()==5,"Kein Zusatzknopf im Hauptmenü")
	click(menu.boxes[0].get_center())
	await shot("einzelspieler")
	check(menu.count()==6 and menu.boxes.size()==6 and menu.SCREEN.encloses(menu.boxes[-1]),"Sechs Einzelspielermodi")
	joy(JOY_BUTTON_DPAD_UP)
	await shot("freie-fahrt")
	check(menu.row==Main.Menu.FREE_ROW,"Freie Fahrt per Steuerkreuz nach oben")
	click(menu.boxes[Main.Menu.FREE_ROW].get_center())
	check(menu.page==Main.Menu.CARS and menu.free_mode,"Freie Fahrt per Mausklick")
	keypress(KEY_ESCAPE)
	check(menu.page==Main.Menu.MODES and menu.row==Main.Menu.FREE_ROW,"Zurück zur freien Fahrt")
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
	check(menu.page==Main.Menu.MODES and menu.duel and menu.row==0 and menu.count()==4,"Split-Screen-Moduswahl")
	await shot("duell-modi")
	for mode in [Race.CUP,Race.SINGLE,Race.TRIAL,Race.PURSUIT]:
		joy(JOY_BUTTON_A)
		check(menu.page==Main.Menu.CARS and menu.duel and game.race.mode==mode,"Split-Screen-Modus")
		joy(JOY_BUTTON_A)
		check(menu.player==1,"Zweiter Fahrer")
		joy(JOY_BUTTON_B)
		joy(JOY_BUTTON_B)
		joy(JOY_BUTTON_DPAD_DOWN)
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
	check(menu.row==Main.Menu.WORLD_ROW and ResourceLoader.exists("res://world/erfurt.tscn"),"Erfurt folgt auf die vier Rennen")
	await shot("world-erfurt")
	keypress(KEY_DOWN)
	check(menu.row==Main.Menu.FREE_ROW,"Freie Fahrt folgt auf Erfurt")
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
	check(not game.hud.fps.visible,"Bildrate anfangs aus")
	keypress(KEY_F)
	check(game.hud.fps.is_visible_in_tree() and game.hud.fps.rate==int(Engine.get_frames_per_second()),"Aktuelle Bildrate im Rennen")
	var repeat := InputEventKey.new()
	repeat.physical_keycode = KEY_F
	repeat.pressed = true
	repeat.echo = true
	game._unhandled_input(repeat)
	repeat.echo = false
	repeat.pressed = false
	game._unhandled_input(repeat)
	check(game.hud.fps.visible,"Halten und Loslassen schalten nicht erneut")
	keypress(KEY_F)
	check(not game.hud.fps.visible and game.race.state==Race.RUNNING,"Bildrate wieder aus")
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
	check(not game.level and not game.car and not game.race.field and not game.fx,"Rennen und Ton beendet")
	keypress(KEY_ESCAPE)
	check(menu.page==Main.Menu.MODES and menu.row==1,"Zurück zum Einzelrennen")
	keypress(KEY_F)
	keypress(KEY_ENTER)
	keypress(KEY_ENTER)
	check(game.race.state==Race.FREE and not game.front.visible,"Freie Fahrt")
	check(not game.hud.fps.visible,"F im Modusmenü öffnet nur die freie Fahrt")
	keypress(KEY_F)
	check(game.hud.fps.visible,"Bildrate in der freien Fahrt")
	keypress(KEY_F)
	check(Main.Level.course_count()==8,"Alle acht regulären Strecken vorhanden")
	for i in Main.Level.course_count():
		check(game.choose(i),"Strecke")
		check(game.level.shade!=null and game.hud.panel.paint!=null,"Farbtabellen und Instrumentenglas %d" % i)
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
	if args.has("--installation"):
		game.queue_free()
		await process_frame
		print("Installation | Fehler ",failures)
		quit(1 if failures else 0)
		return
	await retry_controls()
	game.queue_free()
	await process_frame
	await duel()
	await split_race()
	check(await split_modes(),"Alle Split-Screen-Modi vollständig geprüft")
	await split_final()
	await direct_start()
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("Godot Klassik | Fehler ",failures)
	quit(1 if failures else 0)
