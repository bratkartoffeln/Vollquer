extends RefCounted
## Signed station selects the roadside. Limits are road mesh gates.
## The last coordinate is the outside edge measured from the road centre.
const Model = preload("model.gd")
const BAYS := {
	-698:Vector3i(688,708,15), 738:Vector3i(728,752,14),
	900:Vector3i(892,908,11), -1106:Vector3i(1096,1116,11),
	-1508:Vector3i(1500,1516,12), -1552:Vector3i(1544,1560,12),
	-1588:Vector3i(1580,1596,12), -1714:Vector3i(1704,1724,12),
	-1800:Vector3i(1792,1808,12), -1880:Vector3i(1868,1892,11),
	1901:Vector3i(1892,1908,12), 1934:Vector3i(1924,1944,12),
	2319:Vector3i(2312,2328,13), 2426:Vector3i(2416,2436,15),
	2663:Vector3i(2656,2672,15), 2926:Vector3i(2916,2936,13),
	5453:Vector3i(5440,5468,14), -5624:Vector3i(5612,5636,12),
	-5878:Vector3i(5868,5888,14), 5878:Vector3i(5868,5888,14),
	-5899:Vector3i(5888,5912,18), 5899:Vector3i(5888,5912,18),
}

# The road and the vehicle must use exactly the same inclined plane.
static func pose(course, station: int) -> Transform3D:
	var bay: Vector3i = BAYS[station]
	var d := absi(station)
	var frame: Transform3D = course.frame(d)
	var delta: Vector3 = course.frame(bay.y).origin-course.frame(bay.x).origin
	var pitch := 0.0 if d in [1880,5899] else atan2(delta.y/Model.Y,-delta.dot(frame.basis.z))
	frame.basis *= Basis.from_scale(Vector3(1,Model.Y,1))*Basis(Vector3.RIGHT,pitch)
	return frame

# Build the paved access directly from the road edge, without another
# slab underneath. Keep the existing racing limits and edge markings.
static func access(m: Model, course, d: int, side: int, a: Vector3, b: Vector3) -> bool:
	for station: int in BAYS:
		var bay: Vector3i = BAYS[station]
		if signi(station)!=side or d<bay.x or d>=bay.y:
			continue
		var frame := pose(course,station)
		var inverse := frame.affine_inverse()
		var p := inverse*a
		var q := inverse*b
		var inner: float = course.width(absi(station))*.5+.72
		var start := frame*Vector3(side*maxf(inner,absf(p.x)+.34),0,p.z)
		var end := frame*Vector3(side*maxf(inner,absf(q.x)+.34),0,q.z)
		var u := frame*Vector3(side*bay.z,0,p.z)
		var v := frame*Vector3(side*bay.z,0,q.z)
		var town := absi(station)>=900 and absi(station)<2000
		var kind := Model.SETTS if town else (Model.ASPHALT if absi(station)>5500 else Model.GRAVEL)
		var shade := Color("a99f90") if town else (Color("80807c") if kind==Model.ASPHALT else Color("9b9079"))
		m.panel(a,start,end,b,shade,kind,Vector2(.23,(p.z-q.z)/4),Vector2(0,-p.z/4))
		m.panel(start,u,v,end,shade,kind,Vector2(bay.z-inner,(p.z-q.z))/4,Vector2(.23,-p.z/4))
		var down := Vector3.DOWN*Model.Y*6
		m.panel(u,v,v+down,u,shade,Model.STONE,Vector2(1,2))
		if d==bay.x:
			m.panel(start,u,u+down,start+down,shade,Model.STONE,Vector2(2,2))
			m.panel(a,start,start+down,a+down,shade,Model.STONE,Vector2(.3,2))
		if d+course.STEP==bay.y:
			m.panel(end,v,v+down,end+down,shade,Model.STONE,Vector2(2,2))
			m.panel(b,end,end+down,b+down,shade,Model.STONE,Vector2(.3,2))
		return true
	return false
