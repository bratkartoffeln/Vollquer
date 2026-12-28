extends RefCounted
## Cape Thor. Locate the hot pixels inside each mapped triangle, then
## combine them in small spatial cells for the existing light grid.
const Level = preload("level.gd")
const Windows = preload("town_windows.gd")
const FLOWS := [8,36,37,70,71,84,85,226]
const HEAT := 21
var crater: Vector3
var atlas: Image
var cells := {}
var balls: Array[Level.Moving] = []

func _init(level: Level) -> void:
	crater = Vector3(-82.6 if level.reflected else 82.6,13.8,-82.5)
	var texture: Texture2D = level.paint.get_shader_parameter("atlas")
	atlas = texture.get_image()
	if atlas.is_compressed():
		atlas.decompress()
	for actor in level.actors:
		if actor.rolling_rock:
			balls.append(actor)

func face(id: int, pose: Transform3D, points: PackedVector3Array, uv: PackedVector2Array, i: int) -> void:
	if id not in FLOWS:
		return
	var a := pose*points[i]
	var b := pose*points[i+1]-a
	var c := pose*points[i+2]-a
	if b.cross(c).length_squared()<0.0001:
		return
	var size := Vector2(atlas.get_size())
	var base := uv[i]*size
	var du := (uv[i+1]-uv[i])*size
	var dv := (uv[i+2]-uv[i])*size
	var steps := maxi(1,ceili(maxf(du.length(),dv.length())))
	for x in steps+1:
		var u := float(x)/steps
		for y in steps+1-x:
			var v := float(y)/steps
			var pixel := atlas.get_pixelv(Vector2i(base+du*u+dv*v))
			if pixel.r8<75 or pixel.b8>20 or pixel.r8-pixel.g8<29:
				continue
			var p := a+b*u+c*v
			var key := Vector3i((p/4.0).round())
			var sum: Vector4 = cells.get(key,Vector4.ZERO)
			cells[key] = sum+Vector4(p.x,p.y,p.z,1)

func bind(houses: Windows, paint: ShaderMaterial) -> void:
	for sum: Vector4 in cells.values():
		houses.radial(Vector3(sum.x,sum.y,sum.z)/sum.w+Vector3.UP*0.35,HEAT)
	atlas = null
	cells.clear()
	paint.set_shader_parameter("volcano",true)

func project(level: Level, view: Transform3D) -> PackedVector4Array:
	var lights := PackedVector4Array()
	for ball in balls:
		if ball.is_visible_in_tree():
			var p := view*ball.get_global_transform_interpolated().origin
			lights.append(Vector4(p.x,p.y,p.z,1))
	lights.resize(2)
	level.paint.set_shader_parameter("lava_balls",lights)
	level.paint.set_shader_parameter("crater",view*crater)
	level.paint.set_shader_parameter("lava_time",level.clock)
	return lights
