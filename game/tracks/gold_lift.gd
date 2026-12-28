extends RefCounted
const Level = preload("level.gd")
## Guide points on the original cable, including sag between pylons.
const END_MARGIN := 2.0
const SPACING := 38.0
const CABLE := [
	Vector3(-43.29,7.665,-88.515),Vector3(-37.035,6.72,-86.04),
	Vector3(-29.655,6.216,-83.115),Vector3(-22.005,6.153,-80.505),
	Vector3(-14.4,6.342,-77.715),Vector3(-6.93,6.573,-74.655),
	Vector3(2.61,6.216,-72.585),Vector3(12.6,6.069,-70.335),
	Vector3(22.815,6.027,-67.95),Vector3(32.85,6.531,-65.97),
	Vector3(42.75,7.245,-63.54),Vector3(54.9,6.594,-62.055),
	Vector3(65.97,6.174,-60.885),Vector3(77.085,5.922,-59.805),
	Vector3(88.425,6.027,-58.41),Vector3(100.395,6.342,-56.925),
	Vector3(112.545,5.796,-56.925),Vector3(124.83,5.649,-56.925),
	Vector3(137.115,5.838,-56.925)
]
# Hook positions and headings of the four buckets baked into the terrain.
const HOOKS := [
	Vector4(-30.735,6.321,-83.475,0.30),Vector4(5.76,6.132,-71.73,0.25),
	Vector4(48.825,6.888,-63.09,0.12),Vector4(79.83,5.964,-59.175,0.10)
]
var cable := Curve3D.new()
var hooks := PackedVector4Array()
var targets := PackedVector4Array()
var train: Node3D

func _init(level: Level) -> void:
	var sign_x := -1.0 if level.reflected else 1.0
	for p: Vector3 in CABLE:
		cable.add_point(Vector3(sign_x*p.x,p.y,p.z))
	for h: Vector4 in HOOKS:
		hooks.append(Vector4(sign_x*h.x,h.y,h.z,PI-h.w if level.reflected else h.w))
	for actor in level.actors:
		if actor.kind==300 and actor.bounds.size.z<3:
			train = actor
	level.paint.set_shader_parameter("ore_hooks",hooks)
	targets.resize(hooks.size())
	move(level.paint,level.clock)
	level.paint.set_shader_parameter("gold_rush",true)

func move(paint: ShaderMaterial, time: float) -> void:
	# One cable. All buckets reverse together, slowing at either end.
	var travel := cable.get_baked_length()-2*END_MARGIN-SPACING*(hooks.size()-1)
	var offset := END_MARGIN+travel*0.5*(1.0-cos(TAU*time/36.0))
	for i in hooks.size():
		var d := offset+SPACING*i
		var p := cable.sample_baked(d)
		var axis := cable.sample_baked(d+1)-cable.sample_baked(d-1)
		targets[i] = Vector4(p.x,p.y,p.z,atan2(axis.z,axis.x)-hooks[i].w)
	paint.set_shader_parameter("ore_targets",targets)

# Only the night pass needs lights. Use the exact poses sent to the mesh.
func project(paint: ShaderMaterial, view: Transform3D) -> PackedVector3Array:
	var lights := PackedVector3Array()
	for target in targets:
		lights.append(view*Vector3(target.x,target.y-0.76,target.z))
	if train and train.is_visible_in_tree():
		var pose := train.get_global_transform_interpolated()
		pose.origin = view*pose.origin
		pose = pose*(train.get_child(0) as Node3D).transform
		for x in [-2.655,-0.045,2.61]:
			lights.append(pose*Vector3(x,0.62,0.0225))
	var lamps := PackedVector4Array()
	for p in lights:
		lamps.append(Vector4(p.x,p.y,p.z,1))
	lamps.resize(7)
	paint.set_shader_parameter("ore_lights",lamps)
	return lights
