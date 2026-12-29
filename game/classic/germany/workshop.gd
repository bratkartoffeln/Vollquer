extends RefCounted
## Geometry shared by the rides. Each moving joint gets a mesh in its own
## pivot space. Buildings and stationary supports are batched per attraction.
const Model = preload("model.gd")
const RED := Color("d8332c")
const ORANGE := Color("f37c25")
const GOLD := Color("ffbf30")
const CREAM := Color("ffecb9")
const BLUE := Color("1478ba")
const NAVY := Color("244165")
const GREEN := Color("427f35")
const GLASS := Color("5596ab")
const IRON := Color("414553")
const STEEL := Color("8fa4a8")
const INK := Color("27212b")
const WOOD := Color("7e4221")
const OAK := Color("c88847")
const SKIN := Color("f6ae6e")
const BULB := Color("fff89b")
const AXLE := Basis(Vector3.BACK,PI/2)
const FACE := Basis(Vector3.RIGHT,PI/2)
const HUES := [RED,GOLD,GREEN,BLUE,ORANGE,Color("d8548d")]
const SIGNS := ["ERHEBLICHE MÄNGEL","FAHRZEUG ZU LAUT","ÖLVERLUST","PLAKETTE VERWEIGERT",
	"PLAKETTE ERTEILT","WIEDERVORFÜHRUNG","WIE SIND SIE HIERHERGEKOMMEN?"]
var root: Node3D
var course

func _init(parent: Node3D, layout) -> void:
	root = parent
	course = layout

static func pivot(parent: Node3D, title: String, p := Vector3.ZERO, rot := Basis.IDENTITY) -> Node3D:
	var joint := Node3D.new()
	joint.name = title
	joint.transform = Transform3D(rot,p)
	parent.add_child(joint)
	return joint

func station(title: String, d: float, period: float, warning := 0.0, branch := 0) -> Node3D:
	var rig := pivot(root,title)
	rig.transform = course.frame(d,branch)
	rig.position.y /= Model.Y
	rig.set_meta("period",period)
	rig.set_meta("warning",warning)
	rig.set_meta("width",course.width(d,branch))
	return rig

static func lamp(parent: Node3D, p: Vector3, color := ORANGE) -> void:
	var model := Model.new()
	var stand := Model.new()
	# Duplicate reflectors on the two outer posts of a gate.
	for sign_x: int in [-1,1]:
		var point := Vector3(p.x*sign_x,p.y,p.z)
		stand.bar(point,point-Vector3.UP*(p.y+2.1),0.11,IRON,5)
		stand.cylinder(point,0.24,0.44,RED,8,0.19)
		stand.cylinder(point-Vector3.UP*0.32,0.34,0.21,IRON,8)
		model.cylinder(point,0.28,0.48,Model.glow(color),8,0.21)
		model.cylinder(point+Vector3.UP*0.25,0.15,0.09,Model.glow(BULB),8)
	stand.node(parent,"Posts")
	model.node(parent,"Warning")

static func ring(model: Model, p: Vector3, r: float, tube: float, color: Color, sides := 16,
		rot := Basis.IDENTITY) -> void:
	for i in sides:
		var a := Vector3.RIGHT.rotated(Vector3.BACK,TAU*i/sides)
		var b := Vector3.RIGHT.rotated(Vector3.BACK,TAU*(i+1)/sides)
		model.bar(p+rot*a*r,p+rot*b*r,tube,color,5)

static func wheel(model: Model, p: Vector3, r: float, tyre := INK, rim := STEEL) -> void:
	model.cylinder(p,r,r*0.61,tyre,12,-1,AXLE)
	model.cylinder(p,r*0.62,r*0.66,rim,10,-1,AXLE)
	model.cylinder(p,r*0.26,r*0.7,IRON,8,-1,AXLE)

static func barrel(model: Model, p: Vector3, size: float, color := OAK) -> void:
	for sign_y: int in [-1,1]:
		model.cylinder(p+Vector3.UP*(sign_y*size*0.29),size*(0.46 if sign_y<0 else 0.56),
			size*0.58,color,12,size*(0.46 if sign_y>0 else 0.56))
		model.cylinder(p+Vector3.UP*(sign_y*size*0.4),size*0.53,size*0.10,IRON,12)
	model.cylinder(p,0.58*size,0.075*size,IRON,12)

static func sausage(model: Model, p: Vector3, size: float) -> void:
	# A curved sausage with grill stripes and a zigzag of mustard.
	var last := p+Vector3(-1,0,0)*size
	var last_dot := last+Vector3.UP*0.21*size
	for i in range(1,9):
		var x := i*0.25-1.0
		var point := p+Vector3(x,0.35*(1.0-x*x),0)*size
		model.bar(last,point,size*0.22,Color("b4411f"),9)
		model.bar(last.lerp(point,0.09),last.lerp(point,0.24),size*0.227,Color("673123"))
		var dot := point+Vector3(0,0.21,0.085 if i%2 else -0.085)*size
		model.bar(last_dot,dot,size*0.045,GOLD)
		last = point
		last_dot = dot
	for sign_x: int in [-1,1]:
		model.cylinder(p+Vector3(sign_x,0,0)*size,0.21*size,0.08*size,ORANGE,8,-1,AXLE)

static func person(model: Model, p: Vector3, shirt: Color) -> void:
	model.cylinder(p+Vector3.UP*0.65,0.32,0.62,shirt,6,0.25)
	model.box(p+Vector3.UP*1.14,Vector3(0.42,0.43,0.4),SKIN)
	model.cylinder(p+Vector3.UP*1.38,0.34,0.16,WOOD,8,0.25)
	for side: int in [-1,1]:
		model.bar(p+Vector3(side*0.23,0.85,0),p+Vector3(side*0.45,0.72,0.38),0.105,SKIN)
		model.box(p+Vector3(side*0.115,1.15,0.20),Vector3(0.065,0.08,0.05),INK)
		model.bar(p+Vector3(side*0.17,0.38,0),p+Vector3(side*0.17,0.08,0.5),0.13,NAVY)

static func shadow(parent: Node3D, radius: float, z_scale := 1.0) -> void:
	var model := Model.new()
	model.cylinder(Vector3.ZERO,radius,0.025,Color("473c32"),12,-1,
		Basis.from_scale(Vector3(1,1,z_scale)))
	model.node(parent,"Shadow",Transform3D(Basis.IDENTITY,Vector3.UP*0.05))

static func glass(model: Model, p: Vector3, size: Vector3) -> void:
	model.box(p,size,GLASS)
	# Body-coloured posts leave the rear glass readable from the chase view.
	for side: int in [-1,1]:
		for end: int in [-1,1]:
			var corner := Vector3(size.x*side*0.48,0,size.z*end*0.48)
			model.box(p+corner,Vector3(0.13,size.y+0.04,0.15),IRON)
	model.box(p+Vector3.UP*size.y*0.51,Vector3(size.x+0.2,0.1,size.z+0.2),CREAM)

static func truck(model: Model, p: Vector3, style: int, color: Color) -> void:
	var half := [2.4,5.3,3.8][style] as float
	model.box(p+Vector3.UP*0.61,Vector3(2.4,0.48,2*half),IRON)
	model.box(p+Vector3.UP*1.01,Vector3(2.51,0.62,2*half),color)
	for side: int in [-1,1]:
		wheel(model,p+Vector3(1.13*side,0.54,half-1.16),0.54)
		wheel(model,p+Vector3(1.13*side,0.54,-half+1.16),0.54)
		model.box(p+Vector3(0.81*side,1.12,half),Vector3(0.5,0.31,0.09),Model.glow(BULB))
		model.box(p+Vector3(0.91*side,0.9,-half),Vector3(0.4,0.29,0.1),Model.glow(RED))
	if style==0:
		glass(model,p+Vector3(0,1.73,-0.26),Vector3(2.18,0.81,2.66))
		return
	var back := 2*half-2.45
	glass(model,p+Vector3(0,2.09,half-1.28),Vector3(2.41,1.55,2.23))
	model.box(p+Vector3(0,2.55,-1.23),Vector3(2.56,2.55,back),CREAM)
	model.box(p+Vector3(0,1.79,-1.23),Vector3(2.59,0.4,back),color)
	for side: int in [-1,1]:
		if style==1:
			wheel(model,p+Vector3(1.13*side,0.54,-half+2.35),0.54)
			model.label(p+Vector3(side*1.31,2.82,-1.23),"BLITZ EXPRESS",6.4,0.95,RED,Basis(Vector3.UP,side*PI/2))
		else:
			model.box(p+Vector3(1.28*side,2.81,-1.23),Vector3(0.08,0.85,3.03),GLASS)
			model.box(p+Vector3(0.64*side,4.14,-1.43),Vector3(1.12,0.7,3.09),BLUE if side<0 else RED)
