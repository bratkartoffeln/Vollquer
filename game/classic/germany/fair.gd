extends "workshop.gd"
## Fairground joints rotate around their real axes. Passenger cars are
## separate bodies so gravity can hold the seats upright on the big wheel.

func build() -> void:
	_wheel()
	_scooters()
	_ship()
	_swings()
	_kids()
	_ghost()
	_coaster()
	_barrels()

func _wheel() -> void:
	var rig := station("FerrisWheel",1480,26)
	var base := pivot(rig,"Base",Vector3(-course.width(1480)*0.5-8.78,0,0),Basis(Vector3.UP,0.93))
	base.scale = Vector3.ONE*0.495
	var frame := Model.new()
	frame.tile = Model.STONE
	frame.box(Vector3.DOWN*2.7,Vector3(24,5.51,14),STEEL)
	frame.tile = Model.PAINT
	var spokes := Model.new()
	var star := Model.new()
	for side: int in [-1,1]:
		for foot: int in [-1,1]:
			var p := Vector3(foot*10,0,side*5)
			frame.box(p,Vector3(3.2,2,3.8),STEEL)
			frame.bar(p,Vector3(0,23,side*3),0.66,RED)
			frame.bar(p+Vector3.UP*1.4,Vector3(-foot*5,10,side*4),0.19,CREAM)
		frame.bar(Vector3(-7,7,side*4.4),Vector3(7,7,side*4.4),0.32,GOLD)
		ring(spokes,Vector3.BACK*side*1.7,19,0.28,BLUE,32)
		ring(spokes,Vector3.BACK*side*1.7,15.4,0.18,RED,32)
	frame.cylinder(Vector3.UP*23,1.58,7.7,GOLD,14,-1,FACE)
	frame.box(Vector3(0,3,5.6),Vector3(17,2.4,0.46),BLUE)
	frame.label(Vector3(0,3,5.87),"HIMMELSBLITZ",15.6,1.6,CREAM)
	frame.node(base,"Trestles")
	var axle := pivot(base,"Axle",Vector3.UP*23)
	for i in 16:
		var rot := Basis(Vector3.BACK,TAU*i/16)
		var pin := rot*Vector3.RIGHT*19
		spokes.bar(pin+Vector3.BACK*2,pin+Vector3.FORWARD*2,0.17,STEEL)
		for side: int in [-1,1]:
			var end := pin+Vector3.BACK*side*1.7
			spokes.bar(Vector3.BACK*side*1.7,end,0.15,CREAM)
			spokes.bar(end,rot*Vector3(14.25,5.9,side*1.7),0.13,GOLD)
			for j in 4:
				star.cylinder(rot*Vector3(6+4*j,0,side*2),0.35,0.34,Model.glow(HUES[(i+j)%6]),6,-1,FACE)
		var cab := Model.new()
		var tint: Color = HUES[i%6]
		cab.cylinder(Vector3(0,-2.62,0),1.46,0.96,tint,8,1.75)
		cab.cylinder(Vector3(0,-2.22,0),1.78,0.15,CREAM,8)
		cab.cylinder(Vector3(0,-0.43,0),1.93,0.43,tint,8,0.53)
		for side: int in [-1,1]:
			cab.bar(Vector3(0,0,side*1.24),Vector3(0,-2.2,side*1.24),0.12,STEEL)
			cab.bar(Vector3(side*1.32,-0.62,0),Vector3(side*1.32,-2.2,0),0.09,GOLD)
			person(cab,Vector3(side*0.52,-2.7,0),HUES[(i+side+6)%6])
		cab.node(axle,"Cabin%02d"%i,Transform3D(Basis.IDENTITY,pin))
	spokes.node(axle,"Spokes")
	star.node(axle,"Star")

func _scooters() -> void:
	var rig := station("Dodgems",1530,6)
	var tent := pivot(rig,"Pavilion",Vector3(course.width(1530)*0.5+13,0,0))
	var model := Model.new()
	model.box(Vector3(0,-2.14,0),Vector3(19,5.08,29),NAVY)
	for side: int in [-1,1]:
		for i in 7:
			model.cylinder(Vector3(side*9,2.88,-14+i*4.67),0.22,5.8,RED)
		model.box(Vector3(side*9,0.73,0),Vector3(0.56,0.58,29),GOLD)
	for i in 15:
		model.box(Vector3(0,5.95,i*2-14),Vector3(20,0.6,2),BLUE if i%2 else CREAM)
	model.box(Vector3(0,6,15),Vector3(20,2.5,0.48),RED)
	model.label(Vector3(0,6,15.27),"RAMMBOCK",17,1.78,Model.glow(GOLD))
	model.node(tent,"Arena")
	var circle := pivot(tent,"Circuit",Vector3.UP*0.45)
	for i in 6:
		var car := Model.new()
		car.cylinder(Vector3.UP*0.3,1.55,0.4,INK,10)
		car.cylinder(Vector3.UP*0.65,1.42,0.51,HUES[i],10,1.14)
		person(car,Vector3.UP*0.8,BLUE)
		car.bar(Vector3(0,0.86,-0.78),Vector3(0,5.3,-1.23),0.05,STEEL)
		car.node(circle,"Bumper%d"%i,Transform3D(Basis(Vector3.UP,i*TAU/6),Vector3.RIGHT.rotated(Vector3.UP,i*TAU/6)*5.62))
	var strength := station("Strongman",1588,3.4)
	var tower := Model.new()
	tower.box(Vector3(0,3.8,0),Vector3(1.48,12.4,0.6),RED)
	tower.cylinder(Vector3(0,-1.2,0),2.1,2.7,WOOD,8)
	for i in 9:
		tower.box(Vector3(0.33,1+i,0.34),Vector3(0.65,0.14,0.15),CREAM)
	tower.cylinder(Vector3(0,10.6,0),1.3,1.42,GOLD,10,0.56)
	tower.box(Vector3(0,11.66,0),Vector3(7.5,1.8,0.6),NAVY)
	tower.label(Vector3(0,11.66,0.33),"HAU DEN LUKAS",7,1.1,Model.glow(GOLD))
	tower.node(strength,"Mast")
	strength.position += strength.basis.x*(course.width(1588)*0.5+5)
	var hammer := Model.new()
	hammer.cylinder(Vector3(0,0,0.45),0.55,0.66,GOLD)
	hammer.node(strength,"Weight")

func _ship() -> void:
	var rig := station("Ship",1616,5,0.8)
	var hw: float = course.width(1616)*0.5
	var mount := Model.new()
	# Suspended from a gantry across the route. At the nadir the bow
	# sweeps the inner lanes, preserving the outer escape strip.
	for end: int in [-1,1]:
		for side: int in [-1,1]:
			mount.box(Vector3((hw+2.7)*side,-1,8.5*end),Vector3(2.4,2.8,2.4),IRON)
			mount.bar(Vector3((hw+2.7)*side,-1,8.5*end),Vector3(-hw*0.46,15,3*end),0.46,RED)
		mount.bar(Vector3(-hw*0.46-1.6,13,3.8*end),Vector3(-hw*0.46+2.6,13,3.8*end),0.23,GOLD)
	mount.bar(Vector3(-hw*0.46,15,4),Vector3(-hw*0.46,15,-4),0.64,STEEL)
	mount.node(rig,"Gantry")
	lamp(rig,Vector3(hw+2,3,9))
	var hull := Model.new()
	for side: int in [-1,1]:
		for end: int in [-1,1]:
			hull.bar(Vector3(0,0,end*2.15),Vector3(side*3.65,-11.8,end*1.8),0.18,GOLD)
		hull.box(Vector3(side*4.27,-12.1,0),Vector3(2.62,2.15,3.64),WOOD,Basis(Vector3.BACK,side*0.65))
		hull.box(Vector3(side*5.7,-10.48,0),Vector3(1.26,2.84,2),RED,Basis(Vector3.BACK,side*0.27))
		hull.cylinder(Vector3(side*5.35,-8.93,0),0.84,2.5,GOLD,6,-1,AXLE)
		hull.cylinder(Vector3(side*5.3,-8.94,0.76),0.22,0.26,INK,6,-1,FACE)
	hull.box(Vector3(0,-13.02,0),Vector3(7.48,2.2,3.8),WOOD)
	hull.box(Vector3(0,-13.74,0),Vector3(7.28,0.3,3.98),GOLD)
	for i in 7:
		hull.cylinder(Vector3(i*1.24-3.72,-12.44,0),0.65,4.12,RED if i%2 else BLUE,8,-1,FACE)
		hull.cylinder(Vector3(i*1.24-3.72,-12.44,0),0.22,4.36,GOLD,8,-1,FACE)
		person(hull,Vector3(i*1.05-3.15,-12.2,0),HUES[i%6])
	hull.node(rig,"Longship",Transform3D(Basis.IDENTITY,Vector3(-hw*0.46,15,0)))
	shadow(rig,4.43,0.45)

func _swings() -> void:
	var rig := station("ChairSwing",1740,7)
	var base := pivot(rig,"Base",Vector3(-course.width(1740)*0.5-9.15,0,0))
	var tower := Model.new()
	tower.cylinder(Vector3.DOWN*1.35,5,4.05,RED,16)
	tower.cylinder(Vector3.UP*5,1.9,10,BLUE,10,0.88)
	for i in 5:
		tower.cylinder(Vector3.UP*(2*i+1),1.95-i*0.2,0.48,CREAM,10)
	tower.node(base,"Tower")
	var rotor := pivot(base,"Rotor",Vector3.UP*10)
	var crown := Model.new()
	crown.cylinder(Vector3.ZERO,8.1,0.83,RED,16)
	crown.cylinder(Vector3.UP*1.17,8,1.67,CREAM,16,1.2)
	crown.cylinder(Vector3.UP*2.67,1.32,1.45,GOLD,12,0.28)
	for i in 16:
		var rot := Basis(Vector3.UP,TAU*i/16)
		var p := rot*Vector3.RIGHT*7.7
		crown.tri(rot*Vector3(7.85,0.5,-1.58),rot*Vector3(7.85,0.5,1.58),Vector3.UP*2.32,RED if i%2 else BLUE)
		crown.cylinder(rot*Vector3.RIGHT*8.15,0.31,0.48,Model.glow(GOLD),8)
		var seat := Model.new()
		for end: int in [-1,1]:
			seat.bar(Vector3(0,0,end*0.38),Vector3(0,-8.75,end*0.73),0.063,STEEL,4)
		seat.box(Vector3(0,-8.75,0),Vector3(1.75,0.4,1.56),HUES[i%6])
		seat.box(Vector3(0,-8.19,-0.62),Vector3(1.77,1.19,0.3),HUES[i%6])
		seat.node(rotor,"Chain%02d"%i,Transform3D(rot*Basis(Vector3.BACK,0.55),p))
	crown.node(rotor,"Crown")

func _kids() -> void:
	var rig := station("Carousel",1844,8)
	var stand := pivot(rig,"Stand",Vector3(course.width(1844)*0.5+9,0,0))
	var model := Model.new()
	model.cylinder(Vector3.DOWN*1.38,6.6,4.42,RED,12)
	model.cylinder(Vector3.UP*3.28,1.42,6.38,BLUE,12)
	model.cylinder(Vector3.UP*6.28,7,1.98,GOLD,12,0.21)
	model.cylinder(Vector3.UP*5.36,7,0.48,RED,12)
	model.node(stand,"Roof")
	var horses := Model.new()
	for i in 8:
		var p := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/8)*4.52
		horses.cylinder(p+Vector3.UP*2.98,0.1,4.44,CREAM)
		horses.box(p+Vector3.UP*2.15,Vector3(2,0.91,0.98),CREAM)
		horses.box(p+Vector3(0.94,2.77,0),Vector3(0.97,1.46,0.76),OAK,Basis(Vector3.BACK,-0.5))
		person(horses,p+Vector3.UP*2.48,HUES[i%6])
	horses.node(stand,"Horses")

func _ghost() -> void:
	var d: float = course.lengths[2]
	for i in 4:
		var rig := station("Crypt%d"%i,d*(0.2+i*0.17),3.7,0,2)
		var coffin := Model.new()
		var side := 1 if i%2 else -1
		var x: float = (course.width(d*0.5,2)*0.5-0.64)*side
		coffin.box(Vector3(x,1.9,0),Vector3(1.34,4.2,2.48),WOOD)
		coffin.box(Vector3(x-0.48*side,2.17,0),Vector3(0.49,3.34,2),INK)
		coffin.node(rig,"Coffin")
		var lid := Model.new()
		lid.box(Vector3(0,0,1.2),Vector3(0.19,4.2,2.42),OAK)
		lid.box(Vector3.ZERO+Vector3(0,0,1.2),Vector3(0.29,2.3,0.29),GOLD)
		lid.box(Vector3(0,0.62,1.2),Vector3(0.31,0.31,1.46),GOLD)
		lid.node(rig,"Lid",Transform3D(Basis.IDENTITY,Vector3(x-0.78*side,2,-1.2)))
		var bones := Model.new()
		var bone := Model.glow(CREAM)
		bones.box(Vector3.DOWN*0.51,Vector3(0.8,0.85,0.67),bone)
		bones.bar(Vector3.DOWN,Vector3.DOWN*2.36,0.1,bone)
		for hand: int in [-1,1]:
			bones.box(Vector3(0.17*hand,-0.48,0.34),Vector3(0.21,0.27,0.08),INK)
			bones.bar(Vector3(0,-1.05,0),Vector3(hand,-0.69,0),0.09,bone)
			bones.bar(Vector3(0,-2.18,0),Vector3(hand*0.51,-3.18,0),0.09,bone)
		for j in 4:
			bones.bar(Vector3(-0.4,-1.27-j*0.21,0),Vector3(0.4,-1.27-j*0.21,0),0.071,bone)
		bones.node(rig,"Skeleton",Transform3D(Basis.IDENTITY,Vector3(x*0.68,5.4,0)))
	var dragon := station("Dragon",d*0.76,4.4,0,2)
	var model := Model.new()
	var hw: float = course.width(d*0.76,2)*0.5
	for side: int in [-1,1]:
		model.cylinder(Vector3((hw+0.99)*side,3.4,0),1.04,7.8,GREEN,7)
		model.cylinder(Vector3(2.6*side,8.34,0),0.86,3.6,GOLD,7,0)
	model.node(dragon,"Cheeks")
	var jaw := Model.new()
	jaw.box(Vector3(0,1.28,1.8),Vector3(2*hw+2,2.8,4.7),GREEN)
	for i in 10:
		jaw.cylinder(Vector3(hw*(i-4.5)/5,-0.53,3.8),0.42,1.17,CREAM,6,0)
	for side: int in [-1,1]:
		var eye := Vector3(hw*side*0.55,2.59,3.25)
		jaw.cylinder(eye,1.08,2,Model.glow(GOLD),8,-1,FACE)
		jaw.box(eye+Vector3.BACK,Vector3(0.25,1.17,0.24),INK)
		jaw.box(Vector3(0.7*side,1.26,4.18),Vector3(0.84,0.61,0.35),INK)
	jaw.node(dragon,"Jaw",Transform3D(Basis.IDENTITY,Vector3(0,6.5,-1.93)))

func _coaster() -> void:
	var rig := station("Coaster",1915,11)
	rig.position += rig.basis.x*(course.width(1915)*0.5+21)
	var rails := Model.new()
	for i in 96:
		var a := coaster_point(i/96.0)
		var b := coaster_point((i+1)/96.0)
		var side := (b-a).cross(Vector3.UP).normalized()
		for hand: int in [-1,1]:
			rails.bar(a+side*hand,b+side*hand,0.24,RED)
		rails.bar(a-side*1.34,a+side*1.34,0.16,GOLD)
		if i%3==0:
			rails.bar(a,Vector3(a.x,-13,a.z),0.25,BLUE)
	rails.node(rig,"Rails")
	for i in 4:
		var car := Model.new()
		car.box(Vector3.UP*0.63,Vector3(2.67,1.27,2.62),RED if i%2 else GOLD)
		person(car,Vector3.UP*1.05,BLUE)
		car.node(rig,"Cart%d"%i)

static func coaster_point(t: float) -> Vector3:
	return Vector3(13*cos(t*TAU),10+7*sin(3*t*TAU),32*sin(t*TAU))

func _barrels() -> void:
	var rig := station("Beer",1880,8,1)
	var wagon := Model.new()
	truck(wagon,Vector3(-course.width(1880)*0.5-3,0,0),1,GREEN)
	wagon.box(Vector3(-course.width(1880)*0.5-3,3.91,4),Vector3(4.92,1.62,0.3),BLUE)
	wagon.label(Vector3(-course.width(1880)*0.5-3,3.91,4.18),"BIER",4.22,1.3,CREAM)
	wagon.node(rig,"Brewery")
	for i in 4:
		var keg := Model.new()
		barrel(keg,Vector3.ZERO,1.7)
		keg.node(rig,"Keg%d"%i)
	lamp(rig,Vector3(course.width(1880)*0.5+0.6,2.5,8),GOLD)
