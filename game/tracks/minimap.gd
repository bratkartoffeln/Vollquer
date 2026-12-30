extends RefCounted
## Keep projection tied to the imported sheet even when displaying vector art.
const Level = preload("level.gd")
const MapArt = preload("map_art.gd")
const GERMANY_MAP := "res://geometry/germany_map.res"
static var germany: Texture2D
static var germany_classic: ImageTexture
const ORDER := [1,2,3,6,4,0,5]
const SIZE := Vector2(115,99)
const FRAME := Rect2(1045,36,207,178)
# The yellow start emblem covers the road for roughly five pixels.
const START := [Vector2(78,47),Vector2(77,78),Vector2(36,71),Vector2(77,50),
	Vector2(46,29),Vector2(68,64),Vector2(63,69)]
const PATH := "res://assets/menu/Trk_spr.png"
# Hand-drawn road bounds in each 115 x 99 plate, fitted to main and side
# routes. Each axis is fitted separately to the illustrated course.
const LIMITS := [
	Vector4(18.625,20.25,103,85.75),Vector4(20.75,13.875,90.25,83.5),
	Vector4(23.375,15.5,94,76),Vector4(19.875,14.5,91.25,82.75),
	Vector4(24.375,8.5,96.375,85.75),Vector4(10.625,11.25,98.75,77.375),
	Vector4(35.625,9.5,93.5,85.5)]
var sheet: Texture2D
var hd := false
var track := -1
var mirror := false
var origin: Vector2
var scale_by: Vector2
var samples := PackedVector2Array()
var corrections := PackedVector2Array()
var neighbours: Dictionary[Vector2i,Array] = {}

static func region(index: int) -> Rect2:
	return Rect2(Vector2(0,ORDER[index]*SIZE.y),SIZE)

static func artwork(index: int) -> Texture2D:
	if index==Level.GERMANY:
		if not germany:
			germany = load(GERMANY_MAP)
		return germany
	return MapArt.plate(index,START[index])

# The imported strip has only seven courses. Keep its chrome rim and shadow
# and fit the generated route into the same pixel grid once on first use.
static func classic_germany_map(sheet: Texture2D) -> ImageTexture:
	if germany_classic:
		return germany_classic
	var face := artwork(Level.GERMANY).get_image().duplicate() as Image
	face.resize(int(SIZE.x),int(SIZE.y),Image.INTERPOLATE_TRILINEAR)
	var border: Image = sheet.get_image().get_region(Rect2i(region(0)))
	# The original opening is centred at (56,47), one pixel above and
	# left of the vector artwork. Copy just the inner ellipse, row by row.
	for dy in range(-41,42):
		var half := roundi(50.5*sqrt(1.0-pow(dy/41.5,2)))
		var target := Vector2i(56-half,47+dy)
		border.blit_rect(face,Rect2i(target+Vector2i.ONE,Vector2i(2*half+1,1)),target)
	germany_classic = ImageTexture.create_from_image(border)
	return germany_classic

# The new route has no hand-drawn Windows plate. Build it once during
# conversion, and store the exact affine map with the texture. Rendering
# the selector never needs to instantiate the scene or load the terrain.
static func save_route(level: Level, path: String) -> Error:
	if level.route.size()<3:
		return ERR_INVALID_DATA
	var projected := PackedVector2Array()
	var bounds := Rect2(Vector2(level.route[0].x,level.route[0].z),Vector2.ZERO)
	for route: PackedVector3Array in [level.route,level.side_route]:
		for p in route:
			var q := Vector2(p.x,p.z)
			projected.append(q)
			bounds = bounds.expand(q)
	var center := bounds.get_center()
	var radii := Vector2(49,39)
	var size := bounds.size.max(Vector2.ONE)
	var fit := 0.0
	for p in projected:
		fit = maxf(fit,((p-center)/size).length())
	if fit==0:
		return ERR_INVALID_DATA
	var scale := radii/(size*fit)
	var shift := Vector2(57.5,48)-center*scale
	for i in projected.size():
		projected[i] = shift+projected[i]*scale
	var roads := PackedStringArray()
	for i in level.route.size():
		roads.append("%.2f %.2f" % [projected[i].x,projected[i].y])
	var lines := "M"+" ".join(roads)+"Z"
	for i in range(0,level.forks.size(),4):
		var offset := level.route.size()+level.forks[i+2]
		lines += "M"+roads[level.forks[i]]
		for j in level.forks[i+3]:
			var p := projected[offset+j]
			lines += " %.2f %.2f" % [p.x,p.y]
		lines += " "+roads[level.forks[i+1]]
	var angle := rad_to_deg((projected[1]-projected[0]).angle())
	var svg := MapArt.layout("a8c94e","2a602c",MapArt.germany(),lines,[2.8,1.9,1.25],projected[0],angle)
	var texture := MapArt.Raster.raster(svg,115,99)
	if not texture:
		return ERR_CANT_CREATE
	texture.set_meta("origin",shift)
	texture.set_meta("scale_by",scale)
	texture.set_meta("start",projected[0])
	return ResourceSaver.save(texture,path,ResourceSaver.FLAG_COMPRESS)

static func load_sheet() -> Texture2D:
	if ResourceLoader.exists(PATH):
		return load(PATH)
	var path := Level.path(0).get_base_dir().path_join("maps.vqa")
	if FileAccess.file_exists(path) and FileAccess.get_size(path)==115*693*4:
		return ImageTexture.create_from_image(Image.create_from_data(115,693,false,
			Image.FORMAT_RGBA8,FileAccess.get_file_as_bytes(path)))
	return null

func setup(level: Level, index: int) -> void:
	track = index
	mirror = level.reflected
	samples.clear()
	corrections.clear()
	neighbours.clear()
	if index==Level.GERMANY:
		var plate := artwork(index)
		origin = plate.get_meta("origin")
		scale_by = plate.get_meta("scale_by")
		return
	if not sheet:
		sheet = load_sheet()
	if not sheet or level.route.is_empty():
		track = -1
		return
	var route := level.route.duplicate()
	route.append_array(level.side_route)
	for p in route:
		samples.append(Vector2(-p.x if mirror else p.x,p.z))
	var bounds := Rect2(samples[0],Vector2.ZERO)
	for p in samples:
		bounds = bounds.expand(p)
	var limits: Vector4 = LIMITS[index]
	var first := Vector2(limits.x,limits.y)
	scale_by = (Vector2(limits.z,limits.w)-first)/bounds.size.max(Vector2.ONE)
	origin = first-bounds.position*scale_by
	var image := sheet.get_image().get_region(Rect2i(region(track)))
	var start := origin+samples[0]*scale_by
	for i in samples.size():
		var p := origin+samples[i]*scale_by
		samples[i] = p
		var distance := p.distance_to(start)
		var offset: Vector2 = START[track]-start
		if distance>4:
			offset = offset.lerp(_road_offset(image,p),smoothstep(4,10,distance))
		corrections.append(offset)
		# A correction reaches at most eight pixels. Index the neighbouring
		# cells in route order to keep interpolation identical at crossings.
		var cell := Vector2i((p/8).floor())
		for y in range(cell.y-1,cell.y+2):
			for x in range(cell.x-1,cell.x+2):
				var key := Vector2i(x,y)
				if not neighbours.has(key):
					neighbours[key] = []
				neighbours[key].append(i)

# The menu drawings simplify bends. Find the nearest red line at each
# route sample once, then interpolate locally so the dots never snap.
static func _road_offset(image: Image, p: Vector2) -> Vector2:
	var best := 64.0
	var offset := Vector2.ZERO
	for y in range(maxi(0,int(p.y)-8),mini(99,int(p.y)+9)):
		for x in range(maxi(0,int(p.x)-8),mini(115,int(p.x)+9)):
			var delta := Vector2(x+0.5,y+0.5)-p
			var distance := delta.length_squared()
			if distance>=best:
				continue
			var color := image.get_pixel(x,y)
			if color.r8>115 and color.g8<36 and color.b8<32:
				best = distance
				offset = delta
	return offset

func project(point: Vector3, frame := FRAME) -> Vector2:
	var p := origin+Vector2(-point.x if mirror else point.x,point.z)*scale_by
	var sum := Vector2.ZERO
	var weight := 0.0
	for i: int in neighbours.get(Vector2i((p/8).floor()),[]):
		var d := p.distance_squared_to(samples[i])
		if d<64:
			var w := (64.0-d)/(0.25+d)
			weight += w
			sum += corrections[i]*w
	p += sum/(1.0+weight)
	var uv := p/SIZE
	if mirror:
		uv.x = 1.0-uv.x
	return frame.position+uv*frame.size

func draw(canvas: CanvasItem, frame := FRAME) -> void:
	canvas.draw_set_transform(frame.get_center(),0,Vector2(-1 if mirror else 1,1))
	var dest := Rect2(-frame.size/2,frame.size)
	if hd or track==Level.GERMANY:
		canvas.draw_texture_rect(artwork(track),dest,false)
	else:
		canvas.draw_texture_rect_region(sheet,dest,region(track))
	canvas.draw_set_transform(Vector2.ZERO)
