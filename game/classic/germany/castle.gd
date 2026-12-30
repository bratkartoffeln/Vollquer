extends "village.gd"
## Schlossberg. The curtain wall climbs above the switchbacks. The
## rectangular keep and the double gate have distinct roof profiles.
const MAROON := Color("773430")
const CHALK := Color("d9c6a4")
const SHALE := Color("515763")
const SCALE := preload("land.gd").SCALE
var gate: Vector3
var mineral := FastNoiseLite.new()

func build() -> void:
	mineral.frequency = .092
	residential = true
	gate = course.frame(4180).origin
	gate.y = course.SUMMIT*Y
	_curtain()
	batch("CurtainWall")
	_keep()
	_gates()
	batch("Schlossberg")
	_court()
	batch("Burghof")
	_descent()
	batch("RockCut")

func _place(x: float,z: float,yaw:=0.0) -> void:
	# All parts of the north wall use the same local datum as the
	# main gate. Preserve the vertical silhouette above the valley.
	var p := gate+Vector3(x-715,0,z+905)*SCALE
	m.transform = Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(Vector3(SCALE,Y,SCALE)),p)
	m.tile = M.STONE

# Wrap individual lifts of masonry around the footprint. A fresh bond
# and course height at each lift break up the small repeating atlas tile.
# Weathering uses world space so it continues across corners and turrets.
func _stonework(ring: PackedVector3Array, low: float, high: float, tint: Color, flare := 0.0) -> void:
	if m.classic:
		m.tile = M.STONE
		for i in ring.size():
			var a := ring[i-1]
			var b := ring[i]
			m.quad(a*(1+flare)+Vector3.UP*low,b*(1+flare)+Vector3.UP*low,
					b+Vector3.UP*high,a+Vector3.UP*high,tint)
		return
	var base := low
	while base<high:
		var top := minf(base+rng.randf_range(2.6,4.6),high)
		var offset := rng.randf()
		var scale_x := rng.randf_range(.18,.29)
		var courses := maxf(1,roundf((top-base)*rng.randf_range(1.5,2.2)))
		for i in ring.size():
			var a := ring[i-1]
			var b := ring[i]
			var n := ceili(a.distance_to(b)/5.5)
			for j in n:
				var p := a.lerp(b,float(j)/n)
				var q := a.lerp(b,float(j+1)/n)
				var span := p.distance_to(q)*scale_x
				var foot := 1+flare*(high-base)/(high-low)
				var head := 1+flare*(high-top)/(high-low)
				m.panel(p*foot+Vector3.UP*base,q*foot+Vector3.UP*base,
						q*head+Vector3.UP*top,p*head+Vector3.UP*top,tint,M.STONE,
						Vector2(span,courses*.125),Vector2(offset,0))
				for k in range(m.points.size()-4,m.points.size()):
					var v := m.points[k]
					var h := (v.y-gate.y)/Y
					var grain := mineral.get_noise_3d(v.x,h,v.z)
					var damp := 1-smoothstep(-3,6,h+grain*5)
					var shade := tint.lerp(Color("746f5b"),damp*.72)
					m.ink[k] = shade.lightened(.23*grain)
				offset += span
		base = top

func _walls(x: float,z: float,low: float,high: float) -> void:
	_stonework(PackedVector3Array([Vector3(-x,0,-z),Vector3(x,0,-z),Vector3(x,0,z),Vector3(-x,0,z)]),
			low,high,STONE.lerp(CHALK,rng.randf_range(.03,.25)))

# Battered drum, recessed arrow loops and a projecting stone cornice.
# Only the exposed watch towers have an open fighting platform.
func _turret(r: float,h: float,pitch: float,slate := SHALE) -> void:
	var ring := PackedVector3Array()
	var bottom := -4.0
	var sides := 8 if m.classic else 16
	for i in sides:
		var p := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/sides)*r
		ring.append(p)
		bottom = minf(bottom,(land.ground(m.transform*p)-m.transform.origin.y)/Y-1)
	_stonework(ring,bottom,h,Color("b8a992"),.76/r)
	m.tile = M.STONE
	m.cylinder(Vector3.UP*(h-.55),r,1.1,CHALK,16,r+.54)
	m.cylinder(Vector3.UP*(h+.49),r+.54,1.0,STONE,16)
	for i in 8:
		var rot := Basis(Vector3.UP,TAU*i/8)
		var edge := rot.z
		m.tile = M.PAINT
		m.box(edge*(r+.76*4/(h-bottom))+Vector3.UP*(h-4),Vector3(.41,2.17,.23),INK,rot)
		m.tile = M.STONE
		m.box(edge*(r+.1)+Vector3.UP*(h-1.6),Vector3(.52,1.18,.54),CHALK,rot)
		if pitch==0:
			m.box(edge*r+Vector3.UP*(h+1.6),Vector3(r*.41,1.28,1.08),STONE,rot)
	if pitch==0:
		return
	m.tile = M.ROOF
	var rise := r*pitch
	m.cylinder(Vector3.UP*(h+1.48),r+.94,1.12,slate,16,r)
	m.cylinder(Vector3.UP*(h+2+rise*.5),r,rise,slate,16,.12)
	m.tile = M.STEEL
	m.cylinder(Vector3.UP*(h+2.88+rise),.19,1.88,IRON,6,.02)

func _curtain() -> void:
	var outline := PackedVector2Array([Vector2(715,-889),Vector2(803,-889),Vector2(803,-1039),
		Vector2(748,-1055),Vector2(658,-1041),Vector2(555,-1009),Vector2(550,-970)])
	for i in outline.size()-1:
		var a := outline[i]
		var b := outline[i+1]
		var length := a.distance_to(b)
		var center := a.lerp(b,.5)
		_place(center.x,center.y,-(b-a).angle())
		_walls(length*.5,2.1,-21,12.3)
		m.box(Vector3.UP*12.2,Vector3(length,.94,5.2),CHALK)
		var n := ceili(length/4.2)
		for j in n:
			var x := ((j+.5)/n-.5)*length
			m.box(Vector3(x,13.89,0),Vector3(2.42,2.46,4.2),STONE.lerp(CHALK,rng.randf_range(0,.35)))
			m.box(Vector3(x,15.17,0),Vector3(2.72,.31,4.54),CHALK)
			if j%3==1:
				m.box(Vector3(x,8.5,0),Vector3(.42,2.24,4.31),INK)
		# Tapered exterior buttresses follow the long stretches of wall.
		for j in range(3,n-2,5):
			var x := ((j+.5)/n-.5)*length
			var save := m.transform
			m.transform = save.translated_local(Vector3(x,0,3.15))
			_stonework(PackedVector3Array([Vector3(-1,0,-1.2),Vector3(1,0,-1.2),
					Vector3(1,0,1.2),Vector3(-1,0,1.2)]),-19,8.5,STONE,.8)
			m.box(Vector3.UP*8.6,Vector3(2.22,.6,2.7),CHALK)
			m.transform = save
		m.tile = M.BOARDS
		m.box(Vector3(0,10.1,-3.3),Vector3(length,.72,3.8),OAK)
		for j in n/2:
			var x := (j*2+.36)*4.2-length*.5
			m.beam(Vector3(x,9.97,-4.8),Vector3(x,5.6,-1.7),.53,BEAM)
		_place(b.x,b.y)
		_turret(6+i%3,17+i%2*4,[2.3,1.6,0.0,2.7,1.9,0.0][i],MAROON if i%3==0 else SHALE)
	# The short southern wall follows the guardrail, clear of the postern.
	for d in range(4516,4618,8):
		at(d,-10,0,0,false)
		m.tile = M.STONE
		_walls(1.6,3.3,-8.2,4.8)
		m.quad(Vector3(-1.6,4.8,-3.3),Vector3(1.6,4.8,-3.3),
				Vector3(1.6,4.8,3.3),Vector3(-1.6,4.8,3.3),STONE)
		m.box(Vector3.UP*5.31,Vector3(3.28,1.52,3.1),CHALK)
		m.box(Vector3(0,3.48,0),Vector3(3.41,.4,6.55),WOOD)
		if d%16==4:
			lantern(Vector3(1.86,0,0),3.7)

func _keep() -> void:
	_place(661,-987,0.07)
	_walls(14.5,13,-13.5,41.5)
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
	m.tile = M.PLASTER
	m.box(Vector3.UP*45,Vector3(28,5,25),CREAM)
	# Timber watch gallery below the hipped roof.
	var keep := m.transform
	m.tile = M.BOARDS
	for face in 4:
		m.transform = keep.rotated_local(Vector3.UP,face*PI*.5)
		var z := 12.6 if face%2==0 else 14.1
		m.box(Vector3(0,43,z),Vector3(22,.44,.38),BEAM)
		for j in range(-2,3):
			var x := float(j)*4.6
			m.box(Vector3(x,44.9,z),Vector3(.4,4.2,.36),BEAM)
			if j<2:
				m.beam(Vector3(x,43,z),Vector3(x+4.6,46.6,z),.33,WOOD)
	m.transform = keep
	m.tile = M.STONE
	m.box(Vector3(6,56,-4),Vector3(2.4,14,2.1),STONE)
	m.box(Vector3(6,63,-4),Vector3(2.85,.65,2.5),CHALK)
	roof(30,26,47,19,SHALE,LIME,10)
	banner(Vector3.UP*65.6,13,[MAROON,WHITE,MAROON])
	for x: int in SIDES:
		for z: int in SIDES:
			_place(661+x*14,-987+z*13)
			_turret(4.47,44,2.75 if x==z else 2.1)
	# Snow-laden junipers and exposed boulders on the sheltered slope.
	for i in 23:
		var x := 575.0+(i%8)*7.4+rng.randf_range(-2,2)
		var z := -987.0+(i/8)*10+rng.randf_range(-3,3)
		_place(x,z,rng.randf_range(-PI,PI))
		m.transform.origin.y = land.ground(m.transform.origin)
		m.tile = M.ROCK
		m.cylinder(Vector3.ZERO,rng.randf_range(1.7,3.6),rng.randf_range(1.6,3.2),STONE,7,1.23)
		if i%4==0:
			continue
		var h := rng.randf_range(3.2,11.0)
		m.tile = M.BARK
		m.cylinder(Vector3(.74,h*.21,.46),.24,h*.6,BEAM,6,.16)
		m.tile = M.FOLIAGE
		for tier in 3:
			var r := h*(.28-tier*.058)
			var pos := Vector3(.74,h*(.42+.2*tier),.46)
			m.cylinder(pos,r,h*.4,Color("354e43"),8,.08)
			m.cylinder(pos+Vector3.UP*h*.054,r*.94,h*.37,Color("c4d2d7"),8,.06)
	_place(661,-987,0.07)
	m.box(Vector3(0,4,13.21),Vector3(6,9,1),BEAM)
	m.cylinder(Vector3(0,8.42,13.25),3.0,1.04,BEAM,12,-1,FACE)
	for j in 3:
		m.box(Vector3(0,.24+j*.5,16-j),Vector3(7,.5,2.31),CHALK)
		m.box(Vector3(0,2.52+j*2.21,13.79),Vector3(5.83,.34,.19),INK)
	for s: int in SIDES:
		lantern(Vector3(3.74*s,1.4,14.12),4.36)
	_place(755,-960,-.7)
	m.tile = M.PLASTER
	m.box(Vector3.UP*5.74,Vector3(19,15,12),LIME)
	roof(19,12,13,7.6,SHALE,CREAM,2)
	for j in 5:
		window(Vector3(j*3.47-7,8,6.1),1.26,3.21,RED)
	m.tile = M.BOARDS
	m.box(Vector3(0,1.51,6.075),Vector3(2.07,3.2,.18),BEAM)
	for x in [-7,-3.5,3.5,7]:
		window(Vector3(x,2.3,6.046),1.29,1.93,MAROON)
	enamel(Vector3(0,4.24,6.034),"BURGSCHÄNKE",.72,MAROON)

func _gates() -> void:
	# Two flanking towers and a narrow winding beam carry the gate.
	# There is no roof between the towers or across the descent.
	at(4180,0,0,0,false)
	var edge: float = course.width(4180)*.5
	var base := m.transform
	for side: int in SIDES:
		m.transform = base.translated_local(Vector3(side*(edge+4.4),0,0))
		_turret(3.54,16.3,2.18)
		m.transform = base
		m.tile = M.STONE
		m.box(Vector3(side*(edge+.55),5.75,0),Vector3(1.11,15,2.52),STONE)
		window(Vector3(side*(edge+4.4),9.21,3.98),1.12,2.35,MAROON)
		lantern(Vector3(side*(edge+.8),0,2.17),4.36)
	m.tile = M.BARK
	m.box(Vector3.UP*13.97,Vector3(2*edge+2.2,.83,1.05),BEAM)
	at(4620,10.38,0,0,false)
	_turret(3.21,9.83,0)
	lantern(Vector3(-3.52,0,2.76),4.2)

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
	var gates := road_gates(4268,4556)
	for i in gates.size()-1:
		var d := gates[i]
		at(d,7.54,0,0,false)
		var next: Transform3D = course.frame(gates[i+1])
		var end: Vector3 = m.transform.affine_inverse()*(next*(Vector3.RIGHT*7.54))
		m.tile = M.STONE
		if m.classic:
			# Mitre the coping at each road joint. Butt-ended beams leave
			# small wedges open on the outside of the coarser bends.
			var a := Vector3.RIGHT*.64
			var b := m.transform.basis.inverse()*next.basis.x*.64
			var top := Vector3.UP*.72
			for side in SIDES:
				var p: Vector3 = side*a
				var q: Vector3 = end+side*b
				m.quad(p-Vector3.UP,q-Vector3.UP,q+top,p+top,STONE)
			m.quad(top-a,top+a,end+top+b,end+top-b,CHALK)
		else:
			m.beam(Vector3.DOWN*.33,end-Vector3.UP*.33,1.51,STONE)
			m.beam(Vector3.UP*.63,end+Vector3.UP*.63,.49,CHALK)
		for station in range(d,gates[i+1],4):
			if station%32==12:
				lantern(Vector3.UP*.72+end*inverse_lerp(d,gates[i+1],station),3.31)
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

func _descent() -> void:
	# One continuous battered rock face on the uphill side. Vary the
	# height along the road and taper it into the grassy cutting.
	var last := PackedVector3Array()
	var phase := 0.0
	for d in range(4644,4853,4):
		var pose: Transform3D = course.frame(d)
		var strength := smoothstep(4644,4692,d)*(1-smoothstep(4756,4852,d))
		var high := strength*(13.9+2.6*sin(d*.091)+1.4*cos(d*.23))
		var edge: float = course.width(d)*.5+2.83+.54*sin(d*.16)
		var face := PackedVector3Array()
		for offset: Vector2 in [Vector2(0,-5),Vector2(.23,high*.35),Vector2(.72,high*.79),
				Vector2(2.42,high),Vector2(7.59,high*.77),Vector2(13.45,-6)]:
			var point := pose*Vector3(-edge-offset.x,offset.y*Y,0)
			face.append(point)
		if last.size():
			var span := face[0].distance_to(last[0])/7
			for i in face.size()-1:
				var rock := i<3
				var shade := Color("958b7c") if rock else Color("768451")
				m.panel(last[i],face[i],face[i+1],last[i+1],shade,M.ROCK if rock else M.PASTURE,
						Vector2(span,1.0),Vector2(phase,0))
			phase += span
		last = face
