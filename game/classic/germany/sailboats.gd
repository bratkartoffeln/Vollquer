extends Node3D
## Sailing dinghies share the course clock and inherit the reflection
## of Terrain. They are scenery and need no replicated actor slots.
const M = preload("model.gd")
const Land = preload("land.gd")
const Level = preload("../../tracks/level.gd")
const EffectView = preload("../../tracks/effect_view.gd")
const CENTRES := [Vector2(315,-320),Vector2(358,-266),Vector2(395,-365),Vector2(675,-250),Vector2(852,-148)]
const RADII := [Vector2(19,7),Vector2(16,21),Vector2(23,14),Vector2(42,19),Vector2(25,27)]
const PERIOD := [48.0,66.0,73.0,85.0,98.0]
const TRIM := [Color("315272"),Color("934737"),Color("395c52"),Color("a75230"),Color("306378")]
const CANVAS := Color("f5f2e7")
const BERGSEE_COUNT := 3
var fleet: Array[Node3D] = []

func build(parent: Node3D) -> void:
	name = "Sailing"
	parent.add_child(self)
	var lake := parent.get_node_or_null("Birkensee") as Node3D
	for i in CENTRES.size():
		if i>=BERGSEE_COUNT and not lake:
			break
		var m := M.new()
		_hull(m,TRIM[i])
		_rig(m,TRIM[i])
		var boat := m.node(self if i<BERGSEE_COUNT else lake,"Sailboat%d"%i,pose(i,0))
		boat.extra_cull_margin = 8

func _process(_delta: float) -> void:
	var level := owner as Level
	if not level:
		return
	for i in get_child_count():
		(get_child(i) as Node3D).transform = pose(i,level.clock)

# Reuse the mirrored diorama's frustum and interpolation clock. The
# broad phase uses the whole sailing circuit so a hidden boat can return
# to the camera even if its last rendered position is far behind us.
func project(frame: Transform3D,planes: Array[Plane],clock: float) -> void:
	if fleet.is_empty():
		var lake := get_node_or_null("../Birkensee")
		for i in CENTRES.size():
			var parent := self if i<BERGSEE_COUNT else lake
			if not parent:
				break
			var boat := parent.get_node_or_null("Sailboat%d"%i) as Node3D
			if not boat:
				break
			boat.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			fleet.append(boat)
	for i in fleet.size():
		var water := Land.WATER if i<BERGSEE_COUNT else Land.BIRCH_LEVEL
		var centre := frame*Vector3(CENTRES[i].x,water+4.5,CENTRES[i].y)
		var boat := fleet[i]
		if not EffectView.sphere(planes,centre,maxf(RADII[i].x,RADII[i].y)+8):
			boat.hide()
			continue
		var location := pose(i,clock)
		var p := location.origin
		boat.visible = EffectView.sphere(planes,frame*Vector3(p.x,water+4.5,p.z),8)
		if boat.visible:
			boat.transform = location

static func pose(i: int,t: float) -> Transform3D:
	var angle: float = PI+i*1.6+t*TAU/PERIOD[i]
	var course := .31 if i==0 else .0
	var p: Vector2 = CENTRES[i]+(Vector2.from_angle(angle)*RADII[i]).rotated(course)
	var bow: Vector2 = (Vector2.from_angle(angle+PI*.5)*RADII[i]).rotated(course)
	var hull := Basis(Vector3.UP,atan2(-bow.x,-bow.y))
	var roll := .09*cos(angle)+.035*sin(2.4*t+i)
	hull = hull.rotated(hull.z,roll).rotated(hull.x,.018*cos(t*1.9+i))
	var water := (Land.WATER if i<BERGSEE_COUNT else Land.BIRCH_LEVEL)+.048*sin(t*2.7+i)
	return Transform3D(Basis.from_scale(Vector3(1,M.Y,1))*hull,Vector3(p.x,water*M.Y,p.y))

func _hull(m: M,tint: Color) -> void:
	# Round bilges taper from a narrow transom to a raised stem.
	for side in [-1,1]:
		var last: Vector3
		var chine: Vector3
		for j in 11:
			var u := j*.1
			var width := 1.17*(1-u*u)*(.68+.98*u)
			var rail := Vector3(width*side,.62+.29*u*u,3.35-7*u)
			var bottom := Vector3(rail.x*.67,-.39,rail.z)
			if j:
				m.quad(last,rail,bottom,chine,CANVAS)
				m.quad(last,rail,Vector3(0,rail.y,rail.z),Vector3(0,last.y,last.z),Color("b49b79"))
				m.beam(last,rail,.088,tint)
			else:
				m.tri(rail,bottom,Vector3(0,rail.y,rail.z),CANVAS)
				m.tri(bottom,Vector3(0,bottom.y,bottom.z),Vector3(0,rail.y,rail.z),CANVAS)
			last = rail
			chine = bottom
		m.bar(Vector3(side*.92,.66,.42),Vector3(0,7.7,-.85),.015,Color("696b6b"),4)
	m.box(Vector3(0,.68,1.59),Vector3(1.29,.076,2.1),Color("585651"))

func _rig(m: M,tint: Color) -> void:
	var alloy := Color("999b98")
	m.bar(Vector3(0,.66,-.85),Vector3(0,9.25,-.85),.056,alloy)
	m.bar(Vector3(0,1.63,-.85),Vector3(.74,1.63,3.17),.048,alloy)
	m.tile = M.FABRIC
	# Cambered mainsail and jib, with a narrow coloured head panel.
	for jib in [false,true]:
		var tack := Vector3(0,1,-3.53) if jib else Vector3(.02,1.71,-.78)
		var clew := Vector3(.37,1.51,-1) if jib else Vector3(.71,1.71,2.99)
		var peak := Vector3(0,7.8,-.94) if jib else Vector3(0,9.06,-.78)
		for j in 6:
			var p := tack.lerp(clew,j/6.0)+Vector3.RIGHT*.24*sin(PI*j/6)
			var q := tack.lerp(clew,(j+1)/6.0)+Vector3.RIGHT*.24*sin(PI*(j+1)/6)
			var a := p.lerp(peak,.81)
			var b := q.lerp(peak,.81)
			m.quad(p,q,b,a,CANVAS)
			m.tri(a,b,peak,CANVAS if jib else tint)
