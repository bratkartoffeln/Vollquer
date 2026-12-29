extends "village.gd"
## Individual farmsteads set back from the three crests. Fence rails use
## terrain heights at both posts, independently of the jump above them.
const STRAW := Color("dcc37c")
const CLOVER := Color("577345")
const DAIRY := Color("934a34")
const Cattle = preload("cattle.gd")

func build() -> void:
	# Shore, dairy and a fruit grower on the first ascent.
	_fence(2236,2252,-1)
	_sign(2250,-1,"MILCH AB HOF",CLOVER)
	_service_lane()
	_hay(2292,-1,2)
	_barn(2302,-1,DAIRY)
	_silo(2321,-1,14.4,GREEN)
	_house(2334,1,CREAM,GREEN)
	_cart(2319,1,true)
	_fence(2321,2364,-1)
	_fence(2338,2370,1)
	_patch(2338,-1)
	_hay(2354,1,2)
	_crest(2376)
	batch("Dairy")
	# The live herd and chickens use gaps in the fence.
	_fence(2386,2454,-1)
	_fence(2388,2476,1)
	_hay(2406,-1,4)
	_cart(2426,1,false)
	_coop()
	_cattle_sign(2389)
	_crossing()
	_fence(2470,2482,-1)
	_fence(2500,2544,1)
	_fence(2500,2520,-1)
	_trough(2508,1)
	_silo(2511,-1,17.4,BRICK)
	_barn(2530,-1,WOOD)
	_house(2540,1,Color("ebd1a2"),DAIRY)
	_manure(2550,-1)
	_fence(2556,2588,-1)
	_fence(2554,2586,1)
	_patch(2565,1)
	_crest(2592)
	batch("PoultryYard")
	# Long meadow along the tedder, then the split into the cattle shed.
	_fence(2602,2658,-1)
	_fence(2604,2676,1)
	_grazing()
	_hay(2625,1,4)
	_hay(2644,-1,3)
	_cart(2663,1,true)
	_house(2673,-1,WHITE,Color("4c6b79"))
	_apiary(2688,-1)
	_hay(2702,1,2)
	_fence(2700,2724,-1)
	_fence(2704,2752,1)
	batch("AppleGrower")
	_barn(2764,1,CLOVER)
	_fence(2776,2800,1)
	_manure(2784,1)
	_crest(2808)
	_hay(2832,1,4)
	_fence(2824,2900,-1)
	_fence(2840,2856,1)
	_fence(2876,2896,1)
	_silo(2880,-1,16,DAIRY)
	_house(2908,1,LIME,CLOVER)
	_barn(2918,-1,DAIRY)
	_cart(2926,1,false)
	_fence(2930,2950,1)
	batch("UpperFarm")
	for spot: Vector3 in [Vector3(2460,67,0.2),Vector3(2545,56,1.3),Vector3(2850,62,2.4)]:
		at(spot.x,spot.y,-.68)
		_windmill(spot.z)
	batch("WindFarm")

func _service_lane() -> void:
	# The slurry tanker pulls off onto a farm bridge. Continue the
	# access lane past both abutments so the parked vehicle is supported.
	m.transform = Transform3D.IDENTITY
	var up := Vector3.UP*Y
	for d in range(2220,2296,4):
		var a: Transform3D = course.frame(d)
		var b: Transform3D = course.frame(d+4)
		var near := a*Vector3(6.26,-.04,0)
		var end := b*Vector3(6.26,-.04,0)
		var p := a*Vector3(15.7,-.04,0)
		var q := b*Vector3(15.7,-.04,0)
		var span := d>=2248 and d<2288
		m.panel(near,p,q,end,OAK if span else STONE,M.BOARDS if span else M.GRAVEL,Vector2(2,1))
		m.panel(p,q,q-up*2.7,p-up*2.7,BEAM,M.BOARDS,Vector2(1,1))
		m.tile = M.BARK
		m.beam(p+up*1.12,q+up*1.12,.24,OAK)
		m.box(p+up*.51,Vector3(.32,1.88*Y,.32),WOOD)
		m.box(p+up*1.4,Vector3(.34,.21*Y,.34),WHITE)
		if d%12==0:
			m.tile = M.STONE
			m.cylinder(p-up*6,.72,12*Y,STONE,7)

# Two stock paths meet the gravel shoulders. Ease their outer ends down
# into the pasture so the herd has a continuous surface off the asphalt.
func _crossing() -> void:
	at(2490,0,0,0,false)
	var local := m.transform.affine_inverse()
	var grass := Color("7b974e")
	for s: int in SIDES:
		var prev := PackedVector3Array()
		for d in range(2480,2501,4):
			var road: Transform3D = course.frame(d)
			var edge := local*(road*Vector3((course.width(d)*.5+.93)*s,.01*Y,0))
			var width := 10.77+.67*sin(d*.72)
			var path := Vector3(width*s,Cattle.crossing_height(width*s,edge.z),edge.z)
			var verge := path+Vector3.RIGHT*(4.8+.65*cos(d*.67))*s
			verge.y = (land.ground(m.transform*verge)-m.transform.origin.y)/Y-.2
			var row := PackedVector3Array([edge,path,verge])
			if not prev.is_empty():
				m.panel(prev[0],edge,path,prev[1],Color("aa995f"),M.GRAVEL,Vector2(1.14,.77))
				m.ink[-2] = grass
				m.ink[-1] = grass
				m.panel(prev[1],path,verge,prev[2],grass,M.PASTURE,Vector2.ONE)
			if d in [2480,2500]:
				for j in 2:
					var a := row[j]
					var b := row[j+1]
					m.panel(a,b,b-Vector3.UP*2,a-Vector3.UP*2,grass,M.PASTURE,Vector2.ONE)
			prev = row

func _grazing() -> void:
	# Keep the calves inside the pasture so they read differently
	# from the herd which crosses the road by the poultry yard.
	for i in 5:
		var side := 1 if i>2 else -1
		var d := [2609,2616,2620,2643,2649][i] as int
		var calf := i in [1,4]
		at(d,side*(course.width(d)*.5+5+i%2),side*1.35+.47*cos(i*4.3))
		if calf:
			m.transform = m.transform.scaled_local(Vector3(.72,.74,.72))
		# Follow the hillside with the body and settle each hoof on the
		# actual triangle beneath it, including the calves' smaller stride.
		var up := m.transform.basis.y.length()
		var a := m.transform.origin
		var x := m.transform.basis.x*.65
		var roll := atan2(land.ground(a+x)-land.ground(a-x),1.3*up)
		m.transform = m.transform.rotated_local(Vector3.BACK,roll)
		var start := m.points.size()
		Cattle.graze(m,calf,-1.15 if i in [0,2,4] else -.25)
		var local := m.transform.affine_inverse()
		for j in range(start,m.points.size()):
			var q := m.points[j]
			var h := (local*q).y
			if h<.48:
				q.y = lerpf(land.ground(q)+h*up,q.y,smoothstep(.04,.48,h))
				m.points[j] = q

func _fence(start: int,end: int,side: int) -> void:
	var prior := Vector3.ZERO
	var n := ceili((end-start)*course.MAP_SCALE/3.6)
	for j in n+1:
		var d := lerpf(start,end,float(j)/n)
		at(d,side*(course.width(d)*.5+2))
		var post := m.transform.origin
		m.tile = M.BARK
		m.box(Vector3.UP*.71,Vector3(.28,2.16,.27),BEAM)
		m.box(Vector3.UP*1.77,Vector3(.32,.23,.32),CREAM)
		if j:
			var last := m.transform.affine_inverse()*prior
			for h: float in [.62,1.32]:
				m.beam(last+Vector3.UP*h,Vector3.UP*h,.22,OAK)
		prior = post

func _sign(d: int,side: int,text: String,tint: Color) -> void:
	at(d,side*(course.width(d)*.5+3.46),-.38*side)
	m.box(Vector3.UP*1.6,Vector3(.24,4.4,.24),BEAM)
	plaque(Vector3(0,3.54,.19),text,5.75,1.43,tint)

# Red-edged cattle warning sign at the approach to the pasture.
func _cattle_sign(d: int) -> void:
	at(d,course.width(d)*.5+2.9,-.15)
	m.tile = M.STEEL
	m.cylinder(Vector3.UP*1.52,.092,4.2,STEEL,6)
	var p := Vector3(0,3.54,.12)
	m.tile = M.PAINT
	for i in 2:
		var w := 1.53 if i==0 else 1.14
		var q := p+Vector3.BACK*(.044*i)
		m.tri(q+Vector3(-w,-.58*w,0),q+Vector3(w,-.58*w,0),q+Vector3.UP*1.15*w,RED if not i else WHITE)
	var cow := p+Vector3(0,.01,.09)
	m.box(cow,Vector3(.78,.34,.06),INK)
	m.beam(cow+Vector3(-.29,.17,0),cow+Vector3(-.59,-.06,0),.2,INK)
	m.beam(cow+Vector3(.37,.13,0),cow+Vector3(.54,-.27,0),.05,INK)
	for s: int in SIDES:
		m.box(cow+Vector3(s*.27,-.28,0),Vector3(.12,.38,.07),INK)

func _crest(d: int) -> void:
	# Red and white hazard boards mark the lip even at night.
	for s: int in SIDES:
		at(d,s*(course.width(d)*.5+.81),0,0,false)
		m.box(Vector3.UP*1.08,Vector3(.15,2.52,.16),STEEL)
		m.box(Vector3.UP*2.08,Vector3(.68,2.08,.14),WHITE)
		for k in 4:
			m.box(Vector3(0,1.35+.49*k,.09),Vector3(.72,.24,.05),RED,Basis(Vector3.BACK,s*.42))

func _house(d: int,side: int,wall: Color,shutters: Color) -> void:
	at(d,side*(course.width(d)*.5+9.7),-side*1.35)
	m.transform = m.transform.scaled_local(Vector3(.86,.95,.86))
	m.tile = M.PLASTER
	m.box(Vector3(0,2.96,0),Vector3(15,9.92,12),wall)
	m.tile = M.STONE
	m.box(Vector3.DOWN*2.85,Vector3(15.38,7.0,12.33),STONE)
	m.tile = M.BOARDS
	m.box(Vector3(0,6.12,0),Vector3(15.18,3.75,12.17),WOOD)
	m.box(Vector3(0,2,6.1),Vector3(2.42,4,.32),shutters)
	for s: int in SIDES:
		for i in 2:
			window(Vector3(s*(3+i*3.1),2.48,6.11),1.32,1.86,shutters,true)
			window(Vector3(s*(1.9+i*3.36),6.1,6.13),1.4,1.76,shutters)
		# Glazed side elevations and exposed rafter ends.
		for j in 3:
			var z := (j-1)*3.58
			var x := 7.61*s
			m.tile = M.WINDOW
			m.box(Vector3(x,2.4,z),Vector3(.13,1.84,1.59),Color("597980"))
			m.tile = M.PAINT
			m.box(Vector3(x,2.4,z),Vector3(.21,1.84,.12),WHITE)
			m.box(Vector3(x,2.4,z),Vector3(.2,.12,1.59),WHITE)
			m.box(Vector3(x,7.56,z),Vector3(1,.34,.33),BEAM)
	m.tile = M.BOARDS
	m.box(Vector3(0,4.31,6.72),Vector3(15.68,.37,1.91),BEAM)
	m.box(Vector3(0,5.49,7.56),Vector3(15.68,.21,.23),OAK)
	for i in 27:
		m.box(Vector3((i-13)*.58,4.91,7.56),Vector3(.28,1.17,.23),OAK)
	roof(15,12,8,4.2,BRICK,WOOD,1.9)
	m.tile = M.STONE
	m.box(Vector3(3.2,11.44,-1.62),Vector3(1.35,3.52,1.1),STONE)
	m.box(Vector3(3.2,13.2,-1.62),Vector3(1.57,.48,1.26),BRICK)
	for s: int in SIDES:
		flower_box(Vector3(s*4.86,5.5,7.77),3.7)
		m.tile = M.BARK
		m.beam(Vector3(s*6.87,3.13,6),Vector3(s*6.87,4.18,7.63),.23,BEAM)
	m.tile = M.BOARDS
	m.box(Vector3(0,2,6.32),Vector3(.11,4,.11),BEAM)
	for i in 3:
		m.box(Vector3(0,.47+i*.97,6.32),Vector3(2.27,.13,.1),BEAM)

func _barn(d: int,side: int,hue: Color) -> void:
	at(d,side*(course.width(d)*.5+10.83),-side*1.31)
	m.transform = m.transform.scaled_local(Vector3(.9,.95,.9))
	m.tile = M.BOARDS
	m.box(Vector3.UP*2.7,Vector3(15,9.4,13),hue)
	m.box(Vector3(0,2.45,6.59),Vector3(8.7,5.8,.22),BEAM)
	for s: int in SIDES:
		m.box(Vector3(s*2.06,2.4,6.75),Vector3(4,5.26,.24),hue.lightened(.13))
		for y: int in SIDES:
			m.beam(Vector3(s*.23,2.6+y*2.37,6.92),Vector3(s*3.94,2.6-y*2.37,6.92),.27,CREAM)
		for j in 4:
			var x := (7.5-j*5)*s
			m.box(Vector3(x,3.6,s*6.53),Vector3(.34,7.7,.34),CREAM)
			var p := Vector3(s*7.55,3.83,j*3.3-5)
			m.box(p,Vector3(.21,2.22,2.46),BEAM)
			m.box(p,Vector3(.25,1.94,2.12),GLASS)
			m.box(p,Vector3(.32,.13,2.14),WHITE)
		m.box(Vector3(0,7.13,6.61*s),Vector3(15.34,.4,.32),CREAM)
		m.box(Vector3(7.5*s,7.13,0),Vector3(.4,.4,13.34),CREAM)
	roof(15,13,7.4,5.2,SLATE,hue)
	m.tile = M.BARK
	m.box(Vector3(0,9.24,6.55),Vector3(3.8,2.94,.27),INK)
	m.tile = M.STRAW
	m.box(Vector3(.24,8.72,6.6),Vector3(2.56,1.68,1.39),STRAW)
	m.tile = M.PAINT
	m.box(Vector3(0,10.73,6.85),Vector3(4.14,.24,.72),BEAM)
	for s: int in SIDES:
		m.box(Vector3(s*2.35,9.23,6.59),Vector3(1.01,2.81,.24),BEAM)

func _silo(d: int,side: int,h: float,colour: Color) -> void:
	facing(d,side,8.3)
	m.tile = M.STEEL
	m.cylinder(Vector3.UP*(h*.5-1),3.46,h+2,Color("bac7b8"),12)
	m.tile = M.PAINT
	for i in 4:
		m.cylinder(Vector3.UP*(h*i/3),3.58,.29,colour,12)
	m.cylinder(Vector3.UP*(h+1.6),3.83,3.2,colour,12,.54)
	for s: int in SIDES:
		m.cylinder(Vector3(s*.55,h*.5,3.62),.095,h,IRON,5)
	for i in ceili(h/.64):
		m.box(Vector3(0,i*.64,3.62),Vector3(1.15,.12,.12),IRON)

func _hay(d: int,side: int,count: int) -> void:
	facing(d,side,5.3)
	m.tile = M.STRAW
	for j in count:
		var p := Vector3((j-(count-1)*.5)*2.87,1.13,0)
		m.cylinder(p,1.42,2.91,STRAW,11,-1,FACE)
		for k: int in SIDES:
			m.cylinder(p+Vector3.BACK*k*.78,1.44,.14,WOOD,11,-1,FACE)
	m.tile = M.PAINT

func _cart(d: int,side: int,apples: bool) -> void:
	facing(d,side,4.72)
	var first := m.points.size()
	m.tile = M.BOARDS
	m.box(Vector3.UP*1.26,Vector3(4.5,.38,2.83),WOOD)
	m.tile = M.PAINT
	for s: int in SIDES:
		for edge: int in SIDES:
			m.cylinder(Vector3(1.64*s,.62,edge*1.3),.79,.38,INK,9,-1,FACE)
			m.cylinder(Vector3(1.64*s,.62,edge*1.3),.52,.46,RED,9,-1,FACE)
		m.box(Vector3(0,1.59,s*1.36),Vector3(4.43,.57,.15),GREEN)
	# Produce sits in low slatted crates. Leave the drawbar uncovered.
	for i in 6:
		var p := Vector3((i%3-1)*1.44,1.71,(i/3-.5)*1.23)
		m.tile = M.BOARDS
		m.box(p,Vector3(1.36,.49,1.14),OAK)
		for s: int in SIDES:
			m.box(p+Vector3(s*.59,.06,0),Vector3(.13,.62,1.2),WOOD)
		m.tile = M.PAINT
		for k in 6:
			var fruit := p+Vector3((k%3-1)*.34,.31+.06*(k%2),(k/3-.5)*.44)
			m.cylinder(fruit,.17,.27,(DAIRY if k%4 else CLOVER) if apples else ORANGE,6,.21)
	m.beam(Vector3(1.37,1,0),Vector3(4.5,.03,0),.21,WOOD)
	vehicle(first)

func _coop() -> void:
	facing(2461,-1,6.7)
	m.tile = M.BOARDS
	m.box(Vector3.UP*1.49,Vector3(7,3.78,4.2),OAK)
	m.box(Vector3(0,.84,2.21),Vector3(1.24,1.66,.25),BEAM)
	m.box(Vector3(0,.47,3.65),Vector3(1.26,.17,3.2),WOOD,Basis(Vector3.RIGHT,.32))
	roof(7,4.2,3.38,1.7,DAIRY,OAK)
	for s: int in SIDES:
		window(Vector3(2*s,1.99,2.15),.9,1.07,CLOVER)
	for i in 8:
		m.box(Vector3(0,.96-i*.133,2.37+i*.4),Vector3(1.15,.09,.13),BEAM)

func _trough(d: int,side: int) -> void:
	facing(d,side,5.2)
	m.tile = M.BOARDS
	m.box(Vector3.UP*.48,Vector3(7.3,1.45,1.97),OAK)
	m.tile = M.WATER
	m.box(Vector3.UP*1.2,Vector3(6.88,.07,1.51),SKY)
	m.tile = M.PAINT
	m.bar(Vector3(3,0,-1.44),Vector3(3,2.39,-1.44),.17,IRON)
	m.bar(Vector3(3,2.39,-1.44),Vector3(3,2.39,.14),.17,IRON)
	m.bar(Vector3(3,2.39,.14),Vector3(3,1.18,.14),.074,SKY)

func _manure(d: int,side: int) -> void:
	facing(d,side,5.9)
	m.tile = M.BOARDS
	for s: int in SIDES:
		m.box(Vector3(s*3.52,.75,0),Vector3(.47,2.62,5.23),WOOD)
	m.tile = M.STRAW
	m.cylinder(Vector3.UP*.52,3.77,1.99,Color("89502b"),9,2.61)
	m.cylinder(Vector3.UP*1.88,2.87,1.43,Color("734327"),7,.63)
	m.tile = M.PAINT
	m.beam(Vector3(1,1,1),Vector3(2.67,4.2,1.21),.14,OAK)
	for i in 4:
		m.beam(Vector3(2.67,4.2,1.21),Vector3(2.8+.21*i,5.1-.08*i,1.28),.075,IRON)

func _patch(d: int,side: int) -> void:
	for j in 28:
		facing(d+j%7*2,side,4.3+j/7*1.87)
		var high := rng.randf_range(1.4,2.3)
		var p := Vector3.UP*high
		m.beam(Vector3.DOWN*.23,p,.11,CLOVER)
		for s: int in SIDES:
			m.tri(p*.21,p*.7,Vector3(.66*s,high*.71,0),GREEN)
		m.cylinder(p,.52,.21,GOLD,8,-1,FACE)
		m.cylinder(p+Vector3.BACK*.14,.33,.15,BEAM,7,-1,FACE)

func _apiary(d: int,side: int) -> void:
	facing(d,side,5.47)
	m.tile = M.BOARDS
	m.box(Vector3.UP*.43,Vector3(5.8,.22,1.68),BEAM)
	for s: int in SIDES:
		m.box(Vector3(s*2.11,.03,0),Vector3(.26,.78,1.54),BEAM)
	for i in 4:
		var p := Vector3((i-1.5)*1.42,.51,0)
		m.tile = M.BOARDS
		for k in 3:
			var hue: Color = [CLOVER,Color("537283"),DAIRY,OAK][(i+k)%4]
			m.box(p+Vector3.UP*(.24+k*.49),Vector3(1.16,.46,1.21),hue)
		m.box(p+Vector3(0,.11,.63),Vector3(.76,.11,.08),INK)
		m.box(p+Vector3(0,.03,.69),Vector3(.84,.09,.48),OAK)
		m.tile = M.STEEL
		m.box(p+Vector3.UP*1.55,Vector3(1.34,.16,1.42),STEEL)

func _windmill(phase: float) -> void:
	m.cylinder(Vector3.UP*17,2.1,41,CREAM,9,.76)
	m.box(Vector3(0,37.5,0),Vector3(2.47,2.73,5.8),STEEL)
	var hub := Vector3(0,37.57,3.12)
	for blade in 3:
		var rot := Basis(Vector3.BACK,phase+blade*TAU/3)
		m.tri(hub-rot.x*.86,hub+rot.y*17,hub+rot.x*1.51+rot.y*5,CREAM)
		m.tri(hub+rot.y*14.1,hub+rot.y*17,hub+rot.y*14.1+rot.x*.41,RED)
	m.cylinder(hub,1.28,2.6,RED,8,.35,FACE)
