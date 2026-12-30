extends RefCounted
## Keep the original atlas available for animation, window masks and gameplay.
## Only the current course and fleet need a larger colour texture.
const SCALE := 3
static var _detail: ImageTexture
static var _cars: Texture2D
static var _skin: Texture2D

static func enabled(variant: String, pixels: Vector2i) -> bool:
	return variant=="eigen" and pixels.x>800 and pixels.y>600

const PATH := "res://assets/hd/"
const Dashboard = preload("dashboard.gd")
const RACE_SHEETS := ["cars","panel","particles","cones","sparks","soot","splash","masks","laurels","pursuit","notices"]

# Queue the four large sheets first, before the intro starts moving.
# Leave the procedural fallback for older imports to bind().
static func shared_files() -> Array[String]:
	var files: Array[String] = []
	if ResourceLoader.exists(Dashboard.SHEET) and ResourceLoader.exists(Dashboard.AWARDS):
		files.append(Dashboard.SHEET)
		files.append(Dashboard.AWARDS)
	for key in RACE_SHEETS:
		files.append(PATH+key+".res")
	return files

static func fetch(key: String, fallback: Texture2D = null) -> Texture2D:
	var path := PATH+key+".res"
	if ResourceLoader.exists(path):
		var texture := load(path) as Texture2D
		if texture:
			return texture
	return fallback

# Retain the dashboard, car and particle sheets while the scene loads.
# The usual bind calls reuse the cached resources, including old imports
# where some HD sheets are missing and the low-resolution fallback applies.
static func prepare_race() -> Array[Texture2D]:
	Dashboard.prepare()
	var sheets: Array[Texture2D] = []
	for key in RACE_SHEETS:
		sheets.append(fetch(key))
	return sheets

# Drawing coordinates stay in the original artwork's pixel units.
static func draw(canvas: CanvasItem, texture: Texture2D, dest: Rect2, src: Rect2) -> void:
	if texture.resource_path.begins_with(PATH):
		if texture.resource_path in [PATH+"menu/courses.res",PATH+"menu/front.res"]:
			src.position.x += floor(src.position.y/1200.0)*320
			src.position.y = fmod(src.position.y,1200.0)
		src = Rect2(src.position*SCALE,src.size*SCALE)
	canvas.draw_texture_rect_region(texture,dest,src)

static func enlarge(source: Texture2D, tiled: bool) -> ImageTexture:
	if not source:
		return null
	var image := source.get_image()
	if not image or (image.is_compressed() and image.decompress()!=OK):
		return null
	image.clear_mipmaps()
	var size := image.get_size()*SCALE
	if tiled:
		# Never allow a resampling kernel to pull colours across atlas cells.
		var result := Image.create_empty(size.x,size.y,false,image.get_format())
		for y in range(0,image.get_height(),64):
			for x in range(0,image.get_width(),64):
				var rect := Rect2i(x,y,64,64)
				var tile := image.get_region(rect)
				tile.fix_alpha_edges()
				tile.resize(64*SCALE,64*SCALE,Image.INTERPOLATE_LANCZOS)
				result.blit_rect(tile,Rect2i(Vector2i.ZERO,tile.get_size()),rect.position*SCALE)
		image = result
	else:
		# Car panels can span several 64-pixel cells.
		image.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

# Decompress just the selected atlas while the main thread builds the
# course geometry. Always collect a successful request in bind().
var pending_atlas := ""

func request_course(key: String) -> void:
	Dashboard.prepare()
	var path := PATH+key+".res"
	if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path)==OK:
		pending_atlas = path

func bind(paint: ShaderMaterial, course: int, key: String) -> void:
	var road := ResourceLoader.load_threaded_get(pending_atlas) as Texture2D if pending_atlas else fetch(key)
	pending_atlas = ""
	if not road:
		# The generated terrain reads its tiled atlas directly in blitz_colour.
		# Only the imported courses need the enlarged road texture.
		road = paint.get_shader_parameter("atlas")
		if not paint.get_shader_parameter("germany"):
			road = enlarge(road,true)
	var cars := paint.get_shader_parameter("car_atlas") as Texture2D
	if not road or not cars:
		return
	if _cars!=cars:
		_skin = fetch("cars")
		if not _skin:
			_skin = enlarge(cars,false)
		_cars = cars
	if not _skin:
		return
	if not _detail:
		var texture := load("res://tracks/materials.webp") as Texture2D
		var image := texture.get_image()
		if image.is_compressed() and image.decompress()!=OK:
			return
		image.generate_mipmaps()
		_detail = ImageTexture.create_from_image(image)
	paint.set_shader_parameter("hd_road",road)
	paint.set_shader_parameter("hd_cars",_skin)
	paint.set_shader_parameter("materials",_detail)
	paint.set_shader_parameter("hd_course",course)

# Persistent per-player materials survive a course change. Preserve their
# original bindings when switching back to one of the low resolutions.
var originals := {}

func select(key: String, current: Texture2D, active: bool) -> Texture2D:
	if not originals.has(key):
		originals[key] = current
	return fetch(key,originals[key]) if active else originals[key]

func effects(trails, splash, active: bool) -> void:
	trails.masks = select("particles",trails.masks,active)
	trails.cone_map = select("cones",trails.cone_map,active)
	trails.sparks_map = select("sparks",trails.sparks_map,active)
	if trails.dust_shader:
		trails.dust_shader.set_shader_parameter("indices",trails.masks)
	trails.dark.albedo_texture = select("soot",trails.dark.albedo_texture,active)
	splash.strip = select("splash",splash.strip,active)
	for spray in splash.get_children():
		spray.material_override.albedo_texture = splash.strip

func instruments(hud, trails, active: bool) -> void:
	var panel = hud.panel
	panel.hd = active
	panel.pursuit.hd = active
	if active:
		preload("../classic/lettering.gd").bind(panel.paint)
		Dashboard.bind(panel.paint)
	panel.sheet = select("panel",panel.sheet,active)
	trails.gold.albedo_texture = panel.sheet
	trails.fire.albedo_texture = panel.sheet
	hud.minimap.hd = active
	hud.map.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if active else CanvasItem.TEXTURE_FILTER_NEAREST
	panel.masks = select("masks",panel.masks,active)
	panel.laurels = select("laurels",panel.laurels,active)
	panel.pursuit.texture = select("pursuit",panel.pursuit.texture,active)
	panel.board.set_hd(active)
	panel.notices = fetch("notices") if active else null
