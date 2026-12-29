extends "workshop.gd"
## Valley railway, mill machinery and the two-sided assembly line.

func build() -> void:
	_train()
	_mill()
	_factory()

const Rail = preload("railway.gd")

func _train() -> void:
	var rig := station("Railway",5200,11)
	var line := Rail.route(course)
	rig.set_meta("rail_path",line)
	var set_root := pivot(rig,"Freight")
	set_root.transform = rig.transform.affine_inverse()
	var train := pivot(set_root,"Train")
	var loco := Model.new()
	loco.tile = Model.STEEL
	loco.box(Vector3(0,1.43,0),Vector3(11.9,0.62,3.47),RED)
	loco.cylinder(Vector3(1,3,0),1.46,7.98,INK,16,-1,AXLE)
	for x in [-2,1.5,4]:
		loco.cylinder(Vector3(x,3,0),1.57,0.28,GOLD,14,-1,AXLE)
	loco.cylinder(Vector3(3.41,4.76,0),0.56,1.44,INK,10,0.78)
	loco.cylinder(Vector3(3.41,5.51,0),0.96,0.34,IRON,10)
	loco.cylinder(Vector3(5.05,3,0),0.83,0.41,STEEL,10,-1,AXLE)
	loco.cylinder(Vector3(5.29,3,0),0.66,0.17,Model.glow(BULB),10,-1,AXLE)
	loco.box(Vector3(-4.1,2.38,0),Vector3(3.58,2.32,3.82),GREEN)
	glass(loco,Vector3(-4.1,4.3,0),Vector3(3.58,1.64,3.82))
	loco.box(Vector3(-4.1,5.25,0),Vector3(4.1,.29,4.25),IRON)
	loco.box(Vector3(-4.1,5.54,0),Vector3(1.3,.33,2.4),INK)
	loco.box(Vector3(-4.1,5.72,0),Vector3(1.52,.13,2.62),STEEL)
	for side: int in [-1,1]:
		for x in [-5.8,-4.1,-2.4]:
			loco.box(Vector3(x,4.3,1.91*side),Vector3(.17,1.62,.12),GREEN)
		loco.bar(Vector3(-5.4,1,1.3*side),Vector3(-6.48,1,1.3*side),0.32,IRON)
		loco.label(Vector3(-4.1,2.7,1.93*side),"BB 287",2.84,0.82,CREAM,Basis(Vector3.UP,0 if side>0 else PI))
		loco.bar(Vector3(-2.2,3.54,1.56*side),Vector3(4.23,3.54,1.56*side),.08,STEEL)
		loco.cylinder(Vector3(5.43,1.92,1.21*side),.31,.41,Model.glow(BULB),8,-1,AXLE)
	loco.cylinder(Vector3(.58,4.57,0),.63,.88,GOLD,12)
	loco.cylinder(Vector3(.58,5.04,0),.74,.22,INK,12)
	loco.node(train,"Engine")
	var crank := Model.new()
	for i in 8:
		var r := Vector3.RIGHT.rotated(Vector3.BACK,PI*i/4)
		crank.bar(r*0.13,r*0.92,0.1,RED)
	ring(crank,Vector3.ZERO,0.9,0.12,RED,12)
	crank.cylinder(Vector3.ZERO,0.25,0.43,GOLD,8,-1,FACE)
	var wheel_mesh := crank.node(train,"Wheel0")
	for i in 8:
		var part := wheel_mesh if not i else wheel_mesh.duplicate() as MeshInstance3D
		if i:
			part.name = "Wheel%d"%i
			train.add_child(part)
		part.position = Vector3((i%4-1.5)*2.65,1,Rail.GAUGE if i<4 else -Rail.GAUGE)
	var rod := Model.new()
	for side: int in [-1,1]:
		rod.bar(Vector3(-4,0,side*1.78),Vector3(4,0,side*1.78),0.17,STEEL)
		for i in 4:
			rod.cylinder(Vector3((i-1.5)*2.65,0,side*1.79),0.24,0.46,GOLD,8,-1,FACE)
	rod.node(train,"Coupling")
	var cloud := Model.new()
	for j in 6:
		var offset := Vector3(cos(j*2.7),sin(j*3.1),sin(j*2.7))*0.56
		cloud.cylinder(offset,0.91,1.21,Color("d4d0c6"),6,0.44,Basis(Vector3.BACK,j*1.07))
	var smoke := cloud.node(train,"Steam0")
	for j in range(1,10):
		var puff := smoke.duplicate()
		puff.name = "Steam%d"%j
		train.add_child(puff)

	# Each wagon has its own bogie chord. Couplers span the clearance
	# between the corners of adjacent timber racks in the valley bend.
	for i in Rail.CARS:
		var wagon := Model.new()
		wagon.tile = Model.STEEL
		wagon.box(Vector3(0,1.46,0),Vector3(9.86,.42,3.31),IRON)
		wagon.box(Vector3.UP*1.23,Vector3(12.72,.26,.31),INK)
		wagon.tile = Model.BOARDS
		wagon.box(Vector3(0,2.46,0),Vector3(9.76,1.61,3.93),RED if i%2 else WOOD)
		for j in 3:
			wagon.tile = Model.BARK
			wagon.cylinder(Vector3(0,3.41,-1.25+j*1.25),.61,9.78,WOOD,8,-1,AXLE)
			wagon.tile = Model.BOARDS
			wagon.cylinder(Vector3(0,3.41,-1.25+j*1.25),.49,9.84,OAK,8,-1,AXLE)
		wagon.tile = Model.STEEL
		for end: int in [-1,1]:
			for side: int in [-1,1]:
				wagon.cylinder(Vector3(3.68*end,.73,side*Rail.GAUGE),.74,.34,IRON,10,-1,FACE)
				wagon.box(Vector3(3.16*end,2.81,side*2),Vector3(.17,2.74,.16),STEEL)
			wagon.box(Vector3(3.16*end,4.07,0),Vector3(.17,.18,4.1),STEEL)
			if i==Rail.CARS-1:
				wagon.cylinder(Vector3(-5,1.75,1.42*end),.23,.29,Model.glow(RED),8,-1,AXLE)
		wagon.node(set_root,"Wagon%d"%i)
	for i in range(1,Rail.FLEET):
		var other := set_root.duplicate()
		other.name = "Freight%d"%i
		rig.add_child(other)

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
	for side: int in [-1,1]:
		var x: float = side*(course.width(5270)*0.5+3)
		pier.box(Vector3(x,5.8,0),Vector3(1.37,14,1.66),ORANGE)
		pier.bar(Vector3(x,7,0),Vector3(x-side*3,11.8,0),0.26,IRON)
	pier.box(Vector3(0,12,0),Vector3(23,1.5,1.88),ORANGE)
	pier.label(Vector3(0,12,0.98),"VORSICHT STAMMGÄSTE",14,1.21,INK)
	pier.node(crane,"Beam")
	var load := Model.new()
	load.tile = Model.BARK
	for i in 3:
		load.cylinder(Vector3((i-1)*1.16,0,0),0.81,10.38,WOOD,10,-1,FACE)
		load.cylinder(Vector3((i-1)*1.16,0,0),0.67,10.42,OAK,10,-1,FACE)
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
	lamp(crane,Vector3(course.width(5270)*0.5+1,4.28,1))
	var crossing := station("Logs",5356,7.5,1.2)
	var log_model := Model.new()
	log_model.tile = Model.BARK
	log_model.cylinder(Vector3.ZERO,0.83,6.82,WOOD,10)
	log_model.cylinder(Vector3.ZERO,0.71,6.87,OAK,10)
	log_model.cylinder(Vector3.ZERO,0.51,6.89,WOOD,10)
	log_model.cylinder(Vector3.ZERO,0.47,6.91,OAK,10)
	log_model.node(crossing,"Log")
	lamp(crossing,Vector3(course.width(5356)*0.5+1,2.63,6))

func _factory() -> void:
	var rig := station("Production",5736,5.5,1)
	var model := Model.new()
	model.tile = Model.STEEL
	for side: int in [-1,1]:
		var line := Vector3(9.7*side,0,0)
		model.box(line+Vector3.UP*0.7,Vector3(5,1.52,58),INK)
		for j in 29:
			model.cylinder(line+Vector3(0,1.4,j*2-28),0.48,4.61,STEEL,8,-1,AXLE)
		for i in 3:
			var seat := Vector3(side*6.93,0,15-i*15)
			model.cylinder(seat+Vector3.UP,1.28,2.8,IRON,8)
			var arm := pivot(rig,"Arm%d"%(3*(side+1)/2+i),seat+Vector3.UP*2.26)
			var boom := Model.new()
			boom.box(Vector3(0,1.52,1.16),Vector3(1.41,1.35,4.26),ORANGE,Basis(Vector3.RIGHT,-0.92))
			boom.cylinder(Vector3(0,3.27,2.23),1.04,1.89,IRON,10,-1,AXLE)
			boom.node(arm,"Shoulder")
			var forearm := Model.new()
			forearm.box(Vector3(0,0,2.16),Vector3(0.91,0.94,4.51),ORANGE)
			forearm.bar(Vector3(0,0.56,0),Vector3(0,0.54,4.11),0.17,INK)
			forearm.bar(Vector3(0,0,4.15),Vector3(0,-1.42,4.15),0.47,IRON)
			if side<0 and i==1:
				forearm.cylinder(Vector3(0,-1.32,4.77),0.47,0.92,CREAM,8)
				ring(forearm,Vector3(0,-1.28,5.21),0.32,0.08,CREAM,8,Basis(Vector3.UP,PI/2))
			forearm.node(arm,"Elbow",Transform3D(Basis.IDENTITY,Vector3(0,3.27,2.23)))
			var sparks := Model.new()
			for j in 14:
				var p := Vector3(0,-1.37,4.15)
				sparks.bar(p,p+Vector3(cos(j*1.78),sin(j*1.79),sin(j*0.77))*(0.6+j*0.072),0.034,Model.glow(GOLD if j%2 else Color.WHITE),4)
			sparks.node(arm.get_node("Elbow"),"Sparks")
		for i in 6:
			var body := Model.new()
			var hue: Color = HUES[i] if side==1 else STEEL
			body.box(Vector3(0,0.58,0),Vector3(2.92,0.95,5.51),hue)
			body.box(Vector3(0,1.21,1.83),Vector3(2.87,0.48,1.81),hue)
			for edge: int in [-1,1]:
				body.bar(Vector3(edge*1.22,0.88,1.17),Vector3(edge,2.32,0.47),0.17,hue)
				body.bar(Vector3(edge*1.22,0.88,-1.98),Vector3(edge,2.32,-1),0.17,hue)
			body.box(Vector3(0,2.29,-0.31),Vector3(2.39,0.16,1.86),hue)
			body.node(rig,"Chassis%d"%(6*(side+1)/2+i),Transform3D(Basis.IDENTITY,line+Vector3.UP*1.91))
	model.node(rig,"Conveyors")
	lamp(rig,Vector3(6.6,4.5,24))
	for i in 2:
		var booth := station("Wash" if i else "Paint",5837 if i else 5786,4)
		var frame := Model.new()
		var tone := BLUE if i else ORANGE
		for side: int in [-1,1]:
			frame.box(Vector3(side*6.35,4,0),Vector3(0.91,8.73,12.41),tone)
			frame.box(Vector3(side*5.82,4.7,0),Vector3(0.42,0.29,11.63),Model.glow(BULB))
			if i:
				var brush := Model.new()
				for j in 11:
					brush.cylinder(Vector3.UP*(0.28+j*0.54),1.9,0.54,BLUE if j%2 else CREAM,12)
				for k in 6:
					var rot := Basis(Vector3.UP,k*PI/3)
					brush.box(rot*Vector3(1.74,3,0),Vector3(0.5,5.65,0.38),RED,rot)
				brush.node(booth,"Brush%d"%side,Transform3D(Basis.IDENTITY,Vector3(side*4.76,0,2)))
			else:
				for j in 4:
					frame.cylinder(Vector3(side*5.63,2.76,-4+j*2.7),0.4,0.91,IRON,8,-1,AXLE)
		frame.box(Vector3(0,7.43,0),Vector3(13.71,1.76,12.44),tone)
		frame.label(Vector3(0,7.43,6.24),"BLITZWÄSCHE" if i else "RAUS MIT GRAU",12.53,1.2,Model.glow(CREAM))
		frame.node(booth,"Arch")
		for j in (1 if i else 5):
			var spray := Model.new()
			for k in 45:
				var part := Vector3((5.61-k%9*0.45)*(-1 if k%2 else 1),2.71-k%9*0.22,-4+8*fposmod(k*7.216,1))
				var color: Color = Color("9af8ff") if i else [Color("ff2891"),Color("79ff11"),ORANGE,Color("4acbff"),GOLD][j]
				spray.bar(part,part+Vector3.UP*0.41,0.145,Model.glow(color),4)
			spray.node(booth,"Spray%d"%j)
	var inspection := station("Inspection",5860,2.6)
	var sign := Model.new()
	for side: int in [-1,1]:
		sign.box(Vector3(side*6.51,4,0),Vector3(0.57,8.97,0.67),STEEL)
	sign.box(Vector3(0,7.51,0),Vector3(18,3.21,0.95),BLUE)
	sign.box(Vector3(0,7.51,0.49),Vector3(17.39,2.61,0.17),INK)
	sign.node(inspection,"Frame")
	for i in SIGNS.size():
		var text := Model.new()
		text.label(Vector3(0,7.51,0.62),SIGNS[i],16.87,1.43,Model.glow(GREEN if i==4 else GOLD))
		text.node(inspection,"Message%d"%i)
