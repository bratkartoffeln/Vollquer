extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Race = preload("../tracks/competition.gd")
const Line = preload("../tracks/racing_line.gd")
var drive: Drive
var race: Race

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func snap(title: String) -> void:
	await process_frame
	await process_frame
	capture(title)

func checkpoints(line: Line) -> void:
	var field := preload("../tracks/field.gd").new()
	field.line = line
	var width := (line.lengths.size()-1) >> 2
	field.track_player(line.lengths[2*width])
	field.track_player(line.lengths[3*width])
	field.track_player(line.length+1)
	check(field.progress[0]<2 and field.quarters==0,"Fehlendes zweites Viertel")
	for i in range(1,4):
		field.track_player(line.lengths[width*i])
		check(field.quarters==i,"Abschnittsviertel %d" % i)
	field.track_player(line.length+1)
	check(field.progress[0]>line.length and field.quarters==0,"Gewertete Überfahrt")

# The bounded search must agree with the full scan, including the first
# matching branch at a tie, negative distances and crossings of the line.
func projection(line: Line, point: Vector3, previous: float) -> void:
	var best := INF
	var progress := previous
	var mask := line.player_mask
	for road in line.roads:
		for i in range(1,road.points.size()):
			var a := road.points[i-1]
			var p := Geometry3D.get_closest_point_to_segment(point,a,road.points[i])
			var d := road.lengths[i-1]+a.distance_to(p)*road.scale+floorf(previous/line.length)*line.length
			d += roundf((previous-d)/line.length)*line.length
			var gap := absf(d-previous)
			var score := point.distance_squared_to(p)+gap*gap*.002
			if gap<=minf(line.length*.21,370) and score<best:
				best = score
				progress = d
				mask = road.bit
	check(line.project(point,previous)==progress and line.player_mask==mask,"Position und Streckenarm bei %f" % previous)

func projections(line: Line) -> void:
	for road in line.roads:
		projection(line,road.points[0],road.lengths[0]-.5)
		projection(line,road.points[-1],road.lengths[-1]+.5)
		for j in 8:
			var d := lerpf(road.lengths[0],road.lengths[-1],(j+.5)/8)
			var previous := d+line.length*(j%3-1)
			if j%2:
				previous -= minf(line.length*.21,370)
			projection(line,road.at(d)+Vector3(j-4,.5,2),previous)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() and not args[0].begins_with("--"):
		folder = args[0]
	drive = Drive.new()
	drive.race.save_path = "user://test-series.cfg"
	root.add_child(drive)
	race = drive.race
	check(race.unlock>=drive.fleet.unlocked_class and race.skill==clampi(int(race.config.get_value("cup","selected",drive.fleet.selected_class)),0,race.unlock),"Klasse aus Profil")
	race.config.clear()
	race.skill = 0
	race.unlock = 0
	check(race.available(),"Serienimport")
	if not race.available():
		quit(1)
		return
	for i in Drive.Level.course_count():
		drive.choose(i)
		projections(drive.free_line)
		var line := Line.new(drive.level.route)
		checkpoints(line)
		var distance := 0.0
		var forward := -drive.car.basis.z
		check(forward.dot(line.direction(0))>0.5,"Startausrichtung %d" % i)
		for j in 401:
			var d := line.length*j/400
			distance = line.project(line.at(d),distance)
		print(i," | Runde ",distance," / ",line.length)
		check(absf(distance-line.length)<1,"Ziellinie %d" % i)
		check(line.project(line.at(-10),0)<0,"Rückwärts")
		check(absf(line.project(line.at(line.length*0.5),0))<line.length/4,"Abkürzung")
		var at := drive.level.points[0]
		drive.choose(i,true)
		projections(drive.free_line)
		check(drive.level.points[0].is_equal_approx(at*Vector3(-1,1,1)),"Spiegel")
		await ticks(92)
		check(drive.car.contacts>=2,"Spiegel Startkontakt")
	drive.choose(0)
	race.input_key(KEY_ENTER)
	await snap("auswahl")
	check(race.state==Race.MENU,"Menü")
	race.input_key(KEY_ENTER)
	await ticks(32)
	check(race.field.line==drive.free_line,"Gemeinsame Rennlinie")
	await snap("start")
	check(race.field.order.size()==6 and race.field.profiles.size()==42,"Fahrer")
	await ticks(ceili(race.countdown*120)+12)
	pedals(1,0,0)
	await ticks(84)
	Input.action_press("boost")
	await ticks(48)
	Input.action_release("boost")
	await snap("rennen")
	check(race.time>0 and race.field.progress[0]>2 and race.field.progress[1]>2,"Start")
	var at := drive.car.position
	var speed := drive.car.linear_velocity
	var spin := drive.car.angular_velocity
	var frozen := race.time
	var clock := drive.level.clock
	var rank := drive.hud.panel.rank
	var sign_tile := drive.hud.panel.warning
	var kph := drive.hud.panel.speed
	var camera := drive.camera.transform
	race.input_key(KEY_ESCAPE)
	await ticks(24)
	check(race.time==frozen and drive.level.clock==clock and drive.car.position==at,"Pause")
	check(drive.hud.panel.rank==rank and rank>0 and drive.hud.panel.warning==sign_tile
		and drive.hud.panel.speed==kph and drive.camera.transform==camera,"Standbild")
	for row in 4:
		check(race.pause_row==row,"Pausenauswahl")
		await snap("pause-%d" % row)
		if row==3:
			race.input_key(KEY_LEFT)
			await snap("pause-random")
			check(race.random_cd,"Zufällig")
			race.input_key(KEY_RIGHT)
			check(not race.random_cd,"Normal")
		race.input_key(KEY_DOWN)
	check(race.pause_row==Race.RESUME,"Weiter nach letzter Zeile")
	race.input_key(KEY_ENTER)
	check(race.state==Race.RUNNING and drive.car.linear_velocity==speed and drive.car.angular_velocity==spin,"Fahrt fortgesetzt")
	await ticks(100)
	await snap("kurve")
	pedals(0,0,0)
	race.mode = Race.TRIAL
	race.laps = 1
	race.obstacles = false
	race.start()
	check(not drive.weather.enabled,"Hindernisse aus")
	await ticks(ceili(race.countdown*120)+10)
	await lap()
	check(race.state==Race.RESULTS and race.trial.best<INF and race.trial.count>10,"Geist gespeichert")
	race.start()
	await ticks(ceili(race.countdown*120)+10)
	check(race.ghost.visible,"Geist geladen")
	race.mode = Race.CUP
	race.track = 0
	race.reset_series()
	race.start()
	for i in 5:
		check(race.track==i and drive.weather.enabled,"Meisterschaft")
		race.countdown = 0
		await ticks(3)
		await lap()
		check(race.state==Race.RESULTS,"Etappenziel")
		check(not race.cup_scored and race.points[0]==10*i,"Punkte vor Abschluss")
		race.input_key(KEY_ENTER)
		check(race.cup_page==Race.HEAT and race.points[0]==10*(i+1),"Streckenergebnis")
		race.input_key(KEY_ENTER)
		check(race.cup_page==Race.TOTAL,"Gesamtergebnis")
		race.input_key(KEY_ENTER)
		if i<4:
			check(race.field.boxes[0]==5 and race.field.order.back()==0,"Sieger hinten")
	check(race.points[0]==50 and race.unlock==1 and race.cup_page==Race.REVIEW,"Einsteigerwertung")
	var before := drive.car.position
	var times := race.field.finish_times.duplicate()
	var order := race.field.order.duplicate()
	var final := race.time
	var scores := race.points.duplicate()
	drive.car.handling.engine_load = 0
	var launches := drive.car.systems.launches
	Input.action_press("boost")
	await ticks(600)
	Input.action_release("boost")
	check(drive.car.handling.engine_load>0 and drive.car.systems.launches==launches,"Motor läuft bei der Siegerehrung ohne manuellen Turbo")
	check(drive.car.position.distance_to(before)>10,"Automatische Fahrt bei der Siegerehrung")
	check(race.field.finish_times==times and race.time==final and race.field.order==order
		and race.points==scores,"Keine neue Wertung während der Siegerehrung")
	await snap("tabelle")
	race.mode = Race.PURSUIT
	race.start()
	race.countdown = 0
	await ticks(3)
	for j in 5:
		await lap()
		check(race.field.racers[0].laps==j+1,"Gewertete Verfolgerrunde %d" % (j+1))
		check(race.field.order.size()==6-j if j<4 else race.field.order.size()==1,"Anzahl vor Nachzüglern")
		# A fast player alone cannot remove a rival. Bring every driver
		# except the last active one across the same line.
		for i in range(1,5-j):
			race.field.racers[i].laps = j+1
		await ticks(3)
		check(race.field.order.size()==5-j,"Ein Ausscheiden pro Feldrunde")
	check(race.state==Race.RESULTS and race.field.order==[0],"Verfolger Sieg")
	race.start()
	race.countdown = 0
	await ticks(3)
	for i in range(1,6):
		race.field.progress[i] = race.field.line.length+12*i
		race.field.racers[i].laps = 1
	race.field.physics_ticks = 120
	await ticks(98)
	check(race.state==Race.RESULTS and race.field.eliminated and drive.car.systems.explosions==1,"Als Letzter ausgeschieden")
	check(drive.trails.explosions.clock>=25,"Explosion läuft bis zum Ergebnis")
	race.input_key(KEY_ESCAPE)
	race.input_key(KEY_ESCAPE)
	check(race.state==Race.FREE and not drive.car.freeze,"Freie Fahrt")
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("Rennen | Fehler ",failures)
	quit(1 if failures else 0)

func lap() -> void:
	# Follow every part of the imported line, bypassing input but exercising
	# the live clock, order, lap and elimination logic.
	var line := race.field.line
	drive.car.freeze = true
	for i in range(1,402):
		if race.state!=Race.RUNNING:
			break
		var distance := line.length*i/400.0
		var pose := line.pose(distance,0)
		drive.car.position = pose.origin+Vector3.UP*drive.car.height
		# A frozen body has no tyre update. Sample the same SRF corners
		# the moving car would use, including the last and first sections.
		drive.car.flight.measure(pose.origin+Vector3.UP*0.105,pose.basis.get_euler().y,1.0,true)
		drive.air = 0
		drive.car.systems.shield_until = drive.car.systems.tick+150
		await physics_frame
