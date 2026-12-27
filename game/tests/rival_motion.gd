extends "res://tests/course.gd"
## Recorded front-wheel angles and short free runs in Moosejaw Falls.
const Drive = preload("../tracks/drive.gd")
const Driver = preload("../tracks/rival_driver.gd")
const Field = preload("../tracks/field.gd")

func compare(driver: Driver, path: String) -> void:
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(path))
	var exact := 0
	var close := 0
	var reverse := 0
	var matching := 0
	for r: Array in rows:
		driver.backing = r[0]>43.2 and r[0]<97.2
		driver.steering = r[1]
		driver.motor.road_mean = r[3]
		driver.steer(r[2])
		var error := absf(driver.motor.lock_angle-r[4])
		exact += int(error<0.000001)
		close += int(error<0.02)
		if driver.backing:
			reverse += 1
			matching += int(error<0.02)
	print("Lenkwinkel ",exact," / ",rows.size()," | unter 0,02 rad ",close," | Rangieren ",matching," / ",reverse)
	check(close>=0.95*rows.size() and reverse>0 and matching>=0.9*reverse,"Messfahrt")

func timer(driver: Driver) -> void:
	driver.reset()
	driver.heading_error = 0
	for decision in range(1,27):
		driver.steering = -31
		driver.throttle = 1
		driver.reverse_pressure = 100
		driver.manoeuvre(22,0,6)
		check(driver.stuck==decision*6%156,"Zähler %d" % decision)
		check(driver.backing==(decision>=8 and decision<=16),"Rangierfenster %d" % decision)
		var expected := 0 if decision in [8,17] else (-70 if driver.backing else -31)
		check(driver.steering==expected,"Gegenlenken %d" % decision)
		if driver.backing:
			check(driver.throttle==0 and driver.brake==100,"Bremse zum Rückwärtsfahren")
	driver.manoeuvre(22,7,6)
	check(driver.stuck==0,"Freie Fahrt")
	driver.heading_error = -1.41
	driver.manoeuvre(22,14,6)
	check(driver.stuck==6,"Wagen quer zur Straße")
	driver.heading_error = 0
	driver.manoeuvre(22,0,6,true)
	check(driver.stuck==0 and driver.steering==0,"Flug")
	driver.side = -1.25
	for pair: Vector2i in [Vector2i(1,86),Vector2i(4,64),Vector2i(5,148)]:
		driver.track = pair.x
		driver.stuck = 48
		driver.manoeuvre(pair.y,10,6)
		check(driver.backing and driver.steering== -100,"Sonderstelle %d" % pair.x)
		driver.manoeuvre(pair.y+12,10,6)
		check(driver.stuck==0,"Sonderstelle verlassen")
	driver.track = 0
	driver.reset()
	driver.motor.road_mean = 4
	driver.stuck = 42
	driver.reverse_pressure = 100
	driver.manoeuvre(10,4,6)
	var v := Vector3.RIGHT*4
	for step in 12:
		var speed := v.x
		v = driver.integrate(1.0/72,v,Vector3.RIGHT,0,1)
		driver.engine_step(1.0/72,speed)
		if step==0:
			check(driver.locked and not driver.reverse_gear,"Erst bremsen")
	check(driver.reverse_gear and v.x<0,"Aus dem Stand zurücksetzen")
	# The Canadian start with the player stopped. Forward speed rises
	# again during the manoeuvre with turbo still active.
	driver.engine_step(1.0/36,2.13)
	check(driver.reverse_gear and driver.locked,"Erneut bremsen trotz Rückwärtsgang")
	driver.engine_step(1.0/72,1.9)
	check(driver.locked,"Bremse hält bis zum Motorschritt")
	driver.engine_step(1.0/72,1.63)
	check(driver.reverse_gear and not driver.locked,"Bremse im selben Motorschritt lösen")
	driver.manoeuvre(10,8,6)
	driver.zone_command(500,8)
	driver.engine_step(1.0/36,v.x)
	check(not driver.backing and not driver.reverse_gear,"Wieder vorwärts")

func trajectory(driver: Driver, reverse: bool) -> void:
	driver.reset()
	var motor := driver.motor
	motor.gear = 1 if reverse else 2
	motor.road_mean = 4.5 if reverse else 4.0
	motor.pull = -26.28606 if reverse else 1.90475
	driver.throttle = 0.0 if reverse else 0.66
	driver.backing = reverse
	driver.reverse_gear = reverse
	driver.brake = 100 if reverse else 0
	driver.steering = -70 if reverse else 17.8414877
	var yaw := 3.5851398 if reverse else 3.4321375
	var spin := 1.4318178 if reverse else -0.050668
	var velocity := Vector3(21.8335013,0,10.3736011) if reverse else Vector3(-50.0477686,0,-14.9646891)
	var grade := Vector2(0.0026585,0.0006916) if reverse else Vector2(0.0023414,0.0000496)
	var end := Vector2(0.0007556,0.0038599) if reverse else Vector2(0.0054621,0.0033706)
	var steps := 16 if reverse else 10
	var position := Vector3.ZERO
	driver.steer(velocity.dot(Vector3(cos(yaw),0,sin(yaw))))
	for j in steps:
		motor.grade = grade.lerp(end,float(j)/steps)
		var facing := Vector3(cos(yaw),0,sin(yaw))
		var speed := velocity.dot(facing)
		velocity = driver.integrate(1.0/72,velocity,facing,spin,1)
		driver.engine_step(1.0/72,speed)
		spin = velocity.y
		velocity.y = 0
		yaw -= spin/72
		position += velocity*driver.Handling.TRAVEL/72
	var target := Vector3(5.50809,0,1.456671) if reverse else Vector3(-6.719568,0,-2.335042)
	var final_velocity := Vector3(27.442129,0,2.607524) if reverse else Vector3(-48.535163,0,-19.68879)
	var angle := 3.2363256 if reverse else 3.5269674
	print("Modell ",motor.slot," | Position ",position.distance_to(target)," | Winkel ",absf(angle-yaw),
			" | Geschwindigkeit ",velocity.distance_to(final_velocity))
	check(position.distance_to(target)<0.01 and absf(angle-yaw)<0.001 and velocity.distance_to(final_velocity)<0.05,"Bahnkurve")

func release(drive: Drive) -> void:
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	field.order.assign([1])
	var driver := field.effects[1].driver
	var start := field.progress[1]
	var deepest := 0.0
	var reverse := false
	var forward := false
	# Hold one car until it asks to back up, then remove the obstruction.
	# Keep all six time slots but exclude the other cars from contacts.
	for tick in 960:
		if not reverse:
			field.progress[1] = start
			field.speed[1] = 0
			field.lateral[1] = 0
			field.travel(1,0)
		field.advance(1.0/120,drive.level,drive.car,2,false)
		reverse = reverse or driver.backing
		deepest = minf(deepest,field.progress[1]-start)
		if reverse and not driver.backing and field.speed[1]>5:
			forward = true
			break
	print("Freigefahren | Rückweg ",-deepest," | vorwärts ",forward)
	check(deepest< -1.0 and forward,"Nach dem Freifahren wieder beschleunigen")

# Two steps in the wide bend in Canada. Windows slot five passes the
# nominal gate edge with four tyre contacts. Mirror the reference in X.
func wide_bend(drive: Drive, mirror: bool) -> void:
	check(drive.choose(0,mirror),"Kanada")
	drive.car.hide()
	drive.car.freeze = true
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	var i := 5
	field.order.assign([i])
	var effect := field.effects[i]
	var node := field.cars[i]
	var sign_x := -1.0 if mirror else 1.0
	var point := Vector3(-72.762033*sign_x,-4.799779,200.006480)
	var velocity := Vector3(-43.856047*sign_x,0,32.779679)
	node.transform = Transform3D(Basis(Vector3.UP,2.19179118*sign_x),point)
	field.progress[i] = field.line.project(point,field.line.lengths[87])
	var pose := field._road_pose(i)
	var along := -pose.basis.z.slide(Vector3.UP).normalized()
	field.lane[i] = (point-pose.origin).dot(pose.basis.x)
	field.speed[i] = along.dot(velocity)
	field.lateral[i] = pose.basis.x.dot(velocity)*field.motion_scale
	effect.yaw_offset = along.signed_angle_to(-node.basis.z,Vector3.UP)
	effect.flight.steering_slot = 88
	effect.driver.motor.lock_angle = 0.308*sign_x
	effect.driver.motor.pull = 1.32351952
	effect.driver.throttle = 0.8
	field.advance(2*Field.STEP,drive.level,drive.car,2,false)
	var target := Vector3(-73.964719*sign_x,-4.733679,200.866146)
	var axes := field._lane_axes(i)
	var motion := -axes.z.slide(Vector3.UP).normalized()*field.speed[i]+axes.x*field.lateral[i]/field.motion_scale
	var error := motion.distance_to(Vector3(-44.713361*sign_x,0,31.560604))
	print("Kanada | Spiegel ",mirror," | Kurve ",node.position-target," | m/s ",error)
	check((node.position-target).slide(Vector3.UP).length()<0.01,"Freie Fahrt über die Torbreite hinaus")
	check(absf(node.position.y-target.y)<0.04,"Höhe der Fahrbahn unter den Reifen")
	check(error<0.1,"Seitliche Geschwindigkeit in der Kurve")

func fork_contact(drive: Drive, mirror: bool) -> void:
	check(drive.choose(1,mirror),"USA")
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	var effect := field.effects[2]
	var flight := effect.flight
	var fork := field.line.roads[1]
	var later := field.line.roads[2].bit
	for road: Field.Line.Road in [fork,field.line.main]:
		var j := 2 if road.bit else fork.first+2
		var point := road.points[j].lerp(road.points[j+1],0.5)
		var heading := Basis.looking_at(road.points[j+1]-road.points[j])
		flight.measure(point+Vector3.UP*(5*flight.UNIT),atan2(heading.z.x,heading.z.z),1,true)
		var slot := flight.steering_slot
		check(slot!=Field.Level.SurfaceGrid.NO_SLOT and (slot<0)==bool(road.bit),"Messpunkte am Abzweig")
		effect.mask = later | (0 if road.bit else fork.bit)
		field.progress[2] = fork.lengths[0]
		var planned := effect.mask
		flight.road_slots[1] = -slot
		field._follow_branch(2,point)
		check(effect.mask==planned,"Uneinige Hinterräder ändern die Route nicht")
		flight.road_slots[1] = slot
		field._follow_branch(2,point)
		check(effect.mask==(later | road.bit),"Befahrenen Weg übernehmen und spätere Wahl behalten")
		check(field.line.at(field.progress[2],effect.mask).distance_to(point)<1,"Position am Abzweig")

# Cape Thor, Pro, full throttle without turbo. The Windows samples
# straddle request 31. First the human bus, then the five AI slots.
func shift_force(drive: Drive) -> void:
	var race := drive.race
	race.mode = race.SINGLE
	race.slot = 0
	race.skill = 2
	race.track = 5
	race.start()
	# Speed and force on either side of the shift, with the previous
	# weak-step count. All six engines have one extra unit at entry.
	var samples := [
		[37.88080275,-1042.72589,-834.18071,37.75838568,9132.65543,4],
		[42.19186251,401.88001,6521.50400,42.39215437,11417.20320,2],
		[39.63644968,3401.78697,12321.42958,39.90071976,19457.14366,2],
		[41.42587729,-2251.87907,5798.49675,41.63199806,12238.79740,4],
		[40.83737475,-2391.44653,5886.84278,41.07270195,12509.47422,3],
		[41.72294586,-2594.88154,5124.09477,41.90341148,11299.27582,3]]
	for i in samples.size():
		var row: Array = samples[i]
		var motor := drive.car.handling if i==0 else race.field.effects[i].driver.motor
		var mass := race.field.bodies[i].mass
		motor.reset()
		motor.requests = 30
		motor.extra = 1
		motor.weak_steps = row[5]
		motor.place_bonus = 1.0 if i==0 else 0.0
		motor.pull = row[1]/mass
		var force := motor.advance(1.0/36,row[0],1)*mass
		check(motor.gear==2 and motor.requests==31,"Hochschalten bei Anforderung 31")
		check(absf(force-row[2])<0.01,"Zugkraft beim Schalten auf Platz %d" % i)
		force = motor.advance(1.0/36,row[3],1)*mass
		check(absf(force-row[4])<0.01,"Zugkraft nach dem Schalten auf Platz %d" % i)

func run() -> void:
	var drive := Drive.new()
	root.add_child(drive)
	for mirror in [false,true]:
		wide_bend(drive,mirror)
		fork_contact(drive,mirror)
	drive.race.track = 0
	drive.race.skill = 2
	drive.race.start()
	var field := drive.race.field
	var cpu := field.effects[1].driver
	check(cpu.motor.rival_steering==Vector2(40,90),"Gemeinsame KI-Lenkung")
	for path in OS.get_cmdline_user_args():
		compare(cpu,path)
	timer(cpu)
	trajectory(field.effects[3].driver,false)
	trajectory(field.effects[5].driver,true)
	release(drive)
	shift_force(drive)
	print("Gegnerbewegung | Fehler ",failures)
	quit(0 if failures==0 else 1)
