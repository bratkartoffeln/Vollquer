extends "village.gd"
## Forest floor, hillside cascade, gorge, mountain switchbacks and the lake.
const Tunnel = preload("tunnel.gd")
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
	_tunnel()
	batch("Burgtunnel")
	_banks()
	_fireflies()
	batch("Fireflies")

func _stone(p: Vector3,r: float,h: float,col:=BASALT,rooted:=false) -> void:
	# A broken, off-centre ridge avoids a flat cap on every outcrop.
	var rot := Basis(Vector3.UP,rng.randf()*TAU)
	var shoulder := h*rng.randf_range(.2,.39)
	var moss := rng.randf()>.55
	var tilt := rot.x*.23*r
	var peak := p+tilt+Vector3.UP*h*.61
	var bottom := PackedVector3Array()
	var crest := PackedVector3Array()
	for i in 8:
		var ray := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/8)
		var edge := rot*Vector3(ray.x*r,0,ray.z*r*.76)
		var foot := p+edge-Vector3.UP*h*.55
		if rooted:
			foot.y = minf(foot.y,(land.ground(m.transform*foot)-m.transform.origin.y)/Y-1.6)
		bottom.append(foot)
		crest.append(p+edge*(.73+.17*cos(i*4.2))+tilt*.3+Vector3.UP*(shoulder+.11*h*sin(i*2.4)))
	for i in 8:
		m.tile = M.ROCK
		m.quad(bottom[i-1],bottom[i],crest[i],crest[i-1],col)
		m.tile = M.PASTURE if moss else M.ROCK
		m.tri(crest[i-1],crest[i],peak,MOSS if moss else col.lightened(.06))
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
	# A raised hunting blind on timber legs at the clearing.
	at(3033,-12,.2)
	m.tile = M.BARK
	for x in SIDES:
		for z in SIDES:
			m.beam(Vector3(x*1.34,-2,z*1.34),Vector3(x,4.73,z),.16,WOOD)
		m.beam(Vector3(x*1.17,.23,-1.17),Vector3(x,4.44,1),.13,BEAM)
	m.tile = M.BOARDS
	m.box(Vector3.UP*5.25,Vector3(2.49,1.52,2.49),OAK)
	m.box(Vector3.UP*6.38,Vector3(2.34,.73,2.34),INK)
	m.box(Vector3.UP*6.83,Vector3(3.21,.23,3.21),SLATE)
	for j in 13:
		m.box(Vector3(0,j*.36,2.46-j*.1),Vector3(.93,.09,.13),WOOD)
	for x in SIDES:
		m.beam(Vector3(x*.46,0,2.46),Vector3(x*.46,4.68,1.16),.11,BEAM)
	at(3252,-9.6)
	m.cylinder(Vector3.UP*1.95,.083,4.9,STEEL)
	direction(Vector3(0,4,.13),"Tal", -1)
	direction(Vector3(0,2.7,.13),"Burg",1,true)

# The mountain spring runs between two rock ribs before entering a
# masonry culvert. Both banks extend down into the triangulated terrain.
func _cascade(path: PackedVector3Array, width: float) -> void:
	var last := PackedVector3Array()
	for i in path.size():
		var p := path[i]
		var r := width*(.74+.48*i/(path.size()-1))
		var section := PackedVector3Array()
		for side: int in SIDES:
			var edge := p+Vector3.BACK*r*side
			var ridge := edge+Vector3(0,1.35+.63*sin(i*1.6+side),side*1.24)
			var foot := ridge+Vector3.BACK*side*2.35
			foot.y = minf(edge.y,(land.ground(m.transform*foot)-m.transform.origin.y)/Y)-2.5
			section.append_array([edge,ridge,foot])
			if i>0 and i<path.size()-1:
				_stone(ridge+Vector3.DOWN*.86,1.25,2.52,BASALT,true)
		if i:
			var span := p.distance_to(path[i-1])
			m.panel(last[0],last[3],section[3],section[0],FRESH.lerp(SPRAY,.46),
					M.FOAM,Vector2(.94,span/4.2))
			m.tile = M.ROCK
			for k: int in [0,1,3,4]:
				m.quad(last[k],last[k+1],section[k+1],section[k],BASALT)
		last = section

func _falls() -> void:
	at(3400,0,0,0,false)
	# A spring breaks through the retaining rock below the hairpin.
	# The top of the curtain stays under the road directly above it.
	_stone(Vector3(11.9,5.2,.15),3.12,8.36,BASALT,true)
	_cascade(PackedVector3Array([Vector3(10.5,6.1,.42),Vector3(9.2,5.8,.26),
			Vector3(8.7,2.1,.11),Vector3(7.5,.4,0),Vector3(6,-2.14,0)]),1.08)
	# Carry the water through the road embankment, then spill it into
	# the head of the existing tributary at the foot of the gorge.
	m.tile = M.STONE
	m.box(Vector3(0,-.55,0),Vector3(12,.66,4.45),STONE)
	for side: int in SIDES:
		m.box(Vector3(0,-3.36,side*1.89),Vector3(12,5,.67),STONE)
	m.tile = M.WATER
	m.quad(Vector3(6,-2.14,-1.32),Vector3(6,-2.14,1.32),
			Vector3(-6,-2.76,1.32),Vector3(-6,-2.76,-1.32),FRESH)
	_cascade(PackedVector3Array([Vector3(-6,-2.76,0),Vector3(-7.74,-3,0),
			Vector3(-9,-7,-.3),Vector3(-10,-9,-.6),Vector3(-11,-22,-1.4),
			Vector3(-12.4,-25,-2.5),Vector3(-13.65,-39,-4.6),Vector3(-14.6,-45,-6.8)]),1.78)
	# Retaining stonework below the downhill shoulder on both sides
	# of the outlet. Match the top edge to the actual gradient.
	for side: int in SIDES:
		var last := Vector3.ZERO
		for i in range(2,27,2):
			var q: Vector3 = m.transform.affine_inverse()*(course.frame(3400-side*i/.75)*Vector3.LEFT*5.87)
			q.y -= .35
			if i>2:
				m.tile = M.STONE
				m.quad(last,q,q+Vector3.DOWN*42,last+Vector3.DOWN*42,STONE.darkened(.24))
			last = q
	for d in range(3336,3480,7):
		if abs(d-3400)>9:
			at(d,rng.randf_range(10.47,12.7))
			_stone(Vector3.ZERO,3.21,rng.randf_range(4.17,10.32),BASALT,true)
		if abs(d-3400)>14:
			at(d,-9)
			_stone(Vector3.ZERO,2.12,rng.randf_range(2.8,5.4),BASALT,true)

func _ravine() -> void:
	for d in range(3526,3568,6):
		at(d,-10)
		_stone(Vector3.ZERO,3.6,8)

func _hairpins() -> void:
	for i in 4:
		var start: int = [3640,3760,3890,4010][i]
		var stop: int = [3704,3830,3966,4090][i]
		var outside := 1 if i%2==0 else -1
		var gates := road_gates(start,stop)
		for j in gates.size()-1:
			var d := gates[j]
			var next := gates[j+1]
			if d>=Tunnel.station(0)-4 and d<Tunnel.EXIT:
				continue
			# Leave the kerb visible over the inner wall in the chase view.
			var offset := -outside*(7.47 if m.classic else 7.3)
			at(d,offset,0,0,false)
			var end: Transform3D = m.transform.affine_inverse()*course.frame(next)
			end.basis.y = Vector3.UP
			var edge := Vector3(offset,0,0)
			var p := Vector3.UP*(1.65 if m.classic else 2.36)
			var q: Vector3 = end*(edge+p)
			# Match the end of one retaining section to the start of the
			# next. The stone coping rises continuously around the bend.
			for side: int in SIDES:
				var across := Vector3.RIGHT*.52*side
				var a := p+across
				var b := q+end.basis*across
				m.panel(a,b,b-Vector3.UP*7,a-Vector3.UP*7,STONE,M.STONE,Vector2(.86*((next-d)/4),2.1))
			m.tile = M.STONE
			var cap := Vector3.RIGHT*.58
			var lip := end.basis*cap
			m.quad(p-cap,p+cap,q+lip,q-lip,Color("d4c7b1"))
			for station in range(d,next,4):
				if station%12<4:
					at(station,outside*7.28,-outside*.94,0,false)
					bend(station,Vector3.UP*2.4,-outside)
	facing(3855,-1,5.4)
	bench(Vector3.ZERO)
	facing(3880,1,4.22)
	m.cylinder(Vector3.UP*1.22,.082,3.58,STEEL)
	direction(Vector3(0,2.83,.13),"Schlossberg",1,true)

func _banks() -> void:
	# Plant the wet bank contour, never the open water. The river follows
	# the same cells as the terrain under the railway bridge.
	var banks: Dictionary[Vector2i,M] = {}
	for k in land.banks.size():
		if land.banks[k]==INF or land.distance[k]<4.2:
			continue
		var point: Vector3 = land._point(k)
		if point.y<5*Y or point.z> -375*Land.SCALE or land.banks[k]-land.terrain[k]>.8:
			continue
		var slope: float = land.terrain[k]-land.terrain[k+Land.W]
		if absf(slope)<.42 or absf(slope)>4:
			continue
		var cell := Vector2i(floori(point.x/96),floori(point.z/96))
		if not banks.has(cell):
			banks[cell] = M.new()
		m = banks[cell]
		m.transform = Transform3D(Basis.from_scale(Vector3(1,Y,1)),point)
		if k%3==0:
			_stone(Vector3.ZERO,rng.randf_range(.8,2.1),rng.randf_range(1.62,3.8))
		for j in 9:
			var p := Vector3(rng.randf_range(-1,1),-.4,rng.randf_range(-1,1))
			var tip := p+Vector3(.32,rng.randf_range(2.94,4.14),.12)
			m.tri(p+Vector3(.24,0,.24),p-Vector3(.24,0,.24),tip,MOSS if j%2 else GRASS)
			if j%4==0:
				m.cylinder(tip,.14,.53,WOOD,5)

	for cell in banks:
		m = banks[cell]
		batch("Reeds_%d_%d"%[cell.x,cell.y])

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

# One swept vault with a continuous lining, granite portal rings and a
# snow-covered rock shell. Shared cross sections follow both hairpins.
func _tunnel() -> void:
	var last := PackedVector3Array()
	var outer := PackedVector3Array()
	var count := roundi(Tunnel.LENGTH/Tunnel.STEP)
	for i in count+1:
		var metre := i*Tunnel.STEP
		var d := Tunnel.station(metre)
		at(d,0,0,0,false)
		var pose := m.transform
		var inside := PackedVector3Array()
		var shell := PackedVector3Array()
		var portal := i==0 or i==count
		for j in 15:
			var angle := PI*clampf((j-1)/12.0,0,1)
			var x := cos(angle)
			var y := sin(angle)
			var foot := j==0 or j==14
			var rock := 1.7 if portal else 2.9+.5*sin(j*2.7+i*.36)
			inside.append(pose*Vector3(8.15*x,-2.5 if foot else 6.9+4.4*y,0))
			shell.append(pose*Vector3((8.15+rock)*x,-9 if foot else 7.6+(4.5+rock)*y,0))
		m.transform = Transform3D.IDENTITY
		m.tile = M.ROCK
		for j in 14:
			if portal:
				m.panel(inside[j],inside[j+1],shell[j+1],shell[j],Color("c4b9a3"),M.STONE,Vector2(.6,.5))
			if i>0:
				var wall := j==0 or j==13
				var tint := Color("928e85") if wall else Color("696866")
				m.panel(last[j],inside[j],inside[j+1],last[j+1],tint,M.STONE,Vector2(.6,2.4 if wall else .6))
				m.quad(outer[j],shell[j],shell[j+1],outer[j+1],BASALT)
		last = inside
		outer = shell
		if i%5==0:
			m.transform = pose
			m.tile = M.STEEL
			for side: int in SIDES:
				m.box(Vector3(side*7.95,5.6,0),Vector3(.58,.68,1.94),IRON)
				m.box(Vector3(side*7.62,5.6,0),Vector3(.15,.43,1.63),M.glow(BULB))
