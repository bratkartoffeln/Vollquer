extends RefCounted
## The two carriageways share the same few meshes. All headlights point
## along local +Z, all wheel contact patches sit on local y=0.
const Highway = preload("highway.gd")
const Workshop = preload("workshop.gd")
const Model = Workshop.Model
const TARMAC := Color("24282d")
const TRIM := Color("444950")
const SILVER := Color("a4a8a6")
const WINDOW := Color("345066")
const HEAD := Color("fff3cf")
const TAIL := Color("df2317")
const AMBER := Color("f49e26")
const ESTATE := Vector3(1.86,1.52,4.64)
const LORRY := Vector3(2.55,3.83,11.8)

static func build(course, opposite: Node3D, motorists: Node3D, haulage: Node3D) -> void:
	var cars: Array[Mesh] = []
	var trucks: Array[Mesh] = []
	for paint: Color in [Color("c4c6bc"),Color("334768"),Color("803531"),Color("3f6057")]:
		cars.append(_estate(paint))
	trucks.append(_lorry(Color("ece9df"),Color("385373")))
	trucks.append(_lorry(Color("832f26"),Color("b8b8b0")))
	var path := Highway.poses(course)
	# Vehicle0 passes the radar approach eight seconds into the clock.
	var radar: Transform3D = course.frame(Highway.RADAR_APPROACH)
	var lead := 0.0
	for i in path.size()-1:
		var a := radar.basis.z.dot(path[i].origin-radar.origin)
		var b := radar.basis.z.dot(path[i+1].origin-radar.origin)
		if a>=0 and b<0:
			lead = i+a/(a-b)
			break
	var period := (path.size()-1)*Highway.STEP/22.0
	_route(opposite,path,period,lead/(path.size()-1)+8.0/period)
	for i in 30:
		var mesh := trucks[(i/3)%2] if i%3==0 else cars[i%cars.size()]
		_add(opposite,mesh)
	# A common headway but different fleet sizes keep the slower lorries
	# and the estates staggered at the one-lane exit, on every lap.
	_convoy(course,motorists,1,3,.285,cars)
	_convoy(course,haulage,2,4,.28,trucks)

static func _add(rig: Node3D, mesh: Mesh) -> void:
	var car := MeshInstance3D.new()
	car.name = "Vehicle%d" % rig.get_child_count()
	car.mesh = mesh
	car.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(car)

static func _convoy(course, rig: Node3D, lane: int, count: int, phase: float, meshes: Array[Mesh]) -> void:
	var path := Highway.approach_poses(course)
	for i in path.size():
		path[i] = path[i].translated_local(Vector3.RIGHT*Highway.lane(lane))
	for d in range(Highway.FIRST+course.STEP,Highway.EXIT,course.STEP):
		var road: Transform3D = course.frame(d)
		var x := lerpf(Highway.lane(lane),Highway.lane(2),smoothstep(300,356,d))
		path.append(road.translated_local(Vector3.RIGHT*x))
	path.append_array(Highway.exit_poses(course))
	path = Highway.sample(path)
	for i in path.size():
		var delta := path[mini(i+1,path.size()-1)].origin-path[maxi(i-1,0)].origin
		path[i].basis = Basis.looking_at(-delta.slide(Vector3.UP))
	_route(rig,path,14.0*count,phase)
	for i in count:
		_add(rig,meshes[i%meshes.size()])

static func _route(rig: Node3D, path: Array[Transform3D], period: float, lead: float) -> void:
	rig.transform = Transform3D.IDENTITY
	for i in path.size():
		path[i].origin.y /= Model.Y
	for i in path.size():
		var delta := path[mini(i+1,path.size()-1)].origin-path[maxi(i-1,0)].origin
		var slope := atan2(delta.y,delta.slide(Vector3.UP).length())
		path[i].basis = path[i].basis.rotated(path[i].basis.x,slope)
	rig.set_meta("poses",path)
	rig.set_meta("period",period)
	rig.set_meta("lead",lead)

static func _plate(m: Model, at: Vector3) -> void:
	m.box(at,Vector3(.53,.13,.04),Color("eae8db"))
	m.box(at+Vector3(.225,0,0),Vector3(.065,.13,.05),Color("2451a2"))
	m.box(at+Vector3(-.03,0,0),Vector3(.33,.041,.045),TRIM)

static func _finish(m: Model, size: Vector3) -> Mesh:
	# One rounded shadow in chassis space follows the slope. Fade the
	# short penumbra towards the asphalt without a transparent pass.
	var center := Vector3.UP*(.11 if size==LORRY else .072)
	var core := size*.5-Vector3(.26,0,.26)
	var previous := Vector3.ZERO
	var outer := Vector3.ZERO
	m.tile = Model.ASPHALT
	for i in 17:
		var angle := TAU*(i+.5)/16
		var normal := Vector3(cos(angle),0,sin(angle))
		var edge := center+normal.sign()*core+normal*.32
		var rim := edge+normal*.54
		if i:
			m.tri(center,previous,edge,Color("303137"))
			m.quad(previous,edge,rim,outer,Color("303137"))
			m.ink[-2] = Color("66676c")
			m.ink[-1] = Color("66676c")
		previous = edge
		outer = rim
	# Distinguish moving traffic from roofs in the camera cutaway.
	for i in m.tags.size():
		m.tags[i].x = 3.25
	return m.mesh()

static func _estate(paint: Color) -> Mesh:
	var m := Model.new()
	m.box(Vector3(0,.57,0),Vector3(1.86,.6,4.48),paint)
	m.box(Vector3(0,.38,0),Vector3(1.83,.21,4.64),TRIM)
	m.box(Vector3(0,.83,1.66),Vector3(1.81,.16,1.16),paint,Basis(Vector3.RIGHT,.063))
	# A raked screen, long cargo roof and upright glazed tailgate.
	m.tile = Model.GLASS
	m.quad(Vector3(-.9,.92,1.25),Vector3(.9,.92,1.25),Vector3(.78,1.46,.44),Vector3(-.78,1.46,.44),WINDOW)
	m.quad(Vector3(-.9,.85,-2.23),Vector3(.9,.85,-2.23),Vector3(.78,1.46,-1.89),Vector3(-.78,1.46,-1.89),WINDOW)
	for x: int in [-1,1]:
		m.quad(Vector3(.9*x,.85,-2.23),Vector3(.9*x,.85,1.25),Vector3(.78*x,1.46,.44),Vector3(.78*x,1.46,-1.89),WINDOW)
	m.tile = Model.PAINT
	m.box(Vector3(0,1.46,-.74),Vector3(1.59,.12,2.38),paint)
	m.box(Vector3(0,.7,2.25),Vector3(.89,.18,.04),TARMAC)
	m.box(Vector3(0,1.41,-1.98),Vector3(.63,.06,.065),TAIL)
	m.beam(Vector3(.25,.9,-2.22),Vector3(-.47,1.08,-2.13),.04,TARMAC)
	for x: int in [-1,1]:
		for z: float in [-1.49,1.43]:
			Workshop.wheel(m,Vector3(.85*x,.332,z),.332,TARMAC,SILVER)
		m.beam(Vector3(.88*x,.86,1.27),Vector3(.76*x,1.47,.45),.09,paint)
		m.beam(Vector3(.88*x,.86,-2.22),Vector3(.76*x,1.47,-1.88),.14,paint)
		for z: float in [-1.27,-.23]:
			m.beam(Vector3(.9*x,.86,z),Vector3(.78*x,1.46,z),.085,TRIM)
			m.box(Vector3(.94*x,.76,z+.2),Vector3(.04,.055,.18),TRIM)
		m.box(Vector3(.68*x,1.552,-.74),Vector3(.06,.08,2.16),TRIM)
		m.box(Vector3(.93*x,.56,0),Vector3(.06,.09,4.41),TRIM)
		m.box(Vector3(.991*x,.98,.79),Vector3(.25,.14,.18),paint)
		m.box(Vector3(.67*x,.7,2.25),Vector3(.41,.19,.04),Model.glow(HEAD))
		m.box(Vector3(.84*x,.7,2.26),Vector3(.09,.19,.04),AMBER)
		m.box(Vector3(.74*x,.67,-2.25),Vector3(.38,.31,.05),Model.glow(TAIL))
		m.box(Vector3(.74*x,.79,-2.26),Vector3(.38,.07,.05),AMBER)
	_plate(m,Vector3(0,.67,-2.25))
	return _finish(m,ESTATE)

# A rigid three-axle curtainsider. Model the straps, door hinges and
# underride bar on the back, the part seen when catching up to a lorry.
static func _lorry(cab: Color, canvas: Color) -> Mesh:
	var m := Model.new()
	m.box(Vector3(0,.84,0),Vector3(1.91,.54,11.37),TRIM)
	m.tile = Model.FABRIC
	m.box(Vector3(0,2.46,-1.33),Vector3(2.5,2.64,9.0),canvas)
	m.tile = Model.PAINT
	m.box(Vector3(0,3.78,-1.33),Vector3(2.55,.1,9.0),canvas.lightened(.23))
	m.box(Vector3(0,2.48,-5.84),Vector3(2.47,2.5,.07),Color("d4d4cf"))
	m.box(Vector3(0,.53,-5.79),Vector3(2.35,.17,.19),SILVER)
	m.box(Vector3(0,1.45,4.6),Vector3(2.5,1.59,2.49),cab)
	m.box(Vector3(0,.58,5.68),Vector3(2.52,.38,.43),TRIM)
	m.tile = Model.GLASS
	m.box(Vector3(0,2.66,4.7),Vector3(2.45,.94,2.2),WINDOW)
	m.tile = Model.PAINT
	m.box(Vector3(0,2.64,3.68),Vector3(2.5,1.09,.61),cab)
	m.box(Vector3(0,3.15,4.6),Vector3(2.52,.22,2.49),cab)
	m.box(Vector3(0,3.42,4.36),Vector3(2.41,.4,1.98),cab,Basis(Vector3.RIGHT,.23))
	m.box(Vector3(0,3.66,4.34),Vector3(1.18,.06,.88),TRIM,Basis(Vector3.RIGHT,.23))
	m.box(Vector3(0,1.52,5.85),Vector3(1.51,1.16,.06),TARMAC)
	for i in 5:
		m.box(Vector3(0,1.16+.2*i,5.88),Vector3(1.46,.04,.04),SILVER)
	for x: int in [-1,1]:
		for z: float in [-4.16,-2.76,4.35]:
			Workshop.wheel(m,Vector3(1.09*x,.51,z),.51,TARMAC,SILVER)
		m.box(Vector3(1.06*x,.81,.62),Vector3(.36,.67,3.94),SILVER)
		m.box(Vector3(1.21*x,2.68,5.78),Vector3(.12,.94,.13),cab)
		m.box(Vector3(1.4*x,2.55,5.65),Vector3(.3,.62,.16),TRIM)
		m.box(Vector3(.95*x,.66,5.9),Vector3(.47,.19,.06),Model.glow(HEAD))
		m.box(Vector3(1.25*x,1.11,-1.33),Vector3(.05,.19,9.0),SILVER)
		m.box(Vector3(1.25*x,3.71,-1.33),Vector3(.05,.08,9.0),SILVER)
		for i in 10:
			var z := -5.76+.98*i
			m.box(Vector3(1.256*x,1.44,z),Vector3(.04,.45,.055),TRIM)
			m.box(Vector3(1.26*x,1.39,z),Vector3(.05,.1,.079),SILVER)
			if i%3==0:
				m.box(Vector3(1.27*x,1.09,z),Vector3(.04,.09,.16),Model.glow(AMBER))
		m.box(Vector3(.33*x,2.49,-5.89),Vector3(.049,2.42,.04),TRIM)
		m.box(Vector3(.42*x,1.65,-5.89),Vector3(.29,.09,.05),TRIM)
		m.box(Vector3(1.17*x,2.48,-5.89),Vector3(.07,2.42,.04),TAIL)
		for y: float in [1.53,2.37,3.23]:
			m.box(Vector3(1.08*x,y,-5.89),Vector3(.32,.08,.05),SILVER)
		m.box(Vector3(.94*x,.89,-5.79),Vector3(.53,.25,.13),Model.glow(TAIL))
		m.box(Vector3(1.13*x,.89,-5.83),Vector3(.14,.25,.09),AMBER)
	_plate(m,Vector3(0,.94,-5.71))
	return _finish(m,LORRY)
