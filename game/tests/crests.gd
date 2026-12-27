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
	car.handling.pending_angle = car.handling.lock_angle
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
	field._drive(1,Field.STEP,false,drive.level,car,2)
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
	print("Kuppen | Fehler ",failures)
	quit(1 if failures else 0)
