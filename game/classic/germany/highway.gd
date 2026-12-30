extends RefCounted
## The motorway continues beyond both ends of the raceable section.
## Asphalt, the terrain cut and traffic share these cross sections.
const Course = preload("course.gd")
const JOIN := Course.JOIN
const FIRST := JOIN-Course.LENGTH
const LAST := 492
const WEST := Course.START_X+FIRST*Course.MAP_SCALE
const EAST := 364.4966+Course.EAST_SHIFT
const RADAR_APPROACH := 185
const RADAR := 212
const WEST_EDGE := -840.0
const EAST_EDGE := 1080.0
const HALF := 9.75
const MEDIAN := HALF+1.5
const LANE_WIDTH := 4.9
const LEFT := -HALF+.9
const RIGHT := LEFT+LANE_WIDTH*3
const STEP := Course.STEP*Course.MAP_SCALE
const RAMP := Course.RAMP
# E1 entrance. Chainage starts at the tip of the hatched island and
# ends before the starting grid. Distances here are world metres,
# not the variable station intervals of the extended start straight.
const ENTRY_LENGTH := Course.ENTRY_LENGTH
const TAPER := Course.TAPER
const ENTRY_WIDTH := LANE_WIDTH
const SOLID := ENTRY_LENGTH*.20
const ENTRY_END := WEST+ENTRY_LENGTH
const ENTRY_MARK := 6.0
const EXIT: int = Course.FORKS[Course.SERVICES-1][0]
# A1 exit. The exit board stands at full lane width, 190 m before
# the fork. The three countdown boards refer to that point.
const EXIT_LENGTH := 250.0
const EXIT_BOARD := EXIT_LENGTH-TAPER
const EXIT_CENTRE := RIGHT+LANE_WIDTH*.5
const FORECOURT := Vector3(245+Course.EAST_SHIFT,0,72)
const ACCESS_X := FORECOURT.x+22
const ACCESS_END := 158.0

# Lane zero is the overtaking lane on either carriageway. All transforms
# face the direction of the race, including those for opposing traffic.
static func lane(index: int, opposing := false) -> float:
	return (LEFT+(index+.5)*LANE_WIDTH)*(-1 if opposing else 1)

static func entry_width(x: float) -> float:
	return ENTRY_WIDTH*clampf((ENTRY_END-x)/TAPER,0,1)

# Work back from the exit along the built centreline. Stations have a
# non-uniform spacing on the extended motorway.
static func before_exit(course: Course, metres: float) -> float:
	var stations := course.stations()
	var i := stations.bsearch(EXIT)
	var d := stations[i]
	var p := course.frame(d).origin
	while i>0:
		i -= 1
		var previous := stations[i]
		var q := course.frame(previous).origin
		var length := p.distance_to(q)
		if metres<=length:
			return lerpf(d,previous,metres/length)
		metres -= length
		p = q
		d = previous
	return 0.0

# Complete the first lane change before the exit opens. Buses and
# lorries approach on lane 2 and only make the second change.
static func exit_lane(course: Course,d: float,index: int) -> float:
	if d<240:
		return lane(index)
	var remaining := course.frame(EXIT).origin.x-course.frame(d).origin.x
	var offset := lerpf(lane(index),lane(2),1-smoothstep(210,300,remaining))
	return lerpf(offset,EXIT_CENTRE,1-smoothstep(95,185,remaining))

# The loop returns east into the lane beside the start grid. Project
# a sight point around the inner arc, then continue along its tangent
# so the driver does not cut across the hatched island.
static func entry_aim(eye: Vector2,mirrored: bool) -> Vector2:
	const RADIUS := 12.8
	const LANE := RIGHT+ENTRY_WIDTH*.5
	var side := -1.0 if mirrored else 1.0
	var x := eye.x*side
	var center := Vector2(WEST-11,LANE+RADIUS)
	var aim := Vector2(18*side,LANE-eye.y)
	if x<center.x or eye.y>center.y:
		var delta := Vector2(x,eye.y)-center
		var turn := fposmod(delta.angle(),TAU)+1.42
		if turn<TAU:
			aim = (Vector2.from_angle(turn)*RADIUS-delta)*Vector2(side,1)
		else:
			aim.x = (center.x-x+RADIUS*(turn-TAU))*side
	return aim

# Z and full-scale altitude of the opposing carriageway in metres.
static func extension(x: float) -> Vector2:
	if x<=WEST:
		return Vector2(-MEDIAN-HALF-20*(1-smoothstep(WEST-84,WEST,x)),0)
	var d := LAST+(x-EAST)/Course.MAP_SCALE
	var y := Course._profile(minf(600,d))-8*smoothstep(520,730,x-Course.EAST_SHIFT)
	return Vector2(36.6965-HALF-MEDIAN,y)

static func _outer(x: float) -> Transform3D:
	var location := extension(x)
	var delta := extension(minf(x+1,WEST)).x-extension(x-1).x if x<WEST else 0.0
	return Transform3D(Basis.looking_at(Vector3(2,0,delta)),Vector3(x,location.y*Course.Y,location.x))

# Keep the original stations for the mesh. This avoids hairline gaps in
# the central reservation at the bends and where the entry ramp merges.
static func deck(course, approach := WEST_EDGE) -> Array[Transform3D]:
	var path: Array[Transform3D] = []
	for i in roundi((WEST-approach)/STEP):
		path.append(_outer(approach+i*STEP))
	var stations := course.stations() as PackedFloat32Array
	for i in range(stations.bsearch(JOIN),stations.size()-1):
		path.append(course.frame(stations[i]).translated_local(Vector3.LEFT*(HALF+MEDIAN)))
	for i in range(stations.bsearch(LAST)+1):
		path.append(course.frame(stations[i]).translated_local(Vector3.LEFT*(HALF+MEDIAN)))
	for i in range(1,ceili((EAST_EDGE-EAST)/STEP)+1):
		path.append(_outer(EAST+i*STEP))
	return path

# The long motorway bends have wider station spacing than the rest of
# the lap. Sample by arc length to keep the visual traffic speed steady.
static func sample(raw: Array[Transform3D]) -> Array[Transform3D]:
	var path: Array[Transform3D] = [raw.front()]
	var remaining := STEP
	for i in raw.size()-1:
		var length := raw[i].origin.distance_to(raw[i+1].origin)
		while remaining<length:
			path.append(raw[i].interpolate_with(raw[i+1],remaining/length))
			remaining += STEP
		remaining -= length
	if path.back().origin.distance_to(raw.back().origin)<.5*STEP:
		path.pop_back()
	path.append(raw.back())
	return path

static func poses(course) -> Array[Transform3D]:
	return sample(deck(course))

static func approach_poses(course) -> Array[Transform3D]:
	var raw: Array[Transform3D] = []
	for i in roundi((WEST-WEST_EDGE)/STEP):
		raw.append(_outer(WEST_EDGE+i*STEP).translated_local(Vector3.RIGHT*(HALF+MEDIAN)))
	raw.append(course.frame(FIRST))
	return sample(raw)

# Both convoys use the actual slip road. They peel off to the loading
# bays on the right, beyond the forecourt and out of the racing line.
static func exit_poses(course) -> Array[Transform3D]:
	var raw: Array[Transform3D] = []
	var first: Transform3D = course.frame(EXIT)
	first = first.translated_local(Vector3.RIGHT*EXIT_CENTRE)
	# The shortcut centreline starts at the main road centre. A single
	# tangent curve keeps the long lorries clear of both guardrail tips.
	const TURN := 8.0
	const JOIN_ARM := 68.0
	var start := first.origin-first.basis.z*TURN
	var target: Transform3D = course.frame(JOIN_ARM,Course.SERVICES).translated_local(Vector3.RIGHT*1.6)
	var reach := start.distance_to(target.origin)/3.0
	raw.append(first)
	for i in 20:
		var pose := first.interpolate_with(target,i/20.0)
		pose.origin = start.bezier_interpolate(start-first.basis.z*reach,
				target.origin+target.basis.z*reach,target.origin,i/20.0)
		raw.append(pose)
	raw.append(target)
	for d: float in course.stations(Course.SERVICES):
		if d<=JOIN_ARM:
			continue
		var pose: Transform3D = course.frame(d,Course.SERVICES)
		if pose.origin.x>=FORECOURT.x:
			break
		raw.append(pose.translated_local(Vector3.RIGHT*1.6))
	var radius := ACCESS_X-FORECOURT.x
	var center := FORECOURT+Vector3.BACK*(radius+1.6)
	for i in 12:
		var turn := Basis(Vector3.UP,-i*PI/24)
		raw.append(Transform3D(turn*Basis.looking_at(Vector3.RIGHT),center-turn.z*radius))
	raw.append(Transform3D(Basis.looking_at(Vector3.BACK),center+Vector3.RIGHT*radius))
	raw.append(Transform3D(Basis.looking_at(Vector3.BACK),Vector3(ACCESS_X,0,ACCESS_END)))
	return raw
