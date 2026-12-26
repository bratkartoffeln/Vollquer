extends "res://tests/course.gd"
## Compare at exact 1/6 second boundaries, with the player and hazards absent.
## Pass course numbers after -- for a full lap instead of the short start.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
var drive: Drive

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
	print("Gegnertakt | Fehler ",failures)
	quit(0 if failures==0 else 1)
