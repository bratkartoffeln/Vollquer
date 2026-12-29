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
var verge_width := 0.0

func _init(parent: Node3D,landscape) -> void:
	super(parent,landscape.course)
	land = landscape
	rng.seed = 1988

func batch(title: String) -> void:
	if not m.points.is_empty():
		var model := m.node(root,title)
		if not parked.is_empty():
			model.set_meta("parked",parked)
			parked = []
		# The vertex shader projects scenery around the driver's elevation.
		# Don't let the CPU clip the top of a steep hill ahead.
		model.extra_cull_margin = 18
	m = M.new()

# Keep the cars in their existing mesh batch. The clearance test needs
# their vertex ranges to separate the bodywork from the surrounding lot.
func vehicle(first: int) -> void:
	parked.append([first,m.points.size(),m.transform])

func park(p: Vector3, style: int, color: Color) -> void:
	var pose := m.transform
	if verge_width>0 and p==Vector3.ZERO:
		_parking_bay(style)
	var first := m.points.size()
	Vehicles.park(m,p,style,color)
	vehicle(first)
	m.transform = pose

# Roadside pull-offs follow the grade, with a grass or gravel bank joining
# the adjacent slope. The forecourt and factory lots have their own slabs.
func _parking_bay(style: int) -> void:
	var half := Vector3(1.46,0,2.77)
	var center := Vector3.ZERO
	match style:
		Vehicles.TRUCK: half = Vector3(1.87,0,5.63)
		Vehicles.MOTORHOME: half = Vector3(1.62,0,3.54)
		Vehicles.ROLLER: half = Vector3(2.07,0,4.4)
		Vehicles.MIXER:
			half = Vector3(1.86,0,4.7)
			center.z = -2
	var origin := m.transform
	var a := origin*center
	var dx := origin.basis.x*half.x
	var dz := origin.basis.z*half.z
	var roll := clampf((land.ground(a+dx)-land.ground(a-dx))/(2*Y*half.x),-.055,.055)
	var pitch := clampf((land.ground(a-dz)-land.ground(a+dz))/(2*Y*half.z),-.115,.115)
	m.transform = origin.rotated_local(Vector3.RIGHT,atan(pitch)).rotated_local(Vector3.BACK,atan(roll))
	var height := -INF
	var low := INF
	for x in [-1,0,1]:
		for z in range(-4,5):
			var q := m.transform*(center+Vector3(x*half.x,0,z*half.z*.25))
			var gap: float = (land.ground(q)-q.y)/Y
			height = maxf(height,gap)
			low = minf(low,gap)
	if height-low<.09:
		return
	m.transform.origin.y += Y*(height+.04)
	var grass := Color("637b46") if a.y>90*Y else Color("7b974e")
	var soil := Color("a6977e") if style==Vehicles.TRUCK else grass
	var pavement := Color("978d7b")
	var shoulder := clampf(verge_width-half.x-1,.27,1.87)
	var outer := half+Vector3(shoulder,0,2.25)
	var inverse := m.transform.affine_inverse()
	var corner := Vector3(half.x,0,-half.z)
	m.panel(center-half,center+corner,center+half,center-corner,pavement,M.GRAVEL,Vector2(half.x,half.z)*.42)
	var previous := Vector3.ZERO
	var verge := Vector3.ZERO
	for i in 17:
		var angle := TAU*(i%16)/16
		var radial := Vector3(cos(angle),0,sin(angle))
		radial /= maxf(absf(radial.x),absf(radial.z))
		var p := center+radial*half
		var q := center+radial*outer
		var point := m.transform*q
		point.y = land.ground(point)-.12*Y
		q = inverse*point
		if i:
			m.panel(previous,p,q,verge,pavement,M.GRAVEL,Vector2(.37,.54))
			m.ink[-2] = soil
			m.ink[-1] = soil
		previous = p
		verge = q
	m.tile = M.PAINT

func at(d: float,x := 0.0,angle := 0.0,branch := 0,grounded := true) -> void:
	verge_width = absf(x)-course.width(d,branch)*.5 if grounded else 0
	var pose: Transform3D = course.frame(d,branch)
	pose = pose.translated_local(Vector3.RIGHT*x)
	if grounded:
		pose.origin.y = land.ground(pose.origin)
	m.transform = Transform3D(pose.basis*Basis(Vector3.UP,angle)*Basis.from_scale(Vector3(1,Y,1)),pose.origin)
	m.tile = M.PAINT
	m.size = 3.2

func facing(d: float,side: int,depth: float,branch := 0) -> void:
	at(d,side*(course.width(d,branch)*0.5+depth),-side*PI/2,branch)

func window(p: Vector3,w: float,h: float,shutter := GREEN,flowers := false) -> void:
	m.tile = M.PAINT
	m.box(p,Vector3(w+0.33,h+0.35,0.22),BEAM)
	m.tile = M.WINDOW
	m.box(p+Vector3.BACK*0.124,Vector3(w,h,0.05),Color("507884"))
	m.tile = M.PAINT
	m.box(p+Vector3.BACK*.18,Vector3(0.10,h,0.09),CREAM)
	m.box(p+Vector3.BACK*.18,Vector3(w,0.11,0.09),CREAM)
	for s: int in SIDES:
		m.box(p+Vector3(w*.81*s,0,0.12),Vector3(w*.43,h+0.2,0.16),shutter)
		for y: int in SIDES:
			m.box(p+Vector3(w*.81*s,y*h*.31,0.22),Vector3(w*.44,0.08,0.08),BEAM)
	if flowers:
		flower_box(p+Vector3(0,-h*.5,.42),w+.7)

func flower_box(base: Vector3,w: float) -> void:
	m.tile = M.BOARDS
	m.box(base,Vector3(w,.4,.46),WOOD)
	m.tile = M.FOLIAGE
	m.box(base+Vector3.UP*.24,Vector3(w-.1,.28,.44),GREEN)
	var count := ceili(w/.36)
	for k in count:
		var x := w*((k+.5)/count-.5)
		m.cylinder(base+Vector3(x,.33+.09*(k%2),.18),.17,.23,RED if k%3 else WHITE,5,.23)
	m.tile = M.PAINT

func roof(w: float,depth: float,h: float,rise: float,shade: Color,wall: Color,hip := 0.0) -> void:
	var x := w*.5
	var z := depth*.5
	for s: int in SIDES:
		m.tile = M.PLASTER
		m.tri(Vector3(-x,h,z*s),Vector3(x,h,z*s),Vector3(0,h+rise,(z-hip)*s),wall)
		m.tile = M.ROOF
		var a := Vector3((x+.7)*s,h-.16,z+.66)
		var b := Vector3((x+.7)*s,h-.16,-z-.66)
		var c := Vector3(0,h+rise+.34,-z-.66+hip)
		var q := Vector3(0,h+rise+.34,z+.66-hip)
		m.quad(a,b,c,q,shade)
		m.tile = M.BARK
		m.beam(a,b,.31,BEAM)
		m.beam(a,q,.32,BEAM)
		m.beam(b,c,.32,BEAM)
		if hip:
			m.tile = M.ROOF
			m.tri(Vector3(-x-.7,h-.16,(z+.66)*s),Vector3(x+.7,h-.16,(z+.66)*s),
				Vector3(0,h+rise+.34,(z+.66-hip)*s),shade)
	m.tile = M.PAINT
	m.box(Vector3(0,h+rise+.3,0),Vector3(.32,.33,depth+1.4-hip*2),shade.darkened(.22))

func plaque(p: Vector3,text: String,w: float,h: float,paint := BLUE,letters := WHITE) -> void:
	m.tile = M.PAINT
	m.box(p,Vector3(w+.26,h+.25,.22),CREAM)
	m.box(p+Vector3.BACK*.14,Vector3(w,h,.10),paint)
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
	plaque(Vector3(0,3.64,1.7),text,5.45,1.1,hue)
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
	m.tile = M.STONE
	m.cylinder(Vector3.UP*.38,r,1.32,STONE,16)
	m.cylinder(Vector3.UP*1.1,r+.18,.32,CREAM,16)
	m.tile = M.WATER
	m.cylinder(Vector3.UP*1.24,r-.23,.11,SKY,16)
	m.tile = M.STONE
	m.cylinder(Vector3.UP*2.25,.84,3.8,STONE,10,.56)
	m.cylinder(Vector3.UP*3.71,1.3,.64,STONE,10,2.25)
	for i in 8:
		var v := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/8)
		m.bar(v*.8+Vector3.UP*3.9,v*1.72+Vector3.UP*4.75,.074,SKY)
		m.bar(v*1.72+Vector3.UP*4.75,v*2.55+Vector3.UP*3.33,.092,SKY)
		m.bar(v*2.55+Vector3.UP*3.33,v*2.86+Vector3.UP*1.22,.094,SKY)
	m.tile = M.PAINT
