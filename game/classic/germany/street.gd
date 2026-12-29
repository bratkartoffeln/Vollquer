extends "workshop.gd"
## Motorway traffic and light, breakable street furniture. The steering
## gates remain clear even before the first driver scatters these objects.
const Highway = preload("highway.gd")

func build() -> void:
	_road()
	_street()
	_shortcuts()

func _road() -> void:
	var path := Highway.poses(course)
	var period := (path.size()-1)*Highway.STEP/27.5
	var traffic := station("Traffic",0,period)
	# All samples are in world space. Tilt vehicles with their own
	# carriageway, including the separate bridge above the town exit.
	traffic.transform = Transform3D.IDENTITY
	for i in path.size():
		path[i].origin.y /= Model.Y
	for i in path.size():
		var delta := path[mini(i+1,path.size()-1)].origin-path[maxi(i-1,0)].origin
		var slope := atan2(delta.y,delta.slide(Vector3.UP).length())
		path[i].basis = path[i].basis.rotated(path[i].basis.x,slope)
	traffic.set_meta("poses",path)
	# Keep the lead car at the original radar approach eight seconds
	# after the start. Only wrap vehicles beyond the terrain edges.
	var radar := (Highway.WEST-Highway.WEST_EDGE)/Highway.STEP+(Highway.RADAR_APPROACH-Highway.FIRST)/float(course.STEP)
	traffic.set_meta("lead",radar/(path.size()-1)+8.0/period)
	for i in 30:
		if i>=6:
			var copy := traffic.get_child(i%6).duplicate()
			copy.name = "Vehicle%d"%i
			traffic.add_child(copy)
			continue
		var vehicle := Model.new()
		truck(vehicle,Vector3.ZERO,i%3,HUES[i%6])
		vehicle.node(traffic,"Vehicle%d"%i)
	var speed_camera := station("Radar",300,1)
	var camera_box := Model.new()
	var at := Vector3(course.width(300)*0.5+0.9,0,0)
	camera_box.cylinder(at+Vector3.UP*1.1,0.22,4.7,IRON,8)
	camera_box.box(at+Vector3.UP*3.2,Vector3(1.63,2.14,1.31),ORANGE)
	for i in 2:
		camera_box.cylinder(at+Vector3(0,2.76+i,0.66),0.45,0.33,INK,10,-1,FACE)
	camera_box.node(speed_camera,"Camera")
	var flash := Model.new()
	for i in 8:
		flash.box(Vector3.ZERO,Vector3(0.25,4,0.08),Model.glow(Color.WHITE),Basis(Vector3.BACK,i*PI/8))
	flash.node(speed_camera,"Flash",Transform3D(Basis.IDENTITY,at+Vector3(0,3.8,0.91))).hide()
	var rig := station("Excavator",680,7.8)
	rig.position += rig.basis.x*(course.width(680)*0.5+7)
	var digger := Model.new()
	for side: int in [-1,1]:
		digger.box(Vector3(side*1.51,0.68,0),Vector3(1,2.28,7.5),IRON)
		for j in 6:
			wheel(digger,Vector3(side*1.87,0.81,-3+j*1.2),0.63)
	digger.cylinder(Vector3.UP*1.99,2.03,1.18,INK,12)
	digger.box(Vector3.UP*2.83,Vector3(4.35,1.38,6.42),GOLD)
	glass(digger,Vector3(0.93,4.72,1.05),Vector3(2.42,2.41,3))
	digger.node(rig,"Excavator")
	var arm := Model.new()
	arm.bar(Vector3.ZERO,Vector3(0,5.62,4.2),0.73,GOLD)
	arm.bar(Vector3(0,-0.87,0),Vector3(0,3.62,3.87),0.29,STEEL)
	arm.cylinder(Vector3(0,5.62,4.2),0.84,1.48,IRON,8,-1,AXLE)
	var main := arm.node(rig,"Boom",Transform3D(Basis.IDENTITY,Vector3(-1,3.14,2.47)))
	var bucket := Model.new()
	bucket.bar(Vector3.ZERO,Vector3(0,-5,2.66),0.55,GOLD)
	bucket.box(Vector3(0,-5.64,2.31),Vector3(2.77,1.28,2.42),IRON,Basis(Vector3.RIGHT,-0.42))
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
		hand.node(clock,"Hand%d"%i,Transform3D(Basis.IDENTITY,Vector3(0,14.61,5.08+i*0.16)))
	var rig := loose("SausageCart",1278,course.width(1278)*0.5-1.15,Vector3(2.31,2.84,4.41))
	var cart := Model.new()
	cart.box(Vector3.UP*1.03,Vector3(2.11,1.03,4.28),RED)
	for side: int in [-1,1]:
		for end: int in [-1,1]:
			wheel(cart,Vector3(side,0.42,end),0.42)
			cart.bar(Vector3(side,1.48,end*2),Vector3(side,3,end*2),0.074,CREAM)
	for i in 9:
		cart.box(Vector3(0,3.22,i*0.54-2.16),Vector3(2.83,0.46,0.54),RED if i%2 else CREAM)
	cart.box(Vector3(0,3.6,2.44),Vector3(4.86,1.16,0.3),GOLD)
	cart.label(Vector3(0,3.6,2.62),"WURST CASE",4.48,0.77,RED)
	cart.node(rig,"Stall")
	for i in 6:
		var snack := Model.new()
		sausage(snack,Vector3(0,1.81,i*0.49-1.31),0.53)
		snack.cylinder(Vector3(-0.56,1.68,i*0.49-1.31),0.37,0.27,CREAM,7)
		snack.node(rig,"Snack%d"%i)
	for i in 3:
		var bin := Model.new()
		bin.cylinder(Vector3.UP*0.76,0.64,1.52,GREEN if i%2 else NAVY,8,0.74)
		bin.cylinder(Vector3.UP*1.58,0.82,0.24,IRON,8)
		bin.node(loose("Bin%d"%i,1073+8*i,3.93 if i%2 else -3.93,Vector3(1.44,1.73,1.44)),"Lid")
	for i in 4:
		var seats := loose("Bench%d"%i,2008+20*i,3.84 if i%2 else -3.84,Vector3(0.86,0.91,3.54))
		for part in 3:
			var seat := Model.new()
			seat.tile = Model.BOARDS
			if part==0:
				seat.box(Vector3.UP*0.72,Vector3(0.77,0.24,3.56),OAK)
			else:
				seat.box(Vector3(0,0.32,1 if part%2 else -1),Vector3(0.65,0.88,0.31),GREEN)
			seat.node(seats,"Wood%d"%part)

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
