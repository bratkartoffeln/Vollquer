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
	check(worst<(0.001 if hz==72 else 0.04),"Lenkweg bei %d Hz" % hz)

func coast_test() -> void:
	drive.race.slot = drive.fleet.ORDER.find(1)
	drive.race.start()
	drive.race.countdown = 0.01
	var car := drive.car
	var grid := car.global_transform
	await drive_for(10,0,0)
	car.reset_at(grid.origin,152.91/3.6,grid.basis.get_euler().y)
	await drive_for(60,0,0)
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
	await steering_response(72)
	await steering_response(120)
	print("Klassik-Fahrversuch | Fehler ",failures)
	quit(1 if failures else 0)
