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
		if part in [26,27,28,29]:
			var outline := PackedVector2Array()
			for v in xyz:
				outline.append(Vector2(v.z,v.y))
			# The hull repeats its first vertex to close the polygon.
			check(Geometry2D.convex_hull(outline).size()==6,"Fünfeckiger Busreifen")
		var edges := {}
		for i in range(0,xyz.size(),3):
			for j in 3:
				var a := xyz[i+j]
				var b := xyz[i+(j+1)%3]
				var key := [a,b] if a<b else [b,a]
				edges[key] = edges.get(key,0)+1
		check(edges.values().all(func(count): return count==2),"Geschlossener Reifen %d" % part)

func mounts(drive: Drive, model: int) -> void:
	var fleet := drive.fleet
	if not fleet.physical:
		return
	var car := drive.car
	var field := preload("../tracks/field.gd")
	var rival := field.vehicle(fleet,model)
	var ghost := field.vehicle(fleet,model,true)
	var base := model*5
	var combined := AABB()
	# Measure the rigid assembly in its own frame, independent of the
	# projected slope. The absolute contact height is tested separately.
	var center := car.position-Vector3.UP*car.height
	var pose := drive.camera.alignment(drive.level,center,car.basis,0,fleet.tread_points(model))
	pose.origin += (pose.basis.y-car.basis.transposed().y)*car.height
	var undo := pose.affine_inverse()
	for part in 5:
		var label := "%s, Teil %d" % [Fleet.NAMES[model],part]
		var mesh := fleet.meshes[base+part].get_aabb()
		var expected := fleet.offsets[base+part]-fleet.offsets[base]
		expected.y = 5*0.045
		var actual := undo*car.shell.position
		if part==0:
			expected.y -= mesh.position.y
		else:
			var ray := car.wheels[part-1]
			actual = undo*ray.transform*car.rims[part-1].position
		mesh.position += expected
		combined = mesh if part==0 else combined.merge(mesh)
		if part==0:
			expected.y += Fleet.BODY_LIFT[model]*0.045
			for i in 4:
				expected.y += (-fleet.meshes[base+i+1].get_aabb().position.y-Fleet.HUB_HEIGHT)*0.25
		else:
			expected.y = -fleet.meshes[base+part].get_aabb().position.y
			check(is_zero_approx(actual.y+car.height-expected.y),"Lauffläche auf Fahrbahnhöhe "+label)
		if part>0 and model in [5,9]:
			var arches := Vector2(13,12) if model==5 else Vector2(8,10)
			var arch := arches.x if part<=2 else arches.y
			var sill := car.shell.position.y+car.height+fleet.meshes[base].get_aabb().position.y
			check(mesh.size.y<sill+arch*0.045,"Freier Radkasten "+label)
		actual.y += car.height
		check(actual.is_equal_approx(expected),"Spieler "+label)
		for copy: Node3D in [rival,ghost]:
			check(copy.get_child(part).position.is_equal_approx(expected),"KI und Geist "+label)
	check(combined.is_equal_approx(drive.footprint),"Außenmaße "+Fleet.NAMES[model])
	rival.free()
	ghost.free()

# Canadian road hollows and the start of a short hop.
func hollows(drive: Drive) -> void:
	tread_clearance(drive,[
		[5,Vector3(25.23911,-1.679406,-105.1174),Vector3(0.158243,-0.258196,-0.039026),0.0],
		[8,Vector3(27.51209,-1.945549,-104.3266),Vector3(0.14866,-0.11014,-0.019302),0.0],
		[9,Vector3(13.9298,2.096267,-186.1237),Vector3(-0.189459,1.656224,-0.055184),0.0],
		[5,Vector3(-188.5635,0.807104,-190.1477),Vector3(0.145598,1.55871,-0.006795),0.02271621]])

# Positions on the first step in Brazil. The bus is briefly clear of
# the road before the rear tyre touches the upper edge again.
func drop_treads(drive: Drive) -> void:
	tread_clearance(drive,[
		[5,Vector3(-293.3211,-4.895167,-15.92409),Vector3(-0.105271,0.565498,0.007184),0.278903,0.11],
		[5,Vector3(-293.7831,-4.990287,-16.64606),Vector3(-0.072876,0.56259,0.005282),0.211898,0.0],
		[8,Vector3(-294.0375,-4.950799,-17.2193),Vector3(-0.066986,0.567479,0.004956),0.272626,0.0],
		[9,Vector3(-293.1129,-4.814698,-15.42894),Vector3(-0.158411,0.52828,0.017024),0.386203,0.0]])

# Measure the actual meshes, including Smoke's two rear axles.
func tread_clearance(drive: Drive, positions: Array) -> void:
	var space := drive.get_world_3d().direct_space_state
	for row in positions:
		var slot: int = row[0]
		drive.spawn(slot+3)
		var car := drive.car
		car.position = row[1]
		car.rotation = row[2]
		car.flight.hill_ground = car.position.y-car.height
		car.flight.hill_y = car.flight.hill_ground+row[3]
		var original := car.transform
		drive._seat_model()
		check(original==car.transform,"Radaufstand verändert die Fahrzeugphysik")
		var wheels := []
		for rim in car.rims:
			if rim is MeshInstance3D:
				wheels.append(rim)
			else:
				wheels.append_array(rim.get_children())
		check(wheels.size()==(6 if slot==8 else 4),"Anzahl sichtbarer Reifen")
		var low := INF
		for wheel: MeshInstance3D in wheels:
			var foot := wheel.global_transform*(Vector3.UP*wheel.mesh.get_aabb().position.y)
			var ray := PhysicsRayQueryParameters3D.create(foot+Vector3.UP*2,foot-Vector3.UP*2,1)
			var hit := space.intersect_ray(ray)
			check(not hit.is_empty(),"Straße unter "+Fleet.NAMES[slot])
			if hit:
				var road: float = car.flight.hill_ground+(hit.position.y-car.flight.hill_ground)*0.045/Drive.UNIT
				low = minf(low,foot.y-road)
		var expected: float = row[4] if row.size()>4 else row[3]*0.045/Drive.UNIT
		print(Fleet.NAMES[slot]," | Strecke ",drive.index," | Kleinster Radabstand ",low)
		check(absf(low-expected)<0.02,"Radabstand "+Fleet.NAMES[slot])

func place_pair(drive: Drive, rival: Node3D, row: Array) -> void:
	var car := drive.car
	var p: Vector3 = row[0]
	car.position = p+Vector3.UP*car.height
	car.rotation = Vector3(0,row[1],0)
	car.handling.suspend(Vector2.INF,0)
	car.handling.suspend(row[2],0)
	car.handling.shell_grade = row[3]
	car.flight.hill_ground = p.y
	car.flight.hill_y = p.y+row[4]
	drive._seat_model()
	drive.camera.ground_y = p.y
	drive.camera.scenery(true)
	rival.position = p
	rival.basis = car.basis
	rival.reset_physics_interpolation()
	drive.camera.vehicle(rival,p,drive.level,car.handling,1.0,row[4])

# Two consecutive pairs from Redneck driving across the second drop at
# 120 Hz. The leading wheel reaches the lip, then the rear leaves it.
func step_motion(drive: Drive) -> void:
	const SLOT := 4
	drive.spawn(3+SLOT)
	var car := drive.car
	var rival := preload("../tracks/field.gd").vehicle(drive.fleet,SLOT)
	drive.add_child(rival)
	var prior := Vector3.ZERO
	for row in [
		[Vector3(-297.4129,-6.752364,-22.68524),0.481895,Vector2(0.266992,0.133688),Vector2(0.211410,0.023390),0.156605],
		[Vector3(-297.5505,-6.818307,-22.94759),0.478205,Vector2(0.326992,0.173480),Vector2(0.224274,0.035800),0.260666],
		[Vector3(-299.0051,-7.391222,-25.71147),0.437084,Vector2(0.427573,0.017735),Vector2(0.362315,0.030574),0.0],
		[Vector3(-299.1548,-7.429650,-26.01890),0.431396,Vector2(0.415081,0.018627),Vector2(0.366678,0.029586),0.0]
	]:
		place_pair(drive,rival,row)
		var actual := car.rims[0].global_basis.orthonormalized().get_rotation_quaternion()
		var expected := Basis.from_euler(Vector3(-row[2].x,row[1],-row[2].y)).get_rotation_quaternion()
		check(actual.angle_to(expected)<0.126,"Radneigung an der Stufe")
		var shown := car.shell.global_position
		check(shown.distance_to(rival.get_child(0).global_position)<0.001,"Stufe für Spieler und Gegner")
		if prior!=Vector3.ZERO:
			check(absf(shown.y-prior.y)<0.1,"Kein Höhenruck an der Stufe")
			prior = Vector3.ZERO
		else:
			prior = shown
		for rim: MeshInstance3D in car.rims:
			var foot := rim.global_transform*(Vector3.UP*rim.mesh.get_aabb().position.y)
			var ray := PhysicsRayQueryParameters3D.create(foot+Vector3.UP*3,foot-Vector3.UP*3,1)
			var hit := drive.get_world_3d().direct_space_state.intersect_ray(ray)
			check(not hit.is_empty() and foot.y>=(drive.camera.terrain*hit.position).y-0.001,"Rad an der Stufe")
	rival.free()

# Coop, two Windows samples after landing on the second drop in Lost
# Ruins. The shell still pitches down when the wheels have levelled off.
func landing_angles(drive: Drive) -> void:
	drive.spawn(3)
	var car := drive.car
	var rival := preload("../tracks/field.gd").vehicle(drive.fleet,0)
	drive.add_child(rival)
	for row in [
		[Vector3(-300.96068,-7.655684,-28.346408),0.521311,Vector2(0.235038,0.291119),Vector2(0.366073,0.104922),0.240760,2.0],
		[Vector3(-301.40163,-7.751202,-29.158269),0.490315,Vector2(0.091408,0.091119),Vector2(0.297407,0.101471),0.356769,0.6]
	]:
		place_pair(drive,rival,row)
		for shell: Node3D in [car.shell,rival.get_child(0)]:
			var shown := shell.global_basis.orthonormalized().get_euler()
			var error := rad_to_deg(Vector2(-shown.x,-shown.z).distance_to(row[3]))
			check(error<row[5],"Coop nach dem Aufsetzen, Abweichung in Grad "+str(error))
	rival.free()

# Exercise both diagonals, including the last axle of the lorry.
func spring_limits(drive: Drive, slot: int) -> void:
	var fleet := drive.fleet
	var shell := drive.car.shell
	var base := slot*5
	var treads := fleet.tread_points(slot)
	for pitch in [-0.26,0.26]:
		for roll in [-0.12,0.12]:
			var pose := drive.camera.shell_pose(Basis.IDENTITY,Vector2(pitch,roll),treads,shell)
			for foot in treads:
				check(absf((pose*foot).y)<=drive.car.travel+0.001,"Federweg am Rad "+Fleet.NAMES[slot])
			if slot not in [5,9]:
				continue
			var inverse := pose.affine_inverse()
			var heights := Vector2(13,12) if slot==5 else Vector2(8,10)
			for i in range(1,5):
				var roof := fleet.meshes[base].get_aabb().position.y+0.045*(heights.x if i<=2 else heights.y)
				var offset := fleet.visual_mount(base+i)-fleet.visual_mount(base)
				var vertices: PackedVector3Array = fleet.meshes[base+i].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
				var high := -INF
				for point in vertices:
					high = maxf(high,(inverse*(point+offset)).y)
				check(high<roof+0.0001,"Reifen unter dem Kotflügel "+Fleet.NAMES[slot])

# Compare the visible tread against a separate ray through the road
# mesh, including a steep descent immediately before touchdown.
func landing_treads(drive: Drive) -> void:
	drive.set_physics_process(false)
	drive.set_process(false)
	check(drive.choose(3),"Regenwald")
	await physics_frame
	await physics_frame
	drop_treads(drive)
	step_motion(drive)
	landing_angles(drive)
	var level := drive.level
	var cam := drive.camera
	var space := drive.get_world_3d().direct_space_state
	for slot in Fleet.ORDER.size():
		drive.spawn(slot+3)
		spring_limits(drive,slot)
		var car := drive.car
		var rival := preload("../tracks/field.gd").vehicle(drive.fleet,slot)
		drive.add_child(rival)
		var count := 0
		var worst := 0.0
		var highest := 0.0
		for section in range(193,200):
			var p := level.centers[section]
			var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP*2,1)
			var road := space.intersect_ray(ray)
			if road.is_empty():
				continue
			p = road.position
			cam.ground_y = p.y
			cam.scenery(true)
			for tilt in [0.0,-0.78]:
				car.position = p+Vector3.UP*car.height
				car.rotation = Vector3(tilt,PI,0)
				# Deliberately offset the shell from the projected slope.
				var axes := car.basis*cam.alignment(level,p,car.basis).basis
				var angles := axes.get_euler()
				var delayed := Vector2(-angles.x+0.06,-angles.z)
				car.handling.suspend(Vector2.INF,0)
				car.handling.suspend(delayed,0)
				drive._seat_model()
				rival.position = p
				# Intermediate render frames can have slightly shortened axes.
				rival.basis = car.basis.scaled(Vector3.ONE*0.9998)
				rival.reset_physics_interpolation()
				cam.vehicle(rival,p,level,car.handling)
				for shell: Node3D in [car.shell,rival.get_child(0)]:
					var shown := shell.global_basis.orthonormalized().get_euler()
					check(absf(shown.x+delayed.x)<0.001,"Federweg "+Fleet.NAMES[slot])
				for k in 4:
					var bottom := drive.fleet.meshes[slot*5+k+1].get_aabb().position.y
					for rim: Node3D in [car.rims[k],rival.get_child(k+1)]:
						var foot := rim.global_transform*(Vector3.UP*bottom)
						ray.from = foot+Vector3.UP*3
						ray.to = foot-Vector3.UP*3
						var hit := space.intersect_ray(ray)
						if hit:
							count += 1
							var gap: float = foot.y-(cam.terrain*hit.position).y
							worst = minf(worst,gap)
							highest = maxf(highest,gap)
		rival.free()
		print(Fleet.NAMES[slot]," | Laufflächen ",count," | Abstand ",worst," bis ",highest)
		check(count==112 and worst>=-0.025 and highest<0.075,"Radaufstand "+Fleet.NAMES[slot])

func suspension() -> void:
	var motor := preload("../tracks/handling.gd").new()
	# Japan, 6.381 to 6.550 s. Tyre angles in radians, body in degrees,
	# number of display updates since the previous measurement.
	motor.suspend(Vector2(1.44291017,-0.25419904)*(PI/180),0)
	for row in [
		[0.07845516,-0.00514931,2.20597004,-0.26440768,1],
		[0.10650371,-0.00457870,3.18003081,-0.26389079,1],
		[0.13455527,-0.00400684,4.31238536,-0.25531189,1],
		[0.15874866,-0.00125700,5.50819601,-0.20948909,1],
		[0.15865256,-0.00032101,7.07528874,-0.12588435,2],
		[0.15857177, 0.00039699,7.57783989,-0.08872677,1]
	]:
		var before := motor.shell_grade
		motor.suspend(Vector2(row[0],row[1]),row[4]/36.0)
		var measured := Vector2(row[2],row[3])
		check((motor.shell_grade*(180/PI)).distance_to(measured)<0.001,"Neigung Japan "+str(measured))
		check(motor.shell_at(0.5).is_equal_approx(before.lerp(motor.shell_grade,0.5)),"Zwischenbild")
	# Japan, slot 1, 14.939 through 15.051 s. At touchdown both axes
	# change by up to 0.1 rad per road sample, two samples per frame.
	motor.reset()
	motor.suspend(Vector2(0.50492114,-0.32456474),0)
	motor.shell_grade = Vector2(25.86708981,-18.53002256)*(PI/180)
	for row in [
		[0.30492114,-0.12456474,23.76799093,-15.68177533],
		[0.10492114,0.07543526,19.32887780,-10.68080094],
		[-0.03021298,0.07319218,14.06388924,-6.96219990],
		[-0.01530807,0.03706530,10.32864498,-4.69072868]
	]:
		var before := motor.tyre_grade
		var target := Vector2(row[0],row[1])
		motor.suspend(target,1.0/36)
		check(motor.tyres_at(0.5).is_equal_approx(before.lerp(target,0.5)),"Radwinkel im Zwischenbild")
		check(motor.tyre_grade.is_equal_approx(target),"Radwinkel nach der Landung")
		check((motor.shell_grade*(180/PI)).distance_to(Vector2(row[2],row[3]))<0.001,"Aufsetzen in Japan")
	motor.suspend(Vector2.INF,0)
	check(not motor.tyres_at(0.5).is_finite(),"Radwinkel beim Ausblenden löschen")
	motor.suspend(Vector2.ZERO,0)
	motor.suspend(Vector2(0.2,-0.3),1.0/120)
	check(motor.tyre_grade.is_equal_approx(Vector2(0.06,-0.06)),"Winkel pro Physikschritt")
	for hz in [36,72,120]:
		motor.reset()
		check(not motor.shell_at(0.5).is_finite() and not motor.tyres_at(0.5).is_finite(),"Federung zurücksetzen")
		motor.suspend(Vector2.ZERO,0)
		for j in int(hz/12):
			motor.suspend(Vector2(0.12,0),1.0/hz)
		check(absf(motor.shell_grade.x-0.12*(1-pow(0.75,3)))<0.000001,"Federung bei %d Hz" % hz)

func run() -> void:
	suspension()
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
		mounts(drive,idx)
		press(drive,KEY_G)
		check(car.freeze and drive.inspect_car,"Ansicht")
		if car.handling:
			var low := INF
			for wheel in 4:
				var bottom := drive.fleet.meshes[idx*5+wheel+1].get_aabb().position.y
				var hub := car.wheels[wheel].position.y+car.rims[wheel].position.y+car.height
				low = minf(low,hub+bottom)
			check(is_zero_approx(low),title+" Reifen in der Ansicht")
		await process_frame
		await process_frame
		capture("model"+str(idx))
		press(drive,KEY_G)
		await physics_frame
		mounts(drive,idx)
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
		var peak := 0.0
		pedals(1,0,0)
		for j in 5:
			for k in 60:
				await physics_frame
				if car.systems.impacts==impacts:
					approach = absf(car.classic_speed())*3.6
			speeds.append(roundi(absf(car.classic_speed())*3.6))
			drive._seat_model()
			var lift := car.flight.ride_lift(car.handling.road_phase)
			var tyres := drive.camera.alignment(drive.level,car.position-Vector3.UP*car.height,
					car.basis,lift,drive.fleet.tread_points(idx),car.handling.tyre_grade).basis
			peak = maxf(peak,tyres.y.angle_to(car.shell.basis.y))
			for axle_id in car.rims.size():
				var wheel := car.wheels[axle_id]
				var axle := wheel.basis*car.rims[axle_id].basis
				check(axle.is_equal_approx(tyres*wheel.basis),title+" keine Achsrotation")
		pedals(0,0,0)
		check(peak>0.001 and peak<0.101,title+" Karosserieneigung")
		print(title," | Federung ° ",rad_to_deg(peak)," | km/h ",speeds," | Räder ",car.contacts," | Crash ",car.systems.explosions)
		if idx == 8:
			check(car.rims[2].get_child_count() == 2,"Doppelachse")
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
	hollows(drive)
	await landing_treads(drive)
	drive.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("Fahrzeuge | Fehler ",failures)
	quit(1 if failures else 0)
