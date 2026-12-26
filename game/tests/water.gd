extends "res://tests/course.gd"
## Monster, second Caribbean jump. Replay the final descent after rail contact.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Splash = preload("../tracks/splash.gd")
var drive: Drive

func trial(mirror: bool) -> void:
	check(drive.choose(2,mirror),"Karibik")
	drive.weather.enabled = false
	drive.spawn(9)
	await physics_frame
	var car := drive.car
	var axis := -1.0 if mirror else 1.0
	var point := Vector3(-229.0665*axis,-36.6116,76.5845)
	var speed := Vector3(-17.111975*axis,0,-24.126173)
	var yaw := 1.03962*axis
	var impact := Vector3(-229.5064*axis,-36.9966,75.9366)
	drive.takeoff = point+Vector3.UP*car.height
	car.reset_at(drive.takeoff,0,yaw)
	car.freeze = true
	drive.camera.reset(yaw)
	drive.camera.ground_y = point.y
	drive.jump = 1
	drive.upper_deck = true
	drive.crash_sector = drive.free_line.ramp_sector(1)
	drive.elapsed_time = 0
	drive.drop = 8.090577
	drive.flight_path = Vector3.ZERO
	drive.flight_velocity = speed
	car.flight.start(yaw,-1.57684*axis,0.434013,-0.114531*axis)
	for tick in 12:
		await physics_frame
		if drive.returning:
			break
	var path := drive.returning
	check(path!=null and path.water,"Wasser statt Explosion")
	if not path:
		return
	print("Gischt | Aufprall ",path.origin.origin," Ziel ",path.target," ",path.top)
	check(path.origin.origin.distance_to(impact)<0.2,"Aufprall am gemessenen Punkt")
	check(path.approach.distance_to(Vector3(-242.82*axis,-30.891,59.76))<0.002,"Mitte vor Freigabe")
	check(path.top.distance_to(Vector3(-243.72*axis,-30.891,59.76))<0.002,"Versatz bei Freigabe")
	check(not car.visible and car.freeze,"Im Wasser verschwunden")
	for i in 28:
		await physics_frame
	await process_frame
	await process_frame
	check(drive.splashes.active==1 and drive.trails.explosions.count()==0,"Eine Fontäne ohne Feuer")
	if drive.fx:
		check(drive.fx.splash_sample!=null and drive.fx.bang.stream==drive.fx.splash_sample,"Wasserklang")
	if not mirror:
		capture("karibik-gischt")
	var field := Field.new()
	field.setup(drive.level,drive.fleet,6,false,2)
	if drive.fx:
		field.impact.connect(drive.fx.rival_impact)
	var node := field.cars[1]
	node.position = point
	field.effects[1].flight.launch(1,node,speed,8.090577,yaw,0.434013,-0.114531*axis,-1.57684*axis)
	for tick in 8:
		field._air_step(1,drive.level,1.0/72)
		if field.effects[1].returning:
			break
	var other := field.effects[1].returning
	check(other and other.water and other.target==path.target,"Gegner im Wasser")
	if drive.fx:
		check(drive.fx.get_children().any(func(child):
			return child is AudioStreamPlayer3D and child.stream==drive.fx.splash_sample),"Gischt des Gegners hörbar")
	drive.splashes.sync(path,null,field)
	check(drive.splashes.active==2,"Gleichzeitige Wasserunfälle")
	for tick in 100:
		await physics_frame
	await process_frame
	check(drive.splashes.active==0 and not car.visible,"Gischt vor der Freigabe aufgelöst")
	for tick in 260:
		await physics_frame
		if not drive.returning:
			break
	check(car.visible and not car.freeze and not drive.returning,"Wieder auf der Straße")
	check(car.systems.explosions==1,"Nur eine Rückkehr")
	if not mirror:
		await process_frame
		capture("karibik-zurueck")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	check(drive.splashes.strip!=null,"Importierte Gischt")
	for i in 31:
		check(Splash.frame_at(i/36.0)==int(i/3),"Animationsschritt %d" % i)
	check(Splash.frame_at(31.0/36)==-1,"Ende nach 31 Schritten")
	for mirror in [false,true]:
		await trial(mirror)
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("Wasser | Fehler ",failures)
	quit(1 if failures else 0)
