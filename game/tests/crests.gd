extends "res://tests/course.gd"
## Follow the imported racing line using the normal controls, never changing
## the car's pose after the start. The first Canadian hill used to launch
## the bus through a wall. Real crest flights must keep road barriers.
const Drive = preload("../tracks/drive.gd")
const Fleet = preload("../tracks/fleet.gd")
const Field = preload("../tracks/field.gd")
var drive: Drive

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
		var expected := flat*Drive.Flight.projection(forward,car.handling.grade)
		# Compare the end-speed sums at the two sample rates, using
		# the change in measured planar speed over this short tick.
		var earlier := car.before_velocity.slide(Vector3.UP).length()
		var later := car.linear_velocity.slide(Vector3.UP).length()
		expected *= 1+0.5*(Drive.STEP*Engine.physics_ticks_per_second-1)*(later-earlier)/later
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


func trial(slot: int, distance: float, turbo: bool) -> void:
	drive.safe = 0
	drive.spawn(3+slot)
	var car := drive.car
	var line := drive.free_line
	var name: String = Fleet.NAMES[slot]
	for i in 100:
		await physics_frame
	var progress := 0.0
	var longest := 0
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
			var speed := car.linear_velocity.slide(Vector3.UP).length()
			var target := (line.at(progress+clampf(speed*0.48,8,24))-car.position).slide(Vector3.UP)
			var error := (-car.basis.z.slide(Vector3.UP)).signed_angle_to(target,Vector3.UP)
			pedals(1,0,clampf(-error*3.1+car.angular_velocity.y*0.17,-1,1))
			if progress > 125 and progress < 150:
				summit_speed = maxf(summit_speed,speed)
			if turbo and progress >= 98 and progress < 108:
				Input.action_press("boost")
			else:
				Input.action_release("boost")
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
		check(hills>0 and hill_hits>0 and returned,"Mit Turbo an der Bande abprallen und landen")
		check(car.systems.jumps==0 and car.systems.landings==0,"Kuppen zählen nicht als Rampen")
	if distance>=line.length:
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
		await bridge_approach(hz)
	Engine.physics_ticks_per_second = original

# Moosejaw Falls, uphill along the rail into section 77. The recorded
# longitudinal acceleration reaches the tyre limit and the lateral
# velocity change corresponds to the 1.3 grip factor.
func bridge_approach(hz: int) -> void:
	drive.spawn(8)
	await physics_frame
	drive.restore()
	var car := drive.car
	var point := Vector3(43.530817,4.491932,91.546997)
	var heading := 3.44781548
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point-Vector3.UP*2,1)
	var hit := drive.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(),"Anfahrt zur kanadischen Brücke")
	if hit.is_empty():
		return
	car.reset_at(point+Vector3.UP*car.height,112.926917/3.6,heading)
	car.basis = Drive.Flight.landing_basis(heading,hit.normal)
	car.handling.select_class(2)
	car.handling.grade = Vector2(-0.243697,-0.041010)
	# Keep the requested force above the limit for twelve movement steps.
	car.handling.pull = 200
	car.flight.next_footprint_kmh = 112.926917
	car.flight.hill_rate = -2.049809
	car.flight.hill_ground = point.y
	car.flight.hill_y = point.y
	car.flight.hill_compact = false
	car.linear_velocity = Vector3(-2.041858,0,34.175259)*Drive.TRAVEL
	car.linear_velocity.y = -car.flight.hill_rate*Drive.UNIT/Drive.STEP
	car.contacts = 4
	pedals(1,0,0)
	var tick := 0
	for step: int in [6,12]:
		# The completed step's rail separation runs before the next
		# input. Read its final position after that correction.
		while tick<=roundi(step*hz/72.0):
			await physics_frame
			tick += 1
		var expected := Vector3(43.063404,4.889610,94.258248) if step==6 else Vector3(42.358311,5.116895,97.013456)
		var delta := car.before_position-Vector3.UP*car.height-expected
		print("Brücke | ",hz," Hz | Schritt ",step," | Abweichung ",delta)
		check(car.contacts==4 and drive.jump<0,"Radkontakt an der Brücke")
		check(absf(delta.y)<0.001,"Höhe auf der Brücke")
		check(delta.slide(Vector3.UP).length()<(0.002 if hz==72 else 0.04),"Fahrspur an der Leitplanke")
		if step==6:
			check(absf(car.before_velocity.y)<0.001,"Kein Aufwärtsimpuls beim Wechsel des Messbereichs")
		else:
			check(absf(car.before_velocity.x/Drive.TRAVEL+6.369026)<0.02,"Seitentempo nach dem Stoß")
	pedals(0,0,0)

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	if drive.index!=0 or not drive.car or not drive.car.handling:
		printerr("Kanada oder Fahrzeugdaten fehlen")
		quit(1)
		return
	drive.weather.enabled = false
	# Start the deliberate rail contact from a fresh course.
	await trial(5,235,true)
	for slot in Fleet.ORDER:
		await trial(slot,drive.free_line.length if slot==5 else 235,false)
	await slope()
	await suspension()
	print("Kuppen | Fehler ",failures)
	quit(1 if failures else 0)
