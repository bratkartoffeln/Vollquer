extends "res://tests/course.gd"
## Runs with a locally converted seven-track archive.
const Drive = preload("../tracks/drive.gd")
const Level = preload("../tracks/level.gd")

func press(drive: Drive, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	drive._unhandled_input(event)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() and not args[0].begins_with("--"):
		folder = args[0]
	scene = Start.new()
	root.add_child(scene)
	current_scene = scene
	key(KEY_8)
	key(KEY_9)
	await process_frame
	await process_frame
	var drive := current_scene as Drive
	if not drive or not drive.car:
		printerr("Import fehlt unter ",Level.path(0))
		quit(1)
		return
	if "--fleet" not in args:
		press(drive,KEY_F1)
	for i in Level.course_count():
		var track: String = Level.FILES[i]
		press(drive,KEY_1+i)
		check(drive.index == i,track)
		var car := drive.car
		for j in 100:
			await physics_frame
		check(car.contacts >= 2 and car.visible,track+" Start")
		var missing := []
		for k in drive.level.points.size():
			var point := drive.level.points[k]
			var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.9,point-Vector3.UP*0.9,1)
			if car.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				missing.append(k)
		check(missing.is_empty(),track+" Rücksetzpunkte "+str(missing))
		var start := car.position
		var forward := -car.global_basis.z
		pedals(1,0,0)
		for j in 225:
			await physics_frame
		pedals(0,0,0)
		var length := (car.position-start).dot(forward)
		print(track," | m ",snappedf(length,0.1)," | Räder ",car.contacts," | Start ",start)
		check(length > 6 and car.visible and car.systems.explosions == 0,track+" Fahrt")
		await process_frame
		capture(track)
		press(drive,KEY_M)
		await process_frame
		if i == 0:
			capture("map")
		press(drive,KEY_M)
		# Drop below the course and exercise the real automatic recovery.
		car.reset_at(car.position-Vector3.UP*15)
		for j in 600:
			await physics_frame
		check(car.systems.explosions == 1 and car.visible and car.contacts >= 2,track+" Rückkehr")
		if i == 0:
			var bridge := false
			for k in drive.level.points.size():
				var point := drive.level.points[k]
				var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*3,point+Vector3.UP*18,1)
				if not car.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					drive.safe = k
					drive.restore()
					for j in 90:
						await physics_frame
					await process_frame
					capture("bruecke")
					bridge = car.contacts >= 2 and car.position.distance_to(point) < 2
					break
			check(bridge,"Unterführung")
		for k in drive.level.lips.size():
			var lip := drive.level.lips[k]
			var dir := (drive.level.landings[k]-lip).slide(Vector3.UP).normalized()
			var yaw := atan2(-dir.x,-dir.z)
			var approach := lip-dir*8
			var ray := PhysicsRayQueryParameters3D.create(approach+Vector3.UP*4,approach-Vector3.UP*4,1)
			var hit := car.get_world_3d().direct_space_state.intersect_ray(ray)
			check(not hit.is_empty(),track+" Anfahrt")
			if hit.is_empty():
				continue
			car.reset_at(hit.position+Vector3.UP*car.height,43,yaw)
			car.global_basis = Basis.looking_at(dir.slide(hit.normal),hit.normal)
			car.linear_velocity = -car.global_basis.z*43
			for j in 35:
				await physics_frame
			check(drive.jump == k,track+" Absprung")
			for j in 210:
				await physics_frame
				if drive.jump == -1:
					break
			# Check the actual landing before the next bend or crest.
			for j in 6:
				await physics_frame
			check((car.position-drive.level.landings[k]).dot(dir)>-2,track+" Lücke überquert")
			print(track," | Sprung ",k," | Räder ",car.contacts," | Landungen ",car.systems.landings)
			check(drive.jump == -1 and car.visible and car.contacts >= 2 and car.systems.landings == k+1,track+" Landung")
	press(drive,KEY_F3)
	check(drive.model == 2,"Wechsel")
	press(drive,KEY_ESCAPE)
	await process_frame
	await process_frame
	check(current_scene is Start and current_scene.race_ui.menu.visible,"Zurück ins Menü")
	print("Strecken | Fehler ",failures)
	quit(1 if failures else 0)
