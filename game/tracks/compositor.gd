extends RefCounted
## Per-view lists of overlapping, indexed sprites. Only occupied screen cells
## generate triangles. Each list references the same two texels per sprite.
const CELL := 64
const ROW := 256
const ASPECT := 1.2
const ClassicCamera = preload("classic_camera.gd")
# 0x43e3a3 and 0x43e3b9, at the three original display resolutions.
const SCALES := [Vector2i(65535,65535),Vector2i(131070,157284),Vector2i(163837,196605)]
const STAR := 56
const RECOVERY := 57
const LAMP := 58
const WARNING := 66
const UV := [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]

class Layer:
	var order: int
	var depth: float
	var rect: Rect2i
	var center: Vector2
	var inverse_size: Vector2
	var tile: int
	var test_depth: float

# Keep allocation order independent of the depth sort. The pool grows
# only to the busiest frame in this view and is released with the course.
var pool: Array[Layer] = []
var layers: Array[Layer] = []
var screen: Rect2i
var camera: Camera3D
var texture: ImageTexture
var references := 0

func begin(view: Camera3D) -> void:
	camera = view
	screen = Rect2i(view.get_viewport().get_visible_rect())
	layers.clear()
	references = 0

# 0x42e38f and 0x42e649 truncate each factor separately. The renderer
# divides the product by 1024 and camera depth in map units. Express the
# result in world units so Godot supplies the depth and viewport scaling.
static func effect_size(view: Camera3D, width: float) -> Vector2:
	var mode := (view as ClassicCamera).resolution if view is ClassicCamera else 2
	var scale: Vector2i = SCALES[mode]
	var extent := Vector2i(scale.x>>5,scale.y>>5)*int(width*32)
	return Vector2(extent)*(ClassicCamera.UNIT/(1024.0*ClassicCamera.FOCAL_Y[mode]))

func effect(point: Vector3, width: float, tile: int, occlude := false, clearance := 0.0) -> void:
	var size := effect_size(camera,width)
	if size.x>0:
		add(point,size.x,tile,occlude,clearance,size.y/size.x)

func add(point: Vector3, width: float, tile: int, occlude := false, clearance := 0.0, aspect := ASPECT) -> void:
	var delta := point-camera.global_position
	var depth := -camera.global_basis.z.dot(delta)
	if depth<=camera.near or depth>=camera.far or delta.length_squared()>6400 or width<=0:
		return
	var center := camera.unproject_position(point)
	var size := camera.unproject_position(point+camera.global_basis.x*width).x-center.x
	if size<=0:
		return
	var extent := Vector2(1,aspect)*(size*0.5)
	var low := Vector2i((center-extent).floor())
	var rect := Rect2i(low,Vector2i((center+extent).ceil())-low).intersection(screen)
	if not rect.has_area():
		return
	if layers.size()==pool.size():
		pool.append(Layer.new())
	var layer := pool[layers.size()]
	layer.depth = depth
	layer.rect = rect
	layer.center = center
	layer.inverse_size = Vector2(0.5,0.5)/extent
	layer.tile = tile
	layer.test_depth = maxf(camera.near,depth-clearance) if occlude else 0.0
	layer.order = layers.size()
	layers.append(layer)

func _behind(a: Layer, b: Layer) -> bool:
	return a.depth>b.depth if a.depth!=b.depth else a.order<b.order

func draw(batch: ImmediateMesh, material: ShaderMaterial) -> void:
	if layers.is_empty():
		return
	layers.sort_custom(_behind)
	var cells: Dictionary[Vector2i,Array] = {}
	var data := PackedFloat32Array()
	data.resize(layers.size()*8)
	for i in layers.size():
		var layer := layers[i]
		var at := i*8
		data[at] = layer.center.x
		data[at+1] = layer.center.y
		data[at+2] = layer.inverse_size.x
		data[at+3] = layer.inverse_size.y
		data[at+4] = layer.tile
		data[at+5] = layer.test_depth
		var first := layer.rect.position/CELL
		var last := (layer.rect.end-Vector2i.ONE)/CELL
		for y in range(first.y,last.y+1):
			for x in range(first.x,last.x+1):
				var key := Vector2i(x,y)
				if not cells.has(key):
					cells[key] = []
				cells[key].append(i)
				references += 1
	# Each cell starts at an RGBA boundary. UV2 gives its first texel
	# and count. Four sprite references fit in a single texture fetch.
	batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
	for key: Vector2i in cells:
		var list: Array = cells[key]
		var span := Vector2(data.size()>>2,list.size())
		var start := data.size()
		data.resize((start+list.size()+3)&~3)
		for j in list.size():
			data[start+j] = list[j]
		var bounds := Rect2i(key*CELL,Vector2i.ONE*CELL).intersection(screen)
		for uv: Vector2 in UV:
			var pixel := Vector2(bounds.position)+Vector2(bounds.size)*uv
			batch.surface_set_uv(pixel)
			batch.surface_set_uv2(span)
			batch.surface_add_vertex(camera.project_position(pixel,camera.near+1.0))
	batch.surface_end()
	var height := nearest_po2(ceili(float(data.size())/(4*ROW)))
	if texture:
		height = maxi(height,texture.get_height())
	data.resize(4*ROW*height)
	var image := Image.create_from_data(ROW,height,false,Image.FORMAT_RGBAF,data.to_byte_array())
	if texture and texture.get_height()==height:
		texture.update(image)
	else:
		texture = ImageTexture.create_from_image(image)
	material.set_shader_parameter("layers",texture)
