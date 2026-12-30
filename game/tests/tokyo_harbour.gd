extends "res://tests/edges.gd"
## Tokyo's open quay in front of the freighter. Start the bus on the road
## three metres before the lip. At 40 and 55 m/s the falling car
## reaches the side of the ship before it hits the water.
## Run with --headless --fixed-fps 120 --script res://tests/tokyo_harbour.gd
const Field = preload("../tracks/field.gd")

func spray(at: Vector3, label: String) -> void:
	var harbour := drive.level.harbour
	check(harbour.active==1,label+" Wellenring")
	if harbour.active!=1:
		return
	var spray_node := drive.splashes.get_child(0) as MeshInstance3D
	var center := Vector2(spray_node.position.x,spray_node.position.z)
	var ring := harbour.rings[0]
	check(Vector2(ring.x,ring.y).is_equal_approx(center) and ring.z>0,label+" Ring um die Gischt")
	for hull in harbour.hulls:
		check(not Geometry2D.is_point_in_polygon(center,hull),label+" Gischt außerhalb des Schiffsrumpfs")
	if at.z> -280:
		check(at.is_equal_approx(spray_node.position),label+" Gischt direkt am Wasseraufprall")

func plunge(axis: float, speed: float) -> void:
	var lip := Vector3(-95.76*axis,-12.054,-270.495)
	var outward := Vector3(0.09*axis,0,-13.41).normalized()
	var approach := lip-outward*3.0
	var ground := cast(approach+Vector3.UP*3,approach-Vector3.UP*3)
	var label := "Kai %.0f m/s Spiegel %s" % [speed,axis<0]
	if not ground or ground.normal.y<=0.45:
		check(false,label+" Fahrbahn")
		return
	var car := drive.car
	drive.safe = drive.level.points.find(drive.level.nearest_frame(ground.position).origin)
	drive.restore()
	car.systems.damage.fill(0)
	car.systems.tick = 0
	car.systems.shield_until = 0
	car.reset_at(ground.position+Vector3.UP*(car.height+0.07),speed,atan2(-outward.x,-outward.z))
	car.reset_physics_interpolation()
	var supported := false
	for tick in 240:
		await physics_frame
		if car.contacts>=2:
			supported = true
		if drive.returning:
			break
	check(supported,label+" Bodenkontakt vor der Kante")
	var path := drive.returning
	check(path!=null and path.water and path.blast==null,label+" Gischt statt Explosion")
	if not path:
		return
	print(label," | ",path.origin.origin," ",drive.hud.info)
	check(path.target==171,label+" Rückkehr zum Kai")
	if speed>=40:
		check(path.origin.origin.z> -289 and path.origin.origin.z< -285,label+" Gischt vor dem Frachter")
	check(absf(path.origin.origin.y+14.3)<0.2,label+" Wasserhöhe")
	check(not car.visible and car.freeze,label+" Wagen versunken")
	for i in 28:
		await physics_frame
	await process_frame
	await process_frame
	check(drive.splashes.active==1 and drive.trails.explosions.count()==0,label+" eine Fontäne ohne Feuer")
	spray(path.origin.origin,label)
	if drive.fx:
		check(drive.fx.splash_sample!=null and drive.fx.bang.stream==drive.fx.splash_sample,label+" Wasserklang")
	for tick in 395:
		await physics_frame
	check(drive.splashes.active==0 and drive.level.harbour.active==0,label+" Gischt und Wellen abgeklungen")
	check(car.visible and not car.freeze and not drive.returning and car.contacts>=2,label+" zurück auf der Straße")

func inspect_relief(level: Level) -> void:
	var arrays := (level.get_node("Terrain") as MeshInstance3D).mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var solid: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var north := 0
	var south := 0
	for k in solid:
		if colors[k].a>0.05:
			continue
		if points[k].z< -225:
			north += 1
		elif points[k].z>200:
			south += 1
	check(north>900 and south>2000,"Verfeinerter Wellenbrecher und Südhang")
	var water := level.harbour.water
	# The original basin drops from -680 at the quay to -689 offshore.
	for p in water:
		var y := roundi(p.y/Level.SurfaceGrid.Y)
		check(p.z<=-225 and y>=-689 and y<=-680,"Wasser bleibt im Hafenbecken")

func inspect(axis: float, eigen: bool) -> void:
	var level := drive.level
	check(level.has_node("Terrain/TokyoHarbour")==eigen,"Hafen nur im Eigenmodus")
	check((level.harbour!=null)==eigen,"Hafeneffekte nur im Eigenmodus")
	check(drive.splashes.harbour==eigen,"Runde Gischt nur im Eigenmodus")
	if eigen and level.harbour:
		inspect_relief(level)
	# Separate jump pit, sloped apron, inner basin and water beyond the boats.
	var positions := [Vector3(-53,-1,-50),Vector3(-80,-12,-271),Vector3(-80,-12,-278),Vector3(-110,-12,-324)]
	var expected := [110,131,131,131] if eigen else [110,110,131,80]
	for i in positions.size():
		var p: Vector3 = positions[i]
		p.x *= axis
		var grid := level.surface_grid.contact(p,level.reflected)
		var hit := cast(p+Vector3.UP*6,p-Vector3.UP*15,Level.CROSSING|Level.ROCK)
		var code: int = hit.collider.get_meta("contact_code") if hit else -1
		check(int(grid.x)==expected[i] and code==expected[i],"Raster und Fallkontakt "+str(p))

func rival(axis: float, near_ship: bool) -> void:
	var field := Field.new()
	field.setup(drive.level,drive.fleet,6,false,2)
	var node := field.cars[1]
	node.position = Vector3(-110*axis,-13.9,-324)
	var flight := field.effects[1].flight
	if near_ship:
		node.position = Vector3(-95*axis,-13.1,-289.7)
	flight.launch(Field.RivalFlight.CREST,node,Vector3.FORWARD*(30 if near_ship else 5),8,0,0,0)
	for tick in 10:
		field._air_step(1,drive.level,1.0/72)
		if field.effects[1].returning:
			break
	var other := field.effects[1].returning
	check(other!=null and other.water,"Gegner im Hafen")
	if near_ship and other:
		check(other.origin.origin.z> -289 and absf(other.origin.origin.y+14.3)<0.2,"Gegner vor dem Frachter")
	drive.splashes.sync(null,null,field)
	check(drive.splashes.active==1,"Gischt des Gegners")
	var harbour := drive.level.harbour
	var planes: Array[Plane] = [Plane(Vector3.FORWARD,0)]
	harbour.ripples(drive.level.paint,drive.splashes,Transform3D.IDENTITY,planes)
	check(harbour.active==0 and drive.splashes.active==1,"Kein Wellenring hinter der Kamera")
	planes[0] = Plane(Vector3.BACK,0)
	harbour.ripples(drive.level.paint,drive.splashes,Transform3D.IDENTITY,planes)
	check(harbour.active==1,"Wellenring nach Kamerawechsel")

func run() -> void:
	for eigen in [true,false]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant","eigen" if eigen else "classic")
		cfg.save("user://harbour-start.cfg")
		drive = Drive.new()
		drive.race.save_path = "user://harbour.cfg"
		root.add_child(drive)
		check(drive.splashes.strip!=null,"Importierte Gischt")
		for mirror in [false,true]:
			drive.race.config.set_value("night","6",mirror)
			if not drive.choose(6,mirror):
				check(false,"Tokio laden")
				continue
			drive.weather.enabled = false
			drive.spawn(8)
			for i in 10:
				await physics_frame
			var axis := -1.0 if mirror else 1.0
			inspect(axis,eigen)
			if eigen and drive.level.harbour:
				for speed in [7,20,40,55]:
					await plunge(axis,speed)
				rival(axis,false)
				rival(axis,true)
		if eigen:
			check(drive.choose(2) and not drive.splashes.harbour,"Insel wieder mit eigener Gischt")
		drive.queue_free()
		await process_frame
	# Let the audio mixer release the last engine and tyre voices, as in water.gd.
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(350)
	print("Tokio Hafen | Fehler ",failures)
	quit(1 if failures else 0)
