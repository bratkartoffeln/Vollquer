extends RefCounted
## The two track centres share one alignment but have independent chainage.
## Keep heights in uncompressed scenery space until drawing the static rails.
const Y := preload("model.gd").Y
const EffectView = preload("../../tracks/effect_view.gd")
const OFFSET := 2.45
const GAUGE := .76 # Rail centres, allowing for the width of the railhead.
const CARS := 4
const PITCH := 15.2
const BOGIE := 4.95
const HALF := 6.86
const WIRE := 6.23
const FLEET := 3
const PORTAL := 18.0

static func route(course) -> Curve3D:
	var line := Curve3D.new()
	line.bake_interval = 0.45
	var jump: Transform3D = course.frame(4957)
	jump.origin.y = 0
	# Start under the hillside. Cross the gorge diagonally on a high
	# trestle, then swing into the outside lane beside the landing.
	var points := PackedVector3Array()
	for p: Vector3 in [Vector3(-79,25,42),Vector3(-36,25,21),Vector3(-6,26,14.4),
			Vector3(14.3,27.8,2),Vector3(18.25,30,-21),Vector3(18.75,33,-47)]:
		points.append(jump*p)
	for d in [5060,5100,5130]:
		var p: Vector3 = course.frame(d)*(Vector3.RIGHT*18.75)
		p.y = 33.3-(d-5060)*.021
		points.append(p)
	# Pass behind the lumber yard and cross the mill stream on a
	# separate bridge beside the wooden road bridge. Continue to the depot.
	points.append_array(PackedVector3Array([
		Vector3(87,30.5,-529),Vector3(61,28.5,-499),Vector3(47,25.2,-446),
		Vector3(32,21,-394),Vector3(11,17.4,-351),Vector3(-11,16.9,-322),
		Vector3(-50,15.2,-288),Vector3(-52,14.4,-264),Vector3(-35,12.4,-239),
		Vector3(-5,10.2,-217),Vector3(1,9.1,-191),Vector3(1,9.1,-169),Vector3(1,9.1,-99)
	]))
	for i in points.size():
		var a := points[i]-points[maxi(i-1,0)]
		var b := points[mini(i+1,points.size()-1)]-points[i]
		var tangent := (a.normalized()+b.normalized()).normalized()
		line.add_point(points[i],-tangent*a.length()*.34,tangent*b.length()*.34)
	return line

# Local X is the direction of travel. Each car spans its own bogie chord.
static func pose(line: Curve3D,d: float,span := .25) -> Transform3D:
	var n := line.get_baked_length()
	var a := line.sample_baked(maxf(d-span,0),true)
	var b := line.sample_baked(minf(d+span,n),true)
	var x := (b-a).normalized()
	var z := x.cross(Vector3.UP).normalized()
	return Transform3D(Basis(x,z.cross(x),z),(a+b)*.5)

# Bake each running line in its direction of travel. The inside of a
# bend is shorter, so measure bogie spacing on that line, not the median.
static func track(line: Curve3D,reverse: bool) -> Curve3D:
	var path := Curve3D.new()
	path.bake_interval = line.bake_interval
	var length := line.get_baked_length()
	var steps := ceili(length)
	for i in steps+1:
		var d := length*(steps-i if reverse else i)/steps
		var frame := pose(line,d)
		path.add_point(line.sample_baked(d,true)+frame.basis.z*(OFFSET if reverse else -OFFSET))
	return path

# Trim only the soil near the line. Leave the river beds, the raceway and
# the approach hillside at the mouth of the railway tunnel undisturbed.
static func grade(land) -> void:
	var line := route(land.course)
	for i in range(ceili(PORTAL),ceili(line.get_baked_length()),2):
		var p := line.sample_baked(i,true)
		var cell: int = land.cell(p)
		for z in range(-2,3):
			for x in range(-2,3):
				var k: int = cell+z*land.W+x
				var offset: Vector3 = (land._point(k)-p).slide(Vector3.UP)
				if offset.length_squared()<(6+OFFSET)*(6+OFFSET) and land.distance[k]>2:
					land.terrain[k] = minf(land.terrain[k],p.y-.85)

# Leave one cab alongside the landing at editor time.
const START := 178.0
const CROSSING := 66.0
const TAIL := (CARS+1)*PITCH

static func run(line: Curve3D,rig: Node3D,time: float,period: float, reverse := false,
		view := Transform3D.IDENTITY, planes: Array[Plane] = []) -> void:
	var length := line.get_baked_length()
	var circuit := length+TAIL
	var phase := fposmod(time,period*FLEET)/period
	var start := length-START+PITCH*2 if reverse else START
	for index in FLEET:
		var d := fposmod(start+(index+phase)*circuit/FLEET,circuit)
		var convoy := rig.get_child(index+FLEET if reverse else index) as Node3D
		if not planes.is_empty():
			# One centreline sample bounds the whole train, including
			# both cab ends and the 26 m beam with its 14 m halo.
			var mid := CARS*PITCH*.5
			var centre := line.sample_baked(clampf(d-mid,0,length))
			convoy.visible = EffectView.sphere(planes,view*centre,mid+HALF+42)
			if not convoy.visible:
				continue
		var ahead: Node3D
		for j in CARS+1:
			var offset := d-j*PITCH
			var part := convoy.get_child(j) as Node3D
			if offset<HALF or offset>length-HALF:
				part.visible = false
				ahead = null
				continue
			var frame := pose(line,offset,BOGIE)
			var reset := not part.visible or part.position.distance_squared_to(frame.origin)>30*30
			part.visible = true
			part.transform = frame
			if j:
				# A flexible diaphragm joins the end walls. A fixed one
				# leaves a wedge of daylight on the outside of a curve.
				var joint := part.get_node("Gangway") as Node3D
				joint.visible = ahead!=null
				if ahead:
					var a := Vector3(HALF-.35,2.4,0)
					var b := frame.affine_inverse()*(ahead.transform*Vector3(-a.x,a.y,0))
					var x := b-a
					var z := x.cross(Vector3.UP).normalized()
					joint.transform = Transform3D(Basis(x,z.cross(x.normalized()),z),(a+b)*.5)
			if reset and planes.is_empty() and part.is_inside_tree():
				part.reset_physics_interpolation()
			ahead = part
