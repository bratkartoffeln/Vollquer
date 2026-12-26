extends RefCounted
## Model-space extras. The MSH shells have no vertices above either roof.
const UNIT := 0.045
const ROOF := 32*UNIT

static func part(parent: Node3D, shape: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	model.mesh = shape
	model.material_override = paint
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.position = at
	parent.add_child(model)
	return model

static func pipe(radius: float, height: float) -> CylinderMesh:
	var tube := CylinderMesh.new()
	tube.radial_segments = 8
	tube.rings = 0
	tube.top_radius = radius
	tube.bottom_radius = radius
	tube.height = height
	return tube

static func add_stacks(shell: Node3D) -> PackedVector3Array:
	# A pair of low-poly stacks directly behind the 49-unit wide cab.
	# Their height above the roof is estimated from the vehicle silhouette.
	var mouths := PackedVector3Array()
	for side in [-1,1]:
		var top := Vector3(22*side,45,33)*UNIT
		mouths.append(top)
		part(shell,pipe(0.115,2.25),top-Vector3.UP*1.125,Color("888b90"))
		part(shell,pipe(0.145,1.14),top-Vector3.UP*1.46,Color("555963"))
		part(shell,pipe(0.135,0.12),top-Vector3.UP*0.06,Color("d9dce2"))
		part(shell,pipe(0.098,0.018),top,Color("141318"))
	return mouths

static func attach(shell: MeshInstance3D, slot: int) -> void:
	if slot==8:
		shell.set_meta("stacks",add_stacks(shell))
	elif slot==3:
		var lamp := MeshInstance3D.new()
		lamp.name = "Beacons"
		lamp.mesh = QuadMesh.new()
		lamp.mesh.size = Vector2(1,1.2)*300*UNIT*0.25
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.add_child(lamp)
		lamp.hide()

static func lights(shell: Node3D, active: bool, charge: float, material: ShaderMaterial) -> void:
	var lamp := shell.get_node_or_null("Beacons") as MeshInstance3D
	if not lamp:
		return
	lamp.visible = active
	if active:
		# 0x443b38 selects one of eight rectangles using the 36 Hz boost clock.
		var frame := (roundi((100-charge)/2.5)>>1)&7
		lamp.position = Vector3(-12 if frame<4 else 12,13,2)*UNIT
		lamp.material_override = material
		lamp.set_instance_shader_parameter("beacon_frame",float(frame))
