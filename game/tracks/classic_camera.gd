extends "../drive/chase.gd"
## The imported courses use a 36 Hz chase camera with a moving pivot.
const Level = preload("level.gd")
const UNIT := 0.045
const MAP_Y := 0.021
const LIFTOFF := preload("flight.gd").CLEARANCE
# Vertical focal lengths and image heights from 0x43dfac, 0x43e0df and
# 0x43e213. Keep the vertical framing in wide and split viewports.
const FOCAL_Y := [164.0,425.0,550.0]
const VERTICAL_FOV := [
	2.0*rad_to_deg(atan(100.0/FOCAL_Y[0])),
	2.0*rad_to_deg(atan(240.0/FOCAL_Y[1])),
	2.0*rad_to_deg(atan(300.0/FOCAL_Y[2])),
]
const DEPTH := [25,10,10]
const CELL := 12.0
var resolution := 2
var sector := -1
var timer := 0.0
var elevation := 400.0
var adjustment := 0.0
var tilt := 0.0
var last_pitch := 0.0
var accident := 0.0
var distance_units := 400
var pivot := 0.0
var arm := 0.0
var azimuth := 0.0
var angle := 42.0
var behind := 200.0
var frame_step := 0.0
var older := Vector3.ZERO
var older_arm := 0.0
var older_yaw := 0.0
var previous := Vector3.ZERO
var prior_arm := 0.0
var prior_yaw := 0.0
var cells := {}
var terrain := Transform3D.IDENTITY

# Keep physics in its existing map coordinates. Project scenery vertically
# around this driver's wheels and move the other vehicle models as a unit.
func scenery(enabled: bool) -> void:
	terrain = Transform3D.IDENTITY
	if enabled:
		terrain.basis.y.y = UNIT/MAP_Y
		terrain.origin.y = ground_y*(1-UNIT/MAP_Y)

# Sample a chord through the axle area. A single triangle normal changes
# instantly at its edge. The two ends of the chord cross it gradually.
static func _slope(level: Level, center: Vector3, offset: Vector3, fallback: float) -> float:
	var grid := level.surface_grid
	var a := grid.contact(center-offset,level.reflected,true)
	var b := grid.contact(center+offset,level.reflected,true)
	var distance := offset.length()
	# Fade a steep or disconnected end out instead of snapping from
	# a two-sided measurement to the opposite end at one threshold.
	var left := 0.0
	var right := 0.0
	if a.x>=0 and a.x<30:
		left = 1.0-smoothstep(0.55,0.85,absf(a.y-center.y)/distance)
	if b.x>=0 and b.x<30:
		right = 1.0-smoothstep(0.55,0.85,absf(b.y-center.y)/distance)
	if left+right<=0:
		return fallback
	var rise := (center.y-a.y)*left if left>0 else 0.0
	if right>0:
		rise += (b.y-center.y)*right
	return rise*UNIT/((left+right)*distance*MAP_Y)

# Local transform around the underside, before shifting the model into
# camera space. The surface strips use the original (uniform) model
# units and can have either winding. Blend out above the landing.
static func alignment(level: Level, center: Vector3, axes: Basis) -> Transform3D:
	var grid := level.surface_grid
	if not grid or axes.y.y<0.45:
		return Transform3D.IDENTITY
	var road := grid.contact(center,level.reflected,true)
	var gap := center.y-road.y
	if road.x<0 or road.x>=30 or gap< -35*MAP_Y or gap>=LIFTOFF:
		return Transform3D.IDENTITY
	var normal := grid.face_normal(center,level.reflected)
	normal *= signf(normal.y)
	if normal.y<0.45:
		normal = Vector3.UP
	# Render interpolation can shorten the basis vectors in a turn.
	axes = axes.orthonormalized()
	var forward := -axes.z.slide(Vector3.UP).normalized()
	var right := forward.cross(Vector3.UP)
	var at := Vector3(center.x,road.y,center.z)
	var grade := _slope(level,at,forward*1.65,-forward.dot(normal)/normal.y)
	var bank := _slope(level,at,right*0.9,-right.dot(normal)/normal.y)
	normal = (Vector3.UP-forward*grade-right*bank).normalized()
	forward.y = grade
	var target := Basis.looking_at(forward,normal)
	# Release the pitch and roll during small hops, before the flight
	# controller takes over. Never pull a lifted car down to the road.
	var amount := 1.0-smoothstep(0.0,LIFTOFF,gap)
	var inverse := axes.transposed()
	var rise := maxf(0,-gap)*UNIT/MAP_Y
	return Transform3D(inverse*axes.slerp(target,amount),inverse.y*rise)

func vehicle(node: Node3D, center := Vector3.INF, level: Level = null) -> void:
	if not is_instance_valid(node) or not node.visible:
		return
	var pose := node.get_global_transform_interpolated()
	if not center.is_finite():
		center = pose.origin
	var delta := pose.basis.inverse()*(terrain*center-pose.origin)
	var adjustment := Transform3D.IDENTITY
	if level and terrain.basis.y.y>1 and node.get_child(0).scale.y>0.5:
		adjustment = alignment(level,center,pose.basis)
	for part: Node3D in node.get_children():
		if part.has_meta("mount"):
			var mount: Vector3 = part.get_meta("mount")
			part.position = adjustment*mount+delta
			var steering: Basis = part.get_meta("steering",Basis.IDENTITY)
			var shape := preload("squash.gd").SCALE if part.scale.y<0.5 else Vector3.ONE
			part.basis = adjustment.basis*steering*Basis.from_scale(shape)

# 0x44a3eb adds the mode's depth offset before dividing X and Y.
# Moving the eye back along local Z gives the same projection in front.
func _view(origin: Vector3, angles: Vector3) -> void:
	rotation = angles
	position = origin+basis.z*(DEPTH[resolution]*UNIT)
	fov = VERTICAL_FOV[resolution]

func reset(yaw: float) -> void:
	super.reset(yaw)
	timer = 0
	sector = -1
	adjustment = 0
	accident = 0
	tilt = 0
	last_pitch = 0
	distance_units = 400
	azimuth = yaw
	arm = yaw
	pivot = 400
	behind = 200
	angle = 42
	_restart_blend()

func grid() -> void:
	pivot = 1400
	tilt = 450
	angle = 87
	_restart_blend()

func _restart_blend() -> void:
	frame_step = 0
	_snapshot()
	older = previous
	older_yaw = prior_yaw
	older_arm = prior_arm

func _snapshot() -> void:
	older = previous
	older_yaw = prior_yaw
	older_arm = prior_arm
	previous = Vector3(pivot,behind,angle)
	prior_yaw = azimuth
	prior_arm = arm

# Index wheel contacts locally. A nearest-centre lookup would switch camera
# settings under a bridge or on the adjacent arm of a fork.
func bind_course(level: Level) -> void:
	cells.clear()
	if level.sectors.size()*3!=level.road.size():
		return
	for i in level.sectors.size():
		if level.sectors[i]<0:
			continue
		var j := i*3
		var lo := level.road[j].min(level.road[j+1]).min(level.road[j+2])/CELL
		var hi := level.road[j].max(level.road[j+1]).max(level.road[j+2])/CELL
		if hi.x-lo.x>32 or hi.z-lo.z>32:
			continue
		for x in range(floori(lo.x),floori(hi.x)+1):
			for z in range(floori(lo.z),floori(hi.z)+1):
				var key := Vector2i(x,z)
				if not cells.has(key):
					cells[key] = []
				cells[key].append(i)

func locate(level: Level, point: Vector3) -> int:
	if not point.is_finite():
		return -1
	var key := Vector2i(floori(point.x/CELL),floori(point.z/CELL))
	var probe := Vector3.UP*0.12
	for i: int in cells.get(key,[]):
		var j := i*3
		if Geometry3D.segment_intersects_triangle(point+probe,point-probe,
				level.road[j],level.road[j+1],level.road[j+2])!=null:
			return level.sectors[i]
	return -1

static func offset(code: int) -> float:
	if code<0 or code>20:
		return 0
	return (code-10)*50 if code>10 else -code*50

# Height and distance are in original map units, tilt in tenths of a degree.
# The arm uses the old heading. Only then does the view turn toward the car.
func step(yaw: float, y: float, nose: float, kmh: float, road: float, code: int,
		starting: bool, crash: bool) -> void:
	_snapshot()
	last_pitch = nose
	arm = azimuth
	behind = distance_units*0.5
	azimuth = lerp_angle(azimuth,yaw,0.125)
	accident = lerpf(accident,150,1.0/30) if crash else accident*0.98
	var across := sin(azimuth-road)
	var side := 100*across*across
	var delay := 25.0 if starting else 10.0
	var body := y/MAP_Y+5
	var old_height := elevation-body
	tilt += (0.5*(old_height-400)+3*side+rad_to_deg(nose)*2-tilt)/delay
	angle = 42+(tilt+accident)*0.1
	# Both tests are intentional. The original corrects an overshoot on
	# the way up immediately, and one on the way down on the next step.
	var target := offset(code)
	if adjustment<target:
		adjustment += kmh/3
	if adjustment>target:
		adjustment -= kmh/3
	pivot = maxf(200,old_height+(400+2*side-adjustment-old_height)/delay)
	elevation = body+pivot
	distance_units = int(distance_units+0.1*(400-2*side-distance_units))

func advance(dt: float, level: Level, contact: Vector3, yaw: float, y: float,
		nose: float, kmh: float, starting: bool, crash: bool) -> void:
	if sector<0:
		sector = locate(level,contact)
		if sector<0:
			sector = level.route.size()-1
		elevation = y/MAP_Y+5+pivot
	frame_step = dt*36
	timer += frame_step
	while timer>=1-1e-8:
		timer -= 1
		var found := locate(level,contact)
		if found>=0:
			sector = found
		var road := level.recovery_angles[sector] if sector>=0 and sector<level.recovery_angles.size() else yaw
		var code := level.camera_codes[sector] if sector>=0 and sector<level.camera_codes.size() else 0
		step(yaw,y,nose,kmh,road,code,starting,crash)

func retry(grid_pose: Transform3D) -> void:
	# State 7 leaves the fixed points views. Frame the gate from behind.
	ground_y = grid_pose.origin.y
	scenery(true)
	var yaw := grid_pose.basis.get_euler().y
	_view(terrain*grid_pose.origin+Vector3(0,400,480).rotated(Vector3.UP,yaw)*UNIT,
			Vector3(-deg_to_rad(54),yaw,0))

func results(grid_pose: Transform3D, level: Level, ground: float, data: PackedFloat32Array, page := 0) -> void:
	ground_y = ground
	var side := -1.0 if level.reflected else 1.0
	var j := level.course_index*5
	if data.size()==105:
		j = j*3+5*page
	if j>=0 and j+5<=data.size():
		# 0x4371ec. Project the whole scene about the same wheel height.
		scenery(true)
		var bob := 8*sin(level.clock*36*0.05)
		_view(terrain*Vector3((data[j]-25600)*UNIT*side,(data[j+1]+bob)*MAP_Y,(data[j+2]-25600)*UNIT),
				Vector3(-data[j+3],(data[j+4]-PI)*side,0))
		var gate := transform.affine_inverse()*(terrain*grid_pose.origin)
		if (page>0 and data.size()==105) or (gate.z<0 and absf(gate.x)<-gate.z*0.88 and absf(gate.y)<-gate.z*0.48):
			return
	# Some first views show a landmark far from the line. In that case
	# frame the finish locally and keep mesh edges out of the wide view.
	var narrow := level.course_index in [1,3,4]
	var offset := Vector3(-5*side,26,13) if narrow else Vector3(-16*side,40,21)
	var arm_yaw := grid_pose.basis.get_euler().y+side*0.18
	_view(grid_pose.origin+offset.rotated(Vector3.UP,arm_yaw),Vector3(-deg_to_rad(63),arm_yaw,0))

func present(center: Vector3, rear: bool, lift_units := 0.0, fraction := 1.0) -> void:
	# The interpolated vehicle is up to one physics tick behind the
	# simulation. That tick can straddle a 36 Hz camera boundary.
	var phase := timer-(1-fraction)*frame_step
	var early := phase<0
	var t := clampf(phase+1 if early else phase,0,1)
	var values := older.lerp(previous,t) if early else previous.lerp(Vector3(pivot,behind,angle),t)
	var turn := PI if rear else 0.0
	var bearing := lerp_angle(older_arm,prior_arm,t) if early else lerp_angle(prior_arm,arm,t)
	var direction := Vector3.BACK.rotated(Vector3.UP,bearing+turn)
	heading = lerp_angle(older_yaw,prior_yaw,t) if early else lerp_angle(prior_yaw,azimuth,t)
	ground_y = center.y
	# Vehicle meshes use uniform units. Keep the arm in their scale even
	# though road elevations use a separate scale in the physics scene.
	height = values.x*UNIT
	# 0x436db6 / 0x436dfc add the explosion offset to the eye only.
	_view(center+Vector3.UP*(height+(5+lift_units)*UNIT)+direction*values.y*UNIT,
			Vector3(-deg_to_rad(values.z),heading+turn,0))
