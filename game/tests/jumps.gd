extends "res://tests/course.gd"
## Verify every imported pair on the loaded road with the actual car body.
const Drive = preload("../tracks/drive.gd")
const Level = preload("../tracks/level.gd")
const COUNTS := [2,1,2,1,2,2,1]
var drive: Drive
var runs := 0

func trial(k: int, slot: int, mirror: bool, speed := 43.0, angle := 0.0, miss := false, gas := false) -> float:
	var car := drive.car
	var lip := drive.level.lips[k]
	var landing := drive.level.landings[k]
	var direction := (landing-lip).slide(Vector3.UP).normalized()
	var aim := direction.rotated(Vector3.UP,angle)
	var approach := lip-aim*(8 if speed==43 and angle==0 else 4)
	var ray := PhysicsRayQueryParameters3D.create(approach+Vector3.UP*4,approach-Vector3.UP*4,1)
	var hit := car.get_world_3d().direct_space_state.intersect_ray(ray)
	var name := "%s %d Modell %d Spiegel %s Tempo %s Winkel %s" % [Level.FILES[drive.index],k,slot,mirror,speed,angle]
	check(not hit.is_empty(),"Anfahrt "+name)
	if hit.is_empty():
		return 0
	drive.restore()
	var before := car.systems.landings
	var crashes := car.systems.explosions
	var yaw := atan2(-aim.x,-aim.z)
	car.reset_at(hit.position+Vector3.UP*car.height,speed,yaw)
	car.systems.energy = 20
	pedals(1 if gas else 0,0,0)
	drive.camera.reset(yaw)
	drive.camera.ground_y = hit.position.y
	for tick in 120:
		await physics_frame
		if drive.jump>=0:
			break
	pedals(0,0,0)
	check(drive.jump==k,"Absprung "+name)
	if drive.jump!=k:
		return 0
	if not drive.level.contact_ids.is_empty():
		check(drive.upper_deck,"Obere Fahrbahn "+name)
	var gear := car.gear
	var charge := car.systems.energy
	check(drive.flight_velocity.normalized().dot(aim)>0.995,"Richtung "+name)
	var captured := false
	var sampled := false
	var height := drive.takeoff.y
	var down := drive.drop
	for tick in 210:
		await physics_frame
		# Compare the interpolated trajectory against discrete 72 Hz steps
		# before Jolt starts moving the car on the ground again.
		if drive.jump>=0 and not sampled and is_equal_approx(drive.elapsed_time,0.25):
			sampled = true
			for i in 18:
				down += 0.2
				height -= down*0.021
			var offset := drive.flight_velocity*0.25*21.76*0.045
			check(absf(car.position.y-height)<0.001,"Fallhöhe "+name)
			check((car.position-drive.takeoff).slide(Vector3.UP).distance_to(offset)<0.001,"Flugweite "+name)
		if not folder.is_empty() and not captured and drive.elapsed_time>=0.35:
			captured = true
			await process_frame
			capture("%s-%d" % [Level.FILES[drive.index],k])
		if drive.jump<0:
			break
	var delta := car.position-drive.takeoff
	var distance := delta.slide(Vector3.UP).length()
	check(sampled,"Flugphase "+name)
	check(car.gear==gear and is_equal_approx(car.systems.energy,charge),"Gang und Turbo "+name)
	if miss:
		for tick in 240:
			await physics_frame
			if car.systems.explosions>crashes and car.visible and car.contacts>=2:
				break
		check(car.systems.landings==before and car.systems.explosions==crashes+1,"Absturz "+name)
		check(car.visible and not car.freeze and car.contacts>=2,"Rückkehr "+name)
		return distance
	check((car.position-landing).dot(direction)>-2 and car.systems.landings==before+1,"Gegenseite "+name)
	for tick in 40:
		await physics_frame
	check(car.visible and drive.jump<0 and car.systems.explosions==crashes and car.contacts>=2,"Radkontakt "+name)
	if speed==43 and angle==0:
		runs += 1
	return distance

func waterfall(mirror: bool) -> void:
	drive.spawn(8)
	await physics_frame
	var short := await trial(0,5,mirror,34.0)
	var long := await trial(0,5,mirror,47.0)
	check(long>short+10,"Tempo bestimmt Flugweite")
	await trial(0,5,mirror,22.0,0.0,true)
	await trial(0,5,mirror,43.0,0.1)
	await trial(0,5,mirror,43.0,0.4,true)
	print("Wasserfall | Weiten ",snappedf(short,0.1)," / ",snappedf(long,0.1)," m | Spiegel ",mirror)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() and not args[0].begins_with("--"):
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	for i in COUNTS.size():
		for mirror in [false,true] if folder.is_empty() else [false]:
			check(drive.choose(i,mirror),"Strecke")
			drive.weather.enabled = false
			check(drive.level.lips.size()==COUNTS[i],"Anzahl "+Level.FILES[i])
			for slot in range(11) if "--full" in args else [5]:
				drive.spawn(3+slot)
				await physics_frame
				for k in drive.level.lips.size():
					# Hold the accelerator on the approach. At idle a light
					# car can lose enough speed to miss the opposite bank.
					await trial(k,slot,mirror,43.0,0.0,false,true)
			if i==2:
				drive.spawn(3)
				await physics_frame
				await trial(1,0,mirror,43.0,0.0,true)
			if i==0 and folder.is_empty():
				await waterfall(mirror)
		print(Level.FILES[i]," | Fahrten insgesamt ",runs)
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		# Allow the audio server to release the loop playbacks before exit.
		OS.delay_msec(300)
	print("Sprünge | Fehler ",failures)
	quit(1 if failures else 0)
