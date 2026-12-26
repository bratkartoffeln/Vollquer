extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
var drive: Drive

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	for i in 7:
		var normal := PackedVector3Array()
		for mirror in [false,true]:
			check(drive.choose(i,mirror),"Strecke laden")
			drive.weather.enabled = false
			await physics_frame
			var level := drive.level
			var n := level.route.size()
			check(level.centers.size()==n and n>2,"Rücksetzpunkte")
			check(level.sectors.size()*3==level.road.size(),"Abschnittszuordnung")
			check(level.recovery(-1)==null and level.recovery(n)==null,"Nebenweg")
			var missing := 0
			for j in n:
				var target := j+2 if j+2<n else 0
				var pose = level.recovery(j)
				var p := Vector3.INF
				if pose==null:
					missing += 1
				else:
					p = pose.origin
					check(p.distance_to(level.centers[target])<3.2,"Zielabschnitt %d" % j)
				if mirror:
					if p.is_finite():
						check(p.distance_to(normal[j]*Vector3(-1,1,1))<0.01,"Gespiegeltes Ziel")
					else:
						check(not normal[j].is_finite(),"Gespiegelte Lücke")
				else:
					normal.append(p)
			check(missing==int(i==4),"Unsichere Rücksetzpunkte")
			for tick in 60:
				await physics_frame
			var source := level.sector_at(drive.last_contact)
			# The bus can straddle the start with just the rear axle down.
			check(source==0 or source==n-1,"Startsektor %d auf Strecke %d" % [source,i])
			var before := drive.car.systems.explosions
			drive.car.systems.wreck("Test")
			for tick in 150:
				await physics_frame
			check(drive.car.visible and drive.car.contacts>=2 and drive.car.systems.explosions==before+1,"Radkontakt")
			var expected := 2 if source==0 else 0
			check(drive.restored_at.distance_to(level.centers[expected])<3.2,"Zwei Abschnitte vor oder Start")
			drive.safe = 0
			drive.restore()
			check(drive.restored_at==level.points[0],"Manuelles Zurücksetzen")
			print(i," | Spiegel ",mirror," | Ziele ",n-missing,"/",n," | Startsektor ",source)
	drive.queue_free()
	await process_frame
	print("Rückkehr | Fehler ",failures)
	quit(1 if failures else 0)
