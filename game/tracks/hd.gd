extends RefCounted
## Keep the original atlas available for animation, window masks and gameplay.
## Only the current course and fleet need a larger colour texture.
const SCALE := 3
static var _detail: ImageTexture
static var _cars: Texture2D
static var _skin: Texture2D

static func enabled(variant: String, pixels: Vector2i) -> bool:
	return variant=="eigen" and pixels.x>800 and pixels.y>600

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

static func bind(paint: ShaderMaterial, course: int) -> void:
	var road := enlarge(paint.get_shader_parameter("atlas"),true)
	var cars := paint.get_shader_parameter("car_atlas") as Texture2D
	if not road or not cars:
		return
	if _cars!=cars:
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
