extends "workshop.gd"
## Small birds along the open coop. Each wing has its own shoulder pivot.
static func build(flock: Node3D) -> void:
	for i in 6:
		var plumage: Color = [CREAM,ORANGE,Color("fff9e6"),WOOD][i%4]
		var bird := pivot(flock,"Hen%d" % i,Vector3(-6.5-i%3*.65,0,3.8-i*1.63),
			Basis(Vector3.UP,0.82+i*.47))
		var hen := Model.new()
		hen.cylinder(Vector3(0,.52,0),.48,.57,plumage,7,.37)
		hen.cylinder(Vector3(0,.74,.38),.24,.61,plumage,7,.27)
		hen.cylinder(Vector3(0,1.08,.38),.27,.23,plumage,7,.14)
		hen.cylinder(Vector3(0,.91,.72),.13,.34,GOLD,5,0,FACE)
		for j in 3:
			hen.cylinder(Vector3(0,1.24,.23+j*.15),.13,.22,RED,6,.067)
			hen.bar(Vector3(0,.5,-.35),Vector3((j-1)*.19,1.06-j*.11,-.68),.16,INK if i%2 else plumage,5)
		for k in 2:
			var side := 2*k-1
			hen.cylinder(Vector3(side*.255,1.03,.47),.064,.053,INK,6,-1,AXLE)
			hen.bar(Vector3(side*.16,.3,0),Vector3(side*.16,-.19,0),.061,GOLD,5)
			var wing := Model.new()
			wing.cylinder(Vector3(side*.27,0,0),.23,.59,plumage.darkened(.17),6,.12,AXLE)
			wing.node(bird,"Wing%d" % k,Transform3D(Basis.IDENTITY,Vector3(side*.34,.68,0)))
		hen.node(bird,"Body")
