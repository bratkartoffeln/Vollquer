extends RefCounted
## +Z runs from the rear axle towards the front ballast. The trailer
## has a separate origin halfway between its two axles.
const M = preload("model.gd")
const GREEN := Color("518436")
const DARK := Color("262a2e")
const TYRE := Color("212123")
const LUG := Color("373738")
const RIM := Color("ba3423")
const METAL := Color("aab1ab")
const TRIM := Color("585d5e")
const IVORY := Color("ecece1")
const AMBER := Color("fa9b14")
const SIDES := [-1,1]
const LENS := Color("c52e22")
const FORE := .78
const REAR := 1.01
const TANDEM := .70
const WHEELBASE := 2.9
const HITCH := Vector3(0,.8,-1.05)
const EYE := Vector3(0,.8,4.8)
const FACE := Basis(Vector3.RIGHT,PI/2)

static func build(parent: Node3D) -> void:
	var tractor := _body().node(parent,"Tractor")
	var tank := _barrel().node(parent,"Trailer")
	for side: int in SIDES:
		var rear := M.new()
		var tandem := M.new()
		var wheel := M.new()
		_tyre(wheel,side,FORE,.52,RIM)
		wheel.node(tractor,"Front%d"%side,Transform3D(Basis.IDENTITY,Vector3(side*.99,FORE,WHEELBASE)))
		_tyre(rear,side,REAR,.66,RIM)
		_tyre(tandem,side,TANDEM,.66,METAL)
		rear.node(tractor,"Rear%d"%side).position = Vector3(side*.98,REAR,0)
		var pair := tandem.node(tank,"Forward%d"%side)
		pair.position = Vector3(side*1.05,TANDEM,.77)
		var back := pair.duplicate() as MeshInstance3D
		back.name = "Aft%d"%side
		back.position.z = -.77
		tank.add_child(back)
	var lamps := M.new()
	lamps.box(Vector3(-1.16,1.9,-.831),Vector3(.17,.13,.057),M.glow(AMBER))
	lamps.box(Vector3(-.57,1.52,3.892),Vector3(.12,.13,.062),M.glow(AMBER))
	lamps.node(tractor,"Signal").hide()
	var flasher := M.new()
	flasher.box(Vector3(-1.18,.75,-2.921),Vector3(.18,.16,.05),M.glow(AMBER))
	flasher.node(tank,"Signal").hide()

static func animate(parent: Node3D,spin: PackedVector3Array,steering: float,blink: bool) -> void:
	var tractor := parent.get_node("Tractor")
	var tank := parent.get_node("Trailer")
	tractor.get_node("Signal").visible = blink
	tank.get_node("Signal").visible = blink
	# Ackermann steering measured at the two front kingpins.
	var curvature := tan(steering)
	for side: int in SIDES:
		var angle := spin[0 if side<0 else 1]
		tractor.get_node("Rear%d"%side).rotation.x = angle.y
		tank.get_node("Forward%d"%side).rotation.x = angle.z
		tank.get_node("Aft%d"%side).rotation.x = angle.z
		var yaw := atan2(WHEELBASE*curvature,WHEELBASE-side*.99*curvature)
		tractor.get_node("Front%d"%side).basis = Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,angle.x)

# Hollow shoulders expose the recessed painted rim. The tread is a
# pair of swept strips around the carcass rather than individual boxes.
static func _tyre(m: M,side: int,r: float,width: float,paint: Color) -> void:
	var hub := Vector3.ZERO
	var out := Vector3.RIGHT*side*width*.5
	var a := Vector3.UP*r
	for i in range(1,25):
		var b := Vector3.UP.rotated(Vector3.RIGHT,TAU*i/24)*r
		var tread := LUG if i%2 else TYRE
		var first := hub+a*.98
		var last := hub+b*.98
		for s: int in SIDES:
			var lip := hub+out*s
			var edge := hub+out*s*.84
			var u := a.rotated(Vector3.RIGHT,-.21)
			var v := b.rotated(Vector3.RIGHT,-.21)
			m.quad(first,last,edge+v,edge+u,tread)
			m.quad(edge+u,edge+v,lip+v*.85,lip+u*.85,TYRE)
			m.quad(lip+u*.85,lip+v*.85,lip+v*.54,lip+u*.54,DARK)
			m.quad(lip+u*.54,lip+v*.54,lip+v*.47,lip+u*.47,METAL)
			m.tri(lip+u*.47,lip+v*.47,lip,paint)
		a = b
	m.bar(hub+out,hub+out*1.14,r*.19,TRIM,8)
	m.bar(hub+out*1.14,hub+out*1.19,r*.12,paint,8)

static func _body() -> M:
	var m := M.new()
	m.box(Vector3(0,.92,1.49),Vector3(.94,.59,4.09),DARK)
	m.box(Vector3(0,.83,4.01),Vector3(1.47,.56,.47),TRIM)
	m.bar(HITCH,Vector3(0,.8,0),.14,DARK)
	m.cylinder(HITCH,.095,.34,METAL)
	# Tapered bonnet with bevelled sides and a strip of upper vents.
	var prev := PackedVector3Array()
	for step: Vector3 in [Vector3(1.08,.7,2.14),Vector3(2.85,.64,2),Vector3(3.69,.62,1.87),Vector3(3.83,.56,1.69)]:
		var p := PackedVector3Array()
		for s: int in SIDES:
			p.append_array([Vector3(s*step.y*.77,1.05,step.x),Vector3(s*step.y,step.z-.31,step.x),
					Vector3(s*step.y,step.z-.14,step.x),Vector3(s*step.y*.79,step.z,step.x)])
		if not prev.is_empty():
			for j in [0,1,2,4,5,6]:
				m.quad(prev[j],prev[j+1],p[j+1],p[j],DARK if j%4==1 else GREEN)
			m.quad(prev[3],prev[7],p[7],p[3],GREEN)
		prev = p
	m.quad(prev[0],prev[4],prev[7],prev[3],DARK)
	for i in 4:
		m.box(Vector3(0,1.16+i*.106,3.845),Vector3(.79,.034,.02),TRIM)
	# Wraparound glass with a raked windshield and narrow door pillars.
	m.box(Vector3(0,1.47,.38),Vector3(1.57,.72,1.99),GREEN)
	for s: int in SIDES:
		var a := Vector3(s*.87,1.79,-.67)
		var b := Vector3(s*.81,3.11,-.63)
		var c := Vector3(s*.82,3.11,1.21)
		var d := Vector3(s*.85,1.79,1.49)
		m.tile = M.GLASS
		m.quad(a,b,c,d,Color("284454"))
		m.tile = M.PAINT
		m.beam(a,b,.092,DARK)
		m.beam(c,d,.092,DARK)
		m.beam(Vector3(.867*s,1.81,.32),Vector3(.83*s,3.11,.32),.055,DARK)
		m.beam(c,Vector3(1.34*s,3.08,1.22),.05,DARK)
		m.box(Vector3(1.34*s,2.91,1.22),Vector3(.19,.42,.12),DARK)
		m.box(Vector3(1.34*s,2.91,1.15),Vector3(.16,.36,.03),METAL)
		m.tile = M.GLASS
		var flip := Vector3(-1,1,1)
		if s<0:
			m.quad(a,b,b*flip,a*flip,Color("274152"))
		else:
			m.quad(c,d,d*flip,c*flip,Color("365664"))
		m.tile = M.PAINT
		m.box(Vector3(s*.98,2.08,-.04),Vector3(.72,.12,1.36),GREEN)
		m.box(Vector3(s*.98,1.9,-.73),Vector3(.64,.31,.14),DARK)
		m.box(Vector3(s*.95,1.9,-.81),Vector3(.22,.15,.04),M.glow(LENS))
		m.box(Vector3(s*.44,1.52,3.86),Vector3(.19,.13,.07),M.glow(IVORY))
		m.box(Vector3(s*.56,3.12,1.39),Vector3(.34,.1,.07),IVORY)
		for j in 3:
			m.box(Vector3(s*(1.1-.08*j),.51+j*.28,1.46),Vector3(.27,.068,.62),TRIM)
	m.box(Vector3(0,3.1,.29),Vector3(1.98,.14,2.21),DARK)
	m.box(Vector3(0,3.22,.29),Vector3(1.93,.15,2.16),IVORY)
	m.cylinder(Vector3(-.71,3.39,-.39),.104,.19,M.glow(AMBER),8)
	m.bar(Vector3(-.74,1.21,1.64),Vector3(-.74,3.15,1.64),.09,DARK,8)
	m.bar(Vector3(-.74,3.15,1.64),Vector3(-.74,3.31,1.54),.075,DARK,8)
	return m

# Galvanised shell with dished ends and a tubular suction line.
static func _barrel() -> M:
	var m := M.new()
	var center := Vector3(0,1.98,-.21)
	m.tile = M.STEEL
	var section := PackedVector3Array()
	for profile: Vector2 in [Vector2(-2.87,.12),Vector2(-2.79,.58),Vector2(-2.61,.91),
			Vector2(-2.41,.99),Vector2(2.08,.99),Vector2(2.36,.91),Vector2(2.54,.58),Vector2(2.62,.12)]:
		var next := PackedVector3Array()
		for j in 16:
			var spoke := Vector3.UP.rotated(Vector3.BACK,TAU*j/16)
			next.append(Vector3(0,center.y,profile.x)+spoke*profile.y)
		if not section.is_empty():
			for j in 16:
				m.quad(section[j-1],section[j],next[j],next[j-1],Color("c4c9c3"))
		section = next
	m.tile = M.PAINT
	for z in [-2.18,-.21,1.81]:
		var origin := Vector3(0,center.y,z)
		var a := Vector3.UP*1.012
		for i in range(1,17):
			var b := Vector3.UP.rotated(Vector3.BACK,TAU*i/16)*1.012
			var band := Vector3.BACK*.07
			m.quad(origin+a-band,origin+a+band,origin+b+band,origin+b-band,GREEN)
			a = b
	m.cylinder(Vector3(0,2.994,-.86),.36,.17,GREEN,12)
	m.cylinder(Vector3(0,3.105,-.86),.41,.064,TRIM,12)
	for z in [-.77,.77]:
		m.bar(Vector3(-1.04,.7,z),Vector3(1.04,.7,z),.14,DARK)
	for s: int in SIDES:
		m.box(Vector3(s*.53,.92,-.03),Vector3(.22,.31,5.25),GREEN)
		m.beam(Vector3(s*.53,.92,2.31),EYE,.18,TRIM)
		m.box(Vector3(s*1.09,1.49,0),Vector3(.64,.093,2.56),TRIM)
		for end: int in SIDES:
			m.box(Vector3(1.09*s,1.33,1.47*end),Vector3(.64,.09,.55),TRIM,Basis(Vector3.RIGHT,end*.67))
		m.box(Vector3(.99*s,.77,-2.83),Vector3(.52,.25,.13),DARK)
		m.box(Vector3(.90*s,.77,-2.914),Vector3(.25,.16,.046),M.glow(LENS))
		m.box(Vector3(.95*s,1.94,-2.62),Vector3(.39,.82,.057),IVORY)
		for row in 3:
			var c := Vector3(.95*s,1.69+.25*row,-2.66)
			m.quad(c+Vector3(-.19*s,.13,0),c+Vector3(-.19*s,.02,0),
					c+Vector3(.19*s,-.13,0),c+Vector3(.19*s,-.02,0),LENS)
		# Support the corner reflectors behind the shoulder of the tank.
		m.beam(Vector3(.51*s,1.01,-2.44),Vector3(.99*s,1.98,-2.56),.09,TRIM)
	m.box(Vector3(0,.74,-2.78),Vector3(2.34,.14,.12),METAL)
	m.bar(Vector3(0,1.98,2.53),Vector3(0,1.98,2.69),.23,GREEN,10)
	m.bar(Vector3(0,1.98,2.67),Vector3(0,1.2,2.92),.109,DARK)
	m.cylinder(Vector3(0,1.11,2.94),.27,.53,GREEN,9)
	m.bar(Vector3(0,1.06,2.96),Vector3(0,.79,4.59),.075,Color("d9a32d"))
	m.cylinder(EYE,.137,.09,DARK,8)
	m.bar(Vector3(0,1.98,-2.75),Vector3(0,1.98,-2.96),.2,GREEN,10)
	m.bar(Vector3(0,1.98,-2.96),Vector3(0,.74,-3.3),.12,DARK,8)
	m.box(Vector3(0,.73,-3.31),Vector3(.43,.11,.25),METAL)
	m.bar(Vector3(1.08,1.91,-2.27),Vector3(1.08,1.91,2.22),.09,DARK,8)
	for z in [-2.21,.1,2.17]:
		m.bar(Vector3(.86,1.9,z),Vector3(1.16,1.9,z),.075,TRIM)
		m.bar(Vector3(1.08,1.91,z-.046),Vector3(1.08,1.91,z+.046),.11,METAL)
	for z in [-2.25,-1.78]:
		m.bar(Vector3(-1.11,.63,z),Vector3(-1.11,2.69,z),.045,METAL)
		m.bar(Vector3(-1.11,2.69,z),Vector3(-.59,2.69,z),.045,METAL)
	for i in 6:
		m.beam(Vector3(-1.11,.74+i*.345,-2.25),Vector3(-1.11,.74+i*.345,-1.78),.063,METAL)
	return m
