extends RefCounted
## A small index of offsets stays resident. Height patches are pinned by the
## workers using them, so crossing a district never invalidates a sample.
const Terrain = preload("terrain.gd")
const SPAN := 80
const MARGIN := 32
const STRIDE := SPAN*16+1+2*MARGIN
const BASE_BYTES := STRIDE*STRIDE*2
const BOUNDS := Rect2(-90000,-80000,210000,170000)
const DIRECTORY_BYTES := 4*(SPAN*SPAN+1)
var directory := ""
var regions := {}
var starts := {}
var date := ""
var overview := Image.new()
var cache := {}
var lock := Mutex.new()

static func corner(id: Vector2i) -> Vector2i:
	# Regions are centred on multiples of 20 km, including west of zero.
	var half := Vector2i.ONE*40
	return Vector2i((Vector2(id+half)/SPAN).floor())*SPAN-half

func _path(key: Vector2i) -> String:
	return directory.path_join("%d_%d" % [key.x,key.y])

func open(path: String) -> bool:
	var index: Variant = JSON.parse_string(FileAccess.get_file_as_string(path.path_join("world.json")))
	if not index is Dictionary or index.get("format")!=1 or index.get("span")!=SPAN \
			or not index.get("regions") is Array or not index.get("starts") is Array or not index.get("date") is String \
			or not index.get("data") is String or not index.data.is_valid_filename() or not index.data.begins_with("region-"):
		return false
	directory = path.path_join(index.data)
	date = index.date
	for row in index.regions:
		if not row is Array or row.size()!=4:
			return false
		var key := Vector2i(row[0],row[1])
		var file := FileAccess.open(_path(key)+".cells",FileAccess.READ)
		if not file or file.get_length()!=row[2] or FileAccess.get_size(_path(key)+".hgt")!=row[3]:
			return false
		var offsets := file.get_buffer(DIRECTORY_BYTES)
		if offsets.size()!=DIRECTORY_BYTES or offsets.decode_u32(0)!=DIRECTORY_BYTES \
				or offsets.decode_u32(DIRECTORY_BYTES-4)!=file.get_length():
			return false
		regions[key] = offsets
	for row in index.starts:
		if not row is Array or row.size()!=4 or not row[0] is String:
			return false
		var p := Vector3(row[1],row[2],row[3])
		if not p.is_finite() or not has_cell(Vector2i((Vector2(p.x,p.y)/250).floor())):
			return false
		starts[row[0]] = p
	return not starts.is_empty() and has_cell(Vector2i(4,3)) and overview.load_png_from_buffer(
			FileAccess.get_file_as_bytes(directory.path_join("overview.png")))==OK

func has_cell(id: Vector2i) -> bool:
	var key := corner(id)
	if not regions.has(key):
		return false
	var offsets: PackedByteArray = regions[key]
	var local := id-key
	var at := (local.y*SPAN+local.x)*4
	return offsets.decode_u32(at+4)>offsets.decode_u32(at)

func read(id: Vector2i) -> PackedByteArray:
	var key := corner(id)
	var local := id-key
	var offsets: PackedByteArray = regions[key]
	var at := (local.y*SPAN+local.x)*4
	var first := offsets.decode_u32(at)
	var count := offsets.decode_u32(at+4)-first
	var file := FileAccess.open(_path(key)+".cells",FileAccess.READ)
	if not file or count<=0 or count>4194304 or first+count>file.get_length():
		return PackedByteArray()
	file.seek(first)
	return file.get_buffer(count)

func _terrain(key: Vector2i) -> Terrain:
	var bytes := FileAccess.get_file_as_bytes(_path(key)+".hgt").decompress_dynamic(
			16777216,FileAccess.COMPRESSION_GZIP)
	if bytes.size()<BASE_BYTES or (bytes.size()-BASE_BYTES)%12:
		return null
	var patch := Terrain.new(Vector2(key)*250-Vector2.ONE*MARGIN*Terrain.STEP,Vector2i.ONE*STRIDE)
	patch.heights = bytes.slice(0,BASE_BYTES)
	for i in range(BASE_BYTES,bytes.size(),12):
		patch.grades[Vector2i(bytes.decode_s32(i),bytes.decode_s32(i+4))] = bytes.decode_s32(i+8)*0.01
	return patch

func terrain(id: Vector2i) -> Terrain:
	var key := corner(id)
	if not regions.has(key):
		return null
	lock.lock()
	var patch: Terrain = cache.get(key)
	if not patch:
		patch = _terrain(key)
		if patch:
			if cache.size()>=4:
				cache.erase(cache.keys()[0])
			cache[key] = patch
	lock.unlock()
	return patch
