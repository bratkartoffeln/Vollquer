extends RefCounted
## The motorway continues beyond both ends of the raceable section.
## Asphalt, the terrain cut and opposing traffic share this centre line.
const Course = preload("course.gd")
const FIRST := -24
const LAST := 492
const WEST := -18.0
const EAST := 364.4966
const RADAR_APPROACH := 280
const WEST_EDGE := -264.0
const EAST_EDGE := 1080.0
const MEDIAN := 8.5
const STEP := Course.STEP*Course.MAP_SCALE

# Z and full-scale altitude of the opposing carriageway in metres.
static func extension(x: float) -> Vector2:
	if x<=WEST:
		return Vector2(-34.25+16*smoothstep(-72,WEST,x),0)
	var d := LAST+(x-EAST)/Course.MAP_SCALE
	var y := Course._profile(minf(600,d))-8*smoothstep(520,730,x)
	return Vector2(18.4465,y)

static func _outer(x: float) -> Transform3D:
	var location := extension(x)
	var delta := extension(x+1).x-extension(x-1).x
	return Transform3D(Basis.looking_at(Vector3(2,0,delta)),Vector3(x,location.y*Course.Y,location.x))

static func poses(course) -> Array[Transform3D]:
	var path: Array[Transform3D] = []
	for i in roundi((WEST-WEST_EDGE)/STEP):
		path.append(_outer(WEST_EDGE+i*STEP))
	for d in range(FIRST,LAST+1,Course.STEP):
		var tr: Transform3D = course.frame(d)
		path.append(tr.translated_local(Vector3.LEFT*(course.width(fposmod(d,Course.LENGTH))*.5+MEDIAN)))
	for i in range(1,ceili((EAST_EDGE-EAST)/STEP)+1):
		path.append(_outer(EAST+i*STEP))
	return path
