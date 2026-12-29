extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Race = preload("../tracks/competition.gd")
var drive: Drive
var race: Race

func snap(name: String) -> void:
	drive._process(0)
	if not folder.is_empty():
		await process_frame
		await process_frame
		capture(name)

func place(order: Array, times: Array) -> void:
	# The raw course loader skips terrain shaders in headless mode. Bind
	# the real indexed panel data for these checks without a terrain mesh.
	if DisplayServer.get_name()=="headless" and not drive.level.native():
		drive.hud.panel.bind(race.track,ShaderMaterial.new())
	var field := race.field
	field.order.assign(order)
	for j in 6:
		field.finish_times[order[j]] = times[j]
		field.racers[order[j]].finished = j+1
	race.time = field.finish_times[0]
	race.finish()
	race.finish_age = 15
	check(race.cup_scored and race.cup_page==Race.TIMES,"Zuerst die Zielzeiten")

func enter(page: int) -> void:
	race.input_key(KEY_ENTER)
	check(race.cup_page==page,"Seite %d" % page)

func close_review(restart: bool) -> void:
	var before := race.retries
	race.input_key(KEY_ENTER)
	race.input_key(KEY_ENTER)
	race.input_key(KEY_DOWN)
	check(race.close_tick()==0 and race.quit_selected!=restart,"Nur eine bestätigte Auswahl")
	if restart:
		race.step(20.0/36)
		check(race.close_tick()==0,"Verzögerung vor Neubeginn")
	race.step(32.0/36)
	check(race.close_tick()==32 and race.state==Race.RESULTS,"Kreisblende")
	if before==3 and restart:
		await snap("blende")
	race.step(18.0/36)
	check(race.close_tick()==50 and race.retries==before,"Vollständig geschlossen")
	race.step(1.0/36)
	check(race.close_tick()==-1 and race.state==(Race.GRID if restart else Race.MENU),"Übergang beendet")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	drive = Drive.new()
	drive.race.save_path = "user://test-championship.cfg"
	root.add_child(drive)
	drive.set_physics_process(false)
	race = drive.race
	race.mode = Race.CUP
	race.slot = 0
	race.track = 0
	var routes := ["01234","320415","4351026","5046213"]
	if Drive.Level.course_count()==8:
		routes[2] += "7"
		routes[3] += "7"
	for i in 4:
		race.skill = i
		race.reset_series()
		check(race.cup_length()==routes[i].length(),"Länge je Klasse")
		for stage in race.cup_length():
			var course := int(routes[i][stage])
			race.start()
			check(race.cup_round==stage and race.track==course and drive.level.course_index==course,"Klasse %d, Etappe %d" % [i,stage])
			check(drive.level.reflected==(i==3),"Spiegelung")
			place([0,1,2,3,4,5],[90,91,92,93,94,95])
			enter(Race.HEAT)
			enter(Race.TOTAL)
			if stage+1<routes[i].length():
				enter(Race.TIMES)
	race.skill = 0
	race.reset_series()
	race.start()
	var board := drive.hud.panel.board
	# Canada, beginner. The bus finishes fourth, out of the qualifying places.
	place([3,2,1,0,5,4],[158.732,159.579,162.168,165.712,171.948,177.196])
	check(not race.qualified and race.points.max()==0,"Kein Übertrag ohne Qualifikation")
	check(race.heat==[3,5,7,10,1,2],"Punkte der Windows-Fahrt")
	await snap("zeiten")
	enter(Race.HEAT)
	await snap("wertung")
	check(board.reveal(5)==320 and board.scores[3]==10,"Alle Streckenpunkte sofort sichtbar")
	enter(Race.REVIEW)
	await snap("versuch")
	check(race.retry_menu() and race.show_table() and board.retries==3 and not board.quit_selected,"Drei Reifen, Nochmal aktiv")
	race.input_key(KEY_DOWN)
	await snap("beenden")
	check(board.quit_selected and race.retries==3,"Beenden aktiv ohne Verbrauch")
	race.input_key(KEY_UP)
	check(not race.quit_selected,"Zurück zu Nochmal")
	await close_review(true)
	check(race.track==0 and race.retries==2 and race.field.order==[0,1,2,3,4,5],"Erneute Fahrt")
	place([2,0,3,1,4,5],[90,91,92,93,94,95])
	enter(Race.HEAT)
	enter(Race.TOTAL)
	await snap("gesamt")
	check(race.totals==[2,0,3,1,4,5] and race.points==[7,3,10,5,2,1],"Erste Wertung")
	enter(Race.TIMES)
	var field := race.field
	check(race.track==1 and field.order==[5,4,1,3,0,2],"Umgekehrte Startreihenfolge")
	check(field.boxes==PackedInt32Array([4,2,5,3,1,0]),"Feste Fahrzeugnummern")
	for i in 6:
		var box := field.boxes[i]
		var side := -field.SIDE if box%2 else field.SIDE
		var distance := field.FIRST_ROW-field.ROW_SPACE*floorf(box/2.0)
		var target := field.grid_pose(drive.level,side,distance)
		var pos := field.cars[i].position if i else drive.car.position
		check((pos-target.origin).slide(Vector3.UP).length()<0.01,"Startposition %d" % i)
	place([0,2,3,1,4,5],[92,93,94,95,96,97])
	enter(Race.HEAT)
	enter(Race.TOTAL)
	check(race.points[0]==17 and race.points[2]==17 and race.totals[0]==0,"Gleichstand nach Fahrernummer")
	await snap("gleichstand")
	enter(Race.TIMES)
	for left in [2,1,0]:
		place([1,2,3,4,0,5],[94,95,96,97,98,99])
		enter(Race.HEAT)
		enter(Race.REVIEW)
		check(race.retries==left and race.points[0]==17,"Fehlversuch ohne neue Punkte")
		if left:
			await snap("versuch-%d" % left)
			check(board.retries==left,"Reifenanzeige")
		else:
			race.input_key(KEY_DOWN)
			race.step(8.0/36)
			await snap("aus-8")
			check(not race.quit_selected and board.retries==0 and board.game_over_y()==207,"Game Over im Anflug")
			race.step(1)
			await snap("aus")
			check(board.game_over_y()==309,"Game Over bleibt stehen")
		await close_review(left>0)
		if left:
			check(race.track==2 and race.field.boxes[0]==5,"Startplatz bleibt beim Wiederholen")
	check(race.state==Race.MENU,"Keine weiteren Versuche")
	race.input_key(KEY_ENTER)
	check(race.track==0 and race.retries==3 and race.points.max()==0,"Neue Serie")
	for i in 3:
		race.input_key(KEY_ESCAPE)
		await snap("pause-cup%d" % (3-i))
		check(not board.field and drive.hud.panel.waiting and not drive.hud.panel.show_points,"Pause vor dem ersten Startbild")
		race.input_key(KEY_DOWN)
		race.input_key(KEY_ENTER)
		check(race.confirming and race.pause_row==Race.RESTART and race.retries==3-i,"Neustart erst bestätigen")
		if not i:
			await snap("pause-restart")
			race.input_key(KEY_N)
			check(not race.confirming and race.retries==3 and race.pause_row==Race.RESTART,"Neustart abgebrochen")
			race.input_key(KEY_R)
		race.input_key(KEY_J)
		check(race.retries==2-i and race.state==Race.GRID,"Neustart kostet einen Versuch")
	race.input_key(KEY_ESCAPE)
	race.input_key(KEY_R)
	check(race.state==Race.PAUSED and not race.confirming,"Kein Neustart mehr")
	await snap("pause-cup0")
	race.input_key(KEY_DOWN)
	check(race.pause_row==Race.LEAVE,"Gesperrten Neustart überspringen")
	race.input_key(KEY_ENTER)
	await snap("pause-quit")
	race.input_key(KEY_ESCAPE)
	check(not race.confirming and race.state==Race.PAUSED,"Beenden abgebrochen")
	race.input_key(KEY_UP)
	check(race.pause_row==Race.RESUME,"Zurück zu Weiter")
	race.input_key(KEY_P)
	check(race.state==Race.GRID and drive.car.freeze,"Zurück zur Startaufstellung")
	race.reset_series()
	race.track = 0
	race.start()
	place([1,2,3,4,0,5],[94,95,96,97,98,99])
	enter(Race.HEAT)
	enter(Race.REVIEW)
	race.input_key(KEY_DOWN)
	await close_review(false)
	check(race.state==Race.MENU and race.retries==3,"Serie beenden ohne Neustart")
	# Monster finished third in the second recorded Canada race.
	race.reset_series()
	race.track = 0
	race.slot = 1
	race.start()
	place([1,2,0,5,4,3],[152.956,156.032,168.747,177.394,179.938,180.137])
	enter(Race.HEAT)
	await snap("monster")
	enter(Race.TOTAL)
	await snap("monster-gesamt")
	check(board.retries<0 and board.next_course and race.points==[5,10,7,1,2,3],"Gesamtstand nach Monster-Fahrt")
	enter(Race.TIMES)
	check(race.field.order==[3,4,5,0,2,1],"USA-Start wie in der Windows-Fahrt")
	# Original positions at the start signal. The route-based grid bends
	# slightly with the road, but must stay in the same 120-unit lane.
	var start := [Vector2(26189,28402),Vector2(26009,28399),Vector2(26008,28514),
		Vector2(26368,28525),Vector2(26369,28405),Vector2(26188,28522)]
	for i in 6:
		var p := drive.car.position if not i else race.field.cars[i].position
		var raw := Vector2(p.x,p.z)/0.045+Vector2(25600,25600)
		check(raw.distance_to(start[i])<60,"USA-Startfeld %d" % i)
	# End standings from the same controlled fixtures in the Windows build.
	var prior := [[40,28,20,12,8,4],[25,40,20,15,8,4],[18,40,28,12,8,6],[12,40,28,20,8,4]]
	for skill in 4:
		for rank in 4:
			race.skill = skill
			race.unlock = skill
			race.config.clear()
			race.reset_series()
			race.points.assign(prior[rank])
			race.cup_round = race.cup_length()-1
			race.start()
			place([0,1,2,3,4,5],[90,91,92,93,94,95])
			enter(Race.HEAT)
			enter(Race.TOTAL)
			drive._process(0)
			check(not board.next_course and race.unlock==skill,"Zuerst den Gesamtstand bestätigen")
			if not skill and not rank:
				await snap("serienende")
			enter(Race.REVIEW)
			var next := skill if rank else mini(3,skill+1)
			check(race.unlock==next and race.celebration() and race.show_table(),"Gesamtwertung")
			check(race.config.get_value("cup","mirror_complete",false)==(skill==3 and rank==0),"Spiegelklasse")
			race.step(12.0/36)
			drive._process(0)
			var page := board.ceremony
			check(page.skill==skill and page.place==rank+1 and page.points==prior[rank][0]+10,"Pokal und Punktzahl")
			check(is_equal_approx(page.growth(board.review_age),0.48),"Größe nach zwölf Schritten")
			check(page.trophy().has_area()==(rank<3),"Pokal nur auf dem Podium")
			if not skill and not rank:
				await snap("pokal-12")
			race.step(13.0/36)
			await snap("cup%d-%d" % [skill,rank])
			check(page.growth(board.review_age)==1.0,"Endgröße nach 25 Schritten")
			await close_review(false)
			check(race.state==Race.MENU and race.skill==next,"Serienende und Auswahl der Klasse")
			if not rank:
				var saved := ConfigFile.new()
				check(saved.load(race.save_path)==OK and saved.get_value("cup","selected")==next,"Auswahl gespeichert")
	if not folder.is_empty():
		race.skill = 2
		for j in race.cup_length():
			race.reset_series()
			race.cup_round = Race.CUP_TRACKS[race.skill].find(j)
			race.start()
			place([0,2,1,3,4,5],[90,91,92,93,94,95])
			enter(Race.HEAT)
			await snap("kamera-%d-a" % j)
			enter(Race.TOTAL)
			await snap("kamera-%d-b" % j)
			race.start()
			place([1,2,3,0,4,5],[90,91,92,93,94,95])
			enter(Race.HEAT)
			enter(Race.REVIEW)
			await snap("wiederholung-%d" % j)
	drive.queue_free()
	await process_frame
	if not folder.is_empty():
		OS.delay_msec(300)
	print("Meisterschaft | Fehler ",failures)
	quit(1 if failures else 0)
