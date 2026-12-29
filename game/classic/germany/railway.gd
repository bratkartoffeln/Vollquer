extends RefCounted
## One continuous metre-based route for the track bed, wheels and wagons.
## Keep heights in uncompressed scenery space until drawing the static rails.
const Y := preload("model.gd").Y
const GAUGE := 1.48 # Half the track width.
const CARS := 4
const PITCH := 12.4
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
	for p: Vector3 in [Vector3(-79,25,42),Vector3(-36,25,21),Vector3(0,26,5),
			Vector3(13,27.8,-3),Vector3(17,30,-21),Vector3(16,33,-47)]:
		points.append(jump*p)
	for d in [5060,5100,5130]:
		var p: Vector3 = course.frame(d)*(Vector3.RIGHT*(18 if d==5130 else 16))
		p.y = 33.3-(d-5060)*.021
		points.append(p)
	# Pass behind the lumber yard and cross the mill stream on a
	# separate bridge beside the wooden road bridge. Continue to the depot.
	points.append_array(PackedVector3Array([
		Vector3(87,30.5,-529),Vector3(61,28.5,-499),Vector3(47,25.2,-446),
		Vector3(32,21,-394),Vector3(11,17.4,-351),Vector3(-11,16.9,-322),
		Vector3(-47,15.2,-286),Vector3(-55,14.4,-260),Vector3(-34,12.4,-238),
		Vector3(-5,10.2,-217),Vector3(1,9.1,-191),Vector3(1,9.1,-169),Vector3(1,9.1,-99)
	]))
	for i in points.size():
		var a := points[i]-points[maxi(i-1,0)]
		var b := points[mini(i+1,points.size()-1)]-points[i]
		var tangent := (a.normalized()+b.normalized()).normalized()
		line.add_point(points[i],-tangent*a.length()*.34,tangent*b.length()*.34)
	return line

# Locomotive and wagons face along local X. Span the actual bogie positions
# for a carriage so its wheels follow the chord on curves.
static func pose(line: Curve3D,d: float,span := .25) -> Transform3D:
	var n := line.get_baked_length()
	var a := line.sample_baked(maxf(d-span,0),true)
	var b := line.sample_baked(minf(d+span,n),true)
	var x := (b-a).normalized()
	var z := x.cross(Vector3.UP).normalized()
	return Transform3D(Basis(x,z.cross(x),z),(a+b)*.5)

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
				if offset.length_squared()<36 and land.distance[k]>2:
					land.terrain[k] = minf(land.terrain[k],p.y-.85)

# The lead locomotive is alongside the landing at editor time. Stagger
# departures to preserve the original eleven seconds between whistles.
const START := 178.0
const CROSSING := 66.0
const TAIL := (CARS+1)*PITCH

static func run(line: Curve3D,rig: Node3D,time: float,period: float) -> void:
	var length := line.get_baked_length()
	var circuit := length+TAIL
	var phase := fposmod(time,period*FLEET)/period
	for index in FLEET:
		var d := fposmod(START+(index+phase)*circuit/FLEET,circuit)
		var convoy := rig.get_child(index) as Node3D
		for j in CARS+1:
			var offset := d-j*PITCH
			var part := convoy.get_child(j) as Node3D
			if offset<4 or offset>length-4:
				part.visible = false
				continue
			var frame := pose(line,offset,3.98 if not j else 3.68)
			var reset := not part.visible or part.position.distance_squared_to(frame.origin)>30*30
			part.visible = true
			part.transform = frame
			if not j:
				_engine(line,part,d,time)
			if reset and part.is_inside_tree():
				part.reset_physics_interpolation()

static func _engine(line: Curve3D,train: Node3D,d: float,time: float) -> void:
	for i in 8:
		train.get_node("Wheel%d"%i).rotation.z = -d
	train.get_node("Coupling").position = Vector3.UP+Vector3.RIGHT.rotated(Vector3.BACK,-d)*.63
	# Smoke drifts upward from the chimney's earlier *world* positions.
	# Following the engine's current yaw would swing it through scenery.
	var inverse := train.transform.affine_inverse()
	for i in 10:
		var puff := train.get_node("Steam%d"%i) as Node3D
		var age := fposmod(time*.52+i*.1,1.0)
		var trail := d-24*age+(3.41 if i<8 else 4.2)
		puff.visible = trail>PORTAL and d<line.get_baked_length()-35
		if puff.visible:
			var base := line.sample_baked(trail,true)
			var nozzle := Vector3(0,5.61,0) if i<8 else Vector3(0,.7,1.8)
			puff.position = inverse*base+nozzle+Vector3(0,8*age-1.7*age*age,sin(i*2.35)*age)
			puff.scale = Vector3.ONE*(.54+.84*sin(PI*age))
