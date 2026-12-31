extends RefCounted
## Temporary paint belongs to this viewport's body, never to the fleet
## material or a shared vehicle resource.
const COLOURS := [Color("a5262a"),Color("285848"),Color("b96731"),Color("345984"),Color("b2b6b9")]
const TAG := &"spray_index"
var painted := {}

static func index_at(time: float) -> int:
	return floori(time*0.63)%COLOURS.size()

func _tint(shell: MeshInstance3D, index: int) -> void:
	if not is_instance_valid(shell) or shell.get_meta(TAG,-1)==index:
		return
	var original = shell.material_override
	if original is StandardMaterial3D:
		if index<0:
			shell.material_override = painted[shell]
		else:
			if not painted.has(shell):
				painted[shell] = original
			var paint := original.duplicate() as StandardMaterial3D
			paint.albedo_color = COLOURS[index]
			paint.emission_enabled = true
			paint.emission = COLOURS[index]*0.26
			shell.material_override = paint
	elif original is ShaderMaterial:
		if index<0:
			shell.set_instance_shader_parameter(&"paint_colour",painted[shell])
		else:
			if not painted.has(shell):
				painted[shell] = shell.get_instance_shader_parameter(&"paint_colour")
			shell.set_instance_shader_parameter(&"paint_colour",Color(COLOURS[index],0.25))
	if index<0:
		painted.erase(shell)
		shell.remove_meta(TAG)
	else:
		shell.set_meta(TAG,index)

func apply(shell: MeshInstance3D, at: Vector3, root: Node3D, time: float, done: bool, guest: bool) -> void:
	if not shell:
		return
	var paint := root.get_node("Paint") as Node3D
	var local := paint.transform.inverse()*at
	if not guest and not done and absf(local.x)<7 and absf(local.z)<7 and not shell.has_meta(TAG):
		_tint(shell,index_at(time))
	var tunnel := root.get_node("Wash") as Node3D
	var clean := tunnel.transform.inverse()*at
	var cleaning := absf(clean.x)<7 and absf(clean.z)<6
	if cleaning:
		if shell.has_meta(&"mud_coat"):
			shell.get_meta(&"mud_coat").apply(shell,Vector2.ZERO)
			shell.get_meta(&"mud_coat").clean_tyres()
		if shell.has_meta(&"ash_coat"):
			shell.get_meta(&"ash_coat").apply(shell,0.0)
	if not guest and shell.has_meta(TAG) and (done or cleaning or local.length_squared()>68*68):
		_tint(shell,-1)

func copy(source: MeshInstance3D, target: MeshInstance3D) -> void:
	_tint(target,source.get_meta(TAG,-1))

func restore_all() -> void:
	for shell in painted.keys():
		if is_instance_valid(shell):
			_tint(shell,-1)
	painted.clear()
