extends "village.gd"
## Schlossberg. The curtain wall climbs above the switchbacks. The
## rectangular keep and the double gate have distinct roof profiles.
const MAROON := Color("773430")
const CHALK := Color("d9c6a4")
const SHALE := Color("515763")
const SCALE := preload("land.gd").SCALE
var gate: Vector3

func build() -> void:
	gate = course.frame(4180).origin
	gate.y = course.SUMMIT*Y
	_curtain()
	batch("CurtainWall")
	_keep()
	_gates()
	batch("Schlossberg")
	_court()
	batch("Burghof")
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
	roof(30,26,47,19,SHALE,LIME,10)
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
	roof(19,12,13,7.6,SHALE,CREAM,2)
	for j in 5:
		window(Vector3(j*3.47-7,8,6.1),1.26,3.21,RED)
	plaque(Vector3(0,4.37,6.24),"BURGSCHÄNKE",15,2.14,MAROON)

func _gates() -> void:
	for d: int in [4180,4620]:
		var entry := d==4180
		at(d,0,0,0,false)
		var opening := 17 if entry else 13
		arch(opening,11,7)
		roof(opening+5,7,14,6,SHALE,CHALK,1.24)
		plaque(Vector3(0,12.42,3.89),"SCHLOSSBERG" if entry else "TALTOR",opening,2.21,MAROON)
		var base := m.transform
		for s: int in SIDES:
			m.transform = base.translated_local(Vector3(s*(opening*.5+4.4),0,0))
			tower(4.96 if entry else 4.1,18 if entry else 12,true)
			m.transform = base
			var x := s*(opening*.5+.41)
			banner(Vector3(x-4.6 if s<0 else x,10,5.58),6,[MAROON,GOLD])
			_torch(Vector3(x,2,5.54))
			window(Vector3(s*(opening*.5+4),10,5.22),1.1,2.64,RED)
		# A carved keystone and a bicolour shield above the gate.
		m.tile = M.STONE
		m.cylinder(Vector3(0,15.2,3.98),1.58,.48,CHALK,8,-1,FACE)
		for s: int in SIDES:
			m.box(Vector3(s*.47,15.52,4.27),Vector3(.94,1.04,.17),MAROON if s<0 else GOLD)
			m.tri(Vector3(0,13.97,4.36),Vector3(0,15,4.36),Vector3(s*.94,15,4.36),GOLD if s<0 else MAROON)

func _torch(p: Vector3) -> void:
	lantern(p-Vector3.UP*2,4.36)

func _court() -> void:
	# The well is in the inner bend, clear of the postern road.
	at(4365,-28.65*SCALE)
	m.tile = M.STONE
	m.cylinder(Vector3.DOWN*.17,4.2,1.1,STONE,12)
	m.cylinder(Vector3.UP*.94,2.4,1.23,STONE,12)
	m.cylinder(Vector3.UP*1.63,2.6,.33,CHALK,12)
	m.cylinder(Vector3.UP*1.81,2.11,.05,INK,12)
	for side in SIDES:
		m.box(Vector3(side*2.35,3.3,0),Vector3(.29,4.1,.38),BEAM)
	m.cylinder(Vector3.UP*3.6,.27,5.6,OAK,9,-1,AXLE)
	m.cylinder(Vector3.UP*2.68,.06,2.3,IRON,6)
	roof(5.68,4.22,5.1,1.94,SHALE,WOOD)
	# Old tithe barn with recessed double doors and half-timbered gable.
	facing(4301,1,10.4)
	m.tile = M.STONE
	m.box(Vector3.UP*1.63,Vector3(19,7.36,10),STONE)
	m.tile = M.PLASTER
	m.box(Vector3.UP*7.07,Vector3(19.45,3.8,10.42),CHALK)
	roof(19.42,10.46,8.85,5.56,SHALE,CHALK,1.5)
	m.tile = M.BOARDS
	for side in SIDES:
		m.box(Vector3(side*1.5,2.3,5.03),Vector3(2.94,4.64,.31),BEAM)
		for y in [1.12,3.54]:
			m.box(Vector3(side*2.35,y,5.24),Vector3(1.63,.18,.1),IRON)
	for i in 7:
		var x := 3.09*i-9.27
		m.box(Vector3(x,7,5.3),Vector3(.24,4,.28),BEAM)
		if i<6:
			if i in [0,5]:
				m.beam(Vector3(x,5.26,5.31),Vector3(x+3.09,8.81,5.31),.21,BEAM)
			else:
				window(Vector3(x+1.55,7.1,5.3),.97,1.71,MAROON)
	for y in [5.26,8.81]:
		m.box(Vector3(0,y,5.3),Vector3(19.6,.29,.28),BEAM)
	# Stone coping and wrought-iron lights along the terrace.
	for d in range(4268,4556,4):
		at(d,7.54,0,0,false)
		var next: Transform3D = course.frame(d+4)
		var end: Vector3 = m.transform.affine_inverse()*(next*(Vector3.RIGHT*7.54))
		m.tile = M.STONE
		m.beam(Vector3.DOWN*.33,end-Vector3.UP*.33,1.51,STONE)
		m.beam(Vector3.UP*.63,end+Vector3.UP*.63,.49,CHALK)
		if d%32==12:
			lantern(Vector3.UP*.72,3.31)
	for d in [4220,4259,4352,4449,4512]:
		facing(d,1,4.68)
		bench(Vector3.ZERO)
	# Linden trees shade the benches. The circular beds follow the
	# contour and stand on the far side of the low parapet.
	for d in [4220,4261,4332,4372,4410,4466,4516]:
		facing(d,1,7.23)
		_linden()
	for d in [4286,4327,4440]:
		facing(d,-1,8.31)
		_linden()
	# Retaining face above the valley and a rock shelf at the fall.
	for i in 25:
		at(4666+4*i,-10.36-rng.randf(),0,0,false)
		m.tile = M.ROCK
		var h := 7.3+6.37*pow(sin(i*.36),2)
		var tilt := Basis(Vector3(1,.2,-.4).normalized(),rng.randf_range(-.24,.26))
		m.cylinder(Vector3(0,h*.27,0),3.57,h,Color("87837f"),7,2.83,tilt)
		m.cylinder(Vector3(-.6,h*.66,0),3.05,3.8,Color("756f68"),7,2.14,tilt)

func _linden() -> void:
	m.tile = M.STONE
	m.cylinder(Vector3.DOWN*.4,2.4,1.66,STONE,12)
	m.cylinder(Vector3.UP*.43,2.53,.22,CHALK,12)
	m.tile = M.PASTURE
	m.cylinder(Vector3.UP*.56,2.17,.12,Color("667f37"),12)
	m.tile = M.BARK
	m.cylinder(Vector3.UP*2.7,.32,4.76,BEAM,7,.21)
	for i in 6:
		var bough := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)*1.17
		m.tile = M.BARK
		m.beam(Vector3.UP*2.54,bough+Vector3.UP*4.6,.22,BEAM)
		m.tile = M.FOLIAGE
		var center := bough+Vector3.UP*(4.75+i*.38)
		m.cylinder(center,1.4,2.51,Color("4e6935"),7,2.06)
		m.cylinder(center+Vector3.UP*2,2.06,1.49,Color("739345"),7,.73)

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
