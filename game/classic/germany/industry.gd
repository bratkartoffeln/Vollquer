extends "workshop.gd"
## Valley railway, mill machinery and the two-sided assembly line.

func build() -> void:
	_train()
	_mill()
	_factory()

const Rail = preload("railway.gd")

const PORCELAIN := Color("eaebe7")
const STRIPE := Color("c31f28")
const WINDSCREEN := Color("192836")
const SKIRT := Color("495663")

func _train() -> void:
	var rig := station("Railway",5200,10)
	var line := Rail.route(course)
	rig.set_meta("rail_path",Rail.track(line,false))
	rig.set_meta("return_path",Rail.track(line,true))
	rig.set_meta("rail_sound",preload("whistle.gd").sample())
	var unit := pivot(rig,"ICE")
	unit.transform = rig.transform.affine_inverse()
	for j in Rail.CARS+1:
		var cab := j==0 or j==Rail.CARS
		var coach := Model.new()
		if j==Rail.CARS:
			coach.transform.basis = Basis(Vector3.UP,PI)
		_body(coach,cab)
		if cab:
			_nose(coach,j==0)
		else:
			_roof(coach,j==2)
		var car := coach.node(unit,("Cab" if cab else "Coach")+str(j))
		if j:
			var joint := Model.new()
			joint.box(Vector3.ZERO,Vector3(1,2.68,1.81),Color("373b3e"))
			joint.node(car,"Gangway")
	for i in range(1,Rail.FLEET*2):
		var other := unit.duplicate()
		other.name = "ICE%d"%i
		rig.add_child(other)

# A continuous section, from the undertray through the waist stripe and
# window band to the rolled roof. Stripes occupy separate faces.
const SECTION := [
	Vector2(.49,1.23),Vector2(.94,1.45),Vector2(1.46,1.5),Vector2(1.75,1.51),
	Vector2(2.07,1.52),Vector2(3.12,1.5),Vector2(3.52,1.42),Vector2(3.87,1.14),
	Vector2(3.98,.83),Vector2(4.01,0)
]

static func _slice(x: float,side: int,width := 1.0,top := 4.01,lift := .49) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for p: Vector2 in SECTION:
		ring.append(Vector3(x,lerpf(lift,top,(p.x-.49)/3.52),side*width*p.y))
	return ring

static func _panels(m: Model,a: PackedVector3Array,b: PackedVector3Array,window: Color,
		striped := true) -> void:
	for i in SECTION.size()-1:
		var tint := PORCELAIN
		if i==0:
			tint = SKIRT
		elif i==2 and striped:
			tint = STRIPE
		elif i==4:
			tint = window
		m.tile = Model.GLASS if tint==WINDSCREEN else Model.PAINT
		m.quad(a[i],b[i],b[i+1],a[i+1],tint)

func _body(m: Model,cab: bool) -> void:
	var start := -Rail.HALF
	var end := .28 if cab else Rail.HALF
	var windows := 2 if cab else 7
	for side: int in [-1,1]:
		var first := _slice(start,side)
		var last := _slice(end,side)
		var x := start+1.66
		_panels(m,first,_slice(x,side),PORCELAIN)
		# Recessed door and a narrow, upright pane in the vestibule.
		var rot := Basis(Vector3.RIGHT,-.01*side)
		m.box(Vector3(start+.9,2.15,side*1.52),Vector3(1.1,2.67,.054),SKIRT,rot)
		m.box(Vector3(start+.9,2.15,side*1.555),Vector3(1.03,2.58,.04),PORCELAIN,rot)
		m.box(Vector3(start+.9,1.605,side*1.585),Vector3(1.03,.29,.03),STRIPE)
		m.box(Vector3(start+.9,2.61,side*1.585),Vector3(.58,.93,.04),WINDSCREEN)
		m.box(Vector3(start+.9,.792,side*1.502),Vector3(1.13,.089,.29),STEEL)
		m.box(Vector3(start+1.36,2,side*1.587),Vector3(.05,.46,.057),SKIRT)
		m.cylinder(Vector3(start+1.35,2.37,side*1.586),.047,.048,GREEN,8,-1,FACE)
		var pitch := (end-x-(2.56 if cab else .38))/windows
		for i in windows:
			_panels(m,_slice(x,side),_slice(x+.12,side),Color("353e45"))
			_panels(m,_slice(x+.12,side),_slice(x+pitch,side),WINDSCREEN)
			x += pitch
		_panels(m,_slice(x,side),last,PORCELAIN)
		for i in SECTION.size()-1:
			m.tri(first[i],first[i+1],Vector3(start,2,0),SKIRT)
			if not cab:
				m.tri(last[i],last[i+1],Vector3(end,2,0),SKIRT)
		for bogie: int in [-1,1]:
			var x0 := bogie*Rail.BOGIE
			m.box(Vector3(x0,.62,side*.73),Vector3(2.28,.45,.82),IRON)
			for axle: int in [-1,1]:
				m.cylinder(Vector3(x0+.78*axle,.435,side*Rail.GAUGE),.435,.22,INK,10,-1,FACE)
	m.box(Vector3(0,.62,0),Vector3(7.84,.5,2.45),SKIRT)
	m.quad(Vector3(start,.49,-1.23),Vector3(start,.49,1.23),Vector3(end,.49,1.23),Vector3(end,.49,-1.23),SKIRT)

# Taper both width and height in sections. The dark front panes follow
# the changing camber of the nose instead of sitting on a vertical wall.
func _nose(m: Model,leading: bool) -> void:
	for side: int in [-1,1]:
		var a := _slice(.28,side)
		for shape: Vector4 in [Vector4(1.3,1,3.98,.49),Vector4(2.27,.99,3.76,.49),
				Vector4(3.45,.943,3.22,.49),Vector4(4.57,.865,2.5,.51),
				Vector4(5.73,.707,2.02,.58),Vector4(6.52,.46,1.77,.67),Vector4(Rail.HALF,.23,1.5,.89)]:
			var b := _slice(shape.x,side,shape.y,shape.z,shape.w)
			m.tile = Model.PAINT
			m.quad(a[0],b[0],Vector3(b[0].x,b[0].y,0),Vector3(a[0].x,a[0].y,0),SKIRT)
			if shape.x<2.3:
				_panels(m,a,b,WINDSCREEN)
			else:
				for i in SECTION.size()-1:
					var glass := shape.x<3.5 and i>=5 or shape.x<4.6 and i>=7
					m.tile = Model.GLASS if glass else Model.PAINT
					var tint := WINDSCREEN if glass else (SKIRT if i==0 else PORCELAIN)
					if i==2 and shape.x<5.8:
						tint = STRIPE
					m.quad(a[i],b[i],b[i+1],a[i+1],tint)
			a = b
		m.tile = Model.PAINT
		for i in SECTION.size()-1:
			m.tri(a[i],a[i+1],Vector3(Rail.HALF,1.18,0),PORCELAIN)
		var p := Vector3(6.04,1.47,side*.985)
		var r := Basis(Vector3.UP,side*.56)*Basis(Vector3.BACK,-.24)
		m.box(p,Vector3(.96,.27,.11),WINDSCREEN,r)
		m.box(p+r.z*side*.066,Vector3(.73,.14,.045),Model.glow(Color("fffbe5") if leading else RED),r)
		m.label(Vector3(-1.01,2.61,1.55*side),"ICE",2.05,.72,Color("7b8488"),Basis(Vector3.UP,0 if side==1 else PI))

func _roof(m: Model,power: bool) -> void:
	m.tile = Model.STEEL
	m.box(Vector3(-2.32,4.05,0),Vector3(4.13,.19,1.74),STEEL)
	for x in [-3.35,-1.34]:
		m.cylinder(Vector3(x,4.16,0),.68,.09,SKIRT,12)
		for j in range(-3,4):
			var length := 2*sqrt(.68*.68-pow(j*.169,2))
			m.box(Vector3(x+j*.169,4.211,0),Vector3(.049,.022,length),STEEL)
		m.cylinder(Vector3(x,4.23,0),.17,.063,IRON,8)
	if power:
		for side: int in [-1,1]:
			m.cylinder(Vector3(3.3,4.21,.48*side),.116,.41,STRIPE,8)
			m.bar(Vector3(3.3,4.41,side*.48),Vector3(1.95,5,side*.48),.075,IRON)
			m.bar(Vector3(1.95,5,side*.48),Vector3(3.35,Rail.WIRE-.12,side*.48),.065,IRON)
		m.box(Vector3(3.35,Rail.WIRE-.1,0),Vector3(.32,.09,1.75),IRON)

func _mill() -> void:
	var rig := station("Waterwheel",5200,7.8)
	rig.position.y = 21.3
	rig.position -= rig.basis.x*21
	var model := Model.new()
	model.tile = Model.BOARDS
	for side: int in [-1,1]:
		for end: int in [-1,1]:
			model.bar(Vector3(2.22*side,-8,3.56*end),Vector3(2.22*side,0,0),0.48,WOOD)
	model.bar(Vector3(3.9,0,0),Vector3(-3.9,0,0),0.74,OAK,10)
	model.node(rig,"Trestles")
	var rim := Model.new()
	rim.tile = Model.BOARDS
	for side: int in [-1,1]:
		ring(rim,Vector3.RIGHT*side*1.56,5.88,0.46,WOOD,20,Basis(Vector3.UP,PI/2))
	for j in 20:
		var rot := Basis(Vector3.RIGHT,TAU*j/20)
		rim.box(rot*Vector3.UP*6.53,Vector3(3.54,1.51,0.31),OAK,rot)
		if not j%2:
			for side: int in [-1,1]:
				var p := Vector3.RIGHT*1.56*side
				rim.bar(p,p+rot*Vector3.UP*5.96,0.28,OAK,6)
	rim.node(rig,"Rotor")
	var splash := Model.new()
	for i in 15:
		splash.bar(Vector3(cos(i*2.7)*1.76,0,i%5*0.5),Vector3(cos(i*2.7)*1.93,i%4*0.56+0.5,i%5*0.8),0.21,Color("bbeefa"),4)
	splash.node(rig,"Spray")
	var crane := station("Grapple",5270,11,2)
	var pier := Model.new()
	# The moving bundle is over ten metres long. Place the support legs
	# beyond each end, clear of the cargo even with the crane parked.
	var oxide := Color("bd772e")
	for side: int in [-1,1]:
		var x: float = side*(course.width(5270)*0.5+3.46)
		for end: int in [-1,1]:
			pier.box(Vector3(x,5.96,6.12*end),Vector3(.71,11.93,.69),oxide)
			pier.beam(Vector3(x,8.47,6.12*end),Vector3(x,11.81,2.14*end),.36,IRON)
		pier.box(Vector3(x,11.97,0),Vector3(.83,.64,13.07),oxide)
	pier.box(Vector3(0,12,0),Vector3(20.21,.56,.71),oxide)
	pier.box(Vector3(0,12.39,0),Vector3(20.21,.19,.81),IRON)
	pier.node(crane,"Beam")
	var load := Model.new()
	load.tile = Model.BARK
	for i in 3:
		load.cylinder(Vector3((i-1)*1.3,0,0),.65,10.38,WOOD,10,-1,FACE)
		load.cylinder(Vector3((i-1)*1.3,0,0),.53,10.42,OAK,10,-1,FACE)
	load.tile = Model.STEEL
	for side: int in [-1,1]:
		for end: int in [-1,1]:
			load.bar(Vector3(end*0.15,2,side*3),Vector3(end*2.21,0.43,side*3),0.22,ORANGE)
			load.bar(Vector3(end*2.21,0.43,side*3),Vector3(end*1.5,-0.76,side*3),0.21,IRON)
		load.bar(Vector3(0,2,side*3),Vector3(0,5,0),0.19,IRON)
	load.node(crane,"Load")
	var cable := Model.new()
	cable.bar(Vector3.DOWN*0.5,Vector3.UP*0.5,0.11,IRON)
	cable.node(crane,"Cable")
	shadow(crane,2.14,2.68)
	lamp(crane,Vector3(course.width(5270)*0.5+1.24,3.54,6.18))
	const Driftwood = preload("driftwood.gd")
	var crossing := station("Logs",5356,Driftwood.PERIOD,1.2)
	Driftwood.build(crossing)
	lamp(crossing,Vector3(course.width(5356)*0.5+1,2.63,6))

func _roller_bed(model: Model,line: Vector3) -> void:
	model.box(line+Vector3.UP*1.14,Vector3(3.21,.43,58),INK)
	for side: int in [-1,1]:
		var rail := line+Vector3.RIGHT*side*1.62
		model.box(rail+Vector3.UP*1.45,Vector3(.17,.61,58),IRON)
		model.box(rail+Vector3.UP*1.77,Vector3(.19,.064,58),GOLD)
		for j in 15:
			model.box(rail+Vector3(0,.52,j*4-28),Vector3(.21,1.21,.29),STEEL)
	for j in 72:
		model.cylinder(line+Vector3(0,1.67,j*.8-28.4),.24,3.12,STEEL,8,-1,AXLE)

func _welder(arm: Node3D) -> void:
	var boom := Model.new()
	var joint := Vector3(0,3.27,2.23)
	boom.cylinder(Vector3.UP*.1,.73,.47,ORANGE,12)
	boom.beam(Vector3.UP*.32,joint,.79,ORANGE)
	boom.box(Vector3(0,.28,.67),Vector3(.51,.42,.71),ORANGE)
	boom.bar(Vector3(0,.46,.91),Vector3(0,1.86,1.74),.17,IRON)
	boom.bar(Vector3(0,1.86,1.74),joint,.102,STEEL)
	boom.cylinder(joint,.69,1.14,ORANGE,14,-1,AXLE)
	for side: int in [-1,1]:
		boom.cylinder(joint+Vector3.RIGHT*side*.61,.49,.136,IRON,12,-1,AXLE)
		boom.cylinder(joint+Vector3.RIGHT*side*.69,.28,.071,STEEL,12,-1,AXLE)
	boom.node(arm,"Shoulder")
	# Preserve the animated wrist position and the original contact volume.
	var forearm := Model.new()
	forearm.box(Vector3(0,0,2.12),Vector3(.58,.55,4.16),ORANGE)
	forearm.bar(Vector3(0,.45,0),Vector3(0,.64,1.24),.082,INK)
	forearm.bar(Vector3(0,.64,1.24),Vector3(0,.29,3.95),.082,INK)
	forearm.cylinder(Vector3(0,0,4.15),.41,.84,IRON,12,-1,AXLE)
	forearm.cylinder(Vector3(0,-.62,4.15),.31,.84,ORANGE,10)
	forearm.cylinder(Vector3(0,-1.19,4.15),.12,.36,STEEL,10,.26)
	forearm.node(arm,"Elbow",Transform3D(Basis.IDENTITY,joint))
	var sparks := Model.new()
	for j in 14:
		var p := Vector3(0,-1.37,4.15)
		sparks.bar(p,p+Vector3(cos(j*1.78),sin(j*1.79),sin(j*0.77))*(0.6+j*0.072),0.034,Model.glow(GOLD if j%2 else Color.WHITE),4)
	sparks.node(arm.get_node("Elbow"),"Sparks")

func _factory() -> void:
	var rig := station("Production",5736,5.5,1)
	var model := Model.new()
	model.tile = Model.STEEL
	for side: int in [-1,1]:
		var line := Vector3(9.7*side,0,0)
		_roller_bed(model,line)
		for i in 3:
			var seat := Vector3(side*6.93,0,15-i*15)
			model.cylinder(seat+Vector3.UP*.13,.94,.33,IRON,12)
			model.cylinder(seat+Vector3.UP*1.2,.73,1.89,ORANGE,12,.56)
			model.cylinder(seat+Vector3.UP*2.1,.72,.24,IRON,12)
			_welder(pivot(rig,"Arm%d"%(3*(side+1)/2+i),seat+Vector3.UP*2.26))
		for i in 6:
			var body := Model.new()
			var hue: Color = [Color("717983"),Color("7c423e"),Color("ccd2d3")][i%3] if side==1 else STEEL
			_shell(body,hue)
			body.node(rig,"Chassis%d"%(6*(side+1)/2+i),Transform3D(Basis.IDENTITY,line+Vector3.UP*1.91))
	model.node(rig,"Conveyors")
	lamp(rig,Vector3(6.6,4.5,24))
	for i in 2:
		var booth := station("Wash" if i else "Paint",5837 if i else 5786,4)
		var frame := Model.new()
		var tone := NAVY if i else Color("944c31")
		for side: int in [-1,1]:
			var x := side*6.67
			for z in [-4,0,4]:
				frame.box(Vector3(x,1.97,z),Vector3(.32,4.77,.34),tone)
				frame.box(Vector3(x,4.32,z),Vector3(.44,.16,.46),STEEL)
				frame.box(Vector3(x-side*.21,3.54,z),Vector3(.17,.57,.29),Model.glow(BULB))
			frame.box(Vector3(x,3.84,0),Vector3(.23,.24,8.52),tone)
			frame.box(Vector3(x,2.13,0),Vector3(.16,.14,8.45),IRON)
			if i:
				var brush := Model.new()
				for j in 9:
					brush.cylinder(Vector3.UP*(.33+j*.51),1.81,.51,NAVY if j%3 else STEEL,14)
				for k in 18:
					var rot := Basis(Vector3.UP,k*TAU/18)
					brush.box(rot*Vector3(1.73,2.37,0),Vector3(.41,4.38,.16),Color("53748c"),rot)
				brush.node(booth,"Brush%d"%side,Transform3D(Basis.IDENTITY,Vector3(side*4.76,0,2)))
			for z in ([-4,0] if i else [-4,0,4]):
				var nozzle := Vector3(side*6.12,2.76,z)
				frame.cylinder(nozzle,.166,1.0,IRON,9,-1,AXLE)
				frame.cylinder(nozzle-Vector3.RIGHT*side*.48,.139,.17,STEEL,9,.096,AXLE)
				frame.bar(nozzle+Vector3.RIGHT*side*.31,Vector3(side*6.46,2.16,z),.082,IRON)
		frame.node(booth,"SidePosts")
		preload("mist.gd").new().build(booth,i==1)
	var inspection := station("Inspection",5860,2.6)
	var sign := Model.new()
	for side: int in [-1,1]:
		sign.box(Vector3(11.9+side*2.9,1.57,0),Vector3(.2,5.47,.21),STEEL)
	sign.box(Vector3(11.9,4.22,0),Vector3(9.7,1.89,.32),NAVY)
	sign.box(Vector3(11.9,4.22,.19),Vector3(9.32,1.58,.13),INK)
	sign.node(inspection,"Frame")
	for i in SIGNS.size():
		var text := Model.new()
		text.label(Vector3(11.9,4.22,.29),SIGNS[i],8.87,.82,Model.glow(GREEN if i==SIGNS.size()-1 else GOLD))
		text.node(inspection,"Message%d"%i)

# Untrimmed, unglazed bodyshells in different stages of paint.
static func _shell(m: Model,hue: Color) -> void:
	var profile := [Vector3(.72,.71,-2.14),Vector3(.95,.83,-1.92),Vector3(.97,.87,-1.09),
		Vector3(.98,.86,1.32),Vector3(.89,.73,1.96),Vector3(.68,.57,2.24)]
	for i in range(1,profile.size()):
		var a: Vector3 = profile[i-1]
		var b: Vector3 = profile[i]
		var ax := a
		var bx := b
		var ax2 := Vector3(-a.x,a.y,a.z)
		var bx2 := Vector3(-b.x,b.y,b.z)
		var left := Vector3(ax.x-.08,.09,a.z)
		var right := Vector3(bx.x-.08,.09,b.z)
		m.quad(ax,bx,right,left,hue)
		m.quad(ax2,bx2,Vector3(-right.x,.09,b.z),Vector3(-left.x,.09,a.z),hue)
		m.quad(ax,ax2,bx2,bx,IRON if i==3 else hue)
		if i==1 or i==profile.size()-1:
			var end := ax if i==1 else bx
			m.quad(end,Vector3(-end.x,end.y,end.z),Vector3(-end.x,.09,end.z),Vector3(end.x,.09,end.z),hue)
	for side: int in [-1,1]:
		m.beam(Vector3(side*.89,.84,-1.74),Vector3(side*.724,1.54,-1.03),.108,hue)
		m.beam(Vector3(side*.95,.85,-.19),Vector3(side*.724,1.54,-.19),.082,hue)
		m.beam(Vector3(side*.91,.84,1.27),Vector3(side*.724,1.54,.48),.094,hue)
		m.box(Vector3(side*.896,.21,0),Vector3(.077,.16,3.76),hue.darkened(.17))
		for z: float in [-1.36,1.39]:
			var center := Vector3(side*.978,.21,z)
			for j in 8:
				var a := Vector3.UP.rotated(Vector3.RIGHT,PI*(j/8.-.5))
				var b := Vector3.UP.rotated(Vector3.RIGHT,PI*((j+1)/8.-.5))
				m.tri(center,center+a*.439,center+b*.439,INK)
				m.quad(center+a*.439,center+a*.475,center+b*.475,center+b*.439,hue.lightened(.084))
	m.box(Vector3(0,1.54,-.27),Vector3(1.53,.1,1.58),hue)
