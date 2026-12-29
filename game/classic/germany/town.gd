extends "village.gd"
## A walled market town, a lakeside road and a covered salt bridge.
## The churchyard, market island and inn have their own building lots.
const FRONTS := [Color("f4e7ca"),Color("e9cf9d"),Color("d4d7c0"),Color("d7aa8b"),
	Color("fff0d4"),Color("e4bf80"),Color("cad3c3"),Color("e9c6af")]
const PITCH := [4.1,3.8,5.2,6.6,4.0,5.1,3.4,6.2]
const FIR := Color("365b48")
const LAKE := Color("3c6476")
const OXBLOOD := Color("863c33")
const CEDAR := Color("9c6e49")
const TILES := Color("aa563a")
const COPPER := Color("596865")

func build() -> void:
	_gate()
	var lot := 0
	# On the inside of a tight bend less ground is available behind the
	# frontage. Leave those plots open rather than intersecting roofs.
	for side: int in SIDES:
		for d: int in [909,926,943,960,978,994,1010,1025,1074,1090,1106,1122,1138,1154,1171,
				1189,1207,1227,1246,1265,1286,1302,1318,1378,1395,1413]:
			if side<0 and (d==1010 or d>=1140 and d<=1318) or side>0 and (d<1010 or d in [1090,1413]):
				continue
			facing(d,side,9.3 if d<1140 or d>1318 else 12.35)
			# Recess the shop front for the delivery bay beside the parcels.
			if side<0 and d==1106:
				m.transform = m.transform.translated_local(Vector3.FORWARD*3.5)
			m.transform = m.transform.scaled_local(Vector3(.82,1,.92))
			_house(lot)
			lot += 1
			if lot%8==0:
				batch("Houses%d" % lot)
	_centre()
	batch("OldTown")
	_promenade()
	batch("Lakefront")
	_salt_bridge()
	batch("Salzstadel")
	_detours()
	batch("Backstreets")

func _house(number: int) -> void:
	var kind := (number*5+number/8)%8
	var w := 9.0+kind%3
	var floors := 2+kind%2
	var depth := 9.6
	var h := floors*3.4+.68
	var front := depth*.5
	var stucco: Color = FRONTS[kind]
	var roof_tint: Color = [TILES,Color("883e2b"),Color("b76945"),SLATE][kind%4]
	var shutters: Color = [FIR,LAKE,OXBLOOD,COPPER][(number/2)%4]
	var timber := kind in [0,3,7]
	var trim := BEAM if timber else stucco.darkened(.17)
	m.tile = M.PLASTER
	m.box(Vector3.UP*(h*.5-1),Vector3(w,h+2,depth),stucco)
	m.tile = M.STONE
	m.box(Vector3.DOWN*.49,Vector3(w+.24,2.1,depth+.22),STONE)
	m.tile = M.BARK if timber else M.PLASTER
	for f in floors+1:
		m.box(Vector3.UP*(f*3.4+.45),Vector3(w+.38,.34 if timber else .2,depth+.47),trim)
	for s: int in SIDES:
		for edge: int in SIDES:
			m.box(Vector3(s*w*.5,h*.5,edge*front),Vector3(.32,h,.4),trim)
		for f in range(1,floors):
			var base := Vector3(s*(w*.5+.09),f*3.4+.43,-front)
			for k in 3:
				var p := base+Vector3.BACK*k*3.2
				if timber:
					m.beam(p,p+Vector3(0,3.4,3.18),.24,BEAM)
					if kind%3:
						m.beam(p+Vector3.UP*3.4,p+Vector3.BACK*3.18,.24,BEAM)
				else:
					m.tile = M.WINDOW
					m.box(p+Vector3(0,1.73,1.6),Vector3(.12,1.74,1.1),LAKE)
					m.tile = M.PLASTER
					m.box(p+Vector3(0,.82,1.6),Vector3(.29,.2,1.51),WHITE)
	if timber:
		for s: int in SIDES:
			m.box(Vector3(w*s/6,h*.5,front+.09),Vector3(.27,h,.3),BEAM)
	for col in 3:
		var x := (col-1)*w/3
		for floor_index in floors:
			var p := Vector3(x,floor_index*3.4+2.18,front+.16)
			if col==1 and floor_index==0:
				m.tile = M.BOARDS
				m.box(p-Vector3.UP*.62,Vector3(2.12,3,.34),BEAM)
				m.box(p-Vector3.UP*.62+Vector3.BACK*.2,Vector3(1.76,2.78,.23),shutters)
				m.box(p+Vector3(0,.06,.33),Vector3(1.23,.8,.07),LAKE)
				m.cylinder(p+Vector3(.49,-.76,.36),.13,.14,GOLD)
			else:
				window(p,1.21,1.54,shutters,floor_index>0 and number%3==0)
	if number%3==0:
		var title: String = SIGNS_SHOPS[number/3%SIGNS_SHOPS.size()]
		plaque(Vector3(0,3.63,front+.48),title,minf(w-.6,1+title.length()*.72),1.04,shutters)
		if number%2==0:
			m.tile = M.FABRIC
			for i in 12:
				m.box(Vector3((i-5.5)*w/12,2.85,front+1.11),Vector3(w/12,.15,1.74),
					shutters if i%2 else WHITE,Basis(Vector3.RIGHT,.32))
	var rise: float = PITCH[kind]
	var hip := 2.3 if kind in [2,5,7] else 0.0
	roof(w,depth,h,rise,roof_tint,stucco,hip)
	if not hip:
		window(Vector3(0,h+rise*.37,front+.08),1.1,1.38,shutters)
		if timber:
			for s: int in SIDES:
				m.beam(Vector3(w*s*.5,h,front+.18),Vector3(0,h+rise,front+.18),.26,BEAM)
				m.beam(Vector3(w*s*.25,h,front+.16),Vector3(w*s*.25,h+rise*.53,front+.16),.24,BEAM)
	m.tile = M.STEEL
	m.bar(Vector3(w*.5+.2,-.33,front-.3),Vector3(w*.5+.2,h-.31,front-.3),.12,COPPER)
	m.tile = M.STONE
	m.box(Vector3(2,h+rise*.66,-1.63),Vector3(1.29,rise+1.4,1.48),BRICK)
	m.box(Vector3(2,h+rise*1.16+.75,-1.63),Vector3(1.54,.48,1.8),BEAM)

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
	at(890,0,0,0,false)
	arch(12,9.8,5.6)
	roof(18,6,13,4.6,SLATE,FRONTS[0],1.7)
	plaque(Vector3(0,11.31,3),"STOLBERG",8.6,1.66,FIR)
	for s: int in SIDES:
		window(Vector3(s*6.57,11.38,2.88),1.04,1.51,FIR)
		lantern(Vector3(s*6.4,0,3.7))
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
	at(1050,0,0,0,false)
	arch(13,10,9,STONE)
	m.tile = M.PLASTER
	m.box(Vector3.UP*14.64,Vector3(28,6.1,9),LIME)
	roof(28,9,17.63,6.5,TILES,CREAM,3.42)
	for side: int in SIDES:
		m.tile = M.STONE
		m.box(Vector3(side*11,5.3,0),Vector3(6,14,9),STONE)
		for j in 3:
			window(Vector3(side*(4.4+j*3.58),14.97,4.6),1.27,2.48,OXBLOOD,true)
		window(Vector3(side*11,7.88,4.55),1.53,2.15,OXBLOOD)
		lantern(Vector3(side*9.58,0,5.13))
	_dial(Vector3(0,14.61,4.6),2.4,false)
	plaque(Vector3(0,10.96,4.7),"RATHAUS",7.1,1.38,OXBLOOD)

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
	at(1106,-8.5)
	park(Vector3.ZERO,2,LAKE)
	at(900,9)
	var first := m.points.size()
	truck(m,Vector3.ZERO,0,GREEN)
	m.box(Vector3(0,2.44,0),Vector3(1.42,.32,.49),SKY)
	m.box(Vector3(0,2.12,1.2),Vector3(.79,.12,.87),WHITE)
	vehicle(first)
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
	# Retain a clear loading area for barrel deliveries at station 1880.
	for lot: Vector3i in [Vector3i(1542,-17,4),Vector3i(1597,-17,7),Vector3i(1695,-17,13),
			Vector3i(1794,-17,5),Vector3i(1848,-12,13),Vector3i(1896,-12,7),Vector3i(1924,-12,2),
			Vector3i(1866,17,1),Vector3i(1476,17,3),Vector3i(1981,17,8)]:
		facing(lot.x,signi(lot.y),absi(lot.y))
		_house(lot.z)
	facing(1918,1,12)
	_boathouse(true)
	for d in [-1450,1510,-1535,1580,-1602,-1675,-1704,1712,-1774,-1812,1860,1890,-1950]:
		facing(absi(d),signi(d),6.65)
		_linden(d)
	for bay: Vector2i in [Vector2i(-1508,0),Vector2i(-1552,1),Vector2i(-1588,2),
			Vector2i(-1714,1),Vector2i(-1800,0),Vector2i(1901,2),Vector2i(1934,1)]:
		var side := signi(bay.x)
		var d := absi(bay.x)
		at(d,side*(course.width(d)*.5+3.8),PI if side>0 else 0)
		park(Vector3.ZERO,0,[OXBLOOD,STEEL,FIR][bay.y])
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
	m.box(Vector3(0,7.67,7.54),Vector3(22,.31,1.93),BEAM)
	m.box(Vector3(0,8.82,8.41),Vector3(22,.17,.22),CEDAR)
	for i in 39:
		m.box(Vector3((i-19)*.57,8.23,8.41),Vector3(.24,1.12,.17),CEDAR)
	roof(22,13,11.54,6.65,SLATE,FRONTS[0],4.6)
	plaque(Vector3(0,4.12,7.03),"GASTHOF AM SEE",11,1.24,FIR)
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
		plaque(Vector3(0,5.52,5.44),"FISCHEREI",6.72,1.11,FIR)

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
	# The tributary passes under the middle of the bridge. Build the
	# trusses and the adjoining store to the road's exact cross sections.
	for d in range(1968,2104,8):
		at(d,0,0,0,false)
		var end: Transform3D = m.transform.affine_inverse()*course.frame(d+8)
		end.basis.y = Vector3.UP
		var hall := d>=2056
		var width := 13.4 if hall else 6.7
		var eaves := 8.6 if hall else 6.7
		var ridge := Vector3.UP*(14.3 if hall else 10.1)
		var tiles := TILES if hall else SLATE
		m.tile = M.BARK
		m.box(Vector3.UP*eaves,Vector3(width*2,.4,.41),BEAM)
		m.beam(ridge,Vector3.UP*eaves,.32,BEAM)
		m.beam(ridge,end*ridge,.29,tiles)
		for s: int in SIDES:
			var base := Vector3(5.54*s,0,0)
			var top := base+Vector3.UP*eaves
			var edge := Vector3(width*s,-.11,0)
			var lip := Vector3((width+.6)*s,eaves-.14,0)
			var inside := Vector3(4.29*s,-.11,0)
			m.panel(inside,edge,end*edge,end*inside,CEDAR,M.BOARDS,Vector2(3,2))
			m.panel(lip,end*lip,end*ridge,ridge,tiles,M.ROOF,Vector2(2,lip.distance_to(ridge)/3.2))
			m.tile = M.BARK
			m.beam(lip,end*lip,.29,BEAM)
			m.beam(lip-Vector3.UP*.26,ridge-Vector3.UP*.26,.38,BEAM)
			m.beam(base,top,.49,BEAM)
			m.beam(top+Vector3.DOWN*2.08,top+Vector3.LEFT*2.1*s,.32,CEDAR)
			m.beam(base,end*base,.54,BEAM)
			if not hall:
				m.beam(top,end*top,.48,BEAM)
				m.beam(base+Vector3.UP*1.37,end*top,.38,CEDAR)
				m.beam(top,end*(base+Vector3.UP*1.37),.38,CEDAR)
				m.beam(base+Vector3.UP*1.37,end*(base+Vector3.UP*1.37),.28,BEAM)
				m.panel(base,end*base,end*(base+Vector3.UP*1.32),base+Vector3.UP*1.32,CEDAR,M.BOARDS,Vector2(2,.5))
				m.beam(edge,end*edge,.65,BEAM)
				m.box(Vector3(s*width*.5,-.48,0),Vector3(width,.58,.61),BEAM)
				if d%16==0:
					m.tile = M.STONE
					m.box(base+Vector3.DOWN*6.4,Vector3(1.46,12.61,1.48),STONE)
					m.box(base+Vector3.DOWN*.86,Vector3(1.8,.64,1.76),STONE)
			else:
				var upper := Vector3(width*s,eaves,0)
				var lower := edge+Vector3.DOWN*3
				m.panel(lower,end*lower,end*upper,upper,CEDAR,M.BOARDS,Vector2(2,4))
				m.tile = M.BARK
				m.beam(lower,upper,.52,BEAM)
				if d<2096:
					var centre := edge.lerp(end*edge,.5)
					var p := centre+Vector3.LEFT*s*4.74
					_crate(p,1.7)
					_crate(p+Vector3.RIGHT*s*2.14,2.1)
					if d%16==0:
						_crate(p+Vector3.UP*1.72,1.54)
					m.tile = M.WINDOW
					m.box(centre+Vector3.UP*5.73,Vector3(.58,2.36,2.62),LAKE)
					m.tile = M.BARK
					m.box(centre+Vector3.UP*5.73,Vector3(.66,.16,2.73),BEAM)
					m.box(centre+Vector3.UP*5.73,Vector3(.66,2.39,.16),BEAM)
			if d%16==0:
				_hanging_lamp(top+Vector3.LEFT*.94*s)
	# End walls sit on their respective stations, including the ramp.
	for d: int in [1968,2056,2104]:
		at(d,0,0,0,false)
		var bridge := d==1968
		var half := 6.7 if bridge else 13.4
		var y := 6.7 if bridge else 8.6
		var peak := Vector3.UP*(10.1 if bridge else 14.3)
		m.tile = M.BOARDS
		m.tri(Vector3(-half,y,0),Vector3(half,y,0),peak,CEDAR)
		for s: int in SIDES:
			m.tile = M.BARK
			m.beam(Vector3(half*s,y,0),peak,.46,BEAM)
			m.beam(Vector3(half*s*.53,y,.12),peak.lerp(Vector3(half*s,y,.21),.53),.31,BEAM)
			if not bridge:
				m.tile = M.STONE
				m.box(Vector3(9.47*s,3.83,0),Vector3(7.86,9.54,.48),STONE)
				window(Vector3(9.52*s,4.87,.29),1.81,2.42,FIR)
				m.box(Vector3(5.54*s,4.1,0),Vector3(.54,9.11,.58),BEAM)
		if bridge:
			plaque(Vector3(0,7.41,.4),"SALZBRÜCKE",6.4,1.18,FIR)
		elif d==2056:
			plaque(Vector3(0,6.43,.42),"SALZSTADEL",7.72,1.22,OXBLOOD)
			m.tile = M.BOARDS
			m.box(Vector3(0,11.02,.08),Vector3(3.21,3.53,.21),BEAM)
			m.box(Vector3(0,11.02,.23),Vector3(2.84,3.12,.18),FIR)
			m.box(Vector3(0,12.94,1.1),Vector3(.38,.34,3.66),BEAM)
			m.cylinder(Vector3(0,12.54,2.59),.46,.21,IRON,9,-1,AXLE)
			m.bar(Vector3(0,12.54,2.18),Vector3(0,10.31,2.18),.055,BEAM)

func _hanging_lamp(p: Vector3) -> void:
	m.tile = M.PAINT
	m.bar(p,p+Vector3.DOWN*.58,.07,IRON,5)
	m.cylinder(p+Vector3.DOWN*.72,.52,.33,IRON,6,.14)
	m.cylinder(p+Vector3.DOWN*1.19,.25,.68,M.glow(CREAM),6,.37)
	m.cylinder(p+Vector3.DOWN*1.59,.28,.14,IRON,6)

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
		var title: String = ["BACKHAUS","LAGERHOF","VIEHHOF","BURGTOR","SÄGEWERK"][branch-1]
		plaque(Vector3(0,3.1,0),title,5.8,1.36,FIR)
		m.box(Vector3.UP*1.1,Vector3(.18,3.2,.18),OAK)
		for s: int in SIDES:
			m.beam(Vector3(0,1.5+s*.46,.15),Vector3(side*.79,1.5,.15),.2,GOLD)
		# End the walls before they intrude into the main road. The
		# castle and the cattle shed need longer open approaches.
		if branch==5:
			at(33,0,0,branch,false)
			plaque(Vector3(0,8.14,.44),title,10.4,1.8,FIR)
			continue
		var edge: int = [20,19,29,21][branch-1]
		var length: int = [25,45,30,50][branch-1]
		at(edge-2.5,0,0,branch,false)
		var hue: Color = [FRONTS[0],CEDAR,TILES,STONE][branch-1]
		var paint: Color = [OXBLOOD,LAKE,FIR,BEAM][branch-1]
		plaque(Vector3(0,6.58,.44),title,9.3,1.9,paint)
		for j in range(edge,edge+length,5):
			at(j,0,0,branch,false)
			_corridor(j,branch,hue,j==edge,j==edge+length-5)
			m.tile = M.PAINT
			for s: int in SIDES:
				m.box(Vector3(s*4.28,1.87,0),Vector3(.38,8.28,.44),BEAM)
				if branch==1:
					m.cylinder(Vector3(s*3.64,.86,0),.73,1.81,CREAM,7,.5)
					m.cylinder(Vector3(s*3.64,1.76,0),.43,.28,OAK,7)
					m.box(Vector3(s*3.75,2.34,1.31),Vector3(1.13,.14,2.09),OAK)
					for i in 3:
						m.cylinder(Vector3(s*3.69,2.61,i*.58+.66),.22,.93,GOLD,7,-1,AXLE)
				if branch==2:
					_hanging_lamp(Vector3(s*3.47,6.18,0))
					if j%2==0:
						_crate(Vector3(s*4.02,0,0),1.65)
					else:
						barrel(m,Vector3(s*3.76,.74,0),1.22,CEDAR)
				if branch==3:
					m.cylinder(Vector3(s*3.78,.86,-1),.42,1.66,CHROME_BLUE,8,.33)
					m.cylinder(Vector3(s*3.78,1.73,-1),.37,.19,CREAM)
				if branch==4:
					barrel(m,Vector3(s*3.64,.72,0),1.24)
					m.cylinder(Vector3(s*3.96,3,.66),.16,1.2,WOOD,6)
					m.cylinder(Vector3(s*3.96,3.77,.66),.41,.86,M.glow(ORANGE),6,0)
		# The gate stands clear of the masonry where the roads converge.
		# A final full-width bay would project into the main carriageway.
		if branch==4:
			at(course.lengths[branch]*.69,0,0,branch,false)
			m.tile = M.STONE
			for s: int in SIDES:
				m.box(Vector3(s*3.37,1.54,0),Vector3(.88,5.36,.98),STONE)
			m.tile = M.BARK
			m.box(Vector3.UP*4.29,Vector3(7.84,.49,1.04),BEAM)

# Neighbouring bays meet at a common cross section. A single rectangular
# roof would cut through the sign at the curved entrance to the bakery.
func _corridor(d: float,branch: int,hue: Color,first: bool,last: bool) -> void:
	var local := m.transform.affine_inverse()
	var a: Transform3D = local*course.frame(d-2.5,branch)
	var b: Transform3D = local*course.frame(d+2.5,branch)
	a.basis.y = Vector3.UP
	b.basis.y = Vector3.UP
	var ridge := Vector3.UP*10.1
	for s: int in SIDES:
		m.tile = M.STONE if branch==4 else M.BOARDS
		var p := Vector3(4.4*s,6.2,0)
		var q := Vector3(5.2*s,6.2,0)
		var down := Vector3.DOWN*9
		m.quad(a*p,b*p,b*(p+down),a*(p+down),hue)
		m.quad(a*q,b*q,b*(q+down),a*(q+down),hue)
		m.quad(a*p,b*p,b*q,a*q,hue)
		var lip := q+Vector3(.55*s,-.02,0)
		if branch!=4:
			if branch==2:
				m.tile = M.BARK
				m.beam(a*q,a*(q+down),.37,BEAM)
				m.beam(a*q,b*q,.37,BEAM)
				m.beam(a*(q+Vector3.DOWN*4.12),b*(q+Vector3.DOWN*4.12),.34,BEAM)
				m.beam(a*(q+Vector3.DOWN*4.12),b*q,.31,BEAM)
			m.tile = M.ROOF
			m.quad(a*lip,b*lip,b*ridge,a*ridge,TILES)
			m.beam(a*lip,b*lip,.24,BEAM)
		else:
			m.box(q+Vector3(-.44*s,.48,0),Vector3(.71,1.07,1.3),STONE)
		for end: Transform3D in [a,b]:
			if (end==a and first) or (end==b and last):
				m.tile = M.STONE if branch==4 else M.BOARDS
				m.quad(end*p,end*q,end*(q+down),end*(p+down),hue)
				if branch!=4:
					m.tri(end*lip,end*(Vector3.UP*6.2),end*ridge,hue)
					m.beam(end*lip,end*ridge,.27,BEAM)
	if branch!=4:
		m.beam(a*ridge,b*ridge,.26,TILES.darkened(.2))
	else:
		m.tile = M.STONE
		var e := Vector3(4.42,6.2,0)
		var f := Vector3(-4.42,6.2,0)
		m.quad(a*e,b*e,b*f,a*f,hue)

const CHROME_BLUE := Color("9bbfcc")
