extends Node3D
## Shared halo pool and paired lenses for Classic traffic at night.
var quad := QuadMesh.new()
var used := 0
var red := _material(Vector3(1,0.035,0.012),1.85)
var white := _material(Vector3(1,0.94,0.76),1.65)

func _material(colour: Vector3, size: float) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("rear_glow.gdshader")
	paint.set_shader_parameter("colour",colour)
	paint.set_shader_parameter("diameter",size)
	paint.set_shader_parameter("intensity",1.15)
	paint.set_shader_parameter("omni",true)
	return paint

func _glow(point: Vector3, material: ShaderMaterial) -> void:
	if used==get_child_count():
		var lamp := MeshInstance3D.new()
		lamp.mesh = quad
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lamp)
	var glow := get_child(used) as MeshInstance3D
	glow.position = point
	glow.material_override = material
	glow.show()
	used += 1

func _pair(centre: Vector3, back: Vector3, width: float, material: ShaderMaterial,
		road_y := NAN) -> Vector4:
	var offset := Vector3.UP.cross(back)*width
	_glow(centre-offset,material)
	_glow(centre+offset,material)
	return Vector4(centre.x,centre.y if is_nan(road_y) else road_y+0.55,centre.z,width)
