extends "res://tests/course.gd"
## Follow the imported racing line using the normal controls, never changing
## the car's pose after the start. The first Canadian hill used to launch
## the bus through a wall. Real crest flights must keep road barriers.
const Contact = preload("../tracks/contact.gd")
const Drive = preload("../tracks/drive.gd")
const Fleet = preload("../tracks/fleet.gd")
const Field = preload("../tracks/field.gd")
var drive: Drive

# SceneTree.physics_frame precedes Drive._physics_process. Measure the
# rendered parts only after the new chassis and wheel poses agree.
class PoseProbe extends Node:
	signal ready_to_sample
	var progress := 0.0
	var last_grade := Vector2.INF
	var peak := 0.0
	var lowest := INF
	var clear_ticks := 0

	func _physics_process(_dt: float) -> void:
		ready_to_sample.emit()


# School Bus before the Canadian waterfall, still on ordinary road.
# Heading, grade, engine velocity and one measured 72 Hz displacement.
func slope() -> void:
	var yaw := 1.5*PI-2.0995869
	var grade := Vector2(-0.283409764,0.104445492)
	var velocity := Vector3(-14.059773864,0,24.062767928)
	var scale := Drive.Flight.projection(Vector3.FORWARD.rotated(Vector3.UP,yaw),grade)
	var measured := Vector3(-0.186040475,0,0.313074453)
	check((velocity*scale*Drive.TRAVEL*Drive.STEP).distance_to(measured)<0.000001,"Weg auf der Steigung")

	drive.spawn(8)
	await physics_frame
	drive.restore()
	var car := drive.car
	var point := Vector3(25.272208,0,94.81604)
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*15,point-Vector3.UP*8,1)
	var hit := drive.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(),"Straße vor dem Wasserfall")
	if hit.is_empty():
		return
	drive.place_on_road(hit.position,hit.normal,yaw,velocity.length())
	car.linear_velocity = velocity*Drive.TRAVEL
	car.handling.grade = grade
	car.handling.select_class(0)
	car.angular_velocity.y = 0.1477073
	# Estimate the initial steering angle from the recorded spin.
	car.handling.lock_angle = -car.angular_velocity.y*car.handling.steering_length/27.8730041
	car.handling.gear = 1
	car.handling.pull = 0.3805958
	pedals(1,0,0)
	var worst := 0.0
	for tick in 20:
		var prior := car.position
		await physics_frame
		check(car.contacts==4 and car.flight.ramp<0,"Steigung ohne Schanze")
		var forward := -car.basis.z.slide(Vector3.UP).normalized()
		var delta := (car.position-prior).slide(Vector3.UP)
		var flat := car.linear_velocity.slide(Vector3.UP)/Engine.physics_ticks_per_second
		# Compare the two end-velocity sums on each horizontal axis.
		var dv := (car.linear_velocity-car.before_velocity).slide(Vector3.UP)
		var expected := flat+0.5*(Drive.STEP-1.0/Engine.physics_ticks_per_second)*dv
		expected *= Drive.Flight.projection(forward,car.handling.grade)
		worst = maxf(worst,delta.distance_to(expected))
		check(delta.distance_to(flat)>0.005,"Steigung verkürzt die Strecke")
		# Six and twelve Windows steps coincide with 10 and 20 Jolt ticks.
		if tick==9 or tick==19:
			var target := Vector2(24.1658648,96.6930387) if tick==9 else Vector2(23.0826772,98.549467)
			var error := Vector2(car.position.x,car.position.z).distance_to(target)
			print("Schulbus | Schritt ",tick+1," | Abstand zur Messfahrt ",error," m")
			check(error<0.03,"Anfahrt vor dem Wasserfall")
	pedals(0,0,0)
	print("Spieler | Steigung | größte Wegabweichung ",worst," m")
	check(worst<0.00002,"Motortempo nach der Wegprojektion")

	# Isolate one driven rival on the straight with the same slope input.
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	var effect := field.effects[1]
	var node := field.cars[1]
	var before := node.position
	effect.driver.motor.grade = grade
	field.speed[1] = 28
	field._move_ground(1,Field.STEP,drive.level)
	field._command(1,Field.STEP,false,drive.level,car,2)
	var axes := field._road_pose(1).basis
	var facing := -node.basis.z.slide(Vector3.UP).normalized()
	var along := -axes.z.slide(Vector3.UP).normalized()
	var v := along*field.speed[1]+axes.x*field.lateral[1]/field.motion_scale
	var path := (node.position-before).slide(Vector3.UP)
	var plain := v.slide(Vector3.UP)*field.motion_scale*Field.STEP
	var projected := plain*Drive.Flight.projection(facing,grade)
	check(path.distance_to(plain)>0.001 and path.distance_to(projected)<0.00002,
			"Weg des Gegners auf der Steigung")


# Japan, Vegas in Windows slot 1, 26.573 to 26.741 s. Each pair of preceding
# and current road means spans two 72 Hz steps. No full flight flag.
func short_hop() -> void:
	var sensor := Drive.Flight.new()
	var unit := Drive.Flight.UNIT
	sensor.hill_ground = -190.0050475*unit
	sensor.hill_y = -176.2802312*unit
	sensor.hill_rate = -1.3858869
	sensor.codes.fill(0)
	sensor.rail_kmh = 188.24
	for row in [
		[-188.7964156,-187.5907085,13.4822511],
		[-186.3879867,-185.1880336,12.4513499],
		[-183.9971182,-182.4834763,10.3185663],
		[-181.1311499,-179.6950564,7.3019201],
		[-178.0009208,-176.3075220,2.8861594],
		[-174.6150183,-172.9235604,0.0]]:
		for k in 2:
			var prior := sensor.hill_lift()
			sensor.elevations.fill(row[k]*unit)
			sensor.ride_height(true,1,sensor.hill_y)
			check(absf(sensor.ride_lift(0.5)-(prior+sensor.hill_lift())*0.5)<0.00001,"Zwischenbild der Bodenwelle")
		check(absf(sensor.ride_lift(1)/unit-row[2])<0.0001,"Abstand zur Fahrbahn im kurzen Flug")
		check(sensor.tyres_clear()==(row[2]>0) and sensor.hill_lift()<sensor.CLEARANCE,"Kurzer Flug und Radkontakt")
	sensor.reset_hill()
	check(sensor.ride_lift(0.25)==0,"Keine Resthöhe nach dem Zurücksetzen")

# Japan. Restart the Vegas in a short hop and the Banana on the ramp.
# The measured horizontal displacements already include grade projection.
# Compare the underside and its velocity after six and twelve source steps.
const JAPAN := [
	{slot=9, at=Vector3(-73.944507,-3.701885,-138.110929), yaw=0.84694497, spin=-0.35441588,
		v=Vector3(-38.382994,0,-33.933225), grade=Vector2(-0.07674424,0.05417515), kmh=188.242227,
		ground=-3.990106, rate=-1.385887, samples=[Vector2(-3.615463,0.281061),Vector2(-3.631395,2.557484)]},
	{slot=1, at=Vector3(-55.516525,-1.677793,-31.809245), yaw=-0.00517906, spin=-0.04801883,
		v=Vector3(0.283801,0,-54.755673), grade=Vector2(-0.03145547,0.01085655), kmh=201.420538,
		ground=-1.677793, rate=-0.543953, samples=[Vector2(-1.611489,0),Vector2(-1.574248,0.991822)]}
]

func japan() -> void:
	check(drive.choose(6),"Japan")
	var original := Engine.physics_ticks_per_second
	for hz: int in [72,120]:
		Engine.physics_ticks_per_second = hz
		await process_frame
		await process_frame
		for row: Dictionary in JAPAN:
			drive.spawn(3+row.slot)
			await physics_frame
			drive.restore()
			var car := drive.car
			var point: Vector3 = row.at
			var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*1.5,point-Vector3.UP*2,1)
			var hit := drive.get_world_3d().direct_space_state.intersect_ray(ray)
			check(not hit.is_empty(),"Fahrbahn in Japan")
			if hit.is_empty():
				continue
			car.reset_at(point+Vector3.UP*car.height,row.kmh/3.6,row.yaw)
			car.basis = Drive.Flight.landing_basis(row.yaw,hit.normal)
			car.angular_velocity.y = row.spin
			car.handling.grade = row.grade
			car.handling.select_class(2)
			car.handling.lock_angle = -row.spin*car.handling.steering_length/(row.kmh/3.6)
			car.handling.gear = 2
			car.handling.pull = 0.4
			car.flight.next_footprint_kmh = row.kmh
			car.flight.hill_rate = row.rate
			car.flight.hill_ground = row.ground
			car.flight.hill_y = point.y
			car.flight.hill_compact = car.flight.measure(point+Vector3.UP*(5*Drive.UNIT),row.yaw,1+row.kmh/220)
			var forward := Vector3.FORWARD.rotated(Vector3.UP,row.yaw)
			car.linear_velocity = row.v/Drive.Flight.projection(forward,row.grade)
			car.linear_velocity.y = -row.rate*Drive.UNIT/Drive.STEP
			car.contacts = 4
			pedals(1,0,0)
			var peak := 0.0
			for sample: Vector2 in row.samples:
				for tick in range(hz/12):
					await physics_frame
					peak = maxf(peak,car.flight.ride_lift(car.handling.road_phase))
				var dy := absf(car.position.y-car.height-sample.x)
				var dv := absf(car.linear_velocity.y-sample.y)
				print("Japan | ",Fleet.NAMES[row.slot]," | ",hz," Hz | Höhe ",dy," m | Tempo vertikal ",dv," m/s")
				check(drive.jump<0 and dy<0.004 and dv<0.05,"Höhe und Fallrate in Japan")
			check(peak>0.01 and not car.flight.tyres_clear(),"Kurzes Abheben und Aufsetzen in Japan")
			pedals(0,0,0)
	Engine.physics_ticks_per_second = original

# Compare all four visible treads with independent mesh rays. The
# road shader stretches heights around the underside of the player.
func check_treads(slot: int) -> void:
	var car := drive.car
	var base := car.position.y-car.height
	var space := drive.get_world_3d().direct_space_state
	for k in 4:
		var bottom := drive.fleet.meshes[slot*5+k+1].get_aabb().position.y
		var foot := car.rims[k].global_transform*(Vector3.UP*bottom)
		var ray := PhysicsRayQueryParameters3D.create(foot+Vector3.UP*3,foot-Vector3.UP*3,1)
		var hit := space.intersect_ray(ray)
		check(not hit.is_empty() and foot.y-base-(hit.position.y-base)*0.045/Drive.UNIT>0.02,
				"Freie Lauffläche an der Kuppe bei 420 m, Rad "+str(k))

# Independent of the alignment grid. Test each rendered tyre, including
# both rear axles of the truck, against the projected road mesh.
func rain_clearance() -> float:
	var car := drive.car
	var base := car.position.y-car.height
	var space := drive.get_world_3d().direct_space_state
	var lowest := INF
	for rim in car.rims:
		for wheel: MeshInstance3D in ([rim] if rim is MeshInstance3D else rim.get_children()):
			var foot := wheel.global_transform*(Vector3.UP*wheel.mesh.get_aabb().position.y)
			var ray := PhysicsRayQueryParameters3D.create(foot+Vector3.UP*3,foot-Vector3.UP*3,1)
			var hit := space.intersect_ray(ray)
			if not hit.is_empty():
				var road: float = base+(hit.position.y-base)*drive.camera.UNIT/drive.camera.MAP_Y
				lowest = minf(lowest,foot.y-road)
	return lowest

func steer_to_line(progress: float) -> float:
	var car := drive.car
	var line := drive.free_line
	var speed := car.linear_velocity.slide(Vector3.UP).length()
	var target := (line.at(progress+clampf(speed*0.48,8,24))-car.position).slide(Vector3.UP)
	var error := (-car.basis.z.slide(Vector3.UP)).signed_angle_to(target,Vector3.UP)
	pedals(1,0,clampf(-error*3.1+car.angular_velocity.y*0.17,-1,1))
	return speed

func sample_pose(probe: PoseProbe, slot: int) -> void:
	var car := drive.car
	var progress := probe.progress
	if progress>=480 and progress<560:
		probe.lowest = minf(probe.lowest,rain_clearance())
		var pose := car.shell.global_basis.orthonormalized().get_euler()
		var grade := Vector2(pose.x,pose.z)
		if probe.last_grade.is_finite():
			probe.peak = maxf(probe.peak,rad_to_deg(grade.distance_to(probe.last_grade)))
		probe.last_grade = grade
	if slot==5 and progress>415 and progress<435 and drive.jump<0 and car.flight.hill_lift()>0.1:
		check_treads(slot)
		probe.clear_ticks += 1

func trial(slot: int, distance: float, boost_at := 0.0) -> void:
	var turbo := boost_at>0
	drive.safe = 0
	drive.spawn(3+slot)
	var car := drive.car
	var line := drive.free_line
	var name: String = Fleet.NAMES[slot]
	for i in 100:
		await physics_frame
	var progress := 0.0
	var longest := 0
	var probe := PoseProbe.new()
	probe.process_physics_priority = drive.process_physics_priority+1
	probe.ready_to_sample.connect(sample_pose.bind(probe,slot))
	drive.add_child(probe)
	var unsupported := 0
	var elapsed := 0
	var summit_speed := 0.0
	var hills := 0
	var hill_hits := 0
	var flying := false
	var returned := false
	for tick in 9600:
		elapsed = tick
		if car.systems.explosions:
			break
		if tick%4 == 0:
			progress = line.project(car.position,progress)
			if progress >= distance:
				break
			var speed := steer_to_line(progress)
			if progress > 125 and progress < 150:
				summit_speed = maxf(summit_speed,speed)
			if turbo and progress >= boost_at and progress < boost_at+10:
				Input.action_press("boost")
			else:
				Input.action_release("boost")
		probe.progress = progress
		await physics_frame
		if drive.jump==Drive.Flight.CREST:
			if not flying:
				hills += 1
			flying = true
			hill_hits = maxi(hill_hits,drive.flight_hits)
			check(car.freeze and car.contacts==0 and not drive.upper_deck,"Kuppenflug "+name)
		elif flying:
			flying = false
			if drive.jump<0 and car.visible and not car.freeze and not car.systems.wrecked:
				returned = true
		unsupported = unsupported+1 if drive.jump < 0 and car.contacts<2 else 0
		longest = maxi(longest,unsupported)
	pedals(0,0,0)
	Input.action_release("boost")
	print(name," | m ",roundi(progress)," | s ",snappedf(elapsed/120.0,0.01),
		" | Kuppe km/h ",roundi(summit_speed*3.6)," | ohne Halt (Ticks) ",longest,
		" | Explosionen ",car.systems.explosions," | Rampen ",car.systems.jumps," | Kuppen ",hills," | Bande im Flug ",hill_hits)
	check(progress>=distance and car.systems.explosions==0,name+" Strecke")
	check(summit_speed>35 and longest<=10,name+" Bodenkontakt")
	if turbo:
		check(car.systems.launches==1,name+" Turbo")
		check(hills>0 and returned,"Mit Turbo über die Kuppe und wieder landen")
		if boost_at==106:
			check(hill_hits>0,"An der Bande im Flug abprallen")
		else:
			check(car.systems.impacts>0,"Bandenkontakt auf der Fahrbahn")
		if boost_at in [96,97,108]:
			check(longest<=2,"Radkontakt beim Querrutschen nach dem zweiten Stoß")
		check(car.systems.jumps==0 and car.systems.landings==0,"Kuppen zählen nicht als Rampen")
	var clear_ticks := probe.clear_ticks
	var peak := probe.peak
	var lowest := probe.lowest
	probe.set_physics_process(false)
	probe.queue_free()
	if distance>=560:
		print(name," | Beginn des Regens | größte Winkeländerung ° ",peak," | Mindestabstand m ",lowest)
		check(is_finite(lowest) and lowest> -0.01,name+" Reifen am Regenbeginn")
		check(peak>0 and peak<(1.6 if slot==5 else 4.5),name+" gedämpfte Neigung am Regenbeginn")
	if distance>=line.length:
		check(clear_ticks>=10,"Bus hebt an der Bodenwelle sichtbar ab")
		check(hills>0 and returned,"Kuppen auf der Runde")
		check(car.systems.jumps==2 and car.systems.landings==2,"Beide Rampen")

# School Bus, slot 0. Start each short run with the recorded suspension
# state. Use full throttle and an estimated initial pull and steering lock.
# Heights are underside coordinates at common boundaries of both clocks.
const RUNS := [
	{at=Vector3(-9.750381,-1.195246,-188.359256), yaw=1.72657444, spin=0.49850334,
		v=Vector3(-29.976072,0,21.74944), grade=Vector2(0.144967,-0.374842), kmh=116.075505,
		ground=-1.195246, rate=0.0, compact=false, release=-1, heights={3:-1.220446,9:-1.384246}},
	{at=Vector3(-12.556528,-1.312846,-186.314465), yaw=1.73473958, spin=0.0,
		v=Vector3(-32.197301,0,21.115399), grade=Vector2(0.141839,-0.333073), kmh=124.490556,
		ground=-1.699058, rate=1.4, compact=false, release=4, heights={6:-1.577446,12:-1.993246}},
	{at=Vector3(-119.025257,-3.651602,5.575247), yaw=3.66034545, spin=0.64201487,
		v=Vector3(38.428813,0,13.777114), grade=Vector2(-0.122457,0.035723), kmh=124.375944,
		ground=-3.718243, rate=-2.611234, compact=true, release=12,
		heights={6:-3.410786,12:-3.321171,21:-3.470247}}
]

func suspension() -> void:
	var original := Engine.physics_ticks_per_second
	for hz: int in [72,120]:
		Engine.physics_ticks_per_second = hz
		# Let the current batch of fixed steps finish at its old rate.
		await process_frame
		await process_frame
		for row: Dictionary in RUNS:
			drive.spawn(8)
			await physics_frame
			drive.restore()
			var car := drive.car
			car.reset_at(row.at+Vector3.UP*car.height,row.kmh/3.6,row.yaw)
			car.linear_velocity = row.v*Drive.TRAVEL
			car.linear_velocity.y = -row.rate*Drive.UNIT/Drive.STEP
			car.angular_velocity.y = row.spin
			car.handling.grade = row.grade
			car.handling.select_class(0)
			car.handling.lock_angle = -row.spin*car.handling.steering_length/(row.kmh/3.6)
			car.handling.gear = 1
			car.handling.pull = 0.35
			car.flight.next_footprint_kmh = row.kmh
			car.flight.hill_rate = row.rate
			car.flight.hill_ground = row.ground
			car.flight.hill_y = row.at.y
			car.flight.hill_compact = row.compact
			car.contacts = 4
			pedals(1,0,0)
			var worst := 0.0
			var tick := 0
			for step: int in row.heights:
				while tick<roundi(step*hz/72.0):
					await physics_frame
					tick += 1
				if row.release>=0 and step>row.release:
					check(drive.jump==Drive.Flight.CREST,"Freier Flug an der Kuppe")
					var elapsed := drive.elapsed_time/Drive.STEP
					check(absf(elapsed-(step-row.release))<0.001,"Flugzeit ab dem Absprung")
				else:
					check(drive.jump<0 and car.contacts>=2,"Federung vor dem Abheben")
				var error := absf(car.position.y-car.height-row.heights[step])
				worst = maxf(worst,error)
				check(error<0.001,"Höhe am Messpunkt %d bei %d Hz" % [step,hz])
			print("Schulbus | ",hz," Hz | Start ",row.at," | größte Höhenabweichung ",worst," m")
			pedals(0,0,0)
		for row: Dictionary in BRIDGE:
			await bridge_approach(hz,row)
		await sideways_crest(hz)
		await spinning_landing(hz,0)
		if hz==120:
			for skip in [1,2]:
				await spinning_landing(hz,skip)
	Engine.physics_ticks_per_second = original

# Independent restart at the next Windows sample after the Enforcer
# hit. Ground acceleration in the recording reaches the tyre limit.
# Offset the first Jolt frame to test all three landing phases at 120 Hz.
func spinning_landing(hz: int, skip: int) -> void:
	drive.spawn(8)
	await physics_frame
	drive.restore()
	var car := drive.car
	var point := Vector3(12.695653,2.219345,-193.929755)
	var yaw := 0.56488353
	var sensor := car.flight
	var motor := car.handling
	drive.takeoff = point+Vector3.UP*car.height
	car.reset_at(drive.takeoff,25.148682/3.6,yaw)
	motor.select_class(2)
	motor.gear = 2
	motor.pull = 50
	motor.grade = Vector2(-0.10878,-0.22116132)
	sensor.hill_ground = point.y-0.53687
	sensor.next_footprint_kmh = 25.148682
	sensor.start(yaw,3.837068745,-0.03878028,-0.22116132,true)
	drive.drop = 1.66001795
	drive._depart(Drive.Flight.CREST,Vector3(-10.030495,0,-2.379867))
	drive._fly(Drive.STEP*skip)
	await landing_checks(hz,skip,true)

func landing_checks(hz: int, skip: int, isolated: bool) -> void:
	var car := drive.car
	var sensor := car.flight
	var motor := car.handling
	var tolerance := 0.001 if isolated or hz==72 else 0.02
	pedals(1,0,0)
	var landing := Vector3(11.071678,1.545508,-194.313026)
	var next := Vector3(10.08336,1.464556,-194.50941)
	var previous := car.position-Vector3.UP*car.height
	for tick in range(1,ceili((18-skip)*hz/72.0)+1):
		await physics_frame
		var step := skip+tick*72.0/hz
		var at := car.position-Vector3.UP*car.height
		if step<12:
			check(drive.jump==Drive.Flight.CREST,"Flug bis zum zwölften Schritt")
		elif step<12+72.0/hz-0.0001:
			var rest := (step-12)*Drive.STEP
			check(drive.jump<0 and drive.last_contact.distance_to(landing)<tolerance,"Aufsetzpunkt nach Fahrzeugtreffer")
			check(absf(sensor.landing_remainder-rest)<0.00001,"Restzeit nach dem Bodenkontakt")
			check(absf(sensor.bounce_rate-2.030009)<0.0001,"Halbierte Fallrate bei weicher Landung")
			check(absf(car.before_spin.y-3.837069)<tolerance,"Drehrate am Aufsetzpunkt")
			check((at-drive.last_contact).length()<=11*rest+0.001,"Keine doppelte Fahrt beim Aufsetzen")
			if skip==0:
				check(absf(car.rotation.y-1.204395)<tolerance,"Keine doppelte Drehung")
				check(motor.grade.distance_to(Vector2(0.08122,-0.221161))<tolerance,"Neigung am Aufsetzpunkt")
		else:
			check(car.contacts==4 and drive.jump<0,"Bodenkontakt nach dem Seitentreffer")
		if step>=18:
			var measured := at.lerp(previous,(step-18)*hz/72.0)
			var error := measured.distance_to(next)
			print("Nach der Landung | ",hz," Hz | isoliert ",isolated," | Versatz ",skip," | Abstand ",error," m")
			var limit := (0.0001 if hz==72 else 0.002) if isolated else tolerance
			check(error<limit,"Sechs Schritte mit Bodenhaftung")
		previous = at
	pedals(0,0,0)

# Section 18, immediately after the first rail contact. Gear and pedal
# are inferred from the speed changes before the car-to-car impact.
func sideways_crest(hz: int) -> void:
	drive.spawn(8)
	await physics_frame
	drive.restore()
	var car := drive.car
	var point := Vector3(14.862489,2.325190,-194.747895)
	var yaw := 0.36117655
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point-Vector3.UP*2,1)
	var hit := drive.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(),"Straße unter dem rutschenden Bus")
	if hit.is_empty():
		return
	car.reset_at(point+Vector3.UP*car.height,180.350494/3.6,yaw)
	car.basis = Drive.Flight.landing_basis(yaw,hit.normal)
	car.linear_velocity = Vector3(-15.856868,0,8.409121)*Drive.TRAVEL
	car.angular_velocity.y = 2.12735939
	car.handling.grade = Vector2(-0.154676,-0.372094)
	car.handling.select_class(2)
	car.handling.gear = 2
	car.handling.pull = -0.5
	car.flight.next_footprint_kmh = 180.350494
	car.flight.hill_rate = -1.139982
	car.flight.hill_ground = point.y-0.323756
	car.flight.hill_y = point.y
	car.flight.hill_compact = true
	car.linear_velocity.y = -car.flight.hill_rate*Drive.UNIT/Drive.STEP
	car.contacts = 4
	pedals(0.5,0,0)
	for tick in roundi(12.0*hz/72):
		await physics_frame
		if tick+1==roundi(6.0*hz/72):
			check(car.contacts>=2 and drive.jump<0,"Reifenkontakt vor der Kuppe")
			check(absf(car.position.y-car.height-2.380628)<0.001,"Höhe vor dem Abheben")
	var offset := car.position-Vector3.UP*car.height-Vector3(12.945622,2.284866,-193.729579)
	var speed_error := drive.flight_velocity.distance_to(Vector3(-10.998249,0,5.565238))
	var spin_error := absf(car.flight.spin-0.43759268)
	print("Querrutschen | ",hz," Hz | m ",offset," | m/s ",speed_error," | rad/s ",spin_error)
	check(drive.jump==Drive.Flight.CREST and absf(drive.elapsed_time/Drive.STEP-5)<0.001,
			"Sieben Schritte am Boden und fünf im Flug")
	check(absf(offset.y)<0.001 and offset.length()<0.012,"Flug nach dem Abprall")
	check(speed_error<0.035 and spin_error<0.006,"Fahrt und Drehung beim Abheben")
	# Reproduce the next collision in isolation. Slot 4 is the Enforcer.
	# Its intermediate pose and speed are estimated from the two
	# neighbouring Windows samples. They are not independent measurements.
	drive._fly(Drive.STEP)
	var bus := Contact.Body.new(drive.fleet,5)
	bus.read_player(car,drive.flight_velocity*Drive.TRAVEL,drive.elapsed_time)
	var other := Contact.Body.new(drive.fleet,3)
	other.pose = Transform3D(Basis(Vector3.UP,1.449588),Vector3(12.628,1.31,-189.0292))
	other.velocity = Vector3(-39.0311,0,-23.75946)*Drive.TRAVEL
	other.spin = 2.254389
	check(Contact.resolve(bus,other),"Seitlicher Treffer am fliegenden Bus")
	var after := (bus.velocity/Drive.TRAVEL).distance_to(Vector3(-10.030495,0,-2.379867))
	var turn := absf(bus.spin-3.837069)
	print("Treffer im Flug | ",hz," Hz | m/s ",after," | rad/s ",turn)
	check(after<0.10 and turn<0.05,"Geschwindigkeit und Drehung nach Fahrzeugkontakt")
	# Apply the resolved impulse as in competition.gd. Keep the actual
	# trajectory through landing, including any error from the approach.
	var before := car.position
	car.position = bus.pose.origin+Vector3.UP*car.height
	drive.flight_path += car.position-before
	drive.flight_velocity = bus.velocity.slide(Vector3.UP)/Drive.TRAVEL
	car.flight.redirect(bus.spin,drive.elapsed_time)
	drive._fly(Drive.STEP)
	car.handling.pull = 50
	await landing_checks(hz,0,false)

# Moosejaw Falls, uphill along the rail into section 77. The recorded
# longitudinal acceleration reaches the tyre limit and the lateral
# velocity change corresponds to the 1.3 grip factor.
const BRIDGE := [
	{at=Vector3(43.339244,3.509371,77.394162), yaw=3.63991450, spin=-2.12485535,
		v=Vector3(5.048135,0,27.422408), grade=Vector2(-0.269795,0.092391), kmh=92.350378,
		rate=-2.757093, lift=0.341053, compact=true, charge=97.5,
		points=[Vector3(44.030064,3.768565,79.645760),Vector3(44.361810,3.876559,82.051850),
			Vector3(44.374021,3.839236,84.584441),Vector3(44.146747,4.160073,87.183480),
			Vector3(43.720223,4.449321,89.768842),Vector3(43.206979,4.695246,92.410322),
			Vector3(42.7494,4.9645,95.1526),Vector3(42.2254,5.1840,97.9669)]},
	# Two later starts put the same impact at different offsets inside
	# the 120 Hz tick. The second used to miss the change of footprint.
	{at=Vector3(43.747007,3.698967,78.882849), yaw=3.55456901, spin=-1.18297707,
		v=Vector3(8.957757,0,28.198221), grade=Vector2(-0.257316,0.118594), kmh=103.540178,
		rate=-1.957093, lift=0.371619, compact=true, charge=92.5,
		points=[Vector3(44.286600,3.857361,81.232487),Vector3(44.283022,3.864554,83.727186),
			Vector3(44.271129,3.988169,86.335185),Vector3(43.970397,4.252644,88.922366),
			Vector3(43.530817,4.491932,91.546997),Vector3(43.063404,4.889610,94.258248),
			Vector3(42.358311,5.116895,97.013456)]},
	{at=Vector3(44.349671,3.821363,80.428658), yaw=3.52155903, spin=-0.24091272,
		v=Vector3(11.816216,0,29.587008), grade=Vector2(-0.250603,0.132599), kmh=112.554858,
		rate=-1.157093, lift=0.390241, charge=87.5,
		points=[Vector3(44.244107,3.878956,82.883082),Vector3(44.206857,3.918341,85.452382),
			Vector3(44.032440,4.160432,88.044701),Vector3(43.599174,4.436721,90.649387),
			Vector3(43.108703,4.698780,93.323178),Vector3(42.647554,5.022622,96.096452)]},
	{at=Vector3(44.032440,4.160432,88.044701), yaw=3.46147293, spin=-0.58714788,
		v=Vector3(-3.727496,0,32.772790), grade=Vector2(-0.267219,0.033802), kmh=105.203654,
		rate=-2.495534, lift=0.0, points=[Vector3(43.599174,4.436721,90.649387),Vector3(43.108703,4.698780,93.323178)]},
	{at=Vector3(43.970397,4.252644,88.922366), yaw=3.45502812, spin=-0.11354991,
		v=Vector3(-1.803728,0,33.401266), grade=Vector2(-0.260518,0.020077), kmh=110.162972,
		rate=-2.095534, lift=0.009611, points=[Vector3(43.530817,4.491932,91.546997),Vector3(43.063404,4.889610,94.258248)]},
	{at=Vector3(43.530817,4.491932,91.546997), yaw=3.44781548, spin=0.0,
		v=Vector3(-2.041858,0,34.175259), grade=Vector2(-0.243697,-0.041010), kmh=112.926917,
		rate=-2.049809, lift=0.0, points=[Vector3(43.063404,4.889610,94.258248),Vector3(42.358311,5.116895,97.013456)],
		rebound=-6.369026}
]

func bridge_approach(hz: int, row: Dictionary) -> void:
	drive.spawn(8)
	await physics_frame
	drive.restore()
	var car := drive.car
	var point: Vector3 = row.at
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point-Vector3.UP*2,1)
	var hit := drive.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(),"Anfahrt zur kanadischen Brücke")
	if hit.is_empty():
		return
	car.reset_at(point+Vector3.UP*car.height,row.kmh/3.6,row.yaw)
	car.basis = Drive.Flight.landing_basis(row.yaw,hit.normal)
	car.angular_velocity.y = row.spin
	car.handling.select_class(2)
	car.handling.grade = row.grade
	# Both setups reach the same traction limit. In the longer run
	# use an estimated turbo charge to maintain it across the bridge.
	if row.has("charge"):
		car.handling.gear = 2
		car.handling.pull = 50
		car.systems.classic_turbo.active = true
		car.systems.energy = row.charge
	else:
		car.handling.pull = 200
	car.flight.next_footprint_kmh = row.kmh
	car.flight.hill_rate = row.rate
	car.flight.hill_ground = point.y-row.lift
	car.flight.hill_y = point.y
	car.flight.hill_compact = row.get("compact",false)
	car.linear_velocity = row.v*Drive.TRAVEL
	car.linear_velocity.y = -car.flight.hill_rate*Drive.UNIT/Drive.STEP
	car.contacts = 4
	pedals(1,0,0)
	var tick := 0
	for i: int in row.points.size():
		var step := (i+1)*6
		# The completed step's rail separation runs before the next
		# input. Read its final position after that correction.
		while tick<=roundi(step*hz/72.0):
			await physics_frame
			tick += 1
		var expected: Vector3 = row.points[i]
		var delta := car.before_position-Vector3.UP*car.height-expected
		print("Brücke | ",hz," Hz | Schritt ",step," | Abweichung ",delta)
		check(car.contacts==4 and drive.jump<0,"Radkontakt an der Brücke")
		var extent := 0.02 if step>12 else (0.002 if hz==72 else 0.004)
		check(absf(delta.y)<(0.002 if step>12 else 0.001),"Höhe auf der Brücke")
		check(delta.slide(Vector3.UP).length()<extent,"Fahrspur an der Leitplanke")
		if not row.has("rebound"):
			continue
		if step==6:
			check(absf(car.before_velocity.y)<0.001,"Kein Aufwärtsimpuls beim Wechsel des Messbereichs")
		else:
			check(absf(car.before_velocity.x/Drive.TRAVEL-row.rebound)<0.02,"Seitentempo nach dem Stoß")
	pedals(0,0,0)

# Windows bus run approaching the unnumbered ski jump at 111 km/h.
# Only set up the approach. Let the tyre samples decide each flight.
func ski_jump(mirror: bool, hz: int) -> void:
	var original := Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = hz
	await process_frame
	await process_frame
	drive.spawn(8)
	await physics_frame
	drive.restore()
	var sign_x := -1.0 if mirror else 1.0
	var p := Vector3(-45.47849*sign_x,2.15317,-248.27103)
	var car := drive.car
	var flight := car.flight
	drive.place_on_road(p,Vector3.UP,(1.5*PI-4.82787)*sign_x,111.13275/3.6)
	car.linear_velocity = Vector3(3.57951*sign_x,0.106,-30.85737)*Drive.TRAVEL
	car.handling.select_class(2)
	car.handling.grade = Vector2(-0.01409,0.04146*sign_x)
	car.handling.gear = 1
	car.handling.pull = 0.25
	flight.hill_y = p.y
	flight.hill_ground = p.y
	flight.hill_rate = -0.06882
	car.contacts = 4
	var crashes := car.systems.explosions
	var runup: Array[Vector3] = []
	var flying := false
	var exit_z := 0.0
	var speed := 0.0
	var impact := 0.0
	var rate := 0.0
	var again := false
	var second := 0.0
	pedals(1,0,0)
	for tick in 5*hz:
		await physics_frame
		if car.systems.explosions!=crashes:
			break
		if exit_z==0:
			if flying and drive.jump<0:
				runup.append(Vector3(car.position.z,car.position.y-car.height,flight.bounce_rate))
			flying = drive.jump>=0
			if flying and drive.upper_deck:
				exit_z = car.position.z
				speed = drive.flight_velocity.length()*3.6
		elif impact==0:
			if drive.jump<0:
				impact = car.position.z
				rate = flight.bounce_rate
		elif drive.jump>=0:
			again = true
		elif again:
			second = car.position.z
			break
	pedals(0,0,0)
	Engine.physics_ticks_per_second = original
	var label := "Skischanze %d Hz, Spiegel %s" % [hz,mirror]
	print(label," | Absprung ",exit_z," bei ",speed," | Landung ",impact," | Rückstoß ",rate," | erneut ",second)
	check(runup.size()==2,label+" zwei kurze Flüge im Anlauf")
	if runup.size()==2:
		check(absf(runup[0].x+268.475)<0.4 and absf(runup[0].y+1.899)<0.1 and absf(runup[0].z+1.738)<0.05,
				label+" erster Rückstoß auf dem Schnee")
		check(absf(runup[1].x+280.278)<0.4 and absf(runup[1].y+2.635)<0.1 and absf(runup[1].z-2.031)<0.2,
				label+" zweiter Kontakt vor der Kante")
	check(absf(exit_z+286.75)<0.5 and absf(speed-130.46)<2,label+" über die Querstraße")
	check(absf(impact+332.3)<0.8 and absf(rate+3.86)<0.1,label+" Aufprall am Gegenhang")
	check(absf(second+352.57)<1 and car.systems.explosions==crashes,label+" nach dem Rücksprung")

# Start in the first hop of a slower Windows run. The bus stays on
# the snow from its first landing to the lip, gaining speed downhill.
func ski_descent(mirror: bool, hz: int) -> void:
	var original := Engine.physics_ticks_per_second
	Engine.physics_ticks_per_second = hz
	await process_frame
	await process_frame
	drive.spawn(8)
	await physics_frame
	drive.restore()
	var sign_x := -1.0 if mirror else 1.0
	var car := drive.car
	var flight := car.flight
	drive.takeoff = Vector3(-44.615398*sign_x,1.905714+car.height,-255.65496)
	car.reset_at(drive.takeoff)
	car.handling.select_class(2)
	drive.upper_deck = false
	drive.drop = 2.064026
	flight.start(-0.11548386*sign_x,0,0.3556431,0.0197491*sign_x,true)
	drive._depart(Drive.Flight.CREST,Vector3(3.157939*sign_x,0,-27.223214))
	var first := 0.0
	var speed := 0.0
	var impact := 0.0
	var rate := 0.0
	var lost := 0
	pedals(1,0,0)
	for tick in 4*hz:
		await physics_frame
		if car.systems.wrecked:
			break
		if drive.jump>=0:
			if drive.upper_deck and speed==0:
				speed = drive.flight_velocity.length()*3.6
		elif speed>0:
			impact = car.position.z
			rate = flight.bounce_rate
			break
		elif first==0:
			first = car.position.z
		elif car.position.z> -275 and car.contacts<2:
			lost += 1
	pedals(0,0,0)
	Engine.physics_ticks_per_second = original
	var label := "Skiabfahrt %d Hz, Spiegel %s" % [hz,mirror]
	print(label," | erster Kontakt ",first," | Tempo ",speed," | Landung ",impact," | Rückstoß ",rate)
	check(absf(first+264.742)<0.2 and lost==0,label+" Halt nach dem ersten Aufsetzen")
	check(absf(speed-125.453)<1,label+" Tempo über der Querstraße")
	check(absf(impact+329.004)<0.5 and absf(rate+3.749)<0.05,label+" Gegenhang")

# The long chassis straddles the crest between Austrian ice and ramp.
# A second friction force here used to hold all four driven probes still.
func ice_turn(mirror: bool) -> void:
	check(drive.choose(4,mirror),"Österreich")
	drive.spawn(8)
	drive.weather.enabled = false
	await physics_frame
	drive.restore()
	var sign_x := -1.0 if mirror else 1.0
	var point := Vector3(-53*sign_x,2,-245)
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*4,point-Vector3.UP*4,1)
	var hit := drive.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(),"Eisstraße")
	if hit.is_empty():
		return
	drive.place_on_road(hit.position,hit.normal,-PI*0.5*sign_x,18)
	var car := drive.car
	car.handling.gear = 1
	var crashes := car.systems.explosions
	var entered := false
	for tick in 380:
		var forward := -car.basis.z
		var error := angle_difference(atan(0.112*sign_x),atan2(forward.x,-forward.z))
		pedals(1,0,clampf(-4*error,-1,1))
		await physics_frame
		var p := car.position
		if p.z< -254 and p.z> -256 and absf(p.x*sign_x+45)<5:
			entered = true
		if p.z< -267 or car.systems.explosions!=crashes:
			break
	pedals(0,0,0)
	check(entered and car.position.z< -267 and car.systems.explosions==crashes,
			"Bus über die Kuppe der Eisrampe, Spiegel %s bei %s" % [mirror,car.position])

# Smoke used to rotate by almost 11 degrees in a single physics tick
# when the body landed between the second and third steps in Brazil.
func rainforest_landing(slot: int, speed: float) -> void:
	drive.safe = 0
	drive.spawn(3+slot)
	var car := drive.car
	var line := drive.free_line
	for i in 100:
		await physics_frame
	drive.restore()
	var progress := 980.0
	var start := line.pose(progress,0)
	start.origin.y = drive.level.surface_grid.contact(start.origin,false,true).y
	drive.place_on_road(start.origin,Vector3.UP,start.basis.get_euler().y,speed)
	car.linear_velocity = -start.basis.z*speed
	var landed := false
	var worst := 0.0
	var rise := 0.0
	var slowest := INF
	for tick in 320:
		if tick%4==0:
			progress = line.project(car.position,progress)
			if progress>=1040:
				break
			steer_to_line(progress)
		var flying := drive.jump==Drive.Flight.CREST
		var before := car.shell.global_basis.get_euler()
		var y := car.position.y
		await physics_frame
		rise = maxf(rise,car.position.y-y)
		if flying and drive.jump<0:
			slowest = minf(slowest,car.linear_velocity.slide(Vector3.UP).length())
			if progress>1014 and progress<1021:
				landed = true
		if flying or car.flight.landing_samples>0:
			var change := (car.shell.global_basis.get_euler()-before).abs()
			worst = maxf(worst,rad_to_deg(maxf(change.x,change.z)))
	pedals(0,0,0)
	print(Fleet.NAMES[slot]," | Stufen | maximale Winkeländerung ° ",worst," | Anstieg ",rise," | m/s ",slowest)
	check(progress>=1040 and car.systems.explosions==0,"Weiterfahrt über die Stufen")
	check(rise<0.08,"Kein Versatz nach oben beim Wechsel der Auflage")
	if slot==8:
		check(landed and worst<4,"Karosserie beim Aufsetzen zwischen den Stufen")
	if slot==1:
		# The rear of Banana touches the lip with no Jolt time left.
		check(is_finite(slowest) and slowest>30,"Banana behält das Tempo beim Aufsetzen")

# Bug at the second step in Lost Ruins. The chassis still touches the
# vertical edge at the rear when the last fraction of flight ends.
func rear_edge(sampled: bool) -> void:
	drive.set_physics_process(false)
	for direction in [1,-1]:
		drive.spawn(3+7)
		await physics_frame
		var car := drive.car
		car.reset_at(Vector3(-300.0888,-7.014752,-26.73077))
		car.rotation = Vector3(-0.042402,0.414325,-0.023595)
		car.linear_velocity = Vector3(-19.53145*direction,-4.87565,-33.42663*direction)
		car.flight.landed_on_grid = sampled
		car.finish_landing(1.0/Engine.physics_ticks_per_second,0,false)
		await physics_frame
		var speed := car.linear_velocity.slide(Vector3.UP).length()
		print("Bug | Stufenkante | Richtung ",direction," | m/s ",speed," Kontakte ",car.get_contact_count())
		check(car.get_contact_count()>0,"Kontakt an der Stufenkante")
		check(speed>38 if direction==1 else speed<1,"Nur bei Trennung von der Kante weiterfahren")
	drive.set_physics_process(true)

# Lost Ruins, Smoke in grid slot four. The first crest precedes the
# fork. The other three flights follow the same downhill branch.
const DESCENTS := [
	{at=Vector3(-294.323764,-7.658000,87.623041), v=Vector3(22.09039,0,-33.62445),
		yaw=-0.58126070, spin=-0.09220251, grade=Vector2(0.31910771,-0.01008846),
		down=2.53349366, kmh=144.60835, ticks=29, hit=Vector3(-285.986466,-10.970531,75.446239),
		free=6, pitch=0.2315, next=29, floor_y=-11.709179},
	{at=Vector3(-225.658954,-1.487841,-67.479040), v=Vector3(5.036155,0,-38.83321),
		yaw=-0.07887197, spin=0.08311360, grade=Vector2(0.33257024,0.01489738),
		down=9.66089297, kmh=140.80148, ticks=13, hit=Vector3(-224.768664,-4.463067,-73.796236),
		free=7, pitch=0.3292, next=40, floor_y=-5.747375},
	{at=Vector3(-225.955199,-1.048319,-64.211408), v=Vector3(5.191722,0,-38.76599),
		yaw=-0.10493361, spin=0.05975026, grade=Vector2(0.33094232,0.01124629),
		down=8.90919837, kmh=140.75080, ticks=13, hit=Vector3(-225.037739,-3.805565,-70.524449),
		free=5, pitch=0.5718, next=43, floor_y=-5.638867},
	{at=Vector3(-225.719921,-1.748419,-67.840993), v=Vector3(5.006804,0,-38.97086),
		yaw=-0.07118360, spin=0.08475264, grade=Vector2(0.34433157,0.01144899),
		down=9.85696875, kmh=141.23106, ticks=12, hit=Vector3(-224.902915,-4.444580,-73.675514),
		free=7, pitch=0.3367, next=40, floor_y=-5.740023}
]

func begin_descent(model: int, skill: int, row: Dictionary) -> void:
	drive.spawn(3+model)
	await physics_frame
	drive.restore()
	var car := drive.car
	var flight := car.flight
	drive.takeoff = row.at+Vector3.UP*car.height
	car.reset_at(drive.takeoff)
	car.freeze = true
	drive.jump = Drive.Flight.CREST
	drive.upper_deck = false
	drive.elapsed_time = 0
	drive.flight_hits = 0
	drive.flight_path = Vector3.ZERO
	drive.drop = row.down
	drive.flight_velocity = row.v
	car.handling.grade = row.grade
	car.handling.select_class(skill)
	car.handling.gear = 2
	flight.start(row.yaw,row.spin,row.grade.x,row.grade.y,true)
	flight.prior_kmh = row.kmh

func truck_descent(row: Dictionary, hz: int) -> void:
	await begin_descent(8,1,row)
	var car := drive.car
	var flight := car.flight
	var landed := false
	var released := false
	var second := false
	for tick in range(1,hz+1):
		await physics_frame
		var since: float = tick*72.0/hz-row.ticks
		if not landed and drive.jump<0:
			landed = true
			check(since>=-0.0001 and since<72.0/hz and flight.landed_on_grid,"Landeschritt am Gefälle")
			check(drive.last_contact.distance_to(row.hit)<0.001,"Landepunkt am Gefälle")
		elif landed and not released and drive.jump==Drive.Flight.CREST:
			released = true
			var at := since-drive.elapsed_time/drive.STEP
			# The original sample already includes one free movement.
			var pitch := flight.nose_at(1)
			print("Smoke | ",hz," Hz | Abheben ",at," | Neigung ",pitch)
			check(absf(at-(row.free-1))<0.61,"Flugbeginn beim Rückprall")
			check(absf(pitch-row.pitch)<0.01,"Neigung der Räder beim Rückprall")
		elif released and drive.jump<0:
			second = true
			var error := absf(drive.last_contact.y-row.floor_y)
			print("Smoke | zweiter Kontakt nach ",since," Schritten | Höhenfehler ",error)
			check(absf(since-row.next)<1.1 and error<0.05,"Zweiter Bodenkontakt am Gefälle")
			break
	check(second and car.visible and car.linear_velocity.length()>30,"Weiterfahrt nach dem zweiten Kontakt")

# Lost Ruins, player Smoke at 52.760 and 53.075 s. Replay each flight
# independently so that steering after the first landing does not move
# the approach to the second one. Heights are measured from the road datum.
const STEPS := [
	{slot=8, at=Vector3(-294.878196,-6.252967,-24.886716), v=Vector3(-8.633509,0,-41.95425),
		yaw=0.22016161, spin=1.23906078, grade=Vector2(0.25180640,-0.26734495),
		down=2.24981150, kmh=154.20007, ticks=17, hit=Vector3(-296.857168,-7.686455,-34.340288),
		samples=[1,3,5,7], heights=[-7.729437,-7.828000,-7.943364,-8.075527], lifts=true},
	{slot=8, at=Vector3(-297.618651,-7.943364,-37.062375), v=Vector3(-12.39389,0,-40.21987),
		yaw=0.53422752, spin=-0.09498383, grade=Vector2(0.23617623,0.03406277),
		down=2.84674875, kmh=147.28828, ticks=11, hit=Vector3(-299.442341,-8.800795,-42.852484),
		samples=[1,3,5,8], heights=[-8.822872,-8.867917,-8.912284,-9.003630], lifts=false},
	# Coop at 32.911 and 28.913 s in two runs. The second landing
	# coincides with the end of a physics tick at both frequencies.
	{slot=0, at=Vector3(-294.579254,-5.798572,-18.350958), v=Vector3(-20.414587,0,-32.658508),
		yaw=0.55866745, spin=0.04246821, grade=Vector2(0.23522437,-0.02701459),
		down=3.03845003, kmh=136.41659, ticks=17, hit=Vector3(-299.239353,-7.429469,-25.632749),
		samples=[1,3,5,7], heights=[-7.458018,-7.515049,-7.576967,-7.655684], lifts=false},
	{slot=0, at=Vector3(-294.596558,-5.729362,-18.287779), v=Vector3(-17.598301,0,-31.369410),
		yaw=0.51125243, spin=-0.43409600, grade=Vector2(0.23384407,-0.04441893),
		down=2.81839737, kmh=131.24568, ticks=18, hit=Vector3(-298.879042,-7.428206,-25.656789),
		samples=[0,2,4,6], heights=[-7.428206,-7.480080,-7.533726,-7.592380], lifts=false}
]

func step_landing(row: Dictionary, hz: int) -> void:
	await begin_descent(row.slot,1,row)
	var car := drive.car
	var sample := 0
	var worst := 0.0
	var dt := 72.0/hz
	var landed := false
	for tick in range(1,hz+1):
		var prior := car.position.y-car.height
		await physics_frame
		var since: float = tick*dt-row.ticks
		if not landed:
			if drive.jump>=0:
				continue
			landed = true
			check(since>=-0.0001 and since<dt and drive.last_contact.distance_to(row.hit)<0.001,
					"Aufsetzen an der Stufe")
			prior = drive.last_contact.y
		var current := car.position.y-car.height
		check(current<=prior+0.001,"Kein Höhenversatz nach der Landung")
		if since+0.0001<row.samples[sample]:
			continue
		# Interpolate only the observation, never the car state.
		var y := lerpf(current,prior,(since-row.samples[sample])/dt)
		worst = maxf(worst,absf(y-row.heights[sample]))
		sample += 1
		if sample==row.samples.size():
			break
	print(Fleet.NAMES[row.slot]," | Stufe ab ",row.hit," | ",hz," Hz | größter Höhenfehler ",worst)
	check(sample==row.samples.size() and worst<0.003,"Höhe nach Landung auf den Stufen")
	check((drive.jump==Drive.Flight.CREST)==row.lifts,"Flugzustand nach der Stufe")

# Enforcer on lap three in Lost Ruins. At both frequencies the first
# full road step after landing ends 27 original ticks into the replay.
func downhill_support() -> void:
	var original := Engine.physics_ticks_per_second
	for hz: int in [72,120]:
		Engine.physics_ticks_per_second = hz
		await process_frame
		await process_frame
		await begin_descent(3,2,{
			at=Vector3(-296.665950,-5.688355,-19.336264), v=Vector3(-25.55705,0,-47.02163),
			yaw=0.49857226, spin=0.05171400, grade=Vector2(0.25593709,0.07077106),
			down=2.64048182, kmh=192.665453})
		var car := drive.car
		for tick in range(27*hz/72):
			await physics_frame
		var error := absf(car.position.y-car.height+8.629036)
		print("Enforcer | Spieler | ",hz," Hz | Höhenfehler nach dem Aufsetzen ",error)
		check(drive.jump<0 and car.contacts==4 and car.flight.landed_on_grid,"Landung auf allen Rädern")
		check(error<0.001 and absf(car.linear_velocity.y+6.229804)<0.01,"Sinkgeschwindigkeit nach Bodenkontakt")
		for row: Dictionary in DESCENTS:
			await truck_descent(row,hz)
		for row: Dictionary in STEPS:
			await step_landing(row,hz)
	Engine.physics_ticks_per_second = original

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	if drive.index!=0 or not drive.car or not drive.car.handling:
		printerr("Kanada oder Fahrzeugdaten fehlen")
		quit(1)
		return
	drive.weather.enabled = false
	short_hop()
	# Check both airborne and grounded strikes, including the three
	# sideways runs that previously lost the wheel rays after impact.
	for start in [101,98,106,108,97,96]:
		await trial(5,235,start)
	for slot in Fleet.ORDER:
		await trial(slot,drive.free_line.length if slot==5 else 560)
	await slope()
	await suspension()
	await japan()
	for mirror in [false,true]:
		await ice_turn(mirror)
		for hz in [72,120]:
			await ski_jump(mirror,hz)
			await ski_descent(mirror,hz)
	check(drive.choose(3),"Regenwald")
	await rainforest_landing(8,22)
	await rainforest_landing(7,6)
	await rainforest_landing(1,44)
	await downhill_support()
	await rear_edge(true)
	await rear_edge(false)
	print("Kuppen | Fehler ",failures)
	quit(1 if failures else 0)
