extends "workshop.gd"
## Motorway traffic and light, breakable street furniture. The steering
## gates remain clear even before the first driver scatters these objects.

func build() -> void:
	_road()
	_town_radar()
	_street()
	_shortcuts()

# Measure across the bend upstream of the police car. Seat the tripod on
# the same pitched parking bay as the car, with the lens facing the gate.
func _town_radar() -> void:
	var gate := station("TownRadar",course.TOWN_RADAR,1)
	var bay := preload("parking.gd").pose(course,900)
	var foot := bay*Vector3(7.6,0,3.8)
	foot.y /= Model.Y
	var offset := gate.transform.inverse()*foot
	var stand := pivot(gate,"Tripod",offset,Basis.looking_at(offset.slide(Vector3.UP)))
	var camera := Model.new()
	camera.tile = Model.STEEL
	for i in 3:
		var leg := Vector3.BACK.rotated(Vector3.UP,i*TAU/3)*.65
		camera.bar(leg+Vector3.DOWN*.09,Vector3.UP*1.21,.061,IRON)
		camera.cylinder(leg,.105,.17,INK,8)
	camera.cylinder(Vector3.UP*1.22,.19,.25,STEEL)
	camera.box(Vector3.UP*1.77,Vector3(1.16,.94,.71),Color("697464"))
	camera.box(Vector3(0,1.77,.36),Vector3(1.04,.76,.05),INK)
	camera.box(Vector3(0,2.25,.12),Vector3(1.22,.07,1.04),IRON)
	for side in [-1,1]:
		var lens := Vector3(side*.265,1.77,.41)
		camera.cylinder(lens,.235,.12,IRON,12,-1,FACE)
		camera.cylinder(lens+Vector3.BACK*.07,.193,.04,Color("971928") if side>0 else GLASS,12,-1,FACE)
	camera.node(stand,"Housing")
	pivot(gate,"Flash",stand.transform*Vector3(.265,1.77,.53)).hide()

func _road() -> void:
	preload("traffic.gd").build(course,station("Traffic",0,1),station("Motorists",0,1),station("Haulage",0,1))
	preload("traffic.gd").bus_route(course,station("LineBus",6512,1))
	const Highway = preload("highway.gd")
	var speed_camera := station("Radar",Highway.RADAR,1)
	var camera_box := Model.new()
	var at := Vector3(course.width(Highway.RADAR)*0.5+0.9,0,0)
	# Galvanised mast, weather hood, separate camera and red flash glass.
	camera_box.tile = Model.STEEL
	camera_box.cylinder(at+Vector3.UP*.43,.21,6.1,STEEL,10)
	camera_box.box(at+Vector3.UP*3.2,Vector3(1.47,2.14,1.22),Color("8b9383"))
	camera_box.box(at+Vector3.UP*4.29,Vector3(1.58,.11,1.52),Color("ced1c8"))
	for i in 2:
		var lens := at+Vector3(0,2.71+i,.64)
		camera_box.box(lens,Vector3(1.26,.91,.095),INK)
		camera_box.cylinder(lens+Vector3.BACK*.06,.39,.14,IRON,16,-1,FACE)
		camera_box.cylinder(lens+Vector3.BACK*.15,.33,.06,Color("801920") if i else Color("182832"),16,-1,FACE)
		camera_box.box(lens+Vector3(0,.44,.17),Vector3(1.3,.063,.43),IRON)
	camera_box.node(speed_camera,"Camera")
	pivot(speed_camera,"Flash",at+Vector3(0,3.71,.89)).hide()
	var rig := station("Excavator",680,7.8)
	rig.position += rig.basis.x*(course.width(680)*0.5+7)
	var digger := Model.new()
	for side: int in [-1,1]:
		# Tapered crawler tracks with return shoes, idlers and lower rollers.
		digger.box(Vector3(side*1.51,.91,0),Vector3(.92,1.42,6.18),IRON)
		for end: int in [-1,1]:
			digger.cylinder(Vector3(side*1.51,.91,3.09*end),.713,.95,INK,12,-1,AXLE)
			for j in 14:
				var p := Vector3(1.51*side,.91+.77*end,-3.01+.46*j)
				digger.box(p,Vector3(1.03,.15,.41),INK)
				digger.box(p+Vector3.UP*end*.085,Vector3(.99,.059,.096),IRON)
		for j in 6:
			wheel(digger,Vector3(side*1.87,0.81,-3+j*1.2),0.63)
	digger.cylinder(Vector3.UP*1.97,1.52,.54,INK,12)
	digger.box(Vector3.UP*2.83,Vector3(4.35,1.38,6.42),GOLD)
	glass(digger,Vector3(0.93,4.72,1.05),Vector3(2.42,2.41,3))
	digger.cylinder(Vector3(0,2.93,-2.66),2.13,1.34,GOLD,16,-1,Basis.from_scale(Vector3(1,1,.43)))
	digger.cylinder(Vector3(-1.48,4.14,-1.69),.147,1.39,IRON,9)
	digger.cylinder(Vector3(.71,6.18,.27),.184,.33,Model.glow(ORANGE),9)
	for i in 7:
		digger.box(Vector3(0,3.54,-2.64+.196*i),Vector3(1.58,.06,.09),IRON)
	for s: int in [-1,1]:
		digger.box(Vector3(1.46*s,2.82,-3.349),Vector3(.51,.25,.13),RED)
		digger.box(Vector3(.93+s*.93,5.79,2.61),Vector3(.36,.23,.18),CREAM)
		digger.bar(Vector3(s*1.87,3.54,-2.39),Vector3(s*1.87,4.25,-2.39),.057,IRON)
		digger.bar(Vector3(s*1.87,4.25,-2.39),Vector3(s*1.87,4.25,-.63),.057,IRON)
		digger.bar(Vector3(s*1.87,4.25,-.63),Vector3(s*1.87,3.54,-.63),.057,IRON)
	digger.node(rig,"Excavator")
	var arm := Model.new()
	arm.beam(Vector3.ZERO,Vector3(0,4.29,1.85),1.02,GOLD)
	arm.beam(Vector3(0,4.12,1.61),Vector3(0,5.62,4.2),.93,GOLD)
	for side: int in [-1,1]:
		arm.bar(Vector3(side*.53,.43,.04),Vector3(side*.53,4.21,1.61),.065,INK)
		arm.bar(Vector3(side*.53,4.21,1.61),Vector3(side*.53,5.62,4.14),.065,INK)
	arm.bar(Vector3(0,-0.87,0),Vector3(0,3.62,3.87),0.29,STEEL)
	arm.cylinder(Vector3(0,5.62,4.2),0.84,1.48,IRON,8,-1,AXLE)
	var main := arm.node(rig,"Boom",Transform3D(Basis.IDENTITY,Vector3(-1,3.14,2.47)))
	var bucket := Model.new()
	bucket.bar(Vector3.ZERO,Vector3(0,-5,2.66),0.55,GOLD)
	bucket.beam(Vector3(0,-5.38,3.29),Vector3(0,-6.14,1.34),.22,IRON)
	var edge := [Vector3(0,-6.14,1.34),Vector3(0,-5.6,1.49),Vector3(0,-4.89,2.52),
			Vector3(0,-4.73,3.34),Vector3(0,-5.38,3.51),Vector3(0,-6.03,2.78)]
	var rim := Vector3.RIGHT*1.38
	for j in range(1,edge.size()):
		var a: Vector3 = edge[j-1]
		var b: Vector3 = edge[j]
		bucket.quad(a-rim,b-rim,b+rim,a+rim,IRON)
		if j>1:
			for side: int in [-1,1]:
				bucket.tri(edge[0]+rim*side,a+rim*side,b+rim*side,STEEL)
	for i in 5:
		bucket.bar(Vector3(i*0.56-1.11,-6.11,1.42),Vector3(i*0.56-1.11,-6.52,0.77),0.15,STEEL)
	bucket.node(main,"Bucket",Transform3D(Basis.IDENTITY,Vector3(0,5.62,4.2)))
	var barricade := Model.new()
	barricade.box(Vector3.UP*0.13,Vector3(1.08,0.26,0.85),IRON)
	barricade.box(Vector3.UP*1.3,Vector3(0.71,2.21,0.19),CREAM)
	for i in 4:
		barricade.box(Vector3.UP*(0.62+0.49*i),Vector3(0.74,0.24,0.22),RED,Basis(Vector3.BACK,-0.41))
	var beam := Model.new()
	beam.cylinder(Vector3.UP*2.71,0.34,0.38,Model.glow(GOLD),8,-1,FACE)
	var barrier_mesh := barricade.mesh()
	var light_mesh := beam.mesh()
	for i in 40:
		var d := 548+i*6
		var side := 1 if i%2 else -1
		var width: float = course.width(d)*0.5
		var x := side*(width-0.64-1.29*pow(sin(i*0.24),6))
		var panel := loose("Marker%d"%i,d,x,Vector3(0.88,2.4,0.51))
		# Use the longitudinal slope at this exact edge of the bend.
		var end: Vector3 = course.frame(d+4)*(Vector3.RIGHT*x)
		end.y /= Model.Y
		var delta: Vector3 = panel.get_parent().transform.affine_inverse()*end
		panel.set_meta("pitch",atan2(delta.y,-delta.z))
		var obstacle := MeshInstance3D.new()
		obstacle.name = "Board"
		obstacle.mesh = barrier_mesh
		panel.add_child(obstacle)
		var pulse := MeshInstance3D.new()
		pulse.name = "Beacon"
		pulse.mesh = light_mesh
		panel.add_child(pulse)

func loose(title: String, d: float, x: float, size: Vector3, branch := 0) -> Node3D:
	var rig := station(title,d,1,0,branch)
	rig.position += rig.basis.x*x
	rig.set_meta("loose",size)
	rig.set_meta("side",signf(x))
	return pivot(rig,"Pieces")

func _street() -> void:
	# The town hall's dial is part of the static facade.
	var clock := station("TownHall",1050,12)
	for i in 2:
		var hand := Model.new()
		var size := 1.53 if i else 1.12
		hand.box(Vector3.UP*size*0.4,Vector3(0.14 if i else 0.26,size*1.2,0.12),INK)
		hand.cylinder(Vector3.UP*size,0.21,0.37,INK,4,0)
		hand.cylinder(Vector3.ZERO,0.23,0.18,GOLD,8,-1,FACE)
		hand.node(clock,"Hand%d"%i,Transform3D(Basis.IDENTITY,Vector3(-11.6,14.61,5.08+i*0.16)))
	var rig := loose("MarketCart",1278,course.width(1278)*0.5-1.15,Vector3(2.31,2.84,4.41))
	var cart := Model.new()
	cart.box(Vector3.UP*1.03,Vector3(2.11,1.03,4.28),WOOD)
	for side: int in [-1,1]:
		for end: int in [-1,1]:
			wheel(cart,Vector3(side,0.42,end),0.42)
			cart.bar(Vector3(side,1.48,end*2),Vector3(side,3,end*2),0.074,CREAM)
	for i in 9:
		cart.box(Vector3(0,3.22,i*0.54-2.16),Vector3(2.83,0.46,0.54),GREEN if i%2 else CREAM)
	cart.beam(Vector3(-.83,.64,-2.09),Vector3(0,.49,-3.07),.106,STEEL)
	cart.beam(Vector3(.83,.64,-2.09),Vector3(0,.49,-3.07),.106,STEEL)
	for side: int in [-1,1]:
		cart.box(Vector3(side*.837,.79,2.19),Vector3(.31,.14,.1),RED)
		cart.box(Vector3(side*1.062,.61,0),Vector3(.081,.1,4.28),STEEL)
	cart.box(Vector3(0,3.6,2.44),Vector3(2.69,.55,.08),CREAM)
	cart.label(Vector3(0,3.6,2.5),"Obsthof",2.18,.41,WOOD)
	cart.node(rig,"Stall")
	for i in 6:
		var crate := Model.new()
		crate.box(Vector3(0,1.66,i*.66-1.66),Vector3(1.89,.32,.61),OAK)
		for j in 5:
			crate.cylinder(Vector3(j*.34-.68,1.83,i*.66-1.66),.17,.25,RED if (i+j)%3 else GREEN,7,.14)
		crate.node(rig,"Crate%d"%i)
	for i in 3:
		var bin := Model.new()
		bin.cylinder(Vector3.UP*0.76,0.64,1.52,GREEN if i%2 else NAVY,8,0.74)
		bin.cylinder(Vector3.UP*1.58,0.82,0.24,IRON,8)
		bin.node(loose("Bin%d"%i,1073+8*i,3.93 if i%2 else -3.93,Vector3(1.44,1.73,1.44)),"Lid")
	for i in 4:
		var cargo := loose("Crate%d"%i,2008+20*i,3.84 if i%2 else -3.84,Vector3(.88,1.06,1.5))
		for j in 3:
			var boards := Model.new()
			boards.tile = Model.BOARDS
			boards.box(Vector3(0,.18+j*.35,0),Vector3(.88,.34,1.5),Color("ac865d"))
			for end in [-1,1]:
				boards.box(Vector3(0,.18+j*.35,end*.52),Vector3(.9,.35,.095),IRON)
			boards.node(cargo,"Wood%d"%j)
	var delivery := station("Delivery",1880,8,1)
	var wagon := Model.new()
	Vehicles.park(wagon,Vector3(-course.width(1880)*.5-2.7,0,0),Vehicles.TRUCK,NAVY)
	wagon.node(delivery,"Lorry")
	for i in 4:
		var keg := Model.new()
		barrel(keg,Vector3.ZERO,1.7)
		keg.node(delivery,"Keg%d"%i)
	lamp(delivery,Vector3(course.width(1880)*.5+.6,2.5,8),GOLD)

func _shortcuts() -> void:
	for branch in [1,3,4]:
		var d: float = course.lengths[branch]*(0.39 if branch==1 else 0.69)
		var size := Vector3(course.width(d,branch),1.25 if branch==3 else 3.92,0.31)
		var parts := loose("Door%d"%branch,d,0,size,branch)
		for i in 8:
			var piece := Model.new()
			piece.tile = Model.BOARDS
			var x := (i-3.5)*size.x/8
			piece.box(Vector3(x,size.y*0.5,0),Vector3(size.x/8-0.03,size.y,0.28),WOOD if branch==4 else OAK)
			piece.box(Vector3(x,size.y*0.31,0),Vector3(size.x/8,0.22,0.41),IRON if branch==4 else WOOD)
			if branch==1:
				var p := Vector3(x,1.97,0.4)
				for side: int in [-1,1]:
					ring(piece,p+Vector3.RIGHT*side*0.15,0.22,0.066,GOLD,8)
					piece.bar(p+Vector3(0,0.51,0),p+Vector3.RIGHT*side*0.21,0.064,CREAM)
				piece.cylinder(p+Vector3.UP*1.14,0.43,0.51,Color.WHITE,6)
			if branch==3:
				piece.box(Vector3(x,size.y*0.83,0),Vector3(size.x/8,0.24,0.43),CREAM)
			piece.node(parts,"Board%d"%i)
		if branch==1:
			var flour := Model.new()
			for i in 52:
				var angle := 2.4*i
				var p := Vector3(cos(angle),sin(angle)*0.7,sin(angle*0.31))*(0.2+0.18*(i%6))
				flour.cylinder(p,0.07+0.018*(i%3),0.17,Color.WHITE,5,0.031)
			flour.node(parts.get_parent(),"Flour").hide()
	var brushes := station("CowBrushes",course.lengths[3]*0.37,1.5,0,3)
	for side: int in [-1,1]:
		var roll := Model.new()
		for j in 7:
			roll.cylinder(Vector3.UP*(0.34+j*0.48),0.82,0.48,ORANGE if j%2 else CREAM,8)
		roll.node(brushes,"Brush%d"%side,Transform3D(Basis.IDENTITY,Vector3(side*3.54,0,0)))
