extends "res://tests/course.gd"
## School Bus and Monster in the Canadian time trial. Brake during a right turn,
## keep the pedal held through the stop, then let the rack centre.
const Drive = preload("../tracks/drive.gd")
const Handling = preload("../tracks/handling.gd")
const Flight = preload("../tracks/flight.gd")
const ORIGIN_YAW := 1.5*PI
const BUS := [
	# Original steps at 72 Hz rounded to the closest 120 Hz tick,
	# map yaw, velocity XZ in m/s, position XZ in Godot.
	[13,3.7621295,-24.2627954,-14.4870618,78.5962892,-45.8058422],
	[27,3.8212140,-18.4223279,-11.0078349,76.3140419,-47.1690775],
	[40,3.8902322,-12.5878452,-7.5272464,74.6668656,-48.1536864],
	[68,3.9818550,-0.2063432,-0.1251089,73.2726819,-48.9883956],
	[95,3.9802395,1.9016157,2.1157440,73.4043778,-48.8415404],
	[115,3.9771534,5.2517640,5.8069832,73.9997830,-48.1819309],
	[143,3.9761312,10.2377108,11.2968149,75.8421233,-46.1479350]
]

const MONSTER := [
	[13,3.8483039,-27.0465157,-16.8696332,80.6800367,-45.3710347],
	[27,3.9771054,-22.1848655,-13.8465987,78.0350318,-47.0214550],
	[40,4.1565168,-17.3309762,-10.8239267,75.9184799,-48.3428939],
	[53,4.3611643,-12.4817469,-7.8046622,74.3297380,-49.3356853],
	[72,4.5958354,-5.8187717,-3.6475533,73.0061747,-50.1641027],
	[82,4.6632825,-2.1859086,-1.3745307,72.7043047,-50.3535709],
	[105,4.6730772,0.0288585,0.7337457,72.6708618,-50.4686444],
	[125,4.6708925,0.2085810,5.0237859,72.6901845,-49.9940118],
	[142,4.6692516,0.4120659,9.5468507,72.7334841,-48.9766921]
]

# Model, step count, brake lock, surface, steering angle, engine force/mass,
# pitch and bank at both ends, then yaw, spin, VX, VZ before and after.
const WINDOWS := [
	[5,2,1,4,0.30584717,-17.40638525,0.0017309,0.0100136,0.00102079,0.00992509,
		3.67953289,1.41938284,-30.1080191,-17.96351202,3.71214803,1.09239925,-28.64669625,-17.0947596],
	[5,2,1,4,0.46930058,-11.92243447,0.00442913,0.00650479,0.00549383,0.00549305,
		3.80499197,0.56114669,-19.88187333,-11.87780168,3.82121396,0.59104861,-18.42232787,-11.00783493],
	[5,2,0,4,0.00593077,-33.27750301,0.01228234,0.00271191,0.01181464,0.00274893,
		3.97689902,-0.00941668,5.86781713,6.4848496,3.97669666,-0.00747161,6.48729447,7.16655291],
	[6,2,0,4,0.07125,5.4884876,0.00478514,0.00864623,0.00593163,0.00871802,
		3.48363855,0.3003443,-35.10148298,-12.49761377,3.49864964,0.57404638,-35.05224056,-13.07618541],
	[6,2,1,4,0.27931048,-1.40444812,0.01113664,-0.00367882,0.01078725,-0.00378822,
		4.64679077,0.75986957,-3.3965709,-2.13281953,4.66328249,0.5375126,-2.1859086,-1.37453067],
	[6,3,0,4,0.04126889,5.4684878,0.01125092,-0.00701083,0.01180339,-0.00706949,
		4.66880947,-0.00758725,0.49631927,11.3820479,4.66461551,-0.0999653,0.53294145,11.14749695]
]

func compare(drive: Drive, runs: Array) -> void:
	var motor := drive.car.handling
	var worst := Vector3.ZERO
	var locked := 0
	for r: Array in runs:
		motor.slot = int(r[0])
		motor.steering_length = drive.fleet.steering_length(motor.slot)
		motor.lock_angle = r[4]
		var count := int(r[1])
		locked += int(r[2])
		var heading: float = ORIGIN_YAW-r[10]
		var spin: float = -r[11]
		var velocity := Vector3(r[12],0,r[13])
		for i in count:
			motor.grade = Vector2(r[6],r[7]).lerp(Vector2(r[8],r[9]),float(i+1)/count)
			var forward := Vector3.FORWARD.rotated(Vector3.UP,heading)
			velocity = motor.motion(Flight.STEP,velocity,forward,spin,r[5],motor.traction(r[3]),bool(r[2]),r[3])
			spin = velocity.y
			velocity.y = 0
			heading += spin*Flight.STEP
		var error := Vector3(velocity.distance_to(Vector3(r[16],0,r[17])),
				absf(angle_difference(heading,ORIGIN_YAW-r[14])),absf(spin+r[15]))
		worst = worst.max(error)
		check(error.x<0.0002 and error.y<0.00001 and error.z<0.0001,"Bewegung %s" % error)
	print(runs.size()," Intervalle | blockiert ",locked," | größte Abweichung in m/s, rad und rad/s ",worst)

# XZ velocity in the Windows recording at 1/12, 1/6 and 1/4 s,
# starting at the last command with the wheels locked.
const BUS_REVERSE := [Vector2(-0.04917550,-0.05507754),Vector2(0.67573148,0.75536334),Vector2(1.90161568,2.11574404)]
const MONSTER_REVERSE := [Vector2(-0.05306347,-1.28549422),Vector2(-0.01000232,-0.25471602),Vector2(0.05194844,1.31257690)]

func transition(drive: Drive, model: int, hz: int) -> void:
	drive.race.slot = drive.fleet.ORDER.find(model)
	drive.race.start()
	drive.race.countdown = 0.01
	for i in 12:
		await physics_frame
	var car := drive.car
	var motor := car.handling
	if model==5:
		car.reset_at(Vector3(73.28818301,car.height-3.86859519,-48.97905243),0,ORIGIN_YAW-3.97939408)
		car.linear_velocity = Vector3(-1.66102553,0,-0.99822599)*Handling.TRAVEL
		car.angular_velocity = Vector3.DOWN*0.16192893
		motor.lock_angle = 0.88560937
		motor.pull = -1.33299809
	else:
		car.reset_at(Vector3(72.77199282,car.height-3.8849968,-50.31102847),0,ORIGIN_YAW-4.64679077)
		car.linear_velocity = Vector3(-3.39657090,0,-2.13281953)*Handling.TRAVEL
		car.angular_velocity = Vector3.DOWN*0.75986957
		motor.lock_angle = 0.27931048
		motor.pull = -1.40444812
	pedals(0,1,1 if model==5 else 0)
	var bus := model==5
	var first := ceili(float(hz)/36)
	var second := ceili(float(hz)/18)
	for tick in range(1,1+hz/4):
		await physics_frame
		check(car.reversing==(tick>=first),"R erst beim nächsten Motorbefehl")
		if tick==first:
			check(absf(motor.pull-(-0.52086334 if bus else -0.95439126))<0.002,"Letzte Kraft im Vorwärtsgang")
			pedals(0,1,0)
		if tick==second:
			check(absf(motor.pull-(-5.41669067 if bus else -5.76351301))<0.002,"Erste Kraft in R")
		if tick*12%hz==0:
			var index := tick*12/hz-1
			var measured: Vector2 = (BUS_REVERSE if bus else MONSTER_REVERSE)[index]
			var velocity := Vector2(car.linear_velocity.x,car.linear_velocity.z)/Handling.TRAVEL
			var error := velocity.distance_to(measured)
			print(drive.fleet.names[model]," | ",hz," Hz | Schritt ",tick," | Abweichung in m/s ",error)
			check(error<(0.0002 if hz==72 else 0.01),"Vorzeichen und Betrag bei Richtungswechsel")
	if bus and hz==120:
		# Step four starts below 2 m/s, but body +0x98 is still above it.
		car.reset_at(Vector3(73.28818301,car.height-3.86859519,-48.97905243),0,ORIGIN_YAW-3.97939408)
		car.linear_velocity = -car.global_basis.z*3.25*Handling.TRAVEL
		for i in first:
			await physics_frame
		check(car.classic_speed()<2 and motor.command_speed>2 and not car.reversing,"Motor und Automatik lesen denselben Wert")
		for i in second-first:
			await physics_frame
		check(car.reversing,"R beim darauf folgenden Befehl")
		# A forward shove while R is engaged must lock the wheels again.
		car.linear_velocity = -car.global_basis.z*12*Handling.TRAVEL
		for i in first:
			await physics_frame
		check(car.reversing and car.automatic_brake and car.rail_locked,"Vorwärtsschub in R bremst")
		car.linear_velocity = car.global_basis.z*3*Handling.TRAVEL
		for i in first:
			await physics_frame
		check(car.reversing and not car.automatic_brake and not car.rail_locked,"Rückwärts wieder frei")
	pedals(0,0,0)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() and DirAccess.dir_exists_absolute(args[0]):
		folder = args[0]
		args.remove_at(0)
	var drive := Drive.new()
	root.add_child(drive)
	drive.race.track = 0
	drive.race.skill = 2
	drive.race.mode = drive.race.TRIAL
	await manoeuvre(drive,5,BUS)
	await manoeuvre(drive,6,MONSTER)
	compare(drive,WINDOWS)
	for path in args:
		compare(drive,JSON.parse_string(FileAccess.get_file_as_string(path)))
	for hz in [72,120]:
		await process_frame
		Engine.physics_ticks_per_second = hz
		await physics_frame
		for model in [5,6]:
			await transition(drive,model,hz)
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		# Let the mixer release the voices before the test exits.
		OS.delay_msec(300)
		await process_frame
	print("Kurvenbremsung | Fehler ",failures)
	quit(0 if failures==0 else 1)

func manoeuvre(drive: Drive, model: int, marks: Array) -> void:
	print(drive.fleet.names[model])
	drive.race.slot = drive.fleet.ORDER.find(model)
	drive.race.start()
	drive.race.countdown = 0.01
	for i in 12:
		await physics_frame
	var car := drive.car
	var motor := car.handling
	if model==5:
		car.reset_at(Vector3(81.5142442,car.height-3.84771,-44.0641918),0,ORIGIN_YAW-3.6795329)
		car.linear_velocity = Vector3(-30.1080191,0,-17.963512)*Handling.TRAVEL
		car.angular_velocity = Vector3.DOWN*1.4193828
		motor.lock_angle = 0.3058472
		motor.pull = -17.4063853
	else:
		car.reset_at(Vector3(83.8541143,car.height-3.852364,-43.3919923),0,ORIGIN_YAW-3.7180797)
		car.linear_velocity = Vector3(-31.9098222,0,-19.8881401)*Handling.TRAVEL
		car.angular_velocity = Vector3.DOWN*1.7575611
		motor.lock_angle = 0.2297173
		motor.pull = -18.8086355
	pedals(0,1,1)
	var next := 0
	var reverse_tick := 0
	for tick in range(1,marks[-1][0]+1):
		await physics_frame
		# After 30 (bus) or 36 (monster) movement steps the recording
		# contains three 72 Hz steps between commands instead of two.
		# Replay that one longer interval without changing car motion.
		if tick==(50 if model==5 else 60):
			motor.phase -= 0.5
		if car.reversing and not reverse_tick:
			reverse_tick = tick
		if tick==(69 if model==5 else 72):
			pedals(0,1,0)
		var r: Array = marks[next]
		if tick!=r[0]:
			continue
		var distance := Vector2(car.position.x-r[4],car.position.z-r[5]).length()
		var speed := (car.linear_velocity.slide(Vector3.UP)/Handling.TRAVEL-Vector3(r[2],0,r[3])).length()
		var angle := absf(rad_to_deg(angle_difference(car.rotation.y,ORIGIN_YAW-r[1])))
		print("Tick ",tick," | m ",distance," | m/s ",speed," | Grad ",angle," | zurück ",car.reversing)
		check(distance<0.12 and speed<0.35 and angle<0.4,"Manöver bei Schritt %d" % tick)
		# Exactly 24 original steps, without rounding to a nearby frame.
		if tick==40:
			check(distance<0.001,"Bremsweg mit blockierten Rädern nach einer Drittelsekunde")
			check(angle<0.01,"Fahrzeugwinkel mit blockierten Rädern nach einer Drittelsekunde")
		if not folder.is_empty() and tick==40:
			capture("bremsen-%d" % model)
		next += 1
	pedals(0,0,0)
	# The original reports speed at 72 Hz and queries it at 36 Hz.
	# Track the transition itself, including ticks between the marks.
	var expected := 68 if model==5 else 82
	print("Rückwärtsgang | Schritt ",reverse_tick," | Windows ",expected)
	check(absi(reverse_tick-expected)<=1,"Zeitpunkt des Rückwärtsgangs")
	check(car.reversing and not car.systems.explosions and car.systems.contacts.is_empty(),"Freier Übergang in Rückwärtsfahrt")
