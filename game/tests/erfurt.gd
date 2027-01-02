extends "res://tests/course.gd"
## Drive the actual streamed map with the same inputs as the player.
const World = preload("../world/erfurt.gd")
var world: World

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	if code in [KEY_B,KEY_PAGEUP,KEY_PAGEDOWN,KEY_TAB]:
		world.chart._input(event)
	else:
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

func recovery() -> void:
	var car := world.car
	var drive := world.driving
	var target := drive.safe.origin
	check(target.x>1550,"Rückholpunkt auf der befahrenen Straße")
	# Place the same car in the Gera just south of the bridge.
	var water := Vector2(1534,816)
	car.reset_at(Vector3(water.x,world.city.sample(water)+car.height,water.y))
	for i in 64:
		await physics_frame
	check(drive.returning and drive.returning.water and not drive.returning.blast and not car.visible
			and (not drive.effects.splashes.surface or drive.effects.splashes.active==1),
			"Wasseraufprall mit Fontäne")
	if not drive.returning:
		return
	press(KEY_M)
	var elapsed := drive.returning.elapsed
	for i in 6:
		await process_frame
	check(drive.returning.elapsed==elapsed,"Karte hält auch die Rückholung an")
	press(KEY_M)
	for i in 400:
		await physics_frame
	print("Rückholung | ",target," → ",car.position," | Radkontakte ",car.contacts)
	check(not drive.returning and car.visible and car.contacts==4 and not car.freeze
			and car.position.distance_to(target)<1,"Wieder auf der Straße gelandet")

func run() -> void:
	change_scene_to_file("res://scenes/start.tscn")
	await scene_changed
	scene = current_scene
	key(KEY_0)
	await scene_changed
	world = current_scene
	var streets := ["Domplatz","Krämerbrücke","Bahnhofstraße","Juri-Gagarin-Ring",
			"Riethstraße","Flughafenstraße","Erfurter Allee","Friedensallee","Schloßplatz","Salinenstraße",
			"Leipziger Straße"]
	for index in streets.size():
		if index:
			press(KEY_L if index==10 else KEY_0+((index+1)%10))
		if not await wait_for_ground():
			return
		if index==0 and "--world-live" in OS.get_cmdline_user_args():
			check(not world.city.live.session.is_empty(),"Lokaler World-Import ist verbunden")
			print("World-Import | Kacheln ",world.city.live.window)
		var place: String = World.STARTS.keys()[index]
		var point: Vector2 = World.STARTS[place]
		var car := world.car
		check(world.start==index and world.street==streets[index],place+" gefunden")
		check(car.contacts==4 and not paused,place+" fahrbereit")
		var here := Vector2i((point/World.MapData.TILE).floor())
		var road := world.loaded[here].get_node_or_null("Straßen") as MeshInstance3D
		check(road!=null and road.mesh.get_surface_count()==1,place+" eigenständige Straßenfläche")
		check(world.surface==("Pflaster" if index in [0,1,9] else "Asphalt"),place+" Straßenbelag")
		check(absf(car.position.y-road_height(point)-car.height)<0.3,place+" Geländehöhe")
		check(world.loaded.size()<26 and world.city.has_cell(here),"Begrenzte Zahl aktiver Abschnitte")
		if not world.city.statewide:
			check(world.city.index.size()==8448,"Vollständiges Erfurt-Archiv")
		print(place," | ",world.surface," | Höhe ",car.position.y-car.height+World.MapData.DATUM,
			" m | ",world.loaded.size()," Abschnitte")
		if world.vehicle.fleet.physical:
			check(car.handling==world.vehicle.fleet.handling and car.systems.classic_turbo!=null,
					place+" Classic-Antrieb")
			check(car.flight is World.Driving.RoadProbe and car.rear_surface==(2 if index in [0,1,9] else 1),
					place+" Belag an der Hinterachse")
			check(world.driving.effects.trails.marks.is_empty(),place+" Spuren nach Reset gelöscht")
		if index in [2,9]:
			check(world.loaded[here].has_node("Gleise"),place+" Gleise geladen")
		if index==0:
			press(KEY_C)
			check(world.camera.pitch>0.5,"Hohe Kamera")
			press(KEY_C)
			check(world.camera.pitch<0.4,"Tiefe Kamera")
			press(KEY_M)
			check(paused and world.chart.overview,"Kartenpause")
			press(KEY_B)
			var route := world.chart._route
			check(world.chart._bus and route>=0,"Buslinien eingeblendet")
			press(KEY_TAB)
			check(world.chart._selected==0,"Erste Haltestelle auswählen")
			press(KEY_PAGEDOWN)
			check(world.chart._route!=route and world.chart._selected==-1,"Nächste Busfahrt")
			press(KEY_PAGEUP)
			press(KEY_B)
			check(world.chart._route==route and not world.chart._bus and paused,"Zurück zur Stadtkarte")
			press(KEY_M)
		if index==1:
			check(not world.loaded.has(Vector2i(3,4)),"Gebäude am Dom entladen")
		if index==4:
			var river := Vector2(222.75,-1687.6)
			var id := Vector2i((river/World.MapData.TILE).floor())
			var local := river-Vector2(id)*World.MapData.TILE
			var tile: Node3D = world.loaded[id]
			var bed := world.city.sample(river)
			check(road_height(river)>bed+1,"Brückendeck über der Gera")
			check(World.Ground.material_at(tile,local,bed)==World.Ground.WATER and
					World.Ground.material_at(tile,local)==1,"Wasser unten und Asphalt oben")
		var before := car.position
		pedals(1,0,0)
		if index==3 and car.handling:
			Input.action_press("boost")
		var contacts := 4
		var wet := false
		# The base car takes longer to clear the last track on cobblestones.
		for i in (580 if index in [1,4,9] else 420):
			await physics_frame
			contacts = mini(contacts,car.contacts)
			wet = wet or world.surface=="Wasser" or world.driving.returning!=null
			if index==1 and car.position.x>1590 and car.position.x<1603:
				check(world.camera.position.y<car.position.y+3.2,"Kamera unter der Ägidienkirche")
			if index>=4 and car.position.distance_to(before)>75:
				break
			if car.handling and i==88:
				check(car.handling.engine_load>0 and car.classic_speed()>20,place+" Gas und Motorlast")
				var trails := world.driving.effects.trails
				if index==0:
					check(car.skidding and not trails.marks.is_empty() and not trails.clouds.is_empty(),
							"Durchdrehende Reifen mit Rauch und Spuren")
				if index==3:
					check(car.systems.boosting and car.systems.energy>0 and car.systems.energy<100
							and not trails.stars.is_empty(),"Turboimpuls und Sterne")
					Input.action_release("boost")
		pedals(0,0,0)
		check(car.position.distance_to(before)>30 and contacts>=2,place+" anfahren")
		if index==9:
			check(car.position.x>2378 and not wet and contacts==4,"Über alle drei Bahngleise ohne Absatz")
		if index==10:
			var delta := Vector2(car.position.x-before.x,car.position.z-before.z)
			check(delta.length()>40 and absf(delta.dot(Vector2(0.611,0.791)))<1.6 and contacts==4,
					"Geradeausspur der Leipziger Straße ohne Lenkkorrektur")
		if index in [1,4]:
			check(not wet,place+" trockene Überfahrt")
		if index==4:
			check(before.x<205 and car.position.x>245,"Beide Ufer der Gera erreicht")
		if index==1:
			print("Durchfahrt | ",car.position," | km/h ",car.linear_velocity.length()*3.6)
			check(car.position.x>1606,"Krämerbrücke bis hinter die Ägidienkirche")
			if car.handling:
				check(car.systems.impacts>0 and world.driving.last_wall>0,"Hauswand hinter der Brücke")
				await recovery()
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
			if car.handling:
				check(car.systems.energy==100 and not car.systems.boosting,"Turbo nach Reset")
				pedals(0,1,0)
				for i in 80:
					await physics_frame
				pedals(0,0,0)
				check(car.selected_gear()==0 and car.classic_speed()<0,"Automatischer Rückwärtsgang")
			car.position.x = world.city.bounds.position.x+1.0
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

func road_height(point: Vector2) -> float:
	var id := Vector2i((point/World.MapData.TILE).floor())
	return World.Ground.road_height(world.loaded[id],point-Vector2(id)*World.MapData.TILE)
