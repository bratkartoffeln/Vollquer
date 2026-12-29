extends RefCounted
## Piebald dairy cattle. Profiles along +X specify the centre height,
## vertical radius and half width of each cross-section in metres.
const Model = preload("model.gd")
const WHITE := Color("e6e2d6")
const BLACK := Color("312f2d")
const BROWN := Color("87503c")
const HOOF := Color("413a34")
const PERIOD := 12.0
const LEGS := [Vector3(-.69,.88,-.24),Vector3(-.69,.88,.24),
		Vector3(.63,.88,-.24),Vector3(.63,.88,.24)]

# Markings are part of the hide. Vary the profile spacing to break up
# the outline of each patch across the spine and flanks.
static func _form(m: Model, rings: Array, colour: Color, pied := false) -> void:
	var previous := PackedVector3Array()
	for i in rings.size():
		var p: Vector4 = rings[i]
		var ring := PackedVector3Array()
		for j in 10:
			var angle := TAU*j/10
			var x := p.x
			if pied and i in [2,3,4,5,6,7]:
				x += .076*sin(angle*2.0+1.6*i)+.029*cos(angle*3.0-1.6*i)
			ring.append(Vector3(x,p.y+p.z*cos(angle),p.w*sin(angle)))
		if i:
			for j in 10:
				var k := (j+1)%10
				var tint := colour
				if pied:
					var light := j in [4,5] or (i==2 and j in [2,3,6]) or \
							(i==3 and j not in [0,8,9]) or (i==4 and j in [0,7,8,9]) or \
							(i==5 and j in [2,3,6]) or (i==7 and j in [1,2,3,6,7,8])
					if (i==2 and j==1) or (i==4 and j in [1,2]) or (i==6 and j in [3,6,7]):
						m.tri(previous[j],previous[k],ring[k],WHITE)
						m.tri(previous[j],ring[k],ring[j],colour)
						continue
					if light:
						tint = WHITE
				m.quad(previous[j],previous[k],ring[k],ring[j],tint)
		if i==0 or i==rings.size()-1:
			for j in range(1,9):
				m.tri(ring[0],ring[j],ring[j+1],colour)
		previous = ring

static func _body(m: Model, hide: Color) -> void:
	_form(m,[Vector4(-1.02,1.15,.22,.21),Vector4(-.90,1.06,.41,.35),
			Vector4(-.64,1,.48,.41),Vector4(-.41,.99,.47,.42),Vector4(-.12,1,.48,.48),
			Vector4(.2,1.02,.47,.46),Vector4(.48,1.04,.43,.39),Vector4(.67,1.07,.42,.36),
			Vector4(.87,1.14,.32,.25)],hide,true)
	m.bar(Vector3(-.99,1.36,0),Vector3(-1.1,.94,-.06),.039,hide)
	m.bar(Vector3(-1.1,.94,-.06),Vector3(-1.09,.49,-.13),.025,WHITE)
	m.cylinder(Vector3(-1.09,.4,-.13),.054,.21,HOOF,6,.034)
	_form(m,[Vector4(-.83,.58,.11,.14),Vector4(-.57,.57,.17,.22),
			Vector4(-.34,.58,.1,.14)],Color("bf907d"))

static func _head(m: Model, hide: Color) -> void:
	_form(m,[Vector4(-.1,-.04,.32,.26),Vector4(.21,.02,.28,.21),
			Vector4(.52,.13,.21,.17),Vector4(.78,.13,.21,.18),
			Vector4(.94,.01,.15,.15)],hide)
	_form(m,[Vector4(.85,-.03,.095,.135),Vector4(.98,-.055,.115,.15),
			Vector4(1.05,-.09,.075,.13)],Color("b38c7c"))
	m.tri(Vector3(.72,.36,-.066),Vector3(.72,.36,.066),Vector3(.96,.16,0),WHITE)
	for s in [-1,1]:
		var ear := Vector3(.56,.28,.36*s)
		m.bar(Vector3(.62,.24,.14*s),ear,.062,hide)
		m.box(ear-Vector3.UP*.05,Vector3(.06,.069,.021),Color("d9a333"))
		m.cylinder(Vector3(.79,.18,.17*s),.029,.026,Color("141211"),6,-1,Basis(Vector3.RIGHT,PI/2))
		m.cylinder(Vector3(1.046,-.06,.073*s),.024,.028,HOOF,6,-1,Basis(Vector3.BACK,PI/2))

static func _leg(m: Model, i: int, hide: Color) -> void:
	var back := i<2
	var joint := Vector3(-.11 if back else .035,-.44,0)
	var ankle := Vector3(-.03,-.74,0)
	m.bar(Vector3.UP*.1,joint*.69,.142 if back else .102,hide,7)
	m.bar(joint*.58,joint,.089,WHITE)
	m.bar(joint,ankle,.062,WHITE)
	m.bar(ankle,Vector3(0,-.8,0),.067,WHITE)
	m.cylinder(Vector3(.017,-.825,0),.087,.11,HOOF,6,.068)

static func graze(m: Model, calf: bool, angle: float) -> void:
	var hide := BROWN if calf else BLACK
	var origin := m.transform
	_body(m,hide)
	m.transform = origin.translated_local(Vector3(.68,1.22,0)).rotated_local(Vector3.BACK,angle)
	_head(m,hide)
	for i in LEGS.size():
		m.transform = origin.translated_local(LEGS[i])
		_leg(m,i,hide)
	m.transform = origin

static func build(herd: Node3D, i: int) -> void:
	var hide := BLACK if i%2 else BROWN
	var body := Model.new()
	_body(body,hide)
	var cow := body.node(herd,"Cow%d"%i)
	var head := Model.new()
	_head(head,hide)
	head.node(cow,"Head",Transform3D(Basis.IDENTITY,Vector3(.68,1.22,0)))
	for j in LEGS.size():
		var leg := Model.new()
		_leg(leg,j,hide)
		leg.node(cow,"Leg%d"%j,Transform3D(Basis.IDENTITY,LEGS[j]))

# Elevation of the ascending bend in the crossing's local coordinates.
# The two paths on the verges use the same grade as the moving herd.
static func crossing_height(x: float, z: float) -> float:
	return z*(-.1-.002*z+.0017*x)

# Alternate banks each cycle, turn around on the verge, then stand still
# until the warning lamps light. A startled animal runs the remaining
# distance to the fence. LAN clients need only its initial event time.
static func cross(cow: Node3D, i: int, time: float, elapsed: float, age: float,
		half_width: float, enabled: bool) -> void:
	var direction := -1 if enabled and floori(time/PERIOD)%2!=0 else 1
	var t := elapsed-i*.78
	var fraction := clampf(t/5,0,1) if enabled else 0.0
	if age>=0 and age<=t and enabled:
		fraction = lerpf(fraction,1.0,smoothstep(0,1.6,age))
	var x := lerpf(-half_width-3.5,half_width+3.5,fraction)*direction
	var z := i*3.1-4.64
	var step := TAU*fraction*9+i
	var gait := smoothstep(0,.07,fraction)*(1-smoothstep(.93,1,fraction))
	var turn := smoothstep(5.1,7.4,t) if enabled else 0.0
	cow.position = Vector3(x,.015+crossing_height(x,z)+.025*gait*absf(sin(step)),z)
	cow.rotation.y = PI*((1 if direction<0 else 0)+turn)
	cow.get_child(0).rotation.z = -.1+.055*gait*sin(step*2)-.82*(1-gait)*(.5+.5*sin(time+i))
	for j in LEGS.size():
		cow.get_child(j+1).rotation.z = .47*gait*sin(step+[0,PI,PI+.44,.44][j])
