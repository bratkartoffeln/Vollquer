extends "workshop.gd"
## Farm machinery, timber handling, the drawbridge and rockfall.

func build() -> void:
	_farm()
	_loader()
	_bridge()
	_rockfall()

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

func _loader() -> void:
	var rig := station("Loader",3232,12,1)
	var body := Model.new()
	var ochre := Color("ce9332")
	body.box(Vector3(0,1.21,0),Vector3(5.3,1.02,2.52),ochre)
	body.box(Vector3(1.37,2,0),Vector3(2.62,.92,2.36),ochre)
	glass(body,Vector3(-.44,2.7,0),Vector3(1.9,1.95,2.18))
	body.box(Vector3(-.44,3.7,0),Vector3(2.17,.17,2.36),IRON)
	body.cylinder(Vector3(-.44,3.92,0),.18,.27,Model.glow(ORANGE),8)
	for s in [-1,1]:
		for x in [-1.65,1.65]:
			var p := Vector3(x,.89,1.18*s)
			body.cylinder(p,.96,.58,INK,12,-1,FACE)
			body.cylinder(p,.54,.64,ochre,9,-1,FACE)
		body.beam(Vector3(-1,1.49,s),Vector3(-3.43,.88,s),.22,ochre)
		body.beam(Vector3(-3.42,.84,s),Vector3(-4.91,.84,s),.13,IRON)
	body.tile = Model.BARK
	for j in 3:
		var p := Vector3(-3.74-.73*(j%2)-.35*(j/2),1.25+.61*(j/2),0)
		body.cylinder(p,.38,4.52,WOOD,9,-1,FACE)
		body.cylinder(p,.31,4.55,OAK,9,-1,FACE)
	body.node(rig,"Machine")
	lamp(rig,Vector3(5.94,1.91,6))

func _rockfall() -> void:
	var rig := station("Rockfall",4718,9,1.5)
	var stone := Model.new()
	stone.tile = Model.ROCK
	stone.cylinder(Vector3.DOWN*.4,.66,1.12,Color("857b74"),7,1.03)
	stone.cylinder(Vector3.UP*.56,1.03,.82,Color("938879"),7,.46)
	stone.node(rig,"Boulder")
	shadow(rig,1.2)
	lamp(rig,Vector3(-6.48,2,8))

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
