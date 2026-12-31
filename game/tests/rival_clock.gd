extends "res://tests/course.gd"
## Compare at exact 1/6 second boundaries, with the player and hazards absent.
## Pass course numbers after -- for a full lap instead of the short start.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
var drive: Drive

func steering_timing() -> void:
	# Two 1/36 s intervals in Canada, starting at opposite phases.
	# Initial state, estimated pull from the preceding velocity sample,
	# then the measured position, spin, side, command and wheel angle.
	var rows := [
		[5,83,0.0,25175.87094,28830.64259,2.3362233,-38.093229,39.645851,-0.4174301,0.03,44,8.655582,
			-0.2759554,25152.63890,28854.40473,-0.4174389,1.5402016,-5.0463547,48,-0.01875],
		[1,84,0.5,24959.05963,29060.57427,2.3106553,-38.022768,41.653542,0.491024,-0.03,48,-8.011242,
			0.035497,24936.31722,29085.94955,0.3315977,-1.078231,7.5161554,50,0.02625]]
	drive.choose(0)
	drive.car.hide()
	drive.car.freeze = true
	for r: Array in rows:
		var field := Field.new()
		field.setup(drive.level,drive.fleet,5,false,2)
		var i: int = r[0]
		field.order.assign([i])
		var node := field.cars[i]
		var effect := field.effects[i]
		var cpu := effect.driver
		effect.flight.steering_slot = r[1]
		var p := Vector3(r[3]-25600,0,r[4]-25600)*Field.Driver.UNIT
		field.progress[i] = field.line.project(p,field.line.lengths[r[1]-1])
		var pose := field._road_pose(i)
		var facing := Vector3(cos(r[5]),0,sin(r[5]))
		var velocity := Vector3(r[6],0,r[7])
		var along := -pose.basis.z.slide(Vector3.UP).normalized()
		field.lane[i] = (p-pose.origin).dot(pose.basis.x)
		field.speed[i] = along.dot(velocity)
		field.lateral[i] = pose.basis.x.dot(velocity)*field.motion_scale
		field.bodies[i].spin = r[8]
		effect.yaw_offset = along.signed_angle_to(facing,Vector3.UP)
		node.transform = Transform3D(Basis.looking_at(facing),p+Vector3.UP*pose.origin.y)
		cpu.motor.lock_angle = r[9]
		cpu.throttle = r[10]*0.01
		cpu.steering = r[11]
		cpu.motor.pull = r[12]
		field.decision_slot = i
		field.decision_phase = r[2]
		cpu.motor.phase = r[2]
		field.advance(2*Field.STEP,drive.level,drive.car,2,false)
		var target := Vector3(r[13]-25600,0,r[14]-25600)*Field.Driver.UNIT
		check((target-node.position).slide(Vector3.UP).length()<0.002,"Weg während des Befehlswechsels")
		check(absf(field.bodies[i].spin-r[15])<0.0001,"Neuer Einschlag wirkt erst im folgenden Schritt")
		check(absf(cpu.side-r[16])<0.0001 and absf(cpu.steering-r[17])<0.001,"Lenken vom erreichten Punkt")
		check(roundi(cpu.throttle*100)==r[18] and absf(cpu.motor.lock_angle-r[19])<0.00001,"Gas und Radwinkel")

func schedule(rate: int) -> Array[float]:
	var times: Array[float] = []
	if rate==0:
		times.assign([0.005,0.038,0.012,0.05,1.0/6-0.105])
	else:
		for i in int(rate/6.0):
			times.append(1.0/rate)
	return times

func simulate(track: int, rate: int, full: bool) -> Array:
	drive.choose(track)
	var level := drive.level
	var field := Field.new()
	field.setup(level,drive.fleet,5,false,2)
	drive.car.hide()
	drive.car.freeze = true
	seed(2601+track)
	var samples := []
	var counts := [0,0]
	field.impact.connect(func(_point, _water): counts[0]+=1)
	field.bump.connect(func(_point, _speed, _velocity): counts[1]+=1)
	var lap := [0,0,0,0,0,0]
	var times := schedule(rate)
	for k in (870 if full else 48):
		for dt in times:
			level.clock += dt
			field.advance(dt,level,drive.car,2,false)
			if not rate:
				# Mesh displacements from rendering must not move any
				# wheel probe used on a subsequent landing.
				for i in range(1,6):
					var center := field.display_position(i,0.5)
					drive.camera.vehicle(field.cars[i],center)
		check(field.physics_ticks==12*(k+1) and absf(field.time_left)<1e-8,"Zwölf Schritte pro Sechstelsekunde")
		var sample := [counts.duplicate(),field.order.duplicate(),field.decision_slot]
		for i in range(1,6):
			var car := field.cars[i]
			var effect := field.effects[i]
			if field.progress[i]>=field.line.length and not lap[i]:
				lap[i] = k+1
			sample.append([car.transform,field.speed[i],field.lateral[i],field.bodies[i].spin,
					field.progress[i],effect.section,effect.mask,effect.flight.jump,effect.driver.turbo.starts,
					effect.driver.stuck,car.visible])
		samples.append(sample)
		if lap.slice(1).min()>0:
			break
	if full:
		check(lap.slice(1).min()>0,"Alle fünf Gegner im Ziel")
	print("Kurs ",track," | Hz ",rate if rate else "variabel"," | Stichproben ",samples.size(),
			" | Rücksetzungen ",counts[0]," | Stöße ",counts[1])
	return samples

func finish_between_steps() -> void:
	drive.choose(0)
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	var car := drive.car
	car.show()
	car.freeze = true
	for i in range(1,5):
		field.racers[i].laps = 1
	field.racers[0].quarters = 3
	field.racers[0].last_probe = field.racers[0].count-1
	car.flight.road_slots = PackedInt32Array([178,178,0,0])
	field.progress[0] = field.line.length-1
	car.position = field.line.at(1)
	field.advance(Field.STEP*0.5,drive.level,car,2,true)
	check(field.physics_ticks==0 and field.dropped==[5] and field.order.size()==5,"Überfahrt zwischen zwei Schritten")
	field.advance(Field.STEP*0.5,drive.level,car,2,true)
	check(field.physics_ticks==1 and field.dropped==[5] and field.order.size()==5,"Keine doppelte Ausscheidung")

func flight_between_steps() -> void:
	drive.choose(0)
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	var car := drive.car
	car.show()
	car.freeze = true
	car.position.y += 45
	car.flight.start(0.5,-0.8,0,0)
	var velocity := Vector3.RIGHT*35
	for tick in 2:
		velocity = field.advance(Field.STEP*0.5,drive.level,car,2,false,velocity,0.25)
		check(car.flight.spin== -0.8 and car.flight.yaw==0.5,"Keine alte Drehung im Flug übernehmen")
		check(velocity==Vector3.RIGHT*35,"Geschwindigkeit ohne Luftkontakt")

# School bus, pro class, no player inputs. The five force readings
# precede the first movement. Turbo charge drops on the next sample.
func green_light() -> void:
	var race := drive.race
	race.mode = race.SINGLE
	race.track = 0
	race.slot = 0
	race.skill = 2
	var forces := [7200,17600,15400,15200,15400]
	var turns := [2,-2,3,-7,-3]
	var nitro := [[2,3,5],[],[2,3,4,5],[],[4],[],[1,2,3,4]]
	var positions := [Vector2(109.9244,-30.6475),Vector2(119.1296,-33.1561),
			Vector2(117.3131,-28.0718),Vector2(126.7493,-30.4983),Vector2(124.9670,-25.4007)]
	for rate in [36,72,120]:
		race.start()
		var field := race.field
		race.step(170.0/36)
		for i in range(1,6):
			check(field.effects[i].driver.throttle==0,"Kein Befehl bis Ampelschritt 170")
		while race.countdown>1.0/rate+1e-8:
			race.step(1.0/rate)
		for i in range(1,6):
			var cpu := field.effects[i].driver
			check(cpu.throttle==1 and not cpu.turbo.active and cpu.motor.pull==0,"Gas vorgemerkt, Bremse hält")
		race.step(race.countdown)
		check(race.state==race.RUNNING and field.physics_ticks==0,"Freigabe vor erster Bewegung")
		for i in range(1,6):
			var cpu := field.effects[i].driver
			check(int(cpu.steering)==turns[i-1] and cpu.stuck==(36 if i==2 else 30),"Einschlag und erster Befehl bei Grün")
			check(cpu.turbo.active==(i in nitro[0]) and cpu.turbo.charge==100,"Nitrowahl bei Grün")
			check(absf(cpu.motor.pull*field.bodies[i].mass-forces[i-1])<1,"Zugkraft bei Grün")
		for t in int(rate/6.0):
			field.advance(1.0/rate,drive.level,drive.car,2,false)
		for i in range(1,6):
			var p := field.cars[i].position
			check(Vector2(p.x,p.z).distance_to(positions[i-1])<0.005,"Startplatz %d nach 1/6 s bei %d Hz" % [i,rate])
	for track in range(1,7):
		race.track = track
		race.start()
		race.step(race.duration)
		for i in range(1,6):
			var cpu := race.field.effects[i].driver
			var boost: bool = i in nitro[track]
			check(cpu.turbo.active==boost,"Nitro bei Grün auf Strecke %d, Wagen %d" % [track,i])
			if track==4 and i==5:
				check(int(cpu.steering)==10,"Lenkbefehl auf der österreichischen Steigung")

# Milliseconds at the first Windows frame, last frame before decisions,
# last red frame and green. Only the clock is supplied to the simulation.
# Expected columns: next decision, driver with an extra turn (0 if none),
# sample time after green, motion count and XZ of the second opponent.
func loaded_starts() -> void:
	var samples := [
		[1137,4711,5534,5562,3,2,171,12,119.1296,-33.1561],
		[1378,4700,5551,5579,1,5,170,12,26.9707,131.2544],
		[1311,4706,5551,5579,3,2,170,13,-248.7365,222.1668],
		[3671,4718,5535,5565,1,0,170,14,146.1539,-10.0883],
		[3645,4716,5531,5559,2,0,168,13,-135.1476,-141.1197],
		[3771,4703,5546,5574,4,3,170,13,47.4212,96.7735],
		[3780,4713,5539,5567,4,3,168,12,-26.0174,167.7438]]
	var race := drive.race
	race.mode = race.SINGLE
	race.slot = 0
	race.skill = 2
	for track in samples.size():
		var row: Array = samples[track]
		race.track = track
		recorded_start(race,row[0])
		var field := race.field
		check(field.grid_steps==21 and race.time==0,"Begrenzte Bewegung beim Laden")
		for i in range(1,4):
			race.step((row[i]-row[i-1])*0.001)
		check(race.state==race.RUNNING and race.time==0 and field.race_clock==0,"Uhr bei Grün")
		check(field.decision_slot==row[4],"Nächster Fahrer auf Kurs %d" % track)
		for i in range(1,6):
			check(field.effects[i].driver.stuck==(36 if i==row[5] else 30),"Rangierzähler %d/%d" % [track,i])
		race.step(row[6]*0.001)
		var p := field.cars[2].position
		check(field.physics_ticks==row[7],"Restzeit seit Grün auf Kurs %d" % track)
		check(Vector2(p.x,p.z).distance_to(Vector2(row[8],row[9]))<0.005,"Anfahrt auf Kurs %d" % track)
		if track==3:
			var driver := field.effects[2].driver
			check(driver.stuck==36,"Kurz vor der Geschwindigkeitsprüfung")
			race.step(0.030)
			check(driver.stuck==0,"Freie Fahrt vor dem Stoß in Brasilien")
			race.step(0.170)
			check(not driver.backing and driver.throttle==1,"Kein Rückwärtsgang nach dem Stoß")
	# Run the Brazilian start through normal fixed-rate game steps too.
	race.track = 3
	for rate in [36,72,120]:
		recorded_start(race,3671)
		var field := race.field
		race.suspend()
		race.step(2)
		check(field.grid_steps==21 and is_equal_approx(race.countdown,race.duration-3.671),"Pause beim Laden")
		race.resume_race()
		for i in 2*rate:
			if race.state!=race.GRID:
				break
			race.step(1.0/rate)
		check(race.state==race.RUNNING and field.grid_steps==156 and field.decision_slot==1,
				"Erster Befehl nach dem Laden bei %d Hz" % rate)
		check(field.physics_ticks==1 and field.time_left>=0 and field.time_left<Field.STEP,
				"Bewegung im ersten grünen Bild bei %d Hz" % rate)
	race.start()
	check(race.state==race.GRID and race.light==0 and race.countdown==race.duration
		and race.field.grid_steps==0 and race.field.grid_delay==0 and drive.level.clock==0,
		"Neues Startfeld mit vollständiger Ampelzeit")

# Follow the standing bus and the entire field up to three recorded
# commands. The later-slot car in Austria is about 70 cm further back
# when driver 3 looks for the nearest car than when it is drawn.
func passing() -> void:
	var race := drive.race
	race.mode = race.SINGLE
	race.slot = 0
	race.skill = 2
	for row: Array in [
			[0,1137,4711,5534,5562,102,4,116.7687,-33.0258,6.8070],
			[1,1378,4700,5551,5579,91,3,61.0664,127.4981,-37.0654],
			[4,3645,4716,5531,5559,113,3,-120.1341,-183.3247,16.3314]]:
		race.track = row[0]
		recorded_start(race,row[1])
		for i in range(2,5):
			race.step((row[i]-row[i-1])*0.001)
		var field := race.field
		drive.set_physics_process(true)
		for tick in 240:
			await physics_frame
			if field.physics_ticks>=row[5]:
				break
		drive.set_physics_process(false)
		var pos := field.cars[row[6]].position
		var steering := field.effects[row[6]].driver.steering
		check(field.physics_ticks==row[5],"Zeitpunkt des Lenkbefehls")
		check(Vector2(pos.x,pos.z).distance_to(Vector2(row[7],row[8]))<0.005,"Weg beim Ausweichen auf Kurs %d" % race.track)
		check(absf(steering-row[9])<0.01,"Lenken im Verkehr auf Kurs %d" % race.track)

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	drive.set_physics_process(false)
	var tracks := OS.get_cmdline_user_args()
	var full := not tracks.is_empty()
	if not full:
		tracks.append("0")
	for id in tracks:
		var expected := simulate(id.to_int(),72,full)
		for rate in ([30,120] if full else [30,120,0]):
			var actual := simulate(id.to_int(),rate,full)
			check(actual.size()==expected.size(),"Gleiches Zielintervall")
			for i in mini(actual.size(),expected.size()):
				if actual[i]!=expected[i]:
					check(false,"Abweichung bei %d Hz nach %d Schritten" % [rate,(i+1)*12])
					break
		await process_frame
	finish_between_steps()
	flight_between_steps()
	steering_timing()
	green_light()
	loaded_starts()
	await passing()
	print("Gegnertakt | Fehler ",failures)
	quit(0 if failures==0 else 1)
