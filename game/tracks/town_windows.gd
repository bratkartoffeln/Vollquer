extends "house_lights.gd"
## Pane bounds in 64-pixel atlas cells. Keep the existing neon in Tokyo.
const Facades = preload("island_facades.gd")
var course: int

func group(ids: Array, rects: Array) -> void:
	for id in ids:
		windows[id] = rects

func _init(index: int) -> void:
	course = index
	grid_side = 48
	windows = {}
	match course:
		1:
			group([69],[Rect2i(14,32,12,20),Rect2i(39,32,12,20)])
			group([71],[Rect2i(12,21,13,35),Rect2i(42,21,12,35)])
			group([72,102,117],[Rect2i(11,28,12,24),Rect2i(39,28,12,24)])
			group([74],[Rect2i(20,21,10,12),Rect2i(34,21,10,12)])
			group([85,119],[Rect2i(31,23,29,33)])
			group([86],[Rect2i(17,31,10,25),Rect2i(42,31,10,25)])
			group([87],[Rect2i(16,28,10,24),Rect2i(41,28,10,24)])
			group([90],[Rect2i(11,21,13,23),Rect2i(39,21,13,23)])
			group([100,101],[Rect2i(10,31,21,27),Rect2i(33,31,21,27)])
			group([104,107],[Rect2i(18,19,12,31)])
			group([112],[Rect2i(8,12,18,37),Rect2i(37,12,18,37)])
			group([113],[Rect2i(8,9,18,37),Rect2i(40,9,18,37)])
			group([116],[Rect2i(33,28,14,27)])
			group([144],[Rect2i(7,25,15,15)])
			group([169],[Rect2i(28,18,9,9)])
			group([170],[Rect2i(29,6,9,10)])
		2:
			# The hut door has a solid lower panel below its small light.
			group([28],[Rect2i(7,15,6,29),Rect2i(21,17,7,16),Rect2i(35,15,6,29),Rect2i(51,15,6,29)])
			group([29],[Rect2i(8,15,6,29),Rect2i(21,15,7,29),Rect2i(40,20,10,18)])
			group([67,80],[Rect2i(5,15,10,29),Rect2i(34,15,10,29),Rect2i(51,15,8,29)])
			group([84,95],[Rect2i(10,21,14,21),Rect2i(40,21,14,21)])
			group([85,108],[Rect2i(10,1,13,16),Rect2i(40,1,13,16),Rect2i(26,39,19,11)])
			group([86],[Rect2i(10,14,15,25),Rect2i(39,14,15,25)])
			group([87],[Rect2i(23,13,15,24)])
			group([94],[Rect2i(10,1,13,16),Rect2i(40,1,13,16)])
			group([100,171],[Rect2i(22,21,21,18)])
			group([116],[Rect2i(25,24,12,18)])
			group([127,129],[Rect2i(15,27,10,21),Rect2i(37,27,10,21)])
			group([130],[Rect2i(14,30,11,21),Rect2i(39,30,11,21)])
			group(Facades.GLASS,
					[Rect2i(5,9,23,42),Rect2i(35,9,23,42)])
		3:
			group([152],[Rect2i(24,18,16,20)])
			group([164],[Rect2i(9,17,14,20),Rect2i(39,17,14,20)])
		5:
			atlas_size.y = 1280
			# 72 and 104 are container tops on the freighter.
			group([74],[Rect2i(10,4,46,34)]) # Crane cab above the yellow stripe.
			group([91,166,187],[Rect2i(7,10,24,34),Rect2i(33,10,24,34)])
			group([73],[Rect2i(19,8,30,12),Rect2i(14,24,36,13)])
			group([117],[Rect2i(26,15,10,10)])
			group([149],[Rect2i(8,4,45,19)])
			group([158],[Rect2i(27,20,10,15)])
			group([159],[Rect2i(13,15,8,21),Rect2i(43,15,8,21)])
			group([172],[Rect2i(12,20,6,7),Rect2i(47,32,6,9)])
			group([175],[Rect2i(17,14,6,26),Rect2i(43,14,6,26)])
			group([188],[Rect2i(43,14,10,17)])
			group([190],[Rect2i(27,15,11,16)])
			group([191,192],[Rect2i(27,15,11,26)])
		6:
			group([24,25,26,27,40,41,42,63,68,69,70,71,84,86,87,88,97,99,100,101,
					112,113,116,119,123,136,142,152,165,180,185,186,187,197,198,200,208,
					209,210,211,213,216,224,225,227,239,246,247,251],[Rect2i(5,6,54,52)])

func _glass(id: int, _p: Vector2i, pixel: Color) -> bool:
	var value := pixel.r8+pixel.g8+pixel.b8
	match course:
		1:
			if id in [144,169,170]:
				return pixel.r8>160
			if id in [71,85,100,101,116,119]:
				return pixel.b8>40 and pixel.r8-pixel.b8<55
			return value<192
		5:
			if id==74:
				return true
			if id in [117,172]:
				return pixel.r8>125
			return value<290
		6:
			return pixel.r8>125 and pixel.g8>60
	return value<145

func bind(paint: ShaderMaterial) -> void:
	if course in [2,3,5] and paint.get_shader_parameter("facade_atlas")!=null:
		# Use the exact glass mask drawn alongside the wall textures.
		paint.set_shader_parameter("window_grid",ImageTexture.create_from_image(_grid()))
		paint.set_shader_parameter("houses",true)
	else:
		super.bind(paint)

func _mask(atlas: Image) -> Image:
	var mask := super._mask(atlas)
	if course==1:
		mask.fill_rect(Rect2i(768,385,64,61),Color(0.94,0,0))
	elif course==5:
		mask.fill_rect(Rect2i(12*64,6*64,64,64),Color(0.94,0,0))
	if course in [1,5]:
		mask.generate_mipmaps()
	return mask

func radial(at: Vector3, kind: int) -> void:
	lamps.append(Vector4(at.x,at.y,at.z,kind))
	panes.append(Rect2())
