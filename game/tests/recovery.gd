extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
var drive: Drive

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	for i in 7:
		var normal := PackedVector3Array()
		var headings := PackedVector3Array()
		for mirror in [false,true]:
			check(drive.choose(i,mirror),"Strecke laden")
			drive.weather.enabled = false
			await physics_frame
			var level := drive.level
			var n := level.route.size()
			var total := level.centers.size()
			check(total==n+[14,29,24,21,49,18,11][i] and n>2,"Rücksetzpunkte")
			check(level.recovery_ids.size()==total and level.recovery_angles.size()==total,"Zieltabelle")
			check(level.sectors.size()*3==level.road.size(),"Abschnittszuordnung")
			check(level.recovery(-1)==null and level.recovery(total)==null,"Ungültige Abschnitte")
			var missing := 0
			for j in total:
				var target := level.recovery_ids[j]
				if j<n:
					var expected := 1 if j==n-1 else mini(j+2,n-1)
					if j==n-3 and level.surface_grid.slot_count>n:
						expected = n-2
					check(target==expected,"Hauptroute %d" % j)
				var signed_slot := drive.free_line.return_slot(level,j)
				var signed_target := drive.free_line.return_target(level,signed_slot,-1)
				if j<n and signed_slot<0:
					# All 15 shared entrances have at least two side gates.
					var fork := 0
					while fork<level.forks.size() and level.forks[fork]!=j:
						fork += 4
					check(fork<level.forks.size() and signed_target==n+level.forks[fork+2]+1,"Einfahrt %d" % j)
				else:
					check(signed_target==target,"Bestätigter Abschnitt %d" % j)
				var pose = level.recovery(j)
				var p := Vector3.INF
				if pose==null:
					missing += 1
				else:
					p = pose.origin
					check(p.distance_to(level.centers[target])<3.2,"Zielabschnitt %d" % j)
				var forward: Vector3 = -pose.basis.z if pose!=null else Vector3.ZERO
				if mirror:
					check(forward.distance_to(headings[j]*Vector3(-1,1,1))<0.001,"Gespiegelte Ausrichtung")
					if p.is_finite():
						check(p.distance_to(normal[j]*Vector3(-1,1,1))<0.01,"Gespiegeltes Ziel")
					else:
						check(not normal[j].is_finite(),"Gespiegelte Lücke")
				else:
					normal.append(p)
					headings.append(forward)
			# The final driving section is repeated on six courses.
			# Only the placement heading changes, not the road heading.
			var last := n-2
			var original := level.recovery_angles[last]
			var classic: Transform3D = level.placement(last)
			var yaw := original if i==2 else 0.0
			check(absf(angle_difference(classic.basis.get_euler().y,yaw))<0.00001,"Richtung an der Ziellinie")
			level.original_return_heading = false
			var custom: Transform3D = level.placement(last)
			check(absf(angle_difference(custom.basis.get_euler().y,original))<0.00001,"Eigen folgt der Straße")
			level.original_return_heading = true
			check(missing==int(i==4),"Unsichere Rücksetzpunkte")
			for tick in 60:
				await physics_frame
			var source := level.sector_at(drive.last_contact)
			# The bus can straddle the start with just the rear axle down.
			check(source==0 or source==n-1,"Startsektor %d auf Strecke %d" % [source,i])
			var slot := drive.car.flight.steering_slot
			check(slot in [0,1],"Hinterachse am Start bei %d" % slot)
			var before := drive.car.systems.explosions
			drive.car.systems.wreck("Test")
			for tick in 400:
				await physics_frame
			check(drive.car.visible and drive.car.contacts>=2 and drive.car.systems.explosions==before+1,"Radkontakt")
			var expected := 2 if slot==1 else 1
			check(drive.restored_at.distance_to(level.centers[expected])<3.2,"Zwei Abschnitte ab Startbereich")
			drive.safe = 0
			drive.restore()
			check(drive.restored_at==level.points[0],"Manuelles Zurücksetzen")
			print(i," | Spiegel ",mirror," | Ziele ",total-missing,"/",total," | Startsektor ",source)
			if not mirror:
				await branches(n,total)
			if i==6:
				await divider(n+5)
	drive.queue_free()
	await process_frame
	print("Rückkehr | Fehler ",failures)
	quit(1 if failures else 0)

func divider(source: int) -> void:
	var j := drive.level.sectors.find(source)*3
	var road := drive.level.road
	for slot in 11:
		drive.spawn(3+slot)
		drive.last_contact = (road[j]+road[j+1]+road[j+2])/3
		# Synthetic wheel contact, without a corresponding rear-axle sample.
		drive.car.flight.steering_slot = Drive.Level.SurfaceGrid.NO_SLOT
		drive.restore(true)
		var target := drive.level.centers[drive.level.recovery_ids[source]]
		check(drive.restored_at.distance_to(target)<5.2,"Tokyo Einmündung %d" % slot)
		for tick in 60:
			await physics_frame
		check(drive.car.visible and drive.car.contacts>=2,"Tokyo Trennwand %d" % slot)

func branches(n: int, total: int) -> void:
	var level := drive.level
	var joins := 0
	for j in range(0 if "--full" in OS.get_cmdline_user_args() else n,total):
		# The first triangle can be a vertical sign or have zero area.
		var best := 0.0
		var face := level.sectors.find(j)
		while face>=0:
			var k := 3*face
			var p := level.road[k]
			var a := level.road[k+1]
			var b := level.road[k+2]
			var area := absf((a-p).cross(b-p).y)
			if area>best:
				best = area
				drive.last_contact = (p+a+b)/3
			face = level.sectors.find(j,face+1)
		check(best>0 and level.sector_at(drive.last_contact)==j,"Dreieck in Abschnitt %d" % j)
		var target := level.recovery_ids[j]
		if j>=n:
			if target<n:
				joins += 1
			else:
				check(target==j+2,"Zwei Nebenwegabschnitte")
		# Synthetic wheel contact, without a corresponding rear-axle sample.
		drive.car.flight.steering_slot = Drive.Level.SurfaceGrid.NO_SLOT
		drive.restore(true)
		var gap := drive.restored_at.distance_to(level.centers[target])
		if gap>3:
			print("Versatz ",j," nach ",target," um ",gap)
		check(gap<6 or (gap<11 and level.sector_at(drive.restored_at)==target),"Ziel ab Abschnitt %d" % j)
		for tick in 60:
			await physics_frame
		check(drive.car.visible and drive.car.contacts>=2,"Radkontakt ab Abschnitt %d" % j)
	print("Nebenwege ",total-n," | Rückkehr zur Hauptroute ",joins)
