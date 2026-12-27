extends "res://tests/course.gd"
## Canadian race, pairs immediately before and after a single impact.
## Model, relative X/Z, angle, VX/VZ, spin, then final X/Z, VX/VZ and spin.
const Contact = preload("../tracks/contact.gd")
const Drive = preload("../tracks/drive.gd")
const PAIRS := [
	[[5,0,0,3.47671856,0.0096206,0.00335051,0,-0.23609223,-0.08222202,-8.50118282,-2.96064136,0.09242124],
	 [6,6.08809576,2.12720178,3.47245169,-12.53077709,-4.30415709,-0.02026251,6.32418798,2.2094238,-4.01892027,-1.33979836,-0.09791089]],
	[[6,0,0,3.51614154,0.0005566,-0.00043588,0.00258345,-0.23266819,-0.09146318,-6.05670906,-2.38158127,-0.68390735],
	 [3,4.19258282,1.58730191,3.38741197,-13.21031251,-3.31440344,-0.71066119,4.42525101,1.67876509,-2.317754,0.96752293,-0.10141486]],
	[[0,0,0,3.47673294,0.01397649,0.00486774,0,-0.23681335,-0.08012138,-18.67476051,-6.31811779,0.09080429],
	 [6,3.26936363,1.16678425,3.46783465,-20.60137573,-6.97012957,-0.03399567,3.50617698,1.24690563,-11.25641865,-3.80843767,0.01690137]],
	[[6,0,0,4.58078553,-20.85971572,-33.47644452,3.34077988,0.19395916,0.15773346,-13.98802601,-27.88817823,4.95188812],
	 [5,-1.64451167,-3.35087379,5.39514528,14.87545364,-43.33195588,5.18438647,-1.83847083,-3.50860726,8.24823213,-48.72141323,6.96658459]],
]

func replay(drive: Drive, pairs: Array) -> void:
	var fleet := drive.fleet
	var worst := Vector3.ZERO
	for pair: Array in pairs:
		var bodies: Array[Contact.Body] = []
		for row: Array in pair:
			var id := int(row[0])
			var body := Contact.Body.new(fleet,id)
			body.pose = Transform3D(Basis(Vector3.UP,1.5*PI-row[3]),Vector3(row[1],0,row[2])*Contact.UNIT)
			body.velocity = Vector3(row[4],0,row[5])*Contact.TRAVEL
			body.spin = -row[6]
			bodies.append(body)
		check(Contact.resolve(bodies[0],bodies[1]),"Kontakt "+str(pair[1].slice(0,3)))
		for i in 2:
			var body := bodies[i]
			var row: Array = pair[i]
			var error := Vector3(
				(body.pose.origin/Contact.UNIT).distance_to(Vector3(row[7],0,row[8])),
				(body.velocity/Contact.TRAVEL).distance_to(Vector3(row[9],0,row[10])),
				absf(body.spin+row[11]))
			worst = worst.max(error)
			check(error[error.max_axis_index()]<0.001,"Abweichung %s bei %s" % [error,row.slice(0,4)])
	print(pairs.size()," Kontakte | größte Abweichung in m, m/s und rad/s ",worst)

func race_contact(drive: Drive) -> void:
	var race := drive.race
	race.slot = 4
	race.start()
	race.countdown = 0.01
	for i in 12:
		await physics_frame
	var field := race.field
	var car := drive.car
	for i in range(2,6):
		field.cars[i].hide()
	# Place the rival off centre a little ahead of the player.
	var reach := field.bodies[1].hull.end.z-field.bodies[0].hull.position.z
	field.lane[1] = field.SIDE-1.4
	field.progress[1] = field.FIRST_ROW+reach-0.15
	field.speed[1] = 4
	field.lateral[1] = 0
	field.travel(1,0)
	car.linear_velocity = -car.basis.z*34
	# The car can already be angled relative to the racing line at green.
	# Measure the visible turn from its own heading before impact.
	var facing := field.cars[1].basis.z.slide(Vector3.UP).normalized()
	drive.trails.random.seed = 7
	field._collide(car)
	var spin := field.bodies[1].spin
	print("Drehgeschwindigkeit Spieler und KI ",car.angular_velocity.y," / ",spin)
	check(absf(car.angular_velocity.y)>0.01 and absf(spin)>0.01,"Seitlich versetzter Stoß")
	var pool := drive.trails.explosions
	check(pool.pieces.size()==6,"Sechs Splitter nach hartem Stoß")
	for piece in pool.pieces:
		check(piece.life==15 and piece.gravity==614 and not piece.burning,"Kurze Flugbahn ohne Feuer")
	if drive.fx:
		var fx := drive.fx
		check(fx.hits.has("bump") and fx.hits.has("metal") and fx.impacts.size()==2,"Aufprall und Metall")
		if fx.impacts.size()==2:
			check(fx.impacts[0].playing and fx.impacts[1].playing,"Beide Geräusche laufen")
			check(is_equal_approx(fx.impacts[0].pitch_scale,22000.0/fx.RATE),"Wiedergabefrequenz")
			check(absf(fx.impacts[1].volume_linear/fx.impacts[0].volume_linear-30.0/800)<0.001,"Mischung")
	for i in 10:
		await physics_frame
	var turn := facing.signed_angle_to(field.cars[1].basis.z.slide(Vector3.UP).normalized(),Vector3.UP)
	print("Drehung ",turn)
	check(turn*signf(spin)>0.001,"Drehung bleibt nach dem Kontakt sichtbar")
	await process_frame
	capture("aufprall")
	for i in 65:
		await physics_frame
	check(car.visible and car.systems.explosions==0,"Kein Totalschaden")
	check(pool.pieces.is_empty(),"Splitter abgelaufen")
	drive.bump(car.position,15,Vector3.ZERO)
	check(pool.pieces.is_empty(),"Bis einschließlich 15 m/s keine Splitter")
	if drive.fx:
		var voices := drive.fx.impacts
		drive.fx.muted = true
		drive.bump(car.position,15,Vector3.ZERO)
		drive.fx.muted = false
		drive.bump(car.position+Vector3.RIGHT*100,15,Vector3.ZERO)
		check(not voices.any(func(v): return v.playing),"Stumm und außerhalb der Hörweite")
		drive.bump(car.position,15,Vector3.ZERO)
		check(voices.filter(func(v): return v.playing).size()==1,"Leichter Stoß ohne Metall")
		for i in 40:
			drive.bump(car.position,20,Vector3.ZERO)
		check(voices.size()<=12 and pool.count()==pool.CAPACITY,"Begrenzte Effekte")

func run() -> void:
	var drive := Drive.new()
	root.add_child(drive)
	replay(drive,PAIRS)
	for arg in OS.get_cmdline_user_args():
		if arg.ends_with(".json"):
			var pairs: Array = JSON.parse_string(FileAccess.get_file_as_string(arg))
			check(not pairs.is_empty(),"Messdaten")
			replay(drive,pairs)
		else:
			folder = arg
	await race_contact(drive)
	drive.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("Stoßantwort | Fehler ",failures)
	quit(1 if failures else 0)
