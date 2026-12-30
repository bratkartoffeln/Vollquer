extends "res://tests/course.gd"
## Run with --fixed-fps 120. Add -- --compare to include Canada and Austria
## or -- --pair for the controlled motorway tests alone. --classes adds
## beginner, amateur and mirror to the professional control group.
## One lap per class, five AI drivers, no player or moving obstacles.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const PRO := 2
var drive: Drive
var impacts: Array[Vector3] = []

func run() -> void:
	var args := OS.get_cmdline_user_args()
	drive = Drive.new()
	drive.race.save_path = "user://blitz-rivals.cfg"
	root.add_child(drive)
	drive.set_process(false)
	var tracks := [Drive.Level.GERMANY]
	if "--compare" in args:
		tracks.append_array([0,4])
	for track: int in tracks:
		for mirror in [false,true] if track==Drive.Level.GERMANY else [false]:
			if not drive.choose(track,mirror):
				check(false,"Strecke "+str(track))
				continue
			await physics_frame
			await physics_frame
			drive.weather.enabled = false
			drive.car.hide()
			drive.car.freeze = true
			if track==Drive.Level.GERMANY:
				route_decisions()
			var skills := [PRO]
			if track==Drive.Level.GERMANY and "--classes" in args:
				skills.append_array([3] if mirror else [0,1])
			for skill: int in skills:
				if track==Drive.Level.GERMANY:
					Field.Germany.update_bridge(drive.level,0.0)
					pass_leader(2,skill)
					pass_leader(3,skill)
					# Leader gap in metres, position of a car on the
					# adjacent lane (zero if empty), approach speed in m/s.
					for setup in [[48,0,45],[28,0,38],[38,6,40],[38,9,38],[38,2,38],[31,-5,37],[27,6,47]]:
						pass_column(skill,setup[0],setup[1],setup[2])
				if "--pair" not in args:
					race(skill)
	drive._release_course()
	drive.queue_free()
	await process_frame
	print("KI-Vergleich | Fehler ",failures)
	quit(1 if failures else 0)

func new_field(skill: int) -> Field:
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,skill)
	field.lap_limit = 1
	drive.race.field = field
	impacts.clear()
	field.bump.connect(func(at,_speed,_step): impacts.append(at))
	field.rail_sound.connect(func(at,_speed): impacts.append(at))
	return field

func dispose(field: Field) -> void:
	for i in range(1,field.cars.size()):
		field.cars[i].free()
	drive.race.field = null

func route_decisions() -> void:
	var field := new_field(PRO)
	var plan := Field.RoutePlan.new()
	var gates := drive.level.decisions
	for k in range(0,gates.size(),3):
		var marker := gates[k]
		# Simulate a fast crossing and then a slow car remaining
		# on a marker for several steering commands.
		field.plan_route(plan,marker-1,.75)
		var before := field.route_random.seed
		var at := marker+1 if gates[k+1] else marker
		field.plan_route(plan,at,.75)
		check(before!=field.route_random.seed,"Abzweigentscheidung "+str(marker))
		before = field.route_random.seed
		field.plan_route(plan,at,.75)
		check(before==field.route_random.seed,"Spurwahl beibehalten "+str(marker))
		if not gates[k+1]:
			check(not plan.alternate,"Nach der Einmündung zur Hauptstrecke")
	dispose(field)

# Cars 1 and 2 start on the same line, with a 28 m gap. Only cap
# the slower leader's speed. A third car 6 m behind the chaser
# must not make it overlook the obstacle ahead. All steer normally.
func pass_leader(count: int, skill: int) -> void:
	var field := new_field(skill)
	for i in range(count+1,6):
		field.order.erase(i)
		field.cars[i].hide()
	for i in range(1,count+1):
		field.lane[i] = 0
		field.progress[i] = [0,50,22,16][i]
		field.speed[i] = 17 if i==1 else 30
		field.cars[i].transform = field.line.pose(field.progress[i],0)
		field.bodies[i].pose = field.cars[i].transform
	var clearance := INF
	var passed := false
	var recovery := false
	for tick in 72*5:
		field.speed[1] = minf(field.speed[1],17)
		field.advance(Field.STEP,drive.level,drive.car,skill,false)
		var gap := field.progress[1]-field.progress[2]
		if field.effects[1].returning or field.effects[2].returning:
			recovery = true
		if absf(gap)<1:
			clearance = minf(clearance,absf(field.lane[1]-field.lane[2]))
		if gap< -6:
			passed = true
			break
	print(Drive.Competition.SKILL[skill]," | Wagen ",count," | Spiegel ",drive.level.reflected,
			" | Abstand ",snappedf(clearance,.01)," m | Kontakte ",impacts.size()," | Überholt ",passed)
	check(passed and is_finite(clearance) and clearance>1.8 and not recovery and impacts.is_empty(),"Überholen auf der Autobahn")
	dispose(field)

# Approach at speed, first alone and then with slot 2 on the left,
# ahead or behind. Only cap the leader's speed, never its steering.
func pass_column(skill: int, headway: int, flank: int, approach: int) -> void:
	var field := new_field(skill)
	var sign_x := -1 if drive.level.reflected else 1
	for i in range(1,6):
		var node := field.cars[i]
		if i>3 or (i==2 and not flank):
			field.order.erase(i)
			node.hide()
			continue
		field.lane[i] = -3.15*sign_x if i==2 else 0
		field.progress[i] = 55+[0,headway,flank,0][i]
		field.speed[i] = 23 if i==1 else approach
		node.transform = field.line.pose(field.progress[i],field.lane[i])
		field.bodies[i].pose = node.transform
	var start := -1.0
	var clearance := INF
	var passed := false
	for tick in 72*5:
		field.speed[1] = minf(field.speed[1],23)
		field.advance(Field.STEP,drive.level,drive.car,skill,false)
		var gap := field.progress[1]-field.progress[3]
		if start<0 and field.effects[3].passing==1:
			start = gap
			var free_side: float = sign_x if flank else -field._preferred_side(1)
			check(field.effects[3].pass_lane*free_side>0,"Freie Spur wählen")
		if absf(gap)<1:
			clearance = minf(clearance,absf(field.lane[1]-field.lane[3]))
		if gap< -7:
			passed = true
			break
	print("Gleiche Startspalte | Lücke %d m | Nebenwagen %d m | Ansatz %.1f m | Abstand %.2f m | Kontakte %d" %
			[headway,flank,start,clearance,impacts.size()])
	check(start>mini(headway-2,36) and passed and is_finite(clearance) and clearance>2.5 and impacts.is_empty(),
			"Früh ausscheren und kontaktfrei überholen")
	dispose(field)

# A pass must start and finish a car length apart on the same road.
# Count contact-free passes separately. Ignore returns, flips, stopped cars
# and trips along different forks, even when they change the running order.
class Duel:
	var first := 0
	var abeam := false
	var brushed := false

	func update(field: Field, a: int, b: int, moving: bool, touch: bool) -> int:
		var gap := field.progress[a]-field.progress[b]
		brushed = brushed or touch
		if not moving or absf(gap)>25:
			first = 0
			abeam = false
			brushed = false
		elif absf(gap)<1.5 and absf(field.lane[a]-field.lane[b])>1.8:
			abeam = true
		elif absf(gap)>5:
			var change := abeam and first*gap<0
			var clean := not brushed
			first = signi(int(gap))
			abeam = false
			brushed = touch
			if change:
				return 2 if clean else 1
		return 0

func race(skill: int) -> void:
	var field := new_field(skill)
	var distance := field.line.length
	var limited := 0.0
	var driver := Field.Driver.new()
	for i in drive.level.route.size():
		var section := (i+1)%drive.level.route.size()
		var zone := Field.speed_zone(drive.level,section)
		if drive.level.course_index==Drive.Level.GERMANY:
			driver.bearings(drive.level,field.line,section,0,true)
			zone = Field.autobahn_target(driver,zone,section)
		if zone>0 and zone!=500:
			limited += field.line.lengths[i+1]-field.line.lengths[i]
	var duels: Array[Duel] = []
	for i in 10:
		duels.append(Duel.new())
	var samples := 0
	var last := PackedInt32Array([0,0,0,0,0,0])
	var cross_sections := {}
	var branches := PackedInt32Array([0,0,0,0,0,0])
	var braking := 0
	var passes := 0
	var clean := 0
	var resets := 0
	var moving: Array[bool] = [false,false,false,false,false,false]
	var touched: Array[bool] = [false,false,false,false,false,false]
	var returning: Array[bool] = [false,false,false,false,false,false]
	for tick in 330*72:
		impacts.clear()
		field.advance(Field.STEP,drive.level,drive.car,skill,false)
		for i in range(1,6):
			var action := field.effects[i]
			touched[i] = false
			if action.returning and not returning[i]:
				resets += 1
			returning[i] = action.returning!=null
			moving[i] = field.progress[i]>80 and field.finish_times[i]<0 and field.speed[i]>8 \
					and not action.returning and action.flat<=0 and action.flight.jump<0 and action.flight.recovery<=0
			if moving[i]:
				samples += 1
				braking += int(action.driver.brake>0)
				branches[i] = field.line.road_at(field.progress[i],action.mask).bit
				# Measure each driver's lateral position at the same
				# 10 m intervals. Exclude side routes and repeated samples.
				var at := floori(field.progress[i]/10)
				if at>last[i] and not branches[i]:
					last[i] = at
					if not cross_sections.has(at):
						cross_sections[at] = []
					cross_sections[at].append(field.lane[i])
				for hit in impacts:
					if hit.distance_squared_to(field.cars[i].position)<25:
						touched[i] = true
		var pair := 0
		for a in range(1,5):
			for b in range(a+1,6):
				var valid := moving[a] and moving[b] and branches[a]==branches[b]
				var result := duels[pair].update(field,a,b,valid,touched[a] or touched[b])
				passes += int(result>0)
				clean += int(result==2)
				pair += 1
		if field.finish_times.find(-1,1)==-1:
			break
	var spread := 0.0
	var count := 0
	for lanes: Array in cross_sections.values():
		if lanes.size()>=3:
			spread += lanes.max()-lanes.min()
			count += 1
	var elapsed := 0.0
	for i in range(1,6):
		check(field.finish_times[i]>0,"Ziel "+str(field.models[i]))
		elapsed += field.finish_times[i]
	var pace := 5*distance*3.6/maxf(.1,elapsed)
	var brake := 100.0*braking/maxi(1,samples)
	var width := spread/maxi(1,count)
	print(Drive.Level.TITLES[drive.level.course_index]," | ",Drive.Competition.SKILL[skill]," | Spiegel ",drive.level.reflected,
			" | Limit %.1f %% | Tempo %.1f km/h | Bremse %.1f %% | Spreizung %.2f m" % [100*limited/distance,pace,brake,width],
			" | Überholungen ",passes," | davon kontaktfrei ",clean," | Rücksetzungen ",resets)
	if drive.level.course_index==Drive.Level.GERMANY and skill==PRO:
		# 0.0.330: 169 km/h and 15% brake time. Leave headroom for
		# individual collisions and minor changes to the course.
		check(pace>165,"Renntempo über 165 km/h")
		check(brake<10,"Weniger als 10 % Bremszeit")
	dispose(field)
