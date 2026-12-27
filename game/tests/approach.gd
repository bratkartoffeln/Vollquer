extends "res://tests/course.gd"
## Windows telemetry at throttle release and at the first airborne tick.
const Drive = preload("../tracks/drive.gd")
const RivalFlight = preload("../tracks/rival_flight.gd")
const Field = preload("../tracks/field.gd")
# Track, x, z, m/s, yaw, model, airborne m/s, x, z, outcome, first impact x, z.
# Additional columns start a second trial in midair.
# Bottom y, fall rate, pitch, roll, vx, vz, optional vx, vz and yaw rate after rail contact.
# Rates measured from the first change in heading in the Windows trace.
const CORNERS := {
	0: [Vector3(-0.9405,0,1.485),Vector3(0.891,0,-1.782)],
	1: [Vector3(-0.9405,0,2.1285),Vector3(0.9405,0,-1.9305)],
	2: [Vector3(-0.99,0,2.178),Vector3(0.9405,0,-1.2375)],
	5: [Vector3(-1.1385,0,4.2075),Vector3(1.188,0,-2.376)]
}
# Keyed by the unique starting speed of each run, like IMPACTS below.
# Previous speed, pitch, bank, ticks to the next recorded state. The
# velocity is still increasing during that interval in most recordings.
const RUN_UP := {
	41.4902: Vector4(41.251932,-0.426844,0.028583,2),
	42.3262: Vector4(42.147297,-0.299835,-0.031769,2),
	46.5927: Vector4(46.218113,-0.424308,0.030207,3),
	45.844: Vector4(45.397235,-0.426546,0.029686,2),
	44.4822: Vector4(43.931142,-0.427794,0.028038,2),
	45.703: Vector4(45.241149,-0.295389,-0.024828,2),
	42.6949: Vector4(42.070383,-0.224169,-0.013971,2),
	45.1155: Vector4(44.869658,-0.420679,0.028262,2),
	43.8681: Vector4(43.509526,-0.250417,-0.018664,2),
	45.489: Vector4(45.263058,-0.300949,-0.036466,2),
	44.4933: Vector4(44.175486,-0.268098,-0.022168,2),
	48.1434: Vector4(47.825965,-0.425229,0.030402,2),
	46.2685: Vector4(45.828159,-0.424565,0.026841,2),
	38.518: Vector4(37.84698,-0.154214,-0.013644,2),
	39.6007: Vector4(38.907996,-0.338811,-0.036992,2),
	47.8364: Vector4(47.855527,-0.22517,0.09157,2),
	46.2385: Vector4(46.089468,-0.256586,0.001745,3),
	48.1156: Vector4(47.91927,-0.282562,0.003203,2),
	49.5512: Vector4(49.42172,0.134384,-0.003296,2),
	40.1944: Vector4(39.477553,0.116981,-0.006161,2),
	46.8734: Vector4(46.889947,-0.231349,0.141705,2),
	46.613: Vector4(46.632381,-0.248772,0.195835,2),
	46.3205: Vector4(46.123093,-0.025664,0.0057,3),
	48.9281: Vector4(48.71203,-0.030037,0.011704,2),
	36.6058: Vector4(35.982514,-0.030098,0.009791,2),
}
# When the previous speed already matches the airborne velocity, the
# first Windows record includes one free step after leaving the lip.
const FIRST_FREE := [
	41.4902,45.844,45.703,45.489,44.4933,38.518,39.6007,
	46.2385,48.1156,40.1944,46.8734,46.613,46.3205,36.6058
]
const RUNS := [
	# Two independent Evac runs after calibration.
	[1,-95.4724,-32.5153,41.4902,1.2432,2,33.61182,-106.41134,-36.43633,"Am Felsen abgestürzt",-132.58315,-46.35952,26.28016,-2.60239,0.13435,-0.08513,-31.82461,-10.81427],
	[0,-102.9058,27.1523,42.3262,-0.1172,2,38.60964,-102.12932,20.72662,"",-98.39039,-7.88098,7.81354,-2.46842,0.11266,0.00768,4.51334,-38.34493],
	[1,-96.7311,-32.9947,46.5927,1.2432,0,38.44421,-105.6735,-36.1981,"",-136.31351,-47.71902,26.28358,-3.7018,0.10978,-0.08427,-36.40005,-12.36904],
	[1,-94.7907,-32.2848,45.844,1.2432,0,34.34268,-105.99586,-36.30084,"Am Felsen abgestürzt",-132.28656,-46.28939,26.24393,-2.44821,0.1459,-0.08494,-32.5166,-11.04946],
	[1,-93.2296,-31.713,44.4822,1.2432,0,31.42007,-105.22319,-36.03438,"Am Felsen abgestürzt",-131.16488,-45.97813,26.12857,-2.25605,0.13442,-0.08541,-29.7494,-10.10909],
	[0,-103.3314,30.6425,45.703,-0.1171,0,37.1932,-102.14057,20.82855,"",-98.54141,-6.64139,7.85655,-2.23839,0.122,0.0059,4.34608,-36.9384],
	[0,-103.7442,34.0232,42.6949,-0.1171,0,30.54053,-102.21544,21.45751,"Am Felsen abgestürzt",-99.0178,-2.7598,7.77483,-1.63102,0.10565,0.00549,3.56871,-30.33131],
	[1,-96.8882,-33.1677,45.1155,1.2395,5,39.40974,-107.90424,-37.09166,"",-136.33396,-47.69536,26.31442,-2.61378,0.11223,-0.13443,-37.26714,-12.8175],
	[0,-103.285,30.2046,43.8681,-0.1172,5,38.93767,-101.95928,19.16822,"Am Felsen abgestürzt",-98.33603,-7.03708,7.79519,-1.51606,0.12751,0.05835,4.55168,-38.67072,15.31484,-33.35903,-1.20024],
	[0,-102.8087,26.3127,45.489,-0.1172,5,42.4306,-101.8275,18.05252,"",-96.188308,-10.926169,7.87979,-1.57464,0.11988,0.05691,4.96,-42.1397,16.74421,-36.32412,-1.31411],
	[0,-103.1366,28.9859,44.4933,-0.1172,5,40.02779,-101.85602,18.30048,"",-97.33313,-8.89215,7.8687,-1.42009,0.11958,0.05757,4.67911,-39.75336,15.78971,-34.27021,-1.23898],
	[1,-96.3583,-32.8491,48.1434,1.2432,1,39.3361,-106.01798,-36.29998,"",-136.5056,-47.75363,26.27933,-3.62604,0.11715,-0.08416,-37.24451,-12.65605],
	[1,-93.9741,-31.9764,46.2685,1.2432,1,35.04225,-105.89342,-36.25053,"Am Felsen abgestürzt",-132.64465,-46.30268,26.23598,-2.93462,0.12388,-0.08485,-33.17897,-11.27454],
	[0,-104.0361,36.4563,38.518,-0.1171,0,23.74509,-102.20702,21.39335,"Am Felsen abgestürzt",-99.38434,0.87644,7.73039,-0.59033,0.14567,0.00507,2.77465,-23.58242],
	[2,-200.786,91.8825,39.6007,1.1053,0,31.7019,-209.1894,87.5441,"Ins Wasser gefallen",-228.3578,77.3391,-33.315407,-1.690997,0.144667,0.085662,-28.329089,-14.229282],
	[5,68.8725,-93.2847,47.8364,-2.2564,0,40.0827,75.3447,-87.9811,"",92.6401,-73.6662,15.897832,-2.850522,0.108511,0.054367,31.025671,25.377752],
	[4,108.9632,-9.7635,46.2385,3.0509,5,41.0813,107.8303,2.4415,"Am Felsen abgestürzt",105.6731,24.68,-11.703756,-1.462244,0.131898,-0.095478,-3.719878,40.912567],
	[4,108.9677,-9.8895,48.1156,3.0509,0,38.7658,108.0068,0.3948,"Am Felsen abgestürzt",105.7835,23.2234,-11.688015,-2.114320,0.120242,-0.100068,-3.510026,38.606558],
	[3,146.2682,-205.2376,49.5512,3.1099,0,42.0152,145.9903,-196.5164,"",144.2745,-150.8208,14.036945,1.255588,0.072257,-0.038482,-1.330522,41.994122],
	[3,144.4924,-206.5161,40.1944,3.0438,0,32.8666,143.5085,-196.54,"Sprung verfehlt",139.8949,-164.9719,13.937749,2.0,0.110301,-0.107074,-3.207909,32.709676],
	[5,67.41,-94.4715,46.8734,-2.2565,5,40.737,77.487,-86.218,"Am Felsen abgestürzt",90.6854,-75.3122,15.846652,-1.176135,0.142649,0.043281,31.530382,25.794081],
	[5,72.1886,-90.552,46.613,-2.2565,5,43.7675,77.8832,-85.8946,"",94.9237,-71.8113,15.864013,-1.269862,0.107364,-0.042841,33.876021,27.712979],
	[6,-52.966,-31.2765,46.3205,0.0383,5,41.5164,-53.4496,-43.8844,"",-54.7637,-74.8137,-1.574376,-0.003225,0.108962,0.073350,-1.590672,-41.485921],
	[6,-53.0045,-32.2823,48.9281,0.0383,0,41.4243,-53.336,-40.9269,"",-54.6885,-72.7102,-1.579234,-0.272665,0.104945,0.084515,-1.587004,-41.393930],
	[6,-53.104,-31.0007,36.6058,0.0446,0,28.9652,-53.5478,-40.9386,"Am Felsen abgestürzt",-54.5959,-62.1815,-1.574662,-0.009993,0.111991,0.084356,-1.291499,-28.936433],
]
# Mirror the course only. The bus extends 1.188 m on the right, versus
# 1.1385 m on the left. Calculated independently for that corner and the
# segment (102.6,-5.625) to (97.47,-16.02). The front right probe
# first sees SRF 90 before advancing ticks 55, 46 and 50 respectively.
const RIGHT_SIDE := {
	43.8681: Vector3(-15.41960,-33.30733,1.21193),
	45.489: Vector3(-16.68683,-36.35243,1.30771),
	44.4933: Vector3(-15.74821,-34.29069,1.23437)
}
# Measured step and underside height for the unmirrored airborne runs.
const IMPACTS := {
	39.6007: Vector2(56,-37.742361),
	46.2385: Vector2(44,-14.462522),
	48.1156: Vector2(48,-14.468985),
	40.1944: Vector2(85,-4.689008),
	46.8734: Vector2(33,14.392546),
	36.6058: Vector2(61,-9.39346),
	41.4902: Vector2(69,20.734773),
	45.844: Vector2(68,20.80425),
	44.4822: Vector2(74,18.085721),
	46.2685: Vector2(67,21.24306),
	43.8681: Vector2(56,2.923355),
	42.6949: Vector2(67,0.514373),
	38.518: Vector2(76,-3.30686)
}
# Step, sampled ground, rebound rate, ticks from contact to the next
# recorded state. Windows time trials expose only every other tick.
const LANDINGS := {
	47.8364: Vector4(43,14.609792,2.874739,0),
	49.5512: Vector4(94,-7.076821,-3.811118,1),
	46.613: Vector4(37,14.310895,3.265069,1),
	46.3205: Vector4(61,-9.296936,-2.439355,0),
	48.9281: Vector4(62,-9.257354,-2.225467,1),
	42.3262: Vector4(61,3.11851,-1.94632,0),
	46.5927: Vector4(68,21.86756,-1.77964,1),
	45.703: Vector4(60,3.11759,-1.75232,1),
	45.1155: Vector4(61,21.84253,-1.91724,0),
	45.489: Vector4(56,3.12376,-1.72507,1),
	44.4933: Vector4(55,3.12025,-1.71598,1),
	48.1434: Vector4(67,21.87618,-1.95479,0)
}
var drive: Drive
var max_speed_error := 0.0
var max_distance_error := 0.0
var max_impact_error := 0.0
var max_air_error := 0.0
var impacts := PackedFloat64Array()

# Canadian Coop. A 72 Hz sample at the lip still uses the previous
# 43.778 m/s footprint. The new speed would keep the front probes
# on the long baseline and raise the mean by about 24 mm.
func probe_spacing() -> void:
	var sensor := drive.car.flight
	var space := drive.get_world_3d().direct_space_state
	var prior := Vector3(-102.89953,7.07407,27.12889)
	var point := Vector3(-102.83100,7.22938,26.57214)
	sensor.approach(space,1,prior,prior,-0.117119,43.77821,0.0)
	sensor.approach(space,1,point,prior,-0.117119,43.120018,Drive.STEP)
	check(sensor.shortened and absf(sensor.ground-7.208094)<0.0001,"Messabstand an der kanadischen Kante")
	# Hold the same valid footprint and vary only the clearance after
	# gravity. The air flag must not require all four probes to miss.
	for gap in [24.9,25.1]:
		sensor.reset()
		sensor.approach(space,1,prior,prior,-0.117119,43.77821,0.0)
		sensor.rate = -Drive.GRAVITY
		sensor.bottom = sensor.ground+gap*Drive.UNIT
		var lifted := sensor.approach(space,1,prior,prior,-0.117119,43.77821,Drive.STEP)
		check(lifted==(gap>25) and not sensor.released,"Abstand zur Rampe %s" % gap)

# Canadian bus at full throttle. These are one-step displacements from
# the Windows car, paired with the engine velocity in the same sample.
func projected_travel() -> void:
	for row in [
		[4.9127487,7.2815172,-35.8542923,-0.2623557,-0.0058474,0.0989161,-0.4716964],
		[4.9531722,10.0057886,-40.7486796,0.0334031,-0.0042665,0.1360687,-0.5538719],
		[4.9590031,10.5663304,-41.9731648,0.1376789,-0.0621282,0.1430694,-0.5645568]]:
		var forward := Vector3(cos(row[0]),0,sin(row[0]))
		var scale := Drive.Flight.projection(forward,Vector2(row[3],row[4]))
		var delta := Vector3(row[1],0,row[2])*scale*Drive.TRAVEL*Drive.STEP
		check(delta.distance_to(Vector3(row[5],0,row[6]))<0.000001,"Weg an der Schanze %s" % row[0])

func trial(row: Array, mirror: bool, airborne := false) -> void:
	var sign_x := -1.0 if mirror else 1.0
	var ramp := 1 if row[0] in [0,2,5] else 0
	var name := "%s Modell %s Spiegel %s Start %s" % [row[0],row[5],mirror,row[3]]
	if airborne:
		name += " ab Absprung"
	check(drive.choose(row[0],mirror),"Strecke "+name)
	drive.weather.enabled = false
	drive.spawn(3+row[5])
	await physics_frame
	var car := drive.car
	check(car.flight.corners[0].is_equal_approx(CORNERS[row[5]][0]),"Heck "+name)
	check(car.flight.corners[2].is_equal_approx(CORNERS[row[5]][1]),"Front "+name)
	if not mirror and not airborne and row[3]==45.703:
		probe_spacing()
	drive.restore()
	if airborne:
		drive.takeoff = Vector3(sign_x*row[7],row[12]+car.height,row[8])
		car.reset_at(drive.takeoff)
		car.freeze = true
		drive.jump = ramp
		drive.upper_deck = true
		drive.elapsed_time = 0
		drive.flight_hits = 0
		drive.flight_path = Vector3.ZERO
		drive.drop = row[13]
		drive.flight_velocity = Vector3(sign_x*row[16],0,row[17])
		car.flight.start(sign_x*row[4],0,row[14],sign_x*row[15])
	else:
		var at := Vector3(sign_x*row[1],drive.level.lips[ramp].y,row[2])
		var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*4,at-Vector3.UP*4,1)
		var hit := car.get_world_3d().direct_space_state.intersect_ray(ray)
		check(not hit.is_empty(),"Anfahrt "+name)
		if hit.is_empty():
			return
		drive.place_on_road(hit.position,hit.normal,sign_x*row[4],row[3])
		# The recorded speed delta gives the force already consumed.
		# Replay the last full-throttle command in high gear before
		# coasting. A three-step gap starts halfway through a command.
		var prior: Vector4 = RUN_UP[row[3]]
		var motor := car.handling
		motor.grade = Vector2(prior.y,sign_x*prior.z)
		motor.gear = 2
		motor.pull = (row[3]-prior.x)/Drive.STEP-9.81*sin(prior.y)
		# A traction-limited velocity delta is only a lower bound on
		# engine force. Retain the measured pull in that case.
		car.flight.measure(hit.position+Vector3.UP*(5*Drive.UNIT),sign_x*row[4],1+prior.x*3.6/220.0)
		motor.read_road(car.flight.codes)
		var limited := motor.pull>=motor.traction(motor.road_mean)
		motor.phase = 0.5
		if prior.w==2:
			if limited:
				motor.phase = 0.0
			else:
				motor.advance(Drive.STEP,prior.x,1.0)
		pedals(1.0 if prior.w==3 else 0.0,0,0)
		for tick in 90:
			await physics_frame
			if prior.w==3 and motor.phase<0.5:
				pedals(0,0,0)
			if drive.jump>=0:
				break
		check(drive.jump==ramp,"Absprung "+name)
		var speed_error := absf(drive.flight_velocity.length()-row[6])
		var sample := drive.takeoff
		var rate := drive.drop
		if row[3] in FIRST_FREE:
			sample += car.flight.travel(drive.flight_velocity,0,Drive.STEP)
			sample.y -= Drive.Flight.fall(rate,1)
			rate += Drive.GRAVITY
		var distance_error := Vector2(sample.x,sample.z).distance_to(Vector2(sign_x*row[7],row[8]))
		max_speed_error = maxf(max_speed_error,speed_error)
		max_distance_error = maxf(max_distance_error,distance_error)
		if row[0]==3:
			check(absf(rate-row[13])<0.4,"Fallrate beim Absprung "+name)
			check(absf(sample.y-car.height-row[12])<0.06,"Höhe beim Absprung "+name)
		if not mirror and row[5]==2:
			check(speed_error<0.001,"Evac am Absprung "+name)
		check(speed_error<(0.12 if mirror else 0.09),"Tempo "+name)
		check(distance_error<(0.06 if mirror else 0.03),"Position "+name)
	for tick in 200:
		var hits := drive.flight_hits
		await physics_frame
		if airborne and mirror and row.size()==21 and hits!=drive.flight_hits:
			var step := floori(drive.elapsed_time/Drive.Flight.STEP+1e-8)
			check(step=={43.8681:55,45.489:46,44.4933:50}[row[3]],"Stoßzeit "+name)
		if drive.jump<0:
			break
	if row.size()==21:
		var target: Vector3 = RIGHT_SIDE[row[3]] if mirror else Vector3(row[18],row[19],row[20])
		var expected := Vector3(target.x,0,target.y)
		check(drive.flight_hits==1 and car.flight.rail_side==(2 if mirror else 1),"Leitplanke "+name)
		check(drive.flight_velocity.distance_to(expected)<(0.005 if airborne else 0.8),"Ablenkung "+name)
		check(absf(car.flight.spin-target.z)<(0.005 if airborne else 0.06),"Drehung "+name)
		if row[9]=="":
			# The tyres can already slow the spin in the rest of the tick.
			check(absf(car.before_spin.y-car.flight.spin)<0.001,"Drehung bei Bodenkontakt "+name)
			check(absf(car.angular_velocity.y)<=absf(car.flight.spin)+0.001,"Haftung nach der Landung "+name)
	if airborne and not mirror:
		measured_contact(row,ramp,name)
	var contact := car.position
	if row[9]=="":
		contact = drive.last_contact
		if LANDINGS[row[3]].w==1:
			contact = await first_ground_step()
	var impact_error := Vector2(contact.x,contact.z).distance_to(Vector2(sign_x*row[10],row[11]))
	if airborne:
		max_air_error = maxf(max_air_error,impact_error)
	else:
		max_impact_error = maxf(max_impact_error,impact_error)
		impacts.append(impact_error)
		# Independent Evac runs on the USA and Canadian ramps.
		if not mirror and row[5]==2:
			check(impact_error<0.005,"Evac am Hang "+name)
	# Only the unmirrored course has Windows measurements. Reflecting
	# the track leaves the asymmetric vehicle footprint unchanged.
	var tolerance := 0.001 if airborne else 0.1
	if mirror:
		tolerance = 0.2 if airborne else 1.35
	check(impact_error<tolerance,"Aufsetzpunkt "+name)
	check(drive.jump<0 and car.systems.landings==int(row[9]=="") and car.systems.wreck_reason==row[9],
		"Landung "+name+" | "+car.systems.wreck_reason)

	if row[0]==3 and row[9]=="":
		await downhill(sign_x,airborne,contact)

# Read the endpoint before the remaining fraction of the ground step.
func measured_contact(row: Array, ramp: int, label: String) -> void:
	var car := drive.car
	var landed: bool = row[9]==""
	var contact := Vector2.ZERO
	var end := car.position-Vector3.UP*car.height
	if landed:
		var sample: Vector4 = LANDINGS[row[3]]
		contact = Vector2(sample.x,sample.y)
		end = drive.takeoff+drive.flight_path
		end.y = car.flight.landing_mean
		check(absf(car.flight.bounce_rate+sample.w*Drive.GRAVITY-sample.z)<0.0001,"Rückprall "+label)
	else:
		contact = IMPACTS[row[3]]
	check(absf(drive.elapsed_time/Drive.STEP-contact.x)<0.001,"Aufprallzeit "+label)
	check(absf(end.y-contact.y)<0.001,"Bodenhöhe "+label)
	if not landed or LANDINGS[row[3]].w==0:
		check(end.distance_to(Vector3(row[10],contact.y,row[11]))<0.001,"Aufprall in drei Achsen "+label)

	# Give the rival the same measured flight and the real axle mounts.
	var node := Field.vehicle(drive.fleet,row[5])
	var rival := RivalFlight.new()
	rival.configure(drive.fleet.meshes[row[5]*5].get_aabb(),drive.level)
	rival.mass = car.mass
	node.position = Vector3(row[7],row[12],row[8])
	rival.launch(ramp,node,Vector3(row[16],0,row[17]),row[13],row[4],row[14],row[15])
	var result := RivalFlight.FLYING
	for tick in int(contact.x):
		result = rival.fly(drive.level,node,Drive.STEP)
		if result!=RivalFlight.FLYING:
			break
	var expected := RivalFlight.LANDED if landed else RivalFlight.MISSED
	if row[9]=="Ins Wasser gefallen":
		expected = RivalFlight.WATER
	check(result==expected,"Ausgang beim Gegner "+label)
	check(absf(rival.elapsed/Drive.STEP-contact.x)<0.001,"Zeit beim Gegner "+label)
	check(node.position.distance_to(end)<0.001,"Gleicher Aufprall bei 72 und 120 Hz "+label)
	node.free()

# Interpolate the two Jolt frames around the first 72 Hz step on solid
# ground. The Windows time trial sometimes skips the touchdown itself.
func first_ground_step() -> Vector3:
	var time := drive.car.flight.landing_remainder
	var dt := 1.0/Engine.physics_ticks_per_second
	while time<Drive.STEP-1e-8:
		var start := drive.car.position
		await physics_frame
		if time+dt>=Drive.STEP-1e-8:
			return start.lerp(drive.car.position,(Drive.STEP-time)/dt)
		time += dt
	return drive.car.position

# The first Windows sample is one step into the bounce (rate -3.81112,
# preceding road height -7.07682). The second is at contact itself.
func downhill(sign_x: float, airborne: bool, first: Vector3) -> void:
	var car := drive.car
	if airborne:
		check(absf(first.y-car.height+6.99679)<0.002,"Erste Höhe nach der Landung in Brasilien")
	var peak := 0.0
	var lifted := false
	for tick in range(1,145):
		await physics_frame
		peak = maxf(peak,car.position.y-first.y)
		if drive.jump==Drive.Flight.CREST:
			lifted = true
		elif lifted and drive.jump<0:
			var expected := Vector2(142.94929*sign_x,-118.54506)
			var error := Vector2(drive.last_contact.x,drive.last_contact.z).distance_to(expected)
			if airborne:
				check(absf(peak+first.y-car.height+6.27439)<0.002,"Scheitelhöhe am Gefälle")
			check(absf(peak-0.723)<0.05 and absi(tick-128)<=5,"Höhe und Dauer des Rückpralls")
			check(error<(1.0 if airborne else 0.5),"Zweiter Bodenkontakt in Brasilien")
			check(absf(car.flight.bounce_rate+2.317776)<0.05,"Zweiter Rückstoß")
			check(car.systems.landings==1 and not car.systems.wrecked,"Nur eine gewertete Landung")
			print("Brasilien | Rückprall ",peak," m | zweiter Kontakt nach ",tick," Schritten | Abstand ",error," m")
			await second_rebound(sign_x)
			return
	check(false,"Zweiter Bodenkontakt fehlt")

# The second impact still lifts the Coop. The next six distinct
# Windows samples span twelve 72 Hz steps and a rise of 0.256 m.
func second_rebound(sign_x: float) -> void:
	var car := drive.car
	var start := drive.last_contact.y+car.height
	var fraction := car.flight.landing_remainder*Engine.physics_ticks_per_second
	var point := car.position
	var peak := 0.0
	for tick in 20:
		var before := car.position
		await physics_frame
		# The final frame ends the same fraction past step twelve as
		# the landing frame did past the second impact.
		point = car.position.lerp(before,fraction) if tick==19 else car.position
		peak = maxf(peak,point.y-start)
	var expected := Vector2(142.753*sign_x,-112.964)
	var error := Vector2(point.x,point.z).distance_to(expected)
	print("Brasilien | zweiter Rückprall ",peak," m | Abstand ",error," m")
	check(absf(peak-0.256)<0.04 and error<0.7,"Zweiter Rückprall am Gefälle")
	check(drive.jump==Drive.Flight.CREST and car.systems.landings==1 and not car.systems.wrecked,
		"Kein erneuter Rampensprung nach dem zweiten Kontakt")

# Beginner school bus. Windows time trial samples start in midair.
# The crossing should depend on trajectory alone, without a boost flag.
func bus_jump(label: String, ramp: int, point: Vector3, velocity: Vector3,
		heading: float, spin: float, pitch: float, bank: float, drop: float,
		impact: Vector2, reason := "") -> void:
	drive.restore()
	var car := drive.car
	drive.takeoff = point+Vector3.UP*car.height
	car.reset_at(drive.takeoff)
	drive.upper_deck = true
	drive.drop = drop
	car.flight.start(heading,spin,pitch,bank)
	var prior_landings := car.systems.landings
	drive._depart(ramp,velocity)
	for tick in 200:
		drive._fly(1.0/120)
		if drive.jump<0:
			break
	var error := Vector2(car.position.x,car.position.z).distance_to(impact)
	print("Schulbus | ",label," | Abstand ",error," m | ",car.systems.wreck_reason)
	check(drive.jump<0 and error<1.0,"Aufprallpunkt "+label)
	check(car.systems.landings-prior_landings==int(reason=="") and car.systems.wreck_reason==reason,
		"Ausgang "+label)

# Windows time trials from 42.9 to 139.8 km/h.
# Each replay starts at the first airborne sample. Tick counts follow
# from the vertical rates at launch and at the recorded explosion.
func crossing(label: String, point: Vector3, velocity: Vector3, heading: float, spin: float,
		pitch: float, bank: float, drop: float, impact: Vector3, steps: int, contacts: Array = [21,21,21,21]) -> void:
	var reason := "Am Felsen abgestürzt" if contacts[0]==110 else "Sprung verfehlt"
	bus_jump(label,1,point,velocity,heading,spin,pitch,bank,drop,Vector2(impact.x,impact.z),reason)
	var car := drive.car
	var bottom := car.position-Vector3.UP*car.height
	check(bottom.distance_to(impact)<0.001 and absf(drive.elapsed_time/Drive.STEP-steps)<0.001,
		"Ort und Zeitpunkt beim Spieler "+label)
	var codes := PackedInt32Array(contacts)
	check(car.flight.codes==codes,"Messpunkte beim Spieler "+label)

	# Apply the same measured flight to an opponent at 72 Hz.
	var rival := RivalFlight.new()
	rival.configure(drive.fleet.meshes[5*5].get_aabb(),drive.level)
	rival.mass = car.mass
	var node := Node3D.new()
	node.position = point
	rival.launch(1,node,velocity,drop,heading,pitch,bank,spin)
	var result := RivalFlight.FLYING
	for tick in steps:
		result = rival.fly(drive.level,node,Drive.STEP)
		if result!=RivalFlight.FLYING:
			break
	check(result==RivalFlight.MISSED and absf(rival.elapsed/Drive.STEP-steps)<0.001,
		"Aufprallzeit beim Gegner "+label)
	check(node.position.distance_to(impact)<0.001 and rival.codes==codes,"Ort und Messpunkte beim Gegner "+label)
	node.free()

# Windows waterfall samples 294..318. With the throttle released the
# bus uses the last half charge and refills four times before landing.
func airborne_controls() -> void:
	drive.restore()
	var car := drive.car
	var s := car.systems
	var motor := car.handling
	var velocity := Vector3(-43.135251,0,40.589512)
	drive.takeoff = Vector3(-34.603976,6.467076,161.950635)+Vector3.UP*car.height
	car.reset_at(drive.takeoff,0,2.325799)
	drive.upper_deck = true
	drive.drop = 0.067858
	car.flight.start(2.325799,-0.000127,0.097557,-0.078168)
	drive._depart(0,velocity)
	s.energy = 50
	s.classic_turbo.active = true
	s.classic_turbo.phase = 0
	motor.gear = 2
	pedals(0,0,1)
	for tick in 80:
		drive._physics_process(1.0/120)
		if tick==39:
			check(s.boosting and is_equal_approx(s.energy,20),"Nitro nach zwölf Motorschritten")
		if tick==66:
			check(not s.boosting and is_zero_approx(s.energy),"Nitro im Flug verbraucht")
	pedals(0,0,0)
	check(drive.jump==0 and drive.flight_velocity==velocity and is_equal_approx(car.flight.spin,-0.000127),
		"Kein Antrieb oder Einlenken in der Luft")
	check(is_equal_approx(s.energy,1.6) and absf(motor.pull+29.61)<0.02 and motor.lock_angle>0,
		"Nachladen, Motorbremse und Lenkwunsch vor der Landung")
	print("Wasserfall | Restladung ",s.energy," | Motor ",motor.pull," | Tempo ",drive.flight_velocity.length())

func beginner_bus() -> void:
	check(drive.choose(0,false),"Kanada mit Schulbus")
	drive.weather.enabled = false
	drive.spawn(8)
	await physics_frame
	drive.car.handling.select_class(0)
	airborne_controls()
	crossing("Untere Straße langsam",Vector3(-98.279084,7.690819,21.350314),Vector3(2.691541,0,-11.603359),
		-0.227930,0,0.115489,-0.038088,-0.140691,Vector3(-95.539765,-4.413625,10.998913),77)
	crossing("Untere Straße mit Drehung",Vector3(-98.680974,7.687530,21.376031),Vector3(3.129171,0,-14.037599),
		-0.219326,-0.240380,0.100868,-0.028757,-0.712210,Vector3(-95.440467,-4.479440,8.218715),80)
	crossing("Untere Straße",Vector3(-98.580101,7.744106,21.006427),Vector3(3.844192,0,-14.987441),
		-0.251081,-0.000074,0.102604,-0.049235,-1.113516,Vector3(-94.432095,-4.361520,6.849326),82)
	crossing("Straße und Böschung",Vector3(-100.045678,7.741489,20.680044),Vector3(2.282442,0,-18.899354),
		-0.120185,0.000131,0.088352,0.003430,-1.977642,Vector3(-97.383999,-4.674580,1.822072),87,[21,21,110,110])
	crossing("Schräg zum Fels",Vector3(-95.928931,7.753906,21.496081),Vector3(9.047598,0,-19.166375),
		-0.441042,0.056717,0.088911,-0.074710,-2.038041,Vector3(-86.621688,-1.971412,3.576536),80,[110,110,110,110])
	crossing("Kreuzung ohne Nitro",Vector3(-98.293500,7.748660,19.477447),Vector3(8.272183,0,-35.773610),
		-0.234198,-0.500909,0.144466,-0.046984,-0.647977,Vector3(-92.837831,2.882462,-2.942417),51,[110,110,10,10])
	crossing("Spätes Nitro",Vector3(-98.474695,7.733274,20.22243),Vector3(9.708932,0,-38.275276),
		-0.248419,-0.070204,0.130938,-0.061788,-1.050775,Vector3(-91.724118,2.922334,-4.486221),53,[110,110,10,10])
	bus_jump("Knappe Landung mit Nitro",1,Vector3(-98.392804,7.708676,19.617241),Vector3(10.566330,0,-41.973165),
		-0.246614,-0.211545,0.137679,-0.062128,-0.849884,Vector2(-91.077494,-7.504355))
	# Windows sampled the rebound one step after contact. It retains the previous ground height.
	check(absf(drive.elapsed_time/Drive.STEP-51)<0.001 and absf(drive.car.flight.landing_mean-148.611289*Drive.Flight.UNIT)<0.001,
		"Zeit und Bodenhöhe der knappen Landung")
	bus_jump("Kreuzung mit Nitro",1,Vector3(-98.054968,7.953722,18.141794),Vector3(12.186152,0,-58.882678),
		-0.207450,-0.243119,0.134550,-0.045566,-2.832502,Vector2(-87.890241,-26.760730))
	bus_jump("Wasserfall ohne Nitro",0,Vector3(-33.153536,6.461383,161.543475),Vector3(-26.950553,0,25.316555),
		2.324943,-0.000041,0.107848,-0.094138,0.340699,Vector2(-56.973047,184.089849))
	bus_jump("Wasserfall mit Nitro",0,Vector3(-34.603976,6.467076,161.950635),Vector3(-43.135251,0,40.589512),
		2.325799,-0.000127,0.097557,-0.078168,0.067858,Vector2(-73.460522,198.787451))
	# Godot 0.0.95 missed the banked surface at tick 72 after this takeoff.
	bus_jump("Schräge Landefläche",0,Vector3(-33.14129,6.457286,161.3916),Vector3(-30.10479,0,25.11777),
		2.265813,-0.038090,0.098984,-0.097168,0.419193,Vector2(-59.55876,184.0481))

# Beginner bus, Canadian crossing followed by waterfall. Each row gives
# position, yaw/spin, pitch/bank, horizontal velocity, last engine pull,
# steering, bonus and weak counter. Input times count 72 Hz steps.
# Targets are the first Windows airborne sample, not the HUD reading.
const POWERED := [
	[Vector2(-101.670358,34.656194),-0.213131,-0.000219,Vector2(-0.196037,0.005955),
		Vector2(7.748896,-35.804994),1.182013,0.000031,3,17,-1,28,Vector2(-98.2935,19.4774),36.718,-0.648,100],
	[Vector2(-101.689848,34.547062),-0.19754,-0.000276,Vector2(-0.197581,0.002808),
		Vector2(7.210601,-36.025657),0.912027,0.000055,3,25,24,14,Vector2(-98.4747,20.2224),39.488,-1.051,90],
	[Vector2(-100.818257,30.569324),-0.20036,-0.0001,Vector2(-0.262356,-0.005847),
		Vector2(7.281517,-35.854292),1.155023,0.00002,3,28,10,12,Vector2(-98.3928,19.6172),43.283,-0.85,85],
	[Vector2(-104.57611,49.798288),-0.19651,-0.059625,Vector2(-0.022514,0.001745),
		Vector2(7.165919,-35.995079),0.000917,0.008479,2,30,8,49,Vector2(-98.055,18.1418),60.13,-2.833,42.5],
	[Vector2(-22.926681,151.935735),2.325253,-0.0045,Vector2(0.017059,0.039183),
		Vector2(-26.849645,25.237398),0.011739,0.000638,2,25,-1,-1,Vector2(-33.1535,161.5435),36.977,0.341,100],
	[Vector2(-14.790262,143.26806),2.335099,-0.130334,Vector2(0.02381,0.021443),
		Vector2(-26.537917,25.441157),0.135719,0.018504,2,12,6,-1,Vector2(-34.604,161.9506),59.23,0.068,50]
]

# Canadian waterfall, beginner bus. Speed and newly stored pull from
# the same Windows record at a common 72/120 Hz time boundary.
const NITRO_SAMPLES := {
	10: Vector2(36.790350,20.544488),
	20: Vector2(39.692787,55.718778),
	40: Vector2(47.568936,61.630103),
	60: Vector2(55.394692,43.554458)
}

func powered_bus(i: int) -> void:
	var row: Array = POWERED[i]
	drive.spawn(8)
	await physics_frame
	drive.restore()
	var car := drive.car
	var h := car.handling
	h.select_class(0)
	var point := Vector3(row[0].x,0,row[0].y)
	var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*15,point-Vector3.UP*8,1)
	var hit := drive.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(),"Anfahrt mit Gas %d" % i)
	if hit.is_empty():
		return
	drive.place_on_road(hit.position,hit.normal,row[1],row[4].length())
	car.linear_velocity = Vector3(row[4].x,0,row[4].y)*Drive.TRAVEL
	car.angular_velocity.y = row[2]
	h.grade = row[3]
	h.gear = 2
	h.pull = row[5]
	h.lock_angle = row[6]
	h.extra = row[7]
	h.weak_steps = row[8]
	var boost: int = row[9]
	var turn: int = row[10]
	for tick in 110:
		var step := floori((tick+1)*0.3+1e-8)*2
		pedals(1,0,float(turn>0 and step>=turn and step<turn+4))
		if boost>0 and step==boost-2 and step>floori(tick*0.3+1e-8)*2:
			Input.action_press("boost")
		else:
			Input.action_release("boost")
		await physics_frame
		if i==5 and NITRO_SAMPLES.has(tick+1):
			var ref: Vector2 = NITRO_SAMPLES[tick+1]
			var speed_now := car.linear_velocity.slide(Vector3.UP).length()/Drive.TRAVEL
			print("Nitro ",tick+1," | Tempo ",speed_now," | Motor ",h.pull)
			check(absf(speed_now-ref.x)<0.01 and absf(h.pull-ref.y)<0.02,"Nitro am Wasserfall %d" % (tick+1))
		if drive.jump>=0:
			break
	pedals(0,0,0)
	Input.action_release("boost")
	var name := "Schulbus mit Gas %d" % i
	var speed := drive.flight_velocity.length()
	# In three captures the stored velocity already matches the previous
	# step and the pitch has advanced by 0.1 + 0.01. The first recorded
	# airborne state is one free step after the last driven movement.
	var steps := 1 if i in [0,3,4] else 0
	var sample := drive.takeoff+car.flight.travel(drive.flight_velocity,0,steps*Drive.STEP)
	var rate := drive.drop+steps*Drive.GRAVITY
	var error := Vector2(sample.x,sample.z).distance_to(row[11])
	print(name," | Tempo ",speed," | Abstand ",error," | Fallrate ",rate," | Nitro ",car.systems.energy)
	check(drive.jump==(1 if i<4 else 0),name+" Schanze")
	check(absf(speed-row[12])<0.25 and error<0.08,name+" Absprung")
	check(absf(rate-row[13])<0.02 and absf(car.systems.energy-row[14])<=5,name+" Flugbeginn")
	for tick in 200:
		await physics_frame
		if drive.jump<0:
			break
	check(drive.jump<0 and car.systems.landings==int(i>=2),name+" Landung")
	check(car.systems.wreck_reason==("Am Felsen abgestürzt" if i<2 else ""),name+" Gegenhang")
	var targets := [Vector2(-92.837831,-2.942417),Vector2(-91.724118,-4.486221),
			Vector2(-91.077494,-7.504355),Vector2(-87.890241,-26.760730),
			Vector2(-56.973047,184.089849),Vector2(-73.460522,198.787451)]
	# The close crossing (i==2) was sampled one step after contact.
	var at := drive.last_contact if i>=3 else car.position
	if i==2:
		at = await first_ground_step()
	var gap := Vector2(at.x,at.z).distance_to(targets[i])
	print(name," | Aufprall ",gap," m")
	check(gap<0.25,name+" Aufprallort")

func run() -> void:
	projected_travel()
	drive = Drive.new()
	root.add_child(drive)
	for mirror in [false,true]:
		for row in RUNS:
			await trial(row,mirror)
			await trial(row,mirror,true)
		print("Spiegel ",mirror," | maximale Abweichung ",max_speed_error," m/s und ",max_distance_error," m am Absprung, ",max_impact_error," m beim Aufprall")
		print("Nur Flugphase | maximale Abweichung ",max_air_error," m")
		impacts.sort()
		var median := impacts[impacts.size() >> 1]
		print("Median der Aufprallabstände ",median," m")
		check(median<(0.04 if mirror else 0.005),"Median der Anfahrten")
		impacts.clear()
		max_air_error = 0
		max_impact_error = 0
		max_speed_error = 0
		max_distance_error = 0
	await beginner_bus()
	for i in POWERED.size():
		await powered_bus(i)
	drive.queue_free()
	await process_frame
	print("Anfahrten | Fehler ",failures)
	quit(1 if failures else 0)
