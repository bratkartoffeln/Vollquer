extends "village.gd"
## The return road through the foothills. Anchor posts and fence ends
## separately so they follow the terrain through the bends.
const WIRE := Color("393834")
const OXIDE := Color("864534")

func build() -> void:
	_power_line()
	batch("ValleyLine")
	for row in [[6116,6216,-1],[6260,6392,1],[6436,6512,-1],[6564,6656,1]]:
		_fence(row[0],row[1],row[2])
		batch("Pasture%d"%row[0])
	_homestead()
	batch("Feldhof")
	_shelter()
	batch("BusStop")
	_hamlet()

func _hamlet() -> void:
	residential = true
	for side: int in SIDES:
		# Follow the exact edges of the asphalt, including its vertical profile.
		m.transform = Transform3D.IDENTITY
		for d in range(6664,6812,course.STEP):
			var end := mini(d+course.STEP,6812)
			var a: Transform3D = course.frame(d)
			var b: Transform3D = course.frame(end)
			var start_edge := a.basis.x*side
			var end_edge := b.basis.x*side
			var p: Vector3 = a.origin+start_edge*course.width(d)*.5
			var q: Vector3 = b.origin+end_edge*course.width(end)*.5
			m.tile = M.STONE
			m.quad(p,q,q+Vector3.UP*.08,p+Vector3.UP*.08,STONE)
			p.y += .08
			q.y += .08
			var r := p+start_edge*2.35
			var s := q+end_edge*2.35
			m.tile = M.SETTS
			m.quad(p,q,s,r,Color("c4b8a2"))
			m.tile = M.STONE
			m.quad(r,s,s-Vector3.UP,r-Vector3.UP,STONE)
		for d in range(6670 if side>0 else 6687,6808,34):
			at(d,side*(course.width(d)*.5+.72),0,0,false)
			lantern(Vector3.UP*.15)
		for i in 6:
			_cottage(6674+i*24+(4 if side>0 else 0),side,i+(3 if side>0 else 0))
		batch("Dorfstrasse%d"%side)

func _cottage(d: int,side: int,style: int) -> void:
	var wall: Color = [WHITE,Color("dabca1"),Color("c5cebb"),LIME,Color("e0d8c6")][style%5]
	var timber: Color = [Color("36564c"),BEAM,Color("456078")][style%3]
	var w := 9.0+style%3
	var floors := 1+int(style%3!=1)
	var h := 3.1*floors+.55
	var setback := 3.1+.65*(style%4)
	at(d,side*(course.width(d)*.5+setback+4),-side*PI/2,0,false)
	# Stone plinths anchor the cottages on the bank behind the pavement.
	m.tile = M.STONE
	m.box(Vector3.DOWN*1.65,Vector3(w+.19,4.2,8.19),STONE)
	m.tile = M.PLASTER
	m.box(Vector3.UP*(h+.45)*.5,Vector3(w,h-.45,8),wall)
	if style%2 and floors==2:
		m.tile = M.BARK
		m.box(Vector3.UP*3.47,Vector3(w+.15,.18,8.15),BEAM)
		for s: int in SIDES:
			m.box(Vector3(s*(w*.5-.09),5.08,4),Vector3(.18,3.2,.15),BEAM)
			m.beam(Vector3(s*(w*.5-.14),3.53,4),Vector3(s*(w*.5-.94),6.65,4),.15,BEAM)
	roof(w,8,h,3.65+style%3*.45,SLATE if style%3==0 else OXIDE,wall,1.8 if style%4==0 else 0.0)
	m.tile = M.STONE
	m.box(Vector3(1.8,h+2.94,-1.47),Vector3(.79,3.62,.92),OXIDE)
	m.box(Vector3(1.8,h+4.8,-1.47),Vector3(.94,.16,1.06),SLATE)
	m.tile = M.SETTS
	m.box(Vector3(0,-.17,4+setback*.5-1.175),Vector3(1.92,.68,setback-2.35),STONE)
	m.tile = M.BOARDS
	m.box(Vector3(0,1.53,4.13),Vector3(1.45,2.77,.16),timber)
	m.box(Vector3(0,2.99,4.45),Vector3(2.06,.14,1.06),SLATE)
	m.box(Vector3(.5,1.28,4.23),Vector3(.21,.07,.07),STEEL)
	var face := m.transform
	for s: int in SIDES:
		m.transform = face
		for f in floors:
			window(Vector3(s*w*.31,2.06+f*3.1,4.04),1.22,1.51,timber,f==0)
		m.transform = face.rotated_local(Vector3.UP,s*PI/2)
		for f in floors:
			for j: int in SIDES:
				window(Vector3(j*1.96,2.06+f*3.1,w*.5+.04),1.1,1.44)
	m.transform = face
	window(Vector3(0,h+1.15,4.04),.91,1.12)

func _foot(d: float,x: float) -> Vector3:
	var p: Vector3 = course.frame(d)*Vector3(x,0,0)
	p.y = land.ground(p)
	return p

func _power_line() -> void:
	m.transform = Transform3D.IDENTITY
	var last: Vector3
	for d in range(6104,6640,48):
		var foot := _foot(d,-12.1)
		var top := foot+Vector3.UP*9.2*Y
		var crossarm: Vector3 = course.frame(d).basis.x
		m.tile = M.BARK
		m.bar(foot-Vector3.UP,top,.16,BEAM)
		m.beam(top-crossarm*1.52,top+crossarm*1.52,.16,WOOD)
		for i in [-1,0,1]:
			var tip: Vector3 = top+crossarm*1.29*i+Vector3.UP*.28
			m.tile = M.PAINT
			m.cylinder(tip-Vector3.UP*.14,.12,.32,Color("779898"),6)
			if d==6104:
				continue
			var origin: Vector3 = last+course.frame(d-48).basis.x*1.29*i+Vector3.UP*.28
			var a := origin
			for j in range(1,9):
				var t := j*.125
				var b := origin.lerp(tip,t)-Vector3.UP*(2.45*t*(1-t))
				m.beam(a,b,.042,WIRE)
				a = b
		last = top

func _fence(start: int, end: int, side: int) -> void:
	m.transform = Transform3D.IDENTITY
	m.tile = M.BARK
	var last: Vector3
	for d in range(start,end,4):
		var p := _foot(d,side*8.6)
		m.beam(p-Vector3.UP*.52,p+Vector3.UP*.68,.16,BEAM)
		if d!=start:
			for h: float in [.29,.56]:
				m.beam(last+Vector3.UP*h,p+Vector3.UP*h,.095,WOOD)
		last = p
	# Stubble field with a few round bales left beside the gate.
	for j in 6:
		var d := start+9+9*j
		var x := side*(15.0+(j*13)%11)
		var k: int = land.cell(_foot(d,x))
		# The final meadow pinches out against the motorway embankment.
		if land.region[k]<6000 or land.distance[k]<6:
			continue
		at(d,x,j*1.61)
		m.tile = M.STRAW
		m.cylinder(Vector3.UP*.87,.96,2.1,Color("d4b674"),11,-1,AXLE)
		for s in SIDES:
			m.cylinder(Vector3(s*1.06,.87,0),.7,.06,Color("b89b62"),11,-1,AXLE)

func _homestead() -> void:
	facing(6321,-1,21)
	m.tile = M.STONE
	m.box(Vector3.DOWN*.86,Vector3(14.4,4.23,9.7),STONE)
	m.tile = M.PLASTER
	m.box(Vector3.UP*3.94,Vector3(14,5.9,9.4),Color("d9d3bb"))
	roof(14,9.4,6.83,4.83,OXIDE,WHITE,1.5)
	for i in [-2,-1,0,1,2]:
		for floor_index in [0,1]:
			if i or floor_index:
				window(Vector3(i*2.68,2.14+floor_index*3,4.74),1.1,1.62,Color("425851"),not floor_index)
	m.box(Vector3(0,1.61,4.8),Vector3(1.48,3.23,.26),BEAM)
	m.box(Vector3(0,3.37,5.3),Vector3(2.62,.26,1.56),SLATE)
	m.tile = M.STONE
	m.box(Vector3(4.5,9.98,-1.23),Vector3(1.22,5.45,.89),OXIDE)
	facing(6349,-1,17.4)
	m.tile = M.BOARDS
	m.box(Vector3.UP*1.62,Vector3(16,10.15,11),Color("75503a"))
	roof(16,11,6.46,4.85,SLATE,WOOD)
	for i in [-1,1]:
		var p := Vector3(i*3.51,2.29,5.56)
		m.box(p,Vector3(5.96,5.76,.21),BEAM)
		m.beam(p+Vector3(-2.87,-2.61,.14),p+Vector3(2.87,2.61,.14),.21,OAK)
		m.box(p+Vector3(0,2.91,.14),Vector3(6.39,.19,.23),IRON)

func _shelter() -> void:
	facing(6518,1,4.22)
	m.tile = M.STONE
	m.box(Vector3.DOWN*.22,Vector3(6,.78,3.45),STONE)
	m.tile = M.BOARDS
	m.box(Vector3(0,1.74,-1.27),Vector3(5.24,3.48,.21),WOOD)
	for s in SIDES:
		m.box(Vector3(s*2.52,1.69,0),Vector3(.24,3.38,2.53),BEAM)
	roof(5.3,2.7,3.34,1.3,SLATE,WOOD)
	bench(Vector3.ZERO)
	m.cylinder(Vector3(3.83,1.94,1.42),.074,5.34,STEEL,6)
	var p := Vector3(3.83,4.33,1.42)
	m.tile = M.PAINT
	m.cylinder(p,.64,.12,GREEN,24,-1,AXLE)
	for s in [-1,1]:
		m.cylinder(p+Vector3.RIGHT*.08*s,.54,.06,Color("f4d137"),24,-1,AXLE)
		m.label(p+Vector3.RIGHT*.13*s,"H",.54,.71,GREEN,Basis(Vector3.UP,s*PI/2))
