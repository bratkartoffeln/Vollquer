extends "res://tests/course.gd"
## Isolate driver inputs from lane tracking and the vehicle integrator.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Driver = preload("../tracks/rival_driver.gd")

func direction(yaw: float) -> Vector3:
	return Vector3(cos(yaw),0,sin(yaw))

func sample(field: Field, r: Array, mask := 0) -> Driver:
	if field.course.reflected:
		r = r.duplicate()
		r[2] = 51200-r[2]
		r[4] = PI-r[4]
		r[5] = PI-r[5]
		r[8] = -r[8]
		r[10] = -r[10]
	var driver := field.effects[int(r[0])].driver
	var point := Vector3(r[2]-25600,0,r[3]-25600)*Driver.UNIT
	driver.bearings(field.course,field.line,int(r[1]),mask)
	driver.aim(point,direction(r[4]),field.course,2,r[6]/3.6,direction(r[5]),
			r[7]*Driver.UNIT,Vector2(r[8],r[9])*Driver.UNIT,r[10])
	return driver

func entrances(field: Field) -> void:
	# Windows at the two shared entrances. Last columns are the branch
	# in use and the previous side measurement. Start with the other plan.
	var rows := [
		[4,-34,22152.604485,22030.861412,3.179995,-3.103212,189.074721,793.900255,-492.770961,-568.855123,-1.342703,76,-61.686252,-2.624807,1,-2.745143],
		[3,-34,22103.064027,21626.61269,3.448705,-2.834163,190.632682,1101.590207,-407.964352,561.388835,1.168464,97,6.574242,1.758583,0,2.390546],
		[2,-156,30022.463485,23888.065595,0.925133,0.925134,187.797727,501.272169,-459.635741,-295.94491,1.757711,45,83.895279,1.484874,2,1.339845]]
	var sign_x := -1 if field.course.reflected else 1
	for r: Array in rows:
		var driver := field.effects[r[0]].driver
		driver.side = r[15]*sign_x
		sample(field,r,r[14] ^ (1 if r[1]==-34 else 2))
		check(driver.cached_mask==r[14] and roundi(driver.throttle*100)==r[11],"Weg und Gas am Eingang %d" % r[1])
		check(absf(driver.steering-sign_x*r[12])<(0.1 if r[1]==-156 else 0.005),"Lenkung am Eingang %d" % r[1])
	var cpu := field.effects[1].driver
	cpu.side = -2*sign_x
	cpu.bearings(field.course,field.line,33,2)
	check(cpu.cached_mask==2,"Vor dem Eingang gilt die Planung")
	cpu.bearings(field.course,field.line,-34,2,true)
	check(cpu.cached_mask==2,"Gesperrte Wahl bleibt bestehen")
	cpu.bearings(field.course,field.line,-34,2)
	check(cpu.cached_mask==3,"Freie Wahl berücksichtigt die vorherige Seite")
	cpu.side = 0
	cpu.bearings(field.course,field.line,-34,2)
	check(cpu.cached_mask==2,"Neue Seitenmessung im selben Abschnitt")

func planning(field: Field, car: Drive.Car) -> void:
	var level := field.course
	var effect := field.effects[2]
	var original := level.decisions.duplicate()
	var initial := field.route_random.seed
	check(initial==field.Weather.Random.grid_seed(car.position.x),"Startwert vom ersten Wagen")
	field.route_random.seed = 1
	# Two competing records at the same slot. Only the first applies.
	level.decisions = PackedInt32Array([2,100,1,2,0,0])
	effect.flight.steering_slot = 2
	field.navigate(2,level)
	check(effect.section==2 and effect.mask==0 and not effect.lock_choice,"Tor ohne Fahrbefehl")
	field._decide(2,level,car,2)
	check(effect.mask==3 and effect.lock_choice,"Erster passender Eintrag")
	level.decisions[1] = 0
	field._decide(2,level,car,2)
	check(effect.mask==0 and effect.lock_choice,"Erneute Wahl im gleichen Abschnitt")
	# The two guaranteed decisions consumed 41 and 18467. A skipped
	# section consumes nothing. The next two draws are 6334 and 26500.
	field.plan_route(effect,3,0.75)
	level.decisions[1] = 50
	field.plan_route(effect,2,0.75)
	check(not effect.alternate,"Dritte Ziehung nach festen Entscheidungen")
	field.plan_route(effect,2,0.75)
	check(effect.alternate and field.route_random.draw()==19169,"Ein Wert je passendem Fahrbefehl")
	# Enter the main arm despite the plan. With no new decision, the
	# following lap must still target the alternate approach.
	effect.mask &= ~1
	field.plan_bearings(effect,35,effect.driver)
	check(effect.driver.origin==field.line.main_gates[35],"Tatsächliche Spur hinter der Trennung")
	field.plan_bearings(effect,31,effect.driver)
	check(effect.driver.origin==field.line.side_gates[31],"Wegwahl nach ausgelassenem Entscheidungstor")
	level.decisions = PackedInt32Array([34,0,0])
	effect.driver.side = 2
	field.plan_bearings(effect,34,effect.driver)
	check(effect.driver.origin==field.line.side_gates[34] and not effect.alternate,
			"Am Eingang gilt die vorherige feste Wahl")
	field.plan_bearings(effect,31,effect.driver)
	check(effect.driver.origin==field.line.main_gates[31],"Neue Wahl bei der nächsten Anfahrt")
	field.route_random.seed = initial
	level.decisions = original

func traffic(drive: Drive) -> void:
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2,1)
	var cpu := field.effects[2].driver
	cpu.bearings(field.course,field.line,4,0)
	var car := drive.car
	var body := field.cars[2]
	var second := Drive.Car.new()
	field.duel_car = second
	# The other viewport's display copy is still behind the driver.
	body.transform = Transform3D.IDENTITY
	field.cars[1].position = Vector3.BACK*5
	field.order.assign([2,3,1])
	field.cars[3].position = Vector3.BACK*8
	second.position = Vector3(0,5,-8)
	field.aim_driver(2,cpu,car,2,40,Vector3.FORWARD)
	check(cpu.avoiding,"Bei gleichem Abstand zählt Startplatz vor Rang und Höhenunterschied")
	second.hide()
	field.aim_driver(2,cpu,car,2,40,Vector3.FORWARD)
	check(not cpu.avoiding,"Kein Ausweichen vor ausgeblendeten Wagen")
	field.order.append(0)
	var pose := car.transform
	var frozen := car.freeze
	car.freeze = true
	car.transform = Transform3D(Basis.IDENTITY,Vector3(0,4,-7))
	field.aim_driver(2,cpu,car,2,40,Vector3.FORWARD)
	check(cpu.avoiding,"Spieler bleibt beim Sprung sichtbar")
	car.transform = pose
	car.freeze = frozen
	second.free()

func approaches(field: Field) -> void:
	entrances(field)
	# Both Canadian forks, including the two merges. The last columns
	# give the pending route mask and the sight distance in slots.
	var rows := [
		[2,30,23095.981453,21871.483795,3.234531,-3.04865,193.063808,737.403952,776.520527,156.872165,-1.562961,100,14.309757,2.046757,0,8],
		[4,32,22532.906107,22040.04099,3.154615,-3.128568,188.422724,620.841893,-377.339061,-439.242445,2.189273,57,1.813567,-2.174812,1,3],
		[1,154,29669.766391,23507.200977,0.95986,0.856793,171.997665,2386.772491,-2405.519669,130.560422,1.232952,44,-4.708381,-1.586577,2,1],
		[4,155,29747.22778,23701.688076,1.032716,1.032719,174.571887,981.396481,-1006.067975,-172.876693,1.920473,23,-37.400362,1.835098,2,1],
		[4,-42,21704.407529,24253.768249,1.453355,1.453308,246.764607,866.882068,-642.894739,-644.084819,-1.083693,82,-1.264374,1.002899,0,8],
		[4,-43,21733.920393,24491.943583,1.442628,1.442625,232.054229,841.959275,-607.962935,-645.385809,-1.068685,87,-1.193549,-1.278502,0,8],
		[1,-161,29475.212472,25090.424036,1.910451,1.915404,5.121898,1727.409767,11.171066,-1761.550024,-2.056809,100,73.699194,1.137229,0,8],
		[5,53,21498.378222,24622.700343,0.831467,0.830757,197.117183,517.651004,190.168107,-513.224903,-1.093993,82,-13.415959,1.276031,0,8]]
	for r: Array in rows:
		var sign_x := -1 if field.course.reflected else 1
		var driver := sample(field,r,r[14])
		check(driver.sight==r[15] and roundi(driver.throttle*100)==r[11],"Sicht und Gas an Tor %d" % r[1])
		check(absf(driver.steering-sign_x*r[12])<0.005,"Lenkziel an Tor %d" % r[1])
		check(absf(driver.side-sign_x*r[13])<0.001,"Straßenbreite an Tor %d" % r[1])
	var line := field.line
	for step in field.course.lookahead:
		check(line.sight_gate(-43,step,1)==line.main_gates[55],"Kurzer Arm endet vor Tor 55")
		check(line.sight_gate(-161,step,2)==line.main_gates[174],"Zweite Einmündung in Kanada")
	check(line.sight_gate(53,1,0)==line.main_gates[55],"Einmündung auch auf dem langen Arm überspringen")
	check(line.sight_gate(175,1,0)==line.main_gates[178] and line.sight_gate(175,4,0)==line.main_gates[0],
			"Zielgerade mit wiederholtem letztem Tor")
	check(line.sight_gate(176,1,0)==line.main_gates[0],"Letzte Fahrbahnmarke vor dem Ziel")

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

func iceland(drive: Drive) -> void:
	# Windows, Profi. The approach to each split looks down the side
	# road but measures the gradient on the main road. Gate 84 carries
	# a negative marker on the main road only.
	var rows := [
		[2,75,22900.006717,23489.747593,5.241796,-1.041405,189.61982,732.103107,-769.918291,55.238432,-1.15059,64,12.492019,1],
		[3,84,22465.038074,22120.84407,3.539434,-2.743706,116.69211,1008.935793,981.488623,-325.341153,1.011871,32,92.086187,0],
		[2,113,26271.196289,22769.871803,0.526781,0.53477,222.993496,1752.06194,-1783.197135,-114.842451,-2.633914,86,8.666596,2]]
	for mirror in [false,true]:
		check(drive.choose(5,mirror),"Cape Thor laden")
		var field := Field.new()
		field.setup(drive.level,drive.fleet,5,false,2)
		for r: Array in rows:
			var driver := sample(field,r,r[13])
			check(roundi(driver.throttle*100)==r[11],"Gas an Tor %d" % r[1])
			check(absf(driver.steering-(-r[12] if mirror else r[12]))<0.005,"Lenkung an Tor %d" % r[1])
			check(driver.surface==0,"Reifen behalten den Fahrbahnbelag")
		check(field.line.side_gates[84].surface==0,"Keine Sonderkennung auf der Nebenstrecke")

func brazil(drive: Drive) -> void:
	var rows := [
		[5,205,28920.232399,25593.427361,1.828233,1.828235,139.420205,117.533142,-92.204945,-36.783351,0.0,57,8.972676],
		[5,80,18761.878629,24219.070747,5.558882,-0.727563,178.131484,2121.74755,1413.47757,1595.358993,-2.0897,100,8.858294]]
	for mirror in [false,true]:
		check(drive.choose(3,mirror),"Lost Ruins laden")
		var field := Field.new()
		field.setup(drive.level,drive.fleet,5,false,2)
		for r: Array in rows:
			var driver := sample(field,r)
			check(roundi(driver.throttle*100)==r[11],"Gas an Tor %d" % r[1])
			check(absf(driver.steering-(-r[12] if mirror else r[12]))<0.005,"Lenkung an Tor %d" % r[1])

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
	# Use the pose immediately before the recorded turn. By the time
	# the command is visible, the bus has already rotated 1.16 radians.
	car.position = Vector3(-31.80744,-26.940026,63.577414)
	car.rotation.y = -4.008232
	car.linear_velocity = Vector3(-37.808418,0,29.202446)
	var previous_slot := car.flight.steering_slot
	car.flight.steering_slot = 110
	drive._parade_input(frame,1.0/36)
	car.flight.steering_slot = previous_slot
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
	var main := line.sight_gate(52,0,0)
	var alternate := line.sight_gate(52,0,1)
	check(main.mid==alternate.mid and absf(main.heading-0.306575)<0.00001
			and absf(alternate.heading-0.951281)<0.00001,"Gleicher Eingang mit zwei Fahrtrichtungen")
	check(line.sight_gate(-63,8,1)==line.side_gates[71] and line.sight_gate(63,8,2)==line.main_gates[71],
			"Über die Einmündung bis zur nächsten Gabelung schauen")
	var driver := field.effects[1].driver
	driver.bearings(field.course,line,-53,2)
	check(driver.cached_mask==3 and driver.gates.size()==6,"Tatsächlicher Nebenweg vor geplanter Abzweigung")
	driver.bearings(field.course,line,64,3)
	check(driver.cached_mask==2 and driver.gates.size()==6,"Hauptweg am Ende des kurzen Arms")
	field.decision_slot = 0
	car.flight.steering_slot = 5
	drive._parade_input(frame,1.0/36)
	check(drive.parade_plan.mask==7 and line.player_mask==0,"Ehrenrunde plant die nächste Abzweigung separat")

func speed_limits() -> void:
	var level := Drive.Level.new()
	level.speed_zones = PackedInt32Array([2,130,2,70,-2,90])
	check(Field.speed_zone(level,3)==130,"Erste Tempovorgabe eines Torpaars")
	check(Field.speed_zone(level,-1)==90,"Getrennte Vorgabe für die Nebenstrecke")
	check(Field.speed_zone(level,4)==0,"Freie Fahrt ohne Vorgabe")
	level.speed_zones.append_array([4,80])
	check(Field.speed_zone(level,5)==80,"Nachträglich angefügte Tempozone")
	level.speed_zones[1] = 125
	check(Field.speed_zone(level,2)==125,"Geänderte Tempozone")
	level.speed_zones = PackedInt32Array([6,60])
	check(Field.speed_zone(level,3)==0 and Field.speed_zone(level,7)==60,"Ausgetauschte Zonentabelle")
	level.free()

func run() -> void:
	speed_limits()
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
			check(cpu.gates[0].mid.distance_to(expected)<0.001,"Halbes Tor vor Abzweig %d" % gate[0])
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
		cpu.engine_step(1.0/72,30)
	check(is_equal_approx(next.x,30) and cpu.motor.pull<0,"Motorbremse erst nach der Messung")
	next = cpu.integrate(1.0/72,next,Vector3.RIGHT,0,1)
	check(next.x<30 and next.x>29,"Ausrollen im Bremsbereich")
	cpu.zone_command(90,200/3.6)
	check(cpu.brake==50,"Obergrenze der Bremse")
	cpu.zone_command(500,30)
	check(cpu.throttle==1 and not cpu.brake,"Vollgas an der Schanze")
	for path in OS.get_cmdline_user_args():
		replay(field,path)
	approaches(field)
	planning(field,drive.car)
	traffic(drive)
	drive.race.menu()
	drive.choose(0,true)
	var mirrored := Field.new()
	mirrored.setup(drive.level,drive.fleet,5,false,2)
	approaches(mirrored)
	for r: Array in rows:
		var driver := sample(mirrored,r)
		check(roundi(driver.throttle*100)==r[11] and absf(driver.steering+r[12])<0.005,"Gespiegelte Kurve")
	iceland(drive)
	brazil(drive)
	parade(drive)
	print("Gegnersteuerung | Fehler ",failures)
	quit(0 if failures==0 else 1)
