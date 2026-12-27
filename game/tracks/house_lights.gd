extends RefCounted
## Canadian atlas. Rectangles enclose the glass on each 64 px facade.
## Within them only the dark glass emits light, preserving painted bars.
const WINDOWS := {
	93: [Rect2i(24,13,14,15)],
	94: [Rect2i(26,14,13,23)],
	108: [Rect2i(13,36,12,11),Rect2i(38,36,12,11)],
	110: [Rect2i(25,3,13,13)],
	111: [Rect2i(25,11,13,23)],
	126: [Rect2i(15,34,12,11),Rect2i(37,34,12,11)],
	128: [Rect2i(25,11,13,23)],
	130: [Rect2i(25,3,13,13)],
	147: [Rect2i(29,25,11,13)],
	150: [Rect2i(29,25,11,13)],
	151: [Rect2i(14,25,11,13),Rect2i(43,25,11,13)],
	153: [Rect2i(24,18,11,13)],
	155: [Rect2i(25,14,13,17)],
	160: [Rect2i(29,25,11,13)],
	161: [Rect2i(20,20,11,13),Rect2i(34,20,11,13)],
	168: [Rect2i(23,15,11,13),Rect2i(37,15,11,13)],
	178: [Rect2i(16,23,8,14),Rect2i(35,23,8,14)]
}
const CELL := 16
const SIDE := 32
const REACH := 9.0
var atlas_size := Vector2(1024,1024)
var windows := WINDOWS
var grid_side := SIDE
var lamps := PackedVector4Array()
var panes: Array[Rect2] = []

func _glass(_id: int, _p: Vector2i, pixel: Color) -> bool:
	return pixel.r8+pixel.g8+pixel.b8<105

func _mask(atlas: Image) -> Image:
	var mask := Image.create_empty(atlas.get_width(),atlas.get_height(),false,Image.FORMAT_RG8)
	for id: int in windows:
		var offset := Vector2i(id%16,id/16)*64
		for rect: Rect2i in windows[id]:
			var area := rect.grow(6).intersection(Rect2i(0,0,64,64))
			for y in range(area.position.y,area.end.y):
				for x in range(area.position.x,area.end.x):
					var p := Vector2i(x,y)
					var at := offset+p
					var pixel := atlas.get_pixelv(at)
					var light := mask.get_pixelv(at)
					if rect.has_point(p) and _glass(id,p,pixel):
						light.r = 0.8+0.2*(y-rect.position.y)/rect.size.y
					var distance := Vector2(p-rect.get_center())/Vector2(rect.size)
					light.g = maxf(light.g,exp(-3.2*distance.length_squared()))
					mask.set_pixelv(at,light)
	mask.generate_mipmaps()
	return mask

# Interpolate the window centre on the triangle that actually covers
# it. Apply reflection after computing the outward-facing wall normal.
func face(tile: Vector2i, pose: Transform3D, points: PackedVector3Array, uv: PackedVector2Array, i: int, max_tilt := 0.3) -> void:
	var id := tile.x+tile.y*16
	if not windows.has(id):
		return
	var edge := points[i+1]-points[i]
	var other := points[i+2]-points[i]
	var normal := pose.basis*edge.cross(other).normalized()
	if absf(normal.y)>max_tilt or normal.length_squared()<0.5:
		return
	var a := uv[i]*atlas_size
	var b := uv[i+1]*atlas_size-a
	var c := uv[i+2]*atlas_size-a
	var det := b.cross(c)
	if absf(det)<0.001:
		return
	for rect: Rect2i in windows[id]:
		var delta := Vector2(tile*64)+Rect2(rect).get_center()-a
		var u := delta.cross(c)/det
		var v := b.cross(delta)/det
		if u< -0.0001 or v< -0.0001 or u+v>1.0001:
			continue
		var point := pose*(points[i]+u*edge+v*other)
		var lamp := Vector4(point.x,point.y,point.z,atan2(normal.z,normal.x))
		if not _duplicate(point):
			lamps.append(lamp)
			panes.append(Rect2(Vector2(tile*64+rect.position),Vector2(rect.size)))

func _duplicate(point: Vector3) -> bool:
	for existing in lamps:
		if point.distance_squared_to(Vector3(existing.x,existing.y,existing.z))<0.01:
			return true
	return false

# Each cell lists only nearby windows. Store count first, then position
# and outward angle followed by the UV rectangle. The shader never scans the entire village.
func _grid() -> Image:
	var cells := {}
	var stride := 1
	for index in lamps.size():
		var lamp := lamps[index]
		var centre := Vector2(lamp.x,lamp.z)
		var first := Vector2i(((centre-Vector2.ONE*REACH)/CELL).floor())
		var last := Vector2i(((centre+Vector2.ONE*REACH)/CELL).floor())
		for y in range(first.y,last.y+1):
			for x in range(first.x,last.x+1):
				var key := Vector2i(x,y)+Vector2i.ONE*(grid_side/2)
				if not Rect2i(0,0,grid_side,grid_side).has_point(key):
					continue
				if not cells.has(key):
					cells[key] = []
				cells[key].append(index)
				stride = maxi(stride,cells[key].size()*2+1)
	var grid := Image.create_empty(grid_side*stride,grid_side,false,Image.FORMAT_RGBAF)
	for key: Vector2i in cells:
		var base := Vector2i(key.x*stride,key.y)
		var list: Array = cells[key]
		grid.set_pixelv(base,Color(list.size(),0,0))
		for i in list.size():
			var lamp := lamps[list[i]]
			var pane := panes[list[i]]
			grid.set_pixel(base.x+2*i+1,key.y,Color(lamp.x,lamp.y,lamp.z,lamp.w))
			grid.set_pixel(base.x+2*i+2,key.y,Color(pane.position.x,pane.position.y,pane.size.x,pane.size.y))
	return grid

func bind(paint: ShaderMaterial) -> void:
	if lamps.is_empty():
		return
	var atlas := paint.get_shader_parameter("atlas") as Texture2D
	var image := atlas.get_image()
	if image.is_compressed() and image.decompress()!=OK:
		return
	paint.set_shader_parameter("window_mask",ImageTexture.create_from_image(_mask(image)))
	paint.set_shader_parameter("window_grid",ImageTexture.create_from_image(_grid()))
	paint.set_shader_parameter("houses",true)
