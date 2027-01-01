extends "res://tests/erfurt.gd"
## Play through all additional start locations and a 20 km archive boundary.
## Requires the installed state pack. The picker-only test works without it.

func visit(index: int) -> bool:
	var place: String = world.starts.keys()[index]
	var point: Vector2 = world.starts[place]
	press(KEY_M)
	var page := 1 if index<21 else 2
	var slot := index-10 if page==1 else index-21
	for i in 3:
		if world.chart._page==page:
			break
		press(KEY_PAGEDOWN)
	check(world.chart.overview and world.chart.start_at(slot)==index,place+" in der Ortsliste")
	press(KEY_L if slot==10 else KEY_0+((slot+1)%10))
	if paused or world.start!=index:
		check(false,place+" per Kartentaste auswählen")
		return false
	if not await wait_for_ground():
		return false
	var car := world.car
	var id := Vector2i((point/World.MapData.TILE).floor())
	if not world.loaded.has(id):
		check(false,place+" nicht geladen")
		return false
	var before := car.position
	check(Vector2(before.x,before.z).distance_to(point)<1.5,place+" an der gewählten Position")
	check(car.contacts==4 and not car.freeze and not world.failed,place+" mit vier Radkontakten")
	check(world.surface in ["Asphalt","Pflaster","Platten"],place+" auf befestigter Fahrbahn")
	check(absf(before.y-road_height(point)-car.height)<0.4,place+" Geländehöhe")
	check(world.loaded.size()<26,place+" entlädt frühere Regionen")
	print(place," | ",world.street," | ",world.surface," | ",car.contacts," Radkontakte | ",
			snappedf(before.y-car.height+World.MapData.DATUM,0.01)," m")
	pedals(1,0,0)
	var dry := true
	var contacts := 4
	for i in 200:
		await physics_frame
		contacts = mini(contacts,car.contacts)
		dry = dry and world.surface!="Wasser" and world.driving.returning==null
		if car.position.distance_to(before)>6:
			break
	pedals(0,0,0)
	check(dry and contacts>=2 and car.position.distance_to(before)>2.5,place+" trocken anfahren")
	return true

func cross_regions() -> void:
	# K 45 east of Erfurt, OSM way 9750366. Travel along the same straight
	# segment while the tyres cross from tile x=39 to x=40.
	var point := Vector2(9991.0,-1549.665)
	world.starts["K 45 · Testgrenze"] = point
	world.directions.append(-1.53874)
	world._spawn(world.starts.size()-1)
	if not await wait_for_ground():
		return
	var car := world.car
	var before := car.position
	pedals(1,0,0)
	var dry := true
	var contacts := 4
	for i in 360:
		await physics_frame
		dry = dry and world.surface=="Asphalt" and world.driving.returning==null
		contacts = mini(contacts,car.contacts)
		if car.position.x>10010:
			break
	pedals(0,0,0)
	check(before.x<9995 and car.position.x>10005 and not world.failed,"Regionswechsel auf der K 45")
	check(dry and contacts==4,"Durchgehende K 45 mit vier Radkontakten")
	print("K 45 | ",before," → ",car.position," | mindestens ",contacts," Radkontakte")

func run() -> void:
	if not World.MapData.region_available():
		printerr("Dieser Fahrtest benötigt die aktive Thüringen-Karte. Ohne --world-erfurt-only und --world-live starten.")
		quit(1)
		return
	change_scene_to_file("res://scenes/start.tscn")
	await scene_changed
	scene = current_scene
	key(KEY_0)
	await scene_changed
	world = current_scene
	if not await wait_for_ground():
		return
	if not world.city.statewide or world.city.starts.size()!=21:
		check(false,"Thüringen mit 21 zusätzlichen Startorten laden")
	else:
		for i in range(World.STARTS.size(),world.starts.size()):
			if not await visit(i):
				quit(1)
				return
		await cross_regions()
	world.queue_free()
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("WORLD THÜRINGEN | Fehler ",failures)
	quit(1 if failures else 0)
