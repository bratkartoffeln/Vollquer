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
		if d in [76,228,328,500]:
			at(d,w+1.25,0,0,false)
			m.box(Vector3.UP*1.1,Vector3(.66,2.4,.62),ORANGE)
			plaque(Vector3(0,2.32,.37),"SOS",1.24,.68,ORANGE,INK)
			m.box(Vector3(0,1.23,.33),Vector3(.38,.57,.11),INK)
		if d<116 or d>=400 and d<452:
			_sound_barrier(d,-w-Highway.MEDIAN-Highway.HALF-1.6)
			if d<116:
				_sound_barrier(d,w+2.6)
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
	_panel(right,"RASTSTÄTTE",8.6,3.09)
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
	# Two paved strips meet the through road at its kerbs. Keep the
	# filling station roof and posts clear of the player's sight line.
	var base := Basis.from_scale(Vector3(1,Y,1))
	m.transform = Transform3D(base,Vector3.ZERO)
	m.tile = M.PAINT
	var paints := [Color("c7cccf"),NAVY,Color("683636"),SLATE,Color("547565"),WHITE]
	for i in 12:
		var x := 254.0+3.45*i
		m.box(Vector3(x,.025,62),Vector3(.11,.032,5.9),WHITE)
		if i not in [1,4,5,9,11]:
			var style: int = [Vehicles.ESTATE,Vehicles.SALOON,Vehicles.HATCH][i%3]
			park(Vector3(x+1.73,.02,62),style,paints[i%6])
	for i in 6:
		var x := 307.0+5.67*i
		m.box(Vector3(x,.025,107),Vector3(.16,.032,13.4),WHITE)
		if i in [0,2,3]:
			park(Vector3(x+2.83,.02,107),Vehicles.TRUCK,paints[i])
	for x: int in [250,297,335]:
		var p := Vector3(x,0,66.4)
		m.cylinder(p+Vector3.UP*3.6,.105,7.2,STEEL,8,.068)
		m.box(p+Vector3.UP*7.14,Vector3(1.81,.16,.51),IRON)
		m.box(p+Vector3.UP*7.03,Vector3(1.76,.08,.42),M.glow(BULB))
	# Fuel islands with a flat zinc canopy, two pairs of pumps and
	# recessed price displays. The service road runs behind this block.
	var teal := Color("236062")
	var concrete := Color("b9b8ad")
	# Raised planted islands frame the forecourt without the abrupt
	# rectangular transition between asphalt, shoulder and grass.
	for bay: Vector3 in [Vector3(247,102,25),Vector3(252,62,7),Vector3(297,60,8),Vector3(336,61,9)]:
		m.tile = M.STONE
		m.box(Vector3(bay.x,.1,bay.y),Vector3(2.6,.2,bay.z),concrete)
		m.tile = M.PASTURE
		m.box(Vector3(bay.x,.23,bay.y),Vector3(2.3,.11,bay.z-.3),Color("748345"))
		m.tile = M.FOLIAGE
		for i in floori(bay.z/2.5):
			var p := Vector3(bay.x,.28,bay.y-bay.z*.5+1.4+2.5*i)
			m.cylinder(p,1.08,.72+.41*sin(37*i+bay.x),Color("466738"),7,.62)
	m.tile = M.PAINT
	for i in 9:
		var x := 301.0+4.0*i
		m.box(Vector3(x,.025,62),Vector3(.11,.032,5.9),WHITE)
		if i in [1,4,5,7]:
			park(Vector3(x+2,.02,62),Vehicles.VAN if i==4 else Vehicles.ESTATE,paints[i%6])
	# The edge strips turn with the service lane instead of cutting
	# across the trucks' wheels when they leave the through road.
	for side: int in SIDES:
		var r := 22.0+4.4*side
		var corner := Vector3(245,.035,95.6)
		for j in range(3,14):
			var a := corner+Vector3(sin(j*PI/28),0,-cos(j*PI/28))*r
			var b := corner+Vector3(sin((j+1)*PI/28),0,-cos((j+1)*PI/28))*r
			if minf(a.z,b.z)>=76.7:
				m.beam(a,b,.12,WHITE)
		m.box(corner+Vector3(r,0,31),Vector3(.16,.045,62),WHITE)
	at(134,8.5,0,Highway.Course.SERVICES,false)
	m.box(Vector3.UP*.15,Vector3(3.21,.56,.81),IRON)
	m.box(Vector3.UP*3.73,Vector3(2.95,6.6,.42),teal)
	for i in 3:
		var p := Vector3(0,6.17-1.42*i,.24)
		m.label(p,["SUPER","DIESEL","SHOP"][i],2.42,.77,WHITE)
		m.box(p+Vector3.DOWN*.64,Vector3(2.62,.06,.02),GOLD)
	m.transform = Transform3D(base,Vector3.ZERO)
	for z: int in [82,91]:
		m.box(Vector3(292,.11,z),Vector3(15,.22,1.51),concrete)
		for s: int in SIDES:
			var p := Vector3(292+s*4,0,z)
			m.box(p+Vector3.UP*2.85,Vector3(.37,5.7,.37),STEEL)
			p.x += s*1.72
			m.box(p+Vector3.UP*1.27,Vector3(1.3,2.1,1.06),WHITE)
			m.box(p+Vector3.UP*1.75,Vector3(1.34,.73,1.1),teal)
			m.box(p+Vector3(0,1.85,-.56),Vector3(.88,.29,.05),INK)
			m.bar(p+Vector3(.73,1.6,0),p+Vector3(.82,.43,0),.075,INK)
	m.box(Vector3(292,5.73,86.5),Vector3(19,.58,16),teal)
	m.box(Vector3(292,6.12,86.5),Vector3(19.2,.22,16.2),concrete)
	m.box(Vector3(292,5.41,86.5),Vector3(19,.09,16),M.glow(CREAM))
	m.transform = Transform3D(Basis(Vector3.UP,PI)*base,Vector3(320,0,87))
	m.tile = M.PLASTER
	m.box(Vector3.UP*2.19,Vector3(29,4.38,12),Color("dad5c6"))
	m.tile = M.STONE
	m.box(Vector3.UP*.44,Vector3(29.16,.89,12.16),Color("90775f"))
	m.tile = M.WINDOW
	for j in 9:
		var p := Vector3(3*j-12,2.48,6.06)
		m.box(p,Vector3(2.84,2.9,.12),Color("445961"))
		if j==4:
			m.box(Vector3(0,1.49,6.16),Vector3(2.6,2.98,.12),Color("354749"))
			m.box(Vector3(0,1.49,6.25),Vector3(.11,2.98,.08),STEEL)
	m.tile = M.PAINT
	m.box(Vector3.UP*4.44,Vector3(30,.48,13),IRON)
	m.box(Vector3(0,4.08,7.6),Vector3(29,.22,2.2),concrete)
	plaque(Vector3(0,4.41,8.85),"RASTSTÄTTE HARZ",16,1.47,teal)
	for j in 7:
		var p := Vector3(-12+j*4,0,8.34)
		m.cylinder(p+Vector3.UP*1.99,.105,3.98,IRON,6)
	# Keep the racing direction clear where trucks turn into the yard.
	at(98,-7.8,0,Highway.Course.SERVICES,false)
	m.cylinder(Vector3.UP*1.52,.11,3.08,IRON,7)
	_panel(Vector3.UP*3.66,"STOLBERG",6.04,1.43)
	_arrow(Vector3.UP*2.19,PI)
	at(101,6.17,0,Highway.Course.SERVICES,false)
	m.cylinder(Vector3.UP*1.67,.11,3.37,IRON,7)
	_panel(Vector3.UP*3.77,"P",2.4,2.4)
	_arrow(Vector3.UP*1.51,PI/2)

func _site() -> void:
	_approach()
	_works_sign()
	for i in 4:
		_smiley(i)
	_closure()
	at(583,10)
	m.tile = M.GRAVEL
	m.cylinder(Vector3.ZERO,3.8,.26,Color("352219"),14)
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
	park(Vector3.ZERO,Vehicles.MIXER,GOLD)
	_roller()
	for i in 7:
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

# Tandem asphalt roller. The drums and hydraulic brackets sit on
# either side of the articulated chassis, clear of the glass cab.
func _roller() -> void:
	at(698,-12)
	_parking_bay(Vehicles.ROLLER)
	var first := m.points.size()
	var yellow := Color("ce932d")
	m.box(Vector3.UP*1.19,Vector3(2.18,.63,2.05),IRON)
	for s: int in SIDES:
		var axle := Vector3(0,.92,2.03*s)
		m.tile = M.STEEL
		m.cylinder(axle,.92,2.32,Color("696866"),16,-1,AXLE)
		m.tile = M.PAINT
		m.box(axle+Vector3.UP*1.08,Vector3(2.61,.22,1.98),yellow)
		m.box(axle+Vector3(0,1.32,-s*.2),Vector3(2.27,.31,1.49),yellow)
		for side: int in SIDES:
			var hub := axle+Vector3.RIGHT*side*1.19
			m.cylinder(hub,.55,.09,IRON,12,-1,AXLE)
			m.beam(hub,hub+Vector3(0,.97,-s*.61),.38,yellow)
			m.cylinder(hub+Vector3.RIGHT*side*.17,.25,.19,SLATE,10,-1,AXLE)
			m.box(axle+Vector3(side*.9,1.05,s*1.02),Vector3(.34,.18,.09),WHITE if s>0 else RED)
		for j in 4:
			m.box(Vector3(s*1.17,.43+.21*j,0),Vector3(.36,.065,.73),STEEL)
			m.box(Vector3(s*1.14,2.28,-2.36+j*.29),Vector3(.04,.13,.16),IRON)
		m.bar(Vector3(.83*s,3.42,.66),Vector3(1.34*s,3.51,.85),.044,IRON)
		m.box(Vector3(s*1.37,3.33,.85),Vector3(.24,.43,.13),SLATE)
	glass(m,Vector3(0,2.62,0),Vector3(1.81,2.16,1.83))
	m.cylinder(Vector3(.71,3.92,-.62),.135,.24,ORANGE,8,.112)
	vehicle(first)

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
	# General advance warning before the works.
	at(422,course.width(422)*.5+2.55,-.39,0,false)
	m.box(Vector3.UP*1.93,Vector3(.23,5.4,.22),IRON)
	center = Vector3(0,4,.2)
	for i in 2:
		var r := 2.24-.51*i
		var p := center+Vector3.BACK*.05*i
		m.tri(p+Vector3.UP*r*1.18,p+Vector3(-r,-.56*r,0),p+Vector3(r,-.56*r,0),RED if not i else WHITE)
	center.z += .14
	m.box(center+Vector3.UP*.43,Vector3(.31,1.52,.09),INK)
	m.cylinder(center-Vector3.UP*.73,.19,.09,INK,9,-1,FACE)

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
