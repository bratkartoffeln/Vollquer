extends "res://tests/course.gd"
## Follow the imported racing line using the normal controls, never changing
## the car's pose after the start. The first Canadian hill used to launch
## the bus well before either of the two actual ramps.
const Drive = preload("../tracks/drive.gd")
const Fleet = preload("../tracks/fleet.gd")
var drive: Drive

func trial(slot: int, distance: float, turbo: bool) -> void:
	drive.safe = 0
	drive.spawn(3+slot)
	var car := drive.car
	var line := drive.free_line
	var name: String = Fleet.NAMES[slot]
	for i in 100:
		await physics_frame
	var progress := 0.0
	var longest := 0
	var unsupported := 0
	var elapsed := 0
	var summit_speed := 0.0
	for tick in 9600:
		elapsed = tick
		if car.systems.explosions:
			break
		if tick%4 == 0:
			progress = line.project(car.position,progress)
			if progress >= distance:
				break
			var speed := car.linear_velocity.slide(Vector3.UP).length()
			var target := (line.at(progress+clampf(speed*0.48,8,24))-car.position).slide(Vector3.UP)
			var error := (-car.basis.z.slide(Vector3.UP)).signed_angle_to(target,Vector3.UP)
			pedals(1,0,clampf(-error*3.1+car.angular_velocity.y*0.17,-1,1))
			if progress > 125 and progress < 150:
				summit_speed = maxf(summit_speed,speed)
			if turbo and progress >= 98 and progress < 108:
				Input.action_press("boost")
			else:
				Input.action_release("boost")
		await physics_frame
		unsupported = unsupported+1 if drive.jump < 0 and car.contacts<2 else 0
		longest = maxi(longest,unsupported)
	pedals(0,0,0)
	Input.action_release("boost")
	print(name," | m ",roundi(progress)," | s ",snappedf(elapsed/120.0,0.01),
		" | Kuppe km/h ",roundi(summit_speed*3.6)," | ohne Halt (Ticks) ",longest,
		" | Explosionen ",car.systems.explosions," | Sprünge ",car.systems.jumps)
	check(progress>=distance and car.systems.explosions==0,name+" Strecke")
	check(summit_speed>35 and longest<=10,name+" Bodenkontakt")
	if turbo:
		check(car.systems.launches==1,name+" Turbo")
	if distance>=line.length:
		check(car.systems.jumps==2 and car.systems.landings==2,"Beide Rampen")

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	if drive.index!=0 or not drive.car or not drive.car.handling:
		printerr("Kanada oder Fahrzeugdaten fehlen")
		quit(1)
		return
	drive.weather.enabled = false
	for slot in Fleet.ORDER:
		await trial(slot,drive.free_line.length if slot==5 else 235,false)
	await trial(5,235,true)
	print("Kuppen | Fehler ",failures)
	quit(1 if failures else 0)
