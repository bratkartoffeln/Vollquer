extends "res://tests/course.gd"
## Recorded inputs on the Canadian start straight, with the real collision mesh.
const Drive = preload("../tracks/drive.gd")
var drive: Drive

func drive_for(ticks: int, gas: float, brake: float, steer := 0.0) -> void:
	pedals(gas,brake,steer)
	for i in ticks:
		await physics_frame

func restart() -> void:
	drive.safe = 0
	drive.restore()
	await drive_for(100,0,0)

func corner(i: int, turn_in := 47, brush := false) -> void:
	drive.safe = 0
	drive.spawn(3+i)
	await drive_for(94,0,0)
	var car := drive.car
	var start := car.global_transform
	var heading := car.rotation.y
	var turning := false
	var straightening := false
	# Anticipate fast rotation before release. Also test a deliberate
	# brush by turning in later for Banana, Evac and Vegas.
	for tick in 540:
		var local := start.affine_inverse()*car.position
		if local.z < -turn_in:
			turning = true
		var yaw := maxf(0,-car.angular_velocity.y)
		var remaining := maxf(0,yaw-2.2)*0.20
		if turning and angle_difference(car.rotation.y,heading)+remaining > deg_to_rad(58):
			straightening = true
		if straightening and local.x > 27:
			break
		pedals(1,0,1 if turning and not straightening else 0)
		await physics_frame
	pedals(0,0,0)
	var title := drive.fleet.names[i]
	var speed := car.classic_speed()*3.6
	print(title," | km/h ",roundi(speed)," | Kontakte ",car.systems.contacts.size())
	check(straightening and car.position.distance_to(drive.level.points[9])<8,title+" Kurvenausgang")
	check(speed>130 and not car.systems.explosions,title+" Weiterfahrt")
	check(car.systems.contacts.is_empty()!=brush,title+(" Streifkontakt" if brush else " freie Kurve"))

# Timed steering pulse at the same place in the Canadian time trial as
# in the Windows reference. No feedback or corrections during the turn.
func timed_corner(model: int, samples: Array[Vector4], turn_in: float) -> void:
	drive.race.track = 0
	drive.race.skill = 2
	drive.race.mode = drive.race.TRIAL
	drive.race.slot = drive.fleet.ORDER.find(model)
	drive.race.start()
	drive.race.countdown = 0.01
	var car := drive.car
	var grid := car.global_transform
	var heading := car.rotation.y
	var start := -1
	var count := 0
	pedals(1,0,0)
	for tick in 590:
		var local := grid.affine_inverse()*car.position
		# Align the first steering command to the 36 Hz input grid.
		if start<0 and -local.z>=turn_in:
			start = tick
			pedals(1,0,1)
		if start<0:
			await physics_frame
			continue
		var elapsed := tick-start
		if elapsed==72:
			pedals(1,0,0)
		if elapsed in [48,72,144]:
			var angle := rad_to_deg(angle_difference(car.rotation.y,heading))
			var speed := car.classic_speed()*3.6
			var reference := samples[count]
			var delta := Vector2(-local.z-reference.x,local.x-reference.y)
			var label := "%s nach %.1f s" % [drive.fleet.names[model],elapsed/120.0]
			print(label," | m ",Vector2(-local.z,local.x)," | Grad ",snappedf(angle,0.1)," | km/h ",roundi(speed))
			check(delta.length()<2.0,label+" Fahrweg")
			check(absf(angle-reference.z)<4,label+" Richtung")
			check(absf(speed-reference.w)<7,label+" Tacho")
			count += 1
		if elapsed==144:
			break
		await physics_frame
	pedals(0,0,0)
	check(count==3 and car.systems.contacts.is_empty() and not car.systems.explosions,"Freier Lenkversuch")

# Monster, Moosejaw Falls. The first 36 Hz input changes steering
# only. The next two 72 Hz movements use that angle, then it advances.
func steering_response(hz: int) -> void:
	await process_frame
	Engine.physics_ticks_per_second = hz
	await physics_frame
	drive.race.slot = drive.fleet.ORDER.find(6)
	drive.race.start()
	drive.race.countdown = 0.01
	await drive_for(12,0,0)
	var car := drive.car
	var h := car.handling
	car.reset_at(Vector3(92.2099072,car.height-3.83679,-39.6732335),0,1.5*PI-3.4766003)
	car.linear_velocity = Vector3(-34.7672804,0,-12.1035878)*Drive.TRAVEL
	h.grade = Vector2(0.0026006,0.0086077)
	h.pull = 8.8882619
	# Common time boundaries for Windows, Jolt and the input clock.
	# X, Z, heading, yaw rate, steering angle and engine pull.
	var marks := [
		[89.3514897,-40.6930738,3.4986496,0.5740464,0.101625,3.9907901],
		[86.5329883,-41.8946154,3.5846186,1.2541414,0.1757096,1.0672845],
		[83.8541143,-43.3919923,3.7180797,1.7575611,0.2297173]]
	var worst := 0.0
	pedals(1,0,1)
	for tick in range(1,hz/4+1):
		await physics_frame
		if tick*36<hz:
			check(h.lock_angle==0 and absf(car.angular_velocity.y)<0.0001,"Keine verfrühte Lenkung")
		if tick*36==hz:
			check(is_equal_approx(h.lock_angle,0.0375) and absf(car.angular_velocity.y)<0.0001,
				"Erster Lenkwinkel nach der Bewegung")
		if tick*12%hz:
			continue
		var mark: Array = marks[tick*12/hz-1]
		var error := Vector2(car.position.x-mark[0],car.position.z-mark[1]).length()
		worst = maxf(worst,error)
		check(absf(h.lock_angle-mark[4])<0.000001,"Lenkwinkel bei %d Hz" % hz)
		check(absf(1.5*PI-car.rotation.y-mark[2])<(0.00002 if hz==72 else 0.004),"Ausrichtung")
		check(absf(car.angular_velocity.y+mark[3])<(0.00001 if hz==72 else 0.002),"Drehgeschwindigkeit")
		if mark.size()>5:
			check(absf(h.pull-mark[5])<0.0001,"Motorkraft vor dem Bremsbefehl")
	pedals(0,0,0)
	print("Monster | ",hz," Hz | größte Wegabweichung ",worst," m")
	check(worst<(0.001 if hz==72 else 0.025),"Lenkweg bei %d Hz" % hz)

# Press right and accelerate while still rolling backwards. Both runs
# start after the first command in LO. X, Z, yaw, steering angle and
# engine force/mass were sampled every six Windows movements.
func reverse_turn(model: int, hz: int) -> void:
	drive.race.slot = drive.fleet.ORDER.find(model)
	drive.race.start()
	drive.race.countdown = 0.01
	await drive_for(12,0,0)
	var car := drive.car
	var h := car.handling
	var bus := model==5
	if bus:
		car.reset_at(Vector3(76.41947071,car.height-3.85272562,-45.51089601),0,1.5*PI-3.97609028)
		car.linear_velocity = Vector3(10.58321943,0,11.6771059)*Drive.TRAVEL
		car.angular_velocity = Vector3.UP*0.00062334
		h.lock_angle = 0.1172951
		h.pull = 25.2447589
		h.grade = Vector2(0.00707498,0.00469669)
	else:
		car.reset_at(Vector3(72.78002345,car.height-3.87196794,-47.93681625),0,1.5*PI-4.66461551)
		car.linear_velocity = Vector3(0.53294145,0,11.14749695)*Drive.TRAVEL
		car.angular_velocity = Vector3.UP*0.0999653
		h.lock_angle = 0.1046778
		h.pull = 32.29983219
		h.grade = Vector2(0.01180339,-0.00706949)
	var marks := [
		[77.20927662,-44.66869353,3.94016425,0.38997394,59.28531655],
		[77.81908061,-44.08318796,3.87833075,0.59213949,76.71408208],
		[78.21941333,-43.74379755,3.81784729,0.75138654,85.63761002],
		[78.3814252,-43.61897757,3.78177527,0.88358329,90.20645633],
		[78.28903321,-43.68868473,3.79423141,0.97781666,93.86570564]] if bus else [
		[72.82635005,-47.17007956,4.64086434,0.19841709,55.57751408],
		[72.8696418,-46.67281222,4.61270809,0.31123906,67.49568721],
		[72.89508302,-46.44548222,4.59112784,0.43839222,73.59779185],
		[72.89000533,-46.48684099,4.59148082,0.56049214,77.32206943],
		[72.85927007,-46.79736969,4.6306,0.6116462,81.98889955]]
	var worst := Vector3.ZERO
	for r: Array in marks:
		await drive_for(hz/12,1,0,1)
		var distance := Vector2(car.position.x-r[0],car.position.z-r[1]).length()
		var angle := absf(rad_to_deg(angle_difference(car.rotation.y,1.5*PI-r[2])))
		var steering := absf(h.lock_angle-r[3])
		worst = worst.max(Vector3(distance,angle,steering))
		check(distance<(0.0001 if hz==72 else 0.01),"Fahrweg beim Richtungswechsel")
		check(angle<(0.002 if hz==72 else 0.05),"Ausrichtung beim Richtungswechsel")
		check(steering<(0.000002 if hz==72 else 0.00006),"Lenkung beim Richtungswechsel")
		check(absf(h.pull-r[4])<0.0001,"Motorkraft bei rückwärts rutschender Hinterachse")
	pedals(0,0,0)
	print(drive.fleet.names[model]," | Richtungswechsel ",hz," Hz | m, Grad, Lenkwinkel in rad ",worst)

# Visible front-wheel angles from the Windows School Bus vertex capture.
func wheel_angles(hz: int) -> void:
	drive.race.slot = drive.fleet.ORDER.find(5)
	drive.race.start()
	drive.race.countdown = 0.01
	await drive_for(12,0,0)
	var car := drive.car
	car.reset_at(car.position,0,car.rotation.y)
	var degrees := [0.0,4.0,7.6,10.84,13.756,16.3804,18.74236]
	pedals(0,0,1)
	for tick in range(1,1+hz/6):
		await physics_frame
		var command := tick*36/hz
		for i in 4:
			var expected: float = degrees[command] if i<2 else 0.0
			check(absf(rad_to_deg(car.wheels[i].rotation.y)+expected)<0.0001,"Sichtbarer Lenkeinschlag Rad %d bei %d Hz" % [i,hz])
	pedals(0,0,0)

func coast_test() -> void:
	drive.race.track = 0
	drive.race.skill = 2
	drive.race.mode = drive.race.TRIAL
	drive.race.slot = drive.fleet.ORDER.find(1)
	drive.race.start()
	drive.race.countdown = 0.01
	var car := drive.car
	await drive_for(10,0,0)
	# The Windows sample starts on the road. The initial formation
	# is still falling and would skip drag until the first landing.
	check(car.contacts==4,"Vier Radkontakte vor dem Ausrollen")
	var grid := car.global_transform
	car.reset_at(grid.origin,152.91/3.6,grid.basis.get_euler().y)
	await drive_for(4,0,0)
	check(car.contacts==4,"Ausrollen beginnt auf der Fahrbahn")
	await drive_for(56,0,0)
	var halfway := car.classic_speed()*3.6
	await drive_for(36,0,0)
	var end := car.classic_speed()*3.6
	print("Banana | Ausrollen km/h ",snappedf(halfway,0.1)," / ",snappedf(end,0.1))
	check(absf(halfway-101.54)<5 and absf(end-77.27)<5,"Gas wegnehmen")
	check(car.contacts>=2 and car.systems.contacts.is_empty(),"Freies Ausrollen")

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	if not drive.car or not drive.car.handling:
		printerr("Kanada und die Fahrwerte fehlen")
		quit(1)
		return
	var car := drive.car
	var handling := car.handling
	for i in 11:
		handling.slot = i
		var row := handling.rows[i]
		check(row.size() == 28,"Drei Kennlinien für Fahrzeug %d" % i)
		if row.size() == 28:
			var reverse_top := ceilf(row[23]*handling.scale())/3.6
			check(absf(handling.acceleration(reverse_top,false,true))<0.001,"Rückwärtsgrenze")
			check(is_equal_approx(handling.refill_rate(),row[27]*36),"Turboladung")
		var top := ceili(handling.max_speed()*3.6)
		# The original x87 division reaches the 130/140 knots one
		# integer km/h later than division rounded to binary64 first.
		if i in [3,10]:
			check(top==(169 if i==3 else 182) and handling.acceleration(top/3.6,true)>0,"Letzter Zug vor der Grenze")
			top += 1
		check(handling.curve_index(top)==int(row[15]) and absf(handling.acceleration(top/3.6,true))<0.001,"Höchsttempo")
	handling.slot = 5
	await restart()
	var start := car.rotation.y
	await drive_for(203,1,0)
	await drive_for(78,1,0,1)
	await drive_for(54,1,0)
	var angle := rad_to_deg(angle_difference(car.rotation.y,start))
	var distance := car.position.distance_to(drive.level.points[9])
	print("Kurve | Grad ",angle," | Abstand zum Streckenpunkt ",distance," | Kontakte ",car.systems.contacts.size())
	check(car.systems.contacts.is_empty() and car.visible and car.contacts>=2,"Kurve ohne Bande")
	check(absf(angle-72)<8 and distance<5,"Kurvenausgang")
	check(absf(car.linear_velocity.dot(car.global_basis.x))<2,"Geradeauslauf")
	await restart()
	await drive_for(228,1,0)
	var initial := car.classic_speed()
	await drive_for(84,0,1)
	var end := car.classic_speed()
	print("Vollbremsung | km/h ",initial*3.6," auf ",end*3.6)
	check(absf(initial*3.6-164)<8 and absf(end*3.6-11)<8,"Bremstempo nach 0,70 s")
	await drive_for(84,0,1)
	var reverse := -car.classic_speed()
	print("Rückwärts | km/h ",reverse*3.6)
	check(car.reversing and absf(reverse*3.6-58)<12,"Rückwärts nach Stillstand")
	await drive_for(132,1,0)
	check(not car.reversing and car.linear_velocity.dot(car.global_basis.z)<0,"Wieder vorwärts")
	await restart()
	await drive_for(120,1,0)
	var coast := car.linear_velocity.length()
	await drive_for(48,0,0)
	check(car.linear_velocity.length()<coast-1 and car.linear_velocity.length()>coast*0.65,"Ausrollen")
	Input.action_press("boost")
	await drive_for(40,1,0)
	Input.action_release("boost")
	check(car.systems.boosting and car.linear_velocity.length()>coast,"Turbo")
	pedals(0,0,0)
	for i in 11:
		await corner(i,{1:45,2:48,9:46}.get(i,47))
	await corner(1,47)
	await corner(1,49,true)
	for i in [2,9]:
		await corner(i,47,true)
	await timed_corner(5,[Vector4(82.77,3.06,30.9,168),Vector4(90.69,7.89,57.2,153),Vector4(103.05,29.74,70.0,168)],64.7)
	await timed_corner(6,[Vector4(83.30,2.82,39.6,165),Vector4(91.79,7.02,72.7,128),Vector4(105.04,28.08,93.7,166)],64.0)
	await coast_test()
	for hz in [72,120]:
		await steering_response(hz)
		await reverse_turn(5,hz)
		await reverse_turn(6,hz)
		await wheel_angles(hz)
	print("Klassik-Fahrversuch | Fehler ",failures)
	quit(1 if failures else 0)
