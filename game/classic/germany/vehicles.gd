extends RefCounted
## Bodywork is shared by the motorway fleet and the parked scenery batches.
## All dimensions are local metres. The nose points along +Z.
const Model = preload("model.gd")
const AXLE := Basis(Vector3.BACK,PI/2)
const TARMAC := Color("24282d")
const TRIM := Color("444950")
const SILVER := Color("a4a8a6")
const WINDOW := Color("233745")
const HEAD := Color("fff3cf")
const TAIL := Color("c02317")
const AMBER := Color("e1952e")
const ENAMEL := Color("e7e6dd")
enum {ESTATE, TRUCK, MOTORHOME, POLICE, MIXER, VAN, SALOON, HATCH, ROLLER}

static func park(m: Model, p: Vector3, style: int, colour: Color) -> void:
	var pose := m.transform
	var tile := m.tile
	m.transform = pose.translated_local(p)
	m.tile = Model.PAINT
	var paint := colour.lerp(Color("656462"),.21)
	match style:
		TRUCK:
			m.transform = m.transform.scaled_local(Vector3(1,1,10.6/11.8))
			lorry(m,paint,ENAMEL)
		MOTORHOME,VAN:
			_van(m,paint,style==MOTORHOME)
		MIXER:
			_mixer(m,paint)
		_:
			car(m,paint,style)
	m.tile = tile
	m.transform = pose

# An annular sidewall with a tapered shoulder exposes the full rim and
# avoids three overlapping pairs of coplanar caps per wheel.
static func _wheel(m: Model, x: float, z: float, radius: float) -> void:
	var hub := Vector3(x,radius,z)
	var out := Vector3.RIGHT*signf(x)*radius
	var v := Vector3.UP*radius
	for i in range(1,13):
		var u := v
		v = Vector3.UP.rotated(Vector3.RIGHT,TAU*i/12)*radius
		m.quad(hub+u-out*.34,hub+u+out*.24,hub+v+out*.24,hub+v-out*.34,TARMAC)
		m.quad(hub+u+out*.24,hub+u*.88+out*.33,hub+v*.88+out*.33,hub+v+out*.24,TRIM)
		m.quad(hub+u*.88+out*.33,hub+u*.61+out*.33,hub+v*.61+out*.33,hub+v*.88+out*.33,TARMAC)
		m.tri(hub+u*.61+out*.33,hub+v*.61+out*.33,hub+out*.28,SILVER if i%2 else TRIM)
		m.tri(hub+u-out*.34,hub+v-out*.34,hub-out*.34,TARMAC)
	m.cylinder(hub+out*.342,radius*.21,radius*.10,SILVER,6,-1,AXLE)

static func _plate(m: Model, at: Vector3) -> void:
	m.box(at,Vector3(.53,.13,.04),Color("eae8db"))
	m.box(at+Vector3(.225,0,0),Vector3(.065,.13,.05),Color("2451a2"))
	m.box(at+Vector3(-.03,0,0),Vector3(.33,.041,.045),TRIM)

static func _wing(m: Model, s: int, paint: Color) -> void:
	var edge := PackedVector2Array([Vector2(-2.16,.22)])
	for axle in [-1.4,1.4]:
		for i in 9:
			var angle := PI*i/8
			edge.append(Vector2(axle-.395*cos(angle),.22+.51*sin(angle)))
		_wheel(m,s*.806,axle,.331)
	edge.append(Vector2(2.16,.22))
	for i in range(1,edge.size()):
		var a := Vector3(.915*s,edge[i-1].y,edge[i-1].x)
		var b := Vector3(.915*s,edge[i].y,edge[i].x)
		var inset := Vector3(-.25*s,0,0)
		m.quad(a,b,Vector3(.93*s,.79,b.z),Vector3(.93*s,.79,a.z),paint)
		m.quad(a,b,b+inset,a+inset,TARMAC)
	m.quad(Vector3(.93*s,.79,-2.16),Vector3(.93*s,.79,2.16),
			Vector3(.875*s,.89,2.16),Vector3(.875*s,.89,-2.16),paint.lightened(.08))
	m.box(Vector3(.921*s,.29,0),Vector3(.03,.065,1.97),TRIM)

static func car(m: Model, paint: Color, style := ESTATE, lit := false) -> void:
	var saloon := style==SALOON
	var hatch := style==HATCH
	var tail := -1.53 if saloon else -2.16
	var rear := -.88 if saloon else (-1.59 if hatch else -1.85)
	var height := 1.37 if saloon else 1.46
	if hatch:
		m.transform = m.transform.scaled_local(Vector3(.98,1,.91))
	m.box(Vector3(0,.52,0),Vector3(1.34,.59,4.32),TARMAC)
	var front := 1.24
	for end in [-1,1]:
		var sill := front if end>0 else tail
		if end>0 or saloon:
			m.quad(Vector3(-.875,.89,sill),Vector3(.875,.89,sill),
					Vector3(.875,.89,end*2.16),Vector3(-.875,.89,end*2.16),paint)
		m.quad(Vector3(-.875,.89,end*2.16),Vector3(.875,.89,end*2.16),
				Vector3(.795,.81,end*2.29),Vector3(-.795,.81,end*2.29),paint)
		m.quad(Vector3(-.795,.81,end*2.29),Vector3(.795,.81,end*2.29),
				Vector3(.795,.22,end*2.29),Vector3(-.795,.22,end*2.29),paint)
		for s in [-1,1]:
			var a := Vector3(.795*s,.81,end*2.29)
			var b := Vector3(.93*s,.79,end*2.16)
			m.tri(a,b,Vector3(.875*s,.89,end*2.16),paint)
			m.quad(a,b,Vector3(.915*s,.22,end*2.16),Vector3(.795*s,.22,end*2.29),paint)
		m.box(Vector3(0,.38,end*2.282),Vector3(1.67,.105,.076),TRIM)
	m.box(Vector3(0,.65,2.295),Vector3(.71,.2,.04),TARMAC)
	m.box(Vector3(0,.69,2.315),Vector3(.68,.023,.02),SILVER)
	m.box(Vector3(0,.32,2.3),Vector3(.83,.13,.033),TARMAC)
	_plate(m,Vector3(0,.61,-2.295))
	m.tile = Model.GLASS
	for end in [-1,1]:
		var base := front if end>0 else tail
		var roof := .42 if end>0 else rear
		m.quad(Vector3(-.875,.89,base),Vector3(.875,.89,base),
				Vector3(.745,height,roof),Vector3(-.745,height,roof),WINDOW)
	m.tile = Model.PAINT
	for s in [-1,1]:
		_wing(m,s,paint)
		var a := Vector3(.875*s,.89,tail)
		var b := Vector3(.875*s,.89,front)
		var c := Vector3(.745*s,height,.42)
		var d := Vector3(.745*s,height,rear)
		m.panel(a,b,c,d,WINDOW,Model.GLASS,Vector2.ONE)
		m.beam(a,d,.104,paint)
		m.beam(b,c,.085,paint)
		m.beam(a,b,.043,TRIM)
		for p in [.38,.67]:
			m.beam(a.lerp(b,p),d.lerp(c,p),.068,TRIM)
			m.box(a.lerp(b,p)+Vector3(.055*s,-.067,.14),Vector3(.034,.042,.171),TRIM)
		m.quad(d,c,c+Vector3(-.127*s,.046,-.06),d+Vector3(-.127*s,.046,.078),paint)
		if style==ESTATE or style==POLICE:
			m.box(Vector3(.655*s,height+.053,(rear+.42)*.5),Vector3(.04,.053,2.04),TRIM)
		m.box(Vector3(.967*s,.957,.828),Vector3(.23,.115,.155),paint)
		m.box(Vector3(.586*s,.682,2.297),Vector3(.403,.161,.044),Model.glow(HEAD) if lit else HEAD)
		m.box(Vector3(.63*s,.684,-2.298),Vector3(.317,.194,.042),Model.glow(TAIL) if lit else TAIL)
		m.box(Vector3(.63*s,.702,-2.32),Vector3(.26,.044,.018),ENAMEL)
		if style==POLICE:
			m.box(Vector3(.924*s,.62,0),Vector3(.024,.23,4.28),Color("18563d"))
			m.box(Vector3(.486*s,height+.18,-.21),Vector3(.31,.14,.27),Color("245b9a"))
	for end in [-1,1]:
		var z := .42 if end>0 else rear
		var y := .36 if end>0 else rear+.078
		m.quad(Vector3(-.745,height,z),Vector3(.745,height,z),
				Vector3(.618,height+.046,y),Vector3(-.618,height+.046,y),paint)
	m.quad(Vector3(-.618,height+.046,rear+.078),Vector3(.618,height+.046,rear+.078),
			Vector3(.618,height+.046,.36),Vector3(-.618,height+.046,.36),paint)
	if style==POLICE:
		m.box(Vector3(0,height+.105,-.21),Vector3(1.34,.092,.29),TRIM)
		m.box(Vector3(0,height+.184,-.21),Vector3(.658,.14,.27),ENAMEL)

# A rigid three-axle curtainsider. Model the straps, door hinges and
# underride bar on the back, the part seen when catching up to a lorry.
static func lorry(m: Model, cab: Color, canvas: Color, lit := false) -> void:
	m.box(Vector3(0,.84,0),Vector3(1.91,.54,11.37),TRIM)
	m.tile = Model.FABRIC
	m.box(Vector3(0,2.46,-1.33),Vector3(2.5,2.64,9.0),canvas)
	m.tile = Model.PAINT
	m.box(Vector3(0,3.78,-1.33),Vector3(2.55,.1,9.0),canvas.lightened(.23))
	m.box(Vector3(0,2.48,-5.84),Vector3(2.47,2.5,.07),Color("d4d4cf"))
	m.box(Vector3(0,.53,-5.79),Vector3(2.35,.17,.19),SILVER)
	_cab(m,cab,lit)
	for x: int in [-1,1]:
		for z: float in [-4.16,-2.76,4.35]:
			_wheel(m,1.09*x,z,.51)
		m.box(Vector3(1.06*x,.81,.62),Vector3(.36,.67,3.94),SILVER)
		m.box(Vector3(1.25*x,1.11,-1.33),Vector3(.05,.19,9.0),SILVER)
		m.box(Vector3(1.25*x,3.71,-1.33),Vector3(.05,.08,9.0),SILVER)
		for i in 10:
			var z := -5.76+.98*i
			m.box(Vector3(1.256*x,1.44,z),Vector3(.04,.45,.055),TRIM)
			m.box(Vector3(1.26*x,1.39,z),Vector3(.05,.1,.079),SILVER)
			if i%3==0:
				m.box(Vector3(1.27*x,1.09,z),Vector3(.04,.09,.16),Model.glow(AMBER) if lit else AMBER)
		m.box(Vector3(.33*x,2.49,-5.89),Vector3(.049,2.42,.04),TRIM)
		m.box(Vector3(.42*x,1.65,-5.89),Vector3(.29,.09,.05),TRIM)
		m.box(Vector3(1.17*x,2.48,-5.89),Vector3(.07,2.42,.04),TAIL)
		for y: float in [1.53,2.37,3.23]:
			m.box(Vector3(1.08*x,y,-5.89),Vector3(.32,.08,.05),SILVER)
		m.box(Vector3(.94*x,.89,-5.79),Vector3(.53,.25,.13),Model.glow(TAIL) if lit else TAIL)
		m.box(Vector3(1.13*x,.89,-5.83),Vector3(.14,.25,.09),AMBER)
	_plate(m,Vector3(0,.94,-5.71))

static func _cab(m: Model, cab: Color, lit: bool) -> void:
	m.box(Vector3(0,1.45,4.6),Vector3(2.5,1.59,2.49),cab)
	m.box(Vector3(0,.58,5.68),Vector3(2.52,.38,.43),TRIM)
	m.tile = Model.GLASS
	m.box(Vector3(0,2.66,4.7),Vector3(2.45,.94,2.2),WINDOW)
	m.tile = Model.PAINT
	m.box(Vector3(0,2.64,3.68),Vector3(2.5,1.09,.61),cab)
	m.box(Vector3(0,3.15,4.6),Vector3(2.52,.22,2.49),cab)
	m.box(Vector3(0,3.42,4.36),Vector3(2.41,.4,1.98),cab,Basis(Vector3.RIGHT,.23))
	m.box(Vector3(0,3.66,4.34),Vector3(1.18,.06,.88),TRIM,Basis(Vector3.RIGHT,.23))
	m.box(Vector3(0,1.52,5.85),Vector3(1.51,1.16,.06),TARMAC)
	for i in 5:
		m.box(Vector3(0,1.16+.2*i,5.88),Vector3(1.46,.04,.04),SILVER)
	for x: int in [-1,1]:
		m.box(Vector3(1.21*x,2.68,5.78),Vector3(.12,.94,.13),cab)
		m.box(Vector3(1.4*x,2.55,5.65),Vector3(.3,.62,.16),TRIM)
		m.box(Vector3(.95*x,.66,5.9),Vector3(.47,.19,.06),Model.glow(HEAD) if lit else HEAD)

# Shared windscreen and cab for the short panel van and the coachbuilt
# camper. The latter gets an overcab berth, a rooflight and an awning.
static func _van(m: Model, paint: Color, camper: bool) -> void:
	var rear := -3.32 if camper else -2.52
	var middle := (rear+.39)*.5
	var skin := ENAMEL if camper else paint
	var w := 1.12 if camper else .98
	var roof := 2.98 if camper else 2.38
	m.box(Vector3(0,.777,1.22),Vector3(1.94,.991,1.82),skin)
	m.box(Vector3(0,.71,2.25),Vector3(1.94,.76,.72),skin)
	m.box(Vector3(0,.4,2.55),Vector3(1.95,.26,.23),TRIM)
	m.box(Vector3(0,.81,2.62),Vector3(.92,.44,.038),TARMAC)
	m.box(Vector3(0,1.14,2.43),Vector3(1.93,.19,.49),skin,Basis(Vector3.RIGHT,.29))
	m.tile = Model.GLASS
	m.quad(Vector3(-.989,1.27,2.26),Vector3(.989,1.27,2.26),
			Vector3(.989,2.23,1.66),Vector3(-.989,2.23,1.66),WINDOW)
	m.tile = Model.PAINT
	m.box(Vector3(0,2.29,.99),Vector3(1.94,.18,1.41),skin)
	m.box(Vector3(0,.43,middle),Vector3(w*1.94,.35,.39-rear),TRIM)
	m.box(Vector3(0,(roof+.58)*.5,middle),Vector3(w*2,roof-.58,.39-rear),skin)
	for s in [-1,1]:
		for z in [rear+1.02,1.94]:
			_wheel(m,.905*s,z,.376)
		var a := Vector3(.989*s,1.27,2.26)
		var b := Vector3(.989*s,2.23,1.66)
		m.panel(a,b,Vector3(.989*s,2.23,.57),Vector3(.989*s,1.27,.57),WINDOW,Model.GLASS,Vector2.ONE)
		m.beam(a,b,.104,skin)
		m.box(Vector3(.979*s,1.77,.48),Vector3(.097,1.1,.19),skin)
		m.box(Vector3(1.101*s,1.56,1.95),Vector3(.191,.29,.12),TRIM)
		m.box(Vector3(.733*s,.884,2.63),Vector3(.397,.21,.066),HEAD)
		m.box(Vector3((w-.12)*s,.98,rear),Vector3(.16,.63,.067),TAIL)
		m.box(Vector3(w*s,1.12,middle),Vector3(.04,.137,.42-rear),paint.darkened(.24))
		if camper:
			m.box(Vector3(w*s,1.94,-1.59),Vector3(.047,.814,1.68),TRIM)
			m.tile = Model.GLASS
			m.box(Vector3(w*s,1.94,-1.59),Vector3(.072,.712,1.58),WINDOW)
			m.tile = Model.PAINT
	if camper:
		m.box(Vector3(0,2.68,1.1),Vector3(2.22,.603,1.43),skin)
		m.box(Vector3(0,2.617,1.89),Vector3(2.214,.38,.54),skin,Basis(Vector3.RIGHT,.5))
		m.box(Vector3(0,3,-.56),Vector3(.74,.11,.828),SILVER)
		m.box(Vector3(1.16,2.78,middle),Vector3(.114,.147,3.54),TRIM)
		m.box(Vector3(0,1.9,rear),Vector3(1.49,.77,.042),WINDOW)
	else:
		m.box(Vector3(0,1.48,rear),Vector3(.035,1.81,.033),TRIM)
		m.box(Vector3(.19,1.27,rear),Vector3(.26,.061,.045),TRIM)
	_plate(m,Vector3(0,.84,rear-.025))

static func _mixer(m: Model, paint: Color) -> void:
	var pose := m.transform
	m.transform = pose.translated_local(Vector3(0,0,-3.56))
	_cab(m,paint,false)
	m.transform = pose
	m.box(Vector3(0,.844,-1.96),Vector3(2.12,.52,8.1),TRIM)
	for s in [-1,1]:
		for z in [-4.95,-3.61,.79]:
			_wheel(m,1.079*s,z,.51)
		m.box(Vector3(1.189*s,.77,-1.43),Vector3(.29,.64,2.34),SILVER)
		m.beam(Vector3(.79*s,1.06,-5.62),Vector3(.54*s,2.47,-5.48),.269,paint)
		m.box(Vector3(.913*s,.801,-6),Vector3(.496,.21,.083),TAIL)
	var tilt := Basis(Vector3.RIGHT,PI*.56)
	var origin := Vector3(0,2.438,-2.962)
	var rings := [Vector2(-2.39,.69),Vector2(-1.51,1.236),Vector2(-1.29,1.24),
			Vector2(-.33,1.24),Vector2(-.11,1.24),Vector2(.58,1.182),Vector2(2.42,.621)]
	for i in range(1,rings.size()):
		var a: Vector2 = rings[i-1]
		var b: Vector2 = rings[i]
		var center := origin+tilt.y*((a.x+b.x)*.5)
		m.cylinder(center,a.y,b.x-a.x,paint if i in [2,4] else ENAMEL,14,b.y,tilt)
	m.cylinder(Vector3(0,3.28,-5.673),.282,.92,TRIM,8,.694)
	m.beam(Vector3(0,2.85,-5.76),Vector3(.7,1.58,-6.11),.325,SILVER)
	_plate(m,Vector3(0,.842,-6.02))
