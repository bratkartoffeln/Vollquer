extends "res://tests/course.gd"
## Verify every imported pair on the loaded road with the actual car body.
const Drive = preload("../tracks/drive.gd")
const Level = preload("../tracks/level.gd")
const COUNTS := [2,1,2,1,2,2,1]
var drive: Drive
var runs := 0

func trial(k: int, slot: int, mirror: bool) -> void:
	var car := drive.car
	var lip := drive.level.lips[k]
	var landing := drive.level.landings[k]
	var direction := (landing-lip).slide(Vector3.UP).normalized()
	var approach := lip-direction*8
	var ray := PhysicsRayQueryParameters3D.create(approach+Vector3.UP*4,approach-Vector3.UP*4,1)
	var hit := car.get_world_3d().direct_space_state.intersect_ray(ray)
	var name := "%s %d Modell %d Spiegel %s" % [Level.FILES[drive.index],k,slot,mirror]
	check(not hit.is_empty(),"Anfahrt "+name)
	if hit.is_empty():
		return
	drive.restore()
	var before := car.systems.landings
	var yaw := atan2(-direction.x,-direction.z)
	car.reset_at(hit.position+Vector3.UP*car.height,22,yaw)
	drive.camera.reset(yaw)
	drive.camera.ground_y = hit.position.y
	for tick in 36:
		await physics_frame
	check(drive.jump==k,"Absprung "+name)
	if drive.jump!=k:
		return
	var captured := false
	for tick in 210:
		await physics_frame
		if not folder.is_empty() and not captured and drive.elapsed_time>=drive.duration*0.48:
			captured = true
			await process_frame
			capture("%s-%d" % [Level.FILES[drive.index],k])
		if drive.jump<0:
			break
	check(car.position.distance_to(landing)<2,"Landepunkt "+name)
	for tick in 40:
		await physics_frame
	check(car.visible and drive.jump<0 and car.systems.landings==before+1 and car.systems.explosions==0 and car.contacts>=2,"Radkontakt "+name)
	runs += 1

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
					await trial(k,slot,mirror)
		print(Level.FILES[i]," | Fahrten insgesamt ",runs)
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		# Allow the audio server to release the loop playbacks before exit.
		OS.delay_msec(300)
	print("Sprünge | Fehler ",failures)
	quit(1 if failures else 0)
