extends "village.gd"
## Birkensee. Root the rushes and the landing in the final, smoothed bank.
const Land = preload("land.gd")
const LEVEL := Land.BIRCH_LEVEL*Y
const PIER_X := 755.0
const MOORING_Z := -177.0
const TIMBER := Color("755337")

func build() -> void:
	var shore := Vector3(PIER_X,LEVEL,Land.BIRKENSEE.y)
	while shore.z>Land.BIRKENSEE.y-120 and land.ground(shore)<LEVEL:
		shore.z -= .25
	m.transform = Transform3D(Basis.from_scale(Vector3(1,Y,1)),shore)
	_landing()
	batch("Bootshaus")
	var bay := Vector3(580,LEVEL,MOORING_Z)
	while bay.x>511 and land.ground(bay)<LEVEL:
		bay.x -= .25
	m.transform = Transform3D(Basis(Vector3.UP,PI/2)*Basis.from_scale(Vector3(1,Y,1)),bay)
	_mooring()
	batch("Bootsunterstand")
	var coast: Curve2D = land.birch_bank
	for i in 440:
		var xz := coast.sample_baked(i*coast.get_baked_length()/440)
		var clear := absf(xz.x-PIER_X)>16 or xz.y> -240
		if clear and (absf(xz.y-MOORING_Z)>10 or xz.x>580):
			_waterline(Vector3(xz.x,0,xz.y),i)
		if i%55==54:
			batch("Schilf%d"%i)

func _waterline(p: Vector3,i: int) -> void:
	p.y = land.ground(p)
	if absf(p.y-LEVEL)>.53:
		return
	m.transform = Transform3D(Basis.from_scale(Vector3(1,Y,1)),p)
	if i%5==1:
		m.tile = M.ROCK
		var r := rng.randf_range(.66,1.77)
		var slope := Basis(Vector3.RIGHT,.28)*Basis.from_scale(Vector3(1,.77,.71))
		m.cylinder(Vector3.ZERO,r,1.6*r,Color("858378"),7,r*.48,slope)
	elif (i*3)%29<18:
		m.tile = M.FOLIAGE
		for j in 9:
			var stem := Vector3(rng.randf_range(-1,1),-.56,rng.randf_range(-1,1))
			var tip := stem+Vector3(rng.randf_range(-.42,.42),rng.randf_range(1.7,2.52),.18)
			var blade := Vector3(.13,0,.16 if j%2 else -.16)
			m.tri(stem-blade,stem+blade,tip,Color("738937") if j%2 else Color("8d954f"))
			if j%4==0:
				m.cylinder(tip,.073,.43,TIMBER,4)

func _landing() -> void:
	# Pile caps define the level of both the timber shed and the pier.
	# The inland end of the planking runs into the gravel bank.
	m.tile = M.BOARDS
	m.box(Vector3(0,.82,7),Vector3(2.62,.45,21),OAK)
	m.box(Vector3(6.7,.82,8),Vector3(10.78,.45,12),TIMBER)
	m.box(Vector3(-5.28,.82,16.3),Vector3(7.94,.45,2.4),OAK)
	for z in [-2,2,6,10,14,17]:
		for x in [-1.17,1.17]:
			_pile(x,z,1.46)
	for x in [3,7,11.67]:
		for z in [2.4,8,13.63]:
			_pile(x,z,1.04)
	for x in [-4.7,-8.8]:
		_pile(x,16.3,1.54)
	var pier := m.transform
	m.transform = pier.translated_local(Vector3(7,1.045,7.36))
	m.tile = M.BOARDS
	m.box(Vector3.UP*2.08,Vector3(8,4.16,9.3),Color("874b36"))
	roof(8,9.3,4.16,2.28,SLATE,CREAM)
	var shed := m.transform
	for s: int in SIDES:
		m.transform = shed.rotated_local(Vector3.UP,PI if s<0 else 0.0)
		m.tile = M.BOARDS
		for x: int in SIDES:
			m.box(Vector3(x*1.12,1.63,4.72),Vector3(2.22,3.23,.12),Color("46646a"))
			m.beam(Vector3(x*.14,.16,4.82),Vector3(x*2.1,3.06,4.82),.12,CREAM)
		window(Vector3(0,4.97,4.67),1.12,1.04)
		m.transform = shed.rotated_local(Vector3.UP,s*PI/2)
		for j in [-1,0,1]:
			window(Vector3(j*2.48,2.42,4.02),1.36,1.51)
	m.transform = pier
	lantern(Vector3(-1,1.05,3),3.12)
	# Moor the two skiffs alongside the short arm at its outer end.
	for j in 2:
		m.transform = pier.translated_local(Vector3(-3.35-3.68*j,0,12.12))
		_skiff(Color("476d65") if j else Color("973f2b"))

func _pile(x: float,z: float,top: float) -> void:
	var ground: float = land.ground(m.transform*Vector3(x,0,z))
	var base := (ground-LEVEL)/Y-.69
	if base<top:
		m.cylinder(Vector3(x,(top+base)*.5,z),.18,top-base,TIMBER,7)

# Open paired slip sheds. The legs continue below the actual lake bed.
func _mooring() -> void:
	m.tile = M.BOARDS
	m.box(Vector3(0,.71,5.5),Vector3(2.2,.39,17),OAK)
	for z in [-1,3,7,11,13.7]:
		for s: int in SIDES:
			_pile(s*.92,z,1.31)
	var pier := m.transform
	for s: int in SIDES:
		m.transform = pier.translated_local(Vector3(s*3.48,0,9))
		m.tile = M.BARK
		for x in [-1.96,1.96]:
			for z in [-3.6,0,3.6]:
				_pile(x,z,3.64)
			m.box(Vector3(x,3.5,0),Vector3(.22,.26,7.77),TIMBER)
		m.tile = M.BOARDS
		m.box(Vector3(0,2.1,-3.6),Vector3(4.02,3.18,.16),TIMBER)
		for j in 3:
			m.box(Vector3(s*1.95,1+j*.67,0),Vector3(.17,.48,7.39),TIMBER)
		roof(4.11,7.68,3.65,1.59,Color("884a31") if s<0 else SLATE,TIMBER)
		_skiff(Color("bd7e3e") if s<0 else Color("447688"),true)

func _skiff(tint: Color,covered := false) -> void:
	m.tile = M.BOARDS
	var keel := Vector3(0,-.17,0)
	for s: int in SIDES:
		var bow := Vector3(0,.68,2.67)
		var side := Vector3(s*.86,.52,1.22)
		var stern := Vector3(s*.68,.48,-2.16)
		m.tri(keel,bow,side,tint)
		m.tri(keel,side,stern,tint)
		m.tri(keel,stern,Vector3(0,.48,-2.16),tint)
		m.beam(bow,side,.11,CREAM)
		m.beam(side,stern,.11,CREAM)
		m.box(Vector3(0,.44,s*.83),Vector3(1.39,.14,.4),OAK)
	if covered:
		m.beam(Vector3(0,.48,-2.16),Vector3(.34,1.04,-3.6),.037,TIMBER)
	else:
		m.beam(Vector3(0,.68,2.67),Vector3(.34,1.04,3.11),.037,TIMBER)
