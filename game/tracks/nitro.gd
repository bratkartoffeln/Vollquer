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

static func attach(shell: MeshInstance3D, slot: int) -> void:
	if slot==8:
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
		shell.set_meta("stacks",mouths)
	elif slot==3:
		# The original light bar spans X -13..11 and Z 0..4.
		var bar := Node3D.new()
		bar.name = "Beacons"
		shell.add_child(bar)
		for side in [-1,1]:
			var cover := BoxMesh.new()
			cover.size = Vector3(10,4,5)*UNIT
			var color := Color("ff2520") if side<0 else Color("2874ff")
			var lamp := part(bar,cover,Vector3(7*side-1,13,2)*UNIT,color)
			var core := BoxMesh.new()
			core.size = Vector3(4,4.2,5.2)*UNIT
			part(lamp,core,Vector3.ZERO,Color("fff4df") if side<0 else Color("dcfaff"))
		bar.hide()

static func lights(shell: Node3D, active: bool, tick: int) -> void:
	var bar := shell.get_node_or_null("Beacons")
	if not bar:
		return
	bar.visible = active
	if active:
		var left := tick%24<12
		bar.get_child(0).visible = left
		bar.get_child(1).visible = not left
