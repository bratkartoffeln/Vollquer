extends RefCounted
## Coarse silhouettes for the Classic fleet. Swap the visual mesh on each
## existing rig, keeping its axle travel, lights, sounds and contact boxes.
const T = preload("traffic.gd")
const M = T.Model
const V = T.Vehicles
const Rail = preload("railway.gd")
const PAINTS := [Color("dad5bf"),Color("36629b"),Color("b23e34"),Color("428460")]

static func apply(root: Node3D) -> void:
	var cars: Array[Mesh] = []
	for paint in PAINTS:
		cars.append(_car(paint,cars.size()==3).mesh())
	var trucks := [_lorry(V.ENAMEL,Color("3c659a")),_lorry(Color("ae3129"),V.SILVER)]
	for car: MeshInstance3D in root.get_node("Traffic").get_children():
		var i := car.get_index()
		car.mesh = trucks[(i/3)%2] if i%3==0 else cars[i%cars.size()]
	for car: MeshInstance3D in root.get_node("Motorists").get_children():
		var i := car.get_index()
		if i==T.CARS-1:
			var express := _car(Color("e32922"),false)
			_labels(express,car.mesh)
			car.mesh = express.mesh()
		else:
			car.mesh = cars[i%cars.size()]
	for truck: MeshInstance3D in root.get_node("Haulage").get_children():
		truck.mesh = trucks[truck.get_index()%2]
	var buses := root.get_node("LineBus")
	var bus := _bus()
	_labels(bus,buses.get_child(0).mesh)
	var coach := bus.mesh()
	for vehicle: MeshInstance3D in buses.get_children():
		vehicle.mesh = coach
	_train(root.get_node("Railway"))
	preload("classic_farm.gd").apply(root)

# The sign indices depend on the imported atlas. Copy just the label quads
# from one WILDI estate and one bus rather than guessing their slot numbers.
static func _labels(m: M, source: Mesh) -> void:
	var data := source.surface_get_arrays(0)
	var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var ink: PackedColorArray = data[Mesh.ARRAY_COLOR]
	var i := 0
	while i+3<tags.size():
		if tags[i].y>=M.TEXT:
			m.panel(points[i],points[i+1],points[i+2],points[i+3],ink[i],roundi(tags[i].y),Vector2.ONE)
			i += 4
		else:
			i += 1

static func _chassis(size: Vector3, axles: Array, wheelbase: float) -> M:
	var m := M.new()
	var heavy := size!=T.ESTATE
	var shadow := Vector3.UP*(.11 if heavy else .072)
	var x := Vector3.RIGHT*(size.x*.5+.12)
	var z := Vector3.BACK*(size.z*.5+.1)
	m.quad(shadow-x-z,shadow+x-z,shadow+x+z,shadow-x+z,V.TARMAC)
	var r := .51 if heavy else .331
	for s: int in [-1,1]:
		for at: float in axles:
			var hub := Vector3(s*(size.x*.5-r*.24),r,at)
			var first := m.points.size()
			var out := Vector3.RIGHT*s*r*.32
			var a := Vector3.UP*r
			for j in range(1,9):
				var b := Vector3.UP.rotated(Vector3.RIGHT,TAU*j/8)*r
				m.quad(hub+a-out,hub+b-out,hub+b+out,hub+a+out,V.TARMAC)
				var face := hub+out
				m.quad(face+a,face+b,face+b*.55,face+a*.55,V.TARMAC)
				m.tri(face,face+a*.55,face+b*.55,V.TRIM if j%2 else V.SILVER)
				a = b
			var tag := -2.0+hub.x/wheelbase if at>0 else -1.0
			for i in range(first,m.points.size()):
				var offset := m.points[i]-hub
				m.uv[i] = Vector2(offset.y,offset.z)
				m.tags[i] = Vector2(tag,offset.x)
		for front in [true,false]:
			var p := T.bulb(heavy,front)*Vector3(s,1,1)
			var across := Vector3.RIGHT*(.26 if heavy else .19)
			var up := Vector3.UP*(.12 if heavy else .09)
			m.quad(p-across-up,p+across-up,p+across+up,p-across+up,V.HEAD if front else V.TAIL)
	return m

static func _car(paint: Color, saloon: bool) -> M:
	var m := _chassis(T.ESTATE,[-1.4,1.4],2.8)
	m.box(Vector3(0,.57,0),Vector3(1.86,.68,4.6),paint)
	var a := Vector3(.9,.91,-1.55 if saloon else -2.25)
	var b := Vector3(.9,.91,1.28)
	var c := Vector3(.74,1.50,.48)
	var d := Vector3(.74,1.50,-.92 if saloon else -1.91)
	m.tile = M.GLASS
	m.quad(a,b,c,d,V.WINDOW)
	var flip := Vector3(-1,1,1)
	m.quad(a*flip,b*flip,c*flip,d*flip,V.WINDOW)
	m.quad(a,a*flip,d*flip,d,V.WINDOW)
	m.quad(b,b*flip,c*flip,c,V.WINDOW)
	m.tile = M.PAINT
	m.quad(d,c,c*flip,d*flip,paint)
	return m

static func _lorry(cab: Color, canvas: Color) -> Mesh:
	var m := _chassis(T.LORRY,[-4.16,-2.76,4.35],7.81)
	m.box(Vector3(0,.82,0),Vector3(2.04,.58,11.55),V.TRIM)
	m.box(Vector3(0,2.47,-1.33),Vector3(2.55,2.72,9),canvas)
	m.box(Vector3(0,2.47,-5.85),Vector3(.07,2.60,.05),V.TRIM)
	m.box(Vector3(0,1.42,4.55),Vector3(2.48,1.53,2.68),cab)
	m.tile = M.GLASS
	m.box(Vector3(0,2.61,4.55),Vector3(2.42,.85,2.56),V.WINDOW)
	m.tile = M.PAINT
	m.box(Vector3(0,3.14,4.55),Vector3(2.48,.21,2.68),cab)
	return m.mesh()

static func _bus() -> M:
	var m := _chassis(T.BUS,[-3.14,2.95],6.09)
	m.box(Vector3(0,.83,0),Vector3(2.55,1.03,11.75),Color("20628a"))
	m.tile = M.GLASS
	m.box(Vector3(0,2.08,0),Vector3(2.48,1.48,11.72),V.WINDOW)
	m.tile = M.PAINT
	m.box(Vector3(0,2.98,0),Vector3(2.55,.32,11.77),V.ENAMEL)
	for s: int in [-1,1]:
		for j in 7:
			m.box(Vector3(1.25*s,2.08,(j-3)*1.91),Vector3(.055,1.48,.13),V.ENAMEL)
	return m

static func _train(rig: Node3D) -> void:
	# All trains share three parts, even across the two directions of travel.
	var bodies: Array[Mesh] = []
	for i in 3:
		var m := M.new()
		if i==2:
			m.transform.basis = Basis(Vector3.UP,PI)
		var end := 2.0 if i else Rail.HALF
		var mid := (end-Rail.HALF)*.5
		for side in [-1,1]:
			m.box(Vector3(side*Rail.BOGIE,.40,0),Vector3(2,.8,2.28),V.TARMAC)
		m.box(Vector3(0,1.25,0),Vector3(2*Rail.HALF,1.5,2.92),V.ENAMEL)
		m.box(Vector3(0,1.62,0),Vector3(2*Rail.HALF-.05,.34,3),V.TAIL)
		m.tile = M.GLASS
		m.box(Vector3(mid,2.58,0),Vector3(end+Rail.HALF,1.16,2.82),V.WINDOW)
		m.tile = M.PAINT
		m.box(Vector3(mid,3.51,0),Vector3(end+Rail.HALF,.70,2.86),V.ENAMEL)
		if i:
			var a := Vector3(2,3.86,1.43)
			var b := Vector3(5.5,2,1.43)
			var flip := Vector3(1,1,-1)
			m.quad(a,b,b*flip,a*flip,V.WINDOW)
			for s: int in [-1,1]:
				var side := Vector3(1,1,s)
				m.tri(a*side,b*side,Vector3(2,2,1.43*s),V.ENAMEL)
				m.box(Vector3(Rail.HALF,.96,.93*s),Vector3(.06,.25,.35),V.HEAD if i==1 else V.TAIL)
		bodies.append(m.mesh())
	for unit in rig.get_children():
		for car: MeshInstance3D in unit.get_children():
			car.mesh = bodies[1 if car.get_index()==0 else (2 if car.get_index()==Rail.CARS else 0)]
