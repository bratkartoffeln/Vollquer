extends "res://tests/course.gd"
## Drive the actual streamed map with the same inputs as the player.
const World = preload("../world/erfurt.gd")
var world: World

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	world._unhandled_input(event)

func wait_for_ground() -> bool:
	var deadline := Time.get_ticks_msec()+15000
	while not world.car or world.car.freeze:
		if Time.get_ticks_msec()>deadline:
			check(false,"Zeitüberschreitung beim Laden der Stadt")
			quit(1)
			return false
		OS.delay_msec(4)
		await process_frame
	for i in 45:
		await physics_frame
	return true

func run() -> void:
	change_scene_to_file("res://scenes/start.tscn")
	await scene_changed
	scene = current_scene
	key(KEY_0)
	await scene_changed
	world = current_scene
	for index in 4:
		if index:
			press(KEY_1+index)
		if not await wait_for_ground():
			return
		var place: String = World.STARTS.keys()[index]
		var point: Vector2 = World.STARTS[place]
		var car := world.car
		check(world.start==index and world.street==place,place+" gefunden")
		check(car.contacts==4 and not paused,place+" fahrbereit")
		check(world.surface==("Pflaster" if index<2 else "Asphalt"),place+" Straßenbelag")
		check(absf(car.position.y-world.city.sample(point)-car.height)<0.3,place+" Geländehöhe")
		check(world.loaded.size()<26 and world.city.cells.size()==120,"Begrenzte Zahl aktiver Abschnitte")
		print(place," | ",world.surface," | Höhe ",car.position.y-car.height+World.MapData.DATUM,
			" m | ",world.loaded.size()," Abschnitte")
		if index==0:
			press(KEY_C)
			check(world.camera.pitch>0.5,"Hohe Kamera")
			press(KEY_C)
			check(world.camera.pitch<0.4,"Tiefe Kamera")
			press(KEY_M)
			check(paused and world.chart.overview,"Kartenpause")
			press(KEY_M)
		if index==1:
			check(not world.loaded.has(Vector2i(3,4)),"Gebäude am Dom entladen")
		var before := car.position
		pedals(1,0,0)
		var contacts := 4
		for i in (580 if index==1 else 420):
			await physics_frame
			contacts = mini(contacts,car.contacts)
		pedals(0,0,0)
		check(car.position.distance_to(before)>30 and contacts>=2,place+" anfahren")
		if index==1:
			print("Durchfahrt | ",car.position," | km/h ",car.linear_velocity.length()*3.6)
			check(car.position.x>1606,"Krämerbrücke bis hinter die Ägidienkirche")
		if index==3:
			check(before.z>1500 and car.position.z<1500 and contacts==4,"Kachelgrenze bei 1500 m")
			press(KEY_M)
			var stopped := car.position
			for i in 10:
				await process_frame
			check(car.position.distance_to(stopped)<0.01,"Fahrt auf der Stadtkarte unterbrochen")
			press(KEY_M)
			check(not paused and not world.chart.overview,"Weiterfahrt")
			press(KEY_R)
			if not await wait_for_ground():
				return
			check(car.position.distance_to(before)<1,"Rücksetzen zum gewählten Startort")
			car.position.x = 1.0
			for i in 4:
				await physics_frame
			check(car.position.distance_to(before)<1,"Kartenrand")
	press(KEY_ESCAPE)
	await scene_changed
	check(current_scene is Start and not paused,"Rückkehr ins Prüfgelände")
	current_scene.queue_free()
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("WORLD ERFURT | Fehler ",failures)
	quit(1 if failures else 0)
