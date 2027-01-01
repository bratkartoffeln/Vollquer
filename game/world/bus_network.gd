extends RefCounted
## Each relation describes one ordered itinerary. Keep gaps, signed way
## references and boarding restrictions intact for a future line service.
const FILE := "res://world/erfurt.bus.gz"
var routes: Array[Dictionary] = []
var construction := PackedInt64Array()

func load_data(date: String, path := FILE) -> bool:
	var archive := FileAccess.get_file_as_bytes(path)
	if archive.is_empty():
		return false
	var raw := archive.decompress_dynamic(67108864,FileAccess.COMPRESSION_GZIP)
	var data: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if not data is Dictionary or data.get("format")!=1 or data.get("date")!=date:
		return false
	construction = PackedInt64Array(data.construction)
	routes.clear()
	for source: Dictionary in data.routes:
		var paths: Array[PackedVector2Array] = []
		for line: Array in source.lines:
			var points := PackedVector2Array()
			for i in range(0,line.size(),2):
				points.append(Vector2(line[i],line[i+1])*0.1)
			paths.append(points)
		var stops: Array[Dictionary] = []
		for item: Array in source.stops:
			var stop := {"id":item[0],"name":item[1],"point":Vector2(item[2],item[3])*0.1,"role":item[4]}
			if not stops.is_empty() and _pair(stops[-1],stop):
				if stop.role.begins_with("stop"):
					stops[-1] = stop
			else:
				stops.append(stop)
		routes.append({"id":int(source.id),"ref":source.ref,"name":source.name,"operator":source.operator,
			"origin":source.from,"destination":source.to,"via":source.via,"colour":source.colour,
			"paths":paths,"ways":source.ways,"ends":source.ends,"partial":source.partial,
			"stops":stops,"members":source.stops,"stop_points":source.get("stop_points",[])})
	routes.sort_custom(_before)
	return not routes.is_empty()

static func _before(a: Dictionary,b: Dictionary) -> bool:
	if (a.operator=="EVAG")!=(b.operator=="EVAG"):
		return a.operator=="EVAG"
	if a.ref!=b.ref:
		return a.ref.naturalnocasecmp_to(b.ref)<0
	return a.id<b.id

# Only collapse neighbouring stop/platform pairs for display. A return
# visit to the same stop on a loop stays in the timetable order.
static func _pair(a: Dictionary,b: Dictionary) -> bool:
	if a.role.begins_with("platform")==b.role.begins_with("platform"):
		return false
	var distance: float = a.point.distance_to(b.point)
	return distance<25 or (distance<70 and a.name==b.name)
