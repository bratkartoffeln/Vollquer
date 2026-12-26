extends "res://tests/course.gd"
## Check the optional local vehicle pack with real suspension and input.
const Drive = preload("../tracks/drive.gd")
const Fleet = preload("../tracks/fleet.gd")

func press(drive: Drive, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	drive._unhandled_input(event)

func wheel_surfaces(fleet: Fleet) -> void:
	for part in fleet.meshes.size():
		if part%5==0:
			continue
		var xyz: PackedVector3Array = fleet.meshes[part].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var edges := {}
		for i in range(0,xyz.size(),3):
			for j in 3:
				var a := xyz[i+j]
				var b := xyz[i+(j+1)%3]
				var key := [a,b] if a<b else [b,a]
				edges[key] = edges.get(key,0)+1
		check(edges.values().all(func(count): return count==2),"Geschlossener Reifen %d" % part)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() and not args[0].begins_with("--"):
		folder = args[0]
	var drive := Drive.new()
	root.add_child(drive)
	if not drive.imported or not drive.car or drive.index != 0:
		printerr("Kanada oder Fahrzeugimport fehlt")
		quit(1)
		return
	wheel_surfaces(drive.fleet)
	for i in Fleet.ORDER.size():
		if i:
			drive.safe = 0
			press(drive,KEY_V)
		var car := drive.car
		var idx: int = Fleet.ORDER[i]
		var title: String = Fleet.NAMES[idx]
		check(drive.model == idx+3 and car.rims.size() == 4,title+" Modell")
		for j in 110:
			await physics_frame
		check(car.contacts == 4,title+" Bodenkontakt")
		press(drive,KEY_G)
		check(car.freeze and drive.inspect_car,"Ansicht")
		await process_frame
		await process_frame
		capture("model"+str(idx))
		press(drive,KEY_G)
		await physics_frame
		# Use the centre of the first row as in the Windows time trial.
		var field := preload("../tracks/field.gd").new()
		field.setup(drive.level,drive.fleet,idx,true)
		var grid := field.grid_pose(drive.level,0.0)
		car.reset_at(grid.origin+Vector3.UP*car.height,0,grid.basis.get_euler().y)
		for j in 60:
			await physics_frame
		var speeds := []
		var impacts := car.systems.impacts
		var approach := 0.0
		pedals(1,0,0)
		for j in 5:
			for k in 60:
				await physics_frame
				if car.systems.impacts==impacts:
					approach = absf(car.classic_speed())*3.6
			speeds.append(roundi(absf(car.classic_speed())*3.6))
			for rim in car.rims:
				check(rim.rotation.is_zero_approx(),title+" keine Achsrotation")
		pedals(0,0,0)
		print(title," | km/h ",speeds," | Räder ",car.contacts," | Crash ",car.systems.explosions)
		if idx == 8:
			check(car.rims[2].get_child_count() == 2 and car.rims[2].rotation.is_zero_approx(),"Doppelachse")
		if idx == 5:
			var reference := [80,127,149,172,172]
			for point in reference.size():
				check(absi(speeds[point]-reference[point]) <= 8,"Schulbus Messpunkt "+str(point))
		# Ignition already reaches the first barrier before the final
		# sample without steering. Measure acceleration before that hit.
		var hit := car.systems.impacts>impacts
		check(car.visible and speeds[1]>45 and approach>90,title+" Anfahren")
		if hit:
			check(speeds[4]>60 and car.systems.explosions==0,title+" Weiterfahrt nach Bandentreffer")
	drive.safe = 0
	press(drive,KEY_V)
	check(drive.model == 3+Fleet.ORDER[0],"Alle Modelle")
	for j in 100:
		await physics_frame
	var bus := drive.car
	var heading := bus.rotation.y
	pedals(1,0,0)
	for j in 145:
		await physics_frame
	pedals(1,0,1)
	for j in 36:
		await physics_frame
	var angle := rad_to_deg(angle_difference(bus.rotation.y,heading))
	var speed := bus.linear_velocity.length()
	pedals(0,1,0)
	for j in 50:
		await physics_frame
	pedals(0,0,0)
	print("Bus | Winkel ",angle," | Bremsen ",speed*3.6," auf ",bus.linear_velocity.length()*3.6)
	check(angle > 8 and bus.visible,"Lenken")
	check(bus.linear_velocity.length() < speed*0.85,"Bremsen")
	press(drive,KEY_C)
	check(drive.model == 3+Fleet.ORDER[-1],"Rückwärts wählen")
	press(drive,KEY_F1)
	check(drive.model == 0,"Vollquer-Wagen")
	drive.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("Fahrzeuge | Fehler ",failures)
	quit(1 if failures else 0)
