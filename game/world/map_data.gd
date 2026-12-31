extends RefCounted
## Local metre grid. East is +X and south is +Z, starting in the northwest.
const SIZE := Vector2(3000,2500)
const TILE := 250.0
const GRID := Vector2i(12,10)
const OSM := "res://world/erfurt.osm.gz"
const DEM := "res://world/erfurt.dem"
# Web Mercator z14, 512 pixels per tile, latitude 50.97455 degrees.
const PIXELS_PER_M := 512.0/1540.152373
const NORTHWEST := Vector2(12.84804,11.30549)
const DATUM := 190.0

var cells := {}
var roads: Array[Dictionary] = []
var land: Array[Dictionary] = []
var heights := PackedFloat32Array()

func load_data() -> bool:
	var compressed := FileAccess.get_file_as_bytes(OSM)
	if compressed.is_empty() or not _load_heights():
		return false
	var raw := compressed.decompress_dynamic(16777216,FileAccess.COMPRESSION_GZIP)
	var database: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if not database is Dictionary or not database.has_all(["roads","land","buildings","trees"]):
		return false
	for z in GRID.y:
		for x in GRID.x:
			cells[Vector2i(x,z)] = {"roads":[],"land":[],"trees":[],"buildings":[]}
	for r: Array in database.roads:
		var road := {"kind":r[0],"width":r[1],"surface":r[2],"bridge":r[3],"tunnel":r[4],
			"oneway":r[5],"name":r[6],"points":_points(r[7])}
		roads.append(road)
		_place("roads",road,r[1]*0.5+2)
	for a: Array in database.land:
		var area := {"kind":a[0],"points":_points(a[1])}
		land.append(area)
		_place("land",area)
	for b: Array in database.buildings:
		_place("buildings",{"kind":b[0],"height":b[1],"roof":b[2],"name":b[3],"points":_points(b[4])})
	for p in _points(database.trees):
		var id := Vector2i((p/TILE).floor())
		if cells.has(id):
			cells[id].trees.append(p-Vector2(id)*TILE)
	return not roads.is_empty()

static func _points(values: Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0,values.size(),2):
		points.append(Vector2(values[i],values[i+1]))
	return points

func _place(group: String, feature: Dictionary, margin := 0.0) -> void:
	var points: PackedVector2Array = feature.points
	var bounds := Rect2(points[0],Vector2.ZERO)
	for p in points:
		bounds = bounds.expand(p)
	bounds = bounds.grow(margin)
	if not bounds.intersects(Rect2(Vector2.ZERO,SIZE),true):
		return
	# Buildings (including their walls) must be emitted just once. Keep
	# complete roads and land polygons in every intersecting section.
	if group=="buildings":
		bounds = Rect2(bounds.get_center(),Vector2.ZERO)
	var first := Vector2i((bounds.position/TILE).floor()).clamp(Vector2i.ZERO,GRID-Vector2i.ONE)
	var last := Vector2i((bounds.end/TILE).floor()).clamp(Vector2i.ZERO,GRID-Vector2i.ONE)
	for z in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var id := Vector2i(x,z)
			var local := feature.duplicate()
			local.points = Transform2D(0.0,-Vector2(id)*TILE)*points
			cells[id][group].append(local)

func _load_heights() -> bool:
	var file := FileAccess.open(DEM,FileAccess.READ)
	if not file:
		return false
	var mosaic := Image.create_empty(1024,1024,false,Image.FORMAT_RGB8)
	for i in 4:
		var tile := Image.new()
		if tile.load_webp_from_buffer(file.get_buffer(file.get_32()))!=OK or tile.get_size()!=Vector2i(512,512):
			return false
		tile.convert(Image.FORMAT_RGB8)
		mosaic.blit_rect(tile,Rect2i(0,0,512,512),Vector2i(i%2,i>>1)*512)
	# Decode Terrarium before filtering, including pixels spanning a carry.
	var rgb := mosaic.get_data()
	heights.resize(1024*1024)
	for i in heights.size():
		heights[i] = (rgb[i*3]-128)*256+rgb[i*3+1]+rgb[i*3+2]/256.0-DATUM
	# Smooth short terrain steps at embankments and river crossings once,
	# before dividing into cells, so adjacent collision meshes match.
	var grid := Image.create_from_data(1024,1024,false,Image.FORMAT_RF,heights.to_byte_array())
	grid.resize(128,128,Image.INTERPOLATE_TRILINEAR)
	grid.resize(1024,1024,Image.INTERPOLATE_CUBIC)
	heights = grid.get_data().to_float32_array()
	return true

func sample(point: Vector2, origin := Vector2.ZERO) -> float:
	var p := (NORTHWEST+(point+origin)*PIXELS_PER_M).clampf(0,1022.99)
	var i := int(p.x)+1024*int(p.y)
	var f := p-p.floor()
	return lerpf(lerpf(heights[i],heights[i+1],f.x),lerpf(heights[i+1024],heights[i+1025],f.x),f.y)

func street_at(pos: Vector2) -> String:
	var id := Vector2i((pos/TILE).floor())
	if not cells.has(id):
		return ""
	var local := pos-Vector2(id)*TILE
	var best := 25.0
	var street := ""
	for road: Dictionary in cells[id].roads:
		if road.name.is_empty():
			continue
		var line: PackedVector2Array = road.points
		for i in line.size()-1:
			var distance := local.distance_to(Geometry2D.get_closest_point_to_segment(local,line[i],line[i+1]))
			if distance<best:
				best = distance
				street = road.name
	return street
