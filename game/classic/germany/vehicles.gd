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
static func _wheel(m: Model, x: float, z: float, radius: float, wheelbase := 0.0) -> void:
	var start := m.points.size()
	var hub := Vector3(x,radius,z)
	if m.classic:
		m.cylinder(hub,radius,radius*.64,TARMAC,5,-1,AXLE)
		return
	var out := Vector3.RIGHT*signf(x)*radius
	var v := Vector3.UP*radius
	for i in range(1,13):
		var u := v
		v = Vector3.UP.rotated(Vector3.RIGHT,TAU*i/12)*radius
		m.quad(hub+u-out*.34,hub+u+out*.24,hub+v+out*.24,hub+v-out*.34,TARMAC)
		m.quad(hub+u+out*.24,hub+u*.88+out*.33,hub+v*.88+out*.33,hub+v+out*.24,TRIM)
		m.quad(hub+u*.88+out*.33,hub+u*.61+out*.33,hub+v*.61+out*.33,hub+v*.88+out*.33,TARMAC)
		var outer := hub+out*.33
		var inner := hub+out*.28
		m.quad(outer+u*.61,outer+v*.61,inner+v*.51,inner+u*.51,SILVER)
		m.tri(inner+u*.51,inner+v*.51,inner,TRIM if i%2 else SILVER)
		m.tri(hub+u-out*.34,hub+v-out*.34,hub-out*.34,TARMAC)
	m.cylinder(hub+out*.342,radius*.21,radius*.10,SILVER,6,-1,AXLE)

	# Only moving meshes need hub-local coordinates. Negative tags are
	# exclusive to these wheels. Encode the lateral fraction of the
	# wheelbase for the inner and outer steering angles.
	if wheelbase>0:
		var tag := -2.0+x/wheelbase if z>0 else -1.0
		for i in range(start,m.points.size()):
			var offset := m.points[i]-hub
			m.uv[i] = Vector2(offset.y,offset.z)
			m.tags[i] = Vector2(tag,offset.x)

static func _plate(m: Model, at: Vector3) -> void:
	m.box(at,Vector3(.53,.13,.04),Color("eae8db"))
	m.box(at+Vector3(-.232*signf(at.z),0,0),Vector3(.065,.13,.05),Color("2451a2"))
	m.box(at+Vector3(-.03,0,0),Vector3(.33,.041,.045),TRIM)

static func _wing(m: Model, s: int, paint: Color, moving: bool) -> void:
	var edge := PackedVector2Array([Vector2(-2.16,.22)])
	for axle in [-1.4,1.4]:
		for i in 9:
			var angle := PI*i/8
			edge.append(Vector2(axle-.395*cos(angle),.22+.51*sin(angle)))
		_wheel(m,s*.806,axle,.331,2.8 if moving else 0.0)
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

# Pressed door reveals and the belt moulding follow the slight flare of
# the wing. A thin face avoids intersecting the two wheel wells.
static func _doors(m: Model,s: int,paint: Color,split: float) -> void:
	var shade := paint.darkened(.42)
	for z: float in [split,.986]:
		var a := Vector3(.92*s,.31,z)
		var b := Vector3(.935*s,.79,z)
		var c := Vector3(.882*s,.887,z)
		var lip := Vector3.BACK*.015
		m.quad(a,b,b+lip,a+lip,shade)
		m.quad(b,c,c+lip,b+lip,shade)
	var mid := Vector3(.928*s,.53,0)
	var up := Vector3(.001*s,.056,0)
	var extent := Vector3.BACK*1.04
	m.quad(mid-extent,mid+extent,mid+extent+up,mid-extent+up,TRIM)

static func car(m: Model, paint: Color, style := ESTATE, lit := false) -> void:
	var pose := m.transform
	var saloon := style==SALOON
	var hatch := style==HATCH
	var tail := -1.53 if saloon else -2.16
	var rear := -.88 if saloon else (-1.59 if hatch else -1.85)
	var height := 1.37 if saloon else 1.46
	if hatch:
		m.transform = m.transform.scaled_local(Vector3(.98,1,.91))
	m.box(Vector3(0,.52,0),Vector3(1.34,.59,4.32),TARMAC)
	var front := 1.17 if hatch else 1.24
	for end in [-1,1]:
		var sill := front if end>0 else tail
		if end>0 or saloon:
			# Raised centre pressing, with a crease converging on each lamp.
			for side: int in [-1,1]:
				var a := Vector3(.875*side,.89,sill)
				var b := Vector3(.875*side,.89,end*2.16)
				var c := Vector3(.50*side,.912,end*2.16)
				var d := Vector3(.70*side,.964,sill)
				m.quad(a,b,c,d,paint)
				m.quad(d,c,Vector3(0,.923,b.z),Vector3(0,.973,sill),paint.lightened(.035))
				m.tri(Vector3(0,.89,b.z),b,c,paint)
				m.tri(Vector3(0,.89,b.z),c,Vector3(0,.923,b.z),paint)
				m.tri(Vector3(0,.89,a.z),a,d,paint)
				m.tri(Vector3(0,.89,a.z),d,Vector3(0,.973,sill),paint)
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
	for i in 3:
		m.box(Vector3(0,.582+.063*i,2.318),Vector3(.68,.019,.016),SILVER if i==2 else TRIM)
	m.box(Vector3(0,.32,2.3),Vector3(.83,.13,.033),TARMAC)
	_plate(m,Vector3(0,.437,2.33))
	_plate(m,Vector3(0,.61,-2.295))
	m.box(Vector3(0,.752,-2.309),Vector3(.78,.035,.041),paint.darkened(.38))
	m.cylinder(Vector3(-.54,.207,-2.255),.061,.18,TRIM,8,-1,Basis(Vector3.RIGHT,PI*.5))
	m.tile = Model.GLASS
	for end in [-1,1]:
		var base := front if end>0 else tail
		var roof := .42 if end>0 else rear
		m.quad(Vector3(-.875,.89,base),Vector3(.875,.89,base),
				Vector3(.745,height,roof),Vector3(-.745,height,roof),WINDOW)
	m.tile = Model.PAINT
	for s in [-1,1]:
		_wing(m,s,paint,lit)
		_doors(m,s,paint,lerpf(tail,front,.555))
		var a := Vector3(.875*s,.89,tail)
		var b := Vector3(.875*s,.89,front)
		var c := Vector3(.745*s,height,.42)
		var d := Vector3(.745*s,height,rear)
		m.panel(a,b,c,d,WINDOW,Model.GLASS,Vector2.ONE)
		m.beam(a,d,.104,paint)
		m.beam(b,c,.085,paint)
		m.beam(a,b,.043,TRIM)
		for p in [.27,.555] if not saloon else [.49]:
			m.beam(a.lerp(b,p),d.lerp(c,p),.068,TRIM)
		for z: float in [-.907,lerpf(tail,front,.555)+.14]:
			m.box(Vector3(.932*s,.733,z),Vector3(.03,.04,.172),TRIM)
		m.quad(d,c,c+Vector3(-.127*s,.046,-.06),d+Vector3(-.127*s,.046,.078),paint)
		if style==ESTATE or style==POLICE:
			for foot: float in [rear+.2,.19]:
				m.box(Vector3(.632*s,height+.066,foot),Vector3(.067,.10,.138),TRIM)
			m.box(Vector3(.632*s,height+.125,(rear+.39)*.5),Vector3(.045,.044,2.04),TRIM)
		m.beam(Vector3(.854*s,.935,.89),Vector3(.959*s,.985,.854),.059,TRIM)
		m.box(Vector3(.989*s,.99,.851),Vector3(.202,.112,.129),paint)
		m.box(Vector3(.989*s,.99,.785),Vector3(.168,.086,.011),SILVER)
		m.box(Vector3(.766*s,.69,2.311),Vector3(.067,.143,.044),AMBER)
		m.box(Vector3(.586*s,.682,2.297),Vector3(.403,.161,.044),Model.glow(HEAD) if lit else HEAD)
		m.box(Vector3(.63*s,.684,-2.298),Vector3(.317,.194,.042),Model.glow(TAIL) if lit else TAIL)
		m.box(Vector3(.63*s,.702,-2.32),Vector3(.26,.044,.018),ENAMEL)
		if style==POLICE:
			m.box(Vector3(.932*s,.646,0),Vector3(.024,.175,2.02),Color("18563d"))
			m.box(Vector3(.929*s,.71,1.92),Vector3(.024,.111,.451),Color("18563d"))
			m.box(Vector3(.486*s,height+.18,-.21),Vector3(.31,.14,.27),Color("245b9a"))
	for end in [-1,1]:
		var z := .42 if end>0 else rear
		var y := .36 if end>0 else rear+.078
		m.quad(Vector3(-.745,height,z),Vector3(.745,height,z),
				Vector3(.618,height+.046,y),Vector3(-.618,height+.046,y),paint)
	m.quad(Vector3(-.618,height+.046,rear+.078),Vector3(.618,height+.046,rear+.078),
			Vector3(.618,height+.046,.36),Vector3(-.618,height+.046,.36),paint)
	if not saloon:
		m.box(Vector3(0,height+.016,rear-.025),Vector3(1.48,.066,.138),paint)
		m.box(Vector3(0,height+.017,rear-.098),Vector3(.49,.039,.015),TAIL)
		var pivot := Vector3(.16,.929,tail+.039)
		m.beam(pivot,pivot+Vector3(-.571,.043,(rear-tail)*.08),.031,TARMAC)
	if style==POLICE:
		m.box(Vector3(0,height+.105,-.21),Vector3(1.34,.092,.29),TRIM)
		m.box(Vector3(0,height+.184,-.21),Vector3(.658,.14,.27),ENAMEL)

	m.transform = pose

# Low-floor regional bus. The two pairs of glazed leaves face the kerb
# on local -X. Lens positions share the heavy-vehicle lighting rig.
static func coach(m: Model) -> void:
	const BLUE := Color("20628a")
	const AQUA := Color("43b2ad")
	const ROUTE := "38  Raststätte"
	m.tile = Model.PAINT
	m.box(Vector3(0,.72,0),Vector3(1.82,.81,11.44),TRIM)
	m.box(Vector3(0,1.31,0),Vector3(2.54,.32,11.4),ENAMEL)
	m.box(Vector3(0,1.32,0),Vector3(2.55,.105,11.41),AQUA)
	for s: int in [-1,1]:
		var arch := PackedVector2Array([Vector2(-5.7,.32)])
		for axle: float in [-3.14,2.95]:
			_wheel(m,1.09*s,axle,.51,6.09)
			for j in 11:
				var a := PI*j/10
				arch.append(Vector2(axle-.61*cos(a),.32+.79*sin(a)))
		arch.append(Vector2(5.7,.32))
		for j in range(1,arch.size()):
			var a := Vector3(1.266*s,arch[j-1].y,arch[j-1].x)
			var b := Vector3(1.266*s,arch[j].y,arch[j].x)
			var inset := Vector3.LEFT*.36*s
			m.quad(a,b,Vector3(b.x,1.15,b.z),Vector3(a.x,1.15,a.z),BLUE)
			m.quad(a,b,b+inset,a+inset,TARMAC)
		# Continuous dark pillars and radiused roof shoulders.
		var sill := Vector3(1.27*s,1.47,0)
		var eave := Vector3(1.24*s,2.84,0)
		var crown := Vector3(1.08*s,3.04,0)
		var run := Vector3.BACK*5.7
		m.quad(sill-run,sill+run,eave+run,eave-run,TARMAC)
		m.quad(eave-run,eave+run,crown+run,crown-run,ENAMEL)
		var posts := [-5.62,-3.84,-2.14,-.62,.76,2.53,4.14,5.62]
		for j in posts.size()-1:
			var z: float = posts[j]+.05
			var end: float = posts[j+1]-.05
			if s<0 and j in [3,6]:
				for k in 2:
					var leaf := lerpf(z,end,.25+.5*k)
					m.box(Vector3(-1.28,1.48,leaf),Vector3(.044,2.35,.67),TARMAC)
					m.panel(Vector3(-1.309,.53,leaf-.27),Vector3(-1.309,.53,leaf+.27),
							Vector3(-1.309,2.53,leaf+.27),Vector3(-1.309,2.53,leaf-.27),WINDOW,Model.GLASS,Vector2.ONE)
				continue
			m.panel(Vector3(1.277*s,1.55,z),Vector3(1.277*s,1.55,end),
					Vector3(1.25*s,2.68,end),Vector3(1.25*s,2.68,z),WINDOW,Model.GLASS,Vector2.ONE)
		for end in [-1,1]:
			var foot := Vector3(s*1.266,.32,end*5.7)
			var cheek := Vector3(s*1.08,.32,end*5.86)
			var top := Vector3(s*1.08,2.84,end*5.86)
			m.quad(foot,cheek,top,eave+run*end,ENAMEL)
			m.tri(top,eave+run*end,crown+run*end,ENAMEL)
		m.beam(Vector3(1.18*s,2.72,5.71),Vector3(1.48*s,2.62,5.94),.064,TRIM)
		m.box(Vector3(1.48*s,2.39,5.94),Vector3(.23,.48,.12),TARMAC)
		m.box(Vector3(1.48*s,2.39,5.867),Vector3(.18,.4,.024),SILVER)
		m.beam(Vector3(.93*s,1.21,5.887),Vector3(.23*s,1.36,5.887),.038,TARMAC)
		m.box(Vector3(.95*s,.66,5.935),Vector3(.41,.19,.07),Model.glow(HEAD))
		m.box(Vector3(1.05*s,.99,5.93),Vector3(.17,.11,.08),AMBER)
		m.box(Vector3(.94*s,.89,-5.885),Vector3(.22,.37,.05),Model.glow(TAIL))
		m.box(Vector3(1.15*s,.92,-5.87),Vector3(.16,.14,.08),AMBER)
	m.quad(Vector3(-1.08,3.04,-5.7),Vector3(1.08,3.04,-5.7),
			Vector3(1.08,3.04,5.7),Vector3(-1.08,3.04,5.7),ENAMEL)
	for end in [-1,1]:
		m.quad(Vector3(-1.08,2.84,5.86*end),Vector3(1.08,2.84,5.86*end),
				Vector3(1.08,3.04,5.7*end),Vector3(-1.08,3.04,5.7*end),ENAMEL)
		m.box(Vector3(0,.72,5.78*end),Vector3(2.16,.8,.16),BLUE)
		m.panel(Vector3(-1.08,1.12,5.86*end),Vector3(1.08,1.12,5.86*end),
				Vector3(1.08,2.84,5.86*end),Vector3(-1.08,2.84,5.86*end),WINDOW,Model.GLASS,Vector2.ONE)
		m.box(Vector3(0,2.63,5.88*end),Vector3(2.16,.42,.04),TARMAC)
		m.label(Vector3(0,2.63,5.92*end),ROUTE,1.94,.24,Model.glow(AMBER),Basis(Vector3.UP,0 if end>0 else PI))
		_plate(m,Vector3(0,.55,5.89*end))
	for j in 4:
		m.box(Vector3(0,.76+j*.085,-5.88),Vector3(1.46,.048,.04),TARMAC)
	m.box(Vector3(0,3.14,-.74),Vector3(1.83,.22,4.11),SILVER)
	for z: float in [-1.76,.28]:
		m.cylinder(Vector3(0,3.26,z),.58,.04,TRIM,12)
		for j in range(-2,3):
			m.box(Vector3(.18*j,3.29,z),Vector3(.056,.026,1.11),SILVER)
	for z: float in [-4.18,3.55]:
		m.box(Vector3(0,3.09,z),Vector3(1.23,.11,.87),TRIM)
		m.box(Vector3(0,3.16,z),Vector3(1.1,.05,.74),ENAMEL)

# A rigid three-axle curtainsider. Model the straps, door hinges and
# underride bar on the back, the part seen when catching up to a lorry.
static func lorry(m: Model, cab: Color, canvas: Color, lit := false) -> void:
	m.box(Vector3(0,.84,0),Vector3(1.91,.54,11.37),TRIM)
	m.tile = Model.FABRIC
	m.box(Vector3(0,2.46,-1.33),Vector3(2.5,2.64,9.0),canvas)
	m.tile = Model.PAINT
	m.box(Vector3(0,3.78,-1.33),Vector3(2.55,.1,9.0),canvas.lightened(.23))
	# Curtains are tensioned from the lower rail to the roof bows.
	for i in 8:
		m.box(Vector3(0,3.835,-5.24+i*1.12),Vector3(2.48,.017,.042),canvas.lightened(.31))
	m.box(Vector3(0,2.48,-5.84),Vector3(2.47,2.5,.07),Color("d4d4cf"))
	m.box(Vector3(0,.53,-5.79),Vector3(2.35,.17,.19),SILVER)
	_cab(m,cab,lit)
	for x: int in [-1,1]:
		for z: float in [-4.16,-2.76,4.35]:
			_wheel(m,1.09*x,z,.51,7.81 if lit else 0.0)
		m.box(Vector3(1.09*x,.64,-4.76),Vector3(.36,.89,.059),TARMAC)
		m.box(Vector3(1.06*x,.81,.62),Vector3(.36,.67,3.94),SILVER)
		m.box(Vector3(1.25*x,1.11,-1.33),Vector3(.05,.19,9.0),SILVER)
		m.box(Vector3(1.25*x,3.71,-1.33),Vector3(.05,.08,9.0),SILVER)
		for i in 10:
			var z := -5.76+.98*i
			var bottom := Vector3(1.257*x,1.61,z)
			var top := Vector3(1.256*x,3.67,z)
			m.tri(bottom,top,bottom+Vector3(0,.0,.16),canvas.darkened(.14))
			m.box(Vector3(1.256*x,1.44,z),Vector3(.04,.45,.055),TRIM)
			m.box(Vector3(1.26*x,1.39,z),Vector3(.05,.1,.079),SILVER)
			if i%3==0:
				m.box(Vector3(1.27*x,1.09,z),Vector3(.04,.09,.16),Model.glow(AMBER) if lit else AMBER)
		m.box(Vector3(.595*x,3.654,-5.887),Vector3(1.1,.063,.029),TAIL)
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
	# Sloping air deflector and matching cheeks in front of the box body.
	var a := Vector3(1.205,3.245,5.51)
	var b := Vector3(1.205,3.824,3.45)
	m.quad(a,b,Vector3(-b.x,b.y,b.z),Vector3(-a.x,a.y,a.z),cab)
	for x: int in [-1,1]:
		var side := Vector3(x,1,1)
		m.tri(a*side,b*side,Vector3(b.x*x,a.y,b.z),cab)
		m.beam(Vector3(1.2*x,2.87,5.72),Vector3(1.4*x,2.83,5.65),.058,TRIM)
		m.beam(Vector3(.96*x,2.21,5.83),Vector3(.18*x,2.34,5.83),.041,TARMAC)
		m.box(Vector3(1.26*x,1.24,5.29),Vector3(.063,.66,.54),TRIM)
		for y: float in [.93,1.19]:
			m.box(Vector3(1.29*x,y,5.29),Vector3(.076,.056,.54),SILVER)
		m.box(Vector3(.994*x,.979,5.856),Vector3(.384,.098,.048),AMBER)
		m.box(Vector3(1.18*x,2.989,5.84),Vector3(.165,.084,.082),HEAD)
	m.box(Vector3(0,3.068,5.84),Vector3(2.49,.163,.157),TRIM)
	m.box(Vector3(0,3.618,4.34),Vector3(1.18,.06,.88),TRIM,Basis(Vector3.RIGHT,.274))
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
		m.box(Vector3(.98*s,1.14,.795),Vector3(.064,.056,.218),TARMAC)
		m.beam(Vector3(.971*s,1.41,1.88),Vector3(1.10*s,1.45,1.95),.051,TRIM)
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
		for x: float in [-.94,-.52]:
			m.box(Vector3(x,1.71,rear-.099),Vector3(.041,2.55,.047),SILVER)
		for j in 9:
			m.box(Vector3(-.73,.55+.296*j,rear-.1),Vector3(.395,.042,.049),SILVER)
		m.box(Vector3(0,2.68,1.1),Vector3(2.22,.603,1.43),skin)
		m.box(Vector3(0,2.617,1.89),Vector3(2.214,.38,.54),skin,Basis(Vector3.RIGHT,.5))
		m.box(Vector3(0,3,-.56),Vector3(.74,.11,.828),SILVER)
		m.box(Vector3(1.16,2.78,middle),Vector3(.114,.147,3.54),TRIM)
		m.box(Vector3(0,1.9,rear),Vector3(1.49,.77,.042),WINDOW)
	else:
		for j in 6:
			m.box(Vector3(0,roof+.01,rear+.28+j*.445),Vector3(1.67,.022,.063),skin.lightened(.14))
		for s in [-1,1]:
			m.box(Vector3(.966*s,1.78,rear),Vector3(.05,.81,.075),TRIM)
			m.box(Vector3(.417*s,1.794,rear),Vector3(.722,.727,.048),WINDOW)
			m.box(Vector3((w+.005)*s,1.052,-1.73),Vector3(.038,1.44,.023),skin.darkened(.38))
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
	for x: float in [-.95,-.57]:
		m.beam(Vector3(x,.53,-5.93),Vector3(x,3.36,-5.43),.071,SILVER)
	for j in 9:
		m.box(Vector3(-.76,.67+.32*j,-5.905+.056*j),Vector3(.375,.049,.048),SILVER)
	m.cylinder(Vector3(0,3.28,-5.673),.282,.92,TRIM,8,.694)
	m.beam(Vector3(0,2.85,-5.76),Vector3(.7,1.58,-6.11),.325,SILVER)
	_plate(m,Vector3(0,.842,-6.02))
