extends "res://tests/course.gd"
## Recorded pairs of consecutive camera updates in the Windows version.
const Drive = preload("../tracks/drive.gd")
const Race = preload("../tracks/competition.gd")
const Chase = preload("../tracks/classic_camera.gd")
const COUNTS := [191,170,233,227,253,194,251]
const MARKED := [89,50,113,160,117,144,152]
var drive: Drive

func pair(before: Array, target: Array, expected: Array) -> void:
	var cam := drive.camera
	cam.reset(1.5*PI-before[1])
	cam.elevation = before[0]
	cam.tilt = before[2]
	cam.distance_units = before[3]
	cam.step(1.5*PI-target[0],(target[1]-5)*Chase.MAP_Y,target[2],target[3],-target[4],0,false,false)
	check(absf(cam.elevation-expected[0])<0.001,"Höhe")
	check(absf(cam.azimuth-(1.5*PI-expected[1]))<0.00001,"Drehung")
	check(absf(cam.tilt-expected[2])<0.001,"Neigung")
	check(cam.distance_units==expected[3] and cam.behind==before[3]*0.5,"Abstand")

func compare() -> void:
	pair([-1186.497186,3.60706508,9.267789,383],
		[3.60706508,-1558.258522,0.261215,168.277,5.35145263],
		[-1183.076670,3.60706508,10.817353,384])
	pair([-1267.479847,4.23021565,79.725653,368],
		[4.15685422,-1711.297133,-0.00365994,137.589,5.34861455],
		[-1268.183207,4.22104547,79.419565,367])
	pair([-1234.278913,3.92783417,133.052326,323],
		[3.83582611,-1707.0,0.0,68.565,4.3211534],
		[-1224.653433,3.91633316,148.729530,313])
	var cam := drive.camera
	cam.reset(PI-0.01)
	cam.elevation = 405
	cam.step(-PI+0.07,0,0,60,PI,2,false,false)
	check(absf(cam.azimuth-PI)<0.00001 and cam.adjustment==-20,"Winkelgrenze und Anstieg")
	cam.step(PI,0,0,60,PI,11,false,true)
	check(cam.adjustment==0 and cam.accident==5,"Sinken und Unfall")
	cam.step(PI,0,0,60,PI,0,false,false)
	check(is_equal_approx(cam.accident,4.9),"Ausklang")
	cam.reset(0)
	cam.advance(1.0,drive.level,Vector3.INF,0.5,0,0,0,false,false)
	var turn := cam.azimuth
	cam.reset(0)
	for i in 120:
		cam.advance(1.0/120,drive.level,Vector3.INF,0.5,0,0,0,false,false)
	check(absf(turn-cam.azimuth)<1e-6 and absf(turn-0.5*(1-pow(0.875,36)))<1e-6,"36 Schritte pro Sekunde")

func smooth_turn() -> void:
	var cam := drive.camera
	const TURN := 0.02
	for fps: int in [60,75,90,120,144,165,240]:
		cam.reset(0)
		var tick := 0
		var worst := 0.0
		for i in fps:
			var sample := i*120.0/float(fps)
			while tick<=floori(sample):
				cam.advance(1.0/120,drive.level,Vector3.INF,cam.azimuth+8*TURN,0,0,0,false,false)
				tick += 1
			cam.present(Vector3.ZERO,false,0,sample-floorf(sample))
			var expected := maxf(0,sample*36.0/120-1)*TURN
			worst = maxf(worst,absf(angle_difference(expected,cam.heading)))
		check(worst<0.00001,"Gleichmäßiger Schwenk bei %d Hz" % fps)

func explosion() -> void:
	var cam := drive.camera
	var path := Drive.ReturnPath.new(Transform3D.IDENTITY,Transform3D.IDENTITY,0,0,PackedByteArray())
	var pool := preload("../tracks/explosion.gd").new()
	path.blast = pool.impact(Vector3.ZERO,false)
	pool.advance(20*pool.STEP)
	cam.reset(0)
	for rear in [false,true]:
		cam.present(Vector3.ZERO,rear)
		var start := cam.position
		for i in 21:
			path.elapsed = float(i)/36
			var lift := path.camera_lift()
			check(lift>=0 and lift<=(20-i)*25 and lift==path.camera_lift(),"Abklingender Kamerastoß")
			cam.present(Vector3.ZERO,rear,lift)
			check(cam.position.is_equal_approx(start+Vector3.UP*lift*Chase.UNIT),"Nur die Kamerahöhe ändert sich")
			check(cam.ground_y==0 and cam.pivot==400,"Unveränderte Fahrbahn und Verfolgung")
	path.elapsed = 0
	check(path.camera_lift()>0,"Eigene Explosion")
	path.water = true
	check(path.camera_lift()==0,"Kein Explosionsstoß bei der Wasserfontäne")

func shadows() -> void:
	drive.race.track = 0
	drive.race.mode = Race.SINGLE
	drive.race.slot = 0
	drive.race.start()
	var field := drive.race.field
	var paint := drive.level.paint
	drive._ground_effects(drive.car.transform,1)
	check(paint.get_shader_parameter("shadow_count")==6,"Sechs Schatten in der Startaufstellung")
	for i in 6:
		var bounds := drive.shadow_bounds[i]
		var size := field.bodies[i].bounds.size
		check(Vector2(bounds.x,bounds.y)*2==Vector2(size.z,size.x),"Schattenmaße Wagen %d" % i)
	field.cars[1].hide()
	drive.car.hide()
	drive._ground_effects(drive.car.transform,1)
	check(paint.get_shader_parameter("shadow_count")==4,"Keine Schatten unsichtbarer Wagen")

func projection() -> void:
	var cam := drive.camera
	var original := cam.resolution
	var size := root.get_visible_rect().size
	# Native height, vertical focal length and depth offset captured
	# in Canada on the grid and 205 ticks after the green light.
	var modes := [Vector3(200,164,25),Vector3(480,425,10),Vector3(600,550,10)]
	for i in modes.size():
		var mode: Vector3 = modes[i]
		cam.resolution = i
		cam.reset(0)
		for rear in [false,true]:
			cam.present(Vector3.ZERO,rear)
			var origin := Vector3(0,405,-200 if rear else 200)*Chase.UNIT
			for distance: int in [300,2000]:
				var world := origin+cam.basis*Vector3(35,75,-distance)*Chase.UNIT
				var pixels := (cam.unproject_position(world)-size*0.5)*mode.x/size.y
				var expected := Vector2(35,-75)*mode.y/(distance+mode.z)
				check(pixels.distance_to(expected)<0.002,"Projektion %d bei Tiefe %d" % [i,distance])
		cam.retry(Transform3D.IDENTITY)
		var retry := cam.transform
		cam.retry(Transform3D.IDENTITY)
		check(cam.transform.is_equal_approx(retry),"Kein zusätzlicher Versatz beim Wiederholen")
	cam.resolution = original

func heights() -> void:
	var cam := drive.camera
	cam.ground_y = -4
	cam.scenery(true)
	var point := Vector3(3,-4,-1)
	check((cam.terrain*point).is_equal_approx(point),"Bezugsfläche")
	var rise := Vector3.UP*100*Chase.MAP_Y
	check((cam.terrain*(point+rise)).is_equal_approx(point+Vector3.UP*4.5),"Kartenhöhe")
	var rival := Race.Field.vehicle(drive.fleet,6)
	drive.add_child(rival)
	rival.position = point+rise
	rival.reset_physics_interpolation()
	var mount: Vector3 = rival.get_child(0).position
	cam.vehicle(rival)
	cam.vehicle(rival)
	check(rival.position.is_equal_approx(point+rise),"Physikposition unverändert")
	check(rival.get_child(0).global_position.is_equal_approx(point+Vector3.UP*4.5+mount),"Gegnerhöhe")
	var between := point+rise+Vector3(0.35,0,0.2)
	var planes: Array[Plane] = [Plane(Vector3.RIGHT,-100)]
	cam.vehicle(rival,between,null,null,1,0,0,planes)
	check(rival.get_child(0).global_position.is_equal_approx(point+Vector3.UP*4.5+mount),"Abseits der Kamera ruht die Karosserie")
	planes[0] = Plane(Vector3.RIGHT,0)
	cam.vehicle(rival,between,null,null,1,0,0,planes)
	check(rival.get_child(0).global_position.is_equal_approx(cam.terrain*between+mount),"Geglättete Position")
	check(rival.position.is_equal_approx(point+rise),"Geglättete Anzeige lässt die Physik am Ort")
	cam.scenery(false)
	cam.vehicle(rival)
	check(rival.get_child(0).position.is_equal_approx(mount),"Zurück zur Kartenansicht")
	rival.free()

func uneven_road(section: int, slot := -1) -> void:
	var treads := drive.fleet.tread_points(slot) if slot>=0 else PackedVector3Array()
	var level := drive.level
	var a := level.centers[section]
	var b := level.centers[section+1]
	var axes := Basis.looking_at((b-a).slide(Vector3.UP))
	var steps := ceili((b-a).slide(Vector3.UP).length()/0.2)
	var previous := Vector3.ZERO
	var peak := 0.0
	for k in steps+1:
		var p := a.lerp(b,float(k)/steps)
		var sample := level.surface_grid.contact(p,level.reflected,true)
		if sample.x<0 or sample.x>=30 or absf(sample.y-p.y)>0.7:
			previous = Vector3.ZERO
			continue
		p.y = sample.y
		var grounded := drive.camera.alignment(level,p,axes,0.0,treads)
		var up := (axes*grounded.basis).y
		if previous!=Vector3.ZERO:
			peak = maxf(peak,rad_to_deg(previous.angle_to(up)))
		previous = up
		if slot<0 and k==0 and drive.index==3 and section==76:
			var gap := Drive.Flight.CLEARANCE
			var hop := drive.camera.alignment(level,p+Vector3.UP*gap*0.5,axes)
			var free := drive.camera.alignment(level,p+Vector3.UP*(gap+0.01),axes)
			check(up.angle_to(Vector3.UP)>0.3,"Steile Bodenwelle")
			check(absf(hop.basis.get_rotation_quaternion().get_angle()-
					grounded.basis.get_rotation_quaternion().get_angle()*0.5)<0.001,"Neigung beim Abheben")
			check(hop.origin.is_zero_approx() and free.is_equal_approx(Transform3D.IDENTITY),"Freie Fluglage")
	print(drive.index," / ",section," | Modell ",slot," | größte Änderung auf 20 cm ",peak)
	check(peak>0 and peak<4,"Sanfter Neigungswechsel über die Fahrbahnkante")

func stacked_roads() -> void:
	var cam := Chase.new()
	var level := Chase.Level.new()
	level.surface_grid = Chase.Level.SurfaceGrid.new()
	level.sectors = PackedInt32Array([0,1])
	level.surfaces = PackedByteArray([11,21])
	for sign_y: int in [1,-1]:
		for corner: Vector2 in [Vector2(-4,-4),Vector2(4,-4),Vector2(0,4)]:
			level.road.append(Vector3(corner.x,sign_y*(0.6+corner.x*0.1),corner.y))
	cam.bind_course(level)
	for sign_y: int in [1,-1]:
		var aligned := cam.alignment(level,Vector3.UP*0.6*sign_y,Basis.IDENTITY)
		var expected := Vector3(-sign_y*0.1*Chase.UNIT/Chase.MAP_Y,1,0).normalized()
		check(aligned.basis.y.is_equal_approx(expected),"Keine Neigung der Gegenebene")
	cam.free()
	level.free()

# Vegas at the Canadian crossing. The mesh used to stop correcting the
# displayed height in one frame as the centre crossed the lip.
func ramp_exit(mirror: bool) -> void:
	var axis := -1.0 if mirror else 1.0
	var camera := drive.camera
	var before := Vector3(-100.2106*axis,7.414686,24.5379)
	var after := Vector3(-99.94904*axis,7.533286,23.53825)
	var prior := -INF
	for tick in 17:
		var fraction := tick/16.0
		var center := before.lerp(after,fraction)
		var lift := lerpf(0.147908,0.206810,fraction)
		var correction := camera.alignment(drive.level,center,Basis.IDENTITY,lift,drive.fleet.tread_points(9))
		var y := center.y*Chase.UNIT/Chase.MAP_Y+correction.origin.y
		check(y>=prior-0.01,"Gleichmäßiger Übergang an der Schanzenkante")
		prior = y
	check(camera.alignment(drive.level,after,Basis.IDENTITY).origin.y>0.2,"Hinterachse noch über der Kante")
	var free := Vector3(-99.41621*axis,7.757886,21.49947)
	check(camera.alignment(drive.level,free,Basis.IDENTITY).origin.is_zero_approx(),"Keine Resthöhe im Flug")

func routes() -> void:
	for mirror in [false,true]:
		for i in 7:
			check(drive.choose(i,mirror),"Strecke")
			var level := drive.level
			check(drive.camera.ramp_edges.size()==[2,1,3,1,2,3,2][i],"Schanzenkanten auf Strecke %d" % i)
			if i==0:
				ramp_exit(mirror)
			for section: int in {0:[85],1:[85,86],3:[75,76,77],4:[57]}.get(i,[]):
				uneven_road(section)
				if i==3:
					for slot in 11:
						uneven_road(section,slot)
			var grid := drive.free_line.pose(0,0)
			var views := drive.hud.panel.instruments.cameras if drive.hud.panel.instruments else PackedFloat32Array()
			for page in 3:
				drive.camera.results(grid,level,grid.origin.y,views,page)
				check(drive.camera.transform.is_finite(),"Zielansicht %d auf Strecke %d" % [page,i])
				if views.size()==105:
					var j := (3*i+page)*5
					var side := -1.0 if mirror else 1.0
					var cam := drive.camera
					var eye: Vector3 = cam.position-cam.basis.z*(Chase.DEPTH[cam.resolution]*Chase.UNIT)
					var point: Vector3 = cam.terrain.affine_inverse()*eye
					var expected := Vector2((views[j]-25600)*side,views[j+2]-25600)*Chase.UNIT
					check(Vector2(point.x,point.z).distance_to(expected)<0.001,"Original-Standort %d/%d" % [i,page])
					var angles := Vector3(-views[j+3],(views[j+4]-PI)*side,0)
					check(cam.basis.is_equal_approx(Basis.from_euler(angles)),"Original-Blickwinkel %d/%d" % [i,page])
				elif page==0:
					check(drive.camera.is_position_in_frustum(grid.origin),"Ziel im Bild auf Strecke %d" % i)
			var marked := 0
			for c in level.camera_codes:
				if c>0:
					marked += 1
			check(level.camera_codes.size()==COUNTS[i] and marked==MARKED[i],"Kamerawerte %d" % i)
			var seen := {}
			for f in level.sectors.size():
				var id := level.sectors[f]
				if id<0 or seen.has(id):
					continue
				var p := (level.road[3*f]+level.road[3*f+1]+level.road[3*f+2])/3
				if drive.camera.locate(level,p)==id:
					seen[id] = true
			check(seen.size()==COUNTS[i],"Abschnitte %d auf Strecke %d" % [seen.size(),i])

func frame(title: String) -> void:
	await process_frame
	await process_frame
	var cam := drive.camera
	var point := drive.car.get_global_transform_interpolated().origin-Vector3.UP*drive.car.height
	var pos := cam.unproject_position(point)/root.get_visible_rect().size
	print(title," | Wagen ",pos," Kamera ",cam.height," m Neigung ",rad_to_deg(-cam.rotation.x)," Abschnitt ",cam.sector)
	check(pos.x>0.3 and pos.x<0.7 and pos.y>0.35 and pos.y<0.96,title)
	capture(title)

func damping() -> void:
	var target := Vector3(0.25,0.12,-0.1)
	var reference := Vector3.INF
	for hz: int in [30,60,120]:
		var spring := Chase.Suspension.new()
		var dt := 1.0/hz
		spring.follow(Vector3.ZERO,Vector3.ZERO,dt)
		var first := spring.follow(target,Vector3.ZERO,dt)
		check(first.x>0 and first.x<target.x,"Trägheit bei %d Hz" % hz)
		for step in range(1,hz/5):
			spring.follow(target,Vector3.ZERO,dt)
		check(spring.pose.x>target.x,"Nachschwingen bei %d Hz" % hz)
		if reference.is_finite():
			check(spring.pose.distance_to(reference)<0.00001,"Gleiche Antwort nach 200 ms")
		reference = spring.pose
		for step in hz:
			spring.follow(target,Vector3.ZERO,dt)
		check(spring.pose.is_equal_approx(target),"Federung kommt zur Ruhe")
		spring.follow(Vector3.ZERO,Vector3.RIGHT*20,dt)
		check(spring.pose==Vector3.ZERO and spring.rate==Vector3.ZERO,"Keine Restbewegung nach Rücksetzung")

func run() -> void:
	damping()
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	compare()
	smooth_turn()
	explosion()
	projection()
	heights()
	stacked_roads()
	routes()
	shadows()
	drive.race.track = 0
	drive.race.mode = Race.TRIAL
	drive.race.slot = 1
	drive.race.skill = 2
	drive.race.start()
	check(is_equal_approx(drive.race.duration,200.0/36),"200 Starttakte")
	check(drive.hud.panel.lights,"Vier Ampelbilder")
	for stage in 4:
		for i in 166:
			await physics_frame
		check(drive.race.light==maxi(0,stage-1) and drive.car.freeze,"Ampelphase %d" % stage)
		if stage==2 and drive.fx:
			check(drive.fx.signal_player.stream!=null and drive.fx.signal_player.stream==drive.fx.signals[0],"Rot")
	for i in 5:
		await physics_frame
	await frame("kamera-start")
	check(drive.race.light==3 and not drive.car.freeze,"Grün")
	if drive.fx:
		check(drive.fx.signal_player.stream!=null and drive.fx.signal_player.stream==drive.fx.signals[1],"Freigabeton")
	var cam := drive.camera
	check(cam.height>17 and cam.height<20 and cam.angle>40 and cam.angle<50,"Startansicht")
	pedals(1,0,0)
	for i in 160:
		await physics_frame
	await frame("kamera-gerade")
	for i in 12:
		await physics_frame
	check(drive.race.light==-1,"Startampel ausgeblendet")
	pedals(1,0,1)
	for i in 55:
		await physics_frame
	pedals(0,0,0)
	await frame("kamera-kurve")
	var center := drive.car.position
	var front := cam.position
	cam.present(center,true)
	check((front-center).slide(Vector3.UP).dot((cam.position-center).slide(Vector3.UP))<0,"Rückblick")
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("Kamera | Fehler ",failures)
	quit(1 if failures else 0)
