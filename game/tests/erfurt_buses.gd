extends "res://tests/course.gd"
## Verify the exported route topology independently of the map UI.
const City = preload("../world/map_data.gd")
const BOUNDS := Rect2(City.ORIGIN*10,City.SIZE*10+Vector2.ONE)
var way_count := 0
var visits := 0
var complete := 0
var directions := {}

func inspect(route: Dictionary) -> void:
	var label := "Bus %s (%d)" % [route.ref,route.id]
	var count: int = route.lines.size()
	check(count>0 and route.ways.size()==count and route.ends.size()==count,label+" Linien")
	for i in count:
		var line: Array = route.lines[i]
		var ways: Array = route.ways[i]
		var ends: Array = route.ends[i]
		check(line.size()>=4 and line.size()%2==0 and ways.size()==ends.size(),label+" Koordinaten")
		var last := 0
		for j in ways.size():
			var end := int(ends[j])
			check(ways[j]!=0 and end>last and 2*end<line.size(),label+" Wegende")
			last = end
		check((last+1)*2==line.size(),label+" letzter Weg")
		way_count += ways.size()
		for j in range(0,line.size(),2):
			var p := Vector2(line[j],line[j+1])
			check(BOUNDS.has_point(p),label+" Kartenrand")
			if j:
				check(p!=Vector2(line[j-2],line[j-1]),label+" Nullsegment")
	check(route.stops.size()==route.stop_points.size(),label+" Haltestellen")
	var previous := -1
	var wrapped := false
	for i in route.stops.size():
		var stop: Array = route.stops[i]
		check(not stop[0].is_empty() and BOUNDS.has_point(Vector2(stop[2],stop[3])),label+" Halteort")
		var point: Variant = route.stop_points[i]
		if point==null:
			check(route.partial or not stop[4].begins_with("stop"),label+" Halteposition fehlt")
			continue
		var line: Array = route.lines[int(point[0])]
		var j := int(point[1])*2
		check(line[j]==stop[2] and line[j+1]==stop[3],label+" Halt auf der Linie")
		if not route.partial and j<=previous:
			# Ring routes can start the way sequence before the first stop.
			check(not wrapped and line.slice(0,2)==line.slice(-2),label+" Reihenfolge")
			wrapped = true
		previous = j
		visits += 1
	if not route.partial:
		check(count==1 and previous>=0,label+" vollständige Fahrt")
		complete += 1
		if route.ref=="9":
			directions[[route["from"],route.to]] = true

func run() -> void:
	var packed := FileAccess.get_file_as_bytes("res://world/erfurt.bus.gz")
	var data: Variant = JSON.parse_string(packed.decompress_dynamic(8388608,FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	if not data is Dictionary or data.get("format")!=1:
		printerr("Fehlende oder ungültige Busdaten")
		quit(1)
		return
	var ids := {}
	for route: Dictionary in data.routes:
		check(not ids.has(route.id),"Eindeutige Busrelation")
		ids[route.id] = true
		inspect(route)
	check(directions.has(["Daberstedt","Nordbahnhof"]) and directions.has(["Nordbahnhof","Daberstedt"]),
			"Beide Richtungen der Linie 9")
	check(ids.size()>100 and complete>20 and visits>500,"Busnetz im Stadtgebiet")
	print("BUSSE | Varianten ",ids.size()," | vollständig ",complete," | Wegstücke ",way_count,
			" | Haltepositionen im Verlauf ",visits," | Fehler ",failures)
	quit(1 if failures else 0)
