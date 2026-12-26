extends "res://tests/course.gd"
## Race telemetry, all ramp/arm pairs, and recovery after missing a landing.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Flight = preload("../tracks/rival_flight.gd")
const Line = preload("../tracks/racing_line.gd")
var drive: Drive
var count := 0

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
	flight.clear()
	field.progress[1] = field.line.move(start,-15,road.bit)
	field.speed[1] = speed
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
	var t := 0
	while flight.jump>=0 and t*dt<3:
		field._air_step(1,level,dt)
		t += 1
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
	var reach := field.bodies[1].bounds.end.z-field.bodies[0].bounds.position.z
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
				collisions(field)
			if track<2:
				replay(field,track,mirror)
			for road in field.line.roads:
				for j in road.ramps:
					for dt in [1.0/120,1.0/30]:
						await attempt(field,road,j,50.0,dt)
						await attempt(field,road,j,22.0,dt)
	check(count==88,"Elf Sprünge, beide Richtungen, zwei Tempi und zwei Taktraten")
	print("KI-Sprünge ",count," | Fehler ",failures)
	quit(0 if failures==0 else 1)
