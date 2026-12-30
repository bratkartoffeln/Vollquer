extends RefCounted
## Local to the log crossing at 5356. Each trunk rolls across the track
## once, then drifts to the next bridge, hidden beneath its deck at reuse.
const M = preload("model.gd")
const PERIOD := 7.5
const COUNT := 7
const IMPACT := 6.72
const LENGTH := 6.82
const SURFACE := 12.0
const START := Vector3(-15,0,0)
const CHANNEL := [START,Vector3(-19,0,-1),Vector3(-25,0,-10),
		Vector3(-33,0,-25),Vector3(-43,0,-45),Vector3(-51,0,-70),
		Vector3(-55,0,-86),Vector3(-52,0,-93),Vector3(-40,0,-101),Vector3(-26.73,0,-108.04)]
var path := Curve3D.new()

func _init() -> void:
	for i in CHANNEL.size():
		var a: Vector3 = CHANNEL[maxi(i-1,0)]
		var b: Vector3 = CHANNEL[mini(i+1,CHANNEL.size()-1)]
		var tangent := (b-a)*.16
		path.add_point(CHANNEL[i],-tangent,tangent)

static func build(rig: Node3D) -> void:
	var model := M.new()
	model.tile = M.BARK
	model.cylinder(Vector3.ZERO,.83,LENGTH,Color("794425"),12,.77)
	# End grain is confined to the two cut faces.
	model.tile = M.BOARDS
	for side: int in [-1,1]:
		for i in 12:
			var p := Vector3.UP*side*(LENGTH*.5+.009)
			var r := .68 if side==1 else .74
			model.tri(p,p+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)*r,
					p+Vector3.RIGHT.rotated(Vector3.UP,(i+1)*TAU/12)*r,Color("d4a36a"))
	var first := model.node(rig,"Log")
	for i in range(1,COUNT):
		var next := first.duplicate()
		next.name = "Log%d"%i
		rig.add_child(next)
	var spray := M.new()
	spray.tile = M.FOAM
	for i in 48:
		var theta := i*2.4
		var p := Vector3(cos(theta)*1.13,.37+.84*sin(i*1.7)*sin(i*1.7),sin(theta)*3.1)
		spray.tri(p,p+Vector3(.17,-.42,0),p+Vector3(-.14,-.38,.08),Color("e0f6ff"))
	spray.node(rig,"Impact")

func drift(age: float,water: float) -> Transform3D:
	var t := age-IMPACT
	var distance := path.get_baked_length()*t/(COUNT*PERIOD-IMPACT)
	var p := path.sample_baked(distance,true)
	var tangent := path.sample_baked(distance+1,true)-path.sample_baked(maxf(0,distance-1),true)
	var angle := atan2(tangent.x,tangent.z)
	var turn := lerp_angle(0,angle+PI,smoothstep(0,2.1,t))
	var bob := .06*sin(t*3)-.47*sin(t*6.7)*exp(-t*1.68)
	p.y = water+.17+bob
	var yaw := Basis(Vector3.UP,turn)
	var roll := Basis(Vector3.BACK,15/.83+.14*sin(t*2.17))
	return Transform3D(yaw*Basis(Vector3.RIGHT,.025*sin(t*2))*roll*Basis(Vector3.RIGHT,PI*.5),p)

func move(rig: Node3D,time: float,enabled: bool,half: float) -> Node3D:
	var water := SURFACE-rig.position.y
	var active: Node3D
	for i in COUNT:
		var log_node := rig.get_child(i) as Node3D
		var age := fposmod(time-i*PERIOD,COUNT*PERIOD) if enabled else 0.0
		log_node.visible = enabled or i==0
		if not log_node.visible:
			continue
		if age>=IMPACT:
			log_node.transform = drift(age,water)
		else:
			var start := half+3
			var speed := 2*start/4.3
			var run := maxf(0,age-1.2)
			var fall := maxf(0,run-(start+half)/speed)
			var progress := fall/(IMPACT-1.2-(start+half)/speed)
			var x := start-speed*run+(START.x-start+speed*(IMPACT-1.2))*progress*progress
			var y := lerpf(.83,water+.17,progress*progress)
			log_node.position = Vector3(x,y,0)
			log_node.basis = Basis(Vector3.BACK,-x/.83)*Basis(Vector3.RIGHT,PI*.5)
			if fall==0:
				active = log_node
	var splash := rig.get_node("Impact") as Node3D
	var dt := fposmod(time-IMPACT,PERIOD)
	splash.visible = enabled and dt<.8
	if splash.visible:
		splash.position = START+Vector3.UP*water
		splash.scale = Vector3(.8+dt,.1+1.6*sin(dt*PI/.8),.9+.45*dt)
	return active
