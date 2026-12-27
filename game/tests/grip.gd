extends "res://tests/course.gd"
## Reproduce tyre coefficients independently of the suspension and the AI path.
const Drive = preload("../tracks/drive.gd")
const Handling = preload("../tracks/handling.gd")
const Flight = preload("../tracks/flight.gd")

func matches(motor: Handling, mean: float, forward: float, side: float) -> bool:
	var grip := motor.longitudinal(motor.road_mean)
	return absf(motor.road_mean-mean)<0.00001 and absf(grip-forward)<0.00001 \
			and absf(grip*motor.class_grip-side)<0.00001

func sample(motor: Handling, flight: Flight, point: Vector3, yaw: float, scale: float,
		expected: Array, forward: float, side: float) -> void:
	var road := Vector3((point.x-25600)*0.045,(point.y-5)*0.021,(point.z-25600)*0.045)
	motor.reset()
	flight.reset()
	flight.tyres(motor,road,1.5*PI-yaw,(scale-1)*220/3.6,Flight.STEP)
	check(flight.codes==PackedInt32Array(expected),"Belag an den vier Ecken %s" % flight.codes)
	check(motor.rear_code==expected[0] and matches(motor,4.25,forward,side),"Haftung für Modell %d" % motor.slot)

func replay(source: Handling, path: String) -> void:
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(path))
	var drivers := {}
	var count := 0
	for r: Array in rows:
		var key := Vector3i(int(r[0]),int(r[1]),int(r[2]))
		if not drivers.has(key):
			var driver := Handling.new()
			driver.cpu = r[1]
			driver.slot = key.x
			driver.surfaces = source.surfaces
			driver.rows = source.rows
			driver.rival_grip = source.rival_grip
			driver.rival_engine = source.rival_engine
			driver.select_class(key.z)
			drivers[key] = driver
		var motor: Handling = drivers[key]
		motor.read_road(PackedInt32Array(r[3]))
		if matches(motor,r[4],r[5],r[6]):
			count += 1
	print(path.get_file()," | Haftung ",count," / ",rows.size())
	check(count>0 and count==rows.size(),"Vergleich mit der Windows-Fassung")

# At 120 Hz the second 72 Hz tyre sample lies between ticks 1 and 2.
# Compare the four heights to a direct sample on the same trajectory.
func timing(motor: Handling, flight: Flight) -> void:
	var road := Vector3(25.272208,5.35,94.81604)
	var yaw := 1.5*PI-2.0995869
	var delta := Vector3(-0.18604,0.042,0.31307)
	motor.reset()
	flight.reset()
	flight.tyres(motor,road,yaw,28,Flight.STEP)
	flight.tyres(motor,road+delta,yaw+0.01,27,Flight.STEP)
	check(is_equal_approx(flight.rail_kmh,28*3.6) and is_equal_approx(flight.next_footprint_kmh,27*3.6),
			"Kontur vor dem Abbremsen bei 72 Hz")
	var expected := flight.elevations.duplicate()
	motor.reset()
	flight.reset()
	for tick in 3:
		var step := tick*0.6
		flight.tyres(motor,road+delta*step,yaw+step*0.01,28-step,1.0/120)
	check(is_equal_approx(flight.rail_kmh,28*3.6) and is_equal_approx(flight.next_footprint_kmh,27*3.6),
			"Kontur vor dem Abbremsen bei 120 Hz")
	for i in 4:
		check(absf(flight.elevations[i]-expected[i])<0.00001,"Gleiche Bodenhöhe bei 72 und 120 Hz")

# The full rear probe sees rock over the lower road. The compact
# suspension still finds road 21, but it must not redirect the driver.
func landing(motor: Handling, flight: Flight) -> void:
	var yaw := -0.2048286
	var road := Vector3(-79.40723,4.996263,-43.90737)
	motor.reset()
	flight.reset()
	flight.steering_slot = 104
	flight._read_tyres(motor,Vector3(-96.08,7.99,11.53),yaw,76.1)
	check(flight.road_slots[0]==63 and flight.road_slots[1]==63 and flight.codes[0]==21,
			"Zweite Bodenmessung über der Kreuzung")
	check(flight.steering_slot==104,"Felskante ändert die Fahrtrichtung nicht")
	flight.start(yaw,0,0,0)
	flight.touchdown(road.y,6)
	for tick in 8:
		flight.tyres(motor,road,yaw,75.0,1.0/120)
		check(flight.road_slots[0]==108 and flight.steering_slot==(104 if tick<7 else 108),
				"Fünfte Bodenmessung bei 120 Hz")
	flight.reset()

func snow(drive: Drive) -> void:
	drive.race.track = 4
	drive.race.mode = drive.race.TRIAL
	drive.race.start()
	drive.race.countdown = 0.01
	for i in 6:
		await physics_frame
	var car := drive.car
	var point := Vector3(-978.546122*0.045,103.264291*0.021,-5612.528528*0.045)
	car.reset_at(point+Vector3.UP*car.height,(1.18719802-1)*220/3.6,1.5*PI-5.55096559)
	await physics_frame
	check(car.contacts>=2 and car.rear_surface==4,"Bodenkontakt an der Schneekante")
	check(car.flight.codes==PackedInt32Array([14,4,14,19]),"Drei Ecken auf Schnee %s" % car.flight.codes)
	check(absf(car.surface_mean-2.6275)<0.00001 and matches(car.handling,2.6275,3.153,4.0989),
			"Haftung des fahrenden Busses %f" % car.surface_mean)

func run() -> void:
	var drive := Drive.new()
	root.add_child(drive)
	drive.race.track = 0
	drive.race.skill = 2
	drive.race.start()
	var motor := drive.car.handling
	var field := drive.race.field
	if not motor or motor.rival_grip.size()!=45 or not drive.car.flight.grid or field.models!=[5,9,6,1,3,4]:
		printerr("Kanada, Profi-Feld oder Haftungstabelle fehlt")
		quit(1)
		return
	timing(motor,drive.car.flight)
	landing(motor,drive.car.flight)
	# Canada, mixed road on opposite axles and along one side.
	sample(motor,drive.car.flight,Vector3(26131.07557,168.26543,22632.36445),
			3.34559887,1.02139821,[0,0,1,1],5.1,6.63)
	sample(field.effects[1].driver.motor,field.effects[1].flight,Vector3(24995.29243,-191.22546,22067.22284),
			4.07623197,1.04609533,[1,1,0,0],5.525,9.11625)
	sample(field.effects[2].driver.motor,field.effects[2].flight,Vector3(24100.30796,-192.25022,22054.7168),
			3.13370259,1.7882832,[1,0,0,1],5.525,9.3925)
	motor.read_road(PackedInt32Array([14,14,19,19]))
	check(matches(motor,1.755,2.106,2.7378) and motor.rear_code==4,"Schnee und Eis")
	motor.read_road(PackedInt32Array([110,19,24,24]))
	check(matches(motor,1.755,2.106,2.7378) and motor.rear_code==-1,"Letzte Haftung bei Felskontakt")
	motor.read_road(PackedInt32Array([19,19,19,19]))
	check(matches(motor,0.01,0.012,0.0156),"Eis")
	motor.reset()
	check(motor.road_mean==0.4 and motor.rear_code==-1,"Keine Haftung vom vorigen Start übernehmen")
	var cpu := field.effects[1].driver.motor
	for skill in 4:
		cpu.select_class(skill)
		check(is_equal_approx(cpu.class_grip,[1.37,1.5,1.65,1.65][skill]),"Seitenführung Klasse %d" % skill)
	for path in OS.get_cmdline_user_args():
		replay(motor,path)
	await snow(drive)
	print("Reifenhaftung | Fehler ",failures)
	quit(0 if failures==0 else 1)
