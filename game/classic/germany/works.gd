extends "village.gd"
## On its way to the motor works, the railway crosses the gorge beneath
## the jump and follows the road past the sawmill.
const ZINC := Color("637883")
const RUST := Color("914f40")
const ENAMEL := Color("dad9c4")
const NEON := Color("c2faff")
const OCHRE := Color("d79834")

var signal_lenses := PackedVector3Array()

func build() -> void:
	_viaduct()
	batch("UnfinishedBridge")
	_railway()
	batch("FreightYard")
	_sawmill()
	batch("Watermill")
	_slipway()
	batch("TimberSlide")
	_wood_yard()
	batch("TimberYard")
	_wood_bridge()
	batch("TimberBridge")
	_motor_works()
	batch("Gatehouse")
	_assembly()
	batch("AssemblyYard")
	_dispatch()
	batch("Dispatch")
	root.set_meta("signal_lenses",signal_lenses)

func _viaduct() -> void:
	for s: int in SIDES:
		# Alternating red and white barriers mark both ends of the deck.
		for d in [4901,4914,4926,4937,4972,4985,4998,5011]:
			var edge: float = course.width(d)*.5
			at(d,s*(edge+.52),0,0,false)
			m.box(Vector3(0,1.1,-.17),Vector3(.32,2.4,.28),IRON)
			if m.classic:
				# Bolt the narrow marker to the bridge kerb.
				sign_rect(Vector3(-.25*s,.07,-.17),Vector3(.62,.27,.12),IRON)
			for j in 6:
				sign_rect(Vector3.UP*(.33+j*.40),Vector3(.93,.405,.24),RED if j%2 else WHITE,Basis(Vector3.BACK,s*.08))
			m.cylinder(Vector3.UP*2.7,.32,.53,M.glow(ORANGE),8,.23)
		for d in [4936,4984,5000]:
			var x: float = course.width(d)*.5-2.0
			at(d,s*x,0,0,false)
			m.tile = M.STONE
			m.cylinder(Vector3.DOWN*10,1.42,16.9,STONE,8,1.1)
			m.box(Vector3.DOWN*2.14,Vector3(5,1.37,3.8),STONE)
			m.tile = M.STEEL
			if d==4936:
				for i in 3:
					m.bar(Vector3((i-1)*1.1,-.77,0),Vector3((i-1)*1.1,-.56,-5.51),.12,RUST)
		for i in 3:
			_arrow(4920+i*7,s*3.1)
	at(4898,12.9,-.21)
	roadworks()
	# A lattice crane holds the missing bridge girder over the bank.
	at(4916,-18,0,0,false)
	var height: float = maxf(13,(m.transform.origin.y-land.ground(m.transform.origin))/Y+2)
	m.tile = M.STONE
	m.box(Vector3.DOWN*(height*.5-.3),Vector3(6,height,6),Color("898681"))
	m.tile = M.STEEL
	m.box(Vector3.UP*.43,Vector3(6.34,.33,6.34),ZINC)
	for s: int in SIDES:
		for z: int in SIDES:
			m.box(Vector3(s*1.16,9,z*1.16),Vector3(.32,18,.32),ORANGE)
			for i in 5:
				m.beam(Vector3(s*1.16,i*3.6,z*1.16),Vector3(-s*1.16,(i+1)*3.6,z*1.16),.21,GOLD)
			m.box(Vector3(s*1.13,18+z,-5),Vector3(.28,.29,28),ORANGE)
		for i in 14:
			m.beam(Vector3(s*1.14,18+(-1 if i%2 else 1),9-i*2),Vector3(s*1.14,18+(1 if i%2 else -1),7-i*2),.2,GOLD)
		m.bar(Vector3(s*.43,18,-16),Vector3(s*.43,9,-16),.08,IRON)
		m.bar(Vector3(0,9,-16),Vector3(0,6,-16+s*4),.09,IRON)
	glass(m,Vector3(2.6,16,-2),Vector3(2.8,2.1,3.1))
	m.box(Vector3(0,17,7),Vector3(3.1,3.6,4.5),ZINC)
	m.box(Vector3(0,5.4,-16),Vector3(.44,1.4,13),RUST)
	for s: int in SIDES:
		m.box(Vector3(0,5.4+s*.77,-16),Vector3(1.7,.18,13.2),RUST)
	for d in [5058,5084,5110,5136]:
		at(d,-course.width(d)*.5-1.6,.24)
		m.box(Vector3.UP*2.1,Vector3(.21,5,.24),IRON)
		m.box(Vector3.UP*3.4,Vector3(3.4,2.5,.18),RED)
		for s: int in SIDES:
			m.beam(Vector3(-.84,3.4+s,.16),Vector3(.62,3.4,.16),.55,WHITE)

# Paint the arrow along the slope rather than placing a horizontal sign
# through the steep ramp. The centres of both lanes stay unobstructed.
func _arrow(d: float,x: float,branch := 0) -> void:
	m.transform = Transform3D.IDENTITY
	m.tile = M.PAINT
	var a: Transform3D = course.frame(d-.98,branch)
	var b: Transform3D = course.frame(d-.23,branch)
	var c: Transform3D = course.frame(d+.42,branch)
	var e: Transform3D = course.frame(d+1.17,branch)
	for s: int in SIDES:
		m.quad(a*Vector3(x+1.62*s,.055,0),b*Vector3(x+1.62*s,.055,0),
			e*Vector3(x,.055,0),c*Vector3(x,.055,0),GOLD)

const Rail = preload("railway.gd")
const SQUEEZE := Transform3D(Vector3.RIGHT,Vector3(0,Y,0),Vector3.BACK,Vector3.ZERO)

func _railway() -> void:
	var line := Rail.route(course)
	var steps := ceili(line.get_baked_length()/1.32)
	var previous := Rail.pose(line,0)
	for i in range(1,steps+1):
		var d := line.get_baked_length()*i/steps
		var point := Rail.pose(line,d)
		var trestle := d>34 and d<135 or d>184 and d<246 or d>451 and d<502
		_track(previous,point,trestle,i,Rail.OFFSET)
		previous = point
		if i%64==0:
			batch("Tracks%d"%i)
	batch("TracksEnd")
	for side: int in SIDES:
		_catenary(line,side)
	_portal(Rail.pose(line,Rail.PORTAL),false)
	_portal(Rail.pose(line,line.get_baked_length()-36),true)
	for d in [29,146,253,455,522,691]:
		var pose := Rail.pose(line,d)
		for side: int in SIDES:
			m.transform = SQUEEZE*Transform3D(Basis(-pose.basis.z*side,pose.basis.y,pose.basis.x*side),pose.origin)
			m.tile = M.STEEL
			m.box(Vector3(Rail.OFFSET+4.27,1.8,0),Vector3(.34,6,.31),IRON)
			m.box(Vector3(Rail.OFFSET+4.27,5,0),Vector3(1.28,2.7,.51),INK)
			for j in 2:
				m.cylinder(Vector3(Rail.OFFSET+4.27,5.46-.97*j,.32),.39,.24,M.glow(GREEN) if j else RUST,8,-1,FACE)
	# Park the freight cars on a separate siding, clear of the main line.
	var last := Transform3D(Basis(Vector3.UP,-PI/2),Vector3(-13,9,-188))
	for i in range(1,66):
		var next := last.translated_local(Vector3.RIGHT*1.42)
		_track(last,next,false,i)
		last = next
	for i in 5:
		m.transform = SQUEEZE*Transform3D(Basis.IDENTITY,Vector3(-13,9,-178+17*i))
		var first := m.points.size()
		m.tile = M.STEEL
		m.box(Vector3.UP*1.67,Vector3(3.35,.55,15.77),IRON)
		for end: int in SIDES:
			for side: int in SIDES:
				for axle: int in SIDES:
					m.cylinder(Vector3(side*Rail.GAUGE,.5,end*5+.82*axle),.5,.29,IRON,9,-1,AXLE)
				m.box(Vector3(side*.73,1.05,end*5),Vector3(.32,.68,2.77),SLATE)
				m.box(Vector3(side*1.53,2.54,end*5),Vector3(.24,2.7,.23),IRON)
		if i%3==0:
			m.cylinder(Vector3.UP*3.39,1.47,14,ENAMEL,12,-1,FACE)
			m.cylinder(Vector3.UP*4.96,.5,.31,RUST,8)
			for s: int in SIDES:
				m.box(Vector3(.57*s,5.25,0),Vector3(.043,.061,4.08),ZINC)
				for k in [-1,0,1]:
					m.box(Vector3(.57*s,4.88,1.96*k),Vector3(.05,.8,.059),ZINC)
				m.cylinder(Vector3(0,3.39,4.97*s),1.497,.107,SLATE,16,-1,FACE)
				m.box(Vector3(1.485*s,3.27,-1.23),Vector3(.079,.456,.704),ORANGE)
		else:
			m.transform = m.transform.scaled_local(Vector3(.67,.78,1))
			_container(Vector3.UP*2.5,RUST if i%2 else GREEN)
			m.transform = m.transform.scaled_local(Vector3(1/.67,1/.78,1))
		vehicle(first)

# The train's reference height is the top of the rail. Use continuous
# strips so the steel and ballast meet even on the tight valley bend.
func _track(a: Transform3D,b: Transform3D,bridge: bool,i: int,offset := 0.0) -> void:
	m.transform = SQUEEZE
	var depth := .42
	var qa := a.origin-a.basis.y*depth
	var qb := b.origin-b.basis.y*depth
	var width := offset+2.7
	m.tile = M.GRAVEL
	m.quad(qa-a.basis.z*width,qa+a.basis.z*width,qb+b.basis.z*width,qb-b.basis.z*width,Color("7e7973"))
	for lane in (2 if offset>0 else 1):
		var z := offset*(2*lane-1)
		m.tile = M.BARK
		m.quad(b*Vector3(-.16,-.21,z-1.47),b*Vector3(.16,-.21,z-1.47),
				b*Vector3(.16,-.21,z+1.47),b*Vector3(-.16,-.21,z+1.47),BEAM)
		m.tile = M.STEEL
		for side: int in SIDES:
			var r := a.basis.z*side
			var s := b.basis.z*side
			var p := a.origin+a.basis.z*z+r*Rail.GAUGE
			var q := b.origin+b.basis.z*z+s*Rail.GAUGE
			m.quad(p-r*.062,p+r*.062,q+s*.062,q-s*.062,ENAMEL)
			m.quad(p,p-a.basis.y*depth,q-b.basis.y*depth,q,IRON)
	for side: int in SIDES:
		var r := a.basis.z*side
		var s := b.basis.z*side
		var u := qa+r*(offset+2.63)
		var v := qb+s*(offset+2.63)
		if bridge:
			m.quad(u,v,v-Vector3.UP*.47,u-Vector3.UP*.47,ZINC)
			m.quad(u-Vector3.UP*2.36,v-Vector3.UP*2.36,v-Vector3.UP*2.74,u-Vector3.UP*2.74,IRON)
			m.beam(u,v-Vector3.UP*2.54,.18,ZINC)
			m.beam(v,u-Vector3.UP*2.54,.18,ZINC)
		else:
			m.tile = M.STONE
			var h := minf(qa.y-1,land.ground(qa+r*(offset+3.2))/Y-1)
			var k := minf(qb.y-1,land.ground(qb+s*(offset+3.2))/Y-1)
			m.quad(u,v,Vector3(qb.x,k,qb.z)+s*(offset+3.2),Vector3(qa.x,h,qa.z)+r*(offset+3.2),STONE)
	if bridge and i%10==0:
		m.transform = SQUEEZE*Transform3D(Basis.looking_at(b.basis.z.slide(Vector3.UP)),b.origin)
		m.tile = M.STONE
		m.box(Vector3.DOWN*2.93,Vector3(2.11,.81,6.1+2*offset),STONE)
		var h := maxf(1,b.origin.y-land.ground(b.origin)/Y)
		m.box(Vector3.DOWN*(2.9+h*.5),Vector3(1.67,h,4.4+2*offset),ZINC)

# The contact wire follows the curve in short chords. The supports are
# vertical even on the sloping viaduct, and stay on the outer side of the
# line while train and road run next to each other.
func _catenary(line: Curve3D,side: int) -> void:
	var spans := ceili((line.get_baked_length()-36-Rail.PORTAL)/25)
	var step := (line.get_baked_length()-36-Rail.PORTAL)/spans
	for i in spans+1:
		var frame := Rail.pose(line,Rail.PORTAL+step*i)
		frame.origin += frame.basis.z*(side*Rail.OFFSET)
		var up := Vector3.UP*Rail.WIRE
		var point := frame.origin+up
		var cross := -frame.basis.z*side
		m.transform = SQUEEZE
		m.tile = M.STEEL
		if i:
			var start := point
			var upper := start+Vector3.UP*1.03
			for j in range(1,7):
				var t := j/6.0
				var next_frame := Rail.pose(line,Rail.PORTAL+step*(i-t))
				var next := next_frame.origin+next_frame.basis.z*(side*Rail.OFFSET)+up
				var suspension := next+Vector3.UP*(1.03-.69*4*t*(1-t))
				m.beam(start,next,.058,IRON)
				m.beam(upper,suspension,.043,ZINC)
				if j%2==1:
					m.beam(next,suspension,.035,ZINC)
				start = next
				upper = suspension
		if i and i<spans:
			var base := frame.origin-cross*3.35
			var pole := base+Vector3.UP*7.9
			m.beam(base-Vector3.UP*1.26,pole,.2,ZINC)
			m.beam(base-Vector3.UP*.83,frame.origin-cross*2.15-Vector3.UP*.83,.45,ZINC)
			m.beam(pole-Vector3.UP*.64,point+Vector3.UP*1.03,.12,ZINC)
			m.beam(pole-Vector3.UP*1.78,point+Vector3.UP*.94,.11,ZINC)
			m.beam(point-cross*1.54+Vector3.UP*.06,point,.08,IRON)
			m.cylinder(base-Vector3.UP*1.42,.39,1.67,STONE,6)
		if i%6==0:
			batch("Catenary%d_%d"%[side,i])
	batch("CatenaryEnd%d"%side)

func _portal(pose: Transform3D,depot: bool) -> void:
	var face := pose.basis.x*(-1 if depot else 1)
	var cross := face.cross(Vector3.UP).normalized()
	m.transform = SQUEEZE*Transform3D(Basis(-cross,cross.cross(face),face),pose.origin)
	arch(8.4+2*Rail.OFFSET,8.8,4.1,BRICK if depot else STONE)
	m.box(Vector3(0,3,-4.8),Vector3(9.2+2*Rail.OFFSET,12,.32),INK)
	if depot:
		m.tile = M.STONE
		for s: int in SIDES:
			m.box(Vector3(s*(5.7+Rail.OFFSET),4.1,-21),Vector3(2.9,14,38),BRICK)
			for i in 7:
				m.box(Vector3(s*(7.19+Rail.OFFSET),7.63,-3-i*5.5),Vector3(.23,3.8,4.6),GLASS)
		m.box(Vector3(0,4.1,-40),Vector3(14+2*Rail.OFFSET,14,1),BRICK)
		m.tile = M.ROOF
		m.box(Vector3(0,11.31,-20),Vector3(15+2*Rail.OFFSET,.87,41),SLATE)
		enamel(Vector3(0,10.43,2.08),"HALLE 1",.64,NAVY)
	else:
		m.tile = M.ROCK
		for i in 7:
			m.cylinder(Vector3((i-3)*6,2,-14),8.6,28-absf(i-3)*2.1,STONE,8,4.1)
		for s: int in SIDES:
			m.cylinder(Vector3(s*(11+Rail.OFFSET),2,-4),6.2,19,STONE,9,4)

func _beacon(side: int) -> void:
	m.tile = M.STEEL
	m.box(Vector3.UP*3.82,Vector3(.21,9,.21),ZINC)
	m.box(Vector3.UP*7.7,Vector3(2.8,1.5,.7),INK)
	m.box(Vector3(0,7.7,.46),Vector3(2.42,1.08,.24),M.glow(ORANGE),Basis(Vector3.RIGHT,.32))
	for i in 3:
		m.box(Vector3((i-1)*.7,7.62,.63),Vector3(.36,.86,.27),M.glow(BULB),Basis(Vector3.RIGHT,.32))
	m.beam(Vector3.UP*5,Vector3(side*1.18,7.43,0),.14,IRON)

func _logs(count: int, length := 11.0) -> void:
	for layer in count:
		for j in count-layer:
			var p := Vector3((j-(count-layer-1)*.5)*1.36,.68+layer*1.18,rng.randf_range(-.39,.39))
			m.tile = M.BARK
			m.cylinder(p,.68,length,WOOD if j%2 else BEAM,8,-1,FACE)
			m.tile = M.BOARDS
			m.cylinder(p,.58,length+.06,Color("f1b56c"),8,-1,FACE)
			m.cylinder(p,.29,length+.11,OAK,8,-1,FACE)
	for s: int in SIDES:
		m.box(Vector3(s*(count*.68+.13),1.1,0),Vector3(.27,3,1.2),IRON)

func _boards() -> void:
	m.tile = M.BOARDS
	for row in 7:
		var y := .24+row*.43
		m.box(Vector3(0,y,0),Vector3(3.4,.38,8+rng.randf_range(-.44,0)),OAK if row%3 else LIME)
	for s: int in SIDES:
		m.box(Vector3(0,1.52,s*2.64),Vector3(3.55,3.14,.2),IRON)

func _shed(width: float,depth: float,h: float,tint: Color) -> void:
	var z := depth*.5
	m.tile = M.BOARDS
	m.box(Vector3.UP*(h*.5-2),Vector3(width,h+4,depth),tint)
	m.tile = M.STONE
	m.box(Vector3.DOWN*.86,Vector3(width+.3,3.32,depth+.3),STONE)
	roof(width,depth,h,h*.38,Color("6d3432"),tint)
	m.tile = M.BARK
	for s: int in SIDES:
		for i in 5:
			var p := Vector3(s*width*.5,h*.5,(i*.25-.5)*depth)
			m.box(p,Vector3(.22,h+.12,.24),BEAM)
			if i:
				m.beam(p-Vector3.UP*h*.48,p+Vector3.UP*h*.39-Vector3.BACK*depth*.25,.26,BEAM)
		m.box(Vector3(width*.37*s,h*.5,z+.16),Vector3(.2,h,.16),BEAM)
		m.box(Vector3(width*.23*s,h*.31,z+.1),Vector3(width*.45,h*.6,.37),BEAM)
		m.box(Vector3(width*.23*s,h*.31,z+.35),Vector3(width*.42,h*.58,.22),tint.darkened(.25))
		m.beam(Vector3(0,.53,z+.5),Vector3(width*.41*s,h*.58,z+.5),.19,BEAM)
	m.tile = M.WINDOW
	m.box(Vector3(0,h*.79,z+.06),Vector3(width*.86,h*.205,.28),GLASS)
	m.tile = M.PAINT
	for i in 9:
		m.box(Vector3((i-4)*width*.107,h*.79,z+.24),Vector3(.1,h*.22,.09),WHITE)

func _sawmill() -> void:
	# Leave the mouth of the chute open between the mill and the yard.
	at(5155,10.4,.16)
	_slab(6.32,12.1)
	_logs(4)
	at(5168,8.5)
	_beacon(1)
	at(5183,10,-.18)
	_boards()
	at(5200,-34,PI/2,0,false)
	m.transform.origin.y = 25.9*Y
	_shed(32,18,11,OAK)
	m.tile = M.STONE
	m.box(Vector3.DOWN*5.31,Vector3(32.4,11.8,18.3),STONE)
	m.tile = M.BARK
	# Timber flume and the bearing on the wall behind the wheel.
	m.bar(Vector3(0,-4.6,8),Vector3(0,-4.6,12.2),.86,BEAM)
	for s: int in SIDES:
		m.box(Vector3(-10,1.67,13+s*1.19),Vector3(17.5,1.31,.23),BEAM)
		m.beam(Vector3(-16,-9,13+s),Vector3(-16,1.63,13+s),.48,BEAM)
	m.tile = M.WATER
	m.box(Vector3(-10,1.56,13),Vector3(17.4,.29,2.38),SKY)
	enamel(Vector3(0,11.86,9.03),"SÄGEWERK HARZ",.93,Color("3c4b40"))
	for s: int in SIDES:
		m.beam(Vector3(s*15,11.4,9.23),Vector3(0,15.2,9.23),.46,BEAM)
	m.tile = M.BARK
	at(5247,-9.1)
	_beacon(-1)
	# Powered roller table, toothed saw blade, drive belt and safety hood.
	at(5224,-11,0,0,false)
	m.tile = M.STEEL
	for s: int in SIDES:
		m.box(Vector3(s*1.9,1,0),Vector3(.32,1.2,17),ZINC)
		for j in 4:
			var p := Vector3(s*1.81,1,-7.5+5*j)
			var q := m.transform*p
			var height := maxf(2,(q.y-land.ground(q))/Y+1)
			m.box(p-Vector3.UP*height*.5,Vector3(.49,height,.57),IRON)
			if j:
				m.beam(p-Vector3.UP*4,p-Vector3.BACK*5,.25,ZINC)
	for i in 16:
		m.cylinder(Vector3(0,1.58,i-7.5),.36,3.8,STEEL,8,-1,AXLE)
	m.tile = M.BARK
	m.cylinder(Vector3(0,2.56,3.4),.73,9.8,WOOD,10,-1,FACE)
	m.tile = M.STEEL
	m.cylinder(Vector3(0,3.46,-1.7),2.33,.16,STEEL,18,-1,AXLE)
	for i in 20:
		var r := Basis(Vector3.RIGHT,TAU*i/20)
		m.box(Vector3(0,3.46,-1.7)+r.y*2.39,Vector3(.22,.41,.42),WHITE,r*Basis(Vector3.RIGHT,.63))
	m.bar(Vector3(-2,3.46,-1.7),Vector3(.41,3.46,-1.7),.67,IRON)
	m.box(Vector3(-2,2.49,-1.7),Vector3(1.48,2.91,2.1),ORANGE)
	m.box(Vector3(0,5.51,-1.7),Vector3(1.08,1.42,4.35),ORANGE)
	for i in 2:
		m.box(Vector3(-.57+i*1.2,2.3,-5.19),Vector3(.86,.64,4.7),OAK)

func _slipway() -> void:
	# Short retaining walls follow the turn through the open log chute.
	for s: int in SIDES:
		for d in [55,79]:
			if s<0 and d==79:
				continue
			at(d,s*10,s*.04,5)
			_slab(6.32,12.1)
			_logs(4)
	for d in range(24,104,4):
		var a: Transform3D = course.frame(d,5)
		var b: Transform3D = course.frame(d+4,5)
		m.transform = Transform3D.IDENTITY
		m.tile = M.BOARDS
		for s: int in SIDES:
			var p := a*Vector3(4.09*s,.08,0)
			var q := b*Vector3(4.09*s,.08,0)
			m.quad(p,q,q+Vector3.UP*.81+b.basis.x*s*.64,p+Vector3.UP*.81+a.basis.x*s*.64,OAK)
			if not d%8:
				m.box(p+a.basis.x*.49*s,Vector3(.32,1.32,.46),BEAM,a.basis)
		if d in [32,68,92]:
			_arrow(d,0,5)

func _wood_yard() -> void:
	for s: int in SIDES:
		# Each side of the gantry has a single foundation that reaches
		# down to the bank beneath both the crane and its timber pile.
		at(5270,s*11.7,0,0,false)
		_slab(10.24,13.8)
		at(5270,s*13.4,0,0,false)
		_logs(4,13)
	at(5253,9.1,0,0,false)
	_slab(4,8.35)
	_boards()
	for d in [5329,5374,5398,5460]:
		var side := 1 if d==5374 else -1
		facing(d,side,13)
		_shed(17,14,9,WOOD if d%2 else OAK)
		if d==5329:
			enamel(Vector3(0,9.64,7.03),"HOLZLAGER",.65,WHITE,IRON)
	at(5351,-9.7)
	_beacon(-1)
	at(5438,10.1)
	_boards()
	pull_off(5453,11)
	park(Vector3.ZERO,1,ORANGE)
	for i in 16:
		at(rng.randf_range(5312,5328),rng.randf_range(-5.71,5.71),rng.randf_range(-PI,PI),0,false)
		m.box(Vector3.UP*.067,Vector3(.22,.065,.37),LIME if i%2 else WOOD)

func _wood_bridge() -> void:
	for s: int in SIDES:
		at(5510,0,0,0,false)
		m.tile = M.BOARDS
		for i in 7:
			var p := Vector3(6.56*s,0,18-6*i)
			m.box(p+Vector3.DOWN*2.8,Vector3(.77,11,.88),BEAM)
			m.box(p+Vector3.UP*2.86,Vector3(1.15,.42,1.21),OAK)
			if i:
				for z: int in SIDES:
					m.beam(p+Vector3.UP*(1.15+.93*z),p+Vector3(0,1.15-.93*z,6),.33,WOOD)
			if i%2==0:
				m.cylinder(p+Vector3.UP*3.47,.38,.76,M.glow(BULB),7,.26)
		m.box(Vector3(6.56*s,2.44,0),Vector3(.66,.34,38),OAK)
		m.box(Vector3(6.56*s,-.6,0),Vector3(.71,.95,38),BEAM)
		# Little raft moored against the foot of the bridge.
		for i in 6:
			var p := Vector3(12*s,-3.07,i*.93-2.36)
			m.bar(p,p+Vector3.RIGHT*s*6,.43,WOOD)
		for x in [13,17]:
			m.box(Vector3(x*s,-2.62,0),Vector3(.35,.25,5.84),OAK)
		at(5483,8.8*s)
		_beacon(s)

func _container(p: Vector3,tone: Color) -> void:
	m.tile = M.STEEL
	m.box(p+Vector3.UP*1.92,Vector3(4.4,3.84,14.18),tone)
	for s: int in SIDES:
		for i in 13:
			m.box(p+Vector3(s*2.25,1.94,i-6),Vector3(.18,3.66,.25),tone.lightened(.11))
		m.box(p+Vector3(s*1.48,1.94,7.19),Vector3(.15,3.56,.12),STEEL)

func _chimney(h: float) -> void:
	m.tile = M.STONE
	m.cylinder(Vector3.UP*(h*.5-1.6),3.7,h+3.2,RUST,12,2.4)
	m.tile = M.STEEL
	for j in 3:
		m.cylinder(Vector3.UP*(h-2.0-j*4),2.52+j*.17,1.81,WHITE,12)
	m.cylinder(Vector3.UP*h,2.89,1.48,IRON,12)
	m.cylinder(Vector3.UP*(h+.81),2.25,.32,INK,12)
	for s: int in SIDES:
		m.cylinder(Vector3(2.56*s,h+.84,0),.28,.6,M.glow(RED),7)

# Narrow glazing bars and a recessed strip of glass in each sectional door.
func _service_bay(x: float, alternate: bool) -> void:
	m.tile = M.STEEL
	m.box(Vector3(x,2.38,9.06),Vector3(5.96,4.92,.17),IRON)
	var finish := Color("778b96") if alternate else Color("657886")
	for j in 8:
		var y := .31+j*.58
		if j==3:
			m.tile = M.GLASS
			m.box(Vector3(x,y,9.17),Vector3(5.56,.46,.07),Color("354957"))
			m.tile = M.STEEL
			for i in 5:
				m.box(Vector3(x+(i-2)*.94,y,9.22),Vector3(.095,.58,.065),finish)
		else:
			m.box(Vector3(x,y,9.19),Vector3(5.62,.542,.15),finish)
	m.box(Vector3(x,5.04,9.58),Vector3(6.31,.105,1.36),ZINC)
	m.box(Vector3(x,4.93,9.76),Vector3(2.84,.12,.14),M.glow(NEON))
	for side: int in SIDES:
		var post := x+side*2.9
		m.box(Vector3(post,2.4,9.22),Vector3(.16,4.88,.21),ENAMEL)
		m.beam(Vector3(post,4.48,9.29),Vector3(post,4.99,10.06),.078,IRON)
		m.cylinder(Vector3(post+side*.24,.44,9.58),.089,1.02,OCHRE,8)
		m.cylinder(Vector3(post+side*.24,.72,9.58),.092,.15,INK,8)
	m.box(Vector3(x-4.1,3.98,9.07),Vector3(.14,8.35,.17),ZINC)
	m.tile = M.WINDOW
	m.box(Vector3(x,6.51,9.03),Vector3(7.46,1.67,.11),Color("506571"))
	m.tile = M.STEEL
	for j in 7:
		m.box(Vector3(x+(j-3)*1.24,6.51,9.13),Vector3(.083,1.73,.11),ENAMEL)
	for y in [5.66,6.83,7.36]:
		m.box(Vector3(x,y,9.14),Vector3(7.56,.077,.14),ENAMEL)

func _shop(span: int,tone: Color) -> void:
	var w := span*9
	m.tile = M.STONE
	m.box(Vector3.UP*2.5,Vector3(w,11,18),tone)
	m.box(Vector3(0,.23,-.08),Vector3(w+.09,.72,18.08),Color("706e66"))
	for i in span:
		var x := 9*(i-(span-1)*.5)
		_service_bay(x,i%2==0)
		# Sawtooth roof with a glazed north face and closed gable ends.
		m.tile = M.STEEL
		m.box(Vector3(x,8.87,0),Vector3(9.29,.15,18.63),ZINC,Basis(Vector3.BACK,.19))
		m.tile = M.GLASS
		m.box(Vector3(x+4.43,8.83,0),Vector3(.13,1.66,17.98),Color("465c69"))
		m.tile = M.STONE
		for side: int in SIDES:
			m.tri(Vector3(x-4.5,8,9*side),Vector3(x+4.5,8,9*side),Vector3(x+4.5,9.68,9*side),tone)
		if i%2==0:
			m.tile = M.STEEL
			m.cylinder(Vector3(x,9.32,4),.42,1.45,STEEL,12)
			m.cylinder(Vector3(x,10.13,4),.57,.21,IRON,12,.45)

func _signal() -> void:
	m.tile = M.STEEL
	m.cylinder(Vector3.UP*1.57,.092,3.8,ZINC)
	m.cylinder(Vector3.UP*.15,.15,.48,IRON,10,.12)
	m.box(Vector3.UP*3.95,Vector3(.62,1.94,.34),INK)
	m.tile = M.PAINT
	for j in 3:
		var center := Vector3(0,3.33+j*.62,.17)
		var tint: Color = [M.glow(M.SIGNAL_GREEN),Color("63391c"),Color("631717")][j]
		sign_disc(center,.247,.10,IRON,16)
		sign_disc(center+Vector3.BACK*.064,.21,.048,tint,16,.195)
		if j==0:
			signal_lenses.append(m.transform*(center+Vector3.BACK*.09))
		# Short, curved hoods keep the lenses visible from the chase camera.
		var last := Vector3.ZERO
		for i in 9:
			var angle := (i-4)*PI/10
			var edge := center+Vector3(sin(angle),cos(angle),0)*.26
			var lip := Vector3.BACK*.21
			if i>0:
				m.quad(last,edge,edge+lip,last+lip,INK)
			last = edge

func _motor_works() -> void:
	for s: int in SIDES:
		at(5552,s*7.5)
		_signal()
		m.box(Vector3(1.2*s,4,0),Vector3(.34,10,.34),IRON)
		for i in 9:
			m.box(Vector3(1.2*s,1.2+i,0),Vector3(.53,1.01,.44),WHITE if i%2 else RED)
	at(5559,11.41)
	m.tile = M.STONE
	m.box(Vector3.UP*.58,Vector3(6.26,3.53,7.37),RUST)
	glass(m,Vector3.UP*3.48,Vector3(6.3,2.4,7.38))
	m.box(Vector3.UP*4.86,Vector3(7.43,.67,8.4),ZINC)
	enamel(Vector3(0,1.61,3.717),"TOR 8",.72,WHITE,NAVY)
	facing(5586,1,16.3)
	_shop(4,RUST)
	at(5581,-13)
	for s: int in SIDES:
		_container(Vector3(s*2.41,0,0),BLUE if s>0 else RED)
	_container(Vector3(2.41,3.84,0),OCHRE)
	pull_off(-5624,9.6)
	park(Vector3.ZERO,1,BLUE)
	facing(5628,-1,18.3)
	_shop(3,ENAMEL)
	for j in 2:
		at(5648+22*j,-32)
		_chimney(31+j*6.5)
	# The administrative wing sits to the left of the entrance. Leave
	# the turn into the factory unobstructed from the chase camera.
	at(5675,-15,0,0,false)
	m.tile = M.STONE
	m.box(Vector3.UP*3.79,Vector3(12.22,10.13,7.63),Color("956355"))
	m.tile = M.WINDOW
	for j in 2:
		m.tile = M.WINDOW
		m.box(Vector3(0,2.53+j*3.83,3.86),Vector3(10.49,2.16,.19),Color("485863"))
		m.tile = M.PAINT
		for i in 4:
			m.box(Vector3((i-1.5)*2.32,2.53+j*3.83,3.99),Vector3(.14,2.27,.16),ENAMEL)
	m.tile = M.STEEL
	m.box(Vector3.UP*9,Vector3(12.88,.5,8.15),ZINC)
	enamel(Vector3(0,8.13,3.847),"HARZER MOTORENWERKE",.68,NAVY)
	at(5675,9.3,.06)
	for side: int in SIDES:
		m.box(Vector3(side*1.7,1.19,0),Vector3(.15,3.91,.16),IRON)
	enamel(Vector3(0,2.54,.106),"WERK II",.88,WHITE,NAVY)
	for s: int in SIDES:
		at(5658,s*7.58)
		_signal()

func _tyres() -> void:
	for i in 3:
		for j in (4 if i%2 else 3):
			var p := Vector3((i-1)*1.13,j*.34+.18,0)
			m.cylinder(p,.51,.33,INK,10)
			m.cylinder(p,.24,.35,ZINC,8)

func _forklift() -> void:
	# Two-stage mast, free lift carriage and short counterweight. The
	# operator compartment is empty, with the forks lowered to the ground.
	m.tile = M.PAINT
	for s: int in SIDES:
		wheel(m,Vector3(s*.53,.24,-.87),.24)
		wheel(m,Vector3(s*.56,.35,.76),.35)
		m.beam(Vector3(s*.52,.91,-.75),Vector3(s*.52,2.18,-.71),.093,IRON)
		m.beam(Vector3(s*.52,.79,.69),Vector3(s*.52,2.18,.52),.084,IRON)
		m.box(Vector3(s*.52,1.22,1.18),Vector3(.1,2.3,.15),IRON)
		m.box(Vector3(s*.4,1.3,1.27),Vector3(.092,2.1,.087),STEEL)
		m.box(Vector3(s*.32,.4,1.36),Vector3(.11,.74,.1),IRON)
		m.box(Vector3(s*.32,.055,2),Vector3(.12,.07,1.34),IRON)
		m.box(Vector3(s*.57,.72,.72),Vector3(.39,.07,.87),OCHRE)
		m.box(Vector3(s*.49,1.92,.64),Vector3(.18,.12,.12),WHITE)
		m.box(Vector3(s*.48,.86,-1.3),Vector3(.18,.12,.09),RED)
	m.box(Vector3(0,.52,0),Vector3(1.13,.31,2.19),SLATE)
	m.cylinder(Vector3(0,.74,-.83),.69,.55,OCHRE,10,.64,Basis.from_scale(Vector3(1,1,.75)))
	m.box(Vector3(0,.8,-.25),Vector3(1.15,.42,1.07),OCHRE)
	m.box(Vector3(0,1.36,-.57),Vector3(.55,.65,.14),INK,Basis(Vector3.RIGHT,-.08))
	m.box(Vector3(0,1.08,-.29),Vector3(.57,.1,.56),INK)
	m.bar(Vector3(0,.71,.67),Vector3(0,1.37,.35),.051,IRON)
	m.cylinder(Vector3(0,1.38,.33),.2,.049,INK,10,-1,Basis(Vector3.RIGHT,-.57))
	for side: int in SIDES:
		m.box(Vector3(.591*side,2.16,-.08),Vector3(.091,.096,1.52),SLATE)
		m.box(Vector3(.5*side,1.59,1.112),Vector3(.159,.91,.047),IRON)
	for i in 7:
		m.box(Vector3(0,2.16,-.781+i*.232),Vector3(1.12,.093,.092),SLATE)
	for i in 3:
		m.bar(Vector3(.41,.78,.054+i*.089),Vector3(.38,1.29,.17+i*.089),.018,IRON)
		m.cylinder(Vector3(.38,1.31,.17+i*.089),.042,.059,INK,7)
	m.cylinder(Vector3(.49,2.31,-.64),.104,.19,OCHRE,8)
	m.box(Vector3(0,.56,1.39),Vector3(1.04,.24,.1),ZINC)
	m.box(Vector3(0,2.34,1.18),Vector3(1.13,.14,.15),IRON)
	m.bar(Vector3(0,.45,1.22),Vector3(0,1.96,1.22),.09,STEEL)

func _assembly() -> void:
	# An open service yard connects the workshops. The loading ramps
	# run along the outside edge, leaving the full road and sky visible.
	for d in [5725,5794]:
		facing(d,-1,20)
		_shop(4 if d==5725 else 3,ENAMEL if d==5725 else RUST)
	at(5765,0,0,0,false)
	for s: int in SIDES:
		m.tile = M.ASPHALT
		m.box(Vector3(s*11.4,-.78,1.27),Vector3(9.8,1.6,100.54),Color("8a8b86"))
		m.tile = M.PAINT
		for i in 16:
			m.box(Vector3(s*13.85,.052,i*6-45),Vector3(.13,.025,3.8),Color("e4dbac"))
		# A low divider between the workshop apron and the rail corridor.
		if s==1:
			for i in 17:
				m.box(Vector3(16.13,.93,i*6-48),Vector3(.13,1.85,.13),ZINC)
			for k in 3:
				m.box(Vector3(16.13,.42+k*.61,0),Vector3(.085,.091,96),IRON)
	batch("ServiceRoad")
	# The conveyor ends at 5775. Keep all storage outside that footprint.
	at(5692,10.36)
	_tyres()
	at(5794,11.06,0,0,false)
	for i in 3:
		var x := (i-1)*1.84
		m.cylinder(Vector3(x,1.43,0),.82,2.82,[ZINC,SLATE,ENAMEL][i],10)
		m.cylinder(Vector3(x,2.93,0),.35,.2,IRON,8)
	at(5821,-10.46,0,0,false)
	_tyres()
	at(5852,-11.9)
	# Inspection kiosk with a shallow fascia and a wraparound window band.
	m.tile = M.STEEL
	m.box(Vector3.UP*.22,Vector3(5.6,2.58,7),NAVY)
	glass(m,Vector3.UP*2.32,Vector3(5.54,1.65,6.94))
	m.tile = M.STEEL
	for side: int in SIDES:
		m.box(Vector3(side*1.1,2.32,3.48),Vector3(.083,1.71,.105),ENAMEL)
		for j in 3:
			m.box(Vector3(side*2.78,2.32,(j-1)*1.74),Vector3(.12,1.71,.08),ENAMEL)
	m.box(Vector3.UP*3.23,Vector3(6.1,.22,7.61),IRON)
	m.box(Vector3.UP*3.39,Vector3(6.14,.11,7.65),ZINC)
	m.box(Vector3(0,3.084,3.61),Vector3(3.21,.077,.133),M.glow(NEON))
	enamel(Vector3(0,.96,3.532),"PRÜFSTAND",.61,WHITE,NAVY)
	at(5799,-10.4,.36,0,false)
	m.transform = m.transform.translated_local(Vector3.UP*.021)
	var stacker := m.points.size()
	_forklift()
	vehicle(stacker)
	at(5808,11.4,-.23,0,false)
	park(Vector3.UP*.021,0,Color("586775"))

func _slab(width: float,depth: float) -> void:
	var h := .75
	for x: int in SIDES:
		for z: int in SIDES:
			var q := m.transform*Vector3(x*width*.5,0,z*depth*.5)
			h = maxf(h,(q.y-land.ground(q))/Y+.36)
	m.tile = M.STONE
	m.box(Vector3.DOWN*(h*.5+.14),Vector3(width,h,depth),Color("8d887f"))
	m.tile = M.ASPHALT
	m.box(Vector3.DOWN*.07,Vector3(width,.14,depth),Color("797c7b"))
	m.tile = M.PAINT

func _dispatch() -> void:
	for s: int in SIDES:
		at(5866,s*7.51)
		_signal()
		facing(5893,s,28.6)
		_shop(5,ENAMEL if s>0 else RUST)
		pull_off(s*5878,11.3,.17*s)
		park(Vector3.ZERO,1,GREEN if s<0 else ORANGE)
		# Four marked bays on a shared apron. Separate tangent-aligned
		# slabs would overlap on the inside of this bend.
		pull_off(s*5899,13.45,-s*PI/2)
		var lot := m.transform
		for i in 5:
			m.box(Vector3((i-2)*3.58,.017,0),Vector3(.105,.032,8.4),WHITE)
		for j in 4:
			var index := j*2+(1 if s<0 else 0)
			m.transform = lot.translated_local(Vector3((j-1.5)*3.58,0,-.51 if j%2 else .3))
			m.transform = m.transform.rotated_local(Vector3.UP,s*.043 if j%3 else PI-.07)
			var style: int = [Vehicles.VAN,Vehicles.SALOON,Vehicles.HATCH,Vehicles.ESTATE][index%4]
			park(Vector3.ZERO,style,[NAVY,STEEL,WHITE,IRON,Color("8b3632")][index%5])
	at(5921,10.8)
	m.box(Vector3.UP*1.12,Vector3(.21,3.75,.21),IRON)
	direction(Vector3(0,2.93,.16),"Ausfahrt",1)
