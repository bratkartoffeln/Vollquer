extends "res://tests/course.gd"
## Isolated wall contacts from the Windows races, in the imported level.
## Track, model, probe scale, heading, VX/VZ, spin, Godot position,
## displacement X/Z in metres, then resulting VX/VZ and spin.
const Drive = preload("../tracks/drive.gd")
const Flight = preload("../tracks/flight.gd")
const Impact = preload("../tracks/impact.gd")
const ROWS := [
	[0,5,1.05016311,4.91133179,0.80669009,-4.0012131,0.00003214,[12.21250223,1.95672751,-196.37848454],0.00830743,0.24986194,0.96003185,0.6108353,-0.20462098],
	[0,0,1.78517194,3.96854629,-37.68464894,-29.95226879,3.06425103,[64.77159508,-3.82950003,-54.32502084],-0.07211258,0.23937371,-44.36030996,-7.79278289,0.74993198],
	[0,1,1.79889483,4.77187664,-7.30217931,-49.37387754,2.39212577,[18.37822681,-3.92166794,-82.40612415],0.2498557,0.00849293,4.35809817,-48.97752907,2.0283013],
	[1,5,1.54324265,-1.02463935,8.65213145,-35.11879742,0.0,[89.58281226,1.79444208,102.34475715],-0.24968077,-0.01262977,2.0997454,-35.45024107,-0.65607635],
	# Only the pre-travel footprint sees the rail on this USA contact.
	[1,9,1.8772200724,-11.2702815861,14.60766463,51.83132197,0.46779493,[-74.86514053,1.029,-97.26460358],0.24062616,-0.06781631,14.73473891,51.79550829,0.46541832]
]

func replay(drive: Drive, rows: Array) -> void:
	var probe := Flight.new()
	var worst := Vector3.ZERO
	for row: Array in rows:
		var course := int(row[0])
		if course!=drive.index:
			check(drive.choose(course),"Strecke")
		var slot := int(row[1])
		probe.reset()
		probe.configure(drive.fleet.meshes[slot*5].get_aabb(),drive.level)
		var kg: float = drive.fleet.spec(slot).kg
		var at := Vector3(row[7][0],row[7][1],row[7][2])
		var heading: float = 1.5*PI-row[3]
		var incoming := Vector3(row[4],0,row[5])*Impact.TRAVEL
		var kmh: float = (row[2]-1)*220
		var rails := drive.level.guardrails
		probe.rail_kmh = kmh
		# The road flag and the impulse belong to the same 72 Hz step.
		var prior := at-incoming*Flight.STEP
		var hit := probe.guardrail(drive.level,prior,at,heading,kg,incoming,-row[6],Flight.STEP)
		check(hit!=null,"Leitplanke bei "+str(at))
		if not hit:
			continue
		var error := Vector3(
			(-hit.normal*Impact.SEPARATION/Impact.UNIT).distance_to(Vector3(row[8],0,row[9])),
			(hit.velocity/Impact.TRAVEL).distance_to(Vector3(row[10],0,row[11])),
			absf(hit.spin+row[12]))
		worst = worst.max(error)
		check(error[error.max_axis_index()]<0.002,"Abweichung %s bei %s" % [error,at])
		check(not rails.strike(at,heading,probe.corners,kg,hit.velocity,hit.spin,kmh),"Kein zweiter Impuls")
		# At 120 Hz the second frame extends 1/360 s beyond contact.
		probe.reset()
		probe.rail_kmh = kmh
		var dt := 1.0/120
		var middle := prior+incoming*dt
		var first := probe.guardrail(drive.level,prior,middle,heading+row[6]*(Flight.STEP-dt),
				kg,incoming,-row[6],dt)
		check(not first,"Kein vorzeitiger Stoß bei 120 Hz")
		var second := probe.guardrail(drive.level,middle,prior+incoming*(2*dt),
				heading+row[6]*(Flight.STEP-2*dt),kg,incoming,-row[6],dt)
		check(second and second.velocity.distance_to(hit.velocity)<0.002 and absf(second.spin-hit.spin)<0.002,
				"Gleicher Stoß bei 72 und 120 Hz "+str(at))
		check(absf(probe.rail_phase-(2*dt-Flight.STEP))<1e-8,"Restzeit nach dem Stoß")
	print(rows.size()," Leitplankentreffer | größte Abweichung in m, m/s und rad/s ",worst)

func tracks(drive: Drive) -> void:
	for i in drive.level.FILES.size():
		for mirror in [false,true]:
			check(drive.choose(i,mirror),"Strecke "+str(i))
			drive.spawn(3)
			var car := drive.car
			var level := drive.level
			var found := false
			for pairs: PackedVector3Array in level.guardrails.cells.values():
				var a := pairs[0]
				var b := pairs[1]
				if a.distance_to(b)<10:
					continue
				var tangent := (b-a).slide(Vector3.UP).normalized()
				var across := tangent.cross(Vector3.UP)
				var mid := a.lerp(b,0.5)
				var road := mid-across*0.8
				var yaw := atan2(-tangent.x,-tangent.z)
				car.reset_at(road+Vector3.UP*car.height,0,yaw)
				car.linear_velocity = tangent*20+across*10
				drive._rail(Flight.STEP)
				if car.linear_velocity.dot(across)>0:
					continue
				check(absf(car.linear_velocity.dot(tangent)-20)<0.001,"Tempo entlang der Bande")
				check(car.systems.impacts>0 and not car.systems.wrecked,"Stoß ohne Explosion")
				check(car.get_collision_exceptions().any(func(node): return node.is_in_group("Bande")),"Kein doppelter Jolt-Stoß")
				found = true
				break
			check(found,"Seitlicher Kontakt "+str([i,mirror]))
	print("Sieben Strecken normal und gespiegelt geprüft")

func drive_by(drive: Drive) -> void:
	check(drive.choose(0),"Kanada")
	drive.spawn(3)
	drive.weather.enabled = false
	var car := drive.car
	var row: Array = ROWS[1]
	var at := Vector3(row[7][0],row[7][1],row[7][2])
	var yaw: float = 1.5*PI-row[3]
	for i in 12:
		await physics_frame
	if drive.fx:
		for voice in drive.fx.impacts:
			voice.stop()
		drive.rail_sound(car.position,5)
		check(not drive.fx.impacts.any(func(v): return v.playing),"Stiller Streifkontakt")
		drive.rail_sound(car.position,15)
		var playing := drive.fx.impacts.filter(func(v): return v.playing)
		check(playing.size()==1 and absf(playing[0].volume_linear-25000.0/65536)<0.001,"Lautstärke am Wagen")
	car.reset_at(at+Vector3.UP*car.height,0,yaw)
	drive.camera.reset(yaw)
	car.reset_physics_interpolation()
	car.linear_velocity = Vector3(row[4],0,row[5])*Impact.TRAVEL
	car.angular_velocity = Vector3.UP*-row[6]
	car.flight.rail_kmh = (row[2]-1)*220
	var prior := car.systems.impacts
	for i in 10:
		await physics_frame
	check(car.systems.impacts>prior,"Leitplankentreffer in Fahrt")
	await process_frame
	capture("leitplanke")
	for i in 60:
		await physics_frame
	check(car.systems.explosions==0 and car.contacts>=2 and car.visible,"Weiterfahrt mit Bodenkontakt")
	check(car.position.distance_to(at)>10,"Am Rand entlanggleiten")

func run() -> void:
	var drive := Drive.new()
	root.add_child(drive)
	replay(drive,ROWS)
	for arg in OS.get_cmdline_user_args():
		if arg.ends_with(".json"):
			var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(arg))
			check(not rows.is_empty(),"Messdaten")
			replay(drive,rows)
		else:
			folder = arg
	tracks(drive)
	await drive_by(drive)
	drive.queue_free()
	await process_frame
	print("Leitplanken | Fehler ",failures)
	quit(1 if failures else 0)
