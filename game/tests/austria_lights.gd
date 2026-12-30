extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
var original := PackedVector4Array()

func inspect_forest(game: Drive, enabled: bool) -> void:
	var forest := game.level.get_node_or_null("AlpineForest") as Node3D
	var paint := game.level.paint
	check((paint.get_shader_parameter("alpine")==true)==enabled,"Alpenmaterial nur in Eigen")
	check((paint.get_shader_parameter("facade_atlas")!=null)==enabled,"Neue Fassaden nur in Eigen")
	check(game.level.has_node("Terrain/AlpineTown")==enabled,"Räumliche Häuserdetails nur in Eigen")
	check((forest!=null)==enabled,"3D-Fichten nur in Eigen")
	if not enabled or not forest:
		return
	check((forest.basis.determinant()<0)==game.level.reflected,"Wald mit Strecke gespiegelt")
	var fixed := 0
	var tips := 0
	var phases := {}
	var snow := 0
	for stand: MeshInstance3D in forest.get_children():
		var data := stand.mesh.surface_get_arrays(0)
		var colours: PackedColorArray = data[Mesh.ARRAY_COLOR]
		var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
		var sprays: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		for i in colours.size():
			if colours[i].a==0.0:
				fixed += 1
				phases[tags[i].y] = true
			elif sprays[i].x>1.9:
				tips += 1
			elif sprays[i].y>0.6:
				snow += 1
	# Each stem has two stationary rings of seven vertices.
	check(fixed==52*14,"Alle 52 Stammfüße fest verankert")
	check(phases.size()>45 and tips>1000,"Unabhängige Windphasen und bewegliche Spitzen")
	check(snow>1000,"Schneeauflagen auf den Zweigen")

func inspect(lights: Drive.AustriaLights, mirror: bool) -> void:
	var lamps := lights.houses.lamps
	check(lights.lanterns.size()==25 and lights.get_child_count()==25,"Alle Laternen")
	check(lamps.size()-lights.lanterns.size()==146,"Fenster")
	check(lights.cabins.size()==2,"Beide Gondeln")
	var grid := lights.houses._grid()
	var stride := grid.get_width()/grid.get_height()
	for i in lamps.size():
		var lamp := lamps[i]
		var cell := Vector2i((Vector2(lamp.x,lamp.z)/16).floor())+Vector2i.ONE*(grid.get_height()/2)
		var base := Vector2i(cell.x*stride,cell.y)
		var found := false
		for j in int(grid.get_pixelv(base).r):
			var entry := grid.get_pixel(base.x+2*j+1,base.y)
			if Vector4(entry.r,entry.g,entry.b,entry.a).is_equal_approx(lamp):
				found = true
				break
		check(found,"Quelle im Lichtraster")
		if mirror and i<original.size():
			var a := original[i]
			check(Vector3(-a.x,a.y,a.z).distance_to(Vector3(lamp.x,lamp.y,lamp.z))<0.001,"Spiegelung")
	original = lamps
	var mask := lights.houses._mask(lights.paint.get_shader_parameter("atlas").get_image())
	var tile := Vector2i(0,4)*64
	check(mask.get_pixelv(tile+Vector2i(29,39)).r>0.75,"Glas")
	check(mask.get_pixelv(tile+Vector2i(32,39)).r==0,"Fensterkreuz")
	check(mask.get_pixel(645,460).r>0.7 and mask.get_pixel(645,490).r==0,"Nur Gondelglas")
	var slots: PackedInt32Array = lights.paint.get_shader_parameter("facade_slots")
	for id in lights.houses.windows:
		check(slots[id]>0,"Alle österreichischen Fenster im Fassadenatlas")
	check(slots[28]>0 and slots[122]==0 and slots[147]==0,"Uhr, Gondeln und Laternen getrennt")
	var glass := (lights.paint.get_shader_parameter("window_mask") as Texture2D).get_image()
	var scale := glass.get_width()>>10
	check(scale==2 and glass.has_mipmaps(),"Hochauflösende alpine Lichtmaske")
	check(glass.get_pixelv((tile+Vector2i(29,39))*scale).r>0.45,"Licht durch die neue Scheibe")
	check(glass.get_pixelv((tile+Vector2i(32,39))*scale).r<0.08,"Senkrechte Fenstersprosse")
	check(glass.get_pixelv((tile+Vector2i(29,45))*scale).r<0.08,"Waagerechte Fenstersprosse")
	check(glass.get_pixel(645*scale,460*scale).r>0.7 and glass.get_pixel(645*scale,490*scale).r==0,
			"Nur die obere Gondelhälfte leuchtet")
	check(glass.get_pixel(217*scale,590*scale).r>0.9,"Glas der Straßenlaternen")
	var view := Transform3D(Basis.from_scale(Vector3(1,2,1)),Vector3.UP*7)
	lights.project(view,false)
	for i in lights.lanterns.size():
		check(lights.get_child(i).position.is_equal_approx(view*lights.lanterns[i]),"Höhe der Laterne")
	var before: PackedVector4Array = lights.paint.get_shader_parameter("cabins")
	for cabin in lights.cabins:
		cabin.move(4.0,1.0/36)
		cabin.reset_physics_interpolation()
	lights.project(view,false)
	var after: PackedVector4Array = lights.paint.get_shader_parameter("cabins")
	for i in lights.cabins.size():
		check(before[i].distance_to(after[i])>1 and after[i].w==1,"Mitfahrende Lichtquelle")
	var planes: Array[Plane] = [Plane(Vector3.UP,-1000)]
	lights.project(view,false,planes)
	var off: PackedVector4Array = lights.paint.get_shader_parameter("cabins")
	check(off[0].w==0 and off[1].w==0 and not lights.get_child(0).visible,"Lichter außerhalb des Sichtfelds")
	planes[0] = Plane(Vector3.UP,after[0].y-10)
	lights.project(view,false,planes)
	var edge: PackedVector4Array = lights.paint.get_shader_parameter("cabins")
	check(edge[0].w==1,"Licht einer Gondel über dem Bildrand")
	lights.project(view,true)
	check(not lights.visible,"Übersicht ohne Lichtkränze")

func run() -> void:
	for mode in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://alps-start.cfg")
		var game := Drive.new()
		game.race.save_path = "user://alps.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		for night in [true,false]:
			game.race.config.set_value("night","4",night)
			for mirror in [false,true]:
				check(game.choose(4,mirror),"Österreich laden")
				inspect_forest(game,mode=="eigen")
				if mode=="eigen" and night:
					inspect(game.austria_lights,mirror)
				else:
					check(not game.austria_lights and game.level.paint.get_shader_parameter("houses")!=true,"Classic und Tag")
		game.queue_free()
		await process_frame
	print("Österreich bei Nacht | Fehler ",failures)
	quit(1 if failures else 0)
