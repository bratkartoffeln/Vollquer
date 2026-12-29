extends "village.gd"
## A 38 through the Harz foothills, rest area, construction and last ramp.
const Highway = preload("highway.gd")
const SIGN_BLUE := Color("125392")

func build() -> void:
	for d: int in [8,256,346,483]:
		at(d,0,0,0,false)
		_gantry(d)
	for d in range(0,548,4):
		var w: float = course.width(d)*.5
		if d in [76,228,372,500]:
			at(d,w+1.25,0,0,false)
			m.box(Vector3.UP*1.1,Vector3(.66,2.4,.62),ORANGE)
			plaque(Vector3(0,2.32,.37),"SOS",1.24,.68,ORANGE,INK)
			m.box(Vector3(0,1.23,.33),Vector3(.38,.57,.11),INK)
		if d<116 or d>=400 and d<452:
			_sound_barrier(d,-w-Highway.MEDIAN-Highway.HALF-1.6)
			if d<116:
				_sound_barrier(d,w+2.6)
			elif d>=412:
				_sound_barrier(d,w+5.8)
		if d%48==0 and d>65 and d<492 and d!=288:
			at(d,-w-.73,0,0,false)
			m.cylinder(Vector3.UP*4,.14,9,SLATE,6,.1)
			for s: int in SIDES:
				m.beam(Vector3.UP*8.21,Vector3(s*2.15,9.3,0),.18,IRON)
				m.box(Vector3(s*2.2,9.3,0),Vector3(1.43,.25,.49),M.glow(BULB))
		if d in [116,280,396]:
			batch("Motorway_%d" % d)
	# Support the overpass at both abutments, outside the hard shoulders.
	for side: int in SIDES:
		var crossing: Transform3D = course.frame(6005 if side>0 else 5937)
		var high := crossing.origin.y/Y-2.05
		m.transform = Transform3D(crossing.basis*Basis.from_scale(Vector3(1,Y,1)),crossing.origin.slide(Vector3.UP))
		m.tile = M.STONE
		for s: int in SIDES:
			m.cylinder(Vector3(s*3.86,high*.5-1,0),.92,high+2,Color("968f86"),8,1.18)
		m.box(Vector3.UP*high,Vector3(13.4,1.21,2.84),Color("b1aba0"))
	batch("Overpass")
	for d in [116,316]:
		_cornfield(d)
		batch("Farmland_%d" % d)
	_rest()
	batch("Autobahn")
	_site()
	batch("Construction")
	# Curve markers on the final entry ramp. Mesh arrows also reverse
	# correctly when the championship runs the mirrored layout.
	for d in [6004,6016,6028,6705,6719,6735]:
		at(d,-course.width(d)*.5-2.14,.77,0,false)
		m.box(Vector3.UP*.56,Vector3(.19,4.24,.21),IRON)
		m.box(Vector3.UP*2.6,Vector3(3.9,1.84,.19),WHITE)
		for i in 3:
			for s: int in SIDES:
				m.beam(Vector3(i*1.15-1.47,2.6+s*.68,.15),Vector3(i*1.15-.84,2.6,.15),.37,RED)
	batch("Exit")

# Earth-coloured concrete plinth, ribbed sound absorbers and steel cap.
func _sound_barrier(d: int,offset: float) -> void:
	var a: Transform3D = course.frame(d)
	var b: Transform3D = course.frame(d+4)
	var p := a.origin+a.basis.x*offset
	var q := b.origin+b.basis.x*offset
	m.transform = Transform3D.IDENTITY
	var y := Vector3.UP*Y
	m.panel(p-y*1.7,q-y*1.7,q+y*.74,p+y*.74,Color("9c9991"),M.STONE,Vector2(2,1))
	for i in 3:
		var low := y*(.74+i*1.27)
		var high := low+y*1.27
		var tint: Color = [Color("415e55"),Color("55766c"),Color("709080")][i]
		m.panel(p+low,q+low,q+high,p+high,tint,M.STEEL,Vector2(2,1))
	m.tile = M.STEEL
	m.box(p+y*1.71,Vector3(.34,5.92*Y,.27),STEEL,a.basis)
	m.beam(p+y*4.58,q+y*4.58,.22,STEEL)

func _gantry(d: int) -> void:
	var w: float = course.width(d)*.5+.72
	m.tile = M.STEEL
	for s: int in SIDES:
		m.box(Vector3(s*w,3.72,0),Vector3(.41,8.24,.51),STEEL)
		m.box(Vector3(s*w,.27,0),Vector3(.75,1.36,.97),STONE)
		m.beam(Vector3(s*w,5.2,0),Vector3(s*(w-3),7.4,0),.34,SLATE)
	for j in 9:
		var step := w*2/9
		m.beam(Vector3(-w+j*step,7,0),Vector3(-w+(j+1)*step,8.17,0),.19,STEEL)
	for y in [7,8.17]:
		m.box(Vector3(0,y,0),Vector3(w*2+.38,.22,.48),IRON)
	m.tile = M.PAINT
	if d==483:
		_panel(Vector3(0,7.88,.38),"STOLBERG",10.8,2.83)
		for side: int in SIDES:
			_arrow(Vector3(6.75*side,7.85,.44),.49)
		return
	var left := Vector3(-4.65,8.37,.38)
	_panel(left,"HALLE",10.47,3.09)
	var right := Vector3(5.41,8.37,.38)
	_panel(right,"SÜDHARZ",8.6,3.09)
	for lane in 3:
		_arrow(Vector3(Highway.lane(lane),5.97,.41),.65 if lane==2 and d==346 else 0.0)
	# German motorway number shield with the two characteristic tips.
	var shield := left+Vector3(0,2.57,.14)
	for i in 2:
		var w2 := 2.12-.19*i
		var c := shield+Vector3.BACK*.06*i
		var fill := WHITE if not i else SIGN_BLUE
		m.box(c,Vector3(w2*2,w2*.77,.07),fill)
		for side: int in SIDES:
			var u := c+Vector3(0,w2*.38*side,.035)
			m.tri(u-Vector3.RIGHT*w2,u+Vector3.RIGHT*w2,u+Vector3.UP*(w2*.22*side),fill)
	m.label(shield+Vector3.BACK*.12,"38",1.94,1.27,WHITE)
	_panel(right+Vector3(0,2.59,0),"600 M" if d==8 else ("200 M" if d==256 else "AUSFAHRT"),7.51,1.63)
	if d==8:
		for s: int in SIDES:
			for row in 2:
				for i in 4:
					m.box(Vector3(s*(9.42+i*.52),10.02+row*.53,.12),Vector3(.53,.54,.28),WHITE if (i+row)%2 else INK)

func _panel(p: Vector3,text: String,w: float,h: float) -> void:
	m.box(p,Vector3(w+.24,h+.24,.22),WHITE)
	m.box(p+Vector3.BACK*.14,Vector3(w,h,.10),SIGN_BLUE)
	var width := minf(w*.83,text.length()*h*.44)
	m.label(p+Vector3.BACK*.21,text,width,h*.56,M.glow(WHITE))

func _arrow(p: Vector3,angle: float) -> void:
	var rot := Basis(Vector3.BACK,angle)
	m.box(p,Vector3(1.95,1.95,.16),SIGN_BLUE)
	p += Vector3.BACK*.13
	m.box(p+rot.y*.23,Vector3(.24,1.07,.06),WHITE,rot)
	for s: int in SIDES:
		m.beam(p+rot.x*.54*s-rot.y*.16,p-rot.y*.73,.24,WHITE)

func _cornfield(start: int) -> void:
	# Rows follow the ground on the edge of the embankment.
	m.transform = Transform3D.IDENTITY
	var gate := 134 if start==116 else 350
	for d in range(start,gate,4):
		var a: Transform3D = course.frame(d)
		var b: Transform3D = course.frame(d+4)
		var near := Vector3.ZERO
		var far := Vector3.ZERO
		for x in range(13,40,2):
			var p := a*Vector3(x,0,0)
			var q := b*Vector3(x,0,0)
			p.y = land.ground(p)+Y*.62
			q.y = land.ground(q)+Y*.62
			if x==13:
				m.tile = M.BARK
				m.box(p,Vector3(.21,3.1*Y,.22),BEAM,a.basis)
				m.beam(p+Vector3.UP*.23,q+Vector3.UP*.23,.17,OAK)
				m.quad(p,q,q-Vector3.UP,p-Vector3.UP,GRASS)
			else:
				var tint := Color("bca055") if x%4==1 else Color("ccaf62")
				m.panel(near,p,q,far,tint,M.STRAW,Vector2(.6,1))
			near = p
			far = q
	m.tile = M.PAINT

func _rest() -> void:
	at(163,34,0)
	m.tile = M.ASPHALT
	m.box(Vector3.DOWN*.86,Vector3(37,1.71,74),Color("787575"))
	m.tile = M.STEEL
	for s: int in SIDES:
		for j in 3:
			var p := Vector3(s*5.7,0,j*6)
			m.box(p+Vector3.UP*3,Vector3(.49,6.7,.49),RED)
			m.box(p+Vector3.UP*1.21,Vector3(1.61,2.5,1.43),WHITE)
			m.box(p+Vector3.UP*1.69,Vector3(1.68,.56,1.46),INK)
	m.box(Vector3(0,6.3,6),Vector3(16,.94,16),RED)
	m.box(Vector3(0,6.66,6),Vector3(16.2,.44,16.2),GOLD)
	plaque(Vector3(0,6.3,14.4),"RASTHOF HARZ",15.6,1.88,RED)
	m.box(Vector3(0,2,-14),Vector3(23,5,8),CREAM)
	m.box(Vector3(0,4.8,-14),Vector3(23.3,.76,8.5),RED)
	for i in 5:
		window(Vector3(i*4.41-8.8,2.5,-9.96),1.99,2.01,BLUE)
	var colors := [WHITE,NAVY,SLATE,Color("a24537"),STEEL,WHITE]
	for i in 7:
		var x := 5*i-15
		park(Vector3(x,.03,24),0,colors[i%6])
		for side: int in SIDES:
			m.box(Vector3(x+side*2.42,.02,24),Vector3(.11,.02,7),WHITE)
	for i in 3:
		park(Vector3(-15,0,-12+i*13),1,colors[i+1])
	at(138,15,-.25)
	m.box(Vector3.UP*4,Vector3(.74,10,.72),STEEL)
	plaque(Vector3(0,10.1,.56),"TANKEN",7,2.8,RED)
	plaque(Vector3(0,7.42,.56),"DIESEL",6,2.26,INK,GOLD)

func _site() -> void:
	_approach()
	_works_sign()
	for i in 4:
		_smiley(i)
	_closure()
	at(583,10)
	m.tile = M.GRAVEL
	m.cylinder(Vector3.ZERO,3.8,.26,Color("352219"),14)
	for i in 3:
		var p := Vector3(-2+i*2,0,3.94)
		person(m,p,ORANGE)
		m.cylinder(p+Vector3.UP*1.5,.38,.31,GOLD,8,.28)
		m.cylinder(p+Vector3(.53,.95,.53),.19,.38,WHITE,8)
	for i in 6:
		at(535+i*8,20.0)
		m.tile = M.ROCK
		m.cylinder(Vector3.UP*.3,3.5,3.7,Color("775135"),8,.7)
	for i in 4:
		at(724+i*14,-14,.25)
		m.tile = M.STEEL
		m.box(Vector3.UP*1.77,Vector3(4.5,4.12,9.4),[STEEL,NAVY,BLUE,STEEL][i])
		m.box(Vector3(0,2,4.74),Vector3(1.79,3.34,.24),CREAM)
		m.box(Vector3(0,2.63,4.87),Vector3(1.46,1.23,.14),GLASS)
		for s: int in SIDES:
			m.cylinder(Vector3(s*3,.83,1.42),1,1.42,WOOD,12,-1,FACE)
			m.cylinder(Vector3(s*3,.83,1.42),1.12,.41,INK,12,-1,FACE)
	at(738,11)
	var mixer := m.points.size()
	truck(m,Vector3.ZERO,0,GOLD)
	m.cylinder(Vector3(0,1.7,-3.9),1.8,4.87,STEEL,12,1,FACE)
	for j in 5:
		m.cylinder(Vector3(0,1.71,-5.7+j*.85),1.76-j*.13,.26,ORANGE,14,-1,FACE)
	vehicle(mixer)
	at(698,-12)
	var roller := m.points.size()
	m.box(Vector3.UP*1.48,Vector3(3.48,1.25,5.8),GOLD)
	glass(m,Vector3(0,3.16,0),Vector3(2.81,2.51,3))
	for s: int in SIDES:
		m.cylinder(Vector3(0,1.19,s*2.75),1.39,3.32,SLATE,12,-1,AXLE)
	vehicle(roller)
	for i in 8:
		at(690+i*13,-7.33,0,0,false)
		m.box(Vector3.UP*1.26,Vector3(.21,3.17,.23),IRON)
		m.box(Vector3.UP*2.81,Vector3(2.84,1.4,.15),WHITE)
		for j in 3:
			var p := Vector3((j-1)*.86,2.81,.1)
			m.beam(p+Vector3(-.25,-.53,0),p+Vector3(.25,.53,0),.32,RED)
	at(830,9,0,0,false)
	m.cylinder(Vector3.UP*2,.15,5,STEEL,8)
	m.cylinder(Vector3.UP*4.76,1.6,.34,RED,16,-1,FACE)
	m.cylinder(Vector3.UP*4.76,1.26,.4,WHITE,16,-1,FACE)
	m.label(Vector3(0,4.76,.21),"30",1.58,1.24,INK)

# Sign 330.1 shows the two carriageways passing underneath a bridge.
func _approach() -> void:
	at(6745,course.width(6745)*.5+3.1,-.1,0,false)
	m.box(Vector3.UP*1.35,Vector3(.22,4.87,.22),STEEL)
	var center := Vector3.UP*4.44
	m.box(center,Vector3(4.13,4.13,.22),WHITE)
	m.box(center+Vector3.BACK*.14,Vector3(3.96,3.96,.08),BLUE)
	for s: int in SIDES:
		var p := center+Vector3.BACK*.2
		m.quad(p+Vector3(.09*s,1.61,0),p+Vector3(.36*s,1.61,0),
				p+Vector3(.65*s,.61,0),p+Vector3(.14*s,.61,0),WHITE)
		m.quad(p+Vector3(.18*s,-.29,0),p+Vector3(.89*s,-.29,0),
				p+Vector3(1.25*s,-1.61,0),p+Vector3(.24*s,-1.61,0),WHITE)
		m.box(center+Vector3(1.41*s,-.46,.23),Vector3(.26,1.14,.11),WHITE)
	m.box(center+Vector3(0,.18,.23),Vector3(3.43,.44,.11),WHITE)
	# German roadworks warning with a hand-built digger pictogram.
	at(422,course.width(422)*.5+2.55,-.39,0,false)
	m.box(Vector3.UP*1.93,Vector3(.23,5.4,.22),IRON)
	center = Vector3(0,4,.2)
	for i in 2:
		var r := 2.24-.51*i
		var p := center+Vector3.BACK*.05*i
		m.tri(p+Vector3.UP*r*1.18,p+Vector3(-r,-.56*r,0),p+Vector3(r,-.56*r,0),RED if not i else WHITE)
	center.z += .14
	m.cylinder(center+Vector3(-.25,.78,0),.21,.08,INK,9,-1,FACE)
	m.beam(center+Vector3(-.25,.54,0),center+Vector3(-.72,.05,0),.26,INK)
	m.beam(center+Vector3(-.72,.05,0),center+Vector3(-1.04,-.76,0),.19,INK)
	m.beam(center+Vector3(-.72,.05,0),center+Vector3(.05,-.76,0),.19,INK)
	m.beam(center+Vector3(-.37,.37,0),center+Vector3(.27,.05,0),.15,INK)
	m.beam(center+Vector3(-.27,.33,0),center+Vector3(1.12,-.66,0),.085,INK)
	m.tri(center+Vector3(.51,-.78,0),center+Vector3(1.35,-.78,0),center+Vector3(.92,-.31,0),INK)

# Freestanding blue and white works information board.
func _works_sign() -> void:
	at(548,course.width(548)*.5+5.25,-.53,0,false)
	m.tile = M.STEEL
	for s: int in SIDES:
		m.box(Vector3(2.91*s,1.88,0),Vector3(.32,10.43,.34),IRON)
		m.beam(Vector3(2.91*s,5.73,-.22),Vector3(2.91*s,-1.57,-3.15),.19,STEEL)
	m.tile = M.PAINT
	var middle := Vector3(0,4.8,.26)
	m.box(middle,Vector3(9.68,5.5,.28),Color("18538c"))
	m.box(middle+Vector3(0,-.34,.16),Vector3(9.32,3.98,.09),WHITE)
	m.label(middle+Vector3(0,2.17,.23),"A 38    WIR BAUEN FÜR SIE",8.6,.68,WHITE)
	m.label(middle+Vector3(0,1.05,.23),"ERNEUERUNG DER",8.02,.96,BLUE)
	m.label(middle+Vector3(0,-.29,.23),"FAHRBAHN",6.98,1.28,INK)
	m.label(middle+Vector3(0,-1.67,.23),"ABSCHNITT SÜDHARZ",8.72,.82,BLUE)

# Saxony's four construction progress signs, shortened to race scale.
# White ground, dark border, two red faces, yellow, then green.
func _smiley(i: int) -> void:
	var d: int = [456,524,588,656][i]
	at(d,course.width(d)*.5+2.38,-.46,0,false)
	var disk: Color = [Color("c82e27"),Color("fc4d2c"),Color("ffdc19"),Color("25b862")][i]
	m.box(Vector3.UP*.18,Vector3(1.82,.64,1.63),SLATE)
	m.box(Vector3.UP*1.98,Vector3(.28,6.78,.24),STEEL)
	var board := Vector3(0,4.38,.22)
	m.box(board,Vector3(3.53,5.55,.23),INK)
	m.box(board+Vector3.BACK*.13,Vector3(3.32,5.34,.09),WHITE)
	var p := board+Vector3(0,.92,.19)
	m.cylinder(p,1.36,.1,INK,28,-1,FACE)
	m.cylinder(p+Vector3.BACK*.085,1.29,.1,disk,28,-1,FACE)
	for side: int in SIDES:
		m.cylinder(p+Vector3(.47*side,.36,.19),.166,.08,INK,8,-1,FACE)
	var curve: float = [-.52,0,.33,.62][i]
	for j in 10:
		var x := -.8+.16*j
		var u := x+.16
		var a := p+Vector3(x,-.45+curve*(x*x/.64-.45),.21)
		var b := p+Vector3(u,-.45+curve*(u*u/.64-.45),.21)
		m.beam(a,b,.17,INK)
	if i<3:
		m.label(board+Vector3(0,-1.04,.22),"NOCH",1.82,.64,INK)
		m.label(board+Vector3(0,-1.99,.22),["150 M","100 M","50 M"][i],2.65,.85,INK)
	else:
		m.label(board+Vector3(0,-1.06,.22),"GESCHAFFT",3,.64,INK)
		m.label(board+Vector3(0,-1.99,.22),"DANKE",2.46,.75,INK)

func _closure() -> void:
	# Continue only the opposing deck beyond the corner. A broken slab
	# and a row of flashing barricades terminate the road under repair.
	m.transform = Transform3D(Basis(Vector3.UP,-PI/2)*Basis.from_scale(Vector3(1,Y,1)),Vector3(510,14*Y,33.21))
	m.tile = M.STONE
	m.box(Vector3(0,-1.23,1),Vector3(12.3,1.68,5.56),STONE)
	m.tile = M.STEEL
	for i in 6:
		var p := Vector3(2.21*i-5.51,0,0)
		m.box(p+Vector3.UP*.93,Vector3(.22,2.52,.38),IRON)
		m.box(p+Vector3.UP*1.91,Vector3(.39,.5,.36),INK)
		m.cylinder(p+Vector3(0,2.4,0),.36,.35,M.glow(ORANGE),10,-1,FACE)
		m.cylinder(p+Vector3(0,2.4,.19),.21,.02,M.glow(BULB),9,-1,FACE)
	for i in 16:
		for j in 2:
			m.box(Vector3(i*.76-5.7,.67+j*.88,.23),Vector3(.765,.54,.22),WHITE if (i+j)%2 else RED)
	m.tile = M.ROCK
	for i in 8:
		m.cylinder(Vector3(i*1.38-4.9,.26,-2.5),1.76,3.31-1.11*sin(i*7.1),Color("855536"),8,.47)
	m.tile = M.PAINT
	# Yellow keep-right chevrons beside the blocked lane.
	for i in 6:
		var d := 576+i*13
		at(d,-course.width(d)*.5-1.13,0,0,false)
		m.box(Vector3.UP*1.44,Vector3(.26,3.33,.23),IRON)
		m.box(Vector3.UP*3.23,Vector3(2.25,2.35,.17),Color("ffca21"))
		for s: int in SIDES:
			m.beam(Vector3(-.58,3.23+s*.83,.19),Vector3(.56,3.23,.19),.47,INK)
