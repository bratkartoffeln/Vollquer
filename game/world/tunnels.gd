extends RefCounted
## Lower road layer. The same section vertices drive the shell, tyre queries
## and Jolt. Neighbouring cells index overlaps but only one emits each bay.
const Model = preload("../classic/germany/model.gd")
const Bridges = preload("bridges.gd")
const Circuit = preload("../drive/circuit.gd")
const UP := Vector3.UP
# Keep one full terrain diagonal clear at each entrance.
const APRON := 5.75
const CLEAR := 6.4
const WHITE := Color("e4eaeb")
const CONCRETE := Color("969d9f")
var floor_mesh := Bridges.new()
var model := Model.new()
var walls := PackedVector3Array()
var spans: Array = []

func build(tubes: Array, size: float) -> void:
	var bounds := Rect2(Vector2.ZERO,Vector2.ONE*size)
	for tube: Dictionary in tubes:
		var line: PackedVector2Array = tube.line
		var length := 0.0
		for i in line.size()-1:
			length += line[i].distance_to(line[i+1])
		var distance := 0.0
		var half: float = tube.width/2+0.7
		for i in line.size()-1:
			var a := line[i]
			var b := line[i+1]
			var run := a.distance_to(b)
			var from := distance
			distance += run
			if run<0.01 or not bounds.grow(32).intersects(Rect2(a,b-a).abs(),true):
				continue
			var axis := a.direction_to(b)
			var left := axis.orthogonal()
			var n0 := left if i==0 else (left+line[i-1].direction_to(a).orthogonal()).normalized()
			var n1 := left if i+2==line.size() else (left+b.direction_to(line[i+2]).orthogonal()).normalized()
			var levels: Vector2 = tube.levels
			spans.append([a,b,half,from,length,levels,tube.title])
			var count := ceili(run/3)
			var prev := Vector3.ZERO
			var prior := Vector3.ZERO
			for j in count+1:
				var t := float(j)/count
				var p := a.lerp(b,t)
				var s := from+run*t
				var y := lerpf(levels.x,levels.y,s/length)
				var center := Vector3(p.x,y,p.y)
				var n := n0.lerp(n1,t).normalized()
				var side := Vector3(n.x,0,n.y)
				if j>0 and bounds.grow(half+5).has_point(p):
					var owner := bounds.has_point(p-axis*(run/count*0.5))
					var l := prev-prior*half
					var r := prev+prior*half
					var u := center-side*half
					var v := center+side*half
					floor_mesh.index_face(l,r,u,1,owner)
					floor_mesh.index_face(r,v,u,1,owner)
					if owner:
						_bay(prev,center,prior,side,half,tube.lanes,s)
				if bounds.has_point(p) and ((i==0 and j==0) or (i==line.size()-2 and j==count)):
					_portal(center,side,half,Vector3(axis.x,0,axis.y)*(1 if j==0 else -1),tube.lanes,j==0,tube.oneway)
				prev = center
				prior = side

func _bay(a: Vector3,b: Vector3,u: Vector3,v: Vector3,h: float,lanes: int,s: float) -> void:
	var light := floori(s/10)!=floori((s-a.distance_to(b))/10)
	model.quad(a-u*h,a+u*h,b+v*h,b-v*h,Color("535561"))
	for i in lanes+1:
		if i!=0 and i!=lanes and not light:
			continue
		var x := lerpf(0.94-h,h-0.94,float(i)/lanes)
		var p := a+u*x+UP*0.025
		var q := b+v*x+UP*0.025
		model.quad(p-u*0.09,p+u*0.09,q+v*0.09,q-v*0.09,WHITE)
	for signum in [-1,1]:
		var dir := u*float(signum)
		var end := v*float(signum)
		var p := a+dir*h
		var q := b+end*h
		var top := p+UP*4.9
		var last := q+UP*4.9
		model.quad(p-UP*0.3,q-UP*0.3,last,top,CONCRETE if light else Color("767d83"))
		model.quad(top,last,last-end*1.35+UP*1.5,top-dir*1.35+UP*1.5,Color("424953"))
		walls.append_array([p,q,last,p,last,top])
		for y: float in [0.35,1.3]:
			var r := p-dir*0.04+UP*y
			var t := q-end*0.04+UP*y
			model.quad(r,t,t+UP*0.2,r+UP*0.2,Color("f7ac39") if y>1 else WHITE)
		if light:
			model.beam(top-dir*0.3,last-end*0.3,0.19,Color("fff5ce"))
	var rise := UP*CLEAR
	model.quad(a-u*h+rise,a+u*h+rise,b+v*h+rise,b-v*h+rise,Color("323743"))

func _portal(p: Vector3,n: Vector3,h: float,axis: Vector3,lanes: int,first: bool,oneway: int) -> void:
	var basis := Basis(n,UP,axis)
	var back := p+axis*11
	model.box(back+UP*7.1,Vector3(2*h+3,1.3,22),Color("696e75"),basis)
	for i in (lanes if oneway else 0):
		var light := p+n*((float(i)+0.5)/lanes-0.5)*(2*h-1.4)+UP*7-axis*0.85
		model.box(light,Vector3(1.35,1.25,0.2),Color("182531"),basis)
		light -= axis*0.13
		if first!=(oneway>0):
			for signum in [-1,1]:
				var diag := (UP+n*float(signum))*0.36
				model.beam(light-diag,light+diag,0.17,Color("ff493e"))
			continue
		var green := Color("44ffbb")
		model.beam(light+UP*0.42,light-UP*0.35,0.15,green)
		for signum in [-1,1]:
			model.beam(light-UP*0.35,light+n*float(signum)*0.37,0.15,green)
	model.beam(p-n*(h+0.75)+UP*7.1,p+n*(h+0.75)+UP*7.1,1.6,CONCRETE)
	for k in [-1,1]:
		var edge := p+n*(h+0.7)*float(k)
		model.box(back+n*(h+1.15)*float(k)+UP*3.1,Vector3(1.6,7.8,22),Color("626974"),basis)
		var outer := edge+n*float(k)*5+axis*2
		model.quad(edge-UP*2,edge+UP*7,outer+UP*4,outer-UP*2,Color("858b91"))
		model.beam(edge-UP,edge+UP*7,1.4,CONCRETE)
		model.beam(edge+UP*0.5,edge+UP*1.4,1.44,Color("f9b442"))

# Return the floor level, longitudinal distance from the nearest portal
# and signed lateral distance from the wall. Extend onto both approaches.
func section(p: Vector2) -> Vector3:
	var result := Vector3(0,0,INF)
	var best := INF
	for span: Array in spans:
		var a: Vector2 = span[0]
		var b: Vector2 = span[1]
		var d := a.direction_to(b)
		var t := (p-a).dot(d)
		var run := a.distance_to(b)
		var error := p.distance_squared_to(a+d*clampf(t,0,run))
		if (t<0 and span[3]>0.01 or t>run and span[3]+run<span[4]-0.01) and error>1024:
			continue
		if error>=best:
			continue
		best = error
		var s: float = span[3]+t
		var length: float = span[4]
		var levels: Vector2 = span[5]
		result = Vector3(lerpf(levels.x,levels.y,s/length),minf(s,length-s),absf((p-a).cross(d))-span[2])
	return result

func surface_height(point: Vector2, height: Callable) -> float:
	var y: float = height.call(point)
	var sec := section(point)
	if sec.y>0 and sec.z<2:
		return maxf(y,sec.x+7.8)
	return y

func attach(root: Node3D) -> void:
	root.set_meta("tunnels",self)
	if model.points.is_empty():
		return
	var part := model.node(root,"Tunnel")
	var paint := StandardMaterial3D.new()
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	part.material_override = paint
	if not floor_mesh.deck.is_empty():
		Circuit.collision(root,"Tarmac",floor_mesh.deck,1)
		Circuit.collision(root,"Tunnelwände",walls,4)
