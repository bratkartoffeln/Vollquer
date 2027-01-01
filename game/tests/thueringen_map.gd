extends "res://tests/course.gd"
## Region picker with and without the optional pack. No OSM download needed.
const Atlas = preload("../world/city_map.gd")
const World = preload("../world/erfurt.gd")
var picked := -1

func press(chart: Atlas, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	chart._input(event)

func click(chart: Atlas, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	for down in [true,false]:
		event.pressed = down
		chart._input(event)

func exercise(state: bool) -> void:
	var city := Atlas.MapData.new()
	var starts := World.STARTS.duplicate()
	city.statewide = state
	city.overview = Image.create_empty(210,170,false,Image.FORMAT_RGBA8)
	if state:
		city.bounds = Rect2(-90000,-80000,210000,170000)
		city.erfurt_overview = Image.create_empty(240,220,false,Image.FORMAT_RGBA8)
		for i in 21:
			starts["Ort %d" % (i+1)] = Vector2(-72000+(i%7)*28000,-56000+floorf(i/7.0)*64000)
	var chart := Atlas.new()
	root.add_child(chart)
	chart.setup(city,starts,false)
	chart.start_selected.connect(func(index): picked = index)
	chart.focus_start(0)
	chart.overview = true
	await process_frame
	await process_frame
	check(chart._view==city.bounds,"Gesamte Karte beim Öffnen")
	RenderingServer.force_draw()
	check(chart._labels.size()==(22 if state else 11),"Startpunkte auf der Karte")
	for id: int in chart._labels:
		click(chart,chart._labels[id])
		check(picked==id-1,"Klick auf Kartenpunkt "+str(id))
	var reached := {}
	for i in (3 if state else 1):
		for slot in Atlas.ROWS:
			var index := chart.start_at(slot)
			click(chart,Atlas.LIST.position+Vector2(45,(slot+0.5)*Atlas.ROW))
			check(index==picked and index>=0 and index<starts.size(),"Taste und Klick wählen denselben Ort")
			reached[index] = true
		press(chart,KEY_PAGEDOWN)
	check(reached.size()==starts.size(),"Alle Startorte erreichbar")
	if state:
		click(chart,chart._tab(0).get_center())
		check(chart._page==0 and chart._view.encloses(Atlas.CITY),"Erfurt-Reiter zoomt auf die Stadt")
		await process_frame
		await process_frame
		RenderingServer.force_draw()
		check(chart._labels.has(11),"Startort L auf dem Stadtausschnitt")
		press(chart,KEY_PAGEUP)
		check(chart._page==2 and chart.start_at(10)==31,"Letzter Start auf zweiter Landesseite")
		click(chart,chart._tab(1).get_center())
		check(chart._page==1 and chart.start_at(0)==0 and chart.start_at(1)==11,"Landesübersicht mit Domplatz")
		chart.focus_start(31)
		chart.overview = false
		check(chart.start_at(1)==1 and chart.start_at(10)==10,"Erfurter Tasten während der Fahrt")
		chart.overview = true
		check(chart.start_at(10)==31,"Karte öffnet am ausgewählten Startort")
	for i in 10:
		press(chart,KEY_PLUS)
	check(chart._view.size.x<=3300 and city.bounds.encloses(chart._view),"Detailzoom")
	chart._move(Vector2(-999999,-999999))
	check(chart._view.position==city.bounds.position,"Nordwestlicher Kartenrand")
	chart._move(Vector2(999999,999999))
	check(chart._view.end==city.bounds.end,"Südöstlicher Kartenrand")
	chart.queue_free()
	await process_frame

func run() -> void:
	await exercise(false)
	await exercise(true)
	print("KARTE | Fehler ",failures)
	quit(1 if failures else 0)
