extends "workshop.gd"
## Six laying hens. The run is a sloping terrace on the left verge.
const PLUMAGE := [Color("c88546"),Color("e9dfc5"),Color("57453d"),
		Color("a4512e"),Color("e2ad62"),Color("fbf6e8")]
const LEGS := Color("bd8339")
const COMB := Color("b82e22")
const REST := [Vector2(-7.93,3.98),Vector2(-9.13,2.4),Vector2(-7.64,1.52),
		Vector2(-8.98,-1.52),Vector2(-7.8,-2.61),Vector2(-9.13,-3.96)]

static func ground(z: float) -> float:
	return -.5-.156*z

# Elliptical sections across the breast, crop, neck and head.
static func _form(m: Model,rings: Array[Vector4],tint: Color) -> void:
	var previous := PackedVector3Array()
	for section in rings:
		var next := PackedVector3Array()
		for j in 8:
			var a := TAU*j/8
			next.append(Vector3(cos(a)*section.z,section.y+sin(a)*section.w,section.x))
		if not previous.is_empty():
			for j in 8:
				m.quad(previous[j-1],previous[j],next[j],next[j-1],tint.darkened(.13 if j>=5 or j==0 else .0))
		previous = next

static func build(flock: Node3D) -> void:
	for i in PLUMAGE.size():
		var feathers: Color = PLUMAGE[i]
		var bird := pivot(flock,"Hen%d"%i)
		var hen := Model.new()
		_form(hen,[Vector4(-.31,.14,.01,.01),Vector4(-.22,.087,.11,.105),
				Vector4(-.11,.043,.15,.152),Vector4(.06,0,.165,.172),
				Vector4(.2,.015,.11,.123),Vector4(.24,.029,0,0)],feathers)
		for s: int in [-1,1]:
			var shoulder := Vector3(s*.138,.065,.09)
			var tip := Vector3(s*.127,.048,-.232)
			var feather := feathers.darkened(.19)
			hen.tri(shoulder,tip,Vector3(s*.154,-.1,.026),feather)
			hen.tri(shoulder,tip,Vector3(s*.13,.163,-.09),feathers.lightened(.1))
			for j in 3:
				var rump := Vector3(s*.048,.087,-.137)
				var tail := Vector3(s*(.087-j*.027),.235+j*.043,-.341+j*.02)
				hen.tri(rump,tail,tail+Vector3(.034*s,-.091,-.05),
						(Color("273333") if i%3==0 else feather).lightened(j*.075))
			var leg := Model.new()
			leg.bar(Vector3.ZERO,Vector3(0,-.205,.019),.019,LEGS,5)
			for j in [-1,1]:
				leg.beam(Vector3(0,-.205,.019),Vector3(.041*j,-.205,.123),.021,LEGS)
			leg.node(bird,"Foot%d"%s,Transform3D(Basis.IDENTITY,Vector3(s*.069,.22,0)))
		hen.node(bird,"Body")
		var neck := Model.new()
		neck.bar(Vector3.ZERO,Vector3(0,.177,.055),.085,feathers,8)
		_form(neck,[Vector4(-.024,.197,0,0),Vector4(.046,.21,.091,.109),
				Vector4(.124,.218,.088,.1),Vector4(.185,.209,.037,.044),
				Vector4(.196,.203,0,0)],feathers.lightened(.1))
		neck.cylinder(Vector3(0,.202,.215),.044,.117,LEGS,6,0,FACE)
		for j in 3:
			neck.cylinder(Vector3(0,.324-j*.009,.036+j*.045),.039,.044,COMB,6,-1,AXLE)
		neck.cylinder(Vector3(0,.138,.18),.032,.073,COMB,6,.019)
		for s: int in [-1,1]:
			neck.cylinder(Vector3(.083*s,.24,.124),.023,.022,INK,6,-1,AXLE)
		neck.node(bird.get_node("Body"),"Neck")
	move(flock,0,32)

static func move(flock: Node3D,time: float,distance: float) -> void:
	var alert := 1.0-smoothstep(8,19,distance)
	for i in PLUMAGE.size():
		var bird := flock.get_child(i) as Node3D
		# Three short walks per circuit. Advance feet by the distance
		# travelled, then stop completely while the bird pecks.
		var phase := time*(.25+.009*i)+i*1.296
		var t := fposmod(phase,1.0)
		var step := smoothstep(.08,.58,t)
		var walk := smoothstep(.08,.26,t)*(1.0-smoothstep(.41,.58,t))
		var angle := (floorf(phase)+step)*TAU/3+i
		var stride := sin(step*TAU*3)
		var spot: Vector2 = REST[i]+Vector2.from_angle(angle)*.364
		var look := sin(phase*8)*.21
		bird.position = Vector3(spot.x,ground(spot.y),spot.y)
		bird.rotation.y = -angle
		var pick := smoothstep(.59,.71,t)*(1.0-smoothstep(.93,1,t))*(1-alert)
		pick *= .55+.45*cos((t-.72)*TAU/.19)
		var body := bird.get_node("Body") as Node3D
		body.position.y = .307+.017*walk*stride*stride
		body.rotation.x = pick*.35-.09*alert
		var neck := body.get_node("Neck") as Node3D
		neck.position = Vector3(0,.069,.118+.041*walk*stride)
		neck.rotation = Vector3(.084+pick*1.43+.083*walk*stride,look+.33*alert,0)
		for s: int in [-1,1]:
			var leg := bird.get_node("Foot%d"%s) as Node3D
			var z := s*.086*stride
			leg.position.z = z
			leg.position.y = .218+maxf(0,s*cos(step*TAU*3))*.053*walk-.156*(z+.05)*cos(angle)
