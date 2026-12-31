extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Winter = preload("../tracks/alpine_snow.gd")
const Field = preload("../tracks/field.gd")
const STEP := 1.0/36

class Calendar extends Drive:
	var december := true
	func _december() -> bool:
		return december

func pass_through(snow: Winter, at: Vector3, field: Field = null) -> void:
	for offset: float in [3.7,-3.7]:
		snow.advance(STEP,PackedVector3Array([at+Vector3.BACK*offset]),field)

func props(game: Calendar) -> void:
	var snow := game.alpine_snow
	check(snow.banks.size()==Winter.BANKS.size() and snow.banks.size()==24,"Alle Verwehungen auf der Fahrbahn")
	var field := Field.new()
	var man := snow.man
	var at := man.position+Vector3.UP*0.48
	check(man.get_child_count()==4 and at.distance_to(game.level.route[158])<1,"Schneemann im Ort")
	pass_through(snow,at+Vector3.UP*4,field)
	pass_through(snow,at+Vector3.RIGHT*4,field)
	check(man.age<0,"Sprung und Vorbeifahrt ohne Zusammenstoß")
	pass_through(snow,at,field)
	check(man.age==0 and snow.spray.size()==2,"Auch schnelle Durchfahrt trifft den Schneemann")
	var hat := man.get_node("Hat") as MeshInstance3D
	var rest := hat.position
	snow.advance(0.25,[],field)
	check(hat.position.distance_to(rest)>1,"Hut fliegt weg")
	snow.advance(1.0,[],field)
	check(not man.visible,"Schneemann bleibt weg")
	field.completed += 1
	snow.advance(STEP,[],field)
	check(man.visible and man.age<0 and hat.position==rest,"Nächste Runde")
	pass_through(snow,at)
	snow.advance(1.3,[],null)
	snow.advance(STEP,PackedVector3Array([snow.finish+snow.forward]),null)
	check(not man.visible,"Ortswechsel allein genügt nicht")
	for sign_z: float in [-1,1]:
		snow.advance(STEP,PackedVector3Array([snow.finish+snow.forward*sign_z]),null)
	check(man.visible and man.age<0,"Freie Fahrt über die Ziellinie")
	snow.project(game.snow_coat.plume,Transform3D.IDENTITY,false)
	for bank in snow.banks:
		var height := 0.0
		for uv in bank.model.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
			height = maxf(height,uv.y)
		check(height>0.45 and bank.width>=4.8,"Große Schneewehe am Abschnitt "+str(bank.marker))
		var point := bank.model.position+Vector3.UP*0.48
		pass_through(snow,point+Vector3.UP*4)
		check(bank.time==0,"Kein Pulverschnee in der Luft")
		pass_through(snow,point)
		check(bank.time>0 and snow.spray.size()==1,"Beim Durchfahren aufgewirbelt")
		snow.project(game.snow_coat.plume,Transform3D.IDENTITY,true)
		snow.advance(Winter.REFILL,[],null)
		check(bank.time==0,"Wieder verweht")
	check(game.snow_coat.plume.active.size()==game.snow_coat.plume.LIMIT,"Begrenzte Partikelzahl")

func scenery(game: Calendar) -> void:
	var level := game.level
	var tunnels := level.get_node("Terrain/AlpineTunnels")
	check(tunnels.has_node("Vault43") and tunnels.has_node("Vault141"),"Beide Tunnel")
	var edges := level.get_node("Terrain/AlpineEdges") as MeshInstance3D
	check(edges.mesh.surface_get_array_index_len(0)==69,"Leitplanken, Felsnaht und Bergkante geschlossen")
	check(level.get_node("Terrain/AlpineTowers").get_child_count()==4,"Vier Seilbahnstützen")
	var guns := level.get_node("Terrain/AlpineCannons")
	check(guns.get_child_count()==3 and guns.rotors.size()==3,"Alle drei Schneekanonen")
	var old_time := level.clock
	var aim: Basis = guns.rotors[0].basis
	level.clock += 0.1
	guns._process(0.1)
	check(not aim.is_equal_approx(guns.rotors[0].basis),"Lüfter rotiert")
	level.clock = old_time
	guns._process(0.0)
	check(aim.is_equal_approx(guns.rotors[0].basis),"Lüfter folgt der Streckenzeit")
	check(game.avalanche.tracks.size()==19,"Alle Stränge der Lawine")
	for item in game.avalanche.tracks:
		check(not item.get_child(0).visible,"Alte Lawinenform ausgeblendet")
	var clumps := game.avalanche.clumps
	check(clumps.size()==57,"Alle Schneebrocken beim Laden bereit")
	for piece in clumps:
		check(piece.mesh==clumps[0].mesh and piece.material_override==level.paint,
				"Gemeinsame Geometrie und vorhandenes Streckenmaterial für die Lawine")
	var visible := func(piece: MeshInstance3D): return piece.visible
	var camera := game.camera
	camera.position = level.route[131]+Vector3(0,65,6)
	camera.look_at(level.route[131])
	game.avalanche.project(camera,Transform3D.IDENTITY,60*STEP,false,true)
	var dense := false
	for puff in game.avalanche.entries:
		if puff.tint.a>8.0:
			dense = true
	check(clumps.filter(visible).size()==57 and dense,
			"Lawinenfront mit losen Brocken und Pulverschnee")
	game.avalanche.project(camera,Transform3D.IDENTITY,60*STEP,false,false)
	check(clumps.filter(visible).size()==19,"Ohne Rauch bleiben nur die großen Schneebrocken")
	camera.look_at(camera.position+Vector3(0,65,6))
	game.avalanche.project(camera,Transform3D.IDENTITY,60*STEP,false,true)
	check(not clumps.any(visible) and game.avalanche.entries.is_empty(),
			"Keine Brocken oder Schneewolken hinter der Kamera")
	camera.look_at(level.route[131])
	game.avalanche.project(camera,Transform3D.IDENTITY,60*STEP,false,true)
	check(clumps.all(visible),"Alle Brocken beim erneuten Blick auf die Lawine sichtbar")
	game.avalanche.project(camera,Transform3D.IDENTITY,155*STEP,false,true)
	check(not clumps.any(visible),"Im Auslauf verschwunden")
	var town := level.get_node("Terrain/AlpineTown")
	check(town.eaves.size()>60 and town.sills.size()>100,"Dachkanten und Fenster")
	var flakes := game.weather.precipitation
	check(flakes.december==game.december,"Schnee auch im Dorf nur im Dezember")
	check(level.has_node("AlpineChristmas")==game.december,"Weihnachtsschmuck im Dezember")
	flakes.advance(144,157)
	check(flakes.amount==(50 if game.december else 0),"Schneefall im Ort")
	flakes.advance(288,35)
	check(flakes.amount==50,"Schneefall im Gebirge")
	if game.december:
		check(flakes.showers.multimesh.instance_count>4096,"Dichtere Schauer")
		var lights := level.get_node("AlpineChristmas")
		if DisplayServer.get_name()!="headless":
			check(preload("../tracks/effect_warmup.gd").compiled.has(lights.glow.shader),
					"Dorfbeleuchtung vor der ersten Anfahrt vorbereitet")
		var trees := {}
		var house := 0
		var pane_vertices := 0
		for batch in lights.get_children():
			if batch.material_override!=lights.glow:
				continue
			var tags: PackedVector2Array = batch.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
			for uv in tags:
				if uv.y<0:
					trees[uv.y] = true
				else:
					house += 1
					if uv.x==0 and uv.y>0:
						pane_vertices += 1
		check(pane_vertices>0 and pane_vertices<town.sills.size()*4,"Ein Teil der Fenster hat Schwibbögen")
		check(trees.size()>5 and trees.size()<52 and house>1000,"Dorfbeleuchtung und Tannen")

func single_race(game: Calendar) -> void:
	var race := game.race
	race.track = 4
	race.mode = race.SINGLE
	race.laps = 3
	race.start()
	check(race.field.cars.size()==6,"Einzelrennen mit fünf Gegnern")
	race.state = race.RUNNING
	var man := game.alpine_snow.man
	var car := game.car
	var rival := race.field.cars[1]
	for offset: float in [4.0,0.5]:
		rival.position = man.position+Vector3.BACK*offset
		game._advance_course(STEP,false)
	check(man.age>=0,"Gegner lösen denselben Treffer aus")
	race.time = 60.0
	race.complete_lap()
	game._advance_course(STEP,false)
	check(man.age<0 and man.visible,"Rundenzähler stellt den Schneemann wieder auf")
	for offset: float in [4.0,0.5]:
		car.position = man.position+Vector3.BACK*offset+Vector3.UP*car.height
		game._advance_course(STEP,false)
	check(man.age>=0 and car.visible and not car.systems.wrecked,"Treffer lässt das Auto intakt")

func run() -> void:
	for mode in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://winter-start.cfg")
		var game := Calendar.new()
		game.race.save_path = "user://winter.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		if mode=="eigen":
			for month in [true,false]:
				game.december = month
				for mirror in [false,true]:
					game.race.config.set_value("night","4",mirror)
					check(game.choose(4,mirror),"Yodel Peaks")
					scenery(game)
					props(game)
			game.december = true
			single_race(game)
		check(game.choose(4 if mode=="classic" else 0),"Vergleich laden")
		for node in ["AlpineCannons","AlpineTowers","AlpineEdges","AlpineTunnels"]:
			check(not game.level.has_node("Terrain/"+node),"Eigenmodelle nur auf Yodel Peaks")
		check(not game.alpine_snow and not game.avalanche and not game.level.has_node("AlpineChristmas"),
				"Keine Winterzusätze in Classic und auf anderen Strecken")
		game.queue_free()
		await process_frame
	# Let the last scene's sound and rendering resources drain before exit.
	await create_timer(.35).timeout
	print("Yodel Peaks | Winter | Fehler ",failures)
	quit(1 if failures else 0)
