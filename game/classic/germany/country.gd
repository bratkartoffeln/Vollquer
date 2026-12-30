extends "workshop.gd"
## Farm machinery, timber handling, the drawbridge and rockfall.
const Cattle = preload("cattle.gd")

func build() -> void:
	_farm()
	_loader()
	_bridge()
	_rockfall()

func _farm() -> void:
	preload("hens.gd").build(station("Birds",2462,3))
	var rig := station("Tanker",2270,preload("farm_drive.gd").PERIOD,2)
	preload("tanker.gd").build(rig)
	lamp(rig,Vector3(course.width(2270)*0.5+0.9,2,4.2))
	var pool := Model.new()
	pool.cylinder(Vector3.ZERO,2.1,0.04,Color("5f5023"),11,-1,Basis.from_scale(Vector3(1,1,1.68)))
	for i in 12:
		pool.cylinder(Vector3(cos(i*2.7)*1.95,0.02,sin(i*2.7)*3.2),0.28+i%3*0.12,0.035,Color("75662c"),6)
	pool.node(rig,"Slurry")
	var herd := station("Herd",2490,Cattle.PERIOD,1.5)
	lamp(herd,Vector3(course.width(2490)*0.5+0.7,2,5))
	for i in 4:
		Cattle.build(herd,i)
	var reaper := station("Tedder",2690,4)
	# Keep both wheels outside the guardrail while the tines sweep the lane.
	var x: float = course.width(2690)*0.5+2.7
	var hub := Model.new()
	# Twin chassis legs beneath a bevel drive, drawbar and transport wheels.
	hub.box(Vector3.UP*.81,Vector3(2.62,.21,.36),IRON)
	hub.cylinder(Vector3.UP, .54,.42,GREEN,12,.37)
	hub.cylinder(Vector3.UP*.94,.135,.52,STEEL,9)
	hub.beam(Vector3(0,.84,0),Vector3(0,.53,-1.31),.16,GREEN)
	hub.cylinder(Vector3(0,.55,-1.37),.16,.11,IRON,9)
	for side: int in [-1,1]:
		wheel(hub,Vector3(side*1.34,.66,0),.66,INK,RED)
		hub.beam(Vector3(side*1.12,.78,0),Vector3(0,.59,-1.07),.135,GREEN)
		hub.box(Vector3(1.34*side,1.37,0),Vector3(.51,.084,1.26),GREEN)
		hub.box(Vector3(1.34*side,1.35,.67),Vector3(.38,.14,.08),RED)
	hub.node(reaper,"Hub",Transform3D(Basis.IDENTITY,Vector3(x,0,0)))
	var tine := Model.new()
	tine.cylinder(Vector3.ZERO,.71,.31,RED,12,.44)
	tine.cylinder(Vector3.UP*.21,.19,.12,STEEL,10)
	for i in 4:
		var rot := Basis(Vector3.UP,PI*i/2)
		tine.bar(rot*Vector3.RIGHT*.46,rot*Vector3.RIGHT*5.7,.11,RED)
		tine.bar(rot*Vector3.RIGHT*.58,rot*Vector3(2.54,.02,.49),.079,STEEL)
		tine.bar(rot*Vector3(2.54,.02,.49),rot*Vector3.RIGHT*2.7,.071,STEEL)
		for j in 7:
			var p := rot*Vector3.RIGHT*(2.82+0.46*j)
			var knee := p+rot*Vector3(0,-.71,.19)
			tine.bar(p,knee,.052,GOLD,5)
			tine.bar(knee,knee+rot*Vector3(.039,-.23,-.14),.043,STEEL,5)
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
	var rig := station("Loader",course.LOADER,preload("log_loader.gd").PERIOD,1.42)
	var lamps := Model.new()
	var reverse := Model.new()
	var hazards := Model.new()
	var fork := Model.new()
	var claw := Model.new()
	var body := Model.new()
	var ochre := Color("ce9332")
	# The loader faces -X. Keep the two axle frames separate at the
	# steering joint and carry the timber on a pair of curved grapples.
	body.box(Vector3(0,1.1,0),Vector3(3.9,.51,1.23),IRON)
	body.cylinder(Vector3(0,1.22,0),.43,.78,STEEL,10)
	body.box(Vector3(1.33,1.42,0),Vector3(2.58,.72,1.94),ochre)
	body.box(Vector3(1.73,1.96,0),Vector3(1.68,.64,1.87),ochre,Basis(Vector3.BACK,-.13))
	body.box(Vector3(2.57,1.76,0),Vector3(.12,.58,1.6),INK)
	body.cylinder(Vector3(1.18,2.71,-.6),.11,1.29,IRON,9)
	body.box(Vector3(-.44,1.81,0),Vector3(2,.25,1.99),ochre)
	glass(body,Vector3(-.37,2.72,0),Vector3(1.64,1.61,1.79))
	body.box(Vector3(-.37,3.57,0),Vector3(1.94,.15,2.09),ochre)
	body.cylinder(Vector3(.23,3.78,0),.138,.29,ORANGE.darkened(.42),8)
	for s: int in [-1,1]:
		for x: float in [-1.65,1.65]:
			body.box(Vector3(x,1.88,1.08*s),Vector3(1.52,.1,.76),ochre)
		for j in 3:
			body.box(Vector3(0,.51+j*.31,1.03*s),Vector3(.64,.06,.34),IRON)
			body.box(Vector3(1.68+.21*j,1.99,.949*s),Vector3(.101,.32,.034),INK)
		body.box(Vector3(2.64,1.77,.68*s),Vector3(.1,.18,.22),CREAM)
		reverse.box(Vector3(2.71,1.77,.68*s),Vector3(.05,.18,.22),Model.glow(BULB))
		for lens in preload("log_loader.gd").INDICATORS:
			var p := Vector3(lens.x,lens.y,lens.z*s)
			body.box(p,Vector3(.11,.16,.18),ORANGE.darkened(.35))
			hazards.box(p,Vector3(.13,.18,.2),Model.glow(ORANGE))
		body.box(Vector3(2.62,1.62,.91*s),Vector3(.09,.17,.22),RED)
		body.box(Vector3(-1.3,3.52,.82*s),Vector3(.12,.16,.28),CREAM)
		body.beam(Vector3(-1,1.77,.72*s),Vector3(-3.43,.88,.72*s),.27,ochre)
		body.bar(Vector3(-1.36,1.09,.52*s),Vector3(-2.39,1.21,.52*s),.147,IRON)
		body.bar(Vector3(-2.39,1.21,.52*s),Vector3(-3.37,1.37,.52*s),.078,STEEL)
		lamps.box(Vector3(2.68,1.62,.91*s),Vector3(.04,.18,.23),Model.glow(RED))
		lamps.box(Vector3(-1.37,3.52,.82*s),Vector3(.04,.17,.29),Model.glow(BULB))
		body.beam(Vector3(-3.42,.25,s),Vector3(-3.42,1.85,s),.16,STEEL)
		fork.beam(Vector3(-3.42,.84,s),Vector3(-4.91,.84,s),.13,IRON)
		fork.beam(Vector3(-3.43,.89,s),Vector3(-3.37,2.07,s),.186,IRON)
		claw.beam(Vector3(0,0,s),Vector3(-.82,.28,s),.14,IRON)
		claw.beam(Vector3(-.82,.28,s),Vector3(-1.31,-.26,s),.109,IRON)
	var machine := body.node(rig,"Machine")
	for x: float in [-1.65,1.65]:
		var wheels := Model.new()
		var p := Vector3.ZERO
		wheels.cylinder(p,.89,.58,INK,16,-1,FACE)
		wheels.cylinder(p,.49,.63,ochre,12,-1,FACE)
		wheels.cylinder(p,.23,.69,IRON,10,-1,FACE)
		for k in 16:
			var rot := Basis(Vector3.BACK,TAU*k/16)
			wheels.box(p+rot.y*.886,Vector3(.19,.073,.57),Color("393836"),rot)
		var axle := "Front" if x<0 else "Rear"
		var wheel := wheels.node(machine,axle+"1")
		wheel.position = Vector3(x,.89,1.08)
		var other := wheel.duplicate() as MeshInstance3D
		other.name = axle+"-1"
		other.position.z = -1.08
		machine.add_child(other)
	lamps.node(machine,"Lights")
	reverse.node(machine,"Reverse")
	hazards.node(machine,"Hazards")
	var beacon := Model.new()
	beacon.cylinder(Vector3.ZERO,.15,.31,Model.glow(ORANGE),10)
	beacon.node(machine,"Beacon").position = Vector3(.23,3.78,0)
	var carriage := fork.node(machine,"Fork")
	claw.node(carriage,"Claw").position = Vector3(-3.37,2.07,0)
	var timber := Model.new()
	timber.tile = Model.BARK
	for j in 3:
		var p := Vector3(-.38+.76*(j%2)+.38*(j/2),.66*(j/2),0)
		timber.cylinder(p,.38,4.52,WOOD,12,-1,FACE)
		timber.cylinder(p,.31,4.55,OAK,12,-1,FACE)
	const Loader = preload("log_loader.gd")
	var bundle := timber.node(carriage,"Timber")
	bundle.position = Loader.LOAD
	var rack := Model.new()
	for side in [-1,1]:
		rack.tile = Model.PAINT
		var pile := MeshInstance3D.new()
		pile.mesh = bundle.mesh
		pile.name = "Delivered" if side<0 else "Supply"
		pile.position.y = Loader.LOAD.y-Loader.LOWER
		rig.add_child(pile)
		for z in [-1.62,1.62]:
			rack.box(Vector3(side*22.2,.09,z),Vector3(4.5,.28,.19),WOOD)
			rack.box(Vector3(side*24.32,.56,z),Vector3(.19,1.32,.19),IRON)
		# Sheltered feed rollers at the outer end of each timber rack.
		rack.tile = Model.STEEL
		for i in 8:
			rack.cylinder(Vector3(side*(20.46+i*.52),.12,0),.108,3.06,STEEL,8,-1,FACE)
		rack.tile = Model.BOARDS
		for z in [-2.55,2.55]:
			rack.box(Vector3(side*23.58,1.14,z),Vector3(2.94,2.28,.15),WOOD)
		rack.box(Vector3(side*25.03,1.14,0),Vector3(.14,2.28,5.25),WOOD)
		rack.tile = Model.ROOF
		rack.box(Vector3(side*23.48,2.37,0),Vector3(3.48,.21,5.67),IRON)
		rack.tile = Model.BARK
		for row in 3:
			for i in 3-row:
				var p := Vector3(side*(21.7+i*.86+row*.43),.42+row*.74,5.5)
				rack.cylinder(p,.43,4.76,WOOD,10,-1,FACE)
				rack.cylinder(p,.36,4.78,OAK,10,-1,FACE)
	rack.node(rig,"Cradles")
	lamp(rig,Vector3(6.42,1.91,7.2))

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
