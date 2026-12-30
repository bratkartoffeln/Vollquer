extends Node3D
## Fire beds use the original terrain. The braziers stand on the two
## terraces beside the stairs and on the ends of the two stone lintels.
const EffectView = preload("effect_view.gd")
const BOWLS := [
	Vector3(-251,-2.69,-13), Vector3(-221,-2.69,-8),
	Vector3(-243,-2.69,-64), Vector3(-214,-2.69,-60),
	Vector3(-248,-0.02,-24), Vector3(-221,-0.02,-20),
	Vector3(-244,0,-52), Vector3(-216,0,-48),
	Vector3(141,19.93,-262), Vector3(156,21.07,-262),
	Vector3(139,21.59,-232), Vector3(154,20.52,-232)
]
var anchors := PackedVector3Array()
var bounds: Array[AABB] = []
var flame := ShaderMaterial.new()

func _part(parent: Node3D, mesh: Mesh, height: float) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position.y = height
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func _stone(bottom: float, top: float, height: float, colour: Color) -> CylinderMesh:
	var stone := CylinderMesh.new()
	stone.radial_segments = 10
	stone.rings = 0
	stone.bottom_radius = bottom
	stone.top_radius = top
	stone.height = height
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour
	stone.material = material
	return stone

func setup(beds: PackedVector3Array, mirrored: bool) -> void:
	anchors = beds.duplicate()
	for p: Vector3 in BOWLS:
		anchors.append(Vector3(-p.x if mirrored else p.x,p.y,p.z))
	flame.shader = preload("forest_fire.gdshader")
	var box := BoxMesh.new()
	box.size = Vector3.ONE*3
	box.material = flame
	var base := _stone(0.68,0.42,0.54,Color("4a3125"))
	var bowl := _stone(0.42,1.02,0.58,Color("885134"))
	var rim := _stone(1.06,1.06,0.13,Color("cd8044"))
	var coals := _stone(0.91,0.91,0.05,Color("a83312"))
	for i in anchors.size():
		var mount := Node3D.new()
		mount.hide()
		add_child(mount)
		var raised := i>=beds.size()
		if raised:
			_part(mount,base,0.22)
			_part(mount,bowl,0.78)
			_part(mount,rim,1.1)
			_part(mount,coals,1.17)
		var size := 0.93 if raised else 1.42
		var fire := _part(mount,box,1.5*size+(1.17 if raised else -0.08))
		fire.scale = Vector3.ONE*size
		fire.set_instance_shader_parameter("phase",i*2.37)
		# Include the pedestal as well as the flame at the frame edge.
		bounds.append((fire.transform*box.get_aabb()).expand(Vector3.DOWN*.05))

func project(view: Transform3D, time: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var planes: Array[Plane] = []
	if camera:
		planes = camera.get_frustum()
	var drawing := false
	for i in anchors.size():
		var mount := get_child(i) as Node3D
		var at := view*anchors[i]
		var box := bounds[i]
		box.position += at
		mount.visible = EffectView.intersects(planes,box)
		if mount.visible:
			mount.position = at
			drawing = true
	if drawing:
		flame.set_shader_parameter("clock",time)
