extends SubViewport
## Three rotating models in the original 320-pixel field of view.
const Cars = preload("menu_cars.gd")
const Nitro = preload("../tracks/nitro.gd")
const REWARDS := [1,6,9,10]
const DURATION := 0.22
var models: Cars
var available: Array[int] = []
var selected := 0
var previous := 0
var direction := 0
var progress := 1.0
var cars: Array[MeshInstance3D] = []
var angles := PackedFloat32Array()
var hd_skin: ImageTexture
var hd := false

func setup() -> void:
	size = Vector2i(320,110)
	own_world_3d = true
	transparent_bg = true
	render_target_update_mode = UPDATE_DISABLED
	models = load("res://assets/menu/showroom.res")
	var lens := Camera3D.new()
	lens.fov = rad_to_deg(2*atan(55.0/182))
	lens.rotation_degrees.x = -27.5
	add_child(lens)
	var shader := Shader.new()
	# Shift each projection centre independently. Reconstruct affine texture
	# coordinates after perspective division, like the menu rasterizer.
	shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D skin : source_color, filter_nearest, repeat_disable;
uniform float shift;
instance uniform vec4 metal : source_color = vec4(0.0);
varying vec3 affine;
void vertex() {
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	p.x += shift * p.w;
	POSITION = p;
	affine = vec3(UV, 1.0) * p.w;
}
void fragment() {
	ALBEDO = metal.a > 0.0 ? metal.rgb : texture(skin, affine.xy / affine.z).rgb;
}
"""
	var skin := load("res://assets/menu/Menucar.png")
	for mesh in models.vehicles:
		var paint := ShaderMaterial.new()
		paint.shader = shader
		paint.set_shader_parameter("skin",skin)
		var car := MeshInstance3D.new()
		car.mesh = mesh
		car.material_override = paint
		car.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		car.visible = false
		add_child(car)
		if cars.size()==8:
			add_exhaust(car)
		cars.append(car)
		angles.append(0)

func add_exhaust(car: MeshInstance3D) -> void:
	# Matching cab corners in Cars.msh and Menucar.msh give (z-23, y+10, -x).
	var mount := Node3D.new()
	mount.name = "Exhaust"
	mount.transform = Transform3D(Basis(Vector3.UP,PI/2).scaled(Vector3.ONE/Nitro.UNIT),Vector3(-23,10,0))
	car.add_child(mount)
	Nitro.add_stacks(mount)
	for part: MeshInstance3D in mount.get_children():
		var paint := part.material_override as StandardMaterial3D
		# Share the truck's projection shift even while the carousel is moving.
		part.material_override = car.material_override
		part.set_instance_shader_parameter("metal",paint.albedo_color)

func choose(model: int, unlocked: int, mirror: bool, all_cars := false) -> int:
	available.clear()
	var rewards := unlocked+int(unlocked==3 and (mirror or models.mirror_complete))
	for id in cars.size():
		if all_cars or REWARDS.find(id)<rewards:
			available.append(id)
	selected = model if model in available else 5
	previous = selected
	progress = 1.0
	direction = 0
	advance(0)
	return selected

func step(by: int) -> int:
	previous = selected
	direction = by
	progress = 0
	selected = available[posmod(available.find(previous)+by,available.size())]
	advance(0)
	return selected

func advance(dt: float) -> void:
	progress = minf(1,progress+dt/DURATION)
	for car in cars:
		car.visible = false
	var center := available.find(selected)
	for offset in range(-2,3):
		var place := offset+direction*(1.0-progress)
		if absf(place)>=2:
			continue
		var id := available[posmod(center+offset,available.size())]
		var car := cars[id]
		car.visible = true
		var zoom := 1.61-absf(place)*0.60
		var speed := 189.47 if id==(previous if progress<1 else selected) else 105.88
		angles[id] = fmod(angles[id]+dt*speed,360)
		car.position = Vector3(0,-int(240/zoom),-ceilf(460/zoom))
		car.basis = Basis(Vector3.UP,-deg_to_rad(angles[id])).scaled(Vector3(222.0/182,1,1))
		car.material_override.set_shader_parameter("shift",(81*place-1)/160)

func badge() -> int:
	return previous if progress<0.5 else selected

func badge_scale() -> float:
	return absf(2*progress-1)

func set_hd(active: bool) -> void:
	if hd==active:
		return
	var skin := load("res://assets/menu/Menucar.png") as Texture2D
	if active and not hd_skin:
		hd_skin = preload("../tracks/hd.gd").fetch("menu/Menucar") as ImageTexture
		if not hd_skin:
			hd_skin = preload("../tracks/hd.gd").enlarge(skin,false)
	hd = active and hd_skin!=null
	for car in cars:
		var paint := car.material_override as ShaderMaterial
		paint.set_shader_parameter("skin",hd_skin if hd else skin)
