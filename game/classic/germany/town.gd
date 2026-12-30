extends "village.gd"
## A walled market town, a lakeside road and an open timber bridge.
## The churchyard, market island and inn have their own building lots.
const FRONTS := [Color("f4e7ca"),Color("e9cf9d"),Color("d4d7c0"),Color("d7aa8b"),
	Color("fff0d4"),Color("e3cb9c"),Color("cad3c3"),Color("e9c6af")]
const PITCH := [4.1,3.8,5.2,6.6,4.0,5.1,3.4,6.2]
const FIR := Color("365b48")
const LAKE := Color("3c6476")
const OXBLOOD := Color("863c33")
const CEDAR := Color("9c6e49")
const TILES := Color("97543f")
const COPPER := Color("596865")

var house_count := 0

func build() -> void:
	residential = true
	_gate()
	# Plot boundaries follow the road normals. Keep openings for the
	# church, clock tower, delivery bay, alley and bridge approaches.
	_row(-1,902,920,1)
	_row(-1,920,994,8)
	_row(-1,1066,1099,4)
	_row(1,1005,1050,5)
	_row(1,1050,1105,3)
	_row(1,1105,1170,6)
	_row(1,1170,1270,13)
	_row(1,1270,1324,5)
	for d: int in [-1025,-1107,-1123,-1138,-1378,-1395,-1413,1378,1395]:
		facing(absi(d),signi(d),12.8 if d==-1107 else 9.3)
		_plot(.82)
	_centre()
	batch("OldTown")
	_promenade()
	batch("Lakefront")
	_salt_bridge()
	batch("Salzstadel")
	_detours()
	batch("Backstreets")

func _row(side: int,start: float,end: float,count: int) -> void:
	var step := (end-start)/count
	for i in count:
		var d := start+(i+.5)*step
		facing(d,side,9.85)
		# Fit both eaves between the two parcel boundaries. On the outside
		# of the square the street facade is narrower than the back lot.
		var half := INF
		for edge: int in SIDES:
			var border: Transform3D = course.frame(d+edge*.5*step)
			var local := border.inverse()*m.transform
			var room := absf(local.origin.z)-absf(local.basis.z.z)*4.8
			half = minf(half,room/absf(local.basis.x.z))
		var width := 9.0+_style(house_count)%3
		_plot((2*half-.1)/(width+.76))

func _plot(scale_x: float) -> void:
	m.transform = m.transform.scaled_local(Vector3(scale_x,1,.92))
	_house(house_count)
	house_count += 1
	if house_count%8==0:
		batch("Houses%d" % house_count)

func _style(number: int) -> int:
	return (number*5+number/8)%8

func _house(number: int) -> void:
	var kind := _style(number)
	var w := 9.0+kind%3
	var floors := 2+kind%2
	var depth := 9.6
	var h := floors*3.07+.45
	var front := depth*.5
	var stucco: Color = FRONTS[kind]
	var roof_tint: Color = [TILES,Color("824535"),Color("95543e"),SLATE][kind%4]
	var shutters: Color = [FIR,LAKE,OXBLOOD,COPPER][(number/2)%4]
	var timber := kind in [0,3,7]
	var shop := number%3==0
	var trim := Color("584036") if timber else stucco.darkened(.16)
	m.tile = M.PLASTER
	m.box(Vector3.UP*(h*.5-1),Vector3(w,h+2,depth),stucco)
	m.tile = M.STONE
	m.box(Vector3.DOWN*.49,Vector3(w+.13,1.81,depth+.13),STONE)
	m.tile = M.BARK if timber else M.PLASTER
	for f in range(1,floors+1):
		m.box(Vector3.UP*(f*3.07+.33),Vector3(w+.17,.16,depth+.17),trim)
	# Four posts and paired diagonal braces frame the upper-storey infill.
	if timber:
		for s: int in SIDES:
			for x: float in [w*.5-.09,w/6]:
				m.box(Vector3(s*x,(h+3.4)*.5,front),Vector3(.17,h-3.4,.13),trim)
			for f in range(1,floors):
				var corner := Vector3(s*(w*.5-.17),f*3.07+.41,front+.01)
				m.beam(corner,corner+Vector3(-s*.79,2.9,0),.13,trim)
	# Put full casements on the returns visible when approaching a bend.
	var pose := m.transform
	for side: int in SIDES:
		m.transform = pose.rotated_local(Vector3.UP,side*PI/2)
		for f in floors:
			for k in [-1,0,1]:
				window(Vector3(k*3.04,f*3.07+1.93,w*.5+.036),1.02,1.39)
	m.transform = pose
	for col in 3:
		var x := (col-1)*w/3
		for f in floors:
			var p := Vector3(x,f*3.07+1.93,front+.045)
			if col==1 and f==0:
				m.tile = M.BOARDS
				m.box(Vector3(0,1.34,front+.066),Vector3(1.63,2.73,.14),trim)
				m.box(Vector3(0,1.29,front+.14),Vector3(1.4,2.6,.062),shutters)
				m.tile = M.WINDOW
				m.box(Vector3(0,1.87,front+.171),Vector3(1.07,1.07,.03),LAKE)
				m.tile = M.STEEL
				m.box(Vector3(.52,1.13,front+.206),Vector3(.19,.035,.067),GOLD)
			elif shop and not f:
				window(p-Vector3.UP*.15,2.21,2.13)
			else:
				window(p,1.16,1.57,shutters,f==1 and number%4==1)
	if shop:
		var title: String = SIGNS_SHOPS[number/3%SIGNS_SHOPS.size()]
		enamel(Vector3(0,3.37,front+.114),title,.62,shutters)
		if number%2==0:
			m.tile = M.FABRIC
			for side: int in SIDES:
				m.box(Vector3(side*w/3,2.72,front+.66),Vector3(2.59,.066,1.36),shutters,Basis(Vector3.RIGHT,.29))
	var rise: float = PITCH[kind]*.89
	var hip := 2.3 if kind in [2,5] else 0.0
	var parallel := kind in [1,4,6]
	if parallel:
		m.transform = pose.rotated_local(Vector3.UP,PI/2)
		roof(depth,w,h,rise,roof_tint,stucco)
		m.transform = pose
	else:
		roof(w,depth,h,rise,roof_tint,stucco,hip)
		if not hip:
			window(Vector3(0,h+rise*.37,front+.042),.99,1.24,shutters)
			if timber:
				m.tile = M.BARK
				for s: int in SIDES:
					m.beam(Vector3(w*s*.47,h,front+.04),Vector3(0,h+rise-.23,front+.04),.13,trim)
	m.tile = M.STEEL
	m.bar(Vector3(w*.5+.064,-.33,front-.3),Vector3(w*.5+.064,h-.12,front-.3),.065,COPPER)
	m.tile = M.STONE
	m.box(Vector3(1.6,h+rise*.68,-1.6),Vector3(.74,rise*.71+.38,.79),Color("925441"))
	m.box(Vector3(1.6,h+rise*1.035+.23,-1.6),Vector3(.88,.14,.93),SLATE)

func _dial(p: Vector3,r: float,fixed_hands := true) -> void:
	m.cylinder(p,r,.43,INK,20,-1,FACE)
	m.cylinder(p+Vector3.BACK*.12,r*.88,.42,CREAM,20,-1,FACE)
	for i in 12:
		var rot := Basis(Vector3.BACK,i*PI/6)
		m.box(p+rot.y*r*.74+Vector3.BACK*.34,Vector3(.14,.37,.09),BEAM,rot)
	if fixed_hands:
		m.beam(p+Vector3.BACK*.45,p+Vector3(-.2,.56,.0)*r+Vector3.BACK*.45,.18,INK)
		m.beam(p+Vector3.BACK*.45,p+Vector3(.4,.14,.0)*r+Vector3.BACK*.45,.21,INK)

func _gate() -> void:
	# The former city wall ends in two short, free-standing piers.
	for side: int in SIDES:
		at(885,side*7.7,0,0,false)
		m.tile = M.STONE
		m.box(Vector3.UP*2.35,Vector3(2.1,7.6,2.4),STONE)
		m.box(Vector3.UP*6.23,Vector3(2.48,.46,2.76),LIME)
		m.tile = M.ROOF
		m.cylinder(Vector3.UP*7.05,1.59,1.28,SLATE,4,.13)
		lantern(Vector3(side*1.38,0,1.48),3.7)
		if side>0:
			enamel(Vector3(0,3.25,1.226),"STOLBERG",.344,NAVY)
	facing(950,1,16.3)
	m.tile = M.PLASTER
	m.box(Vector3.UP*6,Vector3(24,16,14),LIME)
	roof(24,14,14,9,SLATE,LIME)
	m.tile = M.PLASTER
	m.box(Vector3(0,12,7),Vector3(8,28,8),FRONTS[0])
	m.tile = M.STONE
	for h: int in [1,15,24,26]:
		m.box(Vector3(0,h,7),Vector3(8.7,.58,8.64),STONE)
	m.tile = M.BARK
	m.box(Vector3(0,1.67,11.06),Vector3(3.83,4.73,.27),BEAM)
	m.cylinder(Vector3(0,3.98,11.06),1.915,.27,BEAM,16,-1,FACE)
	m.box(Vector3(0,2.54,11.23),Vector3(.1,5.61,.12),IRON)
	for s: int in SIDES:
		for h: int in [1,4]:
			m.box(Vector3(s*.99,h,11.23),Vector3(1.63,.19,.12),IRON)
	m.tile = M.PAINT
	_dial(Vector3(0,19,11),3)
	m.tile = M.ROOF
	m.cylinder(Vector3(0,27,7),6,4,SLATE,8,2.8)
	m.cylinder(Vector3(0,31,7),2.8,4,SLATE,8,3.55)
	m.cylinder(Vector3(0,37,7),3.7,9,SLATE,8,.13)
	m.tile = M.PAINT
	m.box(Vector3(0,42,7),Vector3(.42,6,.45),GOLD)
	m.box(Vector3(0,43.6,7),Vector3(3.42,.43,.45),GOLD)
	for s: int in SIDES:
		# Leaded lancet windows and stone buttresses on both nave walls.
		for j in 3:
			window(Vector3(s*(5.6+2.34*j),7.2,7.1),.85,5.6,STONE)
			var p := Vector3(s*12.07,7,4.2*(j-1))
			m.tile = M.STONE
			m.box(p,Vector3(.34,6.14,2.1),STONE)
			m.box(p+Vector3.DOWN*3.1,Vector3(.54,.26,2.5),STONE)
			m.cylinder(p+Vector3.UP*3.01,1.05,.34,STONE,10,-1,AXLE)
			m.tile = M.WINDOW
			m.box(p,Vector3(.39,5.76,1.61),LAKE)
			m.cylinder(p+Vector3.UP*2.83,.8,.39,LAKE,10,-1,AXLE)
			m.tile = M.PLASTER
			m.box(p,Vector3(.48,6.49,.12),WHITE)
			for k: int in SIDES:
				m.box(p+Vector3.UP*1.08*k,Vector3(.48,.12,1.59),WHITE)
		m.tile = M.STONE
		for j in 4:
			m.box(Vector3(s*12,4.84,4.2*(j-1.5)),Vector3(1.34,11.38,.71),STONE)
	# The dial and its animated hands share a datum on the square.
	at(1050,-11.6,0,0,false)
	m.tile = M.STONE
	m.box(Vector3.UP*1.48,Vector3(10,6.6,9),STONE)
	m.tile = M.PLASTER
	m.box(Vector3.UP*11.2,Vector3(9.8,12.86,9),LIME)
	roof(9.8,9,17.63,6.5,TILES,CREAM,2.8)
	m.tile = M.BARK
	m.box(Vector3(0,1.95,4.58),Vector3(2.84,4.51,.18),BEAM)
	for h in [4.85,10.48,17.36]:
		m.box(Vector3.UP*h,Vector3(10.1,.19,9.18),OXBLOOD)
	for side: int in SIDES:
		window(Vector3(side*3.23,7.61,4.6),1.46,2.63,OXBLOOD,true)
		window(Vector3(side*3.32,2.65,4.6),1.37,2.15,OXBLOOD)
		lantern(Vector3(side*4.68,0,5.13))
	window(Vector3(0,7.61,4.6),1.46,2.63,OXBLOOD)
	_dial(Vector3(0,14.61,4.6),2.4,false)
	enamel(Vector3(2.23,1.74,4.527),"RATHAUS",.31,NAVY)

func _centre() -> void:
	at(1220,-15)
	fountain(5.3)
	for i in 6:
		at(1176+i*17,-10,PI/2)
		if i not in [2,3]:
			stall(OXBLOOD if i%2 else FIR,["ÄPFEL","KÄSE","","","BROT","HONIG"][i])
		at(1186+i*17,7.1)
		lantern(Vector3.ZERO)
		flower_box(Vector3(1.2,.19,0),1.58)
	pull_off(-1106,8.5)
	park(Vector3.ZERO,2,LAKE)
	pull_off(900,9)
	park(Vector3.ZERO,Vehicles.POLICE,Color("edece1"))
	for i in 5:
		at(1114+i*2,-7.6,.18*i)
		m.tile = M.BOARDS
		m.box(Vector3.UP*.53,Vector3(1.3,1.22,1.12),OAK)
		m.box(Vector3.UP*1.14,Vector3(.24,.021,1.12),CREAM)
		m.box(Vector3(.4,1.14,0),Vector3(.38,.022,.28),WHITE)
	for d in [910,996,1436]:
		facing(d,1,6.65)
		_linden(d)
	for d in [928,972,1088,1369,1414]:
		facing(d,1,2.9)
		_seat()
	at(1336,0,0,0,false)
	for s: int in SIDES:
		m.tile = M.STONE
		for k in 3:
			m.box(Vector3(s*6.82,-5,-8+k*7),Vector3(.93,6,1.64),STONE)

# Planted forecourts inside the gap in the natural tree distribution.
func _linden(d: int) -> void:
	m.tile = M.STONE
	m.cylinder(Vector3.ZERO,2.36,.74,STONE,12)
	m.tile = M.PASTURE
	m.cylinder(Vector3.UP*.4,2.14,.11,GRASS,12)
	m.tile = M.BARK
	m.cylinder(Vector3.UP*2.15,.42,4.96,BEAM,7,.25)
	for k in 5:
		var p := Vector3(1.14,4.89+.44*k,0).rotated(Vector3.UP,d+2.42*k)
		m.tile = M.BARK
		m.beam(Vector3.UP*2.44,p,.23,BEAM)
		m.tile = M.FOLIAGE
		var tint := Color("58792c").lightened(.024*k)
		m.cylinder(p,1.29,2.37,tint,7,1.89)
		m.cylinder(p+Vector3.UP*2.17,1.89,1.97,tint.lightened(.084),7,.56)

func _seat() -> void:
	m.tile = M.BOARDS
	for i in 3:
		m.box(Vector3(0,.64,i*.27-.27),Vector3(3.12,.13,.23),CEDAR)
		m.box(Vector3(0,1.06+i*.25,-.39-.03*i),Vector3(3.12,.19,.12),CEDAR)
	m.tile = M.STEEL
	for s: int in SIDES:
		m.box(Vector3(1.16*s,.27,0),Vector3(.16,.76,.76),FIR)
		m.box(Vector3(1.16*s,.92,-.39),Vector3(.15,1.41,.16),FIR,Basis(Vector3.RIGHT,-.11))

func _promenade() -> void:
	facing(1480,-1,16)
	_inn()
	facing(1530,1,13)
	_boathouse(true)
	facing(1640,-1,12)
	_boathouse(false)
	facing(1734,-1,10)
	_pavilion()
	batch("Waterfront")
	# Retain a clear loading area for barrel deliveries at station 1880.
	for lot: Vector3i in [Vector3i(1542,-17,4),Vector3i(1597,-17,7),Vector3i(1695,-17,13),
			Vector3i(1794,-17,5),Vector3i(1848,-12,13),Vector3i(1896,-12,7),Vector3i(1924,-12,2),
			Vector3i(1866,17,1),Vector3i(1476,17,3)]:
		facing(lot.x,signi(lot.y),absi(lot.y))
		_house(lot.z)
		if lot.x in [1695,1896]:
			batch("QuayHouses%d"%lot.x)
	facing(1918,1,12)
	_boathouse(true)
	for d in [-1450,1510,-1535,1580,-1602,-1675,-1704,1712,-1774,-1812,1860,1890,-1950]:
		facing(absi(d),signi(d),6.65)
		_linden(d)
	batch("Promenade")
	for bay: Vector2i in [Vector2i(-1508,0),Vector2i(-1552,1),Vector2i(-1588,2),
			Vector2i(-1714,1),Vector2i(-1800,0),Vector2i(1901,2),Vector2i(1934,1)]:
		var side := signi(bay.x)
		var d := absi(bay.x)
		pull_off(bay.x,course.width(d)*.5+3.8,PI if side>0 else 0)
		park(Vector3.ZERO,[Vehicles.SALOON,Vehicles.ESTATE,Vehicles.HATCH][bay.y],[OXBLOOD,STEEL,FIR][bay.y])
		if d in [1588,1800]:
			batch("Bays%d"%d)
	for d in [-1568,1556,1742,1878,1950]:
		facing(absi(d),signi(d),4)
		_seat()
		flower_box(Vector3(2.94,.19,0),1.7)
	for d in [1466,1517,1599,1613,1664,1698,1756,1778,1855,1897,1940]:
		for s: int in SIDES:
			if d==1466 and s<0:
				continue
			facing(d,s,1.8)
			lantern(Vector3.ZERO,4.15)
	for span: Vector3i in [Vector3i(1512,1576,-1),Vector3i(1596,1620,-1),
			Vector3i(1664,1716,-1),Vector3i(1752,1820,-1),
			Vector3i(1452,1508,1),Vector3i(1552,1604,1),Vector3i(1852,1896,1)]:
		_hedge(span.x,span.y,span.z)
	for d in [1530,1918]:
		facing(d,1,3.8)
		_rowboat()

# Stone borders with clipped privet divide front gardens from the walk.
# Sample each joint so the plinth follows both the bends and the grade.
func _hedge(start: int,finish: int,side: int) -> void:
	var previous := Vector3.ZERO
	for d in range(start,finish+1,4):
		facing(d,side,9.12)
		if d>start:
			var p := m.transform.affine_inverse()*previous
			m.tile = M.STONE
			m.beam(p,Vector3.ZERO,1.18,STONE)
			m.tile = M.FOLIAGE
			var h := Vector3.UP*(.83+.07*cos(d))
			m.beam(p+h,h,.94,Color("537332") if d%8 else Color("567835"))
		if d in [start,finish]:
			m.tile = M.STONE
			m.box(Vector3.UP*.49,Vector3(1.32,2.03,1.28),STONE)
			m.box(Vector3.UP*1.52,Vector3(1.47,.26,1.41),FRONTS[0])
		previous = m.transform.origin

func _inn() -> void:
	m.tile = M.PLASTER
	m.box(Vector3.UP*5.25,Vector3(22,12.5,13),FRONTS[0])
	m.tile = M.STONE
	m.box(Vector3.DOWN*.41,Vector3(22.36,2.1,13.32),STONE)
	m.tile = M.BOARDS
	m.box(Vector3(0,1.78,6.64),Vector3(2.66,3.82,.38),FIR)
	for h: float in [4.1,7.8,11.44]:
		m.box(Vector3.UP*h,Vector3(22.45,.31,13.41),CEDAR)
	for i in 7:
		var x := (i-3)*3.11
		for j in 3:
			if j or i!=3:
				window(Vector3(x,2.21+j*3.62,6.59),1.3,1.8,FIR,j==2)
	# Top-floor timber gallery with a carved railing.
	m.tile = M.BOARDS
	m.box(Vector3(0,7.67,7.54),Vector3(22,.18,1.93),BEAM)
	m.box(Vector3(0,8.82,8.41),Vector3(22,.17,.22),CEDAR)
	for i in 39:
		m.box(Vector3((i-19)*.57,8.23,8.41),Vector3(.11,1.12,.11),CEDAR)
	roof(22,13,11.54,6.65,SLATE,FRONTS[0],4.6)
	enamel(Vector3(0,4.12,6.733),"GASTHOF AM SEE",.72,FIR)
	for s: int in SIDES:
		for i in 2:
			var p := Vector3(s*(4.32+4.4*i),0,10.32)
			m.tile = M.STEEL
			m.cylinder(p+Vector3.UP*1.87,.08,4.1,IRON,6)
			m.tile = M.BOARDS
			m.cylinder(p+Vector3.UP*1.02,1.23,.17,CEDAR,10)
			m.tile = M.FABRIC
			m.cylinder(p+Vector3.UP*3.48,2.01,.71,WHITE if i else FIR,10,.16)
			for k in 3:
				var turn := Basis(Vector3.UP,k*TAU/3)
				var seat := p+turn.z*1.56
				m.tile = M.BOARDS
				m.cylinder(seat+Vector3.UP*.19,.39,.82,BEAM,7)
				m.box(seat+turn.z*.36+Vector3.UP*.89,Vector3(.68,.84,.13),CEDAR,turn)

func _pavilion() -> void:
	m.tile = M.STONE
	m.cylinder(Vector3.ZERO,4.44,1.24,STONE,8)
	m.tile = M.BOARDS
	m.cylinder(Vector3.UP*.69,4.19,.18,CEDAR,8)
	for i in 8:
		var p := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8)*3.83
		var q := p.rotated(Vector3.UP,TAU/8)
		m.beam(p,p+Vector3.UP*5.01,.27,BEAM)
		m.beam(p+Vector3.UP*3.72,p.lerp(q,.35)+Vector3.UP*4.86,.24,CEDAR)
		if i not in [5,6]:
			m.beam(p+Vector3.UP*1.86,q+Vector3.UP*1.86,.16,CEDAR)
			m.beam(p+Vector3.UP*.78,q+Vector3.UP*1.86,.11,CEDAR)
			m.beam(p+Vector3.UP*1.86,q+Vector3.UP*.78,.11,CEDAR)
	m.tile = M.ROOF
	m.cylinder(Vector3.UP*6.61,4.47,3.58,SLATE,8,.28)
	m.cylinder(Vector3.UP*8.46,.39,.76,COPPER,8,.04)

func _boathouse(double_bay: bool) -> void:
	var w := 12.0 if double_bay else 10.0
	m.tile = M.STONE
	m.box(Vector3.DOWN*.45,Vector3(w+.43,2.43,10.3),STONE)
	m.tile = M.BOARDS
	m.box(Vector3.UP*3.11,Vector3(w,5.32,10),CEDAR)
	for s: int in SIDES:
		m.box(Vector3(s*w*.5,2.94,5),Vector3(.33,6,.34),BEAM)
		for j in 3:
			m.box(Vector3(s*w*.5,3.8,3*j-3),Vector3(.27,1.44,1.98),LAKE)
	var bays := 2 if double_bay else 1
	for i in bays:
		var p := Vector3((i-(bays-1)*.5)*5.45,2.36,5.14)
		m.box(p,Vector3(4.98,4.98,.32),BEAM)
		for s: int in SIDES:
			m.box(p+Vector3(s*1.15,0,.25),Vector3(2.22,4.54,.19),FIR if double_bay else OXBLOOD)
			m.beam(p+Vector3(s*.18,1.94,.38),p+Vector3(s*2.1,-2.14,.38),.21,CEDAR)
	m.box(Vector3(0,5.58,5.15),Vector3(w+.43,.38,.43),BEAM)
	roof(w,10,5.76,3.34,TILES,FRONTS[1])
	window(Vector3(0,6.97,5.1),1.11,1.53,LAKE)
	if not double_bay:
		enamel(Vector3(0,5.51,5.4),"FISCHEREI",.58,FIR)

# A clinker-built dinghy on two low trestles in front of the sheds.
func _rowboat() -> void:
	m.tile = M.BOARDS
	for s: int in SIDES:
		m.box(Vector3(1.41*s,.13,0),Vector3(.46,.59,2.37),BEAM)
		m.box(Vector3(1.14*s,.95,0),Vector3(.43,.13,1.52),CEDAR)
		var prev := Vector3(-3.16,1.24,.57*s)
		for i in 6:
			var bow := float(i+1)/6
			var p := Vector3(6.32*bow-3.16,1.23+.46*bow*bow,((1-bow)*.57+.72*sin(PI*bow))*s)
			var keel := Vector3(p.x*.83,.39,0)
			m.quad(prev,p,keel,Vector3(prev.x*.83,.39,0),WHITE)
			m.beam(prev,p,.14,LAKE)
			prev = p
	m.tri(Vector3(-3.16,1.24,-.57),Vector3(-3.16,1.24,.57),Vector3(-2.62,.39,0),LAKE)

func _salt_bridge() -> void:
	# Leave the board surface to Road. Cross braces and piers sit below
	# the deck, a low timber parapet follows the exact curve on each side.
	for d in range(1968,2104,8):
		at(d,0,0,0,false)
		var end: Transform3D = m.transform.affine_inverse()*course.frame(d+8)
		end.basis.y = Vector3.UP
		var half: float = course.width(d)*.5
		m.tile = M.BARK
		m.box(Vector3.DOWN*.64,Vector3(half*2+1.36,.62,.48),BEAM)
		for side: int in SIDES:
			var p := Vector3((half+.39)*side,0,0)
			var q: Vector3 = end*Vector3((course.width(d+8)*.5+.39)*side,0,0)
			m.tile = M.BARK
			m.box(p+Vector3.UP*.56,Vector3(.31,2.12,.34),BEAM)
			m.beam(p-Vector3.UP*.33,q-Vector3.UP*.33,.56,BEAM)
			m.beam(p-Vector3.UP*2.54,q-Vector3.UP*.33,.35,CEDAR)
			for h in [.84,1.49]:
				m.beam(p+Vector3.UP*h,q+Vector3.UP*h,.17,OAK)
			if d%16==0:
				m.tile = M.STONE
				m.box(p+Vector3.DOWN*6.87,Vector3(1.46,12.61,1.48),STONE)
				m.box(p+Vector3.DOWN*.92,Vector3(1.83,.56,1.84),STONE)
			if d%32==0 and side==-1:
				lantern(p+Vector3.LEFT*.5,3.8)
	# A single waterside warehouse with its own loading quay.
	facing(2078,1,10.35)
	m.tile = M.STONE
	m.box(Vector3.DOWN*2.38,Vector3(24,5.2,15),STONE)
	m.tile = M.BOARDS
	m.box(Vector3.UP*4.34,Vector3(22,8.26,10),CEDAR)
	roof(22,10,8.45,5.32,TILES,CEDAR,1.4)
	for x in [-9.6,-6.4,6.4,9.6]:
		window(Vector3(x,5.4,5.07),1.27,1.91,FIR)
	for x in [-4.3,0,4.3]:
		m.tile = M.BARK
		m.box(Vector3(x,3.98,5.11),Vector3(.33,7.7,.32),BEAM)
	for x in [-2.15,2.15]:
		m.box(Vector3(x,2.52,5.08),Vector3(3.84,4.68,.22),FIR)
		m.beam(Vector3(x-1.8,.47,5.25),Vector3(x+1.8,4.65,5.25),.19,WOOD)
	enamel(Vector3(0,6.57,5.30),"SALZSTADEL",.61,OXBLOOD)
	for x in [-8.6,-6.55,7.2]:
		_crate(Vector3(x,.24,6.28),1.66)

func _crate(p: Vector3,height: float) -> void:
	m.tile = M.BOARDS
	m.box(p+Vector3.UP*height*.5,Vector3(1.77,height,1.85),OAK)
	for s: int in SIDES:
		m.box(p+Vector3(s*.61,height*.5,0),Vector3(.14,height+.04,1.91),BEAM)

func _detours() -> void:
	for branch in range(1,6):
		var side: int = course.FORKS[branch-1][2]
		var approach: int = course.FORKS[branch-1][0]-5
		at(approach,side*(course.width(approach)*.5+3.4),0,0,false)
		var title: String = ["Backhaus","Lagerhof","Viehhof","Burgtor","Sägewerk"][branch-1]
		var foot := sign_base().y if m.classic else -.71
		m.cylinder(Vector3.UP*((3.03+foot)*.5),.077,3.03-foot,STEEL,6)
		direction(Vector3(0,3.1,.13),title,side,branch==4)
		if branch==5:
			continue
		# Open alleys, yards and garden walls. End each bay on the next
		# road normal so there are no overlapping walls at bends.
		var edge: int = [20,19,29,21][branch-1]
		var length: int = [25,45,30,50][branch-1]
		for j in range(edge,edge+length,5):
			at(j,0,0,branch,false)
			var local := m.transform.affine_inverse()
			var end: Transform3D = local*course.frame(j+5,branch)
			end.basis.y = Vector3.UP
			for s: int in SIDES:
				var p := Vector3(s*4.44,0,0)
				var q := end*p
				if branch==3:
					m.tile = M.BARK
					m.box(p+Vector3.UP*.62,Vector3(.18,1.85,.18),BEAM)
					for h in [.5,1.2]:
						m.beam(p+Vector3.UP*h,q+Vector3.UP*h,.14,OAK)
					continue
				var height := 2.25 if branch==4 else 1.16
				var wall := Vector3.UP*height
				m.tile = M.STONE
				m.quad(p+Vector3.DOWN*2,p+wall,q+wall,q+Vector3.DOWN*2,STONE)
				m.beam(p+wall,q+wall,.35,CREAM)
				if branch==2 and j%2==0:
					_crate(p-Vector3.RIGHT*s*.66,1.51)
				if (j-edge)%20==0 and s<0:
					lantern(p+Vector3.LEFT*.22,3.45)
		if branch in [1,3,4]:
			var ratio := .39 if branch==1 else .69
			var distance: float = course.lengths[branch]*ratio
			at(distance,0,0,branch,false)
			var width: float = course.width(distance,branch)
			m.tile = M.BARK
			for s: int in SIDES:
				var height := 1.7 if branch==3 else 4.12
				m.box(Vector3(s*(width*.5+.2),height*.5-.18,0),Vector3(.4,height+.52,.51),BEAM)
