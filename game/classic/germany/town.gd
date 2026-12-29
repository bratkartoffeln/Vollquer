extends "village.gd"
## Bratwursthausen and its fairgrounds. Single building lots keep entries,
## gates and the little market island clear.
const FRONTS := [LIME,Color("f1b881"),Color("e5e8b3"),Color("e0a373"),
	Color("fff2cb"),Color("ffcc7b"),Color("bcddbf"),Color("f5bd9e")]
const PITCH := [4.1,3.8,5.2,6.6,4.0,5.1,3.4,6.2]

func build() -> void:
	_gate()
	var lot := 0
	for side: int in SIDES:
		for d: int in [909,926,943,960,978,994,1010,1025,1074,1090,1106,1122,1138,1154,1171,
				1189,1207,1227,1246,1265,1286,1302,1318,1378,1395,1413]:
			if side<0 and d>=1140 and d<=1318 or side>0 and d in [943,960,978]:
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
	_neighbours()
	batch("OldTown")
	_fair()
	batch("Oktoberfest")
	_tent()
	batch("Festzelt")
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
	var roof_tint: Color = [BRICK,Color("a63520"),Color("db6c39"),SLATE][kind%4]
	var shutters: Color = [GREEN,SKY,RED,Color("307c6b")][(number/2)%4]
	m.tile = M.PLASTER
	m.box(Vector3.UP*(h*.5-1),Vector3(w,h+2,depth),stucco)
	m.tile = M.STONE
	m.box(Vector3.DOWN*.49,Vector3(w+.24,2.1,depth+.22),STONE)
	m.tile = M.BARK
	for f in floors+1:
		m.box(Vector3.UP*(f*3.4+.45),Vector3(w+.38,.38,depth+.47),BEAM)
	for s: int in SIDES:
		for edge: int in SIDES:
			m.box(Vector3(s*w*.5,h*.5,edge*front),Vector3(.32,h,.4),BEAM)
		for f in range(1,floors):
			var base := Vector3(s*(w*.5+.09),f*3.4+.43,-front)
			for k in 3:
				var p := base+Vector3.BACK*k*3.2
				m.beam(p,p+Vector3(0,3.4,3.18),.24,BEAM)
				if kind%3:
					m.beam(p+Vector3.UP*3.4,p+Vector3.BACK*3.18,.24,BEAM)
	for col in 4:
		var x := w*(col/3.0-.5)
		m.box(Vector3(x,h*.5,front+.09),Vector3(.27,h,.3),BEAM)
	for col in 3:
		var x := (col-1)*w/3
		for floor_index in floors:
			var p := Vector3(x,floor_index*3.4+2.18,front+.16)
			if col==1 and floor_index==0:
				m.tile = M.BOARDS
				m.box(p-Vector3.UP*.62,Vector3(2.12,3,.34),BEAM)
				m.box(p-Vector3.UP*.62+Vector3.BACK*.2,Vector3(1.76,2.78,.23),shutters)
				m.cylinder(p+Vector3(.49,-.76,.36),.13,.14,GOLD)
			else:
				window(p,1.21,1.54,shutters,floor_index>0 and number%3==0)
	if number%2==0:
		plaque(Vector3(0,3.52,front+.54),SIGNS_SHOPS[number/2%10],w-.3,1.42,shutters)
		for i in 12:
			m.box(Vector3((i-5.5)*w/12,2.84,front+1.11),Vector3(w/12,.15,1.74),
				shutters if i%2 else WHITE,Basis(Vector3.RIGHT,.32))
	var rise: float = PITCH[kind]
	roof(w,depth,h,rise,roof_tint,stucco,2.3 if kind in [2,5,7] else 0.0)
	if not kind in [2,5,7]:
		window(Vector3(0,h+rise*.37,front+.08),1.1,1.38,shutters)
		for s: int in SIDES:
			m.beam(Vector3(w*s*.5,h,front+.18),Vector3(0,h+rise,front+.18),.26,BEAM)
			m.beam(Vector3(w*s*.25,h,front+.16),Vector3(w*s*.25,h+rise*.53,front+.16),.24,BEAM)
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
	roof(18,6,13,4.6,BRICK,LIME)
	plaque(Vector3(0,11.31,3),"BRATWURSTHAUSEN",14,2.1,RED)
	for s: int in SIDES:
		banner(Vector3(s*7.7,12,2.4),5.2,[INK,RED,GOLD])
		lantern(Vector3(s*6.4,0,3.7))
	facing(950,1,16.3)
	m.tile = M.PLASTER
	m.box(Vector3.UP*6,Vector3(24,16,14),LIME)
	roof(24,14,14,9,SLATE,LIME)
	m.box(Vector3(0,12,7),Vector3(8,28,8),CREAM)
	_dial(Vector3(0,19,11),3)
	m.cylinder(Vector3(0,27,7),6,4,SLATE,8,2.8)
	m.cylinder(Vector3(0,31,7),2.8,4,SLATE,8,3.55)
	m.cylinder(Vector3(0,37,7),3.7,9,SLATE,8,.13)
	m.box(Vector3(0,42,7),Vector3(.42,6,.45),GOLD)
	m.box(Vector3(0,43.6,7),Vector3(3.42,.43,.45),GOLD)
	for s: int in SIDES:
		for j in 3:
			window(Vector3(s*(5.6+2.34*j),7.2,7.1),.85,5.6,STONE)
	at(1050,0,0,0,false)
	arch(13,10,9,BRICK)
	m.tile = M.PLASTER
	m.box(Vector3.UP*14.64,Vector3(28,6.1,9),LIME)
	roof(28,9,17.63,6.5,BRICK,CREAM,3.42)
	for side: int in SIDES:
		m.box(Vector3(side*11,5.3,0),Vector3(6,14,9),BRICK)
		for j in 3:
			window(Vector3(side*(4.4+j*3.58),14.97,4.6),1.27,2.48,RED,true)
		banner(Vector3(side*7,16,4.85),7,[SKY,WHITE])
	_dial(Vector3(0,14.61,4.6),2.4,false)
	plaque(Vector3(0,10.96,4.7),"RATHAUS",8.6,1.62,RED)

func _centre() -> void:
	at(1220,-15)
	fountain(5.3)
	sausage(m,Vector3(0,5.1,0),2.1)
	for i in 6:
		at(1176+i*17,-10,PI/2)
		if i not in [2,3]:
			stall(RED if i%2 else GREEN,["ÄPFEL","KÄSE","BROT","KAFFEE","SENF","BREZEL"][i])
		at(1186+i*17,7.1)
		lantern(Vector3.ZERO)
		for j in 3:
			m.box(Vector3(1.5,.4,-j*1.05),Vector3(1,.86,.92),OAK)
			m.cylinder(Vector3(1.5,.93,-j*1.05),.41,.4,RED if j%2 else GOLD,7)
	at(1106,-8.5)
	park(Vector3.ZERO,2,GOLD)
	at(900,9)
	var first := m.points.size()
	truck(m,Vector3.ZERO,0,GREEN)
	m.box(Vector3(0,2.44,0),Vector3(1.42,.32,.49),SKY)
	m.box(Vector3(0,2.12,1.2),Vector3(.79,.12,.87),WHITE)
	vehicle(first)
	for i in 12:
		at(1365+6*i,(-1 if i%2 else 1)*10.8,PI/2)
		bench(Vector3.ZERO)
		person(m,Vector3(0,.5,-1.24),HUES[i%6])
		if i%2:
			barrel(m,Vector3(2.83,.72,0),1.27)
			m.cylinder(Vector3(-.52,1.6,0),.17,.82,GOLD,7,.065)
	at(1336,0,0,0,false)
	for s: int in SIDES:
		m.tile = M.STONE
		for k in 3:
			m.box(Vector3(s*6.82,-5,-8+k*7),Vector3(.93,6,1.64),STONE)
	at(1002,0,0,0,false)
	m.beam(Vector3(-10,6,0),Vector3(10,6,0),.049,BEAM)
	for i in 6:
		var p := Vector3(i*2-5,5.47,0)
		m.box(p,Vector3(1.44,.89,.12),WHITE)
		for s: int in SIDES:
			m.box(p+Vector3(.42*s,-.6,0),Vector3(.62,.47,.12),WHITE)
		m.box(p+Vector3.UP*.53,Vector3(1.43,.21,.15),HUES[i])

func _pretzel(p: Vector3,size: float) -> void:
	var shape := PackedVector3Array([Vector3(-.69,-.74,.22),Vector3(.34,.62,.22),
		Vector3(.74,.87,0),Vector3(1.17,.77,0),Vector3(1.41,.4,0),Vector3(1.32,-.24,0),
		Vector3(.89,-.67,0),Vector3(0,-.89,0),Vector3(-.89,-.67,0),Vector3(-1.32,-.24,0),
		Vector3(-1.41,.4,0),Vector3(-1.17,.77,0),Vector3(-.74,.87,0),
		Vector3(-.34,.62,-.09),Vector3(.69,-.74,.13)])
	for i in shape.size()-1:
		var a := shape[i]
		var b := shape[i+1]
		m.bar(p+a*size,p+b*size,size*.21,Color("be641b"),7)
		m.cylinder(p+a*size,.21*size,.34*size,Color("c9701e"),8)
		m.box(p+(a.lerp(b,.39)+Vector3.BACK*.20)*size,Vector3.ONE*.083*size,CREAM)

func _neighbours() -> void:
	at(1261,-10)
	_pretzel(Vector3.UP*6,1.76)
	m.box(Vector3.UP*3.48,Vector3(.24,3.54,.24),BEAM)
	for i in 5:
		at(969+i*2,-7)
		var jacket: Color = HUES[i]
		m.cylinder(Vector3.UP*.43,.46,1.23,jacket,7,.28)
		m.cylinder(Vector3.UP*1.11,.41,.58,SKIN,7)
		m.cylinder(Vector3.UP*1.93,.55,1.19,RED,7,.03)
		m.cylinder(Vector3(0,.84,.35),.11,.63,WHITE,6,.35)
		m.cylinder(Vector3(0,1.17,.42),.13,.23,SKIN,6)
		for s: int in SIDES:
			m.cylinder(Vector3(.19*s,1.26,.36),.06,.092,INK,5)
			m.box(Vector3(.22*s,.1,.07),Vector3(.27,.44,.47),BEAM)
	for i in 9:
		at(1208+2*i,-7.2-.74*(i%3),i*2.7)
		m.cylinder(Vector3.UP*.31,.31,.32,STEEL,6,.22)
		m.cylinder(Vector3(0,.54,.25),.18,.39,SLATE,6,.14)
		m.cylinder(Vector3(0,.61,.43),.09,.22,ORANGE,5,0,FACE)
		for s: int in SIDES:
			m.tri(Vector3(.11*s,.31,.21),Vector3(.34*s,.41,-.49),
				Vector3(.68*s,.56,.14),IRON)
	for i in 6:
		at(1114+i*2,-7.6,1.2*i)
		m.box(Vector3.UP*.53,Vector3(1.3,1.22,1.12),OAK)
		m.box(Vector3.UP*1.14,Vector3(.24,.021,1.12),CREAM)
		m.box(Vector3(.4,1.14,0),Vector3(.38,.022,.28),WHITE)

func _fair() -> void:
	for i in 33:
		var d := 1458+i*15
		for side: int in SIDES:
			if side<0 and (d<1508 or (d>1599 and d<1782) or (d>1868 and d<1892)) or side>0 and (d>1500 and d<1855 or d>1890):
				continue
			# Leave room for both ends of the brewery lorry in the bend.
			facing(1898 if side<0 and d==1893 else d,side,4.4)
			stall(HUES[(i+3*side+6)%6],["WIESN","HENDL","MANDELN","HAXN","BREZN","KASSE"][i%6])
			if i%3==0:
				banner(Vector3(2.72,0,0),7.6,[SKY,WHITE,SKY])
			if i%2:
				barrel(m,Vector3(-3.55,.7,.5),1.46)
			for visitor in 2+i%3:
				var p := Vector3(-1.85+1.12*visitor,.03,2.25+.68*((visitor+i)%2))
				person(m,p,HUES[(i+visitor+2)%6])
				if visitor==0 and i%3==1:
					_balloons(p+Vector3(-.38,1.24,0))
			if i%2==0:
				# Barrels double as standing tables between the booths.
				barrel(m,Vector3(-3.64,.69,.52),1.42)
				m.cylinder(Vector3(-3.64,1.49,.52),1.05,.14,OAK,9)
				for k in 3:
					var mug := Vector3(-4.1+k*.45,1.87,.52+.25*(k%2))
					m.cylinder(mug,.175,.58,GOLD,6)
					m.cylinder(mug+Vector3.UP*.27,.19,.14,CREAM,6)
				person(m,Vector3(-3.64,0,2.15),HUES[(i+4)%6])

	# Small shooting galleries and queues on the far side of the rides.
	for i in 8:
		var d := 1664+i*16
		facing(d,1,6.42)
		if i%2==0:
			m.tile = M.BOARDS
			m.box(Vector3.UP*.61,Vector3(6,1.72,2.52),BLUE)
			m.box(Vector3(0,2.74,-1.21),Vector3(6.23,3.82,.21),NAVY)
			roof(6.46,3.18,4.52,1.47,RED,CREAM)
			plaque(Vector3(0,4.48,1.61),"VOLLTREFFER",6.3,1.15,RED)
			for j in 6:
				m.cylinder(Vector3(j-2.5,2.44,-.69),.46,.17,WHITE,10,-1,FACE)
				m.cylinder(Vector3(j-2.5,2.44,-.58),.25,.17,RED,10,-1,FACE)
		else:
			banner(Vector3.ZERO,7,[BLUE,WHITE,BLUE])
		for j in 6:
			person(m,Vector3(j-2.5,.05,2.52+j%2),HUES[(i+j)%6])

func _balloons(hand: Vector3) -> void:
	m.tile = M.PAINT
	for i in 3:
		var knot := hand+Vector3((i-1)*.86,2.85+.9*(i%2),-.38*i)
		m.bar(hand,knot,.023,CREAM,3)
		m.cylinder(knot+Vector3.UP*.43,.08,.92,HUES[i],7,.59)
		m.cylinder(knot+Vector3.UP*1.13,.59,.48,HUES[i],7,.34)
		m.box(knot+Vector3(-.24,1.08,.46),Vector3(.16,.3,.11),WHITE)

func _tent() -> void:
	for j in 13:
		var d := 1968+j*11
		at(d,0,0,0,false)
		m.transform.origin.y = course.frame(1968).origin.y
		if j%3==1:
			_pretzel(Vector3(-5.4,6.2,0),1.2)
		# Join the bays on the same cross-section, including the
		# outer edges of the floor on the inside of the S-bend.
		var next := Transform3D.IDENTITY
		if j<12:
			next = m.transform.affine_inverse()*course.frame(d+11)
			next.basis.y = Vector3.UP
			# The road itself supplies the central strip. Flatten the
			# audience floor where the exit ramp starts rising.
			next.origin.y = 0
			for side: int in SIDES:
				var inside := Vector3(side*4.29,-.09,0)
				var edge := Vector3(side*24.5,-.09,0)
				m.panel(inside,edge,next*edge,next*inside,OAK,M.BOARDS,Vector2(6,3))
		for s: int in SIDES:
			var outer := Vector3(24*s,8,0)
			m.tile = M.BARK
			m.box(outer*.5+Vector3(12*s,0,0),Vector3(.62,10,.66),OAK)
			m.beam(outer,Vector3.UP*14,.58,OAK)
			m.beam(outer*.59+Vector3(0,5,0),Vector3(s*24,4,0),.38,OAK)
			if j<12:
				for k in 4:
					var f := k*.25
					var a := outer.lerp(Vector3.UP*14,f)
					var b := outer.lerp(Vector3.UP*14,f+.25)
					m.panel(a,b,next*b,next*a,WHITE if (j+k)%2 else SKY,M.FABRIC,Vector2(2,2))
				m.panel(outer,next*outer,next*Vector3(24*s,-6,0),Vector3(24*s,-6,0),WHITE,M.FABRIC,Vector2(3,3))
			m.tile = M.PAINT
			var base := Vector3(5.8*s,-.11,0)
			m.box(base+Vector3.UP*.74,Vector3(.28,1.64,.3),BLUE)
			if j<12:
				var top := base+Vector3.UP*1.52
				m.quad(base,top,next*top,next*base,BLUE)
				m.beam(top,next*top,.19,CREAM)
			for row in 2:
				var p := Vector3(s*(10+row*6),0,0)
				if s==1 and j in [5,6,7]:
					continue
				bench(p)
				for i in 3:
					person(m,p+Vector3(i*1.4-1.42,.53,-1.26),HUES[(j+i+row)%6])
			var anchor := Vector3(5.7*s,5.65,0)
			m.bar(anchor,anchor+Vector3.UP*5.36,.042,BEAM)
			if j<12:
				var step := (next*anchor-anchor)/6
				m.bar(anchor,next*anchor,.054,INK)
				for k in 6:
					var p := anchor+step*k
					m.cylinder(p,.19,.41,M.glow(BULB),6)
					m.tri(p+step*.1,p+step*.9,p+step*.5+Vector3.DOWN*1.37,WHITE if k%2 else SKY)
		if j in [0,12]:
			plaque(Vector3(0,9.4,.44),"ZUM LETZTEN DRIFT",18,3.2,BLUE)
			for s: int in SIDES:
				m.box(Vector3(s*14.7,3.6,0),Vector3(18,9,.35),SKY)
				ring(m,Vector3(s*11,4,.34),3,.25,GOLD)
				sausage(m,Vector3(s*11,4,.58),2.4)
	at(2040,14,-PI/2,0,false)
	m.tile = M.BOARDS
	m.box(Vector3.UP*.34,Vector3(15,1.4,9),OAK)
	plaque(Vector3(0,4,-3.5),"BLASWERK",10,2.35,RED)
	for i in 7:
		var p := Vector3(i*1.86-5.58,1.1,1.4)
		person(m,p,WHITE)
		m.cylinder(p+Vector3.UP*1.49,.46,.38,GREEN,7,.32)
		m.cylinder(p+Vector3(0,.98,.69),.15,.85,GOLD,8,.52,FACE)
		ring(m,p+Vector3(.45,1,.4),.46,.092,GOLD,9)

func _detours() -> void:
	for branch in range(1,6):
		var side: int = course.FORKS[branch-1][2]
		at(course.FORKS[branch-1][0]-5,side*(course.width(course.FORKS[branch-1][0])*.5+(3.4 if branch==5 else 1.77)),0,0,false)
		var title: String = ["BROT & SPIELE","GEISTERBAHN","KUHSTALL","KERKER","HOLZRUTSCHE"][branch-1]
		plaque(Vector3(0,3.1,0),title,5.8,1.36,GREEN)
		m.box(Vector3.UP*1.1,Vector3(.18,3.2,.18),OAK)
		for s: int in SIDES:
			m.beam(Vector3(0,1.5+s*.46,.15),Vector3(side*.79,1.5,.15),.2,GOLD)
		# End the walls before they intrude into the main road. The
		# dungeon and the cattle shed need longer open approaches.
		if branch==5:
			at(33,0,0,branch,false)
			plaque(Vector3(0,8.14,.44),title,10.4,1.8,GREEN)
			continue
		var edge: int = [20,19,29,21][branch-1]
		var length: int = [25,50,30,55][branch-1]
		at(edge-2.5,0,0,branch,false)
		var hue: Color = [CREAM,Color("35294c"),BRICK,STONE][branch-1]
		var paint: Color = [RED,Color("7e2891"),GREEN,BEAM][branch-1]
		plaque(Vector3(0,6.58,.44),title,9.3,1.9,paint)
		for j in range(edge,edge+length,5):
			at(j,0,0,branch,false)
			_corridor(j,branch,hue,j==edge,j==edge+length-5)
			m.tile = M.PAINT
			for s: int in SIDES:
				m.box(Vector3(s*4.28,1.87,0),Vector3(.38,8.28,.44),BEAM)
				if branch==1:
					m.cylinder(Vector3(s*3.58,.86,0),.73,1.81,CREAM,7,.5)
					m.cylinder(Vector3(s*3.58,1.76,0),.43,.28,OAK,7)
					m.box(Vector3(s*3.75,2.34,1.31),Vector3(1.13,.14,2.09),OAK)
					for i in 3:
						m.cylinder(Vector3(s*3.69,2.61,i*.58+.66),.22,.93,GOLD,7,-1,AXLE)
				if branch==3:
					m.cylinder(Vector3(s*3.78,.86,-1),.42,1.66,CHROME_BLUE,8,.33)
					m.cylinder(Vector3(s*3.78,1.73,-1),.37,.19,CREAM)
					var p := Vector3(s*3.99,2.61,1.1)
					m.cylinder(p,.56,2.78,SKY if j%2 else RED,8)
					for i in 4:
						m.cylinder(p+Vector3.UP*(i*.58-.85),.58,.24,WHITE,8)
					m.beam(p+Vector3.DOWN*1.6,p+Vector3.UP*1.6,.15,IRON)
				if branch==4:
					barrel(m,Vector3(s*3.58,.88,0),1.32)
					m.cylinder(Vector3(s*3.96,3,.66),.16,1.2,WOOD,6)
					m.cylinder(Vector3(s*3.96,3.77,.66),.41,.86,M.glow(ORANGE),6,0)
					for k in 4:
						m.bar(Vector3(s*4,4.4,0),Vector3(s*(2.5+.4*k),6.4,0),.018,WHITE,3)
			if branch==2:
				m.box(Vector3.UP*5.7,Vector3(8.7,.32,.32),M.glow(Color("ac36e6")))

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
		if branch in [1,3]:
			m.tile = M.ROOF
			m.quad(a*lip,b*lip,b*ridge,a*ridge,BRICK)
			m.beam(a*lip,b*lip,.24,BEAM)
		elif branch==4:
			m.box(q+Vector3(-.44*s,.48,0),Vector3(.71,1.07,1.3),STONE)
		for end: Transform3D in [a,b]:
			if (end==a and first) or (end==b and last):
				m.tile = M.STONE if branch==4 else M.BOARDS
				m.quad(end*p,end*q,end*(q+down),end*(p+down),hue)
				if branch in [1,3]:
					m.tri(end*lip,end*(Vector3.UP*6.2),end*ridge,hue)
					m.beam(end*lip,end*ridge,.27,BEAM)
	if branch in [1,3]:
		m.beam(a*ridge,b*ridge,.26,BRICK.darkened(.2))
	else:
		m.tile = M.STONE if branch==4 else M.ROOF
		var e := Vector3(4.42,6.2,0)
		var f := Vector3(-4.42,6.2,0)
		m.quad(a*e,b*e,b*f,a*f,hue)

const CHROME_BLUE := Color("9bbfcc")
