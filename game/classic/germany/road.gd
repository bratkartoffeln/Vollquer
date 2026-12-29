extends RefCounted
## The paved deck reuses every physical gate, including fork tangents.
const M = preload("model.gd")
const Land = preload("land.gd")
const Highway = preload("highway.gd")
const SURFACES := {
	"asphalt":[M.ASPHALT,"68676b"], "concrete":[M.ASPHALT,"a5a29b"],
	"cobbles":[M.SETTS,"afa693"], "wood":[M.BOARDS,"ad7548"],
	"gravel":[M.GRAVEL,"bc916a"], "wet_wood":[M.BOARDS,"6a787f"],
	"sawdust":[M.STRAW,"dcaa64"], "beer":[M.BEER,"ffffff"], "mud":[M.GRAVEL,"70472b"],
	"grass":[M.PASTURE,"97ac49"]
}
const WHITE := Color("fff7de")
const RED := Color("de3324")
const CHROME := Color("cfd2cd")
const OAK := Color("99592e")
const RUBBER := Color("242126")
# Lateral positions and brightness of worn strips on one driving lane.
const TREAD := [Vector2(.16,.91),Vector2(.30,.81),Vector2(.50,.96),Vector2(.70,.81),Vector2(.84,.91),Vector2(1,1)]
var road := M.new()
var m := M.new()
var course

func build(scene,layout) -> Node3D:
	course = layout
	var verges: Array[M] = []
	for branch in layout.lengths.size():
		var stations: PackedFloat32Array = layout.stations(branch)
		for i in stations.size()-1:
			var d := stations[i]
			if layout.gap(d,branch) or (not branch and d>=4136 and d<4152):
				continue
			_span(branch,d,stations[i+1],i)
			# Bound the kerbs and upright posts separately. The chase camera
			# normally sees only one or two of the strips.
			if (i+1)%32==0:
				verges.append(m)
				m = M.new()
		if not m.points.is_empty():
			verges.append(m)
			m = M.new()
	_through_road(verges)
	# The single road surface remains inspectable in the level editor.
	var parent := road.node(scene,"Terrain")
	for i in verges.size():
		var strip := verges[i].node(parent,"Roadside_%02d" % i)
		strip.extra_cull_margin = 16
	return parent

func _span(branch: int,d: float,end: float,i: int) -> void:
	var a: Transform3D = course.frame(d,branch)
	var b: Transform3D = course.frame(end,branch)
	var w: float = course.width(d,branch)*0.5
	var v: float = course.width(end,branch)*0.5
	var kind: String = course.material(d,branch)
	var surface: Array = SURFACES[kind]
	var y := -0.024 if branch else 0.0
	a.origin.y += y
	b.origin.y += y
	var la := a.origin-a.basis.x*w
	var lb := b.origin-b.basis.x*v
	var ra := a.origin+a.basis.x*w
	var rb := b.origin+b.basis.x*v
	if branch:
		la = course.merge_corner(la,d,branch)
		lb = course.merge_corner(lb,end,branch)
		ra = course.merge_corner(ra,d,branch)
		rb = course.merge_corner(rb,end,branch)
	var scale := 3.2 if kind in ["cobbles","wood","wet_wood"] else 5.2
	var color := Color(surface[1])
	var covered := not branch and ((d>=1968 and d<2104) or (d>=4760 and d<4800) or (d>=5672 and d<5864) \
			or (d>=816 and d<832) or (d>=36 and d<52))
	if covered or (branch in [1,2] and d>=16 and end<course.lengths[branch]-16) or (branch==4 and d>=16 and end<78):
		color = color.darkened(0.28)
	var bridge := not branch and Land.bridge(d)
	var motorway := not branch and (d<656 or d>=6176)
	var rural := not branch and (d>=2184 and d<4100 or d>=4656 and d<5152 or d>=5944 and d<6176)
	if branch==4 and end>24 and d<42:
		_stairs(la,ra,rb,lb,color)
	elif kind in ["grass","mud"]:
		_pasture(la,ra,rb,lb,d,end,kind=="mud")
	elif kind=="beer":
		# Two swatches per station, baked along with the floorboards.
		var tile := M.BEER+2*int((d-2040)/course.STEP)
		road.panel(la,a.origin,b.origin,lb,Color.WHITE,tile,Vector2.ONE)
		road.panel(a.origin,ra,rb,b.origin,Color.WHITE,tile+1,Vector2.ONE)
	elif motorway or kind=="asphalt" and rural:
		var basalt := Color("797472") if rural else Color("73737a")
		_asphalt(la,ra,rb,lb,d,end,basalt.darkened(.28) if covered else basalt,2)
	else:
		road.panel(la,ra,rb,lb,color,surface[0],Vector2(w+v,end-d)/scale,Vector2(0,fposmod(d/scale,1.0)))
	# Masonry beneath the dungeon exit spans the edge of the castle moat.
	if branch==4 and d>=course.lengths[4]*.53 and d<course.lengths[4]*.86:
		var base := Vector3.DOWN*18*M.Y
		m.panel(la,lb,lb+base,la+base,Color("968475"),M.STONE,Vector2(1,4))
		m.panel(ra,rb,rb+base,ra+base,Color("968475"),M.STONE,Vector2(1,4))
	if motorway:
		if i%3==0 and d>=4 and d<520:
			_line(a.origin,b.origin,a,b,.24,WHITE)
		if d>=Highway.LAST and d<656:
			_work_deck(la,lb,d,end)
	elif not branch and d>=656 and d<692:
		_work_deck(la,lb,d,end)
	if rural and kind=="asphalt":
		var solid := d>=3596 and d<4100 or d>=4748 and d<4816
		if solid or i%3==0:
			_line(a.origin,b.origin,a,b,.17,WHITE)
	if not branch and d>=436 and d<836:
		for side: int in [-1,1]:
			var left := side<0 and d<552
			var start := 1.34+6.6*smoothstep(436,512,d)*(1-smoothstep(512,552,d)) if left else 1.34
			var finish := 1.34+6.6*smoothstep(436,512,end)*(1-smoothstep(512,552,end)) if left else 1.34
			_line(a.origin+a.basis.x*(w-start)*side,b.origin+b.basis.x*(v-finish)*side,a,b,.22,Color("ffbf16"))
		if d>=600 and d<724:
			_mud(la,ra,lb,rb,d,end)
	if not branch and d==0:
		for j in 28:
			for z in 2:
				var p := a*Vector3((j-13.5)*0.69,0.02,z*0.68)
				m.box(p,Vector3(0.69,0.015,0.68),WHITE if (j+z)%2 else Color("26272a"),a.basis)
	if not branch and (d>0 and d<24 or d>=6176 and d<=6196) and i%2==0:
		for side: int in [-1,1]:
			var p := a*Vector3(side*3.4,0.02,0)
			m.box(p,Vector3(3.2,0.015,0.15),WHITE,a.basis)
			m.box(p+a.basis.x*side*1.52+a.basis.z*.75,Vector3(0.15,0.015,1.5),WHITE,a.basis)
	for side: int in [-1,1]:
		var span: PackedVector3Array = course.rail_span(i,side,branch)
		if span.is_empty():
			continue
		var x := span[0]
		var z := span[1]
		if branch:
			x = course.merge_corner(x+Vector3.UP*y,d,branch)
			z = course.merge_corner(z+Vector3.UP*y,end,branch)
		var first := a.basis.x*side
		var last := b.basis.x*side
		var urban := kind=="cobbles" or covered
		var curb := (i%2==0 and not urban and not motorway and (d>=540 and d<848 or d>=3580 and d<4100))
		var edge := WHITE if not urban else Color("e1c08c")
		var rail := Color("796357") if urban else CHROME
		var timber := kind in ["wood","gravel","wet_wood","mud"] or d>=2950 and d<3600 or branch!=0
		if timber:
			rail = OAK
		var wide := 0.48 if motorway else 0.23
		if kind not in ["grass","mud"]:
			_line(x-first*wide,z-last*wide,a,b,0.2 if motorway else 0.31,RED if curb else edge)
		var shoulder := rural and not bridge and not covered and kind=="asphalt"
		var walk := (1.42 if urban else (.93 if shoulder else .5)) if not bridge else 0.23
		var up := Vector3.UP*M.Y
		var base := up*0.23
		var height := 1.15 if bridge else (0.32 if urban or branch or covered else 0.78)
		if not urban and not bridge:
			height = 0.85
		var lip := base if urban else 0.01*up
		# Taper the kerb where the two roads meet, just like the
		# collision strips. A full-width slab there crosses the other arm.
		var p := x+first*minf(walk,course.rail_reach(span[0]))
		var q := z+last*minf(walk,course.rail_reach(span[1]))
		if shoulder:
			m.panel(x+lip,p+lip,q+lip,z+lip,Color("ac9b68"),M.GRAVEL,Vector2(.36,1))
		else:
			m.panel(x+lip,p+lip,q+lip,z+lip,Color("dbbe97") if urban else Color("928267"),M.SETTS,Vector2(walk/4,1))
		m.quad(x,x+lip,z+lip,z,Color("84634b"))
		var drop := up*(1.55 if bridge else 4.7)
		m.panel(p+lip,q+lip,q-drop,p-drop,Color("897464"),M.STONE,Vector2(1,1))
		if height>0.4:
			var lo := up*(height-0.36)
			var hi := up*height
			m.quad(x+lo,z+lo,z+hi,x+hi,rail.darkened(.22))
			m.quad(x+hi,z+hi,z+hi+last*.22,x+hi+first*.22,rail)
			m.quad(x+hi+first*.22,z+hi+last*.22,z+lo+last*.22,x+lo+first*.22,rail.darkened(.24))
			m.box(x+hi*.5+first*.11,Vector3(.17,hi.y,.20),rail.darkened(.35),a.basis)
			if (motorway or shoulder) and _marker(d,i,side):
				_post(x+first*(.65 if shoulder else .54),a.basis,side)
			elif not (motorway or shoulder) and i%3==0:
				m.box(x+hi+first*.1,Vector3(.22,.075,.29),RED if side>0 else WHITE,a.basis)
		if bridge and i%3==0 and not (d>609 and d<645 or d>=5928 or d>4920 and d<5016):
			m.cylinder(x-up*11,0.79,22*M.Y,Color("968877"),8)
	if bridge:
		var fall := Vector3.DOWN*1.55*M.Y
		m.quad(la+fall,ra+fall,rb+fall,lb+fall,Color("574643"))

# Draw the opposing lanes in short culling batches. The western
# continuation also carries an empty two-lane approach to the grid.
func _through_road(verges: Array[M]) -> void:
	var path := Highway.poses(course)
	var primary := road
	road = m
	for i in path.size()-1:
		var a := path[i]
		var b := path[i+1]
		var edge := a.basis.x*7.5
		var next := b.basis.x*7.5
		var d := i*4.0
		_asphalt(a.origin-edge,a.origin+edge,b.origin+next,b.origin-next,d,d+4,Color("666872"),2)
		if i%3==0:
			_line(a.origin,b.origin,a,b,.22,WHITE)
		var median := a.origin+a.basis.x*Highway.MEDIAN
		var other := b.origin+b.basis.x*Highway.MEDIAN
		m.panel(a.origin+edge,median,other,b.origin+next,Color("8ca34e"),M.PASTURE,Vector2(.38,1.14))
		for side: int in [-1,1]:
			var p := a.origin+edge*side
			var q := b.origin+next*side
			_line(p-a.basis.x*.52*side,q-b.basis.x*.52*side,a,b,.19,WHITE)
			_verge(p,q)
			if side<0 and i%4==0:
				_post(p-a.basis.x*.39,a.basis,-1)
		if a.origin.x<Highway.WEST:
			var p := _approach_edge(median.x)
			var q := _approach_edge(other.x)
			var width := median.distance_to(p)
			if width>0.1:
				_asphalt(median,p,q,other,d,d+4,Color("73737a"),2)
				if p.x< -47 and i%3==0:
					_line(median.lerp(p,.5),other.lerp(q,.5),a,b,.23,WHITE)
				if width>6:
					_line(p-Vector3.BACK*.48,q-Vector3.BACK*.48,a,b,.2,WHITE)
				if p.x< -47:
					_verge(p,q)
					if i%4==0:
						_post(p+Vector3.BACK*.44,a.basis,1)
				elif width>1.5:
					# Painted wedge where the racing ramp joins the main road.
					var up := Vector3.UP*.021
					var l := p.lerp(median,.89)+up
					var r := q.lerp(other,.11)+up
					var line := Vector3.RIGHT*.41
					road.quad(l,r,r+line,l+line,WHITE)
		elif a.origin.x>407 and a.origin.x<531:
			var down := Vector3.DOWN*.64
			m.quad(a.origin-edge+down,a.origin+edge+down,b.origin+next+down,b.origin-next+down,Color("584d4a"))
		if i%32==31 or i==path.size()-2:
			verges.append(m)
			m = M.new()
			road = m
	road = primary

# Close the triangle between the western approach and the left edge of
# the racing ramp. The outer lane meets the ramp at station 6148.
func _approach_edge(x: float) -> Vector3:
	var ramp: Transform3D = course.frame(6148)
	var p: Vector3 = ramp.origin-ramp.basis.x*course.width(6148)*.5
	if x<=p.x:
		return Vector3(x,0,lerpf(-9.75,p.z,smoothstep(-84,p.x,x)))
	for d in range(6152,6180,4):
		var pose: Transform3D = course.frame(d)
		var q: Vector3 = pose.origin-pose.basis.x*course.width(d)*.5
		if q.x>=x:
			return p.lerp(q,inverse_lerp(p.x,q.x,x))
		p = q
	return p

func _verge(p: Vector3,q: Vector3) -> void:
	var up := Vector3.UP*M.Y
	m.panel(p,q,q-up*1.42,p-up*1.42,Color("88847b"),M.STONE,Vector2(1,.4))
	m.quad(p+up*.48,q+up*.48,q+up*.86,p+up*.86,CHROME)
	m.box(p+up*.4,Vector3(.16,.84*M.Y,.17),Color("8c909b"))

# As the race curves off to the right, the vacant strip between the
# course and the median ends at the red and white road closure.
func _work_deck(a: Vector3,b: Vector3,d: float,end: float) -> void:
	var z := Highway.extension(Highway.EAST).x+Highway.MEDIAN
	var p := Vector3(a.x,Highway.extension(maxf(Highway.EAST,a.x)).y*M.Y,z)
	var q := Vector3(b.x,Highway.extension(maxf(Highway.EAST,b.x)).y*M.Y,z)
	road.panel(p,a,b,q,Color("716359") if d<648 else Color("795734"),
			M.ASPHALT if d<648 else M.GRAVEL,Vector2(p.distance_to(a)/4,(end-d)*.2))
	if d>=552 and d<656:
		var axes := Transform3D(Basis.looking_at(Vector3.RIGHT),Vector3.ZERO)
		_line(p+Vector3.BACK*.65,q+Vector3.BACK*.65,axes,axes,.25,WHITE)

# Two pairs of lorry tracks bend with the road. Sample their ragged
# edges at shared stations so the wet ruts continue across road panels.
func _mud(la: Vector3,ra: Vector3,lb: Vector3,rb: Vector3,d: float,end: float) -> void:
	for wheel in 4:
		var lane := wheel>>1
		var prev := PackedVector3Array()
		for i in 5:
			var f := i*.25
			var t := lerpf(d,end,f)
			var seed := t*1.419+wheel*5.47
			var weight := smoothstep(600,638,t)*(1-smoothstep(674,724,t))
			if lane:
				weight = .76*smoothstep(614,657,t)*(1-smoothstep(669,703,t))
			var x := .33+.34*lane+.061*sin(.085*t+.39*lane)+.09*(1 if wheel%2 else -1)
			var left := la.lerp(lb,f)+Vector3.UP*.027
			var across := ra.lerp(rb,f)-la.lerp(lb,f)
			var center := left+across*x
			var width := (.022+.005*sin(seed))*weight
			var fringe := (.024+.011*cos(seed*1.53)+.009*sin(seed*.72))*weight
			var next := PackedVector3Array([center-across*(width+fringe),center-across*width,
					center+across*width,center+across*(width+fringe*(1+.43*sin(seed*3)))])
			if i and (weight>0 or prev[1]!=prev[2]):
				for strip in 3:
					var color := Color("66402b") if strip==1 else Color("905e39")
					road.panel(prev[strip],prev[strip+1],next[strip+1],next[strip],
							color,M.GRAVEL,Vector2(.25,.36),Vector2(.25*strip,.36*i))
				if weight>.34 and sin(seed)>.12:
					var p := prev[1].lerp(next[1],.13)+Vector3.UP*.006
					var q := prev[2].lerp(next[2],.54)+Vector3.UP*.006
					var step := (next[2]-prev[2])*.17
					road.quad(p,q,q+step,p+step,Color("48301e"))
				if weight>.17 and cos(seed*1.72)>.22:
					var side := 1 if sin(seed)>0 else -1
					var p := center+across*(side*(.064+.036*cos(seed))+.014)
					var r := across*(.009+.006*sin(seed))*weight
					var s := (next[1]-prev[1])*.35*weight
					road.quad(p-s*.48,p+r,p+s,p-r*.62,Color("845432"))
			prev = next

func _marker(d: float,i: int,side: int) -> bool:
	# Keep the mountain markers outside the retaining walls. The other
	# gaps are reserved for the SOS pillars, camera and the jump flags.
	if d>=3640 and d<4090:
		for bend: Vector3 in [Vector3(3640,3704,1),Vector3(3760,3830,-1),
				Vector3(3890,3966,1),Vector3(4010,4090,-1)]:
			if d>=bend.x and d<bend.y:
				return side==bend.z and i%3==1
	if side>0 and d in [192,208,300,496] or side<0 and d>65 and d<548 and i%12==0:
		return false
	if d>=4900 and d<5020 or d>=3376 and d<3432:
		return false
	return i%4==0

# The black diagonal wraps around both faces. On the approaching side
# the right marker has one tall strip, the left two round reflectors.
func _post(p: Vector3,axes: Basis,side: int) -> void:
	var tilt := Basis(Vector3.UP,-side*.22)
	m.transform = Transform3D(axes*tilt*Basis.from_scale(Vector3(1,M.Y,1)),p)
	var lower := Vector3.DOWN*1.04
	var top := Vector3.UP*1.62
	var across := Vector3.RIGHT*.205
	var back := Vector3.BACK*.13
	var slash := Vector3.UP*.096*side
	for face: int in [-1,1]:
		var a := back*face-across
		var b := back*face+across
		var l := a+Vector3.UP*.85+slash
		var r := b+Vector3.UP*.85-slash
		var hi := Vector3.UP*.62
		m.quad(a+lower,b+lower,r,l,WHITE)
		m.quad(l,r,r+hi,l+hi,RUBBER)
		m.quad(l+hi,r+hi,b+top,a+top,WHITE)
		var c := across*face
		m.quad(c-back+lower,c+back+lower,c+back+top,c-back+top,CHROME)
		var pos := Vector3(0,1.17,.145*face)
		if face==side:
			var x := Vector3.RIGHT*.084
			var y := Vector3.UP*.217
			m.quad(pos-x-y,pos+x-y,pos+x+y,pos-x+y,M.glow(WHITE))
		else:
			for j: int in [-1,1]:
				var center := pos+Vector3.UP*j*.14
				var offset := Vector3.RIGHT*.095
				for k in 6:
					var next := offset.rotated(Vector3.BACK,PI/3)
					m.tri(center,center+offset,center+next,M.glow(WHITE))
					offset = next
	m.quad(top-across-back,top+across-back,top+across+back,top-across+back,WHITE)
	m.transform = Transform3D.IDENTITY

# Stretch the asphalt grain along the direction of travel. Interpolated
# colour keeps the wear pattern continuous at the joint of two panels.
func _asphalt(la: Vector3,ra: Vector3,rb: Vector3,lb: Vector3,d: float,end: float,tint: Color,lanes: int) -> void:
	var l := la
	var r := lb
	var start := 0.0
	var colour := tint.darkened(.16)
	var tiles := lanes*.84
	for lane in lanes:
		for groove: Vector2 in TREAD:
			var f := (lane+groove.x)/lanes
			var x := la.lerp(ra,f)
			var z := lb.lerp(rb,f)
			var next := tint.darkened(.16 if f==1.0 else 1.0-groove.y)
			road.panel(l,x,z,r,colour,M.ASPHALT,Vector2((f-start)*tiles,(end-d)/15.0),Vector2(start*tiles,fposmod(d/15,1)))
			road.ink[-3] = next
			road.ink[-2] = next
			l = x
			r = z
			colour = next
			start = f

func _stairs(la: Vector3,ra: Vector3,rb: Vector3,lb: Vector3,stone: Color) -> void:
	for j in 4:
		var a := la.lerp(lb,j*.25)
		var b := ra.lerp(rb,j*.25)
		var c := ra.lerp(rb,(j+1)*.25)
		var d := la.lerp(lb,(j+1)*.25)
		var left := Vector3(d.x,a.y,d.z)
		var right := Vector3(c.x,b.y,c.z)
		road.panel(a,b,right,left,stone,M.STONE,Vector2(1.6,.24))
		road.panel(left,right,c,d,stone.darkened(.48),M.STONE,Vector2(1.6,.08))

# Widen the two wheel ruts in the mud. Shared edge samples keep the
# green strips continuous through the bend at the broken fence.
func _pasture(la: Vector3,ra: Vector3,rb: Vector3,lb: Vector3,d: float,end: float,mud: bool) -> void:
	var green := Color(SURFACES.grass[1])
	var brown := Color(SURFACES.mud[1])
	var a := la
	var b := lb
	for i in 5:
		var x := _rut(i,d)
		var z := _rut(i,end)
		var c := la.lerp(ra,x)
		var e := lb.lerp(rb,z)
		var grass := i%2==0 and (not mud or i!=2)
		var tint := green if grass else (brown if i%2 else brown.lightened(.13))
		road.panel(a,c,e,b,tint,M.PASTURE if grass else M.GRAVEL,
				Vector2(a.distance_to(c),end-d)/3.2,Vector2(0,fposmod(d/3.2,1.0)))
		a = c
		b = e

func _rut(i: int,d: float) -> float:
	if i==4:
		return 1.0
	var fraction: float = d/course.lengths[3]
	var width := .058+.017*sin(d*.73+i)+.09*smoothstep(.57,.68,fraction)*(1.0-smoothstep(.79,.92,fraction))
	return (.32 if i<2 else .68)+.037*sin(d*.28)+(-width if i%2==0 else width)

func _line(p: Vector3,q: Vector3,a: Transform3D,b: Transform3D,width: float,color: Color) -> void:
	var lift := Vector3.UP*0.016
	var x := a.basis.x*0.5*width
	var y := b.basis.x*0.5*width
	road.quad(p-x+lift,p+x+lift,q+y+lift,q-y+lift,color)
