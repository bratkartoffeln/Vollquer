extends "workshop.gd"
## Local +Z points out of a facade. A region can contain several batches
## so buildings on the other side of the valley incur no draw cost.
const M = Model
const Y := M.Y
const BRICK := Color("bd4a2b")
const LIME := Color("f6dfa6")
const SLATE := Color("424554")
const STONE := Color("ae9e85")
const WHITE := Color("fff3db")
const BEAM := Color("613522")
const GRASS := Color("87a94a")
const SKY := Color("3088cd")
const SIDES := [-1,1]
const SIGNS_SHOPS := ["BÄCKEREI","UHREN","APOTHEKE","POST","STADTHOTEL","METZGEREI",
	"BUCHHANDLUNG","BLUMEN","WEINSTUBE","KONDITOREI"]
var m := M.new()
var land
var rng := RandomNumberGenerator.new()
var parked := []
var residential := false
var traffic_signs := false
const Parking = preload("parking.gd")

func _init(parent: Node3D,landscape,classic := false) -> void:
	super(parent,landscape.course)
	land = landscape
	m.classic = classic
	rng.seed = 1988

func batch(title: String) -> void:
	if not m.points.is_empty():
		m.simplify(.24)
		var model := m.node(root,title)
		if traffic_signs:
			model.set_meta("traffic_signs",true)
			traffic_signs = false
		if not parked.is_empty():
			model.set_meta("parked",parked)
			parked = []
		model.custom_aabb = M.projected_bounds(model.get_aabb(),18)
	var classic := m.classic
	m = M.new()
	m.classic = classic

# Keep the cars in their existing mesh batch. The clearance test needs
# their vertex ranges to separate the bodywork from the surrounding lot.
func vehicle(first: int) -> void:
	parked.append([first,m.points.size(),m.transform])

func park(p: Vector3, style: int, color: Color) -> void:
	var pose := m.transform
	var first := m.points.size()
	Vehicles.park(m,p,style,color)
	vehicle(first)
	m.transform = pose

func pull_off(station: int, offset: float, angle := 0.0) -> void:
	m.transform = Parking.pose(course,station).translated_local(Vector3.RIGHT*signi(station)*offset)
	m.transform = m.transform.rotated_local(Vector3.UP,angle)
	m.tile = M.PAINT
	m.size = 3.2

func at(d: float,x := 0.0,angle := 0.0,branch := 0,grounded := true) -> void:
	var pose: Transform3D = course.frame(d,branch)
	pose = pose.translated_local(Vector3.RIGHT*x)
	if grounded:
		pose.origin.y = land.ground(pose.origin)
	m.transform = Transform3D(pose.basis*Basis(Vector3.UP,angle)*Basis.from_scale(Vector3(1,Y,1)),pose.origin)
	m.tile = M.PAINT
	m.size = 3.2

func facing(d: float,side: int,depth: float,branch := 0) -> void:
	at(d,side*(course.width(d,branch)*0.5+depth),-side*PI/2,branch)

# Shared cross sections for the village pavements, switchback walls
# and castle parapet. Keep the original survey intervals in Eigen.
func road_gates(start: int,stop: int) -> PackedInt32Array:
	if not m.classic:
		var gates := PackedInt32Array(range(start,stop,course.STEP))
		gates.append(gates[-1]+course.STEP)
		return gates
	var street := preload("road.gd").new()
	street.course = course
	var stations: PackedFloat32Array = course.stations()
	var index := stations.bsearch(start)
	var gates := PackedInt32Array([stations[index]])
	while stations[index]<stop:
		index += street._classic_steps(stations,index)
		gates.append(stations[index])
	return gates

# Flush casement windows. Glazing sits behind the muntins and a thin
# limestone sill. Only selected houses have open shutters.
func window(p: Vector3,w: float,h: float,shutter := GREEN,flowers := false) -> void:
	if m.classic:
		# One textured pane replaces the four casements, shutters and sill.
		var x := Vector3.RIGHT*w*.53
		var y := Vector3.UP*h*.53
		var c := p+Vector3.BACK*.075
		m.panel(c-x-y,c+x-y,c+x+y,c-x+y,Color("465257"),M.WINDOW,Vector2.ONE)
		m.tile = M.PAINT
		return
	m.tile = M.PAINT
	var frame := Color("ded9c8")
	# An open frame, with four non-overlapping panes and flush muntins.
	# Nothing behind the glazing competes for the same depth samples.
	var dy := Vector3.UP*h*.5
	var pane := p+Vector3.BACK*.075
	var cross := h*.18
	# Pick once per window at import. Ordinary glass has the same daytime
	# swatch but emits neither window light nor a pool in the baked map.
	var glazing := M.WINDOW
	if residential:
		var room := Vector3i(((m.transform*p)*2).round())
		if posmod(hash(room),100)<(22 if w>2 else 44):
			glazing = M.GLASS
	for side: int in SIDES:
		m.box(p+Vector3.RIGHT*side*(w*.5+.0425),Vector3(.085,h+.17,.16),frame)
		m.box(p+Vector3.UP*side*(h*.5+.0425),Vector3(w,.085,.16),frame)
		var left := -.5*w if side<0 else .03
		var right := -.03 if side<0 else .5*w
		for row: int in SIDES:
			var bottom := -.5*h if row<0 else cross+.035
			var top := cross-.035 if row<0 else .5*h
			m.panel(pane+Vector3(left,bottom,0),pane+Vector3(right,bottom,0),
					pane+Vector3(right,top,0),pane+Vector3(left,top,0),Color("465257"),glazing,Vector2.ONE)
		m.box(p+Vector3((left+right)*.5,cross,.076),Vector3(right-left,.07,.032),frame)
	m.box(p+Vector3.BACK*.076,Vector3(.06,h,.032),frame)
	m.box(p-dy+Vector3(0,-.085,.019),Vector3(w+.29,.096,.32),Color("b8b2a1"))
	if flowers:
		for s: int in SIDES:
			m.tile = M.BOARDS
			m.box(p+Vector3((w*.73+.12)*s,0,-.016),Vector3(w*.44,h+.12,.091),shutter)
		flower_box(p-dy+Vector3(0,-.02,.244),w+.18)
	m.tile = M.PAINT

func flower_box(base: Vector3,w: float) -> void:
	m.tile = M.BOARDS
	m.box(base,Vector3(w,.23,.32),Color("925844"))
	m.tile = M.FOLIAGE
	for k in ceili(w/.31):
		var x := .15+.31*k-w*.5
		m.cylinder(base+Vector3(x,.14,.02),.17,.22,GREEN,5,.11)
		if k%3!=1:
			m.cylinder(base+Vector3(x,.24,.13),.082,.09,Color("a83b40") if k%2 else WHITE,5,.1)
	m.tile = M.PAINT

func roof(w: float,depth: float,h: float,rise: float,shade: Color,wall: Color,hip := 0.0) -> void:
	var x := w*.5
	var z := depth*.5
	# Extend both roof planes at the pitch of the gable. The end walls
	# meet the roof along the entire verge, even on steep narrow lots.
	var eave := h-.38*rise/x+.024
	var peak := h+rise+.024
	var verge := .38*hip/x if hip>0 else .35
	for s: int in SIDES:
		if not hip:
			m.tile = M.PLASTER
			m.tri(Vector3(-x,h,z*s),Vector3(x,h,z*s),Vector3(0,h+rise,z*s),wall)
		m.tile = M.ROOF
		var a := Vector3((x+.38)*s,eave,z+verge)
		var b := Vector3((x+.38)*s,eave,-z-verge)
		var c := Vector3(0,peak,-z+hip if hip else -z-verge)
		var q := Vector3(0,peak,z-hip if hip else z+verge)
		m.quad(a,b,c,q,shade)
		if not m.classic:
			m.tile = M.STEEL
			m.beam(a,b,.15,Color("4e504f"))
			m.beam(a,q,.145,shade.darkened(.17))
			m.beam(b,c,.145,shade.darkened(.17))
		if hip:
			m.tile = M.ROOF
			m.tri(Vector3(-x-.38,eave,(z+verge)*s),Vector3(x+.38,eave,(z+verge)*s),
				Vector3(0,peak,(z-hip)*s),shade)
	m.tile = M.PAINT
	m.box(Vector3(0,peak,0),Vector3(.19,.16,depth-hip*2+(0 if hip else verge*2)),shade.darkened(.13))

# Thin enamel plates mounted on the wall, without a luminous border.
func enamel(p: Vector3,text: String,height: float,base: Color,letters := WHITE) -> void:
	var width := height*(.59*text.length()+.55)
	m.tile = M.PAINT
	m.box(p,Vector3(width,height,.077),base)
	m.label(p+Vector3.BACK*.048,text,width-height*.55,height*.65,letters)

func plaque(p: Vector3,text: String,w: float,h: float,paint := BLUE,letters := WHITE) -> void:
	m.tile = M.PAINT
	m.box(p,Vector3(w+.26,h+.25,.22),CREAM)
	sign_rect(p+Vector3.BACK*.14,Vector3(w,h,.10),paint)
	m.label(p+Vector3.BACK*.211,text,w*.93,h*.67,M.glow(letters))

func lantern(p: Vector3,high:=4.6) -> void:
	m.cylinder(p+Vector3.UP*high*.5,.13,high,INK,7,.085)
	m.cylinder(p+Vector3.UP*.36,.31,.89,INK,7,.19)
	var top := p+Vector3.UP*high
	m.cylinder(top,.26,.4,INK,6,.46)
	m.cylinder(top+Vector3.UP*.57,.39,.73,M.glow(Color("fff299")),6,.49)
	m.cylinder(top+Vector3.UP*1.1,.64,.41,INK,6,0.05)

func banner(p: Vector3,height: float,colors: Array) -> void:
	m.cylinder(p+Vector3.UP*height*.5,.095,height,CREAM,6)
	m.cylinder(p+Vector3.UP*height,.19,.3,GOLD,8)
	m.tile = M.FLAG
	for i in colors.size():
		var a := p+Vector3.UP*(height-.25-2.7*i/colors.size())
		var b := a-Vector3.UP*2.7/colors.size()
		var end := Vector3(4.5,-.4,.46)
		m.panel(a,a+end,b+end,b,colors[i],M.FLAG,Vector2.ONE)
	m.tile = M.PAINT

func tower(r: float,h: float,round_top := false) -> void:
	m.tile = M.STONE
	m.cylinder(Vector3.UP*(h*.5-2),r+1,h+4,STONE,14,r)
	m.cylinder(Vector3.UP*(h-.91),r,.88,BEAM,14,r+.68)
	m.cylinder(Vector3.UP*h,r+.7,1.26,STONE,14)
	for i in 14:
		var rot := Basis(Vector3.UP,TAU*i/14)
		var e := rot.z
		m.box(e*(r+.18)+Vector3.UP*(h+1),Vector3(r*.29,1.43,1.05),STONE,rot)
		m.box(e*(r+.08)+Vector3.UP*(h-4.2),Vector3(.69,2.1,.26),INK,rot)
	if round_top:
		m.tile = M.ROOF
		m.cylinder(Vector3.UP*(h+r),r+1,r*2.2,BRICK,14,.12)
		banner(Vector3.UP*(h+r*2),6,[RED,GOLD])
	m.tile = M.PAINT

func arch(span: float,h: float,depth: float,stone := STONE) -> void:
	var x := span*.5
	m.tile = M.STONE
	for s: int in SIDES:
		m.box(Vector3((x+1.5)*s,(h-2)*.5,0),Vector3(3,h+2,depth),stone)
	m.box(Vector3(0,h+1.7,0),Vector3(span+6,3.42,depth),stone)
	for i in 12:
		var a := PI*i/12
		var b := PI*(i+1)/12
		var p := Vector3(cos(a)*x,h-2.7+sin(a)*2.7,0)
		var q := Vector3(cos(b)*x,h-2.7+sin(b)*2.7,0)
		var z := Vector3.BACK*depth*.5
		m.quad(p+z,q+z,q-z,p-z,BEAM)
		for s: int in SIDES:
			m.quad(p+z*s,q+z*s,Vector3(q.x,h+.05,s*z.z),Vector3(p.x,h+.05,s*z.z),stone)
			m.beam(p+z*s,q+z*s,.52,stone.lightened(.19) if i%2 else stone)
	m.tile = M.PAINT

func stall(hue: Color,text: String) -> void:
	m.tile = M.BOARDS
	m.box(Vector3(0,.35,0),Vector3(5,1.7,2.5),OAK)
	for s: int in SIDES:
		m.box(Vector3(s*2.3,1.52,0),Vector3(.21,3.2,.22),BEAM)
	m.tile = M.FABRIC
	for j in 8:
		var c := WHITE if j%2 else hue
		var x := (j-3.5)*.72
		m.box(Vector3(x,3.35,0),Vector3(.72,.19,3.74),c,Basis(Vector3.RIGHT,.29))
		m.box(Vector3(x,2.53,1.75),Vector3(.72,.54,.19),c)
	enamel(Vector3(0,.82,1.27),text,.53,Color("36392e"))
	for i in 9:
		var x := (i-4)*.51
		m.cylinder(Vector3(x,1.41,.84),.21,.42,GOLD if i%3 else RED,7,.17)

func bench(p: Vector3) -> void:
	m.tile = M.BOARDS
	m.box(p+Vector3.UP*1.05,Vector3(4.5,.18,1.06),OAK)
	for s: int in SIDES:
		m.box(p+Vector3(0,.52,s*1.1),Vector3(4.44,.15,.46),OAK)
		m.box(p+Vector3(1.7*s,.5,0),Vector3(.19,1,1.1),GREEN)
		m.box(p+Vector3(1.7*s,.24,0),Vector3(.19,.56,2.48),GREEN)
		m.cylinder(p+Vector3(.97*s,1.38,.16),.21,.5,GOLD,7)
		m.cylinder(p+Vector3(.97*s,1.65,.16),.22,.13,WHITE,7)
	m.tile = M.PAINT

func fountain(r: float) -> void:
	preload("fountain.gd").build(m,r)

# The small concrete feet disappear with distance. Sink Classic poles
# directly into the bank so their support survives every detail level.
func sign_base(p := Vector3.ZERO) -> Vector3:
	traffic_signs = true
	var ground: float = land.ground(m.transform*p)
	return p+Vector3.UP*((ground-m.transform.origin.y)/Y-.28)

# A thin stroke of a pictogram is essential even on the coarsest mesh.
# In Classic paint the front faces directly, outside the LOD list for
# small 3D fittings. Keep the existing solids and vertex order in Eigen.
func sign_rect(p: Vector3,size: Vector3,tint: Color,axes := Basis.IDENTITY) -> void:
	if not m.classic:
		m.box(p,size,tint,axes)
		return
	traffic_signs = true
	var face := p+axes.z*size.z*.5
	var x := axes.x*size.x*.5
	var y := axes.y*size.y*.5
	m.quad(face-x-y,face+x-y,face+x+y,face-x+y,tint)

func sign_bar(a: Vector3,b: Vector3,width: float,tint: Color) -> void:
	if not m.classic:
		m.beam(a,b,width,tint)
		return
	traffic_signs = true
	var across := (b-a).cross(Vector3.BACK).normalized()*maxf(width,.10)*.5
	m.quad(a-across,b-across,b+across,a+across,tint)

func sign_disc(p: Vector3,radius: float,depth: float,tint: Color,sides: int,top := -1.0,axes := FACE) -> void:
	if not m.classic:
		m.cylinder(p,radius,depth,tint,sides,top,axes)
		return
	traffic_signs = true
	# The bus stop has a disc on either side of the mast.
	var center := p+axes.y*depth*.5 if axes==FACE else p
	var r := radius if top<0 else top
	var outer := axes.x*r
	var count := mini(sides,16)
	for i in range(1,count+1):
		var angle := TAU*i/count
		var edge := (axes.x*cos(angle)+axes.z*sin(angle))*r
		m.tri(center,center+outer,center+edge,tint)
		outer = edge

# Local destinations use a white inset and a physical arrow. Mirroring
# reverses its direction while the atlas keeps the lettering readable.
func direction(p: Vector3,title: String,side: int,tourism:=false) -> void:
	var w := clampf(1.7+.369*title.length(),3.4,5.25)
	var face := Color("75412f") if tourism else Color("f5f4ed")
	var ink := Color.WHITE if tourism else Color("181b1e")
	m.tile = M.PAINT
	m.box(p,Vector3(w,1.21,.085),ink)
	m.box(p+Vector3.BACK*.052,Vector3(w-.13,1.08,.026),face)
	m.label(p+Vector3(-.44*side,0,.084),title,w-1.42,.59,ink)
	var tip := p+Vector3((w*.5-.24)*side,0,.085)
	sign_rect(tip-Vector3.RIGHT*side*.44,Vector3(.66,.116,.026),ink)
	m.tri(tip,tip+Vector3(-side*.38,.29,0),tip+Vector3(-side*.38,-.29,0),ink)

# Zeichen 625. Use real arrowheads rather than angle brackets in a label.
func bend(d: float,p: Vector3,side: int,count:=3) -> void:
	m.tile = M.PAINT
	if m.classic:
		var foot := sign_base()
		if foot.y < -3:
			# A bracket ties the sign to the slab above the lower road.
			var edge := Vector3(-side*(course.width(d)*.5+.08),-.12*Y,0)
			var end: Vector3 = m.transform.affine_inverse()*(course.frame(d)*edge)
			foot.y = -.12
			var lip := Vector3.UP*.19
			m.quad(foot,end,end+lip,foot+lip,STEEL)
		var height := p.y-.21-foot.y
		m.cylinder(foot+Vector3.UP*height*.5,.074,height,STEEL,6)
		p.z += .06
	else:
		m.cylinder(Vector3.UP*(p.y*.5-.42),.074,p.y+.42,STEEL,6)
	sign_rect(p,Vector3(1.02*count+.14,1.36,.083),Color("f7f6f2"))
	for j in count:
		var tip := p+Vector3((j-.5*(count-1))*1.02+.4*side,0,.05)
		for s: int in SIDES:
			var end := tip+Vector3(-.45*side,.66*s,0)
			var thick := Vector3.RIGHT*.38*side
			m.quad(tip,end,end-thick,tip-thick,Color("be2026"))

# Zeichen 123, roadworks. Draw the shovel and spoil as a single silhouette.
func roadworks() -> void:
	m.tile = M.PAINT
	m.cylinder(Vector3.UP*1.41,.084,4.14,STEEL,7)
	var p := Vector3(0,3.54,.12)
	for i in 2:
		var w := 1.53 if i==0 else 1.14
		var q := p+Vector3.BACK*(.044*i)
		m.tri(q+Vector3(-w,-.58*w,0),q+Vector3(w,-.58*w,0),q+Vector3.UP*1.15*w,Color("c62129") if not i else Color.WHITE)
	p.z += .11
	sign_disc(p+Vector3(-.04,.46,0),.122,.05,INK,12)
	var hip := p+Vector3(.33,-.03,0)
	sign_bar(hip,p+Vector3(.08,.27,0),.18,INK)
	sign_bar(hip,p+Vector3(.57,-.49,0),.11,INK)
	sign_bar(hip,p+Vector3(.05,-.49,0),.11,INK)
	sign_bar(p+Vector3(.07,.24,0),p+Vector3(-.19,.02,0),.085,INK)
	sign_bar(p+Vector3(-.6,-.4,0),p+Vector3(.29,.29,0),.057,INK)
	m.tri(p+Vector3(-.85,-.54,0),p+Vector3(-.59,-.3,0),p+Vector3(-.26,-.54,0),INK)
