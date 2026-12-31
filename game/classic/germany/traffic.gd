extends RefCounted
## The two carriageways share the same few meshes. All headlights point
## along local +Z, all wheel contact patches sit on local y=0.
const Highway = preload("highway.gd")
const Vehicles = preload("vehicles.gd")
const Model = Vehicles.Model
const ESTATE := Vector3(1.86,1.52,4.64)
const BUS := Vector3(2.55,3.25,11.8)
const LORRY := Vector3(2.55,3.83,11.8)

# Nominal cruising speeds are the route length divided by fleet travel time.
const HEADWAY := 7.1 # Same cruising speeds on the longer motorway.
const CARS := 11
const TRUCKS := 14
const BUSES := 4
const ONCOMING := 30 # Ten per lane. No contacts or LAN state on this side.
const CUT_IN := 72.0 # Last stretch before the painted island, in metres.

# Progress on the sampled lane at a fixed road cross-section. The
# incoming curve has a different arc length on every lane.
static func _crossing(path: Array[Transform3D], gate: Transform3D) -> float:
	for i in path.size()-1:
		var a := gate.basis.z.dot(path[i].origin-gate.origin)
		var b := gate.basis.z.dot(path[i+1].origin-gate.origin)
		if a>=0 and b<0:
			return (i+a/(a-b))/(path.size()-1)
	return 0.0

static func build(course, opposite: Node3D, motorists: Node3D, haulage: Node3D) -> void:
	var cars: Array[Mesh] = []
	var trucks: Array[Mesh] = []
	for paint: Color in [Color("c4c6bc"),Color("334768"),Color("803531"),Color("3f6057")]:
		cars.append(_passenger(paint,Vehicles.SALOON if cars.size()==3 else Vehicles.ESTATE))
	trucks.append(_lorry(Color("ece9df"),Color("385373")))
	trucks.append(_lorry(Color("832f26"),Color("b8b8b0")))
	var path := Highway.poses(course)
	# Vehicle0 passes the radar approach eight seconds into the clock.
	var lead := _crossing(path,course.frame(Highway.RADAR_APPROACH))
	var period := (path.size()-1)*Highway.STEP/22.0
	_route(opposite,path,period,lead+8.0/period)
	for i in ONCOMING:
		var mesh := trucks[(i/3)%2] if i%3==0 else cars[i%cars.size()]
		_add(opposite,mesh)
	preload("horns.gd").bake(motorists)
	# Stagger the lead vehicles enough to separate the two columns
	# already sharing the service road, keeping the start grid clear.
	_convoy(course,motorists,1,CARS-1,40,cars)
	# Keep the fast estate out of the opposing traffic mesh pool.
	var estate := Model.new()
	Vehicles.car(estate,Color("d92020"),Vehicles.ESTATE,true)
	for side in [-1,1]:
		estate.label(Vector3(side*.944,.636,-.17),"WILDI",1.24,.31,Color.WHITE,Basis(Vector3.UP,side*PI*.5))
	estate.label(Vector3(0,1.522,-.68),"WILDI",1.16,.42,Color.WHITE,Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.UP,PI))
	_add(motorists,_finish(estate,ESTATE))
	_convoy(course,haulage,2,TRUCKS,16,trucks)

const FLASH := 1
const BRAKE := 2
const TRUCK := 4
# Vehicle fronts face +Z. The right-hand lens is on local -X.
const RIGHT := 8
const LEFT := 16
const HAZARDS := LEFT | RIGHT

static func indicator(truck: bool,front: bool) -> Vector3:
	if front:
		return Vector3(1.05,.99,5.97) if truck else Vector3(.80,.71,2.35)
	return Vector3(1.15,.92,-5.91) if truck else Vector3(.80,.73,-2.35)

# Keep one state per vehicle. Each viewport projects the same warning at
# its own interpolated pose without attaching lights to every mesh.
static func warn(vehicle: Node3D,truck: bool,flash: bool,brake: bool,indicators: int) -> void:
	var state := indicators | (FLASH if flash else 0) | (BRAKE if brake else 0)
	if state and truck:
		state |= TRUCK
	if vehicle.get_meta(&"warning_lights",0)!=state:
		vehicle.set_meta(&"warning_lights",state)

static func bulb(truck: bool,front: bool) -> Vector3:
	if front:
		return Vector3(.95,.66,5.97) if truck else Vector3(.59,.68,2.34)
	return Vector3(.94,.89,-5.90) if truck else Vector3(.63,.68,-2.34)

static func _add(rig: Node3D, mesh: Mesh) -> void:
	var car := MeshInstance3D.new()
	car.name = "Vehicle%d" % rig.get_child_count()
	car.mesh = mesh
	car.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(car)

# The right doors meet the stop before the road curls under the motorway.
# Sample in metres so braking and the merge use the same units as traffic.
static func bus_route(course, rig: Node3D) -> void:
	var raw: Array[Transform3D] = []
	var metres := 0.0
	for d in range(6200,Highway.JOIN,course.STEP):
		var curb := smoothstep(6460,6500,d)*(1-smoothstep(6524,6568,d))
		var x := 2.65+1.23*curb
		x += 1.65*smoothstep(Highway.Course.LOOP,Highway.RAMP,d)
		x += (Highway.RIGHT+Highway.ENTRY_WIDTH*.5-4.3)*smoothstep(Highway.RAMP,Highway.JOIN,d)
		var pose: Transform3D = course.frame(d).translated_local(Vector3.RIGHT*x)
		if not raw.is_empty():
			metres += raw.back().origin.distance_to(pose.origin)
		raw.append(pose)
		if d==6512:
			rig.set_meta("stop",metres)
		if d==Highway.Course.LOOP+40:
			rig.set_meta("bend",metres)
	rig.set_meta("entry",metres+raw.back().origin.distance_to(course.frame(Highway.JOIN)*Vector3(Highway.RIGHT+Highway.ENTRY_WIDTH*.5,0,0)))
	for d in range(Highway.FIRST,0,course.STEP):
		var pose: Transform3D = course.frame(d)
		var x := lerpf(Highway.RIGHT+Highway.ENTRY_WIDTH*.5,Highway.lane(2),smoothstep(78,157,pose.origin.x-Highway.WEST))
		raw.append(pose.translated_local(Vector3.RIGHT*x))
	_append_highway(course,rig,raw,2)
	var path := Highway.sample(raw)
	_align(path)
	_route(rig,path,(path.size()-1)*Highway.STEP/21.0,0)
	var body := Model.new()
	Vehicles.coach(body)
	var coach := _finish(body,BUS)
	for i in BUSES:
		_add(rig,coach)

static func _append_highway(course, rig: Node3D, path: Array[Transform3D], lane: int) -> void:
	for d in course.stations():
		if d>=Highway.EXIT:
			break
		var road: Transform3D = course.frame(d)
		path.append(road.translated_local(Vector3.RIGHT*Highway.exit_lane(course,d,lane)))
	var ramp := Highway.exit_poses(course)
	var length := 0.0
	for i in range(1,ramp.size()):
		length += ramp[i].origin.distance_to(ramp[i-1].origin)
	rig.set_meta("off_ramp",length)
	path.append_array(ramp)

static func _convoy(course, rig: Node3D, lane: int, count: int, station: int, meshes: Array[Mesh]) -> void:
	var path := Highway.approach_poses(course)
	for i in path.size():
		path[i] = path[i].translated_local(Vector3.RIGHT*Highway.lane(lane))
	for d in range(Highway.FIRST+course.STEP,0,course.STEP):
		var road: Transform3D = course.frame(d)
		path.append(road.translated_local(Vector3.RIGHT*Highway.lane(lane)))
	_append_highway(course,rig,path,lane)
	path = Highway.sample(path)
	_align(path)
	_route(rig,path,HEADWAY*count,_crossing(path,course.frame(station)))
	for i in count:
		_add(rig,meshes[i%meshes.size()])

static func _align(path: Array[Transform3D]) -> void:
	for i in path.size():
		var delta := path[mini(i+1,path.size()-1)].origin-path[maxi(i-1,0)].origin
		path[i].basis = Basis.looking_at(-delta.slide(Vector3.UP))

# Build the estate's own line from the converted road. The motorway is
# straight here, but the normal car path already changes lanes twice.
# Stay left through both changes and cut across just before the island.
static func passing_lane(cars: Array, gate: Vector3) -> Array[Transform3D]:
	var raw: Array[Transform3D] = []
	var start := gate.z-3*Highway.LANE_WIDTH
	for tr: Transform3D in cars:
		var before := gate.x-tr.origin.x
		if before>302:
			tr = tr.translated_local(Vector3.RIGHT*Highway.LANE_WIDTH)
		elif before>0:
			tr.origin.z = lerpf(gate.z-3.0,start,smoothstep(0,CUT_IN,before))
		else:
			# Tuck in at the guardrail tip, then leave extra room
			# for the lorry overhang in the depot turn.
			var room := 3.0-.14*smoothstep(14,26,-before)+.54*smoothstep(32,56,-before)
			tr = tr.translated_local(Vector3.RIGHT*room)
		raw.append(tr)
	# Measure the outside arc separately. Speed, wheel rotation and
	# stopping distances must all use metres on the actual path.
	var path := Highway.sample(raw)
	_align(path)
	_pitch(path,false)
	return path

static func _route(rig: Node3D, path: Array[Transform3D], period: float, lead: float) -> void:
	rig.transform = Transform3D.IDENTITY
	for i in path.size():
		path[i].origin.y /= Model.Y
	_pitch(path,rig.name==&"LineBus")
	rig.set_meta("poses",path)
	rig.set_meta("period",period)
	rig.set_meta("lead",lead)

static func _pitch(path: Array[Transform3D], bus: bool) -> void:
	for i in path.size():
		var delta := path[mini(i+1,path.size()-1)].origin-path[maxi(i-1,0)].origin
		var slope := atan2(delta.y,delta.slide(Vector3.UP).length())
		path[i].basis = path[i].basis.rotated(path[i].basis.x,-slope if bus else slope)

static func _finish(m: Model, size: Vector3) -> Mesh:
	# One rounded shadow in chassis space follows the slope. Fade the
	# short penumbra towards the asphalt without a transparent pass.
	var center := Vector3.UP*(.11 if size==LORRY or size==BUS else .072)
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
	m.simplify(.16)
	return m.mesh()

static func _passenger(paint: Color,style: int) -> Mesh:
	var m := Model.new()
	Vehicles.car(m,paint,style,true)
	return _finish(m,ESTATE)

static func _lorry(cab: Color, canvas: Color) -> Mesh:
	var m := Model.new()
	Vehicles.lorry(m,cab,canvas,true)
	return _finish(m,LORRY)
