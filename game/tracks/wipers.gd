extends MeshInstance3D
## The arm, rubber blade and the cleared sector use one pane-local arc.
const Rig = preload("wiper_mesh.gd")
const Mud = preload("mud_coat.gd")
const CYCLE := 1.24
var rig: Rig
var phase := 0.0
var cleared := 0.0
var elapsed := -1.0
var deposits := Vector4.ZERO

static func attach(shell: MeshInstance3D, model: int, showroom := false) -> void:
	var blades := new()
	blades.name = "Wipers"
	if not shell.mesh.has_meta(&"wiper_mesh"):
		shell.mesh.set_meta(&"wiper_mesh",Rig.new(shell.mesh,model))
	blades.rig = shell.mesh.get_meta(&"wiper_mesh")
	blades.mesh = blades.rig.mesh
	blades.material_override = shell.material_override
	blades.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.add_child(blades)
	if not showroom:
		blades.set_instance_shader_parameter(&"vehicle",true)
		blades.set_instance_shader_parameter(&"paint_texture",true)
		shell.set_instance_shader_parameter(&"front_sweep",blades.rig.front.frame())
		var arc := Vector4(blades.rig.front.start,blades.rig.front.end,0,0)
		if blades.rig.rear:
			shell.set_instance_shader_parameter(&"rear_sweep",blades.rig.rear.frame())
			arc.z = blades.rig.rear.start
			arc.w = blades.rig.rear.end
		shell.set_instance_shader_parameter(&"wiper_arc",arc)

func pose(stroke: float, clean: float) -> void:
	if stroke==phase and clean==cleared:
		return
	var last := floori(phase*Rig.STEPS)
	var frame := stroke*Rig.STEPS
	var next := floori(frame)
	# Pose zero is the parked mesh. Only adjacent shapes carry weight.
	if last!=next:
		for i in [last-1,last]:
			if i>=0 and i<Rig.STEPS:
				set_blend_shape_value(i,0.0)
	if next>0:
		set_blend_shape_value(next-1,1.0-(frame-next))
	if next<Rig.STEPS:
		set_blend_shape_value(next,frame-next)
	phase = stroke
	cleared = clean
	var spacing := -rig.front.stride/rig.front.radius.x
	var split := -rig.rear.stride/rig.rear.radius.x if rig.rear else 0.0
	var shell := get_parent() as MeshInstance3D
	shell.set_instance_shader_parameter(&"wiper_trace",Vector4(cleared,phase,spacing,split))

func advance(road: Mud.Layer, snow: float, ash: float, dt: float) -> void:
	if dt<=0 or not road.previous.is_finite():
		return
	# As in the shader, zero snow leaves frost on the panes after nitro.
	var current := Vector4(road.amount.x,road.amount.y,maxf(0.0,snow),ash)
	var dirty := snow>=0.0 or current!=Vector4.ZERO
	var fresh := current.x>deposits.x or current.y>deposits.y or current.z>deposits.z or ash>deposits.w
	deposits = current
	if elapsed<0:
		if not (fresh or road.raining or road.snowing or road.water>0):
			if not dirty:
				pose(0.0,0.0)
			return
		elapsed = 0.0
	elapsed += dt
	if elapsed>=CYCLE:
		elapsed = -1.0
		pose(0.0,1.0 if dirty else 0.0)
		return
	var stroke := 0.5-0.5*cos(TAU*elapsed/CYCLE)
	pose(stroke,1.0 if elapsed>=CYCLE*0.5 else maxf(cleared,stroke))

static func mirror(source: MeshInstance3D, copy: MeshInstance3D) -> void:
	var driver := source.get_node_or_null("Wipers")
	var other := copy.get_node_or_null("Wipers")
	if driver and other:
		other.pose(driver.phase,driver.cleared)
