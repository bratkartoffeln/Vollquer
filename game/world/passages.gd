extends RefCounted
## Cut street-level openings in the owner tile of the complete building.
## The road already supplies the driving surface, kerbs and tyre material.
const PAVED = preload("roadbed.gd").PAVED
const BIN := 32.0
const CLEARANCE := 4.5
var index := {}
var views := []

static func _bounds(points: PackedVector2Array) -> Rect2:
	var box := Rect2(points[0],Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	return box

static func _bins(box: Rect2) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in range(floori(box.position.x/BIN),floori(box.end.x/BIN)+1):
		for z in range(floori(box.position.y/BIN),floori(box.end.y/BIN)+1):
			cells.append(Vector2i(x,z))
	return cells

func _init(roads: Array) -> void:
	for i in roads.size():
		var road: Dictionary = roads[i]
		if road.get("buried",false) or road.get("bridge",false) or road.points.size()<2:
			continue
		var kind: String = road.kind.trim_suffix("_link")
		if kind not in PAVED and kind not in ["pedestrian","track"]:
			continue
		var box := _bounds(road.points).grow(0.01)
		var entry := {"bounds":box,"road":road,"index":i}
		for key in _bins(box):
			if not index.has(key):
				index[key] = []
			index[key].append(entry)

static func distance_to_wall(p: Vector2,outline: PackedVector2Array) -> float:
	var nearest := INF
	for i in outline.size():
		var q := Geometry2D.get_closest_point_to_segment(p,outline[i-1],outline[i])
		nearest = minf(nearest,p.distance_to(q))
	return nearest

# Join OSM splits inside the building only at unambiguous endpoints.
static func _join(parts: Array,outline: PackedVector2Array) -> void:
	for part: Dictionary in parts:
		if part.line.is_empty():
			continue
		for end in 2:
			var line: PackedVector2Array = part.line
			while distance_to_wall(line[-1],outline)>0.15:
				var next := {}
				for other: Dictionary in parts:
					if is_same(part,other) or other.line.is_empty():
						continue
					if line[-1]==other.line[0] or line[-1]==other.line[-1]:
						if not next.is_empty():
							next = {}
							break
						next = other
				if next.is_empty():
					break
				var tail: PackedVector2Array = next.line
				if line[-1]==tail[-1]:
					tail.reverse()
				line.append_array(tail.slice(1))
				next.line = PackedVector2Array()
				part.radius = maxf(part.radius,next.radius)
				part.tagged = part.tagged or next.tagged
			line.reverse()
			part.line = line

func cut(outline: PackedVector2Array,height: Callable) -> Dictionary:
	var box := _bounds(outline)
	var parts := []
	var seen := {}
	for key in _bins(box):
		for entry: Dictionary in index.get(key,[]):
			if not box.intersects(entry.bounds) or seen.has(entry.index):
				continue
			seen[entry.index] = true
			var road: Dictionary = entry.road
			for line in Geometry2D.intersect_polyline_with_polygon(road.points,outline):
				if line.size()>=2:
					var radius := maxf(1.55,road.get("clearance",road.width*0.5))+0.35
					parts.append({"line":line,"radius":radius,"tagged":road.get("tunnel",false)})
	if parts.is_empty():
		return {}
	if parts.size()>1:
		_join(parts,outline)
	var solids := [outline]
	var ceilings := []
	var level := -INF
	var axes := []
	for part: Dictionary in parts:
		var line: PackedVector2Array = part.line
		if line.is_empty() or line[0].distance_to(line[-1])<1.5:
			continue
		if distance_to_wall(line[0],outline)>0.15 or distance_to_wall(line[-1],outline)>0.15:
			continue
		# A grazing corner or a road exactly on a facade is not a passage.
		var depth := 0.0
		var road_y := -INF
		for i in range(1,line.size()):
			var n := maxi(2,ceili(line[i-1].distance_to(line[i])/2))
			for j in n+1:
				var p := line[i-1].lerp(line[i],float(j)/n)
				depth = maxf(depth,distance_to_wall(p,outline))
				road_y = maxf(road_y,height.call(p))
		if depth<(0.35 if part.tagged else 1.0):
			continue
		var extended := line.duplicate()
		extended[0] += line[1].direction_to(line[0])*(part.radius+2)
		extended[-1] += line[-2].direction_to(line[-1])*(part.radius+2)
		var bands := Geometry2D.offset_polyline(extended,part.radius,Geometry2D.JOIN_ROUND,Geometry2D.END_BUTT)
		if bands.size()!=1:
			continue
		var remaining := []
		for solid in solids:
			ceilings.append_array(Geometry2D.intersect_polygons(solid,bands[0]))
			remaining.append_array(Geometry2D.clip_polygons(solid,bands[0]))
		solids = remaining
		level = maxf(level,road_y+CLEARANCE)
		axes.append([line,part.radius])
	if ceilings.is_empty():
		return {}
	views.append([box,level,axes])
	return {"solids":solids,"ceilings":ceilings,"level":level,"axes":axes}

static func view_gap(views: Array,car: Vector2,eye: Vector2,y: float) -> float:
	var arm := car.direction_to(eye)
	var length := car.distance_to(eye)
	var gap := 28.0
	for view: Array in views:
		if y>view[1] or not view[0].grow(length+gap).has_point(car):
			continue
		for axis: Array in view[2]:
			var line: PackedVector2Array = axis[0]
			for i in range(1,line.size()):
				var a := line[i-1]
				var b := line[i]
				var near := Geometry2D.get_closest_point_to_segment(car,a,b)
				if near.distance_to(car)<=axis[1]:
					return 0
				if absf(arm.dot(a.direction_to(b)))<0.7:
					continue
				var side := absf(arm.cross(near-car))
				if side>axis[1]+0.5:
					continue
				var along := arm.dot(near-car)
				gap = minf(gap,maxf(-along,along-length))
	return gap
