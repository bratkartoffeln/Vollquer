extends Node3D
## A placed mesh, either animated from POS samples or displaced on contact.
const Car = preload("../drive/kiesel.gd")
const FPS := 36.0
const AVALANCHE_TIME := 31.0/FPS
const CENTRE_KINDS := [300,302,303,304]
const Grid = preload("surface_grid.gd")
var rolling_rock := false
var rock_radius := 0.0
var tractor := false
var original_centres := false
var probe_pose := Transform3D.IDENTITY
var probing := false
var body_faces := PackedVector3Array()
var footprint := PackedVector2Array()
@export var kind := 0
@export var contact_enabled := true
var triangles := PackedVector3Array()
@export_range(0.1,120.0) var frames_per_second := FPS
var rest := Vector3.ZERO
var route := PackedVector3Array()
var hover_run := PackedVector3Array() # Eigen: extended approaches past the island
var wheel_path := PackedVector2Array() # Eigen render distance in local XZ
@export_storage var angles := PackedVector3Array()
@export_storage var marked := PackedVector3Array()
@export_storage var bounds := AABB()
signal clatter(at: Vector3, closing: float)
var grid: Grid
var travel := Vector3.ZERO
var thrown := false
var phase := 0.0
var tumble := 0.0
# Loose props have separate contact and flight velocities. Only the latter
# decays on the ground. The mesh rotates around all three local axes.
var prop_launch := Vector3.ZERO
var prop_spin := 0.0
var prop_angle := 0.0
var prop_tick := true
var launch_rng := preload("classic_random.gd").new(1)
var yaw_impulse := 0.0
var rock_vertices := PackedVector3Array()
var rock_offset := 0.0
var hits := 0
var lifted := {}
var mirror := false
# A split-screen prop has one physical instance and a second camera's mesh.
var shared_prop

func read(file: FileAccess, vertices: PackedVector3Array, coords: PackedVector2Array,
		paint: ShaderMaterial, minimum: int, uv: PackedFloat32Array) -> int:
	if file.get_position()+32 > file.get_length():
		return -1
	var flags := file.get_32()
	contact_enabled = (flags & 0x80000000) == 0
	kind = flags & 0x7fffffff
	var start := file.get_32()*3
	var count := file.get_32()*3
	var frames := file.get_32()
	var marked_count := file.get_32()*3
	if marked_count > count:
		return -1
	rest = Vector3(file.get_float(),file.get_float(),file.get_float())
	if start < minimum or count < 3 or start+count > vertices.size() or frames > 4096 \
			or file.get_position()+24*frames > file.get_length() or not rest.is_finite() or rest.length() > 10000:
		return -1
	var local := vertices.slice(start,start+count)
	for j in count:
		local[j] -= rest
		if local[j].length() > 300:
			return -1
		# Remove this triangle from the shared static mesh.
		vertices[start+j] = rest
	marked = local.slice(0,marked_count)
	triangles = local
	bounds = AABB(local[0],Vector3.ZERO)
	for v in (local if marked.is_empty() else marked):
		bounds = bounds.expand(v)
	for i in frames:
		var frame := file.get_buffer(24).to_int32_array()
		var at := Vector3(frame[0]*0.045,frame[1]*0.021,frame[2]*0.045)
		if at.length() > 10000:
			return -1
		route.append(at)
		angles.append(Vector3(frame[3],-frame[4],frame[5])*(PI/1800.0))
	# 0x435650 turns POS coordinates into successive differences.
	# Starting from the PLC placement telescopes to rest + POS[i] - POS[0].
	if not route.is_empty():
		var origin := route[0]
		for i in route.size():
			route[i] = rest+(route[i]-origin)
	position = rest
	if kind==300 and contact_enabled and marked.is_empty():
		# The data-only loader also needs UVs to distinguish shadows.
		var local_uv := PackedVector2Array()
		for j in range(start,start+count):
			local_uv.append(Vector2(uv[2*j],uv[2*j+1]))
		_body(local_uv)
	if not coords.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = local
		arrays[Mesh.ARRAY_TEX_UV] = coords.slice(start,start+count)
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	return start+count

# One UV and a broad, flat footprint identify the painted shadows on
# trains and road traffic. Rendering and collisions use the same test.
static func shadow_face(points: PackedVector3Array, uv: PackedVector2Array, j: int) -> bool:
	if uv.is_empty() or uv[j]!=uv[j+1] or uv[j]!=uv[j+2]:
		return false
	var a := points[j+1]-points[j]
	var b := points[j+2]-points[j]
	return maxf(absf(a.y),absf(b.y))<=0.022 and absf(a.cross(b).y)>=1.0

func _body(uv: PackedVector2Array) -> void:
	for j in range(0,triangles.size(),3):
		if not shadow_face(triangles,uv,j):
			body_faces.append_array(triangles.slice(j,j+3))

# Prepare before the renderer separates the model into draw lists.
func prepare_contacts(course: int, centres: bool) -> void:
	original_centres = centres
	if kind not in CENTRE_KINDS:
		return
	rolling_rock = kind==300 and course==5
	if rolling_rock:
		# The two Cape Thor boulders rotate around their POS origin.
		# Average the three diameters in the model's uniform units.
		rock_radius = (bounds.size.x+bounds.size.z+bounds.size.y*Grid.XZ/Grid.Y)/6
		return
	if triangles.is_empty() and has_node("Model"):
		var arrays := $Model.mesh.surface_get_arrays(0) as Array
		triangles = arrays[Mesh.ARRAY_VERTEX]
		if kind==300 and contact_enabled and marked.is_empty():
			_body(arrays[Mesh.ARRAY_TEX_UV])
	if not marked.is_empty():
		# The centre test traverses the whole MSH, including unmarked
		# aircraft and funnel faces. Keep the marked subset for the edge test.
		body_faces = marked
		for vertex in triangles:
			bounds = bounds.expand(vertex)
		return
	if kind!=300 or course!=0 or triangles.size()!=118*3 or contact_enabled:
		return
	# The Canadian tractor has a type-80 plate instead of type-300
	# faces. Keep it out of the visible body and edge test.
	var plate := triangles.slice(58*3,60*3)
	var area := 0.0
	for p in plate:
		if absf(p.y-plate[0].y)>0.001:
			return
	for i in [0,3]:
		area += absf((plate[i+1]-plate[i]).cross(plate[i+2]-plate[i]).y)*0.5
	if area<30 or area>31:
		return
	tractor = true
	body_faces = triangles.slice(0,58*3)
	body_faces.append_array(triangles.slice(60*3))
	marked = plate
	contact_enabled = true

# MSH coordinates have the same unit on all three axes. Restore local
# height before POS rotation. Keep the unscaled mesh for contact tests.
func setup_model() -> void:
	# Even a stationary cone can rotate about X and Z after an impact.
	# Scale the local mesh once, never the rotated world axes.
	var model := get_child(0) as MeshInstance3D if get_child_count() else null
	if model:
		model.scale.y = Grid.XZ/Grid.Y
		# The five Iceland vents are already painted on the road. Their
		# flat two-triangle triggers carry a placeholder rock texture.
		if kind==305 and bounds.size.y==0 and model.mesh.get_faces().size()==6:
			model.hide()
	if kind==152 and grid:
		var faces := model.mesh.get_faces() if model else triangles
		for point in faces:
			var local := point*Vector3(1,Grid.XZ/Grid.Y,1)
			if not rock_vertices.has(local):
				rock_vertices.append(local)
		_support_rock()

# Type 152 has seven irregular vertices. Keep the original +15 pivot
# for dynamics, but let the lowest visible corner support the mesh.
func _support_rock() -> void:
	var center := grid.probe(position,mirror)
	if center.x<0 or center.x>=30:
		return
	var low := INF
	for vertex in rock_vertices:
		var point := position+basis*vertex*Vector3(1,Grid.Y/Grid.XZ,1)
		var sample := grid.probe(point,mirror)
		if sample.x>=0 and sample.x<30 and absf(sample.y-center.y)<2:
			low = minf(low,point.y-sample.y)
	if is_finite(low):
		var lift := maxf(0,position.y-center.y-15*Grid.Y) if thrown else 0.0
		rock_offset = clampf(lift-low,-1,1)
	if get_child_count():
		# The shader projects the model origin in terrain units.
		(get_child(0) as MeshInstance3D).position = basis.inverse()*Vector3.UP*rock_offset

# Accumulated physics time can miss a complete POS cycle by a few
# ulps. At a discontinuous loop that would keep the old endpoint.
func route_phase(time: float) -> float:
	var frame := time*frames_per_second
	var nearest := roundf(frame)
	if absf(frame-nearest)<0.000001:
		frame = nearest
	return fmod(frame,route.size())

func route_position(sample: float) -> Vector3:
	var i := int(sample)
	var j := mini(i+1,route.size()-1)
	if not hover_run.is_empty():
		# The second pair wraps halfway through the POS table. Never
		# interpolate the return across the ford, even for contact probes.
		if hover_run[j].z>hover_run[i].z+100:
			return hover_run[i]
		return hover_run[i].lerp(hover_run[j],sample-i)
	return route[i].lerp(route[j],sample-i)

func route_pose(sample: float) -> Transform3D:
	var i := int(sample)
	# 0x435710 advances the position but uses the departing angle.
	var a := angles[i-1]
	var b := angles[i]
	var axes := Basis.from_euler(Vector3(lerp_angle(a.x,b.x,sample-i),lerp_angle(a.y,b.y,sample-i),
		lerp_angle(a.z,b.z,sample-i)))
	if mirror:
		axes.x *= -1
	return Transform3D(axes,route_position(sample))

# Effect 10, Windows 0x43215e..0x432252. The car follows its own
# path for frames 0 through 30. Interpolate between the 36 Hz poses.
func avalanche_pose(start: Transform3D, elapsed: float) -> Transform3D:
	var frame := clampf(elapsed*FPS,0,31)
	var whole := floori(frame)
	# Horizontal steps are 10 through frame 20, then 9, 8, ... 0.
	var tail := maxi(0,whole-21)
	var travel := whole*10-tail*(tail+1)*0.5+(frame-whole)*mini(10,30-whole)
	var lift := minf(frame,10)*4-maxf(frame-10,0)*10
	var direction := -1.0 if mirror else 1.0
	var offset := Vector3(direction*travel*Grid.XZ,lift*Grid.Y,travel*Grid.XZ)
	var angles_at_hit := start.basis.get_euler()
	angles_at_hit.x -= frame*0.25
	angles_at_hit.z -= direction*frame*0.2
	return Transform3D(Basis.from_euler(angles_at_hit),start.origin+offset)

func obstacle_position() -> Vector3:
	return probe_pose.origin if probing else position

func move(time: float, dt: float, contact_time := NAN) -> void:
	if shared_prop:
		transform = shared_prop.transform
		visible = shared_prop.visible
		thrown = shared_prop.thrown
		hits = shared_prop.hits
		if kind==152 and get_child_count():
			get_child(0).position = shared_prop.get_child(0).position
		return
	if not route.is_empty():
		var phase := route_phase(time)
		var pose := route_pose(phase)
		var wrapped := not hover_run.is_empty() and absf(pose.origin.z-position.z)>100
		transform = pose
		if not wheel_path.is_empty():
			var i := int(phase)
			var distance := wheel_path[i].lerp(wheel_path[mini(i+1,wheel_path.size()-1)],phase-i)
			get_child(0).set_instance_shader_parameter("wheel_travel",distance)
		# 0x4226c6 checks the vehicle before 0x417830 updates POS.
		# Retain the completed pose separately from the rendered mesh.
		probing = original_centres and kind in CENTRE_KINDS and is_finite(contact_time)
		if probing:
			probe_pose = route_pose(route_phase(contact_time))
		if int(phase)==0 or wrapped:
			reset_physics_interpolation()
	elif kind in [150,152,153,154]:
		# 0x4299b0 checks the overlapping outlines on the same 36 Hz
		# clock as flight. A glancing corner at 120 Hz can give a
		# very different chord from the next full contact sample.
		phase += dt*FPS
		prop_tick = false
		while phase>=1-1e-8:
			phase -= 1
			prop_tick = not thrown
			if thrown:
				_fly()
				if not rock_vertices.is_empty():
					_support_rock()

# Windows 0x42a01e. Rates are in MSH units and tenths of degrees per step.
func _fly() -> void:
	travel *= Vector3(0.99,1,0.99)
	travel.y -= 0.4
	prop_angle = wrapf(prop_angle+tumble*PI/1800,0,TAU)
	basis = Basis.from_euler(Vector3(prop_angle,-prop_angle,prop_angle))
	if mirror:
		basis = basis.scaled(Vector3(-1,1,1))
	tumble *= 0.98
	position += travel*Vector3(Grid.XZ,Grid.Y,Grid.XZ)
	if position.y <= -10000*Grid.Y or absf(position.x)>Grid.ORIGIN*Grid.XZ or absf(position.z)>Grid.ORIGIN*Grid.XZ:
		position.y = maxf(position.y,-10000*Grid.Y)
		thrown = false
		hide()
		return
	if not grid:
		return
	var face := grid.prop_face(position,mirror)
	if face==Grid.EMPTY:
		return
	var floor_y := grid.face_height(position,mirror,face)+15*Grid.Y
	if position.y>=floor_y:
		return
	var speed := travel.length()
	if speed<=2:
		travel = Vector3.ZERO
		tumble = 0
		thrown = false
		return
	var normal := grid.face_normal(face,mirror)
	# 0x42a8e6 only reflects motion into the surface. The SRF
	# winding points into the road, so that component is positive.
	if travel.dot(normal)>0:
		travel = travel.bounce(normal)
	travel *= Vector3(0.9,0.6,0.9)
	travel.y = minf(20,travel.y)
	position.y = floor_y
	tumble = speed*5

# Overlap against an axis-aligned square in the road plane. Loose
# objects also need the shallowest penetration axis for the impulse.
static func square_normal(axes: Basis, box: AABB, delta: Vector3, extent: float) -> Vector3:
	var offset := delta-axes*box.get_center()
	var normal := Vector3.ZERO
	var depth := INF
	for axis: Vector3 in [axes.x,axes.z,Vector3.RIGHT,Vector3.BACK]:
		var radius := (axis*axes).abs().dot(box.size)*0.5+extent*(absf(axis.x)+absf(axis.z))
		var distance := axis.dot(offset)
		var overlap := radius-absf(distance)
		if overlap<=0:
			return Vector3.ZERO
		if overlap<depth:
			depth = overlap
			normal = -axis if distance<0 else axis
	return normal

static func planar(pose: Transform3D) -> Basis:
	return Basis(Vector3.UP,atan2(pose.basis.z.x,pose.basis.z.z))

# Windows 0x41bc52, 0x429230. The car always has mass 10 in this solver.
# Intersect the car outline with the 60-unit square at the PLC pivot.
func scatter(pose: Transform3D, box: AABB, velocity: Vector3, spin: float, axle_step := Vector3.INF) -> bool:
	if thrown or not prop_tick or not visible or not contact_enabled or kind not in [150,152,153,154]:
		return false
	var delta := position-pose.origin
	if absf(delta.y)>=50*Grid.Y or maxf(absf(delta.x),absf(delta.z))>=150*Grid.XZ:
		return false
	var axes := planar(pose)
	var normal := square_normal(axes,box,delta,30*Grid.XZ)
	if normal==Vector3.ZERO:
		return false
	var local := axes.inverse()*delta-box.get_center()
	# Use the common chord like 0x429550. Fall back to the minimum
	# penetration axis when one outline lies entirely inside the other.
	var nearest := axes*(box.get_center()+local.clamp(-box.size*0.5,box.size*0.5))
	var hull := PackedVector2Array()
	var square := PackedVector2Array()
	for sign_pair: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2.ONE,Vector2(-1,1)]:
		var corner := axes*(box.get_center()+Vector3(sign_pair.x,0,sign_pair.y)*box.size*0.5)
		hull.append(Vector2(corner.x,corner.z))
		square.append(Vector2(delta.x,delta.z)+sign_pair*30*Grid.XZ)
	var crossings := PackedVector2Array()
	for i in 4:
		for j in 4:
			var hit = Geometry2D.segment_intersects_segment(hull[i-1],hull[i],square[j-1],square[j])
			if hit!=null:
				crossings.append(hit)
	var frame := preload("impact.gd").new()
	if frame.fit(crossings):
		normal = frame.normal
		nearest = frame.point
	var arm := (nearest-delta).cross(normal).y/Grid.XZ
	# 0x427ce0 averages the two axle displacements of one driving step.
	# The solver reads the yaw rate directly from the driving model.
	var lever := nearest.cross(normal).y/Grid.XZ
	var step := axle_step if axle_step.is_finite() else velocity*(Car.Handling.MOVE_STEP/Grid.XZ)
	return _launch(normal,arm,lever,step,spin)

func _launch(normal: Vector3, arm: float, lever: float, step: Vector3, spin: float) -> bool:
	var closing := (step-prop_launch).dot(normal)+lever*spin-arm*prop_spin
	if closing<=0:
		return false
	var weight := 25.0 if kind==152 else (2.0 if kind==153 else 0.3)
	var inertia := 8000.0 if kind==152 else (1500.0 if kind==153 else 100.0)
	var impulse := 1.5*closing/(10+weight)
	var change := 10*impulse/(1+arm*arm*weight/inertia)
	travel = prop_launch+normal*change
	# 0x429e5c keeps the solver result at +6c/+74/+7c even
	# after +24/+2c/+34 stop. +8c is the truncated impact speed.
	prop_launch = travel
	prop_spin += change*arm*weight/inertia
	# A subtraction of two single-precision positions can yield
	# 7.9999995 for an eight-unit step. Resolve one float ULP at the
	# integer boundary before truncating as in the Windows solver.
	var nearest := roundf(closing)
	tumble = 5*int(nearest if absf(closing-nearest)<=closing*1.1920929e-7 else closing)
	# 0x429ee8 consumes one 14-bit fraction after a successful hit.
	travel.y = 2+2*launch_rng.sample()
	# 0x429dad copies back spin, but skips the two temporary displacement
	# values. Applying them to the drivetrain would stop the car.
	var turn := lever*10/4000
	yaw_impulse = -weight*impulse*turn/(1+lever*turn)
	thrown = true
	hits += 1
	if closing>10:
		clatter.emit(position,closing)
	return true

# Separating axes for one MSH triangle and the car's oriented box.
static func _separated(axis: Vector3, a: Vector3, b: Vector3, c: Vector3, half: Vector3) -> bool:
	var radius := axis.abs().dot(half)
	var x := a.dot(axis)
	var y := b.dot(axis)
	var z := c.dot(axis)
	return minf(x,minf(y,z)) > radius or maxf(x,maxf(y,z)) < -radius

static func _triangle(a: Vector3, b: Vector3, c: Vector3, half: Vector3) -> bool:
	var normal := (b-a).cross(c-a)
	if normal.is_zero_approx() or _separated(normal,a,b,c,half):
		return false
	for axis: Vector3 in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
		if _separated(axis,a,b,c,half):
			return false
		for edge: Vector3 in [b-a,c-b,a-c]:
			if _separated(axis.cross(edge),a,b,c,half):
				return false
	return true

# Test the whole rotated vehicle in X/Z, keeping the original height
# gate. The projected triangle and box have at most five separating axes.
func _projected(pose: Transform3D, box: AABB, faces: PackedVector3Array) -> bool:
	if absi(int(pose.origin.y/Grid.Y+5)-roundi(position.y/Grid.Y))>=190:
		return false
	var local := Transform3D(planar(pose),pose.origin).inverse()*transform
	var span := local*bounds
	if span.end.x<box.position.x or span.position.x>box.end.x \
			or span.end.z<box.position.z or span.position.z>box.end.z:
		return false
	local.origin -= box.get_center()
	var half := box.size*0.5
	for i in range(0,faces.size(),3):
		var a := local*faces[i]
		var b := local*faces[i+1]
		var c := local*faces[i+2]
		if _separated(Vector3.RIGHT,a,b,c,half) or _separated(Vector3.BACK,a,b,c,half):
			continue
		if not (_separated(Vector3.UP.cross(b-a),a,b,c,half) \
				or _separated(Vector3.UP.cross(c-b),a,b,c,half) \
				or _separated(Vector3.UP.cross(a-c),a,b,c,half)):
			return true
	return false

func _funnel(pose: Transform3D, box: AABB) -> bool:
	var point := pose.origin
	if original_centres:
		if not _traffic(point):
			return false
	elif not _projected(pose,box,marked):
		return false
	# 0x4262a4 also requires a body within 50 height units of the road.
	var body := point+Vector3.UP*(5*Grid.Y)
	var reach := Vector3.UP*(50*Grid.Y)
	var ray := PhysicsRayQueryParameters3D.create(body+reach,body-reach,1)
	var road := get_world_3d().direct_space_state.intersect_ray(ray)
	if road.is_empty():
		return false
	var surface: Vector3 = road.position
	return not original_centres or _near_road(body.y,surface.y)

static func _near_road(body_y: float, surface_y: float) -> bool:
	return absf(_map_unit((body_y-surface_y)/Grid.Y))<50

# Restore integer map coordinates after the single-precision world
# transform, before truncating a height or flooring a horizontal offset.
static func _map_unit(value: float) -> float:
	var nearest := roundf(value)
	return nearest if absf(value-nearest)<0.001 else value

# Windows 0x4288b5..0x4289d8 tests the centre against the X/Z
# projection. Use the same half-open Z range and truncated intersection.
func _traffic(point: Vector3) -> bool:
	var obstacle := probe_pose if probing else transform
	var height := point.y/Grid.Y+5
	if rolling_rock:
		# Cape Thor has a separate three-axis check at 0x424795.
		# Compare the largest component in map units. Roundoff in the
		# single-precision world transform must not turn a tie into a hit.
		var delta := (point-obstacle.origin)/Vector3(Grid.XZ,Grid.Y,Grid.XZ)
		delta.y += 5
		var distance := maxf(absf(delta.x),maxf(absf(delta.y),absf(delta.z)))
		return distance<30 and not is_equal_approx(distance,30.0)
	if absi(int(_map_unit(height))-roundi(obstacle.origin.y/Grid.Y))>=190:
		return false
	# 0x428813 reads the translated origin, ignoring POS angles even
	# while the funnel spins. Restore the original X on mirrored tracks.
	var local := point-obstacle.origin
	if mirror:
		local.x = -local.x
	if local.x<bounds.position.x-Grid.XZ or local.x>bounds.end.x+Grid.XZ \
			or local.z<bounds.position.z-Grid.XZ or local.z>bounds.end.z+Grid.XZ:
		return false
	if footprint.is_empty():
		var faces := marked if triangles.is_empty() else triangles
		for v in faces:
			footprint.append(Vector2(roundf(v.x/Grid.XZ),roundf(v.z/Grid.XZ)))
	var x := floori(_map_unit(local.x/Grid.XZ))
	var z := floori(_map_unit(local.z/Grid.XZ))
	for i in range(0,footprint.size(),3):
		var inside := false
		var b := footprint[i+2]
		for j in 3:
			var a := footprint[i+j]
			if (a.y>z)!=(b.y>z) and a.x+int((b.x-a.x)*(z-a.y)/(b.y-a.y))>x:
				inside = not inside
			b = a
		if inside:
			return true
	return false

func touches(pose: Transform3D, box: AABB) -> bool:
	if not contact_enabled or not visible or thrown:
		return false
	# 0x4287f3 accepts types 300 to 349. The five type-357 snow
	# models animate with the avalanche but cannot trigger it.
	if original_centres and kind==357:
		return false
	if kind==302 and not marked.is_empty():
		return _funnel(pose,box)
	# Packed scenes already carry the model. The data-only loader retains
	# its vertices even when running without a renderer.
	if marked.is_empty() and triangles.is_empty() and has_node("Model"):
		triangles = $Model.mesh.get_faces()
	if original_centres and kind in [300,303,304]:
		return _traffic(pose.origin)
	var faces := triangles if marked.is_empty() else marked
	if kind==300:
		if rolling_rock:
			# Test the whole rising or falling ball against the oriented
			# vehicle, including the roof, in the same units as the models.
			var delta := position-pose.origin
			delta.y *= Grid.XZ/Grid.Y
			var center := pose.basis.inverse()*delta
			return center.distance_squared_to(center.clamp(box.position,box.end))<=rock_radius*rock_radius
		return _projected(pose,box,body_faces)
	var local := pose.affine_inverse()*transform
	if not box.intersects(local*bounds):
		return false
	local.origin -= box.get_center()
	for i in range(0,faces.size(),3):
		if _triangle(local*faces[i],local*faces[i+1],local*faces[i+2],box.size*0.5):
			return true
	return false

# A landing can leave one corner inside the funnel. Only lift each
# driver once until the vehicle has cleared the moving footprint.
func vehicle_contact(node: Node3D, pose: Transform3D, box: AABB) -> bool:
	var hit := touches(pose,box)
	if kind!=302:
		return hit
	var id := node.get_instance_id()
	if not hit:
		lifted.erase(id)
		return false
	if lifted.has(id):
		return false
	lifted[id] = true
	return true

func contact(car: Car, box: AABB, axle_step := Vector3.INF) -> bool:
	if shared_prop:
		return shared_prop.contact(car,box,axle_step)
	if thrown or (kind!=302 and obstacle_position().distance_squared_to(car.position)>1600):
		return false
	var loose := kind >= 150 and kind <= 154
	if loose:
		if car.flight.corners.size()==4:
			box = car.flight.hull
		if not scatter(car.transform.translated(Vector3.DOWN*car.height),box,car.linear_velocity,car.angular_velocity.y,axle_step):
			return false
		car.angular_velocity.y += yaw_impulse
		return true
	if kind not in [300,302,303,304,357]:
		return false
	if not vehicle_contact(car,car.transform.translated_local(Vector3.DOWN*car.height),box):
		return false
	if kind == 302:
		# The moving funnel lifts the car. Drive controls its return.
		pass
	elif kind in [304,357] and route.size() > 1:
		# Drive takes over the vehicle for the avalanche effect.
		pass
	elif kind in [303,304,357]:
		if car.flattened():
			return false
		car.squash()
	else:
		car.systems.wreck("Vulkankugel getroffen" if rolling_rock else "Hindernis getroffen")
	hits += 1
	return true
