extends MultiMeshInstance3D
## Eigen. Each instance bounds an ellipsoid of moving density. The
## renderer is read-only with respect to the original 36 Hz simulation.
enum { TYRE, DUST, SNOW, MIST, STEAM, SOOT, ASH, FUNNEL, SPRAY }
const DAY := [
	Color("b7bec4"),Color("c4a682"),Color("edf6ff"),Color("c1d5d9"),
	Color("e1e9ed"),Color("39383c"),Color("69635f"),Color("a58865"),Color("def6fc")]
const NIGHT := [
	Color("545f75"),Color("68594e"),Color("8095b3"),Color("566b81"),
	Color("768ba6"),Color("191d28"),Color("363441"),Color("534638"),Color("7e9fbd")]
const OPACITY := [0.34,0.31,0.36,0.31,0.37,0.53,0.42,0.39,0.72]
const FLATNESS := [0.76,0.65,0.82,0.64,1.22,1.12,1.03,0.72,0.75]
const LIMIT := 1536
static var noise: ImageTexture3D
var paint := ShaderMaterial.new()
var night := false
var course := 0
var eye: Vector3
var direction: Vector3
var entries: Array[Puff] = []
var pool: Array[Puff] = []
var frustum: Array[Plane] = []
var road: ShaderMaterial

class Puff:
	var pose: Transform3D
	var tint: Color
	var phase: Color
	var depth: float

static func density_field() -> ImageTexture3D:
	if not noise:
		var generator := FastNoiseLite.new()
		generator.seed = 214
		generator.frequency = 0.095
		generator.fractal_octaves = 4
		var field := generator.get_seamless_image_3d(48,48,48)
		noise = ImageTexture3D.new()
		noise.create(field[0].get_format(),48,48,48,false,field)
	return noise

func _init() -> void:
	name = "SmokeVolumes"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box := BoxMesh.new()
	box.size = Vector3.ONE*2
	paint.shader = preload("volume_smoke.gdshader")
	if DisplayServer.get_name()!="headless":
		paint.set_shader_parameter("density_field",density_field())
	paint.render_priority = 0
	box.material = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.use_colors = true
	multimesh.mesh = box
	multimesh.instance_count = 64
	multimesh.visible_instance_count = 0

func setup(index: int, dark: bool, material: ShaderMaterial) -> void:
	course = index
	night = dark
	road = material
	reset()

func reset() -> void:
	entries.clear()
	multimesh.visible_instance_count = 0

func begin(camera: Camera3D) -> void:
	entries.clear()
	eye = camera.global_position
	direction = -camera.global_basis.z
	frustum = camera.get_frustum()

# entries is sorted back to front every frame. Keep the allocation order
# separate so reusing one item can never overwrite another active puff.
func _next_puff() -> Puff:
	if pool.size()==entries.size():
		pool.append(Puff.new())
	return pool[entries.size()]

func surface(code: int) -> int:
	if code%10 not in [1,3,4]:
		return TYRE
	return SNOW if course in [4,5] else DUST

func puff(kind: int, at: Vector3, radius: float, progress: float, origin: Vector3, reach := 80.0) -> void:
	var depth := (at-eye).dot(direction)
	if depth< -2*radius or eye.distance_squared_to(at)>reach*reach or entries.size()>=LIMIT:
		return
	var t := clampf(progress,0,1)
	var strength := (1-smoothstep(0.38,1,t))*lerpf(0.55,1,smoothstep(0,0.12,t))
	if strength<0.005 or radius<=0:
		return
	var size := Vector3(1,FLATNESS[kind],0.92)*radius
	# Lift the densest part of ground dust above the tyre contact.
	if kind in [TYRE,DUST,SNOW,FUNNEL]:
		at.y += size.y*0.32
	# The shader integrates an ellipsoid inside the rotated box.
	var bound := maxf(size.x,size.y)
	for plane in frustum:
		if plane.distance_to(at)>bound:
			return
	var seed_value := fposmod(origin.dot(Vector3(0.27,0.43,0.19)),1.0)
	var item := _next_puff()
	item.pose = Transform3D(Basis(Vector3.UP,seed_value*TAU).scaled_local(size),at)
	item.depth = depth
	item.tint = NIGHT[kind] if night else DAY[kind]
	item.tint.a = strength*OPACITY[kind]
	item.phase = Color(t,seed_value,0,1)
	entries.append(item)

func finish() -> void:
	if entries.is_empty():
		multimesh.visible_instance_count = 0
		return
	entries.sort_custom(func(a: Puff,b: Puff): return a.depth>b.depth)
	if entries.size()>multimesh.instance_count:
		multimesh.instance_count = mini(LIMIT,nearest_po2(entries.size()))
	for i in entries.size():
		var item := entries[i]
		multimesh.set_instance_transform(i,item.pose)
		multimesh.set_instance_custom_data(i,item.tint)
		multimesh.set_instance_color(i,item.phase)
	multimesh.visible_instance_count = entries.size()
	if night and course==0:
		var lightning = road.get_shader_parameter("lightning")
		paint.set_shader_parameter("sky_light",lightning.w if lightning is Vector4 else 0.0)
	var cars := int(road.get_shader_parameter("rear_count")) if night and road.get_shader_parameter("rear_count") else 0
	paint.set_shader_parameter("car_count",cars)
	if cars>0:
		for key in ["headlights","rear_axes","rear_lamps","stunt_back","stunt_right","reverse_lamps"]:
			paint.set_shader_parameter(key,road.get_shader_parameter(key))
	var blasts := int(road.get_shader_parameter("flash_count")) if night and road.get_shader_parameter("flash_count") else 0
	paint.set_shader_parameter("flash_count",blasts)
	if blasts>0:
		paint.set_shader_parameter("blast_lights",road.get_shader_parameter("blast_lights"))
