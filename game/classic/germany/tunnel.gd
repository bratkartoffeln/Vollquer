extends RefCounted
## Distances along the road, in metres relative to the entrance.
const Course = preload("course.gd")
const LENGTH := 100.0
const APPROACH := 48.0
const EXIT := 4044.0
const STEP := 2.0

static func station(metres: float) -> float:
	return EXIT+(metres-LENGTH)/Course.MAP_SCALE

static func guide(course) -> Curve3D:
	var path := Curve3D.new()
	for i in range(-int(APPROACH),173,int(STEP)):
		path.add_point(course.frame(station(i)).origin)
	return path

static func distance_along(path: Curve3D,point: Vector3,side: float) -> float:
	if not path or point.y<44 or point.z> -584 or point.z< -695:
		return -INF
	point.x *= side
	var offset := path.get_closest_offset(point)
	if path.sample_baked(offset).distance_squared_to(point)>121:
		return -INF
	return offset-APPROACH

static func exposure(metre: float) -> float:
	return 1.0-smoothstep(-5,0,metre)+smoothstep(LENGTH,LENGTH+6,metre)
