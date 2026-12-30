extends MeshInstance3D
## A visual driving aid. All samples are private to the viewport. The AI
## route, lap counter and the player's branch detection remain untouched.
const Driver = preload("rival_driver.gd")
const Level = preload("level.gd")
const Line = preload("racing_line.gd")
const Fleet = preload("fleet.gd")
const Handling = preload("handling.gd")
const Grid = preload("surface_grid.gd")
const Germany = preload("../classic/germany/course.gd")
var vehicle := -1
var branch := 0
var path := PackedVector3Array()
var speeds := PackedFloat32Array()
var paint := ShaderMaterial.new()
var _limits := Vector2.ZERO
var _cpu := false

func _init() -> void:
	name = "DebugIdealLine"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint.shader = preload("debug_line.gdshader")
	material_override = paint

func present(level: Level, line: Line, fleet: Fleet, model: int, motor: Handling,
		slot: int, plan: int, view: Transform3D) -> void:
	var mask := plan
	if slot!=Grid.NO_SLOT:
		for road in line.roads:
			if road.bit and absi(slot)>road.first and absi(slot)<=road.exit:
				mask = mask | road.bit if slot<0 else mask & ~road.bit
	# The same vehicle can run under a different class or CPU profile.
	var limits := Vector2(motor.max_speed(),motor.longitudinal(1.0)*motor.class_grip*9.81)
	if vehicle!=model or branch!=mask or _limits!=limits or _cpu!=motor.cpu:
		_cpu = motor.cpu
		vehicle = model
		branch = mask
		_limits = limits
		_build(level,line,fleet,motor)
	transform = view
	visible = mesh!=null
	if level.has_meta("hinge"):
		paint.set_shader_parameter("deck_slope",tan(level.get_meta("last_bridge_angle",0.0))*Germany.Y)

func _build(level: Level, line: Line, fleet: Fleet, motor: Handling) -> void:
	var width := fleet.footprint(vehicle).size.x
	var wheelbase: float = fleet.spec(vehicle).wheelbase_m
	var centers := PackedVector3Array()
	var edges := PackedVector3Array()
	var grip := PackedFloat32Array()
	var jumps := {}
	# Use the actual number of gates on each arm. Some imported shortcuts
	# use fewer gates than the corresponding main-road stretch.
	var i := 0
	while i<line.points.size()-1:
		var road := line.road_at(line.lengths[i],branch)
		var count := road.points.size()-1 if road.bit else 1
		for j in count:
			var k := j if road.bit else i
			var slot := (i+j+1)%level.route.size()
			var gate := line._gate(slot,branch)
			var p := road.points[k]
			var span := (gate.right-gate.left)*.5
			# Gate edges already reserve 18 Classic units for a tyre.
			var room := maxf(0,span.length()+18*Line.Gate.UNIT-width*.5-.38)
			if road.ramps.has(k):
				jumps[centers.size()] = road.ramps[k]
			centers.append(Vector3(gate.mid.x,p.y,gate.mid.y))
			edges.append(Vector3(span.x,0,span.y).normalized()*room)
			var surface := posmod(gate.surface,10) if gate.surface>=0 and gate.surface<30 else 1
			grip.append(_limits.y*motor.surfaces[surface])
		i = road.exit if road.bit else i+1
	path = centers.duplicate()
	if level.course_index==Level.GERMANY:
		# Start the relaxation on the model's preferred line. Jump lips
		# and landings remain fixed to the centre of their gates.
		var n := path.size()
		var mirror := -1.0 if level.reflected else 1.0
		for k in n:
			if jumps.has(k) or jumps.has((k-1+n)%n):
				continue
			var a := centers[(k+1)%n]-centers[k]
			var b := centers[(k+5)%n]-centers[(k+4)%n]
			var turn := Vector2(a.x,a.z).angle_to(Vector2(b.x,b.z))
			var room := edges[k].length()
			if room>=1.6 and centers[k].distance_to(centers[(k+4)%n])<=31:
				path[k] += edges[k].normalized()*Driver.racing_offset(vehicle,room,mirror*turn)
	_smooth(centers,edges,wheelbase,jumps)
	if _cpu and level.course_index==Level.GERMANY and not branch:
		# The CPU follows speed zones on the main route. Traffic and
		# passing manoeuvres are transient and do not repaint the line.
		const Field = preload("field.gd")
		var risk := level.driving_profiles[9*vehicle+4]
		var driver := Driver.new()
		speeds.resize(path.size())
		for k in path.size():
			var section := (k+1)%level.route.size()
			driver.bearings(level,line,section,0,true)
			var zone := Driver.autobahn_target(Field.speed_zone(level,section),section,risk)
			if Field._launch_ahead(driver):
				zone = 150
			speeds[k] = minf(_limits.x,zone/3.6) if zone>0 else _limits.x
	else:
		_braking(grip,_limits.x)
	_ribbon(level,jumps,clampf(width*.22,.33,.51))

# Minimise changes of direction across adjacent bends. Constrain each
# update to the vehicle's clear gate width and straighten the take-offs.
func _smooth(centers: PackedVector3Array, edges: PackedVector3Array, wheelbase: float, jumps: Dictionary) -> void:
	# Tightly spaced gates need a longer baseline for the entry and
	# exit of the bend. Refine those offsets with the immediate neighbours.
	var spacing := 0.0
	for i in centers.size():
		spacing += centers[i].distance_to(centers[i-1])
	var stride := clampi(roundi((12+wheelbase)*centers.size()/maxf(spacing,1)),1,3)
	if stride>1:
		_relax(centers,edges,jumps,stride,6)
	_relax(centers,edges,jumps,1,clampi(roundi(8+wheelbase*4),12,32))

func _relax(centers: PackedVector3Array, edges: PackedVector3Array, jumps: Dictionary, stride: int, passes: int) -> void:
	var n := path.size()
	var bend := PackedVector3Array()
	bend.resize(n)
	var weights := PackedFloat32Array()
	for i in n:
		var a := centers[i].distance_to(centers[i-stride])
		var b := centers[i].distance_to(centers[(i+stride)%n])
		weights.append(a/maxf(a+b,.01))
	for step in passes:
		for i in n:
			bend[i] = path[i-stride].lerp(path[(i+stride)%n],weights[i])-path[i]
		for i in n:
			if jumps.has(i) or jumps.has((i-1+n)%n):
				continue
			var delta := bend[i]-.46*(bend[i-stride]+bend[(i+stride)%n])
			var edge := edges[i]
			var offset := path[i]+delta*.36-centers[i]
			var factor := offset.dot(edge)/maxf(.001,edge.length_squared())
			path[i] = centers[i]+edge*clampf(factor,-1,1)

# Corner speed comes from lateral acceleration v²/r. Propagate each
# approach speed backwards using the available braking distance.
func _braking(grip: PackedFloat32Array, top: float) -> void:
	var n := path.size()
	speeds.resize(n)
	for i in n:
		var a := (path[i]-path[i-1]).slide(Vector3.UP)
		var b := (path[(i+1)%n]-path[i]).slide(Vector3.UP)
		var radius := (a+b).length()/(2*maxf(.001,sin(a.angle_to(b))))
		speeds[i] = minf(top,sqrt(maxf(1,grip[i]*radius)))
	for k in range(2*n-1,-1,-1):
		var i := k%n
		var j := (i+1)%n
		var distance := path[i].distance_to(path[j])
		speeds[i] = minf(speeds[i],sqrt(speeds[j]*speeds[j]+2*grip[i]*distance))

func _ribbon(level: Level, jumps: Dictionary, radius: float) -> void:
	var strip := SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := path.size()
	var distance := 0.0
	var last := -1
	var vertices := 0
	var hinge: Vector3 = level.get_meta("hinge",Vector3.INF)
	var slope := tan(level.get_meta("last_bridge_angle",0.0))*Germany.Y
	for i in n:
		var j := (i+1)%n
		var a := path[i]
		var b := level.lips[jumps[i]] if jumps.has(i) else path[j]
		var span := a.distance_to(b)
		var count := maxi(1,ceili(span/1.6))
		var direction := (b-a).slide(Vector3.UP).normalized()
		var turn := direction.angle_to((path[(j+1)%n]-path[j]).slide(Vector3.UP))
		var tint := 1.0 if speeds[i]>speeds[j]+.5 else (.5 if turn>.12 else 0.0)
		for step in count+1:
			if step==0 and last>=0:
				continue
			var p := a.lerp(b,float(step)/count)
			var deck := 0.0
			if hinge.is_finite() and absf(p.z-hinge.z)<7 and absf(p.y-hinge.y)<2:
				var x := (-p.x if level.reflected else p.x)-hinge.x
				if x>=0 and x<=12.01:
					deck = x
			var hit := level.surface_grid.contact(p+Vector3.UP*(deck*slope),level.reflected,true)
			if hit.x>=0 and hit.x<30 and absf(hit.y-p.y-deck*slope)<2:
				p.y = hit.y-deck*slope
			elif deck==0:
				last = -1
				continue
			var right := direction.cross(Vector3.UP)*radius
			strip.set_color(Color(tint,0,0))
			strip.set_uv2(Vector2(deck,0))
			for sign_x: int in [-1,1]:
				strip.set_uv(Vector2(sign_x,distance+span*step/count))
				strip.add_vertex(p+Vector3.UP*.09+right*sign_x)
			if last>=0:
				for index: int in [last,last+1,vertices,vertices, last+1,vertices+1]:
					strip.add_index(index)
			last = vertices
			vertices += 2
		distance += span
		if jumps.has(i):
			last = -1
	mesh = strip.commit() if vertices else null
