extends "village.gd"
## Start grid, rest area, ongoing construction and last cloverleaf.
func build() -> void:
	for d: int in [5,178,483,6175]:
		at(d,0,0,0,false)
		_gantry(d)
	for d in range(0,548,4):
		var w: float = course.width(d)*.5
		if d>32 and d<64:
			continue
		if d%16==0:
			at(d,w+1.23,0,0,false)
			m.box(Vector3.UP*.43,Vector3(.32,1.52,.24),WHITE)
			m.box(Vector3.UP*.92,Vector3(.35,.38,.26),INK)
			m.box(Vector3.UP*.92,Vector3(.21,.17,.31),M.glow(BULB))
		if d in [76,208,372,500]:
			at(d,w+1.25,0,0,false)
			m.box(Vector3.UP*1.1,Vector3(.89,2.4,.74),ORANGE)
			plaque(Vector3(0,2.32,.46),"SOS",1.94,.96,ORANGE,INK)
			m.box(Vector3(0,1.23,.38),Vector3(.49,.58,.18),INK)
		if d<116 or d>356 and d<477:
			# Sound barriers in two shades of perforated green steel.
			for side: int in SIDES:
				at(d,(w+2.6 if side>0 else -w-17.5),0,0,false)
				m.tile = M.STEEL
				m.box(Vector3.UP*1.44,Vector3(.26,5.6,4.2),Color("45775d") if d%8 else Color("609373"))
				m.box(Vector3(0,1.51,2),Vector3(.52,5.93,.36),STEEL)
				m.box(Vector3.UP*3.92,Vector3(.38,.25,4.2),CREAM)
		if d%48==0 and d>65:
			at(d,-w-.56,0,0,false)
			m.cylinder(Vector3.UP*4,.18,9,SLATE,6,.12)
			for s: int in SIDES:
				m.beam(Vector3.UP*8.21,Vector3(s*2.15,9.3,0),.22,IRON)
				m.box(Vector3(s*2.2,9.3,0),Vector3(1.84,.31,.54),M.glow(BULB))
	for side: int in SIDES:
		at(44,23.4 if side>0 else -32,0,0,false)
		for s: int in SIDES:
			m.cylinder(Vector3(s*3,3.8,0),.92,11,STONE,8,1.18)
		m.box(Vector3.UP*8.6,Vector3(12,1.21,3.8),STONE)
	_rest()
	batch("Autobahn")
	_site()
	batch("Construction")
	for i in 12:
		var d := 5950+i*19
		at(d,course.width(d)*.5+2.32,0,0,false)
		m.box(Vector3.UP*1.2,Vector3(.17,2.74,.19),IRON)
		plaque(Vector3.UP*2.64,">>>" if i<9 else "ZIEL",3.52,1.46,BLUE if i>=9 else RED)
		if i>=9:
			banner(Vector3.RIGHT,7.4,[INK,RED,GOLD])
	# A broken-down van and its much larger load on the inside of
	# the return loop. A row of small racing flags marks the exit.
	at(6126,-22,.54)
	truck(m,Vector3.ZERO,2,RED)
	m.box(Vector3.UP*3.79,Vector3(2.83,1.52,4.9),OAK)
	m.box(Vector3.UP*4.68,Vector3(2.96,.28,5),GOLD)
	for s: int in SIDES:
		m.box(Vector3(0,3.82,s*1.7),Vector3(3.06,2.23,.27),BEAM)
	m.cylinder(Vector3.UP*5.62,1.7,1.31,SKY,9)
	m.cylinder(Vector3.UP*6.28,1.81,.22,CREAM,9)
	sausage(m,Vector3.UP*7.33,2.4)
	for d in range(6027,6116,11):
		at(d,-9.41)
		banner(Vector3.ZERO,6,[INK,RED,GOLD])
		if d%2:
			person(m,Vector3(1,.1,.76),HUES[d%6])
	batch("Exit")

func _gantry(d: int) -> void:
	var w: float = course.width(d)*.5+1
	for s: int in SIDES:
		m.box(Vector3(s*w,3.72,0),Vector3(.51,8.24,.55),STEEL)
		m.beam(Vector3(s*w,5.2,0),Vector3(s*(w-3),7.4,0),.38,SLATE)
	for j in 9:
		var step := w*2/9
		m.beam(Vector3(-w+j*step,7,0),Vector3(-w+(j+1)*step,8.17,0),.19,STEEL)
	for y in [7,8.17]:
		m.box(Vector3(0,y,0),Vector3(w*2+.38,.22,.48),IRON)
	var left: String = {5:"BRATWURST BLITZ",178:"BIELEFELD ???",483:"A 38",6175:"ZIEL"}[d]
	plaque(Vector3(-w*.4,7.81,.38),left,w*1.09,2.83,Color("155bb4"))
	plaque(Vector3(w*.59,7.81,.38),"START" if d==5 else ("AUSFAHRT" if d==483 else "A 8"),w*.77,2.83,BLUE)
	if d in [5,178]:
		plaque(Vector3(0,10.26,0),"BRATWURSTHAUSEN 500 M" if d==5 else "UMLEITUNG DER UMLEITUNG",18.4,2.0,
			BLUE if d==5 else GOLD,WHITE if d==5 else INK)
	for i in 7:
		m.box(Vector3((i-3)*2.8,6.08,.24),Vector3(.75,.27,.54),M.glow(BULB))

func _rest() -> void:
	at(239,33,0)
	m.tile = M.ASPHALT
	m.box(Vector3.DOWN*.86,Vector3(37,1.71,74),Color("857b79"))
	m.tile = M.STEEL
	for s: int in SIDES:
		for j in 3:
			var p := Vector3(s*5.7,0,j*6)
			m.box(p+Vector3.UP*3,Vector3(.49,6.7,.49),RED)
			m.box(p+Vector3.UP*1.21,Vector3(1.61,2.5,1.43),WHITE)
			m.box(p+Vector3.UP*1.69,Vector3(1.68,.56,1.46),INK)
	m.box(Vector3(0,6.3,6),Vector3(16,.94,16),RED)
	m.box(Vector3(0,6.66,6),Vector3(16.2,.44,16.2),GOLD)
	plaque(Vector3(0,6.3,14.4),"TEUER & SÖHNE",15.6,1.88,RED)
	m.box(Vector3(0,2,-14),Vector3(23,5,8),CREAM)
	m.box(Vector3(0,4.8,-14),Vector3(23.3,.76,8.5),RED)
	for i in 5:
		window(Vector3(i*4.41-8.8,2.5,-9.96),1.99,2.01,BLUE)
	for i in 6:
		truck(m,Vector3(6*i-15,.03,24),2,WHITE)
	for i in 3:
		truck(m,Vector3(-15,0,-12+i*13),1,HUES[i])
	at(211,12,.14)
	m.box(Vector3.UP*5,Vector3(.74,12,.72),STEEL)
	plaque(Vector3.UP*10.1,"TANKEN",7,2.8,RED)
	plaque(Vector3.UP*7.42,"9.99",6,2.26,INK,GOLD)

func _site() -> void:
	# Portal roofs hide the wrap-around of the oncoming vehicles.
	for d: int in [560,6176]:
		var entry := d==560
		at(d,-course.width(d)*.5-8.5,0 if entry else PI,0,false)
		m.tile = M.STONE
		m.box(Vector3(0,7.94,-1),Vector3(16,3.98,12),STONE)
		m.box(Vector3(0,3,-6),Vector3(15,7,.72),INK)
		m.box(Vector3(0,-.17,-3),Vector3(15,.27,6),SLATE)
		for s: int in SIDES:
			m.box(Vector3(s*7.58,2,-1),Vector3(.86,9,12),STONE)
			m.box(Vector3(s*7.58,2.92,5.14),Vector3(.92,5.95,.32),WHITE)
			for i in 4:
				m.box(Vector3(s*7.58,.65+i*1.35,5.31),Vector3(.98,.65,.14),RED)
			m.box(Vector3(s*5,5.8,4.36),Vector3(1.33,.5,.5),M.glow(BULB))
		if entry:
			plaque(Vector3(0,9,5.12),"HIER ENTSTEHT SEIT 1994",15.16,1.76,GOLD,INK)
			plaque(Vector3(0,7.12,5.12),"EINE NEUE FAHRBAHN.",15.16,1.68,GOLD,INK)
	at(583,10)
	m.tile = M.GRAVEL
	m.cylinder(Vector3.ZERO,3.8,.26,Color("352219"),14)
	for i in 3:
		var p := Vector3(-2+i*2,0,3.94)
		person(m,p,ORANGE)
		m.cylinder(p+Vector3.UP*1.5,.38,.31,GOLD,8,.28)
		m.cylinder(p+Vector3(.53,.95,.53),.19,.38,WHITE,8)
	for i in 6:
		at(535+i*8,13.3)
		m.tile = M.ROCK
		m.cylinder(Vector3.UP*.3,3.5,3.7,Color("775135"),8,.7)
	for i in 4:
		at(724+i*12,-14,.25)
		m.tile = M.STEEL
		m.box(Vector3.UP*1.77,Vector3(4.5,4.12,9.4),HUES[i])
		m.box(Vector3(0,2,4.74),Vector3(1.79,3.34,.24),CREAM)
		m.box(Vector3(0,2.63,4.87),Vector3(1.46,1.23,.14),GLASS)
		for s: int in SIDES:
			m.cylinder(Vector3(s*3,.83,1.42),1,1.42,WOOD,12,-1,FACE)
			m.cylinder(Vector3(s*3,.83,1.42),1.12,.41,INK,12,-1,FACE)
	at(758,12)
	truck(m,Vector3.ZERO,0,GOLD)
	m.cylinder(Vector3(0,1.7,-3.9),1.8,4.87,STEEL,12,1,FACE)
	for j in 5:
		m.cylinder(Vector3(0,1.71,-5.7+j*.85),1.76-j*.13,.26,ORANGE,14,-1,FACE)
	at(698,-12)
	m.box(Vector3.UP*1.48,Vector3(3.48,1.25,5.8),GOLD)
	glass(m,Vector3(0,3.16,0),Vector3(2.81,2.51,3))
	for s: int in SIDES:
		m.cylinder(Vector3(0,1.19,s*2.75),1.39,3.32,SLATE,12,-1,AXLE)
	for i in 8:
		at(690+i*13,-7.33,0,0,false)
		m.box(Vector3.UP*1.26,Vector3(.21,3.17,.23),IRON)
		plaque(Vector3.UP*2.81,"/ / /",2.84,1.54,RED)
	at(830,9,0,0,false)
	m.cylinder(Vector3.UP*2,.15,5,STEEL,8)
	m.cylinder(Vector3.UP*4.76,1.6,.34,RED,16,-1,FACE)
	m.cylinder(Vector3.UP*4.76,1.26,.4,WHITE,16,-1,FACE)
	m.label(Vector3(0,4.76,.21),"30",1.58,1.24,INK)
