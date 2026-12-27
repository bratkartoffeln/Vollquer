extends "res://tests/course.gd"
## Isolate driver inputs from lane tracking and the vehicle integrator.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Driver = preload("../tracks/rival_driver.gd")

func direction(yaw: float) -> Vector3:
	return Vector3(cos(yaw),0,sin(yaw))

func sample(field: Field, r: Array) -> Driver:
	var driver := field.effects[int(r[0])].driver
	var point := Vector3(r[2]-25600,0,r[3]-25600)*Driver.UNIT
	driver.bearings(field.course,field.line,int(r[1]),0)
	driver.aim(point,direction(r[4]),field.course,2,r[6]/3.6,direction(r[5]),
			r[7]*Driver.UNIT,Vector2(r[8],r[9])*Driver.UNIT,r[10])
	return driver

func replay(field: Field, path: String) -> void:
	var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(path))
	var gas := 0
	var turn := 0
	var aligned := 0
	var aligned_gas := 0
	var aligned_turn := 0
	for r: Array in rows:
		var driver := sample(field,r)
		var same_gas := int(round(driver.throttle*100))==int(r[11])
		var same_turn := absf(driver.steering-r[12])<1.0
		gas += int(same_gas)
		turn += int(same_turn)
		if absf(driver.side-r[13])<0.001:
			aligned += 1
			aligned_gas += int(same_gas)
			aligned_turn += int(same_turn)
	print(path.get_file()," | Gas ",gas," | Lenkung ",turn," / ",rows.size(),
			" | bei gleichem Seitenverhältnis ",aligned_gas," und ",aligned_turn," / ",aligned)

func parade(drive: Drive) -> void:
	drive.race.mode = drive.race.CUP
	drive.race.reset_series()
	drive.race.skill = 2
	drive.race.slot = 0
	drive.race.start()
	var field := drive.race.field
	var car := drive.car
	drive.begin_parade()
	check(drive.parade_driver!=null and drive.parade_driver.motor.slot==5,"Schulbus bei der Siegerehrung")
	# Austria, pro class. Compare commands on a turn and a fast straight
	# without integrating a second trajectory between the measured poses.
	var frame := Drive.Frame.new(0,0)
	field.decision_slot = 0
	drive.parade_distance = field.line.lengths[109]
	car.position = Vector3(-32.02931,26.90979,64.30061)
	car.rotation.y = -2.84602
	car.linear_velocity = Vector3(3.587507,0,24.50356)
	drive._parade_input(frame,1.0/36)
	check(roundi(frame.gas*100)==66 and frame.steer== -1 and not frame.brake,"Ehrenrunde in der Kurve")
	drive.parade_distance = field.line.lengths[131]
	car.position = Vector3(-5.34127,26.51221,212.0149)
	car.rotation.y = -3.796044
	car.linear_velocity = Vector3(-30.00362,0,39.09474)
	for i in 5:
		drive._parade_input(frame,1.0/36)
		check(roundi(frame.gas*100)==66 and frame.steer== -1,"Befehl bis zum nächsten Einsatz halten")
	drive._parade_input(frame,1.0/36)
	check(roundi(frame.gas*100)==79 and roundi(frame.steer*100)== -1 and not frame.brake,"Ehrenrunde auf der Geraden")
	# The centre is already inside the 110 km/h zone. The Windows bus
	# still commands 65% throttle until the rear probes leave slot 99.
	field.decision_slot = 0
	drive.parade_distance = field.line.lengths[98]
	car.position = Vector3(-34.96965,-16.11571,-25.51488)
	car.rotation.y = -4.647513
	car.linear_velocity = Vector3(-31.38553,0,-0.606529)
	car.flight._read_tyres(car.handling,car.position-car.linear_velocity/72-Vector3.UP*0.105,car.rotation.y,34.00226)
	drive._parade_input(frame,1.0/36)
	check(field.line.section(drive.parade_distance,0)==100 and drive.parade_driver.cached_section==99,"Hinterachse vor der Bremszone")
	check(roundi(frame.gas*100)==65 and roundi(frame.steer*100)== -79 and not frame.brake,"Gas bis zum hinteren Kontakt")
	var line := field.line
	check(line.steering_section(205,0,0)==203 and line.steering_section(0,0,0)==0,"Letztes Tor vor der Ziellinie")
	var driver := field.effects[1].driver
	driver.bearings(field.course,line,-53,2)
	check(driver.cached_mask==3 and driver.gates.size()==6,"Tatsächlicher Nebenweg vor geplanter Abzweigung")
	driver.bearings(field.course,line,64,3)
	check(driver.cached_mask==2 and driver.gates.size()==6,"Hauptweg am Ende des kurzen Arms")

func run() -> void:
	var drive := Drive.new()
	root.add_child(drive)
	drive.race.track = 0
	drive.race.skill = 2
	drive.race.start()
	var field := drive.race.field
	var level := field.course
	check(level.gate_heights.size()==level.gate_edges.size(),"Höhen der Haupt- und Nebenstrecke")
	for rate: int in [36,72,120]:
		var steps := 0
		for tick in rate:
			var due := field.decisions(1.0/rate)
			if due:
				check(due==1<<((steps+2)%6),"Reihenfolge der Eingaben")
				steps += 1
		check(steps==36,"Eingabetakt bei %d Hz" % rate)
	# Driver, gate, position X/Z, yaw, motion, km/h, nearest centre distance,
	# axle delta X/Z, other side, gas, steering and side in the Windows race.
	var rows := [
		[1,4,26826.124529,24413.202905,3.500227,-2.782941,183.744477,92.305589,147.929655,-13.416365,0.0,63,-9.392439,1.086233],
		[1,5,26648.166381,24355.271119,3.417735,-2.865448,186.986337,88.994755,151.516741,7.428078,0.0,58,22.863167,1.153411],
		[1,8,26080.209868,23927.017833,4.660416,-1.953665,162.185712,134.614731,121.471691,88.728416,0.0,100,11.397915,-1.396391],
		[4,15,26187.818806,21988.881562,4.724046,-1.559136,192.078191,422.042982,-92.473305,-357.549748,-1.23834,52,-23.218798,-1.397495],
		[4,17,26122.509666,21615.261262,4.311084,-1.976625,189.430648,391.316502,-195.255961,-285.739053,2.162151,60,-52.761454,-1.00148],
		[2,65,24160.653589,26078.727559,0.30607,0.292071,191.116457,569.190194,511.421086,101.500677,1.708402,80,-2.465083,1.558931]]
	for r: Array in rows:
		var driver := sample(field,r)
		print("Tor ",r[1]," | Gas ",driver.throttle," | Lenkung ",driver.steering," | Seite ",driver.side)
		check(driver.avoiding==(r[1]>=15),"Ausweichen")
		check(roundi(driver.throttle*100)==r[11] and absf(driver.steering-r[12])<0.005,"Fahrbefehl")
		check(absf(driver.side-r[13])<0.001,"Seitenverhältnis")
	var cpu := field.effects[1].driver
	# The approach is split several gates before either road diverges.
	for gate: Array in [[30,1,23036,21881,23037,22050],[154,2,29680,23500,29614,23637]]:
		for branch in 2:
			cpu.bearings(level,field.line,gate[0],gate[1]*branch)
			var expected := Vector2(gate[2+2*branch]-25600,gate[3+2*branch]-25600)*Driver.UNIT
			check(cpu.gates[0].distance_to(expected)<0.001,"Halbes Tor vor Abzweig %d" % gate[0])
	cpu.zone_command(90,91.9/3.6)
	check(cpu.throttle>0 and cpu.brake==0,"Ganzzahlige Bremsschwelle")
	cpu.zone_command(90,102.5/3.6)
	check(cpu.throttle==0 and cpu.brake==6,"Bremszone unterbricht Gas")
	cpu.motor.road_mean = 4
	cpu.steering = 0
	# The motor stores drag after the second motion step.
	cpu.motor.pull = 0
	cpu.motor.phase = 0
	var next := Vector3.RIGHT*30
	for tick in 2:
		next = cpu.integrate(1.0/72,next,Vector3.RIGHT,0,1)
	check(is_equal_approx(next.x,30) and cpu.motor.pull<0,"Motorbremse erst nach der Messung")
	next = cpu.integrate(1.0/72,next,Vector3.RIGHT,0,1)
	check(next.x<30 and next.x>29,"Ausrollen im Bremsbereich")
	cpu.zone_command(90,200/3.6)
	check(cpu.brake==50,"Obergrenze der Bremse")
	cpu.zone_command(500,30)
	check(cpu.throttle==1 and not cpu.brake,"Vollgas an der Schanze")
	for path in OS.get_cmdline_user_args():
		replay(field,path)
	drive.race.menu()
	drive.choose(0,true)
	var mirrored := Field.new()
	mirrored.setup(drive.level,drive.fleet,5,false,2)
	for r: Array in rows:
		var flipped := r.duplicate()
		flipped[2] = 51200-r[2]
		flipped[4] = PI-r[4]
		flipped[5] = PI-r[5]
		flipped[8] = -r[8]
		flipped[10] = -r[10]
		var driver := sample(mirrored,flipped)
		check(roundi(driver.throttle*100)==r[11] and absf(driver.steering+r[12])<0.005,"Gespiegelte Kurve")
	parade(drive)
	print("Gegnersteuerung | Fehler ",failures)
	quit(0 if failures==0 else 1)
