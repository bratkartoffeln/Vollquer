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
