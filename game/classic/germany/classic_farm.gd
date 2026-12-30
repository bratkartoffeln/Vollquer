extends RefCounted
## Compact Classic shapes in the local coordinates of the existing joints.
## The rigs still drive the lights, wheel steering, loads and animal gait.
const W = preload("workshop.gd")
const M = W.Model
const Tank = preload("tanker.gd")
const Cattle = preload("cattle.gd")
const Hens = preload("hens.gd")
const OCHRE := Color("e6a32c")

static func apply(root: Node3D) -> void:
	_tanker(root.get_node("Tanker"))
	_loader(root.get_node("Loader"))
	_cattle(root.get_node("Herd"))
	_hens(root.get_node("Birds"))

static func _wheel(radius: float,width: float,rim: Color,axis: Basis) -> Mesh:
	var m := M.new()
	m.cylinder(Vector3.ZERO,radius,width,W.INK,8,-1,axis)
	m.cylinder(Vector3.ZERO,radius*.53,width+.05,rim,8,-1,axis)
	m.box(Vector3.ZERO,Vector3(radius*.65,width+.08,radius*.24),W.IRON,axis)
	return m.mesh()

static func _tanker(rig: Node3D) -> void:
	var tractor := rig.get_node("Tractor") as MeshInstance3D
	var trailer := rig.get_node("Trailer") as MeshInstance3D
	var front := _wheel(Tank.FORE,.52,Tank.RIM,W.AXLE)
	var rear := _wheel(Tank.REAR,.66,Tank.RIM,W.AXLE)
	var tandem := _wheel(Tank.TANDEM,.66,Tank.METAL,W.AXLE)
	var m := M.new()
	m.box(Vector3(0,.92,1.49),Vector3(.96,.59,4.09),W.IRON)
	m.box(Vector3(0,.83,4.01),Vector3(1.47,.56,.47),W.IRON)
	m.beam(Tank.HITCH,Vector3(0,.8,0),.24,W.INK)
	m.box(Vector3(0,1.53,2.55),Vector3(1.31,.91,2.6),Tank.GREEN)
	m.box(Vector3(0,1.47,.38),Vector3(1.57,.72,1.99),Tank.GREEN)
	m.tile = M.GLASS
	m.box(Vector3(0,2.46,.32),Vector3(1.68,1.32,1.97),W.GLASS)
	m.tile = M.PAINT
	m.box(Vector3(0,3.2,.29),Vector3(1.98,.2,2.21),Tank.IVORY)
	m.cylinder(Vector3(-.71,3.39,-.39),.104,.19,M.glow(Tank.AMBER),5)
	m.box(Vector3(-.69,2.23,1.69),Vector3(.16,2,.16),W.INK)
	var tank := M.new()
	tank.box(Vector3(0,.92,-.03),Vector3(1.31,.31,5.25),Tank.GREEN)
	tank.cylinder(Vector3(0,1.98,-.13),1,5.35,Color("c4c9c3"),8,-1,W.FACE)
	for z in [-1.77,1.51]:
		tank.cylinder(Vector3(0,1.98,z),1.02,.16,Tank.GREEN,8,-1,W.FACE)
	tank.cylinder(Vector3(0,3,-.86),.4,.19,Tank.GREEN,6)
	tank.box(Vector3(0,.77,-2.77),Vector3(2.5,.27,.25),W.IRON)
	tank.beam(Vector3(0,1.98,-2.75),Vector3(0,.74,-3.3),.24,W.INK)
	for s: int in Tank.SIDES:
		tractor.get_node("Front%d"%s).mesh = front
		tractor.get_node("Rear%d"%s).mesh = rear
		trailer.get_node("Forward%d"%s).mesh = tandem
		trailer.get_node("Aft%d"%s).mesh = tandem
		m.box(Vector3(s*.98,2.08,-.04),Vector3(.72,.12,1.36),Tank.GREEN)
		m.box(Vector3(s*.98,1.9,-.73),Vector3(.64,.31,.14),W.INK)
		m.box(Vector3(s*.95,1.9,-.81),Vector3(.22,.15,.04),M.glow(Tank.LENS))
		m.box(Vector3(s*.44,1.52,3.86),Vector3(.19,.13,.07),M.glow(Tank.IVORY))
		tank.beam(Vector3(s*.53,.92,2.31),Tank.EYE,.18,W.IRON)
		tank.box(Vector3(.90*s,.77,-2.914),Vector3(.25,.16,.046),M.glow(Tank.LENS))
	tractor.mesh = m.mesh()
	trailer.mesh = tank.mesh()

static func _loader(rig: Node3D) -> void:
	var machine := rig.get_node("Machine") as MeshInstance3D
	var tyre := _wheel(.89,.58,OCHRE,W.FACE)
	var m := M.new()
	m.box(Vector3(0,1.1,0),Vector3(3.9,.51,1.23),W.IRON)
	m.box(Vector3(1.33,1.65,0),Vector3(2.58,1.12,1.94),OCHRE)
	m.box(Vector3(-.44,1.61,0),Vector3(2,.65,1.99),OCHRE)
	m.tile = M.GLASS
	m.box(Vector3(-.37,2.72,0),Vector3(1.64,1.61,1.79),W.GLASS)
	m.tile = M.PAINT
	m.box(Vector3(-.37,3.57,0),Vector3(1.94,.15,2.09),OCHRE)
	m.box(Vector3(1.18,2.71,-.6),Vector3(.2,1.29,.2),W.INK)
	m.cylinder(Vector3(.23,3.78,0),.138,.29,W.ORANGE.darkened(.42),5)
	for s: int in Tank.SIDES:
		for axle in ["Front","Rear"]:
			machine.get_node(axle+str(s)).mesh = tyre
		m.box(Vector3(2.64,1.77,.68*s),Vector3(.1,.18,.22),W.CREAM)
		m.box(Vector3(2.62,1.62,.91*s),Vector3(.09,.17,.22),W.RED)
		m.box(Vector3(-1.3,3.52,.82*s),Vector3(.12,.16,.28),W.CREAM)
		m.beam(Vector3(-1,1.77,.72*s),Vector3(-3.43,.88,s),.32,OCHRE)
	machine.mesh = m.mesh()
	var logs := M.new()
	for p: Vector3 in [Vector3(-.38,0,0),Vector3(.38,0,0),Vector3(0,.66,0)]:
		logs.cylinder(p,.38,4.52,W.WOOD,6,-1,W.FACE)
		logs.cylinder(p,.31,4.55,W.OAK,6,-1,W.FACE)
	var bundle := logs.mesh()
	for path in ["Machine/Fork/Timber","Delivered","Supply"]:
		rig.get_node(path).mesh = bundle

static func _cattle(herd: Node3D) -> void:
	var leg := M.new()
	leg.cylinder(Vector3(0,-.31,0),.09,.92,Cattle.WHITE,4,.15)
	leg.box(Vector3(.017,-.825,0),Vector3(.16,.11,.14),Cattle.HOOF)
	var foot := leg.mesh()
	for i in 2:
		var hide := Cattle.BLACK if i else Cattle.BROWN
		var body := M.new()
		# Slant the white band as part of the hide, with no second layer.
		var rump := Vector3(-.95,1.06,0)
		var chest := Vector3(.85,1.06,0)
		var a := Vector3.UP*.49
		for j in range(1,7):
			var b := Vector3.UP.rotated(Vector3.RIGHT,j*TAU/6)*.49
			var p := rump+a+Vector3.RIGHT*(.69+.38*a.y)
			var q := rump+b+Vector3.RIGHT*(.69+.38*b.y)
			var band := Vector3.RIGHT*.56
			body.tri(rump,rump+a,rump+b,hide)
			body.quad(rump+a,rump+b,q,p,hide)
			body.quad(p,q,q+band,p+band,Cattle.WHITE)
			body.quad(p+band,q+band,chest+b,chest+a,hide)
			body.tri(chest,chest+b,chest+a,hide)
			a = b
		body.beam(Vector3(-.92,1.36,0),Vector3(-1.09,.39,-.13),.07,hide)
		var head := M.new()
		head.cylinder(Vector3(.36,.06,0),.28,.85,hide,5,.22,Basis(Vector3.BACK,-PI/2))
		head.box(Vector3(.89,0,0),Vector3(.30,.26,.28),Color("cc9482"))
		for s: int in Tank.SIDES:
			head.tri(Vector3(.56,.28,.39*s),Vector3(.48,.16,.11*s),Vector3(.76,.19,.12*s),hide)
		var trunk := body.mesh()
		var skull := head.mesh()
		for index in [i,i+2]:
			var cow := herd.get_node("Cow%d"%index) as MeshInstance3D
			cow.mesh = trunk
			cow.get_node("Head").mesh = skull
			for j in Cattle.LEGS.size():
				cow.get_node("Leg%d"%j).mesh = foot

static func _hens(flock: Node3D) -> void:
	var leg := M.new()
	leg.beam(Vector3.ZERO,Vector3(0,-.205,.019),.04,Hens.LEGS)
	var foot := leg.mesh()
	for i in Hens.PLUMAGE.size():
		var plumage: Color = Hens.PLUMAGE[i]
		var bird := flock.get_node("Hen%d"%i)
		var body := M.new()
		body.cylinder(Vector3.ZERO,.17,.36,plumage,5,.13,W.FACE)
		body.tri(Vector3(.10,.08,-.15),Vector3(-.10,.08,-.15),Vector3(0,.29,-.38),plumage.darkened(.26))
		var head := M.new()
		head.cylinder(Vector3(0,.13,.06),.1,.32,plumage,5,.09)
		head.cylinder(Vector3(0,.20,.16),.055,.16,Hens.LEGS,4,0,W.FACE)
		head.box(Vector3(0,.32,.06),Vector3(.06,.08,.14),Hens.COMB)
		bird.get_node("Body").mesh = body.mesh()
		bird.get_node("Body/Neck").mesh = head.mesh()
		for s: int in Tank.SIDES:
			bird.get_node("Foot%d"%s).mesh = foot
