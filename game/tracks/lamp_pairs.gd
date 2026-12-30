extends Node3D
## Shared halo pool and paired lenses for Classic traffic at night.
# Additive halos need no depth sorting. Allocate one draw per colour
# before the race, including room for the wide bridge and replay views.
class Halos extends MultiMesh:
	var used := 0

var batches: Array[Halos] = []
var red := _material(Vector3(1,0.035,0.012),1.85)
var white := _material(Vector3(1,0.94,0.76),1.65)

func _material(colour: Vector3, size: float) -> Halos:
	var paint := ShaderMaterial.new()
	paint.shader = preload("rear_glow.gdshader")
	paint.set_shader_parameter("colour",colour)
	paint.set_shader_parameter("diameter",size)
	paint.set_shader_parameter("intensity",1.15)
	paint.set_shader_parameter("omni",true)
	var halos := Halos.new()
	halos.transform_format = MultiMesh.TRANSFORM_3D
	var lens := QuadMesh.new()
	lens.material = paint
	halos.mesh = lens
	return halos

func _batch(halos: Halos, capacity: int) -> void:
	halos.instance_count = capacity
	halos.visible_instance_count = 0
	var lamps := MultiMeshInstance3D.new()
	lamps.multimesh = halos
	lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamps.extra_cull_margin = 3.0 # Shader expands the unit quad toward the eye.
	add_child(lamps)
	batches.append(halos)

func _glow(point: Vector3, halos: Halos) -> void:
	halos.set_instance_transform(halos.used,Transform3D(Basis.IDENTITY,point))
	halos.used += 1

func _finish() -> void:
	for halos in batches:
		halos.visible_instance_count = halos.used
		halos.used = 0

func _pair(centre: Vector3, back: Vector3, width: float, material: Halos,
		road_y := NAN) -> Vector4:
	var offset := Vector3.UP.cross(back)*width
	_glow(centre-offset,material)
	_glow(centre+offset,material)
	return Vector4(centre.x,centre.y if is_nan(road_y) else road_y+0.55,centre.z,width)
