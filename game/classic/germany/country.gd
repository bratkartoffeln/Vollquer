extends "workshop.gd"
## Farm machinery, cuckoo clock and the mechanical defences of Vollquerstein.

func build() -> void:
	_farm()
	_clock()
	_bridge()
	_catapult()
	_armour()
	_knights()

static func cow_body(cow: Model, hide_colour: Color) -> void:
	cow.box(Vector3(0,1.37,0),Vector3(2.84,1.46,1.24),CREAM)
	cow.cylinder(Vector3(-0.61,1.63,0),0.66,1.29,hide_colour,7,-1,FACE)
	cow.cylinder(Vector3(0.63,1.31,0),0.38,1.29,hide_colour,6,-1,FACE)
	cow.box(Vector3(1.44,1.94,0),Vector3(1.07,1.14,1.24),hide_colour)
	cow.box(Vector3(2,1.66,0),Vector3(0.46,0.6,1.3),Color("ef978e"))
	cow.bar(Vector3(-1.32,1.85,0),Vector3(-1.7,0.92,0),0.077,hide_colour)
	cow.cylinder(Vector3(1.28,1.12,0),0.29,0.42,GOLD,8,0.17)
	for hand: int in [-1,1]:
		cow.cylinder(Vector3(1.24,2.62,hand*0.54),0.21,0.74,CREAM,6,0)
		cow.box(Vector3(1.61,2.17,hand*0.6),Vector3(0.51,0.56,0.34),Color.WHITE)
		cow.box(Vector3(1.68,2.17,hand*0.76),Vector3(0.17,0.23,0.1),INK)
		cow.box(Vector3(2.24,1.67,hand*0.37),Vector3(0.06,0.15,0.16),INK)
		for end: int in [-1,1]:
			cow.cylinder(Vector3(end,0.39,hand*0.44),0.16,0.8,CREAM,6)
			cow.cylinder(Vector3(end,0.11,hand*0.44),0.19,0.22,INK,6)

func _farm() -> void:
	preload("hens.gd").build(station("Birds",2462,3))
	var rig := station("Tanker",2270,14,2)
	var model := Model.new()
	# Nose points towards the arriving drivers. Drawbar and tanker extend
	# back along -Z. The discharge pipe passes over the centre of the trail.
	model.box(Vector3(0,1.25,1),Vector3(2.5,1.28,5),GREEN)
	model.box(Vector3(0,1.87,2.4),Vector3(2.27,0.83,2.35),GREEN)
	model.box(Vector3(0,1.67,3.63),Vector3(1.7,1,0.13),IRON)
	glass(model,Vector3(0,2.85,0),Vector3(2.51,2,2.22))
	model.cylinder(Vector3(0.86,3.19,1.65),0.17,2.11,IRON,8)
	model.cylinder(Vector3(-0.74,4.16,0),0.24,0.42,Model.glow(ORANGE),8)
	for side: int in [-1,1]:
		wheel(model,Vector3(side*1.52,1.37,-0.73),1.37,INK,RED)
		wheel(model,Vector3(side*1.12,0.71,2.7),0.71,INK,RED)
		wheel(model,Vector3(side*1.44,0.87,-6.7),0.87,INK,RED)
		model.box(Vector3(side*0.76,1.86,3.77),Vector3(0.43,0.3,0.14),Model.glow(BULB))
	model.bar(Vector3(0,1,-1.5),Vector3(0,1,-5),0.26,IRON)
	model.cylinder(Vector3(0,2,-6.35),1.49,5.8,STEEL,14,-1,FACE)
	for z in [-4,-8]:
		model.cylinder(Vector3(0,2,z),1.55,0.22,GREEN,14,-1,FACE)
	model.bar(Vector3(0,1.5,-9),Vector3(0,0.44,-10.3),0.25,IRON)
	model.node(rig,"Tractor")
	lamp(rig,Vector3(course.width(2270)*0.5+0.9,2,4.2))
	var pool := Model.new()
	pool.cylinder(Vector3.ZERO,2.1,0.04,Color("5f5023"),11,-1,Basis.from_scale(Vector3(1,1,1.68)))
	for i in 12:
		pool.cylinder(Vector3(cos(i*2.7)*1.95,0.02,sin(i*2.7)*3.2),0.28+i%3*0.12,0.035,Color("75662c"),6)
	pool.node(rig,"Slurry")
	var herd := station("Herd",2490,12,1.5)
	lamp(herd,Vector3(course.width(2490)*0.5+0.7,2,5))
	for i in 4:
		var cow := Model.new()
		var hide_colour := INK if i%2 else WOOD
		cow_body(cow,hide_colour)
		var body := cow.node(herd,"Cow%d"%i)
		var startle := Model.new()
		for side: int in [-1,1]:
			startle.cylinder(Vector3(1.69,2.24,side*0.78),0.42,0.22,Color.WHITE,10,-1,FACE)
			startle.cylinder(Vector3(1.79,2.28,side*0.91),0.18,0.09,INK,8,-1,FACE)
			startle.cylinder(Vector3(1.55,3.54,side*0.46),0.11,0.72,GOLD,6,0.18)
			startle.cylinder(Vector3(1.55,2.96,side*0.46),0.13,0.23,GOLD,6)
		startle.node(body,"Startled").hide()
	var reaper := station("Tedder",2690,4)
	# Keep both wheels outside the guardrail while the tines sweep the lane.
	var x: float = course.width(2690)*0.5+2.7
	var hub := Model.new()
	hub.cylinder(Vector3.UP*0.83,1.6,2.1,GREEN,10)
	for side: int in [-1,1]:
		wheel(hub,Vector3(side*1.34,0.81,0),0.81,INK,RED)
	hub.node(reaper,"Hub",Transform3D(Basis.IDENTITY,Vector3(x,0,0)))
	var tine := Model.new()
	for i in 4:
		var rot := Basis(Vector3.UP,PI*i/2)
		tine.bar(Vector3.ZERO,rot*Vector3.RIGHT*5.7,0.16,RED)
		for j in 7:
			var p := rot*Vector3.RIGHT*(2.82+0.46*j)
			tine.bar(p,p+Vector3.DOWN*0.94,0.084,GOLD,4)
	tine.node(reaper,"Rotor",Transform3D(Basis.IDENTITY,Vector3(x,1.31,0)))
	var bale := station("Hay",2865,9,1.2)
	var hay := Model.new()
	hay.tile = Model.STRAW
	hay.cylinder(Vector3.ZERO,1.39,2.35,GOLD,12)
	hay.tile = Model.PAINT
	for side: int in [-1,1]:
		hay.cylinder(Vector3.UP*side*0.71,1.42,0.12,WOOD,12)
	hay.node(bale,"Bale")
	lamp(bale,Vector3(course.width(2865)*0.5+0.9,1.9,3))

func _clock() -> void:
	var rig := station("Clock",3232,6,1)
	var base := pivot(rig,"House",Vector3(course.width(3232)*0.5+1.6,0,0),Basis(Vector3.UP,-PI/2))
	var house := Model.new()
	house.tile = Model.PLASTER
	house.box(Vector3(0,4.6,-7.42),Vector3(24,18,14),CREAM)
	house.tri(Vector3(-12,13.6,-0.42),Vector3(12,13.6,-0.42),Vector3(0,23.5,-0.42),CREAM)
	house.tile = Model.BOARDS
	# The approach sees the side elevation before it sees the cuckoo.
	# A second face and a little gallery are visible from that angle.
	for side: int in [-1,1]:
		var x := 12.06*side
		for i in 4:
			house.box(Vector3(x,5.6,-i*4.44-0.8),Vector3(0.5,15.88,0.44),WOOD)
		for i in 3:
			house.box(Vector3(x,0.5+i*4.51,-7.42),Vector3(0.4,0.38,14.4),WOOD)
			var pane := Vector3(x,2.77,-3.02-i*4.4)
			house.box(pane,Vector3(0.58,2.91,2.86),WOOD)
			house.box(pane+Vector3.RIGHT*side*0.19,Vector3(0.38,2.55,2.56),Model.glow(GOLD))
			house.box(pane+Vector3.RIGHT*side*0.42,Vector3(0.16,2.61,0.24),WOOD)
			house.box(pane+Vector3.RIGHT*side*0.42,Vector3(0.16,0.21,2.66),WOOD)
		for end: int in [-1,1]:
			var a := Vector3(x,5.22,-7.42+end*2.35)
			house.beam(a,a+Vector3(0,4.14,end*3.88),0.33,WOOD)
			house.beam(a+Vector3.UP*4.14,a+Vector3.BACK*end*3.88,0.33,WOOD)
		house.box(Vector3(x,1.11,-7.42),Vector3(2.84,0.36,14.33),OAK)
		house.box(Vector3(x+1.23*side,2.28,-7.42),Vector3(0.27,0.28,14.33),WOOD)
		for j in 17:
			house.box(Vector3(x+1.24*side,1.66,-0.56-j*0.86),Vector3(0.23,1.24,0.27),WOOD)
			house.cylinder(Vector3(x+1.24*side,2.61,-0.56-j*0.86),0.39,0.44,RED if j%2 else GREEN,6)
	var side_clock := pivot(base,"Gallery",Vector3(12.54,8.52,-7.42),Basis(Vector3.UP,PI/2))
	var face := Model.new()
	face.cylinder(Vector3.ZERO,3.54,1.16,WOOD,28,-1,FACE)
	face.cylinder(Vector3.ZERO,3.25,1.25,CREAM,28,-1,FACE)
	for i in 12:
		var rot := Basis(Vector3.BACK,TAU*i/12)
		face.box(rot*Vector3(0,2.68,0.72),Vector3(0.32,0.83,0.19),INK,rot)
	face.box(Vector3(0,-3.94,0),Vector3(10.98,1.46,0.6),RED)
	face.label(Vector3(0,-3.94,0.32),"KUCKUCK!",9.56,1.04,CREAM)
	face.node(side_clock,"Dial")
	for i in 2:
		var hand := Model.new()
		hand.bar(Vector3.DOWN*0.55,Vector3.UP*(1.55+i*0.78),0.18,RED if i else INK)
		hand.cylinder(Vector3.ZERO,0.36,0.14,GOLD,10,-1,FACE)
		hand.node(side_clock,"Hand%d"%i,Transform3D(Basis.IDENTITY,Vector3.BACK*(0.78+0.15*i)))
	for row in 4:
		house.box(Vector3(0,row*4.4,-0.29),Vector3(24,0.37,0.32),WOOD)
	for side: int in [-1,1]:
		for i in 3:
			house.box(Vector3(side*(4+i*3.86),6.42,-0.18),Vector3(0.42,14,0.46),WOOD)
		for i in 2:
			house.bar(Vector3(side*4,4.4+i*4.4,0),Vector3(side*7.9,8.8+i*4.4,0),0.23,WOOD,4)
			var window := Vector3(side*9.68,6.6+i*4.4,0)
			house.box(window,Vector3(2.61,3.3,0.33),WOOD)
			house.box(window+Vector3.BACK*0.18,Vector3(2.24,2.93,0.32),Model.glow(GOLD))
			house.box(window+Vector3.BACK*0.41,Vector3(0.2,3.13,0.19),WOOD)
			house.box(window+Vector3.BACK*0.41,Vector3(2.35,0.21,0.19),WOOD)
			for j in 7:
				house.cylinder(window+Vector3(j*0.4-1.22,-1.28,0.68),0.33,0.41,RED if j%2 else GREEN,6)
		house.tile = Model.ROOF
		house.box(Vector3(side*7,18.43,-6.91),Vector3(18.9,1.24,21),Color("792e1d"),Basis(Vector3.BACK,-side*0.68))
		house.tile = Model.BOARDS
		for i in 8:
			house.bar(Vector3(side*(1.3+i*1.8),22-i*1.47,2),Vector3(side*(1.3+i*1.8),22-i*1.47,3.67),0.28,WOOD)
	house.box(Vector3(0,2,-0.27),Vector3(4.4,4.4,0.25),INK)
	house.box(Vector3(0,5.12,0),Vector3(18.91,1.66,0.41),WOOD)
	house.label(Vector3(0,5.12,0.25),"KUCKUCK IM ANFLUG!",17.6,1.21,CREAM)
	var dial := Vector3(0,11.44,0.35)
	house.tile = Model.PAINT
	house.cylinder(dial,5.42,1.14,WOOD,32,-1,FACE)
	house.cylinder(dial,4.71,1.25,CREAM,32,-1,FACE)
	ring(house,dial+Vector3.BACK*0.64,4.88,0.2,GOLD,32)
	for i in 12:
		var rot := Basis(Vector3.BACK,TAU*i/12)
		house.box(dial+rot*Vector3(0,3.96,0.69),Vector3(0.47,1.08,0.13),INK,rot)
	house.node(base,"BlackForestHouse")
	for i in 2:
		var hand := Model.new()
		var r := 2.45+i
		hand.bar(Vector3.DOWN*0.73,Vector3.UP*r,0.21-0.05*i,RED if i else INK)
		hand.cylinder(Vector3.ZERO,0.46,0.14,GOLD,10,-1,FACE)
		hand.node(base,"Hand%d"%i,Transform3D(Basis.IDENTITY,dial+Vector3.BACK*(0.78+0.15*i)))
		var side := 2*i-1
		var gear := Model.new()
		ring(gear,Vector3.ZERO,1.55,0.33,GOLD,12)
		for j in 12:
			var rot := Basis(Vector3.BACK,j*PI/6)
			gear.box(rot*Vector3.UP*1.87,Vector3(0.42,0.61,0.43),OAK,rot)
			if not j%2:
				gear.bar(Vector3.ZERO,rot*Vector3.UP*1.56,0.18,GOLD)
		gear.node(base,"Gear%d"%i,Transform3D(Basis.IDENTITY,Vector3(side*7.24,15.2,0.68)))
		var door := Model.new()
		door.tile = Model.BOARDS
		door.box(Vector3(-side*1.08,0,0),Vector3(2.14,4.1,0.26),RED)
		door.bar(Vector3(0,-1.88,0.18),Vector3(-side*2,1.88,0.18),0.14,GOLD,5)
		door.node(base,"Door%d"%i,Transform3D(Basis.IDENTITY,Vector3(side*2.17,2.03,0.03)))
	var pendulum := Model.new()
	pendulum.bar(Vector3.ZERO,Vector3.DOWN*3.8,0.11,OAK)
	pendulum.cylinder(Vector3.DOWN*3.8,0.95,0.47,GOLD,12,-1,FACE)
	pendulum.node(base,"Pendulum",Transform3D(Basis.IDENTITY,Vector3(6,5.51,0.8)))
	var bird := Model.new()
	bird.bar(Vector3(0,-1.01,-16),Vector3(0,-1.01,0),0.26,OAK)
	bird.cylinder(Vector3.ZERO,1.09,2.42,Color("aa5123"),10,0.77,FACE)
	bird.cylinder(Vector3(0,0.82,0.73),0.92,1.39,Color("a03c18"),10,0.51)
	bird.cylinder(Vector3(0,0.73,1.91),0.56,1.63,GOLD,8,0,FACE)
	for side: int in [-1,1]:
		bird.cylinder(Vector3(side,0,0),0.78,1.31,CREAM,8,0.39,FACE)
		bird.cylinder(Vector3(side*0.72,1.03,1),0.37,0.28,Color.WHITE,10,-1,AXLE)
		bird.cylinder(Vector3(side*0.83,1.06,1.09),0.21,0.19,INK,8,-1,AXLE)
		bird.bar(Vector3(0,0,-0.83),Vector3(side*0.64,0.7,-2.36),0.39,WOOD)
	bird.node(base,"Bird")
	lamp(rig,Vector3(course.width(3232)*0.5+0.81,2.27,8))

func _bridge() -> void:
	var rig := station("Bridge",4136,10,2)
	var hw: float = course.width(4136)*0.5
	var bridge := Model.new()
	bridge.tile = Model.BOARDS
	for i in 12:
		bridge.box(Vector3(0,-0.24,-i-0.5),Vector3(2*hw,0.48,1),OAK if i%2 else Color("b97639"))
	var hinge := Model.new()
	for side: int in [-1,1]:
		bridge.box(Vector3(side*hw,0,-6),Vector3(0.52,1.36,12.3),WOOD)
		hinge.box(Vector3(side*hw,3,-12.37),Vector3(1.12,9.12,1.42),WOOD)
		hinge.cylinder(Vector3(side*hw,6.88,-12),0.84,1.28,IRON,10,-1,AXLE)
		bridge.bar(Vector3(side*hw,0.4,-11.92),Vector3(side*hw,6.88,-12),0.16,IRON)
		for i in 6:
			bridge.cylinder(Vector3(side*hw,0.7,-1-2*i),0.22,0.11,STEEL,6)
	bridge.box(Vector3(0,-1.64,-11.83),Vector3(2*hw,3.28,0.29),WOOD)
	bridge.node(rig,"Deck")
	hinge.node(rig,"Winches")
	lamp(rig,Vector3(hw,5.4,-11.54))
	var gate := station("Portcullis",4180,8,1.5)
	hw = course.width(4180)*0.5
	var grid := Model.new()
	var n := ceili(hw)
	for i in range(-n,n+1):
		grid.box(Vector3(i,3.85,0),Vector3(0.26,6.75,0.26),IRON)
		grid.cylinder(Vector3(i,0.36,0),0.02,0.72,STEEL,5,0.29)
	for i in 4:
		grid.box(Vector3(0,1+i*1.66,0),Vector3(hw*2+1,0.27,0.3),IRON)
	grid.node(gate,"Grid")
	lamp(gate,Vector3(hw+0.27,3,1.42))

func _catapult() -> void:
	var rig := station("Catapult",4425,9,1.5)
	var base := pivot(rig,"Base",Vector3(-course.width(4425)*0.5-6,0,0))
	var model := Model.new()
	model.tile = Model.BOARDS
	for side: int in [-1,1]:
		model.box(Vector3(0,1,side*1.44),Vector3(9,0.8,0.67),WOOD)
		for end: int in [-1,1]:
			model.bar(Vector3(end*3,1.38,side*1.44),Vector3(0,4,side*1.44),0.32,OAK,5)
			model.cylinder(Vector3(end*3,1,side*1.87),1.1,0.52,WOOD,10,-1,FACE)
	model.bar(Vector3(0,4.1,-2),Vector3(0,4.1,2),0.45,STEEL)
	model.node(base,"Frame")
	var arm := Model.new()
	arm.box(Vector3(-2,0,0),Vector3(10,0.58,0.59),OAK)
	arm.box(Vector3(2.6,0,0),Vector3(1.7,1.6,2.3),IRON)
	arm.cylinder(Vector3(-6,0.56,0),1.27,1.13,WOOD,10,1.72)
	arm.node(base,"Spoon",Transform3D(Basis.IDENTITY,Vector3.UP*4.1))
	var wurst := Model.new()
	sausage(wurst,Vector3.ZERO,3.48)
	wurst.node(rig,"Bratwurst")
	shadow(rig,3.6,0.32)

func _armour() -> void:
	var rig := station("Armour",4458,8.5)
	rig.position += rig.basis.x*(course.width(4458)*0.5+3.1)
	rig.rotate_y(-0.49)
	var legs := Model.new()
	legs.cylinder(Vector3.DOWN*0.56,1.39,1.34,IRON,9)
	var mail := Model.new()
	mail.cylinder(Vector3.ZERO,0.65,1.57,STEEL,8,1.1)
	mail.cylinder(Vector3.DOWN*0.56,0.8,0.26,INK,9)
	mail.box(Vector3(0,-0.56,0.8),Vector3(0.5,0.35,0.14),GOLD)
	mail.box(Vector3(0,0.27,0.94),Vector3(0.18,0.81,0.16),RED)
	mail.box(Vector3(0,0.4,0.96),Vector3(0.71,0.18,0.16),RED)
	mail.node(rig,"Chest")
	var helm := Model.new()
	helm.cylinder(Vector3.ZERO,0.69,1.26,STEEL,10)
	helm.cylinder(Vector3.UP*0.64,0.7,0.31,IRON,10,0.19)
	helm.box(Vector3(0,0.13,0.6),Vector3(1.12,0.3,0.24),INK)
	for side: int in [-1,1]:
		helm.box(Vector3(0.22*side,0.13,0.74),Vector3(0.17,0.23,0.07),Color.WHITE)
		helm.cylinder(Vector3(0.21*side,1.19,0),0.29,1.09,RED,6,0.17,Basis(Vector3.BACK,-0.53*side))
		legs.cylinder(Vector3(0.48*side,1,0),0.38,1.81,IRON,8)
		legs.cylinder(Vector3(0.48*side,0.86,0),0.45,0.43,STEEL,8)
		legs.box(Vector3(0.48*side,0.36,0.25),Vector3(0.86,0.49,1.32),STEEL)
		var arm := Model.new()
		arm.cylinder(Vector3.ZERO,0.33,1.69,IRON,8)
		arm.cylinder(Vector3.UP*0.67,0.54,0.63,STEEL,8,0.32)
		arm.cylinder(Vector3.DOWN*0.64,0.41,0.34,GOLD,8)
		arm.node(rig,"Arm%d"%side)
	legs.node(rig,"Legs")
	helm.node(rig,"Helmet")

func _knights() -> void:
	var rig := station("Knights",4560,4.5)
	for i in 2:
		var side := 2*i-1
		var base := pivot(rig,"Knight%d"%i,Vector3((course.width(4560)*0.5+0.78)*side,0,0))
		var model := Model.new()
		var tint := RED if i else BLUE
		model.cylinder(Vector3.UP*0.44,1.8,1.21,WOOD,12)
		model.cylinder(Vector3.UP*1.84,0.87,1.89,tint,8,0.69)
		model.cylinder(Vector3.UP*3.12,0.85,1.05,STEEL,8,0.62)
		model.box(Vector3(0,3.23,0.76),Vector3(1.45,0.32,0.24),INK)
		model.cylinder(Vector3(-0.31,4.03,0),0.33,1.26,tint,6,0.15,Basis(Vector3.BACK,0.49))
		model.bar(Vector3(0,2.42,0),Vector3(0.8,2.12,0.52),0.29,OAK)
		model.cylinder(Vector3(-0.74,2.07,0.8),1.02,0.19,GOLD,8,-1,FACE)
		model.cylinder(Vector3(-0.74,2.07,0.89),0.84,0.18,tint,8,-1,FACE)
		model.bar(Vector3(0.81,2.07,-1.29),Vector3(0.81,1.75,5.81),0.19,WOOD)
		for j in 7:
			model.cylinder(Vector3(0.81,1.99-0.034*j,j*0.71),0.22,0.37,CREAM if j%2 else tint,8,-1,FACE)
		model.cylinder(Vector3(0.81,1.74,5.89),0.41,1.32,STEEL,7,0,FACE)
		model.node(base,"Armour")
