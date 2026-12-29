extends "village.gd"
## Vollquerstein. The curtain wall climbs above the switchbacks. The
## rectangular keep and the double gate have distinct roof profiles.
const MAROON := Color("9b2824")
const CHALK := Color("d9c6a4")
const ROSE := Color("ca4c34")
const SCALE := preload("land.gd").SCALE
var gate: Vector3

func build() -> void:
	gate = course.frame(4180).origin
	gate.y = 120*Y
	_curtain()
	batch("CurtainWall")
	_keep()
	_gates()
	batch("Vollquerstein")
	_market()
	batch("KnightMarket")
	_tunnel()
	batch("Valley")

func _place(x: float,z: float,yaw:=0.0) -> void:
	# All parts of the north wall use the same local datum as the
	# main gate. Preserve the vertical silhouette above the valley.
	var p := gate+Vector3(x-715,0,z+905)*SCALE
	m.transform = Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(Vector3(SCALE,Y,SCALE)),p)
	m.tile = M.STONE

func _curtain() -> void:
	var outline := PackedVector2Array([Vector2(715,-889),Vector2(803,-889),Vector2(803,-1039),
		Vector2(748,-1055),Vector2(658,-1041),Vector2(555,-1009),Vector2(550,-970)])
	for i in outline.size()-1:
		var a := outline[i]
		var b := outline[i+1]
		var length := a.distance_to(b)
		var center := a.lerp(b,.5)
		_place(center.x,center.y,-(b-a).angle())
		m.box(Vector3.DOWN*4,Vector3(length,34,4.2),STONE)
		m.box(Vector3.UP*12.2,Vector3(length,.94,5.2),CHALK)
		var n := ceili(length/4.2)
		for j in n:
			var x := ((j+.5)/n-.5)*length
			m.box(Vector3(x,13.89,0),Vector3(2.42,2.4,4.2),STONE)
			m.box(Vector3(x,15.17,0),Vector3(2.72,.31,4.54),CHALK)
			m.box(Vector3(x,8.5,0),Vector3(.51,2.4,4.31),INK)
		m.tile = M.BOARDS
		m.box(Vector3(0,10.1,-3.3),Vector3(length,.72,3.8),OAK)
		for j in n/2:
			var x := (j*2+.36)*4.2-length*.5
			m.beam(Vector3(x,9.97,-4.8),Vector3(x,5.6,-1.7),.53,BEAM)
		_place(b.x,b.y)
		tower(6+i%3,17+i%2*4,true)
	# The short southern wall follows the guardrail, clear of the dungeon.
	for d in range(4516,4618,8):
		at(d,-10,0,0,false)
		m.tile = M.STONE
		m.box(Vector3.DOWN*1.7,Vector3(3.2,13,6.6),STONE)
		m.box(Vector3.UP*5.2,Vector3(3.28,1.52,3.1),CHALK)
		m.box(Vector3(0,3.48,0),Vector3(3.41,.4,6.55),WOOD)
		if d%16==4:
			lantern(Vector3(1.86,0,0),3.7)

func _keep() -> void:
	_place(661,-987,0.07)
	m.box(Vector3.UP*14,Vector3(29,55,26),STONE)
	for j in 3:
		m.box(Vector3.UP*(j*11+11),Vector3(30,.83,26.8),CHALK)
		for i in 4:
			var save := m.transform
			m.transform = save.rotated_local(Vector3.UP,i*PI/2)
			for k in 4:
				window(Vector3(k*5.82-8.73,6+j*11,13.08+1.5*(i%2)),1.6,4.1,MAROON)
			m.transform = save
	m.tile = M.STONE
	m.box(Vector3.UP*41.7,Vector3(31,2,27),CHALK)
	m.box(Vector3.UP*45,Vector3(28,5,25),CREAM)
	roof(30,26,47,19,ROSE,LIME,10)
	banner(Vector3.UP*65.6,13,[MAROON,WHITE,MAROON])
	for x: int in SIDES:
		for z: int in SIDES:
			_place(661+x*14,-987+z*13)
			tower(4.47,44,true)
	# Enclosed herb garden between the west wall and the keep.
	for row in 2:
		for col in 4:
			var x := 575.0+col*18
			var z := -983.0+row*16
			_place(x,z)
			m.transform.origin.y = land.ground(m.transform.origin)
			for s: int in SIDES:
				m.box(Vector3(s*6,.42,0),Vector3(1.38,1.74,11.4),GREEN)
				m.box(Vector3(0,.42,s*5.7),Vector3(13.4,1.74,1.38),GREEN)
			m.tile = M.FOLIAGE
			m.cylinder(Vector3.UP*1.25,3.42,3.57,GRASS,8,2.9)
			m.cylinder(Vector3.UP*2.9,2.7,2.42,MAROON if col%2 else GOLD,8,.53)
			if not row:
				m.cylinder(Vector3.UP*5,1.61,8,GREEN,8,.06)
	_place(661,-987,0.07)
	m.box(Vector3(0,4,13.21),Vector3(6,9,1),BEAM)
	m.cylinder(Vector3(0,8.42,13.25),3.0,1.04,BEAM,12,-1,FACE)
	for j in 3:
		m.box(Vector3(0,.24+j*.5,16-j),Vector3(7,.5,2.31),CHALK)
		m.box(Vector3(0,2.52+j*2.21,13.79),Vector3(5.83,.34,.19),INK)
	for s: int in SIDES:
		_torch(Vector3(3.74*s,3.4,14.12))
	_place(755,-960,-.7)
	m.tile = M.PLASTER
	m.box(Vector3.UP*5.74,Vector3(19,15,12),LIME)
	roof(19,12,13,7.6,ROSE,CREAM,2)
	for j in 5:
		window(Vector3(j*3.47-7,8,6.1),1.26,3.21,RED)
	plaque(Vector3(0,4.37,6.24),"ZUR FLOTTEN FRITTE",15,2.14,MAROON)

func _gates() -> void:
	for d: int in [4180,4620]:
		var entry := d==4180
		at(d,0,0,0,false)
		var opening := 17 if entry else 13
		arch(opening,11,7)
		roof(opening+5,7,14,6,ROSE,CHALK,1.24)
		plaque(Vector3(0,12.42,3.89),"BURG VOLLQUERSTEIN" if entry else "TALAUSFAHRT",opening,2.21,MAROON)
		var base := m.transform
		for s: int in SIDES:
			m.transform = base.translated_local(Vector3(s*(opening*.5+4.4),0,0))
			tower(4.96 if entry else 4.1,18 if entry else 12,true)
			m.transform = base
			var x := s*(opening*.5+.41)
			banner(Vector3(x-4.6 if s<0 else x,10,5.58),6,[MAROON,GOLD])
			_torch(Vector3(x,2,5.54))
			window(Vector3(s*(opening*.5+4),10,5.22),1.1,2.64,RED)
		if entry:
			# A smiling dragon peers over the western parapet.
			var p := Vector3(-12.2,10.64,6.3)
			m.box(p,Vector3(2.41,2.71,2.19),GREEN)
			m.box(p+Vector3(0,-.7,1.42),Vector3(2.85,1.1,2.45),GRASS)
			for side: int in SIDES:
				m.cylinder(p+Vector3(side*.82,1.8,0),.44,2.21,GOLD,6,.06)
				m.cylinder(p+Vector3(side*.59,.54,1.12),.51,.3,WHITE,8,-1,FACE)
				m.cylinder(p+Vector3(side*.61,.59,1.34),.28,.19,INK,7,-1,FACE)
				m.cylinder(p+Vector3(side*.81,-1.54,2.24),.03,.96,WHITE,6,.29)
			m.cylinder(p+Vector3(0,-1.72,3.79),.71,4,M.glow(ORANGE),6,0,FACE)

func _torch(p: Vector3) -> void:
	m.cylinder(p,.26,4.62,BEAM,7)
	m.cylinder(p+Vector3.UP*2.35,.39,.83,INK,9,.85)
	m.cylinder(p+Vector3.UP*3.33,.75,1.92,M.glow(ORANGE),7,.045)
	m.cylinder(p+Vector3.UP*2.98,.85,.77,M.glow(BULB),7,.57)

func _statue(p: Vector3) -> void:
	m.cylinder(p+Vector3.UP*1.82,.91,2.5,STEEL,8,1.18)
	m.cylinder(p+Vector3.UP*3.71,.86,1.66,STEEL,10,.63)
	m.cylinder(p+Vector3.UP*4.85,.54,.97,RED,6,.17)
	m.box(p+Vector3(0,3.75,.8),Vector3(1.46,.36,.19),INK)
	for s: int in SIDES:
		m.cylinder(p+Vector3(s*.54,.5,0),.48,1.4,SLATE,7)
		m.bar(p+Vector3(s,2.54,0),p+Vector3(s*1.34,1.49,.85),.43,STEEL)
		m.box(p+Vector3(s*.48,3.71,.97),Vector3(.47,.11,.08),SKY)
	m.cylinder(p+Vector3(-1.36,2.84,.92),.15,6.3,BEAM,7)
	m.cylinder(p+Vector3(-1.36,6.35,.92),.42,1.24,STEEL,6,0)
	m.cylinder(p+Vector3(1.34,1.51,1.13),1.21,.38,RED,7,-1,FACE)
	m.box(p+Vector3(1.34,1.51,1.37),Vector3(.24,1.73,.11),GOLD)
	m.box(p+Vector3(1.34,1.51,1.37),Vector3(1.53,.24,.14),GOLD)

func _market() -> void:
	at(4365,-28.65*SCALE,0,0,false)
	fountain(8)
	_statue(Vector3.UP*4.1)
	for i in 16:
		var d := 4268+i*12
		facing(d,1,6.4)
		if i%2:
			stall(RED if i%4==1 else GREEN,["HONIG","RITTERSCHMAUS","MET","TOPFHELM","KNAPPEN","KETTENHEMD","JONGLAGE","BRATWURST"][i/2])
		else:
			_torch(Vector3.ZERO)
			person(m,Vector3(2,0,.2),HUES[i%6])
			barrel(m,Vector3(-2,.84,0),1.61)
	for i in 5:
		facing(4470+i*13,1,4.33)
		if i%2==0:
			stall(MAROON if i else SKY,["TRANK","MARKT","ARMZEUG","KORB","BOGEN"][i])
		else:
			_statue(Vector3.ZERO)
	at(4388,-10,PI/2)
	var first := m.points.size()
	m.box(Vector3.UP*.62,Vector3(3.6,.7,1.94),GREEN)
	for s: int in SIDES:
		wheel(m,Vector3(1.35*s,.43,0),.56)
	_statue(Vector3.UP*.97)
	vehicle(first)
	at(4220,10)
	m.cylinder(Vector3.UP*1.42,2.42,1.09,SLATE,12,3.15)
	m.cylinder(Vector3.UP*2,2.89,.19,M.glow(RED),14)
	for i in 9:
		m.box(Vector3(.54*i-2.16,2.23,0),Vector3(.15,.16,4.4),IRON)
	sausage(m,Vector3.UP*3.01,3.55)
	for i in 7:
		at(4540+8*i,9,0,0,false)
		banner(Vector3.ZERO,7.25,[MAROON,WHITE,SKY])
		if i%2:
			barrel(m,Vector3(1,.7,0),1.46)

func _tunnel() -> void:
	for i in 7:
		at(4758+i*7,0,0,0,false)
		if i==0 or i==6:
			arch(15,10.2,4.3)
			plaque(Vector3(0,11.38,2.6),"TALBLICK",10,2.32,BLUE)
		m.tile = M.ROCK
		for s: int in SIDES:
			m.cylinder(Vector3(15*s,2.36,0),8.1,18,STONE.darkened(i*.032),8,7.4)
			m.cylinder(Vector3(s*8,9.4,0),1.7,4.35,STONE,7,5)
		m.box(Vector3(0,11.6,0),Vector3(29,4.4,8.2),Color("6b5b54"))
		m.cylinder(Vector3.UP*15,14,5.5,STONE,9,4)
		for side: int in SIDES:
			m.box(Vector3(side*6.37,7.1,0),Vector3(.37,.31,2.96),M.glow(BULB))
