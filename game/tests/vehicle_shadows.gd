extends "res://tests/course.gd"
## Run with a display to also check the actual alpha masks.
const Drive = preload("../tracks/drive.gd")
const Race = preload("../tracks/competition.gd")
const Shadows = preload("../tracks/vehicle_shadows.gd")

func open_track(mode: String) -> Drive:
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant",mode)
	cfg.save("user://vehicle-shadows-start.cfg")
	var game := Drive.new()
	game.race.save_path = "user://vehicle-shadows.cfg"
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	game.race.config.set_value("night","0",false)
	check(game.choose(0),"Kanada bei Tag")
	return game

func masks(view: Shadows, count: int) -> void:
	if DisplayServer.get_name()=="headless":
		return
	await RenderingServer.frame_post_draw
	var atlas := view.get_texture().get_image()
	for i in 12:
		var cell := Rect2i(Vector2i(i%3,floori(i/3.0))*Shadows.PIXELS,Vector2i.ONE*Shadows.PIXELS)
		var rect := atlas.get_region(cell).get_used_rect()
		if i%6>=count:
			check(not rect.has_area(),"Freies Schattenfeld %d" % i)
			continue
		check(rect.size.x>20 and rect.size.y>20,"Sichtbare Silhouette %d" % i)
		if not rect.has_area():
			continue
		check(Rect2i(Vector2i.ZERO,cell.size).grow(-10).encloses(rect),"Abstand zum Nachbarfeld %d" % i)
		# A solid bounding rectangle would fill all four corners.
		var filled := 0
		for x: int in [rect.position.x,rect.end.x-1]:
			for y: int in [rect.position.y,rect.end.y-1]:
				if atlas.get_pixel(cell.position.x+x,cell.position.y+y).a>0.5:
					filled += 1
		check(filled<4,"Kontur im Schattenfeld %d" % i)

func island_sun(game: Drive) -> void:
	game.race.config.set_value("night","2",false)
	check(game.choose(2),"Snake Island bei Tag")
	var sun := game.level.get_node_or_null("IslandSun") as SubViewport
	if DisplayServer.get_name()=="headless":
		check(not sun,"Keine Schattenkarte ohne Grafikausgabe")
		return
	check(sun!=null,"Sonnenprojektion der Insel")
	if not sun:
		return
	var paint := game.level.paint
	var projection: Vector3 = paint.get_shader_parameter("sun_projection")
	check(paint.get_shader_parameter("sun_map")==sun.get_texture(),"Schattenkarte im Inselmaterial")
	check(projection.z*sun.size.x>=5.0,"Mindestens fünf Schattenpunkte pro Meter")
	check(sun.render_target_update_mode==SubViewport.UPDATE_ONCE,"Statische Schatten nur einmal berechnen")
	await RenderingServer.frame_post_draw
	# Across the truss bridge, the upper steelwork should leave gaps for sunlight.
	var atlas := sun.get_texture().get_image()
	var road := game.level.route[38]
	road.y = game.level.surface_grid.contact(road,false,true).y
	var shadow := 0
	for i in 100:
		var point := Vector2(road.x,road.z+0.2*i)+Vector2(projection.x,projection.y)*road.y
		var uv := point*projection.z+Vector2.ONE*0.5
		var depth := atlas.get_pixelv(Vector2i(uv*Vector2(atlas.get_size())))
		if depth.r*255.0+depth.g>road.y*3.0+144.0+1.35:
			shadow += 1
	check(shadow>0 and shadow<100,"Licht und Schatten unter den Brückenstreben")

func run() -> void:
	var edge: Array[Plane] = [Plane(Vector3.LEFT,0)]
	check(not Shadows.reaches_view(edge,Vector3(-10,0,0),0),"Schatten außerhalb des Bildes")
	check(Shadows.reaches_view(edge,Vector3(-10,0,0),6),"Sprungschatten am Bildrand")
	var game := open_track("classic")
	game._ground_effects(game.car.transform,1)
	check(not game.day_shadows and game.shadow_bounds[0].w==0,"Classic behält seine Schatten")
	game.queue_free()
	await process_frame
	game = open_track("eigen")
	var view := game.day_shadows
	check(view and game.level.paint.get_shader_parameter("vehicle_masks")==view.get_texture(),"Schatten im Straßenmaterial")
	for id in 11:
		game.spawn(id+3)
		game.car.freeze = true
		game.car.wheels[0].rotate_y(0.42)
		game._model_pose(Transform3D.IDENTITY)
		game.car.reset_physics_interpolation()
		await process_frame
		game._ground_effects(game.car.transform,1)
		var active := view.parts.filter(func(part): return part.visible)
		check(active.size()==(30 if id==8 else 10),"Karosserie, Räder und Auspuffrohre %d" % id)
		check(active[0].mesh==game.car.shell.mesh,"Aktuelle Karosserie %d" % id)
		check(active[0].basis.is_equal_approx(Shadows.CAST*active[1].basis),"Lichtrichtung %d" % id)
		if id!=8:
			check(active[3].basis.is_equal_approx(game.car.rims[0].global_basis),"Eingeschlagenes Rad %d" % id)
		await masks(view,1)
	game.car.squash()
	game._model_pose(Transform3D.IDENTITY)
	game.car.reset_physics_interpolation()
	await process_frame
	game._ground_effects(game.car.transform,1)
	check(view.parts[1].basis.get_scale().y<0.5,"Platte Karosserie")
	await masks(view,1)
	game.car.systems.flattened_until = 0
	game._model_pose(Transform3D.IDENTITY)
	game.car.position.y += 1.5
	game.car.rotate_object_local(Vector3.RIGHT,1.1)
	game.car.reset_physics_interpolation()
	await process_frame
	game._ground_effects(game.car.transform,1)
	check(game.shadow_bounds[0].w-game.shadow_bounds[0].z>1.0 and
			view.parts[1].basis.is_equal_approx(game.car.shell.global_basis),"Sprunghöhe und Salto")
	await masks(view,1)
	game.car.hide()
	game._ground_effects(game.car.transform,1)
	check(game.level.paint.get_shader_parameter("shadow_count")==0 and
			view.parts.all(func(part): return not part.visible),"Kein zurückgebliebener Schatten")
	game.race.track = 0
	game.race.mode = Race.SINGLE
	game.race.slot = 0
	game.race.start()
	await process_frame
	game._ground_effects(game.car.transform,1)
	check(game.level.paint.get_shader_parameter("shadow_count")==6,"Sechs Wagen im Startfeld")
	await masks(game.day_shadows,6)
	var original := game.camera.transform
	game.race.state = Race.RUNNING
	game.camera.transform = Transform3D(Basis.IDENTITY,game.car.position+Vector3.FORWARD*100)
	game._ground_effects(game.car.transform,1)
	check(game.level.paint.get_shader_parameter("shadow_count")==1,"Keine Schatten hinter der Kamera")
	await masks(game.day_shadows,1)
	game.camera.transform = original
	game.race.state = Race.GRID
	game.race.field.cars[1].hide()
	game.car.hide()
	game._ground_effects(game.car.transform,1)
	await masks(game.day_shadows,4)
	game.race.config.set_value("night","0",true)
	check(game.choose(0,true) and not game.day_shadows,"Keine Tageslichtprojektion bei Nacht")
	await island_sun(game)
	game.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
	print("Fahrzeugschatten | Fehler ",failures)
	quit(0 if failures==0 else 1)
