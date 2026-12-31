extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Mud = preload("../tracks/mud_coat.gd")
const Trails = preload("../tracks/trails.gd")
const DT := 1.0/36
const PUDDLES := [
	Vector3(-135.20,-5.04,-3.09),Vector3(-100.46,-4.79,8.36),Vector3(-79.87,-4.66,14.86),
	Vector3(-2.42,-4.82,33.76),Vector3(173.04,-3.84,-28.81)]
const CLAY := Vector3(-265.17,-6.258,36.63)
const FALLS := Vector3(119.22,-23.625,179.07)
var game: Drive
var shell: MeshInstance3D
var layer: Mud.Layer

func sample(point: Vector3) -> void:
	if game.level.reflected:
		point.x *= -1
	game.car.position = point+Vector3.UP*game.car.height
	game._advance_course(DT,false)

func cross_patch(at: Vector3) -> void:
	for i in range(-4,5):
		sample(at+Vector3.RIGHT*(0.25*i))

func select_model(id: int) -> void:
	game.spawn(id+3)
	game.car.basis = Basis.IDENTITY
	shell = game.car.shell
	layer = game.mud_coat.layer_for(shell)
	check(layer.amount==Vector2.ZERO,"Neuer Wagen sauber")
	check(layer.sides.size()==(6 if id==8 else 4),"Radkontakte "+str(id))

# Drive across real surface boundaries without braking. A rival with
# tandem tyres takes the same route at twice the speed.
func test_imprints(start: Vector3, yaw: float, material: int) -> void:
	select_model(7)
	var rival := Field.vehicle(game.fleet,8)
	game.add_child(rival)
	if game.level.reflected:
		start.x = -start.x
		yaw = -yaw
	var grid := game.level.surface_grid
	for body: Node3D in [game.car,rival]:
		var paint := shell if body==game.car else body.get_child(0) as MeshInstance3D
		var tyres := game.mud_coat.layer_for(paint).tyres
		check(tyres.size()==(4 if body==game.car else 6),"Alle Profile")
		body.basis = Basis(Vector3.UP,yaw)
		var point := start+body.basis.z*5.0
		var step := 0.5 if body==game.car else 1.0
		game.trails.clear()
		for i in int(38/step):
			var road := grid.contact(point,game.level.reflected,true)
			if road.x<0 or absf(road.y-point.y)>1.2:
				break
			point.y = road.y
			game._coat(paint,point,true,false,DT)
			point -= body.basis.z*step
		var furthest := 0.0
		for mark: Trails.Imprint in game.trails.marks:
			check(mark.kind==material and mark.start<mark.end and mark.end<=Trails.Imprint.LENGTH[material],
					"Belag und Lauflänge")
			furthest = maxf(furthest,mark.end)
		check(furthest>=8.0,"Auslaufende Spur auf "+str(game.index)+" bis "+str(furthest))
		game.trails.advance_tracks(Trails.LIFE+0.1)
		check(game.trails.marks.is_empty() and game.trails.patches.is_empty(),"Reifenabdrücke freigegeben")
	rival.free()

func interruptions() -> void:
	select_model(7)
	var at := PUDDLES[1]
	if game.level.reflected:
		at.x *= -1
	var coat := game.mud_coat
	var dry := at+Vector3.RIGHT*(8 if game.level.reflected else -8)
	coat.advance(shell,at,true,DT)
	coat.advance(shell,at+Vector3.RIGHT*0.1,true,DT)
	var tyre := layer.tyres[0]
	check(tyre.kind==Trails.Residue.MUD,"Matsch am Vorderreifen")
	coat.advance(shell,at+Vector3.RIGHT*0.1,true,DT)
	check(tyre.kind==Trails.Residue.MUD and game.trails.marks.is_empty(),"Stillstand verbraucht keinen Matsch")
	coat.advance(shell,dry,true,DT)
	check(tyre.kind==Trails.Residue.CLEAN and game.trails.marks.is_empty(),"Keine Verbindung nach Versetzen")
	coat.advance(shell,at,true,DT)
	coat.advance(shell,at+Vector3.RIGHT*0.1,true,DT)
	coat.advance(shell,at,false,DT)
	check(tyre.kind==Trails.Residue.CLEAN,"Kein Abdruck in der Luft")
	game.trails.show_marks = false
	for i in 12:
		coat.advance(shell,at.lerp(dry,i/12.0),true,DT)
	check(game.trails.marks.is_empty() and tyre.kind==Trails.Residue.CLEAN,"Reifenspuren abgeschaltet")
	game.trails.show_marks = true

func canada() -> void:
	for point in PUDDLES:
		select_model(7)
		cross_patch(point)
		check(layer.amount.x>0.02 and layer.amount.y>0.02,"Pfütze trägt Matsch auf "+str(point))
	var dirty := layer.amount
	cross_patch(Vector3(167.445,-3.85,-39.825))
	check(layer.amount==dirty,"Trockener Nebenweg außerhalb des Regengebiets")
	cross_patch(Vector3(-107.1,-4.487,173.16))
	check(layer.amount.x>0 and layer.amount.x<dirty.x,"Regen wäscht langsam")
	var damp := layer.amount
	cross_patch(Vector3(-65.925,-5.20,191.49))
	check(layer.amount.x<damp.x-0.05,"Fluss wäscht schneller")

func gold_rush() -> void:
	var asphalt := Vector3(42,1.92,129)
	var track := Vector3(87.2775,1.3125,26.73)
	cross_patch(asphalt)
	check(layer.amount==Vector2.ZERO,"Gold Rush bleibt auf Asphalt sauber")
	# All three unpaved road codes, including the two crossing decks.
	for point in [track,Vector3(-147.3975,22.365,-45.54),Vector3(-129.3525,9.912,-85.68)]:
		var before := layer.amount
		cross_patch(point)
		check(layer.amount.x>before.x and layer.amount.y>before.y,"Staub auf Gold Rush "+str(point))
	for wheel in layer.wheels:
		check(wheel.get_instance_shader_parameter("mud_cover").x>0,"Gold Rush Reifenstaub")
	var dirty := layer.amount
	cross_patch(asphalt)
	game.jump = 0
	cross_patch(track)
	game.jump = -1
	check(layer.amount==dirty,"Asphalt und Sprünge verändern den Staub nicht")
	game.weather.precipitation.course = 0
	game.weather.precipitation.continuous = true
	cross_patch(track)
	check(layer.amount==Vector2.ZERO,"Regen wäscht auch während der Fahrt über staubige Wege")

func brazil() -> void:
	for id in 11:
		select_model(id)
		cross_patch(CLAY)
		check(layer.amount.x>0.01 and layer.amount.y>0.01,"Schlamm am Wagen "+str(id))
		for wheel in layer.wheels:
			check(wheel.get_instance_shader_parameter("mud_cover").x>0,"Schlamm am Rad "+str(id))
	var before := layer.amount
	game.car.systems.boosting = true
	cross_patch(Vector3(-23.625,-29.484,243.48))
	cross_patch(CLAY+Vector3.UP*4)
	game.jump = 0
	cross_patch(CLAY)
	game.jump = -1
	check(layer.amount==before,"Kein Auftrag in der Luft, keine Reinigung durch Nitro")
	cross_patch(Vector3(99.915,-4.697,-168.495))
	check(layer.amount.x>before.x,"Schlamm auf der unteren Fahrbahn")
	var copy := Field.vehicle(game.fleet,10)
	game.add_child(copy)
	game.mirror_coats(shell,copy.get_child(0))
	var other := game.mud_coat.layer_for(copy.get_child(0))
	check(other.amount==layer.amount and other!=layer,"Zweite Ansicht übernimmt Belag")
	cross_patch(FALLS)
	check(layer.amount==Vector2.ZERO and other.amount.x>0,"Wasserfall reinigt nur den eigenen Wagen")
	copy.free()
	# Drive along the edge of the waterfall with only the left tyres in water.
	select_model(8)
	game.car.basis = Basis(Vector3.UP,PI/2)
	layer.apply(shell,Vector2.ONE*0.25)
	for step in 4:
		sample(Vector3(117.0-0.1*step,-23.39,174.58))
	check(layer.amount.x<0.24 and layer.amount.y==0.25,"Einseitige Wäsche am Wasserfall")

func picture(cover: Vector2) -> PackedByteArray:
	layer.apply(shell,cover)
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_data()

func compare() -> void:
	select_model(7)
	game.hud.hide()
	game.level.hide()
	game.trails.hide()
	game.car.freeze = true
	game.car.reset_physics_interpolation()
	var target := shell.global_position
	game.camera.position = target+Vector3(4,4,-5)
	game.camera.look_at(target)
	game.camera.reset_physics_interpolation()
	var clean := await picture(Vector2.ZERO)
	var left := await picture(Vector2(1,0))
	var full := await picture(Vector2.ONE)
	check(clean!=left and left!=full and clean!=full,"Beide Seiten sichtbar")
	check(await picture(Vector2.ZERO)==clean,"Ursprünglicher Lack nach Reinigung")
	game.level.show()

func run() -> void:
	for mode in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://mud-test-start.cfg")
		game = Drive.new()
		game.race.save_path = "user://mud-test.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		for index in 7:
			for mirror in [false,true]:
				game.race.config.set_value("night",str(index),mirror)
				check(game.choose(index,mirror),"Strecke "+str(index))
				if mode=="classic":
					check(game.mud_coat==null and not game.car.shell.has_meta(&"mud_coat"),"Classic")
					continue
				select_model(7)
				check(game.mud_coat.sample_treads==(index in [0,1,2,3]),"Reifenkontakte für Beläge "+str(index))
				match index:
					0:
						canada()
						interruptions()
						test_imprints(PUDDLES[1],PI/3,Trails.Residue.MUD)
					1:
						gold_rush()
						if DisplayServer.get_name()!="headless":
							await compare()
					2:
						layer.apply(shell,Vector2.ONE)
						cross_patch(Vector3(-199.845,-39.417,182.52))
						check(layer.amount.x<0.9,"Karibikfurt")
					3:
						brazil()
						if DisplayServer.get_name()!="headless":
							await compare()
						test_imprints(Vector3(116.91,-23.142,160.8075),PI,Trails.Residue.CLAY)
					4: test_imprints(Vector3(-212,-8,287),0,Trails.Residue.SNOW)
					5: test_imprints(Vector3(-82,2,-231),7*PI/6,Trails.Residue.SNOW)
				var weather := game.weather.precipitation
				layer.apply(shell,Vector2.ONE*0.4)
				weather.course = 0
				weather.continuous = true
				var point := game.level.points[0]
				for tick in 220:
					sample(point)
				check(layer.amount==Vector2.ZERO,"Dauerregen auf "+str(index))
		game.queue_free()
		await process_frame
	if DisplayServer.get_name()!="headless":
		await create_timer(0.5).timeout
	print("Fahrzeugschlamm | Fehler ",failures)
	quit(1 if failures else 0)
