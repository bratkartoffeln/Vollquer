extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Race = preload("../tracks/competition.gd")
var drive: Drive
var race: Race

func snap(name: String) -> void:
	drive._process(0)
	if folder:
		await process_frame
		await process_frame
		capture(name)

func step(count: int) -> void:
	for i in count:
		drive._physics_process(1.0/120)
	drive._process(0)

func start() -> void:
	race.mode = Race.PURSUIT
	race.track = 0
	race.slot = 0
	race.skill = 2
	race.start()
	race.countdown = 0
	step(2)
	race.field.physics_ticks = 120

func cross(i: int) -> void:
	var field := race.field
	var racer := field.racers[i]
	racer.quarters = 3
	racer.last_probe = racer.count-1
	field._observe(i,PackedInt32Array([racer.count-1,racer.count-1,0,0]),true,true)

# Optional integration run. No position or lap edits after green.
func observe() -> void:
	seed(2601)
	race.mode = Race.PURSUIT
	race.track = 0
	race.slot = 0
	race.skill = 2
	race.start()
	race.countdown = 0
	drive.set_physics_process(true)
	var field := race.field
	var previous := 6
	var leader_time := -1.0
	for tick in 120*450:
		await physics_frame
		if leader_time<0 and field.racers[field.order.front()].laps>0:
			leader_time = field.race_clock
		if field.order.size()!=previous:
			print("Zeit ",field.race_clock," | übrig ",field.order," | ausgeschieden ",field.dropped)
			if previous==6:
				check(field.eliminated and field.race_clock>leader_time,"Erste Überfahrt vor dem Ausscheiden")
			previous = field.order.size()
			if previous==1:
				break
	print("Erster Durchgang ",leader_time," | Rest ",field.order)
	check(field.order.size()==1 and field.dropped.size()==5,"KI beendet die Verfolgung")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	drive = Drive.new()
	drive.race.save_path = "user://pursuit-test.cfg"
	root.add_child(drive)
	drive.set_physics_process(false)
	race = drive.race
	if args.has("--live"):
		await observe()
		drive.queue_free()
		await process_frame
		quit(1 if failures else 0)
		return
	start()
	var field := race.field
	var panel := drive.hud.panel
	check(panel.pursuit.texture!=null,"Import der Verfolgergrafik")
	# Canada, Windows class 2, stationary player. The last two opponents
	# arrived between the same two samples of the original program.
	for pair in [[5,1781.748],[3,1850.724],[4,1912.680]]:
		race.time = (pair[1]-200)/36
		field.race_clock = race.time
		cross(pair[0])
		step(1)
		check(field.order.size()==6 and not field.eliminated,"Noch mehrere Wagen hinter der Spitze")
	# Two rivals approach the line, three are on the next lap.
	var sections := [1,166,172,3,7,13]
	for i in 6:
		field.racers[i].section = sections[i]
		field.racers[i].quarters = 3 if i in [1,2] else 0
	field.racers[0].age = 0
	field._rank(true)
	check(field.last_driver==0 and field.pursuit_place(0)==6,"Letzter mit Überholchance")
	await snap("verfolger")
	check(panel.pursuit.distance(5)==21 and panel.pursuit.distance(0)==1,"Wegstreifen")
	race.time = (1994.904-200)/36
	field.race_clock = race.time
	cross(2)
	field._rank(true)
	check(field.dropped.is_empty(),"Vorletzter noch unterwegs")
	cross(1)
	step(1)
	check(field.dropped==[0] and field.order.size()==5,"Ausscheiden bei der fünften Überfahrt")
	check(not drive.car.visible and not drive.returning and drive.car.systems.explosions==1,"Explosion ohne Rückkehr")
	check(field.pursuit_place(0)==6 and field.pursuit_result(6)==0 and field.pursuit_result(5)==-1,"Nur Platz sechs ist sicher")
	check(panel.pursuit.notice("ABC")=="ABC IST AUSGESCHIEDEN","Spielerkürzel")
	step(16)
	await snap("ausgeschieden")
	step(400)
	check(race.results_view() and race.focus==field.order.back() and race.focus>0,"Kamera beim letzten aktiven Wagen")
	check(drive.hud.focused>=0 and drive.hud.player_out and panel.board.pursuit and panel.board.field==field,"Tabelle und Minimap")
	await snap("platz-sechs")
	var former := race.focus
	var other: int = field.order[-2]
	var index := field.order.find(other)
	field.order[index] = former
	field.order[-1] = other
	race._pursuit_focus(20.0/36)
	check(race.focus==former,"Kurzes Überholen")
	race._pursuit_focus(1.0/36)
	check(race.focus==other,"Wechsel nach 21 Schritten")
	for lap in range(2,6):
		var loser: int = field.order.back()
		for i in field.order:
			if i!=loser:
				cross(i)
		step(2)
		check(not field.cars[loser].visible and field.order.size()==6-lap,"Gegner ausgeschieden")
		check(field.pursuit_result(7-lap)==loser,"Platz bleibt erhalten")
		check(race.focus!=loser,"Ausgeschiedener Wagen verlässt Kamera")
	check(field.order.size()==1 and field.pursuit_result(1)==field.order.front() and race.focus==-1,"Letzter Überlebender")
	check(not race.awarded() and race.points==[0,0,0,0,0,0],"Keine Meisterschaftspunkte")
	await snap("verfolger-ergebnis")
	race.input_key(KEY_J)
	check(race.state==Race.GRID and race.field.dropped.is_empty(),"Neustart")
	race.countdown = 0
	step(3)
	field = race.field
	for j in 5:
		for i in range(0,5-j):
			cross(i)
		step(2)
	check(race.awarded() and race.state==Race.RESULTS and field.order==[0],"Sieg")
	check(field.dropped==[5,4,3,2,1] and drive.car.visible,"Wertung von unten")
	race.input_key(KEY_N)
	check(race.state==Race.MENU,"Zurück mit N")
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("Verfolgermodus | Fehler ",failures)
	quit(1 if failures else 0)
