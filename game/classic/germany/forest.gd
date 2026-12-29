extends "village.gd"
## Forest floor, rock canopy, gorge, mountain switchbacks and the lake.
const Land = preload("land.gd")
const MOSS := Color("628439")
const BASALT := Color("776b61")
const SPRAY := Color("b4e8f4")
const FRESH := Color("409abf")

func build() -> void:
	_lakeside()
	batch("Lake")
	_woodland()
	batch("BlackForest")
	_falls()
	_ravine()
	batch("Waterfall")
	_hairpins()
	batch("Switchbacks")
	_banks()
	batch("Reeds")
	_fireflies()
	batch("Fireflies")

func _stone(p: Vector3,r: float,h: float,col:=BASALT) -> void:
	var rot := Basis(Vector3.UP,rng.randf()*TAU)*Basis(Vector3.RIGHT,rng.randf_range(-.21,.21))
	m.tile = M.ROCK
	m.cylinder(p,r,h,col,6,r*.73,rot)
	m.cylinder(p+rot.y*h*.56,r*.75,h*.15,col.lightened(.14),6,r*.48,rot)
	if rng.randf()>.43:
		m.tile = M.PASTURE
		m.cylinder(p+rot.y*h*.66,r*.52,h*.081,MOSS,6,r*.46,rot)
	m.tile = M.PAINT

func _lakeside() -> void:
	for i in 270:
		var theta := TAU*i/270
		var point := Land.LAKE
		var axis := Vector2(cos(theta),sin(theta))
		for j in range(10,226,2):
			point = Land.LAKE+axis*j
			if Land.shore(point)>=.96:
				break
		var p := Vector3(point.x,0,point.y)
		p.y = land.ground(p)
		if absf(p.y-Land.WATER*Y)>1.21:
			continue
		m.transform = Transform3D(Basis.from_scale(Vector3(1,Y,1)),p)
		if i%6==0:
			_stone(Vector3.ZERO,rng.randf_range(.8,2.4),rng.randf_range(1.7,3.8))
		else:
			for j in 8:
				var pos := Vector3(rng.randf_range(-1,1),0,rng.randf_range(-1,1))
				var top := pos+Vector3(.32,rng.randf_range(1.5,2.63),0)
				m.tri(pos-Vector3(.13,0,.13),pos+Vector3(.13,0,.13),top,MOSS if j%2 else GRASS)
				if j%4==0:
					m.cylinder(top,.12,.58,WOOD,5)
	# Find the beach from the same tessellated bank as the waterline.
	var jetty := Vector3(Land.LAKE.x,Land.WATER*Y,Land.LAKE.y)
	while jetty.z<Land.LAKE.y+145 and land.ground(jetty)<Land.WATER*Y:
		jetty.z += 1
	m.transform = Transform3D(Basis.from_scale(Vector3(1,Y,1)),jetty)
	m.tile = M.BOARDS
	m.box(Vector3(0,.66,-8),Vector3(4.7,.5,20),OAK)
	for k in 6:
		for s: int in SIDES:
			m.cylinder(Vector3(2.26*s,-.6,-k*3.4),.27,5,WOOD,8)
	m.box(Vector3(0,.66,-19),Vector3(14,.53,3.8),OAK)
	for j in 3:
		var p := jetty+Vector3(-6+j*8,0,-23-j*2)
		m.transform = Transform3D(Basis(Vector3.UP,1.3*j)*Basis.from_scale(Vector3(1,Y,1)),p)
		m.cylinder(Vector3.UP*.36,1.4,.84,HUES[j],8,1.8,Basis.from_scale(Vector3(.72,1,1.6)))
		m.cylinder(Vector3.UP*.79,1.47,.15,BEAM,8,-1,Basis.from_scale(Vector3(.72,1,1.6)))
		for s: int in SIDES:
			m.box(Vector3(0,.91,s),Vector3(2.1,.18,.4),OAK)
			m.beam(Vector3(0,1.14,0),Vector3(s*2.7,.85,0),.19,OAK)
			m.box(Vector3(s*2.56,.84,0),Vector3(.72,.18,.44),WOOD)
	# The peninsula is a windbreak around the landing stage.
	for j in 11:
		var p := Vector3(537+j%4*3,0,-333-5*j)*Land.SCALE
		p.y = land.ground(p)
		if p.y<Land.WATER*Y:
			continue
		m.transform = Transform3D(Basis.from_scale(Vector3(1,Y,1)),p)
		m.cylinder(Vector3.UP*2,.4,6,BEAM,6)
		m.tile = M.FOLIAGE
		for k in 3:
			m.cylinder(Vector3.UP*(5+k*2),3.7-k*.7,6,GREEN,8,.28)

func _woodland() -> void:
	for d in range(2950,3380,6):
		var s := -1 if d%4 else 1
		if (d>3190 and d<3260) or (s<0 and d<2990):
			continue
		at(d,s*rng.randf_range(8.7,11.4))
		if d%5==0:
			m.tile = M.BARK
			m.cylinder(Vector3.UP*.52,.84,1.56,BEAM,8,.68)
			m.cylinder(Vector3.UP*1.35,.61,.12,OAK,9)
		elif d%7==0:
			_mushroom(1.6)
		elif s<0 or d>3300:
			_stone(Vector3.ZERO,rng.randf_range(1.15,2.91),rng.randf_range(2.35,6.11))
	facing(3151,-1,8.35)
	m.tile = M.BARK
	m.box(Vector3.UP*2,Vector3(12,6,9),OAK)
	roof(12,9,5,4,SLATE,WOOD)
	window(Vector3(2,2.8,4.6),2,2,RED)
	m.box(Vector3(-2,1.6,4.6),Vector3(2.42,3.61,.3),BEAM)
	for d in [2998,3123,3272]:
		at(d,-8.32)
		m.tile = M.BARK
		for k in 4:
			for j in 4-k:
				m.cylinder(Vector3(j+.5*k-1.6,.41+k*.85,0),.48,6.21,BEAM,9,-1,FACE)
				m.cylinder(Vector3(j+.5*k-1.6,.41+k*.85,3.14),.41,.03,OAK,9,-1,FACE)
	for j in 4:
		at(3071+j*2,9+j%2*2)
		_mushroom(1.63+j*.48)
	# A tilted saucer, its landing gear and two puzzled foresters.
	at(3033,-14,.2)
	m.transform = m.transform.rotated_local(Vector3.BACK,-.39)
	m.cylinder(Vector3.UP*1.48,3.61,1.53,STEEL,14,6.1)
	m.cylinder(Vector3.UP*2.74,6.1,1.03,IRON,14,2.8)
	m.cylinder(Vector3.UP*4,2.8,2.1,GLASS,12,1.36)
	for k in 14:
		var p := Vector3.RIGHT.rotated(Vector3.UP,k*TAU/14)*5.8
		m.cylinder(p+Vector3.UP*2.24,.39,.39,M.glow(BULB),6)
	for s: int in SIDES:
		at(3034+2*s,-7.2)
		person(m,Vector3.ZERO,GREEN)
		m.cylinder(Vector3.UP*1.51,.51,.21,GREEN,7)
		m.cylinder(Vector3.UP*1.77,.31,.52,GREEN,7,.2)
		at(3299+s,7.36)
		person(m,Vector3.ZERO,RED)
		m.box(Vector3(0,1.18,-.48),Vector3(1,2.14,.86),OAK)
		m.cylinder(Vector3(0,2.38,-.55),.32,1.41,SKY,8,-1,AXLE)
	at(3252,-9.6)
	m.cylinder(Vector3.UP*2.2,.19,4.83,WOOD)
	plaque(Vector3(-1,4,0),"< BURG",4.61,1.12,GREEN)
	plaque(Vector3(1,2.7,0),"BURG >",4.61,1.12,GREEN)

func _mushroom(r: float) -> void:
	m.cylinder(Vector3.UP*r*.52,.29*r,r*1.3,CREAM,7,.18*r)
	m.cylinder(Vector3.UP*r*1.37,.92*r,r*.68,RED,9,.32*r)
	for j in 7:
		var v := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/7)*.61
		m.cylinder((v+Vector3.UP*1.43)*r,r*.14,r*.12,WHITE,6)

func _falls() -> void:
	for d in range(3342,3478,6):
		at(d,11,0,0,false)
		# The first bend above the cascade doubles back over the ridge.
		_stone(Vector3(1,3,0),rng.randf_range(5.2,6.4),rng.randf_range(16.6,19.5),BASALT)
		if d<3376 or d>3422:
			at(d,-9)
			_stone(Vector3.ZERO,2.5,rng.randf_range(2.8,7.4))
	at(3400,0,0,0,false)
	m.tile = M.ROCK
	for i in 8:
		var z := i*4.4-15.4
		m.cylinder(Vector3(2.6,12.41,z),8.94,5.62,STONE,7,9.52)
		m.cylinder(Vector3(1.79,15.4,z),8.93,2.76,MOSS,6,8.0)
		m.cylinder(Vector3(1.79,16.9,z),8.34,.66,MOSS,6,7.6)
	# The spray divides the cascade into a series of curling tongues.
	# Each sheet passes over the road and down the open side of the gorge.
	for j in 32:
		var z := j*.81-13
		var edge := 9.0+1.9*sin(z*.58)+.48*cos(z*1.6)
		var path := PackedVector3Array([Vector3(edge,18,z),Vector3(-5,17.92,z),
			Vector3(-8.3,15.51,z),Vector3(-9.57,10.2,z),Vector3(-10.6,-2,z),Vector3(-13.1,-19.8,z)])
		var tint := FRESH.lerp(SPRAY,rng.randf_range(.11,.97))
		for k in path.size()-1:
			var a := path[k]
			var b := path[k+1]
			var w := Vector3.BACK*.86
			m.panel(a,a+w,b+w,b,tint,M.FOAM,Vector2(.33,1.32))
		for i in 3:
			m.cylinder(Vector3(-11-rng.randf()*5,-18.48+rng.randf(),z),1.85,1.37,SPRAY,7,1.17)
	# Boulder lip and foaming basin visible from the first switchback.
	# The road above the spillway now sits 18–20 m above the lower
	# deck. Taper the boulder bank where it meets the switchback.
	for i in 19:
		var z := i*1.46-13.14
		var p := Vector3(9.0+1.9*sin(z*.58)+.48*cos(z*1.6),15.1+1.6*smoothstep(-10,6,z),z)
		_stone(p,2.54,3.11)
		if i%2==0:
			_stone(p+Vector3(-2,.26,.7),1.85,2.61)
	for s: int in SIDES:
		for i in 11:
			var high := 17.27+.67*sin(i*2.6+s)
			if s<0:
				high = lerpf(high,14.4,smoothstep(5,8,i))
			_stone(Vector3(-7+i*1.72,high,(13.1+sin(i*1.9))*s),2.72,4.38)
	for i in 17:
		m.tile = M.FOAM
		m.cylinder(Vector3(5+sin(i*1.5)*.8,18,-12+i*1.5),.92,.17,SPRAY,7,.71)
	# Broken whitecaps mark the drop seen from the road above.
	for i in 27:
		var crest := Vector3(-5.3+.64*sin(i*1.19),17.84,-12+i*.92)
		m.cylinder(crest,.91+.3*cos(i*2.7),.64+.24*sin(i),Color("def6f6"),7,.52)
		m.cylinder(crest+Vector3(1.47,.18,.51),.26,.12,SPRAY,6)
	m.tile = M.FOAM
	for i in 64:
		m.cylinder(Vector3(-7.12+rng.randf(),rng.randf()*5.6,-13+rng.randf()*26),.086,.51,SPRAY,5)
	for side: int in SIDES:
		_timber_support(Vector3(side*5.96,0,17))
		_timber_support(Vector3(side*5.96,0,-17))

func _timber_support(p: Vector3) -> void:
	m.tile = M.BARK
	m.box(p+Vector3.UP*3.78,Vector3(.77,11,.83),BEAM)
	m.beam(p+Vector3.UP*6.92,p+Vector3(-signf(p.x)*3,9.72,0),.57,OAK)
	lantern(p+Vector3.BACK*.36,3.67)

func _ravine() -> void:
	for d in range(3480,3552,4):
		at(d,0,0,0,false)
		var next: Transform3D = course.frame(d+course.STEP)
		for s: int in SIDES:
			var p := Vector3(s*5.62,0,0)
			var q: Vector3 = m.transform.affine_inverse()*(next*p)
			m.box(p+Vector3.UP*.63,Vector3(.34,2.41,.31),BEAM)
			m.beam(p+Vector3.UP*1.62,q+Vector3.UP*1.62,.19,OAK)
			m.beam(p+Vector3.DOWN*.58,q+Vector3.DOWN*2.62,.29,OAK)
			m.beam(p+Vector3.DOWN*2.62,q+Vector3.DOWN*2.62,.28,BEAM)
			m.beam(q+Vector3.DOWN*.58,q+Vector3.DOWN*2.62,.23,BEAM)
			if d%16==0:
				m.box(p-Vector3.UP*11,Vector3(.62,24,.66),BEAM)
	for d in range(3526,3568,6):
		at(d,-10)
		_stone(Vector3.ZERO,3.6,8)

func _hairpins() -> void:
	for i in 4:
		var start: int = [3640,3760,3890,4010][i]
		var stop: int = [3704,3830,3966,4090][i]
		var outside := 1 if i%2==0 else -1
		for d in range(start,stop,4):
			at(d,-outside*7.3,0,0,false)
			m.tile = M.STONE
			m.box(Vector3.ZERO,Vector3(2.44,6.2,3.54),STONE)
			m.box(Vector3.UP*3.13,Vector3(2.5,.28,3.64),CREAM)
			if d%12<4:
				at(d,outside*7.28,-outside*.94,0,false)
				m.box(Vector3.UP*.77,Vector3(.17,2.3,.24),SLATE)
				plaque(Vector3.UP*2.4,"<<<" if outside==1 else ">>>",3.42,1.87,RED)
		at(start-11,-outside*11,-.22)
		truck(m,Vector3.ZERO,0,HUES[i])
		at(stop+8,-outside*10,.17)
		truck(m,Vector3.ZERO,2,HUES[i+1])
	facing(3855,-1,5.4)
	stall(RED,"KUCKUCK 24")
	facing(3991,1,4.22)
	stall(GREEN,"SOUVENIRS")

func _banks() -> void:
	# Plant the wet bank contour, never the open water. The river follows
	# the same cells as the terrain under the railway bridge.
	for k in land.banks.size():
		if land.banks[k]==INF or land.distance[k]<4.2:
			continue
		var point: Vector3 = land._point(k)
		if point.y<5*Y or point.z> -375*Land.SCALE or land.banks[k]-land.terrain[k]>.8:
			continue
		var slope: float = land.terrain[k]-land.terrain[k+Land.W]
		if absf(slope)<.42 or absf(slope)>4:
			continue
		m.transform = Transform3D(Basis.from_scale(Vector3(1,Y,1)),point)
		if k%3==0:
			_stone(Vector3.ZERO,rng.randf_range(.8,2.1),rng.randf_range(1.62,3.8))
		for j in 9:
			var p := Vector3(rng.randf_range(-1,1),-.4,rng.randf_range(-1,1))
			var tip := p+Vector3(.32,rng.randf_range(2.94,4.14),.12)
			m.tri(p+Vector3(.24,0,.24),p-Vector3(.24,0,.24),tip,MOSS if j%2 else GRASS)
			if j%4==0:
				m.cylinder(tip,.14,.53,WOOD,5)

func _fireflies() -> void:
	m.tile = M.FIREFLY
	for d in [2218,2264,3005,3166,3332,3480,3554,4968,5494]:
		for i in 32:
			var s := 1 if i%2 else -1
			at(d+rng.randf_range(-18,18),s*rng.randf_range(8.5,17.4),rng.randf()*TAU,0,false)
			var p := Vector3.UP*rng.randf_range(1.4,4.12)
			var shade := Color(.81,1,rng.randf())
			var width := rng.randf_range(.081,.168)
			for axis: Vector3 in [Vector3.BACK,Vector3.UP]:
				m.quad(p+axis*width,p+Vector3.RIGHT*width,p-axis*width,p-Vector3.RIGHT*width,shade)
