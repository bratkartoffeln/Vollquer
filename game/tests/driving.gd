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

func corner(i: int) -> void:
	drive.safe = 0
	drive.spawn(3+i)
	await drive_for(94,0,0)
	var car := drive.car
	var start := car.global_transform
	var heading := car.rotation.y
	var turning := false
	var straightening := false
	# All cars get the same turn-in point and release angle. Only send inputs.
	for tick in 540:
		var local := start.affine_inverse()*car.position
		if local.z < -49:
			turning = true
		if turning and rad_to_deg(angle_difference(car.rotation.y,heading)) > 58:
			straightening = true
		if straightening and local.x > 27:
			break
		pedals(1,0,1 if turning and not straightening else 0)
		await physics_frame
	pedals(0,0,0)
	var title := drive.fleet.names[i]
	var speed := car.linear_velocity.length()*3.6
	print(title," | km/h ",roundi(speed)," | Kontakte ",car.systems.contacts.size())
	check(straightening and car.position.distance_to(drive.level.points[9])<8,title+" Kurvenausgang")
	check(speed>130 and car.systems.contacts.is_empty() and not car.systems.explosions,title+" freie Kurve")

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
		check(absf(handling.acceleration(ceilf(handling.max_speed()*3.6)/3.6,true))<0.001,"Höchsttempo")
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
	var initial := car.linear_velocity.length()
	await drive_for(84,0,1)
	var end := car.linear_velocity.length()
	print("Vollbremsung | km/h ",initial*3.6," auf ",end*3.6)
	check(absf(initial*3.6-164)<8 and absf(end*3.6-11)<8,"Bremstempo nach 0,70 s")
	await drive_for(84,0,1)
	var reverse := car.linear_velocity.dot(car.global_basis.z)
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
		await corner(i)
	print("Klassik-Fahrversuch | Fehler ",failures)
	quit(1 if failures else 0)
