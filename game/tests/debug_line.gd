extends "res://tests/course.gd"
## Verify that the optional line tracks both the vehicle and active route.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
var drive: Drive

func run() -> void:
	drive = Drive.new()
	drive.race.save_path = "user://ideal-line.cfg"
	root.add_child(drive)
	drive.set_process(false)
	for track in Drive.Level.course_count():
		for mirror in [false,true]:
			if not drive.choose(track,mirror,3):
				check(false,"Strecke "+str(track))
				continue
			await physics_frame
			test_line()
	drive._release_course()
	drive.queue_free()
	await process_frame
	print("Debug-Ideallinie | Fehler ",failures)
	quit(1 if failures else 0)

func test_line() -> void:
	var route := drive.free_line
	var view := drive.camera.terrain
	drive._show_ideal_line(false,view)
	check(not drive.debug_line,"Ohne Debug kein Mesh anlegen")
	drive._show_ideal_line(true,view)
	var ribbon := drive.debug_line
	if not ribbon or not ribbon.mesh:
		check(false,"Linie fehlt "+str(drive.index))
		return
	check(ribbon.visible and ribbon.vehicle==0 and ribbon.transform==view,"Fahrzeug und Kamera")
	var main := ribbon.path
	var speeds := ribbon.speeds.duplicate()
	var first := ribbon.mesh
	check(main.size()==route.points.size()-1 and speeds.size()==main.size(),"Geschlossener Kurs")
	check(first.surface_get_array_index_len(0)>main.size()*3,"Fahrbahn sichtbar")
	for i in main.size():
		check(main[i].is_finite() and is_finite(speeds[i]) and speeds[i]>0,"Gültiges Kurvenprofil")
	drive._show_ideal_line(true,view)
	check(first==ribbon.mesh,"Keine Neuberechnung pro Bild")
	drive.car.handling.select_class(0)
	drive._show_ideal_line(true,view)
	check(ribbon.path==main and ribbon.speeds!=speeds,"Bremsprofil der gewählten Klasse")
	drive.spawn(8)
	drive._show_ideal_line(true,view)
	check(ribbon.vehicle==5 and ribbon.mesh!=first and ribbon.path!=main and ribbon.speeds!=speeds,"Schulbuslinie")
	for road in route.roads:
		if road.bit==0:
			continue
		drive.car.flight.steering_slot = -(road.first+3)
		drive._show_ideal_line(true,view)
		var total := main.size()-(road.exit-road.first)+road.points.size()-1
		check(ribbon.branch==road.bit and ribbon.path.size()==total,"Aktiver Abzweig "+str(road.bit))
		check(road.first+2<total and ribbon.path[road.first+2].distance_to(road.points[2])<10,"Linie auf Nebenarm")
		drive.car.flight.steering_slot = road.exit+1
		drive._show_ideal_line(true,view)
		check(ribbon.branch==0 and ribbon.path.size()==main.size(),"Rückkehr zur Hauptstrecke")
	check(route.player_mask==0,"Fahrzeugnavigation unverändert")
	if drive.index==Drive.Level.GERMANY:
		var lanes: Array[Vector3] = []
		for i in drive.fleet.names.size():
			drive.spawn(3+i)
			drive._show_ideal_line(true,view)
			check(ribbon.vehicle==i and ribbon.branch==0,"Wagenauswahl "+str(i))
			for other in lanes:
				check(other.distance_to(ribbon.path[12])>.1,"Eigene Autobahnlinie "+str(i))
			lanes.append(ribbon.path[12])
			# One strip from the start to the first lip, then one
			# from each landing to the next lip or the finish line.
			var pairs: int = ribbon.mesh.surface_get_array_len(0)/2
			var links: int = ribbon.mesh.surface_get_array_index_len(0)/6
			check(pairs-links==route.main.ramps.size()+1,"Unterbrechungen nur an Sprüngen "+str(i))
		var before := ribbon.mesh
		Drive.Germany.update_bridge(drive.level,5)
		drive._show_ideal_line(true,view)
		check(ribbon.paint.get_shader_parameter("deck_slope")>0.0 and ribbon.mesh==before,"Neigung der Zugbrücke")
		Drive.Germany.update_bridge(drive.level,0)
		drive.spawn(8)
		var field := Field.new()
		field.setup(drive.level,drive.fleet,5,false,2)
		drive.race.field = field
		drive.race.focus = 1
		field.effects[1].mask = route.roads[1].bit
		drive._show_ideal_line(true,view)
		check(ribbon.vehicle==field.models[1] and ribbon.branch==1,"Beobachteter Gegner")
		drive.race.focus = 0
		drive.race.field = null
		for i in range(1,field.cars.size()):
			field.cars[i].free()
	drive._show_ideal_line(false,view)
	check(not ribbon.visible,"Ausblendung")
	print("Ideallinie ",drive.index," | Spiegel ",drive.level.reflected," | Punkte ",main.size()," | Abzweige ",route.roads.size()-1)
