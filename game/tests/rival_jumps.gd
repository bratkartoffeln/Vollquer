extends "res://tests/course.gd"
## Race telemetry, all ramp/arm pairs, and recovery after missing a landing.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Flight = preload("../tracks/rival_flight.gd")
const Line = preload("../tracks/racing_line.gd")
var drive: Drive
var count := 0

# Two 72 Hz movements onto the Canadian crossing ramp. The Windows
# samples give the starting grade, forward speed and steering. The
# initial engine force is estimated from the preceding velocity change.
const CROSSING := [
	{slot=1, at=Vector3(-102.728191,6.158529,34.700163), yaw=-0.215083844,
		v=Vector3(14.661308,0,-67.110617), prior=68.027727, spin=-0.148018, lock=0.01125,
		pull=49.940300, grade=Vector2(-0.20516268,0.00865121),
		target=Vector3(-102.315737,6.346135,32.898418), slope=Vector2(-0.24049469,0.00928773)},
	{slot=3, at=Vector3(-101.268585,6.163764,34.676686), yaw=-0.198420263,
		v=Vector3(13.102325,0,-65.163763), prior=65.802854, spin=-0.127080, lock=0.0075,
		pull=49.915865, grade=Vector2(-0.20763836,0.00411336),
		target=Vector3(-100.901689,6.348847,32.926184), slope=Vector2(-0.24259700,-0.00082725)},
	{slot=4, at=Vector3(-97.939996,6.098289,36.239089), yaw=-0.194128712,
		v=Vector3(13.118661,0,-66.725495), prior=67.336256, spin=-0.073256, lock=0.00375,
		pull=49.970585, grade=Vector2(-0.20235241,-0.00486765),
		target=Vector3(-97.575380,6.290143,34.444846), slope=Vector2(-0.24072770,-0.00922534)}
]

# Moosejaw Falls. Drive continuously from a supported point, including
# the change of steering command, without resetting suspension or pose.
const HILLS := [
	{slot=3, section=57, at=Vector3(-155.068610,-4.264551,-9.794103), yaw=4.23039556,
		v=Vector3(45.413811,0,23.758204), prior=51.266008, spin=0.649334, lock=-0.03882353,
		pull=1.0997, grade=Vector2(-0.193728,-0.046732), steering=-11.772, throttle=0.87,
		heights={2:-4.142016,4:-4.031381,8:-3.860511,13:-3.741423,17:-3.721752,19:-3.737117}},
	{slot=5, section=77, at=Vector3(19.316904,5.733657,98.100032), yaw=2.57708063,
		v=Vector3(-28.947778,0,45.712651), prior=54.091643, spin=-0.359319, lock=0.0375,
		pull=3.4894, grade=Vector2(-0.236659,0.065504), steering=10.685, throttle=0.74,
		heights={2:5.930131,4:6.128072,10:6.621094,14:6.865775,22:7.153538,27:7.196890}}
]

func driven_crests(mirror: bool) -> void:
	var axis := -1.0 if mirror else 1.0
	for row: Dictionary in HILLS:
		var field := start_rival(row,axis,row.section)
		var i: int = row.slot
		var driver := field.effects[i].driver
		var flight := field.effects[i].flight
		driver.throttle = row.throttle
		driver.steering = row.steering*axis
		var worst := 0.0
		for tick in range(1,22 if i==3 else 28):
			if tick==10 and i==3:
				driver.steering = -6.6988*axis
			if tick==12 and i==5:
				driver.steering = 2.514*axis
			if tick==24 and i==5:
				driver.steering = 3.8062*axis
			field.advance(Field.STEP,drive.level,drive.car,2,false)
			if tick in row.heights:
				var delta: float = field.cars[i].position.y-row.heights[tick]
				worst = maxf(worst,absf(delta))
				check(flight.jump<0,"Kein vorzeitiger Flug auf der Kuppe")
		print("Kuppe ",row.section," | Spiegel ",mirror," | Höhenfehler ",worst," | Flug ",flight.jump)
		check(worst<0.001,"Höhenverlauf der kanadischen Kuppe")
		if i==3:
			check(flight.jump==Flight.CREST and flight.tyre_compact,"Absprung beim Wechsel auf die untere Straße")
		else:
			check(flight.codes[0]==10 and absf(flight.hill_lift()-0.461187)<0.002,
					"Federung auf der Brücke ohne Absprung")

func start_rival(row: Dictionary, axis: float, section: int, road_index := 0) -> Field:
	var flip := Vector3(axis,1,1)
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	var i: int = row.slot
	field.order.assign([i])
	var effect := field.effects[i]
	var node := field.cars[i]
	var point: Vector3 = row.at*flip
	var velocity: Vector3 = row.v*flip
	node.transform = Transform3D(Basis(Vector3.UP,row.yaw*axis),point)
	var road := field.line.roads[road_index]
	effect.mask = road.bit
	var start := road.lengths[absi(section)-road.first-1]
	field.progress[i] = field.line.project(point if road.bit else point.slide(Vector3.UP),start)
	var pose := field._road_pose(i)
	var along := -pose.basis.z.slide(Vector3.UP).normalized()
	field.lane[i] = (point-pose.origin).dot(pose.basis.x)
	field.speed[i] = along.dot(velocity)
	field.lateral[i] = pose.basis.x.dot(velocity)*field.motion_scale
	field.bodies[i].spin = row.spin*axis
	effect.yaw_offset = along.signed_angle_to(-node.basis.z,Vector3.UP)
	effect.flight.steering_slot = section
	effect.flight.next_footprint_kmh = row.prior*3.6
	var motor := effect.driver.motor
	motor.grade = row.grade*Vector2(1,axis)
	motor.lock_angle = row.lock*axis
	motor.pull = row.pull
	effect.driver.throttle = 1.0
	return field

# Cape Thor, second opponent. Hold the recorded throttle and steering
# through the last ten grounded steps, then follow the unsteered fall.
# Spin is estimated from successive headings, the mirror is synthetic.
const CAPE_THOR := {slot=2, at=Vector3(-107.254193,8.816873,-175.846112), yaw=2.2526861,
	v=Vector3(-41.398396,0,11.018346), prior=38.50709, spin=0.16056, lock=1.5/3.5,
	pull=53.546798, grade=Vector2(-0.0018345,-0.0021083)}
const CAPE_POINTS := {
	10:Vector3(-112.776564,8.819977,-173.440437),
	12:Vector3(-113.886541,8.807308,-172.834068),
	59:Vector3(-139.323903,3.673290,-158.800097),
	67:Vector3(-143.207412,2.107326,-156.996776)}

# Run the same descent through the player vehicle and Jolt. Match the
# recorded driver's grip and engine only for the telemetry comparison.
func player_takeoff(mirror: bool, hz: int, recorded: bool) -> Vector3:
	var axis := -1.0 if mirror else 1.0
	var flip := Vector3(axis,1,1)
	var id := drive.fleet.opponent(5,2,CAPE_THOR.slot)
	drive.spawn(3+id)
	await physics_frame
	drive.restore()
	var car := drive.car
	var row := CAPE_THOR
	car.reset_at(row.at*flip+Vector3.UP*car.height,0,row.yaw*axis)
	car.linear_velocity = row.v*flip*Drive.TRAVEL
	car.angular_velocity.y = row.spin*axis
	var motor := car.handling
	# Drive reuses the fleet's motor between spawns.
	motor.cpu = recorded
	motor.select_class(2)
	motor.gear = 2
	motor.grade = row.grade*Vector2(1,axis)
	motor.lock_angle = row.lock*axis
	motor.pull = row.pull
	car.flight.steering_slot = -84
	car.flight.next_footprint_kmh = row.prior*3.6
	car.contacts = 4
	pedals(1,0,axis)
	var prior: Vector3 = row.at
	var worst := 0.0
	var rollback := 0.0
	var crash := 0
	for tick in range(1,hz+1):
		await physics_frame
		var point := (car.position-Vector3.UP*car.height)*flip
		var step := tick*72.0/hz
		if step>=12 and step<=66:
			check(drive.jump==0,"Seitlicher Flug zum unteren Weg")
		if step>60:
			rollback = maxf(rollback,point.x-prior.x)
		if recorded:
			for sample: int in CAPE_POINTS:
				var fraction := sample*hz/72.0-(tick-1)
				if fraction>0 and fraction<=1:
					var at := point if sample==67 else prior.lerp(point,fraction)
					worst = maxf(worst,at.distance_to(CAPE_POINTS[sample]))
		prior = point
		if car.systems.wrecked:
			crash = tick
			break
	pedals(0,0,0)
	print("Island | Jolt ",hz," Hz | Spiegel ",mirror," | KI-Werte ",recorded,
			" | Schritt ",crash," | Rücklauf ",rollback," m | Aufprall ",prior,
			" | Vergleich %f m" % worst if recorded else "")
	check(crash==ceili(67.0*hz/72),"Aufprall am Ende des 67. Bewegungsschritts")
	check(rollback<0.001,"Kein Zurückspringen beim Aufprall")
	if recorded:
		check(worst<(0.001 if hz==72 else 0.01),"Abstand zur Messfahrt am Vulkan")
	await physics_frame
	check(drive.returning!=null,"Rückkehr nach Aufprall")
	motor.cpu = false
	motor.select_class(2)
	return prior

func volcano_runs() -> void:
	var impacts := {}
	var original := Engine.physics_ticks_per_second
	for hz: int in [72,120]:
		Engine.physics_ticks_per_second = hz
		await process_frame
		await process_frame
		for mirror in [false,true]:
			for recorded in [true,false]:
				check(drive.choose(5,mirror),"Cape Thor")
				drive.weather.enabled = false
				var impact := await player_takeoff(mirror,hz,recorded)
				if not recorded:
					if hz==72:
						impacts[mirror] = impact
					else:
						check(impact.distance_to(impacts[mirror])<0.005,"Spieleraufprall bei 72 und 120 Hz")
	Engine.physics_ticks_per_second = original

func lateral_takeoff(mirror: bool) -> void:
	var axis := -1.0 if mirror else 1.0
	var row := CAPE_THOR
	var field := start_rival(row,axis,-84,1)
	var node := field.cars[2]
	var effect := field.effects[2]
	var driver := effect.driver
	driver.motor.gear = 2
	driver.steering = 100*axis
	# Keep physical rail contacts enabled. Only the other cars are absent.
	field.order.assign([0,2])
	for i in [1,3,4,5]:
		field.cars[i].hide()
	var targets := CAPE_POINTS
	for tick in range(1,68):
		field.decision_slot = 0
		field.advance(Field.STEP,drive.level,drive.car,2,false)
		if tick in targets:
			var delta := node.position.distance_to(targets[tick]*Vector3(axis,1,1))
			print("Island | Spiegel ",mirror," | Schritt ",tick," | Abstand ",delta)
			check(delta<0.005,"Seitlicher Weg an der Schanze")
		if tick==10:
			check(effect.flight.ramp==0 and effect.flight.jump<0,"Letzter Bodenkontakt")
		if tick==11:
			check(effect.flight.jump==0,"Seitliches Abheben trotz überschrittener Torbreite")
		if tick==66:
			check(effect.flight.jump==0 and not effect.returning,"Flug bis zur unteren Straße")
	check(effect.returning!=null,"Rücksetzung nach dem Aufprall auf der unteren Straße")

func crossing_entry(mirror: bool) -> void:
	var axis := -1.0 if mirror else 1.0
	var flip := Vector3(axis,1,1)
	for row: Dictionary in CROSSING:
		# Only slot three has a laterally symmetric footprint.
		if mirror and row.slot!=3:
			continue
		var field := start_rival(row,axis,104)
		var i: int = row.slot
		var effect := field.effects[i]
		var node := field.cars[i]
		var motor := effect.driver.motor
		field.advance(2*Field.STEP,drive.level,drive.car,2,false)
		var delta: Vector3 = node.position-row.target*flip
		var slope: Vector2 = row.slope*Vector2(1,axis)
		print("Anfahrt Kreuzung ",i," | Spiegel ",mirror," | Abstand ",delta," | Neigung ",motor.grade-slope)
		check(effect.flight.ramp==1 and effect.flight.jump<0,"Noch auf der Schanze")
		check(absf(delta.y)<0.0001 and delta.length()<0.001,"Höhe und Weg am Rampenanfang")
		check(motor.grade.distance_to(slope)<0.00001,"Neigung der Anfahrt")
		check(Vector2(-node.rotation.x,-node.rotation.z).distance_to(slope)<0.00001,
				"Karosserieneigung im selben Schritt wie die Antriebskraft")
		if i==1:
			crossing_takeoff(field,row)

# Hold the estimated pull through the run-up and release the steering
# after sample 12 as recorded. Let the road probes determine takeoff.
func crossing_takeoff(field: Field, row: Dictionary) -> void:
	var effect := field.effects[1]
	var node := field.cars[1]
	var samples := {
		4: Vector3(-101.883839,6.540328,31.081872),
		6: Vector3(-101.431976,6.763951,29.250731),
		8: Vector3(-100.959592,7.033686,27.394293),
		10: Vector3(-100.466073,7.291886,25.513951),
		12: Vector3(-99.949029,7.533286,23.538275),
		14: Vector3(-99.416710,7.757886,21.501439),
		17: Vector3(-98.614301,8.063286,18.439265)}
	for tick in range(3,18):
		effect.driver.motor.pull = row.pull
		effect.driver.motor.lock_angle = row.lock if tick<=12 else 0.0
		field.advance(Field.STEP,drive.level,drive.car,2,false)
		check(effect.flight.jump==(1 if tick>=15 else -1),"Abheben im 15. Schritt")
		# The probe at the new X/Z already predicts the following step.
		# Wheel effects use the completed step, the model the same delay
		# as display_position (one step at this exact update rate).
		if tick<=14:
			check(effect.flight.tyres_clear()==(tick>=11),"Radkontakt auf der Rampe bei Schritt %d" % tick)
		if tick==11:
			check(field.display_lift(1,1)<0.01,"Vorherige Radauflage im Kamerabild")
		if tick==12:
			check(absf(field.display_lift(1,1)-0.147908)<0.001,"Abstand auf der Rampe im Kamerabild")
			check(absf(field.display_lift(1,0.5)-0.074790)<0.001,"Zwischenbild der Schanzenanfahrt")
			drive.trails.last[6] = node.position
			field.hazards(drive.level,drive.weather,drive.trails,tick)
			check(not drive.trails.last.has(6),"Keine durchgehende Reifenspur über der Schanze")
		if tick in samples:
			var delta: Vector3 = node.position-samples[tick]
			print("Kreuzung | Schritt ",tick," | Abstand ",delta)
			check(absf(delta.y)<0.0001 and delta.length()<0.011,"Weg von der Rampe in den Flug")
	check(absf(node.rotation.x+0.131209)<0.0001,"Neigung über der unteren Straße")

func replay(field: Field, track: int, mirror: bool) -> void:
	# Two rivals with unchanged planar velocity throughout the flight.
	var slot := 1+track
	var node := field.cars[slot]
	var flight := field.effects[slot].flight
	check(field.models[slot]==(9 if track==0 else 6),"Gemessenes Fahrzeug")
	var sign_x := -1.0 if mirror else 1.0
	var ticks := 65 if track==0 else 67
	var expected: Vector3
	if track==0:
		node.position = Vector3(-99.657395*sign_x,7.912572,19.873253)
		flight.launch(1,node,Vector3(15.01733*sign_x,0,-58.41099),-3.465211,
			-0.252557*sign_x,0.13379,-0.077673*sign_x,-0.065622*sign_x)
		expected = Vector3(-86.735746*sign_x,3.633585,-25.536478)
	else:
		node.position = Vector3(-107.164168*sign_x,26.383011,-36.739976)
		flight.launch(0,node,Vector3(-47.47482*sign_x,0,-12.25976),-3.934021,
			1.317533*sign_x,0.13202,0.049035*sign_x,-0.039524*sign_x)
		expected = Vector3(-145.107497*sign_x,22.350578,-47.681617)
	for tick in ticks:
		check(flight.fly(drive.level,node,Flight.STEP)==Flight.FLYING,"Zu früh aufgesetzt")
	print("Windows ",track," Spiegel ",mirror," | Abweichung ",node.position.distance_to(expected))
	check(node.position.distance_to(expected)<0.02,"Windows-Flug")
	# In both recordings the next sample spans two simulation steps.
	var outcome := flight.fly(drive.level,node,Flight.STEP)
	if outcome==Flight.FLYING:
		outcome = flight.fly(drive.level,node,Flight.STEP)
	print("Bodenkontakt ",flight.elapsed*72," ",node.position)
	check(outcome==Flight.LANDED,"Aufsetzzeit")
	var ground := Vector3(-86.3548*sign_x,3.35578,-26.6647) if track==0 else Vector3(-146.0718*sign_x,22.27907,-48.0141)
	check(node.position.distance_to(ground)<0.6,"Erster Messpunkt am Boden")
	flight.clear()

func coast(field: Field, slot: int) -> void:
	var effect := field.effects[slot]
	var flight := effect.flight
	if flight.jump>=0:
		field._air_step(slot,drive.level,Flight.STEP)
		if not effect.returning:
			field._command(slot,Flight.STEP,false,drive.level,drive.car,0)
		return
	var node := field.cars[slot]
	var forward := field.speed[slot]*cos(effect.yaw_offset)-field.lateral[slot]*sin(effect.yaw_offset)/field.motion_scale
	flight.tyres(effect.driver.motor,node.position,node.rotation.y,forward,Flight.STEP)
	flight.recovery = maxf(0,flight.recovery-3*Flight.STEP)
	field._move_ground(slot,Flight.STEP,drive.level)
	field._command(slot,Flight.STEP,false,drive.level,drive.car,0)

# Moosejaw Falls. Slot four makes six decisions over the lower road.
# The Windows samples store the ratio of distances to both road edges.
func crossing_commands(mirror: bool) -> void:
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	field.order.assign([4])
	var node := field.cars[4]
	var effect := field.effects[4]
	var driver := effect.driver
	var axis := -1.0 if mirror else 1.0
	node.position = Vector3(-94.764943*axis,7.986737,21.129232)
	field.progress[4] = field.line.distance_at(field.line.ramp_sector(1),node.position,0)
	effect.flight.steering_slot = 104
	field.navigate(4,drive.level)
	driver.steering = 0.8379621*axis
	driver.side = 1.1685643*axis
	var velocity := Vector3(15.492801*axis,0,-74.576506)
	effect.flight.launch(1,node,velocity,-5.464649,-0.2048286*axis,0.1114698,-0.0546309*axis)
	var sides := [1.1593207,1.1537433,1.0688818,1.0225011,1.0091367,1.0049043]
	var error := 0.0
	for tick in range(1,67):
		field.advance(Field.STEP,drive.level,drive.car,2,false)
		if tick<6:
			check(driver.steering==0.8379621*axis,"Bisheriger Befehl bis zum Fahrertakt")
		if tick==6:
			check(effect.flight.road_slots==PackedInt32Array([63,63,63,63]),"Untere Straße im Messfeld")
		if tick%12==6:
			var expected: float = sides[tick/12]*axis
			error = maxf(error,absf(driver.side-expected))
			check(driver.cached_section==104 and driver.steering==0 and driver.throttle==1,
					"Gas und Lenkung über der Kreuzung")
			check(driver.turbo.starts==0 and effect.flight.velocity==velocity,"Kein neuer Schub in der Luft")
	print("Kanada | größte Abweichung beim Seitenverhältnis ",error)
	check(error<0.00001,"Fahrbahnseite bei allen sechs Befehlen")

	# The landing at step 74 leaves four samples on the previous gate.
	# Position scoring reads the new road immediately, even during bounce.
	for tick in range(67,80):
		field.advance(Field.STEP,drive.level,drive.car,2,false)
		if tick==74:
			check(effect.flight.jump<0 and effect.flight.on_rebound(),"Landung nach 74 Schritten")
		if tick in range(75,79):
			check(effect.flight.road_slots[0]==108 and effect.flight.road_slots[1]==108,
					"Kontakt auf dem neuen Abschnitt")
			check(effect.section==104,"Vier Bodenmessungen bis zum Abschnittswechsel")
		if tick==78:
			check(driver.cached_section==104 and absf(driver.side-1.0027197*axis)<0.0001,
					"Erster Fahrbefehl nach der Landung")
	check(effect.section==108,"Fünfte Bodenmessung übernimmt das neue Tor")
	effect.flight.clear()
	check(effect.flight.steering_slot==drive.level.SurfaceGrid.NO_SLOT,"Rücksetzung löscht das Tor")

# Moosejaw Falls, waterfall bend. The first and fourth cars hit the
# barrier on the third and sixth steps after landing. The second car
# is still moving freely despite already passing the edge of the gate.
func rebound_contacts(mirror: bool) -> void:
	var rows := [
		[1,-32.929630,6.461827,160.281953,-37.956347,41.726561,-0.017335,2.397510,0.113480,-0.086589,-0.429557,
			74,3,-67.845680,-4.958084,201.074154,-3.083977],
		[2,-32.560572,6.467078,160.492275,-39.935022,39.071019,-0.082444,2.345261,0.097575,-0.093820,-0.090237,
			75,6,-72.250307,-4.813507,199.734315,0.0],
		[4,-32.960563,6.462645,159.966005,-37.065107,40.230468,-0.121049,2.397125,0.097826,-0.094643,-0.476121,
			75,6,-69.035138,-4.875057,201.498575,-3.120949]]
	var axis := -1.0 if mirror else 1.0
	for r: Array in rows:
		var field := Field.new()
		field.setup(drive.level,drive.fleet,5,false,2)
		var i: int = r[0]
		field.order.assign([0,i])
		for j in range(1,6):
			field.cars[j].visible = i==j
		var node := field.cars[i]
		var effect := field.effects[i]
		var flight := effect.flight
		node.position = Vector3(axis*r[1],r[2],r[3])
		field.progress[i] = field.line.distance_at(field.line.ramp_sector(0),node.position,0)
		flight.steering_slot = 84
		field.navigate(i,drive.level)
		flight.launch(0,node,Vector3(axis*r[4],0,r[5]),r[6],axis*r[7],r[8],axis*r[9],axis*r[10])
		var hits: Array[float] = []
		field.rail_sound.connect(func(_at,speed): hits.append(speed))
		for tick in range(1,r[11]+r[12]+1):
			field.advance(Field.STEP,drive.level,drive.car,2,false)
			if tick==r[11]:
				check(flight.jump<0 and flight.on_rebound(),"Aufsetzen am Wasserfall")
			if tick<r[11]+r[12]:
				check(hits.is_empty(),"Kein verfrühter Bandenkontakt")
		var at := Vector3(axis*r[13],r[14],r[15])
		var distance := at.distance_to(node.position)
		print("Wasserfall ",i," | Spiegel ",mirror," | Abstand ",distance," | Drehung ",field.bodies[i].spin)
		if not mirror:
			check(distance<0.035 and absf(field.bodies[i].spin-r[16])<0.03,"Windows-Landung und Drehung")
		# The body is asymmetric. On the reflected road the opposite
		# corner can reach the same barrier one movement step later.
		if i==2:
			check(distance<0.035 and hits.is_empty(),"Freie Weiterfahrt am Rand")
		else:
			if mirror and hits.is_empty():
				field.advance(Field.STEP,drive.level,drive.car,2,false)
			check(hits.size()==1 and field.bodies[i].spin*axis< -2,"Bande dreht den Wagen ein")

# Moosejaw Falls, slot four. The body turns by almost half a radian
# while the horizontal velocity stays constant through touchdown.
func turning_landing(field: Field, mirror: bool) -> void:
	var axis := -1.0 if mirror else 1.0
	var node := field.cars[4]
	var effect := field.effects[4]
	var flight := effect.flight
	var velocity := Vector3(-37.065107*axis,0,40.230468)
	var spin := -0.476121*axis
	node.position = Vector3(-32.960563*axis,6.462645,159.966005)
	field.progress[4] = field.line.distance_at(field.line.ramp_sector(0),node.position,0)
	flight.launch(0,node,velocity,-0.121049,2.397125*axis,0.097826,-0.094643*axis,spin)
	for step in 76:
		field._air_step(4,drive.level,Flight.STEP)
		if flight.jump<0:
			break
	var expected := Vector3(-66.12123*axis,-5.161807,198.72138)
	var yaw := atan2(node.basis.z.x,node.basis.z.z)
	var at := node.position
	print("Kanada Kurvensprung | Schritte ",flight.elapsed/Flight.STEP," | Abstand ",at.distance_to(expected),
			" | Winkel ",yaw," | Drehung ",field.bodies[4].spin)
	check(flight.recovery>0 and not effect.returning,"Landung mit Drehung")
	check(at.distance_to(expected)<(0.005 if mirror else 0.001) and absf(yaw-1.901165*axis)<0.001,"Kanada am ersten Bodenpunkt")
	check(absf(field.bodies[4].spin-spin)<0.0001,"Drehrate bei der Landung")
	var axes := field._lane_axes(4)
	var motion := -axes.z.slide(Vector3.UP).normalized()*field.speed[4]+axes.x*field.lateral[4]/field.motion_scale
	check(motion.distance_to(velocity)<0.001,"Weltgeschwindigkeit nach der Landung")
	field.travel(4,0)
	check(node.position.distance_to(at)<0.001 and absf(node.rotation.y-yaw)<0.001,"Keine doppelte Drehung")
	for step in 2:
		coast(field,4)
	print("Nachfedern ",node.position.y-at.y," | Verschiebung ",node.position-at)
	check(absf(node.position.y-at.y-0.11238)<0.005,"Nachfedern nach zwei Schritten")
	var next := Vector3(-66.96474*axis,-5.04942,199.76269)
	check(node.position.distance_to(next)<0.08,"Kurvensprung nach zwei Schritten am Boden")
	# Continue through the bend during the full landing blend.
	var error := 0.0
	for tick in 22:
		var before := node.rotation.y
		coast(field,4)
		var turn := angle_difference(before,node.rotation.y)
		error = maxf(error,absf(turn-field.bodies[4].spin*Flight.STEP))
	print("Größte zusätzliche Drehung beim Aufsetzen ",error)
	check(error<0.00001,"Fahrbahnkurve dreht den Wagen nicht zusätzlich")

# Enforcer, two passages over the steps in Lost Ruins. Start on the
# first airborne sample and let the normal driver handle the landing.
const STEPS := [
	{at=Vector3(-297.485722,-5.727663,-18.510621), yaw=0.47465286, spin=-0.15503872,
		v=Vector3(-24.43538,0,-47.55526), grade=Vector2(0.19053970,0.15025379), down=2.75189755,
		kmh=192.384237, ticks=24, landing=Vector3(-305.168534,-8.365466,-33.086363),
		heights=[-8.448961,-8.505669,-8.571315,-8.653762,-8.753008]},
	{at=Vector3(-296.665950,-5.688355,-19.336264), yaw=0.49857226, spin=0.05171400,
		v=Vector3(-25.55705,0,-47.02163), grade=Vector2(0.25593709,0.07077106), down=2.64048182,
		kmh=192.665453, ticks=26, landing=Vector3(-305.396488,-8.542511,-34.768519),
		heights=[-8.629036,-8.718481,-8.756184,-8.798392,-8.857400]}
]

func rainforest_steps() -> void:
	for row: Dictionary in STEPS:
		var field := start_rival(row.merged({slot=4, prior=row.kmh/3.6, lock=0.0, pull=2.0}),1,77)
		var node := field.cars[4]
		var flight := field.effects[4].flight
		flight.launch(Flight.CREST,node,row.v,row.down,row.yaw,row.grade.x,row.grade.y,row.spin)
		flight.prior_kmh = row.kmh
		flight.hill_sector = 77
		var worst := 0.0
		for tick in range(1,row.ticks+10):
			field.advance(Field.STEP,drive.level,drive.car,2,false)
			var since: int = tick-row.ticks
			if since<0:
				check(flight.jump==Flight.CREST,"Freier Flug über die Stufen")
			elif since==0:
				check(flight.jump<0 and flight.landed_on_grid and node.position.distance_to(row.landing)<0.001,
						"Landepunkt im Regenwald")
			elif since%2==1:
				worst = maxf(worst,absf(node.position.y-row.heights[since/2]))
		print("Enforcer | Aufsetzen nach ",row.ticks," Schritten | Höhenfehler ",worst)
		check(worst<0.01,"Weiterfedern ohne zusätzlichen Sprung beim Einordnen")

# Replay the Windows beginner Coop time trial through the rival controller.
# No steering decisions between the recorded launch and the second bounce.
func downhill(mirror: bool) -> void:
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,0)
	var slot := field.models.find(0)
	check(slot>0,"Coop als Gegner")
	if slot<=0:
		return
	var axis := -1.0 if mirror else 1.0
	var node := field.cars[slot]
	var flight := field.effects[slot].flight
	node.position = Vector3(145.9903*axis,14.036945,-196.5164)
	field.progress[slot] = field.line.distance_at(field.line.ramp_sector(0),node.position,0)
	flight.launch(0,node,Vector3(-1.330522*axis,0,41.994122),1.255588,3.1099*axis,0.072257,-0.038482*axis)
	var peak := -INF
	for tick in range(1,185):
		coast(field,slot)
		if tick in [94,172]:
			check(not flight.tyres_clear(),"Radkontakt beim Aufsetzen in Brasilien")
		if tick in [95,96,97,173,174,175,176]:
			check(flight.tyres_clear() and flight.jump<0,"Freie Reifen im Rückprall bei Schritt %d" % tick)
		if tick==94:
			check(flight.jump<0 and absf(flight.bounce_rate+4.011118)<0.001,"Erster Kontakt in Brasilien")
		if tick in [98,177]:
			check(flight.jump==Flight.CREST and flight.elapsed==0,"Rückprall wird zum freien Flug")
			check(is_equal_approx(flight.display_clearance(node.position.y),Flight.CLEARANCE),
					"Kein Zurückziehen der Räder beim Übergang in den Flug")
		if tick>=94:
			peak = maxf(peak,node.position.y)
		if tick==172:
			var error := node.position.distance_to(Vector3(142.94929*axis,-13.343,-118.54506))
			print("Brasilien | zweiter Kontakt ",error," m | Scheitel ",peak)
			check(flight.jump<0 and absf(flight.bounce_rate+2.317776)<0.001,"Zweiter Kontakt am Gefälle")
			check(error<0.08 and absf(peak+6.274)<0.01,"Flug zwischen den beiden Kontakten")
	var delta := node.position.distance_to(Vector3(142.753*axis,-13.087,-112.964))
	print("Brasilien | zweiter Rückprall ",delta," m")
	check(flight.jump==Flight.CREST and delta<0.08,"Zweiter Rückprall am Gefälle")

func player_jump(model: int, from: Vector3, flight: Flight, landing := Vector3.INF) -> Vector3:
	var previous := drive.model
	# Replay the same jump with the player controller at its actual 120 Hz.
	drive.spawn(3+model)
	drive.restore()
	var car := drive.car
	drive.takeoff = from+Vector3.UP*car.height
	car.reset_at(drive.takeoff)
	car.freeze = true
	var crest := flight.jump==Flight.CREST
	drive.jump = flight.jump
	drive.upper_deck = not crest
	drive.elapsed_time = 0
	drive.flight_hits = 0
	drive.flight_path = Vector3.ZERO
	drive.drop = flight.drop
	drive.flight_velocity = flight.velocity
	car.flight.start(flight.yaw,flight.spin,flight.pitch,flight.bank,crest)
	for tick in 240:
		drive._fly(1.0/120)
		if drive.jump<0:
			break
	if landing.is_finite():
		var delta := (car.position-Vector3.UP*car.height).distance_to(landing)
		print("Spielersprung Modell ",model," | ",drive.flight_hits," Kontakte | Abstand ",delta)
		check(delta<2 and drive.flight_hits>0,"Landepunkt nach Flugkontakt mit 120 Hz")
	check(drive.jump<0 and not car.freeze and car.systems.landings==int(not crest)
			and car.systems.wreck_reason.is_empty(),"Spieler landet")
	var offset := car.height if car.flight.landed_on_grid else car.height/car.basis.y.y
	var point := car.position-Vector3.UP*offset
	drive.spawn(previous)
	drive.car.hide()
	drive.car.freeze = true
	return point

# Godot rival_clock, Brazil, seed 2604. The road rises through the
# free arc before the car reaches its apex. Waiting for descent missed it.
func uphill(field: Field, mirror: bool) -> void:
	var axis := -1.0 if mirror else 1.0
	var node := field.cars[3]
	var flight := field.effects[3].flight
	node.position = Vector3(143.4896*axis,-16.04082,-86.3592)
	flight.launch(Flight.CREST,node,Vector3(-3.161693*axis,0,74.78111),-3.844998,
			3.099339*axis,0.295002,-0.003923*axis)
	var player := player_jump(field.models[3],node.position,flight)
	var outcome := flight.fly(drive.level,node,0.5)
	print("Brasilien | Gegensteigung | Schritt ",flight.elapsed/Flight.STEP," | Abstand ",player.distance_to(node.position))
	check(outcome==Flight.LANDED and flight.drop+Flight.GRAVITY*flight.elapsed/Flight.STEP<0,"Aufsetzen vor dem Scheitel")
	check(absf(flight.elapsed/Flight.STEP-15)<0.001 and node.position.distance_to(player)<0.001,"Bodenkontakt am Gegenhang")
	check(flight.uphill_contact(node.position.y-0.01,flight.elapsed),"Kontakt auf durchgehender Straße")
	flight.codes[0] = 10
	check(not flight.uphill_contact(node.position.y-0.01,flight.elapsed),"Kein Anheben auf eine Brücke")
	flight.codes[0] = -1
	check(not flight.uphill_contact(node.position.y-0.01,flight.elapsed),"Kein Anheben an einer offenen Kante")
	flight.clear()

# Godot rival_clock, Brazil, seed 2604. All five flights used to end
# one to four steps early, eight metres below the far ramp marker.
func fast_downhill(field: Field, mirror: bool) -> void:
	var axis := -1.0 if mirror else 1.0
	var launches := [
		[148.7405,14.16274,-194.2935,-3.317928,87.56714,0.455385,3.103721,0.043563,-0.105392,0.0],
		[149.2899,14.30048,-195.0211,-2.739312,72.23479,-0.089600,3.103688,0.038955,-0.103305,0.0],
		[148.8796,14.22196,-194.8450,-3.515248,82.22400,0.140570,3.098867,0.042377,-0.104642,0.070939],
		[148.6779,13.98042,-195.2857,-2.397315,72.97376,2.134226,3.108753,0.081273,-0.098335,0.0],
		[148.7453,14.20052,-195.5468,-2.609950,74.91525,0.206976,3.106768,0.045444,-0.103921,0.063611]]
	for slot in range(1,6):
		var a: Array = launches[slot-1]
		var node := field.cars[slot]
		var flight := field.effects[slot].flight
		node.position = Vector3(axis*a[0],a[1],a[2])
		flight.launch(0,node,Vector3(axis*a[3],0,a[4]),a[5],axis*a[6],a[7],axis*a[8],axis*a[9])
		var player := player_jump(field.models[slot],node.position,flight)
		var result := flight.fly(drive.level,node,2.0)
		var gap := node.position.distance_to(player)
		print("Brasilien | Wagen ",slot," | Spiegel ",mirror," | Abstand ",gap)
		check(result==Flight.LANDED and node.position.y<drive.level.landings[0].y-8,"Landung im unteren Gefälle")
		check(gap<0.001,"Gleicher Aufsetzpunkt im Gefälle")
		flight.clear()

# Moosejaw Falls, first ramp. Reconstruct the initial velocities and
# tilt from the unobstructed part of each Windows flight. Check against
# later samples, including the rail hits high above the ordinary road.
func long_jump(field: Field, slot: int, mirror: bool) -> void:
	var axis := -1.0 if mirror else 1.0
	var node := field.cars[slot]
	var flight := field.effects[slot].flight
	var landing: Vector3
	var samples := {}
	if slot==4:
		node.position = Vector3(-34.267314*axis,6.471389,162.643846)
		flight.launch(0,node,Vector3(-63.298731*axis,0,67.374025),-0.047879,
				2.37898038*axis,0.108932,-0.09651*axis,-0.60427459*axis)
		samples[43] = [Vector3(-69.141488,2.541423,200.412071),2.018094,-5.32709]
		samples[49] = [Vector3(-74.146220,1.375656,201.847484),1.574170,-3.44507]
		samples[71] = [Vector3(-93.023868,-4.192424,201.972884),0.570206,0.06097]
		samples[73] = [Vector3(-94.598380,-4.799413,201.328174),0.571899,0.06097]
		landing = Vector3(-96.19663*axis,-4.950433,200.651741)
	else:
		node.position = Vector3(-34.06714*axis,6.476229,162.133199)
		flight.launch(0,node,Vector3(-57.449116*axis,0,60.863425),-0.210848,
				2.39067588*axis,0.112764,-0.082924*axis,0.4053142*axis)
		samples[48] = [Vector3(-70.304740,1.749564,198.413604),2.589939,-4.70283]
		landing = Vector3(-88.238979*axis,-4.413013,201.826177)
	var player := player_jump(field.models[slot],node.position,flight,landing)
	var outcome := Flight.FLYING
	for tick in range(1,100):
		outcome = flight.fly(drive.level,node,Flight.STEP)
		if tick in samples and not mirror:
			var sample: Array = samples[tick]
			var delta := node.position.distance_to(sample[0])
			print("Flugkontakt ",slot," / ",tick," | Abstand ",delta," | Drehung ",flight.spin)
			check(delta<0.001 and absf(node.rotation.y-sample[1])<0.001,"Position am Bandentreffer")
			check(absf(flight.spin-sample[2])<0.001,"Drehrate nach dem Bandentreffer")
		if outcome!=Flight.FLYING:
			break
	print("Weitsprung ",slot," | Spiegel ",mirror," | Abstand ",node.position.distance_to(landing))
	check(outcome==Flight.LANDED and flight.rail_side!=0,"Hinter dem Sprung an der Bande abgleiten")
	check(node.position.distance_to(player)<0.001,"Gleicher Aufsetzpunkt bei 72 und 120 Hz")
	if not mirror:
		check(node.position.distance_to(landing)<1,"Erster gemessener Bodenpunkt nach dem Bandentreffer")
		if slot==2:
			check(node.position.distance_to(landing)<0.001,"Aufsetzen nach dem ersten Bandentreffer")
		else:
			# The next recorded point is tick 75, one step into the rebound.
			check(is_equal_approx(flight.elapsed/Flight.STEP,74),"Aufsetzen in Schritt 74")
			flight.touchdown(node.position.y,flight.drop+74*flight.GRAVITY)
			var height := flight.bounce(-5.092056,flight.STEP)
			check(absf(height-landing.y)<0.001,"Erster Rückprall nach drei Bandentreffern")
	flight.clear()

# Give the car a sideways impulse and a distinct body angle on the ramp.
func drifting_launch(field: Field, road: Line.Road, j: int, start: float) -> void:
	var node := field.cars[1]
	var effect := field.effects[1]
	var flight := effect.flight
	flight.clear()
	field.progress[1] = field.line.move(start,-12,road.bit)
	field.speed[1] = 50
	field.lateral[1] = 3*field.motion_scale
	field.bodies[1].spin = -0.3
	field.lane[1] = 0
	effect.mask = road.bit
	effect.yaw_offset = -0.09
	field.travel(1,0)
	for tick in 36:
		var prior := node.position
		field.lane[1] += field.lateral[1]*Flight.STEP
		field.travel(1,field.speed[1]*field.motion_scale*Flight.STEP)
		var heading := node.rotation.y
		var axes := field._road_pose(1).basis
		var expected := -axes.z.slide(Vector3.UP).normalized()*50+axes.x*3
		field._run_up(1,drive.level,prior,Flight.STEP)
		if flight.jump>=0:
			check(flight.jump==road.ramps[j],"Passende Rampe im Drift")
			check(flight.velocity.distance_to(expected)<0.001,"Seitwärtsgeschwindigkeit am Absprung")
			check(absf(flight.yaw-heading)<0.001 and absf(flight.spin+0.3)<0.001,"Ausrichtung am Absprung")
			return
	check(false,"Absprung im Drift")

# Two consecutive SRF heights per Windows update from the approach
# under the overpass in Canada. Rates are positive down, in map units.
func measured_crest() -> void:
	var sensor := Flight.new()
	sensor.elevations = PackedFloat64Array([7,7,1,1])
	sensor.codes = PackedInt32Array([10,11,20,21])
	check(is_nan(sensor.hill_mean()),"Brücke und untere Straße getrennt halten")
	sensor.hill_step(0,190)
	sensor.hill_step(0.1,190)
	sensor.hill_step(0.1,190,true)
	check(absf(sensor.hill_lift()-(0.1-Flight.GRAVITY*Flight.UNIT))<0.00001,
			"Kleinere Messfläche erhält die Aufwärtsbewegung")
	sensor.hill_step(0.3,190,true)
	check(sensor.hill_rate==0 and sensor.hill_lift()==0,"Kein Impuls durch den Wechsel der Messfläche")
	sensor.reset_hill()
	check(not sensor.hill_step(0,190),"Erster Bodenkontakt")
	check(not sensor.hill_step(-2,190),"Kein Absprung beim Ebenenwechsel")
	check(not sensor.hill_step(NAN,190) and not sensor.hill_step(0,190),"Keine Höhe aus einer Lücke")
	sensor.reset_hill()
	var heights := [-229.6161,-228.164,-225.6562,-223.0553,-220.4847,-217.944,-215.097,-211.3926,
			-207.724,-203.8659,-200.0307,-196.2072,-192.3949,-188.9243,-185.4453,-181.9536,
			-178.4507,-176.9282,-176.2106,-175.8854,-175.4489,-174.9935,-174.5352,-176.4587,
			-178.8445,-181.2284]
	for tick in heights.size():
		var airborne := sensor.hill_step(heights[tick]*Flight.UNIT,193)
		check(airborne==(tick==heights.size()-1),"Abhebezeit unter der Brücke")
	print("Kuppe unter der Brücke | Höhe ",sensor.hill_y," | Fallrate ",sensor.hill_rate)
	check(absf(sensor.hill_rate+1.7028281)<0.001 and absf(sensor.hill_y+3.2744308)<0.001,"Zustand am Absprung")

func replay_hill(field: Field, slot: int, mirror: bool) -> void:
	var node := field.cars[slot]
	var flight := field.effects[slot].flight
	var axis := -1.0 if mirror else 1.0
	var last: Vector3
	var first: Vector3
	var ticks: int
	if slot==2:
		node.position = Vector3(-114.878024*axis,-3.274431,8.541909)
		flight.launch(Flight.CREST,node,Vector3(51.515071*axis,0,14.733463),-1.702828,
			-1.849361*axis,0.145023,0.026682*axis,0.259391*axis)
		ticks = 31
		last = Vector3(-94.235368*axis,-4.24909,14.726709)
		first = Vector3(-92.948246*axis,-4.291024,15.111284)
	else:
		node.position = Vector3(-105.893362*axis,6.25946,99.637669)
		flight.launch(Flight.CREST,node,Vector3(-2.072056*axis,0,-52.402063),-2.239084,
			0.039523*axis,-0.022649,-0.002706*axis)
		ticks = 36
		last = Vector3(-106.907824*axis,5.155007,74.454275)
		first = Vector3(-106.964222*axis,5.149321,73.092058)
	var outcome := Flight.FLYING
	for step in ticks:
		outcome = flight.fly(drive.level,node,Flight.STEP)
		if outcome!=Flight.FLYING:
			break
	print("Kuppe ",slot," | Ende Flug ",flight.elapsed/Flight.STEP," | Abstand ",node.position.distance_to(last))
	check(outcome==Flight.FLYING and node.position.distance_to(last)<0.01,"Letzte Flugmessung")
	for step in 2:
		if outcome==Flight.FLYING:
			outcome = flight.fly(drive.level,node,Flight.STEP)
	print("Kuppe ",slot," | Boden ",flight.elapsed/Flight.STEP," | Abstand ",node.position.distance_to(first))
	check(outcome==Flight.LANDED and node.position.distance_to(first)<0.8,"Bodenkontakt an der Kuppe")
	flight.clear()

func attempt(field: Field, road: Line.Road, j: int, speed: float, dt: float) -> void:
	var level := drive.level
	var node := field.cars[1]
	var effect := field.effects[1]
	var flight := effect.flight
	var k: int = road.ramps[j]
	var lip := level.lips[k]
	var edge := Geometry3D.get_closest_point_to_segment(lip,road.points[j],road.points[j+1])
	var start := road.lengths[j]+road.points[j].distance_to(edge)*road.scale
	var name := "%s/%s %.0f m/s" % [drive.index,k,speed]
	if drive.index==0 and k==0 and speed>40 and dt<0.01:
		drifting_launch(field,road,j,start)
	flight.clear()
	field.progress[1] = field.line.move(start,-15,road.bit)
	field.speed[1] = speed
	field.lateral[1] = 0
	field.bodies[1].spin = 0
	effect.yaw_offset = 0
	effect.returning = null
	field.lane[1] = 0
	effect.mask = road.bit
	node.show()
	field.travel(1,0)
	for tick in ceili(26/(speed*dt)):
		var prior := node.position
		field.travel(1,speed*dt*field.motion_scale)
		field._run_up(1,level,prior,dt)
		if flight.jump>=0:
			break
	check(flight.jump==k,"Absprung "+name)
	if flight.jump<0:
		return
	var launch := node.position
	if effect.driver:
		effect.driver.turbo.charge = 10
		effect.driver.turbo.active = false
		effect.driver.turbo.phase = 0
	var t := 0
	while flight.jump>=0 and t*dt<3:
		field._air_step(1,level,dt)
		if effect.driver and not effect.returning:
			field._command(1,dt,false,level,drive.car,2)
		t += 1
		if effect.driver and t==10:
			var driver := effect.driver
			var cycles := floori(t*dt*Field.Driver.Turbo.RATE+1e-8)
			check(is_equal_approx(driver.turbo.charge,10+cycles*driver.motor.refill_rate()/Field.Driver.Turbo.RATE),
				"KI lädt im Flug "+name)
		if not folder.is_empty() and t==40 and dt<0.01 and speed>40:
			await picture(field,"gegner-%d-%d" % [drive.index,k])
	check(flight.jump<0,"Flugende "+name)
	print(name," | ", "Landung" if node.visible else "Absturz"," | ",snappedf(t*dt,0.01),
		" s | ",snappedf(launch.distance_to(node.position),0.1)," m | Versatz ",snappedf(flight.offset.length(),0.1))
	if speed>40:
		check(node.visible and flight.recovery>0,"Schnelle Landung "+name)
		check(field.progress[1]>road.lengths[j+1],"Landetor "+name)
		var at := node.position
		field.travel(1,0)
		check(node.position.distance_to(at)<0.001,"Stetige Rückkehr "+name)
	else:
		check(not node.visible and effect.returning!=null,"Zu kurz "+name)
		if not folder.is_empty() and drive.index==0 and k==1 and dt<0.01:
			await picture(field,"gegner-explosion")
		var target := level.recovery_ids[road.sector(j)]
		check(effect.returning!=null and effect.returning.target==target,"Ziel ab Absprung "+name)
		for tick in ceili(3.2/dt):
			field.advance(dt,level,drive.car,2,false)
			if not effect.returning:
				break
		check(node.visible and flight.jump<0 and field.guard[1]>0,"Wieder im Rennen "+name)
		check(field.progress[1]>road.lengths[j+1] and effect.mask==road.bit,"Rückkehr auf eigenem Weg "+name)
		check(node.position.distance_to(level.centers[target])<3,"Sichere Position "+name)
	count += 1

func picture(field: Field, label: String) -> void:
	var node := field.cars[1]
	var path := field.effects[1].returning
	if path:
		path.elapsed = 0.25
	drive.race.field = field
	drive.race.state = drive.race.RUNNING
	drive.race.time = 10
	drive.race.queue_redraw()
	drive.set_physics_process(false)
	drive.set_process(false)
	drive.hud.racing = true
	var driver := node.position
	if not node.visible:
		driver = drive.level.lips[1]
	drive.hud.marker = drive.hud.project(driver)
	drive.hud.queue_redraw()
	drive.level.paint.set_shader_parameter("driver",driver)
	drive.camera.position = driver+Vector3(8,15,8)
	drive.camera.look_at(node.position)
	drive.camera.reset_physics_interpolation()
	node.reset_physics_interpolation()
	await process_frame
	await process_frame
	capture(label)
	drive.set_process(true)
	drive.set_physics_process(true)
	if path:
		path.elapsed = 0
	drive.race.field = null
	drive.race.state = drive.race.FREE

func collisions(field: Field) -> void:
	var car := drive.car
	var node := field.cars[1]
	var flight := field.effects[1].flight
	node.transform = Transform3D(Basis.IDENTITY,Vector3(10,45,20))
	flight.launch(1,node,Vector3.FORWARD*35,1,0,0,0)
	var reach := field.bodies[1].hull.end.z-field.bodies[0].hull.position.z
	car.show()
	car.transform = Transform3D(Basis.IDENTITY,node.position+Vector3(0,car.height,reach-0.2))
	var speed := field._collide(car,Vector3.FORWARD*50)
	check(speed.length()<50 and flight.velocity.length()>35,"Impuls in der Luft")
	check(node.position.y==45 and absf(car.position.y-45-car.height)<0.001,"Kontakthöhe")
	drive.weather.strike(node.position)
	field.effects[1].braking = true
	drive.trails.last[4] = node.position
	field.hazards(drive.level,drive.weather,drive.trails,4)
	check(field.effects[1].airtime==0 and not drive.trails.last.has(4),"Kein Salto oder Gummi in der Luft")
	car.hide()
	flight.clear()

func run() -> void:
	measured_crest()
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	for track in 7:
		for mirror in [false,true]:
			drive.choose(track,mirror)
			await physics_frame
			await physics_frame
			var field := Field.new()
			field.setup(drive.level,drive.fleet,5,false,2)
			drive.car.hide()
			drive.car.freeze = true
			field.order.assign([0,1])
			for i in range(2,6):
				field.cars[i].hide()
			if track==0:
				driven_crests(mirror)
				crossing_entry(mirror)
				crossing_commands(mirror)
				rebound_contacts(mirror)
				collisions(field)
				turning_landing(field,mirror)
				long_jump(field,2,mirror)
				long_jump(field,4,mirror)
				replay_hill(field,2,mirror)
				replay_hill(field,3,mirror)
			if track==5:
				lateral_takeoff(mirror)
			if track<2:
				replay(field,track,mirror)
			if track==3:
				if not mirror:
					rainforest_steps()
				downhill(mirror)
				fast_downhill(field,mirror)
				uphill(field,mirror)
			for road in field.line.roads:
				for j in road.ramps:
					for dt in [1.0/120,1.0/30]:
						await attempt(field,road,j,50.0,dt)
						await attempt(field,road,j,22.0,dt)
	await volcano_runs()
	check(count==88,"Elf Sprünge, beide Richtungen, zwei Tempi und zwei Taktraten")
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("KI-Sprünge ",count," | Fehler ",failures)
	quit(0 if failures==0 else 1)
