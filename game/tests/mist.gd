extends "res://tests/course.gd"
## Recorded particle motion, PLC origins and POS smoke in both directions.
const Mist = preload("../tracks/mist.gd")
const Drive = preload("../tracks/drive.gd")
const COUNTS := [{351:4,358:3},{351:2,302:1},{},{351:3,358:16,359:6},{353:3,304:14},{351:10,359:4},{}]
var drive: Drive

func replay() -> void:
	# One 36 Hz trajectory from each observed family, relative to birth.
	# kind, initial velocity, width, growth, last age, offset, width, phase.
	for row in [
		[351,Vector3i(196,2091,172),135675,2148,49,Vector3i(9604,102459,8428),240927,7987],
		[353,Vector3i(24,3362,-8530),163150,3181,99,Vector3i(300,-161964,-519749),478069,8121],
		[358,Vector3i(0,3025,0),157612,2669,149,Vector3i(0,450725,0),555293,7897],
		[359,Vector3i(0,1629,0),265565,2138,149,Vector3i(0,242721,0),584127,5960]]:
		var puff := Mist.Puff.new(row[0])
		puff.velocity = row[1]
		puff.width = row[2]
		puff.growth = row[3]
		for tick in row[4]:
			puff.step()
			check(puff.tile() in range(8),"Gültiges Rauchbild")
		check(puff.life==puff.age+1 and puff.offset==row[5] and puff.width==row[6],"Letzter Schritt %d" % row[0])
		check(puff.tile_start*1024+puff.rate*puff.age==row[7],"Bildzähler %d" % row[0])
		puff.origin = Vector3.ZERO
		var mist := Mist.new()
		mist.sources.append(Mist.Source.new(row[0],Vector3.ZERO))
		mist.clouds.append(puff)
		mist.advance(0,1,Vector3.ZERO,true)
		check(mist.clouds.is_empty(),"Wolke abgelaufen")
	var src := Mist.Source.new(353,Vector3.ZERO)
	for i in 6:
		check(not src.due(0.99),"Noch kein Dampf")
	check(src.due(0.99) and src.counter==0,"Spätester Ausstoß")
	var sim := Mist.new()
	sim.random.seed = 123
	sim.sources.append(src)
	sim.advance(0,120,Vector3(158,0,0),true)
	check(sim.clouds.is_empty(),"Außerhalb des Sichtbereichs")
	sim.advance(120,240,Vector3(150,0,150),true)
	check(not sim.clouds.is_empty(),"Quadratischer Sichtbereich")
	sim.advance(240,0,Vector3.ZERO,true)
	check(sim.clouds.is_empty() and src.counter==0,"Neustart leert Zähler und Wolken")

func inspect(index: int, mirror: bool) -> void:
	var sim := drive.weather.mist
	var counts := {}
	var sign_x := -1 if mirror else 1
	var lights := drive.weather.flares
	check(lights.size()==(17 if index==6 else 0),"Ortsfeste Lichter "+str(index))
	if lights.size()==17:
		check(lights[0].is_equal_approx(Vector3(-3537*sign_x,-456,860)*Mist.SCALE),"Japan PLC 318")
		check(lights[16].is_equal_approx(Vector3(-3462*sign_x,-452,-4833)*Mist.SCALE),"Japan PLC 449")
	var moving := 0
	sim.random.seed = 193
	for source in sim.sources:
		counts[source.kind] = counts.get(source.kind,0)+1
		var point := source.point()
		if source.actor:
			moving += 1
			source.actor.move(64.0/36,0)
			check(source.point()==source.actor.position,"Quelle bewegt sich mit dem Modell")
			if index==0:
				check(source.point().distance_to(point)>1,"Zug bewegt sich")
		var puff := sim.emit(source)
		check(puff.origin==source.point(),"Quelle am Objekt")
		check(puff.visible(true) and puff.visible(false)==(source.kind not in [304,351]),"Rauchoption an Quelle %d"%source.kind)
		if puff.kind==353:
			check(puff.velocity.z<=-7*1024 and puff.velocity.x*sign_x>=0,"Ausstoßrichtung")
			if source==sim.sources[0]:
				check(point.is_equal_approx(Vector3(0,-235,-6375)*Mist.SCALE),"Österreich PLC")
		if puff.kind==358 and index==3 and source==sim.sources[0]:
			check(point.is_equal_approx(Vector3(3258*sign_x,-2305,4011)*Mist.SCALE),"Brasilien PLC")
		var origin := puff.origin
		if source.actor:
			source.actor.move(0,0)
			check(puff.origin==origin,"Alte Wolke bleibt am Entstehungsort")
		check(puff.page==(768 if source.kind in [351,359] else (512 if source.kind==302 else 640)),"Texturhälfte")
	check(counts==COUNTS[index],"Quellen %d %s" % [index,counts])
	check(moving==[2,3,0,0,14,0,0][index],"Bewegliche Quellen")
	print(index," | Spiegel ",mirror," | Quellen ",counts)
	if index==4:
		var avalanche := sim.sources[3]
		sim.advance(0,80,avalanche.point(),false)
		check(not sim.clouds.any(func(p): return p.kind==304),"Keine Schneewolke bei abgeschalteter Lawine")
		sim.advance(80,160,avalanche.point(),true)
		check(sim.clouds.any(func(p): return p.kind==304) and sim.clouds.size()<=200,"Lawinenstaub")

func picture(index: int, id: int, tick: int) -> void:
	var sim := drive.weather.mist
	var source := sim.sources[id]
	sim.clear()
	sim.random.seed = 193
	var camera := drive.camera
	var point := source.point()
	for i in range(1,tick+1):
		for moving in drive.level.actors:
			moving.move(i/36.0,1.0/36)
		point = source.point()
		sim.advance(i-1,i,point,true)
	# Isolate this family so another emitter cannot mask a broken switch.
	sim.clouds = sim.clouds.filter(func(p): return p.kind==source.kind)
	check(not sim.clouds.is_empty(),"Wolken im Bild")
	drive.trails.show_smoke = true
	drive.car.hide()
	drive.level.paint.set_shader_parameter("overview",true)
	var view := Transform3D.IDENTITY
	view.basis.y.y = 0.045/0.021
	view.origin.y = point.y*(1-view.basis.y.y)
	drive.level.paint.set_shader_parameter("elevation",Vector2(view.basis.y.y,view.origin.y))
	drive.level.update_layers()
	drive.trails.terrain = view
	if source.kind==353:
		point.z -= 7
	camera.position = point+Vector3(12,21,17)
	camera.look_at(point)
	camera.reset_physics_interpolation()
	await process_frame
	await process_frame
	var file := "quelle-%d-%d-%d" % [index,source.kind,id]
	capture(file)
	var after := root.get_texture().get_image().get_data()
	drive.trails.show_smoke = false
	await process_frame
	await process_frame
	capture(file+"-ohne-rauch")
	var reduced := root.get_texture().get_image().get_data()
	drive.trails.show_smoke = true
	sim.clear()
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	var before := root.get_texture().get_image().get_data()
	var changed := 0
	for i in range(0,after.size(),4):
		if before[i]!=after[i] or before[i+1]!=after[i+1] or before[i+2]!=after[i+2]:
			changed += 1
	print(file," | Pixel ",changed)
	check(changed>25,"Sichtbare Wolken "+file)
	check(reduced==(before if source.kind in [304,351] else after),"Rauchschalter im Bild "+file)

func lamps() -> void:
	var lights := drive.weather.flares
	if lights.size()!=17:
		return
	drive.car.hide()
	drive.hud.hide()
	drive.trails.cones.clear()
	drive.level.paint.set_shader_parameter("overview",true)
	var camera := drive.camera
	# View every light from above, then look through the elevated road
	# and the building to confirm they hide the cores at the lower angle.
	for shot in lights.size()+2:
		var blocked := shot>=lights.size()
		var id: int = [10,16][shot-lights.size()] if blocked else shot
		var point := lights[id]
		var name := "tokyo-%d" % id
		if blocked:
			name += "-verdeckt"
		var view := Transform3D.IDENTITY
		view.basis.y.y = 0.045/0.021
		view.origin.y = point.y*(1-view.basis.y.y)
		drive.level.paint.set_shader_parameter("elevation",Vector2(view.basis.y.y,view.origin.y))
		drive.level.update_layers()
		drive.trails.terrain = view
		var offset := Vector3(0,19,-2)
		if blocked or id in [0,2]:
			offset = Vector3(5,15,12)
		elif id==10:
			# The upper roadway crosses 10.65 m above this source.
			offset = Vector3(0,6,-10)
		camera.position = point+offset
		camera.look_at(point)
		camera.reset_physics_interpolation()
		await process_frame
		await process_frame
		capture(name)
		var after := root.get_texture().get_image()
		drive.weather.flares = PackedVector3Array()
		await process_frame
		await process_frame
		RenderingServer.force_draw()
		var before := root.get_texture().get_image()
		drive.weather.flares = lights
		var center := after.get_size()/2
		var color := after.get_pixelv(center)
		print(name," | ",before.get_pixelv(center)," > ",color)
		if blocked:
			check(color==before.get_pixelv(center),"Verdeckter Lichtkern "+name)
		else:
			var under := before.get_pixelv(center)
			var expected := Color.WHITE.lerp(under,0.18)
			check(under.v<0.8 and absf(color.r-expected.r)<0.02 and absf(color.g-expected.g)<0.02
					and absf(color.b-expected.b)<0.02,"Durchscheinender Lichtkern "+name)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
	replay()
	drive = Drive.new()
	root.add_child(drive)
	drive.set_physics_process(false)
	drive.set_process(false)
	for index in 7:
		for mirror in [true,false]:
			check(drive.choose(index,mirror),"Strecke")
			inspect(index,mirror)
		if folder.is_empty():
			continue
		match index:
			0: await picture(0,5,131)
			1: await picture(1,0,90)
			3: await picture(3,6,150)
			4:
				await picture(4,1,110)
				await picture(4,3,70)
			5:
				await picture(5,4,125)
				await picture(5,10,150)
			6: await lamps()
	drive.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("Dampf und Nebel | Fehler ",failures)
	quit(1 if failures else 0)
