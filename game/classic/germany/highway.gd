extends RefCounted
## The motorway continues beyond both ends of the raceable section.
## Asphalt, the terrain cut and traffic share these cross sections.
const Course = preload("course.gd")
const FIRST := -24
const JOIN := Course.LENGTH+FIRST
const LAST := 492
const WEST := Course.START_X+FIRST*Course.MAP_SCALE
const EAST := 364.4966
const RADAR_APPROACH := 185
const WEST_EDGE := WEST-246.0
const EAST_EDGE := 1080.0
const HALF := 9.75
const MEDIAN := HALF+1.5
const LANE_WIDTH := 4.9
const LEFT := -HALF+.9
const RIGHT := LEFT+LANE_WIDTH*3
const STEP := Course.STEP*Course.MAP_SCALE
const RAMP := 6744
const EXIT: int = Course.FORKS[Course.SERVICES-1][0]
const FORECOURT := Vector3(245,0,72)
const ACCESS_X := 267.0
const ACCESS_END := 158.0

# Lane zero is the overtaking lane on either carriageway. All transforms
# face the direction of the race, including those for opposing traffic.
static func lane(index: int, opposing := false) -> float:
	return (LEFT+(index+.5)*LANE_WIDTH)*(-1 if opposing else 1)

# Z and full-scale altitude of the opposing carriageway in metres.
static func extension(x: float) -> Vector2:
	if x<=WEST:
		return Vector2(-MEDIAN-HALF-20*(1-smoothstep(WEST-84,WEST,x)),0)
	var d := LAST+(x-EAST)/Course.MAP_SCALE
	var y := Course._profile(minf(600,d))-8*smoothstep(520,730,x)
	return Vector2(36.6965-HALF-MEDIAN,y)

static func _outer(x: float) -> Transform3D:
	var location := extension(x)
	var delta := extension(minf(x+1,WEST)).x-extension(x-1).x if x<WEST else 0.0
	return Transform3D(Basis.looking_at(Vector3(2,0,delta)),Vector3(x,location.y*Course.Y,location.x))

# Keep the original stations for the mesh. This avoids hairline gaps in
# the central reservation at the bends and where the entry ramp merges.
static func deck(course) -> Array[Transform3D]:
	var path: Array[Transform3D] = []
	for i in roundi((WEST-WEST_EDGE)/STEP):
		path.append(_outer(WEST_EDGE+i*STEP))
	for d in range(FIRST,LAST+1,Course.STEP):
		var tr: Transform3D = course.frame(d)
		path.append(tr.translated_local(Vector3.LEFT*(HALF+MEDIAN)))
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
	first = first.translated_local(Vector3.RIGHT*lane(2))
	for d: float in course.stations(Course.SERVICES):
		var pose: Transform3D = course.frame(d,Course.SERVICES)
		if pose.origin.x>=FORECOURT.x:
			break
		pose = pose.translated_local(Vector3.RIGHT*1.6)
		var approach := first.translated_local(Vector3.FORWARD*d)
		raw.append(approach.interpolate_with(pose,smoothstep(0,29,d)))
	var radius := ACCESS_X-FORECOURT.x
	var center := FORECOURT+Vector3.BACK*(radius+1.6)
	for i in 12:
		var turn := Basis(Vector3.UP,-i*PI/24)
		raw.append(Transform3D(turn*Basis.looking_at(Vector3.RIGHT),center-turn.z*radius))
	raw.append(Transform3D(Basis.looking_at(Vector3.BACK),center+Vector3.RIGHT*radius))
	raw.append(Transform3D(Basis.looking_at(Vector3.BACK),Vector3(ACCESS_X,0,ACCESS_END)))
	return raw
