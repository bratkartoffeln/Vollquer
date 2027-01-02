extends RefCounted
## Local metre grid. East is +X and south is +Z. The original city-centre
## coordinates stay unchanged, so districts to the west and north are negative.
const ORIGIN := Vector2(-11500,-11000)
const SIZE := Vector2(24000,22000)
const TILE := 250.0
const GRID := Vector2i(SIZE/TILE)
const FIRST := Vector2i(ORIGIN/TILE)
const OSM := "res://world/erfurt.osm.gz"
const BLOCK := "res://world/erfurt-%02d.osm.gz"
const DEM := "res://world/erfurt.dem"
const Terrain = preload("terrain.gd")
const RegionPack = preload("region_pack.gd")
const DATUM := Terrain.DATUM
const HEIGHT_GRID := GRID*16+Vector2i.ONE
const STEP := TILE/16

# (file number, byte offset, compressed length). No shared file cursor and
# no lingering geometry for districts which are no longer in view.
var index: Array[Vector3i] = []
var overview: Image
var erfurt_overview: Image
var bounds := Rect2(ORIGIN,SIZE)
var tubes := []
var patches := {}
var viaducts := {}
var buried := {}
var statewide := false
var starts := {}
var base := Terrain.new(ORIGIN,HEIGHT_GRID)
var state := RegionPack.new()
var ready := false
var buses := preload("bus_network.gd").new()
var live := preload("live_map.gd").new()

static func region_path() -> String:
	if "--world-erfurt-only" in OS.get_cmdline_user_args() or "--world-live" in OS.get_cmdline_user_args():
		return ""
	var root := ProjectSettings.globalize_path("res://").trim_suffix("/")
	for path: String in ["user://thueringen","res://world/thueringen",
			OS.get_executable_path().get_base_dir().path_join("World-Thueringen"),
			root.get_base_dir().path_join("World-Thueringen"),
			root.get_base_dir().path_join("build/World-Thueringen"),
			root.get_base_dir().get_base_dir().path_join("World-Thueringen")]:
		if FileAccess.file_exists(path.path_join("world.json")):
			return path
	return ""

static func region_available() -> bool:
	return not region_path().is_empty()

func has_cell(id: Vector2i) -> bool:
	return state.has_cell(id) if statewide else Rect2i(FIRST,GRID).has_point(id)

func elevation_for(id: Vector2i) -> Callable:
	var patch := state.terrain(id) if statewide else base
	if not patch:
		return Callable()
	# Capture the reference as well as the tile offset. Another worker
	# may evict this region while a large mesh is still being built.
	var corner := Vector2(id)*TILE
	return func(point: Vector2) -> float: return patch.sample(point,corner)

func load_data() -> bool:
	var compressed := FileAccess.get_file_as_bytes(OSM)
	if compressed.is_empty():
		return false
	var raw := compressed.decompress_dynamic(8388608,FileAccess.COMPRESSION_GZIP)
	var database: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if not database is Dictionary or database.get("format")!=5 or database.get("tile")!=TILE \
			or database.get("size")!=[SIZE.x,SIZE.y] or database.get("origin")!=[ORIGIN.x,ORIGIN.y]:
		return false
	index.clear()
	var file_no := 0
	for lengths: Array in database.blocks:
		file_no += 1
		var offset := 0
		for length in lengths:
			index.append(Vector3i(file_no,offset,int(length)))
			offset += int(length)
		if FileAccess.get_size(BLOCK%file_no)!=offset:
			return false
	if index.size()!=GRID.x*GRID.y:
		return false
	overview = Image.new()
	if overview.load_png_from_buffer(Marshalls.base64_to_raw(database.overview))!=OK:
		return false
	var path := region_path()
	if not path.is_empty():
		if state.open(path) and buses.load_data(state.date,state.directory.path_join("thueringen.bus.gz")):
			erfurt_overview = overview
			overview = state.overview
			state.overview = null
			bounds = RegionPack.BOUNDS
			starts = state.starts
			statewide = true
			_load_tunnels()
			_load_viaducts()
			ready = true
			return true
		push_warning("Das Thüringen-Paket ist unvollständig. Erfurt wird geladen.")
	var bytes := HEIGHT_GRID.x*HEIGHT_GRID.y*2
	base.heights = FileAccess.get_file_as_bytes(DEM).decompress_dynamic(bytes,FileAccess.COMPRESSION_GZIP)
	base.grades.clear()
	load_grades(database.get("grades",[]))
	if "--world-live" in OS.get_cmdline_user_args():
		var values := live.connect_map(Rect2i(FIRST,GRID))
		if live.session.is_empty():
			push_warning("Kein lokaler World-Import erreichbar. Erfurt lädt aus dem Spielpaket.")
		else:
			# Replace all corrections in the window, including deleted ramps.
			# Finish this before any workers can sample the common height grid.
			var grid := Rect2i(live.window.position*64,live.window.size*64+Vector2i.ONE)
			for point: Vector2i in base.grades.keys():
				if grid.has_point(point):
					base.grades.erase(point)
			for i in range(0,values.size(),3):
				var point := Vector2i(values[i],values[i+1])
				if grid.has_point(point):
					base.grades[point] = values[i+2]*0.01
	if not buses.load_data(database.date):
		push_warning("Buslinien für diesen Kartenstand fehlen")
	ready = base.heights.size()==bytes
	return ready

func _compressed_cell(id: Vector2i) -> PackedByteArray:
	if statewide:
		return state.read(id)
	if live.window.has_point(id):
		return live.read(id)
	var cell := id-FIRST
	var entry := index[cell.y*GRID.x+cell.x]
	var file := FileAccess.open(BLOCK%entry.x,FileAccess.READ)
	if not file:
		return PackedByteArray()
	file.seek(entry.y)
	return file.get_buffer(entry.z)

func _tube(row: Array) -> Dictionary:
	var line := _points(row[3])
	return {"line":line,"width":row[1],"lanes":int(row[2]),"title":row[0],
			"oneway":int(row[4]) if row.size()>4 else 0,
			"taper":Vector4(row[5][0],row[5][1],row[5][2],row[5][3]) if row.size()>5 else Vector4.ZERO,
			"levels":Vector2(sample(line[0]),sample(line[-1]))}

func _load_tunnels() -> void:
	var path := state.directory.path_join("tunnels.gz")
	if not FileAccess.file_exists(path):
		return
	var raw := FileAccess.get_file_as_bytes(path).decompress_dynamic(33554432,FileAccess.COMPRESSION_GZIP)
	var values: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if not values is Array or values.size()!=4 or values[0]!=state.date:
		return
	for row: Array in values[1]:
		tubes.append(_tube(row))
	for row: Array in values[2]:
		patches[Vector2i(row[0],row[1])] = row
	for way in values[3]:
		buried[int(way)] = true

func _load_viaducts() -> void:
	var file := FileAccess.open(state.directory.path_join("viaducts.bin"),FileAccess.READ)
	if not file or file.get_length()<4:
		return
	file.seek_end(-4)
	var size := file.get_32()
	if size>file.get_length()-4 or size>4194304:
		return
	file.seek_end(-4-size)
	var index_data: Variant = JSON.parse_string(file.get_buffer(size).get_string_from_utf8())
	if not index_data is Array or index_data.size()!=2 or index_data[0]!=state.date:
		return
	for entry: Array in index_data[1]:
		viaducts[Vector2i(entry[0],entry[1])] = Vector2i(entry[2],entry[3])

func _viaduct_cell(id: Vector2i) -> Array:
	var entry: Vector2i = viaducts[id]
	var file := FileAccess.open(state.directory.path_join("viaducts.bin"),FileAccess.READ)
	if not file:
		return []
	file.seek(entry.x)
	var raw := file.get_buffer(entry.y).decompress_dynamic(8388608,FileAccess.COMPRESSION_GZIP)
	var decks: Variant = JSON.parse_string(raw.get_string_from_utf8())
	return decks if decks is Array else []

# Defer the halo until a rail mesh is built. Map, route and sign queries
# need only their own cell. Avoid recursive full geometry construction.
func _rail_context(visit: Callable,id: Vector2i) -> void:
	for z in range(-1,2):
		for x in range(-1,2):
			var delta := Vector2i(x,z)
			if delta==Vector2i.ZERO or not has_cell(id+delta):
				continue
			var payload := _compressed_cell(id+delta)
			if payload.is_empty():
				continue
			var raw := payload.decompress_dynamic(4194304,FileAccess.COMPRESSION_GZIP)
			var groups: Variant = JSON.parse_string(raw.get_string_from_utf8())
			if not groups is Array or groups.size() not in [9,10]:
				continue
			var rails := []
			for r: Array in groups[6]:
				if r[1]=="rail" and not r[4] and not r[6] and (550 in r[9] or 1050 in r[9]):
					rails.append({"kind":r[1],"tunnel":r[4],"shared":r[6],"layer":int(r[5]),
							"points":_points(r[8],0.01),"rise":r[9]})
			visit.call(rails,Vector2(delta)*TILE)

func read_cell(id: Vector2i) -> Dictionary:
	if not has_cell(id):
		return {}
	var payload := _compressed_cell(id)
	if payload.is_empty():
		return {}
	var raw := payload.decompress_dynamic(4194304,FileAccess.COMPRESSION_GZIP)
	var groups: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if not groups is Array or groups.size() not in [9,10]:
		return {}
	var data := {"rails":[],"signs":[],"roads":[],"land":[],"buildings":[],"faces":[],"kerbs":[],
			"decks":[],"trees":_points(groups[3])}
	# Dynamic cells carry complete axes, even when both portals are
	# unloaded. Never modify the shared regional index from a worker.
	var hidden := buried
	if groups.size()==10:
		hidden = {}
		for way in groups[9][0]:
			hidden[int(way)] = true
		if not groups[9][1].is_empty():
			data.tubes = []
			for row: Array in groups[9][1]:
				var tube := _tube(row)
				tube.line = Transform2D(0,-Vector2(id)*TILE)*tube.line
				data.tubes.append(tube)
	elif patches.has(id):
		var patch: Array = patches[id]
		groups[4] = patch[3]
		groups[5] = patch[4]
		data.tubes = []
		for index in patch[2]:
			var tube: Dictionary = tubes[int(index)].duplicate()
			tube.line = Transform2D(0,-Vector2(id)*TILE)*tube.line
			data.tubes.append(tube)
	var structures := {}
	if viaducts.has(id):
		groups[8].append_array(_viaduct_cell(id))
	for item: Array in groups[8]:
		var ways := PackedInt64Array(item[1])
		for way in ways:
			structures[way] = int(item[0])
		var points := PackedVector3Array()
		var xyz: Array = item[2]
		for i in range(0,xyz.size(),3):
			points.append(Vector3(xyz[i]*0.01,xyz[i+2]*0.001-DATUM,xyz[i+1]*0.01))
		data.decks.append({"id":int(item[0]),"ways":Array(ways),"points":points,
				"faces":PackedInt32Array(item[3]),"edges":PackedInt32Array(item[4])})
		if item.size()>5:
			var supports := PackedVector3Array()
			var girders := PackedVector3Array()
			for pair: Array in item[5]:
				for j in [0,2]:
					var top := Vector3(pair[j]*0.01,pair[4]*0.001-DATUM,pair[j+1]*0.01)
					girders.append(top)
					if pair[5]:
						supports.append(top)
			data.decks[-1].girders = girders
			data.decks[-1].supports = supports
			var banks := []
			for bank: Array in item[6]:
				banks.append([Vector2(bank[0],bank[1])*0.01,Vector2(bank[2],bank[3]),bank[4]-DATUM,bank[5],bank[6]])
			data.decks[-1].banks = banks
			data.decks[-1].lines = []
			for line: Array in item[7]:
				data.decks[-1].lines.append([line[0],_points(line[1],0.01)])
	for r: Array in groups[0]:
		# Trees and bridge supports need to clear the wider side of a turn.
		var clearance: float = r[1]*0.5
		for row: Array in r[15]:
			clearance = maxf(clearance,maxf(-row[0],row[-1])*0.01)
		data.roads.append({"kind":r[0],"width":r[1],"surface":r[2],"bridge":r[3],"tunnel":r[4],
			"crossfall":float(r[17]) if r.size()>17 and absf(r[17])<=0.08 else INF,
			"buried":hidden.has(int(r[13])),"oneway":r[5],"name":r[6],"forward":int(r[7]),"backward":int(r[8]),"both":int(r[9]),
			"points":_points(r[10]),"offset":r[11],"turns":r[12],"id":int(r[13]),
			"length":r[14],"profile":r[15],"clearance":clearance,"structure":structures.get(int(r[13]),0),
			"levels":Vector2(r[16][0],r[16][1])*0.01-Vector2.ONE*DATUM if r.size()>16 and r[16].size()==2 else Vector2(-INF,-INF)})
	for a: Array in groups[1]:
		data.land.append({"kind":a[0],"points":_points(a[1])})
	for b: Array in groups[2]:
		var building := {"kind":b[0],"height":b[1],"roof":b[2],"name":b[3],"points":_points(b[4])}
		if b.size()>5:
			building.merge(b[5])
		data.buildings.append(building)
	for face: Array in groups[4]:
		data.faces.append({"code":int(face[0]),"points":_points(face[1],0.01)})
	for line: Array in groups[5]:
		data.kerbs.append(_points(line,0.01))
	for r: Array in groups[6]:
		if not data.has("rail_context") and r[1]=="rail" and not r[4] and not r[6]:
			data.rail_context = _rail_context.bind(id)
			data.rail_height = sample.bind(Vector2(id)*TILE)
		data.rails.append({"id":int(r[0]),"kind":r[1],"gauge":r[2]*0.001,"bridge":r[3],"tunnel":r[4],
			"structure":structures.get(int(r[0]),0),
			"layer":int(r[5]),"shared":r[6],"offset":r[7],"points":_points(r[8],0.01),
			"rise":PackedInt32Array(r[9]),"inset":PackedByteArray(r[10]),
			"first":Vector2(r[11][0],r[11][1])*0.0001,"last":Vector2(r[12][0],r[12][1])*0.0001})
	for item: Array in groups[7]:
		data.signs.append({"kind":item[0],"id":item[1],"name":item[2],
			"point":Vector2(item[3],item[4])*0.01,"direction":Vector2(item[5],item[6]).normalized()})
	return data

static func _points(values: Array, unit := 0.1) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(0,values.size(),2):
		points.append(Vector2(values[i],values[i+1])*unit)
	return points

func load_grades(values: Array) -> void:
	# Sparse approach embankments on the mesh grid, independent of tile cuts.
	for i in range(0,values.size()-2,3):
		base.grades[Vector2i(values[i],values[i+1])] = values[i+2]*0.01

func sample(point: Vector2, origin := Vector2.ZERO) -> float:
	if not statewide:
		return base.sample(point,origin)
	var patch := state.terrain(Vector2i(((point+origin)/TILE).floor()))
	return patch.sample(point,origin) if patch else -INF

static func street_at(pos: Vector2, loaded: Dictionary, below := false) -> String:
	var id := Vector2i((pos/TILE).floor())
	if not loaded.has(id):
		return ""
	var local := pos-Vector2(id)*TILE
	var best := 25.0
	var street := ""
	for road: Dictionary in loaded[id].get_meta("roads"):
		if road.name.is_empty() or road.get("buried",false)!=below:
			continue
		var line: PackedVector2Array = road.points
		for i in line.size()-1:
			var distance := local.distance_to(Geometry2D.get_closest_point_to_segment(local,line[i],line[i+1]))
			if distance<best:
				best = distance
				street = road.name
	return street
