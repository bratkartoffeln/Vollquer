extends "village.gd"
## A 38 through the Harz foothills, rest area, construction and last ramp.
const Highway = preload("highway.gd")
const SIGN_BLUE := Color("00549f")

func build() -> void:
	for count in range(3,0,-1):
		_beacon(count)
	batch("Ausfahrtbaken")
	_exit_arrow()
	batch("Trenninsel")
	var board := Highway.before_exit(course,Highway.EXIT_BOARD)
	for d: float in [8,Highway.before_exit(course,Highway.EXIT_BOARD+500),board,483]:
		at(d,0,0,0,false)
		_gantry(d,d==board)
		batch("Schilderbruecke_%d"%d)
	_green_bridge()
	batch("Wildbruecke")
	# Shield the rear gardens along the new motorway approach.
	var stations: PackedFloat32Array = course.stations()
	for i in range(stations.bsearch(Highway.JOIN+72),stations.size()-1):
		_sound_barrier(stations[i],stations[i+1],Highway.HALF+2.6)
	batch("DorfLaermschutz")
	for i in stations.bsearch(548):
		var d := stations[i]
		var w: float = course.width(d)*.5
		if d in [76,228,328.5,500]:
			at(d,w+1.25+Highway.Course.exit_margin(d),0,0,false)
			var base := sign_base().y if m.classic else -.1
			m.box(Vector3.UP*((2.3+base)*.5),Vector3(.66,2.3-base,.62),ORANGE)
			plaque(Vector3(0,2.32,.37),"SOS",1.24,.68,ORANGE,INK)
			sign_rect(Vector3(0,1.23,.33),Vector3(.38,.57,.11),INK)
		if d<116 or d>=400 and d<452:
			_sound_barrier(d,stations[i+1],-w-Highway.MEDIAN-Highway.HALF-1.6)
			if d<116:
				_sound_barrier(d,stations[i+1],w+2.6)
		if i%12==0 and d>65 and d<492 and absf(d-board)>2:
			at(d,-w-.73,0,0,false)
			m.cylinder(Vector3.UP*4,.14,9,SLATE,6,.1)
			for s: int in SIDES:
				m.beam(Vector3.UP*8.21,Vector3(s*2.15,9.3,0),.18,IRON)
				m.box(Vector3(s*2.2,9.3,0),Vector3(1.43,.25,.49),M.glow(BULB))
		if d==116 or i%48==0 and d>116:
			batch("Motorway_%d" % i)
	batch("MotorwayWorks")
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
	_rest()
	batch("Autobahn")
	_site()
	batch("Stolberg")
	# Curve markers on the final entry ramp. Mesh arrows also reverse
	# correctly when the championship runs the mirrored layout.
	for d in [6004,6016,6028,Highway.Course.TURN+20,Highway.Course.TURN+52,
			Highway.Course.TURN+84,Highway.Course.TURN+116]:
		at(d,-course.width(d)*.5-2.14,.77,0,false)
		bend(d,Vector3.UP*2.46,1)
	batch("Exit")

# Vegetated crossing at the edge of the traffic circuit. The abutments
# sit beyond the outer guardrails in the western cutting.
func _green_bridge() -> void:
	var west := Highway.WEST_EDGE
	var median := Highway.extension(west).x+Highway.MEDIAN
	m.transform = Transform3D(Basis.from_scale(Vector3(1,Y,1)),Vector3(west,0,median))
	m.tile = M.STONE
	var stone := Color("928f82")
	m.box(Vector3.UP*7.62,Vector3(32,1.42,61),stone)
	for side: int in SIDES:
		m.box(Vector3(0,2.1,side*27),Vector3(32,10,2.8),stone)
		m.box(Vector3(side*15.8,8.29,0),Vector3(.66,.68,61.4),Color("c8c1ac"))
		m.tile = M.PASTURE
		var foot := Vector3(0,-2,side*50)
		var top := Vector3(0,8.63,side*30)
		var edge := Vector3.RIGHT*15.6
		m.quad(foot-edge,foot+edge,top+edge,top-edge,Color("798d50"))
		for s: int in SIDES:
			m.quad(top+edge*s,foot+edge*s,foot+edge*s*1.9,top+edge*s*1.65-Vector3.UP*11,Color("697e47"))
		m.tile = M.STONE
	m.tile = M.PASTURE
	m.box(Vector3.UP*8.46,Vector3(31.3,.32,60),Color("798d50"))
	m.tile = M.BOARDS
	for s: int in SIDES:
		m.box(Vector3(15*s,9.42,0),Vector3(.22,1.68,60),OAK)
		for z in range(-30,31,3):
			m.box(Vector3(15.16*s,9.56,z),Vector3(.19,1.94,.18),WOOD)
	m.tile = M.FOLIAGE
	for i in 30:
		var p := Vector3(10*sin(i*2.7),8.43,i*1.88-27)
		m.cylinder(p,2.3,1.94+sin(i*1.3),Color("59743d") if i%2 else Color("476339"),7,1.38)

# Earth-coloured concrete plinth, ribbed sound absorbers and steel cap.
func _sound_barrier(d: float,end: float,offset: float) -> void:
	var a: Transform3D = course.frame(d)
	var b: Transform3D = course.frame(end)
	var p := a.origin+a.basis.x*(offset+Highway.Course.entry_margin(d))
	var q := b.origin+b.basis.x*(offset+Highway.Course.entry_margin(end))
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

# Zeichen 450. Each white diagonal stands for another hundred metres.
func _beacon(count: int) -> void:
	var d := Highway.before_exit(course,Highway.EXIT_BOARD+100.0*count)
	at(d,course.width(d)*.5+1.86,-.12,0,false)
	var foot := _footing(Vector3.ZERO,.64,.64)
	m.box(foot+Vector3.UP*((4.2-foot.y)*.5),Vector3(.19,4.2-foot.y,.19),STEEL)
	var center := Vector3(0,3.55,.19)
	m.box(center,Vector3(2.42,5.46,.16),WHITE)
	m.box(center+Vector3.BACK*.104,Vector3(2.26,5.3,.06),SIGN_BLUE)
	m.label(center+Vector3(0,2.01,.15),str(count*100),1.81,.7,WHITE)
	m.label(center+Vector3(0,1.34,.15),"m",.57,.44,WHITE)
	for i in count:
		var p := center+Vector3(0,-1.82+i*1.12,.145)
		var bar := Vector3(1.13,.53,0)
		m.quad(p-bar,p+bar,p+bar+Vector3.UP*.43,p-bar+Vector3.UP*.43,WHITE)

# Zeichen 333 on the island, beyond the point where both guardrails
# separate. Both supports stand clear of the main and service roads.
func _exit_arrow() -> void:
	var d := Highway.Course.station(Highway.Course.plan_station(Highway.EXIT)+72)
	at(d,14.2,-.12,0,false)
	for side: int in SIDES:
		var foot := _footing(Vector3(side*1.37,0,0),.46,.46)
		m.cylinder(foot+Vector3.UP*((3.14-foot.y)*.5),.09,3.14-foot.y,STEEL,8)
	var center := Vector3(-.44,3.24,.18)
	for i in 2:
		var colour := SIGN_BLUE if i else WHITE
		var p := center+Vector3.BACK*(.065*i)
		var half := 1.01-.10*i
		var right := p+Vector3.RIGHT*2.52
		m.quad(p+Vector3(-2.52+i*.1,-half,0),right-Vector3.UP*half,
				right+Vector3.UP*half,p+Vector3(-2.52+i*.1,half,0),colour)
		m.tri(right-Vector3.UP*half,right+Vector3.RIGHT*(1.12-.13*i),right+Vector3.UP*half,colour)
	m.label(center+Vector3.BACK*.104,"Ausfahrt",4.35,.95,WHITE)

func _gantry(d: float,exit_board: bool) -> void:
	var w: float = course.width(d)*.5+.72
	var extra := Highway.Course.exit_margin(d)
	m.tile = M.STEEL
	for s: int in SIDES:
		var x := s*w+(extra if s>0 else 0.0)
		var foot := _footing(Vector3(x,0,0),.75,.97)
		m.box(foot+Vector3.UP*((7.84-foot.y)*.5),Vector3(.41,7.84-foot.y,.51),STEEL)
		m.beam(Vector3(x,5.2,0),Vector3(x-s*3,7.4,0),.34,SLATE)
	# The posts remain at the roadside when the camera passes the deck.
	batch("Schilderpfosten_%d"%d)
	at(d,0,0,0,false)
	m.tile = M.STEEL
	for j in 9:
		var step := (w*2+extra)/9
		m.beam(Vector3(-w+j*step,7,0),Vector3(-w+(j+1)*step,8.17,0),.19,STEEL)
	for y in [7,8.17]:
		m.box(Vector3(extra*.5,y,0),Vector3(w*2+extra+.38,.22,.48),IRON)
	m.tile = M.PAINT
	if d==483:
		_panel(Vector3(0,7.88,.38),"Stolberg",10.8,2.83)
		for side: int in SIDES:
			_arrow(Vector3(6.75*side,7.85,.44),.49)
		return
	# Flush arrows in the lower row leave the driver's view clear
	# while the camera passes beneath the sign bridge.
	var left := Vector3(-2.06,8.44,.38)
	var right := Vector3(Highway.EXIT_CENTRE,8.44,.38)
	_board(left,13.95,3.93)
	_board(right,6.13,3.93)
	m.label(left+Vector3(0,.82,.16),"Halle (Saale)",10.24,1.32,WHITE)
	m.label(right+Vector3(0,.82,.16),"Raststätte",5.39,1.04,WHITE)
	for lane in 3:
		_symbol(Vector3(Highway.lane(lane),7.51,.54),0.0)
	# Z 332 belongs over the added lane. It never redirects the third
	# through lane, which remains open until the works begin.
	if exit_board:
		_symbol(Vector3(Highway.EXIT_CENTRE,7.51,.54),PI*.75)
		_panel(right+Vector3(0,2.95,0),"Ausfahrt",5.9,1.64)
	else:
		m.label(right+Vector3(0,-.93,.16),"900 m" if d==8 else "500 m",3.06,.92,WHITE)
	# German motorway number shield with the two characteristic tips.
	var shield := left+Vector3(0,3.05,.14)
	for i in 2:
		var w2 := 2.12-.19*i
		var c := shield+Vector3.BACK*.06*i
		var fill := WHITE if not i else SIGN_BLUE
		m.box(c,Vector3(w2*2,w2*.77,.07),fill)
		for side: int in SIDES:
			var u := c+Vector3(0,w2*.38*side,.035)
			m.tri(u-Vector3.RIGHT*w2,u+Vector3.RIGHT*w2,u+Vector3.UP*(w2*.22*side),fill)
	m.label(shield+Vector3.BACK*.12,"38",1.94,1.27,WHITE)
	if d==8:
		for s: int in SIDES:
			for row in 2:
				for i in 4:
					sign_rect(Vector3(s*(8.07+i*.52),10.74+row*.53,.38),Vector3(.53,.54,.28),WHITE if (i+row)%2 else INK)

func _board(p: Vector3,w: float,h: float) -> void:
	m.box(p,Vector3(w+.13,h+.13,.16),WHITE)
	m.box(p+Vector3.BACK*.103,Vector3(w,h,.05),SIGN_BLUE)

func _panel(p: Vector3,text: String,w: float,h: float) -> void:
	_board(p,w,h)
	var width := minf(w*.83,text.length()*h*.38)
	m.label(p+Vector3.BACK*.15,text,width,h*.51,Color.WHITE)

func _arrow(p: Vector3,angle: float) -> void:
	m.box(p,Vector3(1.95,1.95,.16),SIGN_BLUE)
	_symbol(p+Vector3.BACK*.13,angle)

func _symbol(p: Vector3,angle: float) -> void:
	var rot := Basis(Vector3.BACK,angle)
	var x := rot.x*.12
	var top := p+rot.y*.68
	m.quad(p-x,p+x,top+x,top-x,WHITE)
	m.tri(p-rot.x*.56,p-rot.y*.65,p+rot.x*.56,WHITE)

func _rest() -> void:
	# Two paved strips meet the through road at its kerbs. Keep the
	# filling station roof and posts clear of the player's sight line.
	var base := Basis.from_scale(Vector3(1,Y,1))
	var shift := Vector3.RIGHT*Highway.Course.EAST_SHIFT
	m.transform = Transform3D(base,shift)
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
	at(126,8.5,0,Highway.Course.SERVICES,false)
	m.box(Vector3.UP*.15,Vector3(3.21,.56,.81),IRON)
	m.box(Vector3.UP*3.73,Vector3(2.95,6.6,.42),teal)
	for i in 3:
		var p := Vector3(0,6.17-1.42*i,.24)
		m.label(p,["SUPER","DIESEL","SHOP"][i],2.42,.77,WHITE)
		m.box(p+Vector3.DOWN*.64,Vector3(2.62,.06,.02),GOLD)
	m.transform = Transform3D(base,shift)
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
	m.transform = Transform3D(Basis(Vector3.UP,PI)*base,shift+Vector3(320,0,87))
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
	enamel(Vector3(0,4.16,8.73),"RASTSTÄTTE HARZ",.91,teal)
	for j in 7:
		var p := Vector3(-12+j*4,0,8.34)
		m.cylinder(p+Vector3.UP*1.99,.105,3.98,IRON,6)
	# Keep the racing direction clear where trucks turn into the yard.
	at(90,-7.8,0,Highway.Course.SERVICES,false)
	m.cylinder(Vector3.UP*1.52,.11,3.08,IRON,7)
	_panel(Vector3.UP*3.66,"Stolberg",6.04,1.43)
	_arrow(Vector3.UP*2.19,PI)
	at(93,6.17,0,Highway.Course.SERVICES,false)
	m.cylinder(Vector3.UP*1.67,.11,3.37,IRON,7)
	_panel(Vector3.UP*3.77,"P",2.4,2.4)
	_arrow(Vector3.UP*1.51,PI/2)

func _site() -> void:
	_approach()
	batch("Autobahnauffahrt")
	# General advance warning before the works.
	at(422,course.width(422)*.5+2.55,-.39,0,false)
	roadworks()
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
	pull_off(738,11)
	park(Vector3.ZERO,Vehicles.MIXER,GOLD)
	_roller()
	for i in range(2,7):
		at(690+i*13,-7.33,0,0,false)
		var foot := _footing(Vector3.ZERO,.51,.51)
		m.box(foot+Vector3.UP*((2.84-foot.y)*.5),Vector3(.21,2.84-foot.y,.23),IRON)
		m.box(Vector3.UP*2.81,Vector3(2.84,1.4,.15),WHITE)
		for j in 3:
			var p := Vector3((j-1)*.86,2.81,.1)
			sign_bar(p+Vector3(-.25,-.53,0),p+Vector3(.25,.53,0),.32,RED)
	batch("Construction")
	# Ortstafel at the start of the residential street, followed by 30.
	_town_sign(879.4,9.1,"Stolberg")
	at(879.74,8.29,0,0,false)
	var base := _footing(Vector3.ZERO,.45,.45)
	m.cylinder(base+Vector3.UP*((3.63-base.y)*.5),.081,3.63-base.y,STEEL,8)
	sign_disc(Vector3.UP*3.63+Vector3.BACK*.16,1.14,.11,RED,24)
	sign_disc(Vector3.UP*3.63+Vector3.BACK*.22,.9,.15,WHITE,24)
	m.label(Vector3(0,3.63,.313),"30",1.23,.86,INK)

# Tandem asphalt roller. The drums and hydraulic brackets sit on
# either side of the articulated chassis, clear of the glass cab.
func _roller() -> void:
	pull_off(-698,12)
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
	m.box(Vector3(0,3.776,.019),Vector3(2.093,.138,2.072),yellow)
	m.box(Vector3(0,3.872,0),Vector3(1.3,.092,.843),IRON)
	for s: int in SIDES:
		m.box(Vector3(.92*s,2.59,.138),Vector3(.067,2.09,.096),IRON)
		m.box(Vector3(.94*s,2.37,-.29),Vector3(.057,.061,.257),STEEL)
		m.box(Vector3(.78*s,3.58,.963),Vector3(.33,.21,.169),IRON)
		m.box(Vector3(.78*s,3.58,1.057),Vector3(.27,.151,.049),CREAM)
		m.bar(Vector3(.71*s,1.959,.975),Vector3(.36*s,3.19,.975),.027,INK)
		m.bar(Vector3(.66*s,1.42,1.13),Vector3(.66*s,1.67,1.69),.078,STEEL)
	vehicle(first)

func _town_sign(d: float, offset: float, title: String, leaving := false) -> void:
	at(d,offset,0,0,false)
	var yellow := Color("f6c835")
	for side: int in SIDES:
		var foot := _footing(Vector3(1.38*side,0,0),.34,.34)
		m.cylinder(foot+Vector3.UP*((3.54-foot.y)*.5),.071,3.54-foot.y,STEEL,6)
	var town := Vector3(0,3.54,.12)
	m.box(town,Vector3(4.14,2.4,.09),yellow)
	m.box(town+Vector3.BACK*.057,Vector3(4.02,2.28,.032),INK)
	m.box(town+Vector3.BACK*.091,Vector3(3.88,2.14,.04),yellow)
	if leaving:
		m.label(town+Vector3(0,.52,.135),"A 38",1.33,.58,INK)
		m.label(town+Vector3(0,-.43,.135),title,3.35,.61,INK)
		m.beam(town+Vector3(-1.73,-.87,.18),town+Vector3(1.73,.02,.18),.13,RED)
	else:
		m.label(town+Vector3(0,.29,.135),title,3.17,.73,INK)
		m.label(town+Vector3(0,-.52,.135),"Südharz",1.82,.38,INK)

# Sign 330.1 shows the two carriageways passing underneath a bridge.
func _approach() -> void:
	_town_sign(Highway.Course.HAMLET_START-10,8.6,"Breitungen")
	_town_sign(Highway.Course.HAMLET_END+3,8.6,"Breitungen",true)
	var entry := Highway.Course.LOOP+16
	at(entry,course.width(entry)*.5+2.65,-.1,0,false)
	var foot := _footing(Vector3.ZERO,.57,.57)
	m.box(foot+Vector3.UP*((3.79-foot.y)*.5),Vector3(.22,3.79-foot.y,.22),STEEL)
	var center := Vector3.UP*4.44
	m.box(center,Vector3(4.13,4.13,.22),WHITE)
	m.box(center+Vector3.BACK*.14,Vector3(3.96,3.96,.08),BLUE)
	for s: int in SIDES:
		var p := center+Vector3.BACK*.2
		m.quad(p+Vector3(.09*s,1.61,0),p+Vector3(.36*s,1.61,0),
				p+Vector3(.65*s,.61,0),p+Vector3(.14*s,.61,0),WHITE)
		m.quad(p+Vector3(.18*s,-.29,0),p+Vector3(.89*s,-.29,0),
				p+Vector3(1.25*s,-1.61,0),p+Vector3(.24*s,-1.61,0),WHITE)
		sign_rect(center+Vector3(1.41*s,-.46,.23),Vector3(.26,1.14,.11),WHITE)
	sign_rect(center+Vector3(0,.18,.23),Vector3(3.43,.44,.11),WHITE)

# Foundations follow the actual terrain triangles even when the road
# is on an embankment. Keep the signs level with the driver's eye.
func _footing(p: Vector3, width: float, depth: float) -> Vector3:
	if m.classic:
		return sign_base(p)
	var low := INF
	var high := -INF
	for x: int in [-1,0,1]:
		for z: int in [-1,0,1]:
			var sample := m.transform*(p+Vector3(x*width*.5,0,z*depth*.5))
			var h: float = (land.ground(sample)-m.transform.origin.y)/Y
			low = minf(low,h)
			high = maxf(high,h)
	var top := high+.18
	var bottom := low-.28
	m.box(p+Vector3.UP*((top+bottom)*.5),Vector3(width,top-bottom,depth),SLATE)
	return p+Vector3.UP*top

# Freestanding blue and white works information board.
func _works_sign() -> void:
	at(548,course.width(548)*.5+5.25,-.53,0,false)
	m.tile = M.STEEL
	for s: int in SIDES:
		var foot := _footing(Vector3(2.91*s,0,0),.84,.85)
		m.box(foot+Vector3.UP*((7.1-foot.y)*.5),Vector3(.32,7.1-foot.y,.34),IRON)
		m.beam(Vector3(2.91*s,5.73,-.22),_footing(Vector3(2.91*s,0,-3.15),.62,.65),.19,STEEL)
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
	var foot := _footing(Vector3.ZERO,1.28,1.12)
	m.box(foot+Vector3.UP*((5.37-foot.y)*.5),Vector3(.28,5.37-foot.y,.24),STEEL)
	var board := Vector3(0,4.38,.22)
	m.box(board,Vector3(3.53,5.55,.23),INK)
	m.box(board+Vector3.BACK*.13,Vector3(3.32,5.34,.09),WHITE)
	var p := board+Vector3(0,.92,.19)
	sign_disc(p,1.36,.1,INK,28)
	sign_disc(p+Vector3.BACK*.085,1.29,.1,disk,28)
	for side: int in SIDES:
		sign_disc(p+Vector3(.47*side,.36,.19),.166,.08,INK,8)
	var curve: float = [-.52,0,.33,.62][i]
	for j in 10:
		var x := -.8+.16*j
		var u := x+.16
		var a := p+Vector3(x,-.45+curve*(x*x/.64-.45),.21)
		var b := p+Vector3(u,-.45+curve*(u*u/.64-.45),.21)
		sign_bar(a,b,.17,INK)
	if i<3:
		m.label(board+Vector3(0,-1.04,.22),"Noch",1.82,.64,INK)
		m.label(board+Vector3(0,-1.99,.22),["150 m","100 m","50 m"][i],2.65,.85,INK)
	else:
		m.label(board+Vector3(0,-1.06,.22),"Geschafft",3,.64,INK)
		m.label(board+Vector3(0,-1.99,.22),"Danke",2.46,.75,INK)

func _closure() -> void:
	# Continue only the opposing deck beyond the corner. A broken slab
	# and a row of flashing barricades terminate the road under repair.
	var closure := Vector3(510+Highway.Course.EAST_SHIFT,14*Y,33.21)
	m.transform = Transform3D(Basis(Vector3.UP,-PI/2)*Basis.from_scale(Vector3(1,Y,1)),closure)
	m.tile = M.STONE
	m.box(Vector3(0,-1.23,1),Vector3(12.3,1.68,5.56),STONE)
	m.tile = M.STEEL
	for i in 6:
		var p := Vector3(2.21*i-5.51,0,0)
		m.box(p+Vector3.UP*.93,Vector3(.22,2.52,.38),IRON)
		sign_rect(p+Vector3.UP*1.91,Vector3(.39,.5,.36),INK)
		m.cylinder(p+Vector3(0,2.4,0),.36,.35,M.glow(ORANGE),10,-1,FACE)
		m.cylinder(p+Vector3(0,2.4,.19),.21,.02,M.glow(BULB),9,-1,FACE)
	for i in 16:
		for j in 2:
			sign_rect(Vector3(i*.76-5.7,.67+j*.88,.23),Vector3(.765,.54,.22),WHITE if (i+j)%2 else RED)
	m.tile = M.ROCK
	for i in 8:
		m.cylinder(Vector3(i*1.38-4.9,.26,-2.5),1.76,3.31-1.11*sin(i*7.1),Color("855536"),8,.47)
	m.tile = M.PAINT
	# Red and white direction boards beside the blocked lane.
	for i in 6:
		var d := 576+i*13
		at(d,-course.width(d)*.5-1.13,0,0,false)
		bend(d,Vector3.UP*2.65,1,1)
