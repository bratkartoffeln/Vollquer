extends Node3D
## A placed mesh, either animated from POS samples or displaced on contact.
const Car = preload("../drive/kiesel.gd")
const FPS := 36.0
const Grid = preload("surface_grid.gd")
var rolling_rock := false
var tractor := false
var contact_plate := PackedVector3Array()
var footprint := PackedVector2Array()
@export var kind := 0
@export var contact_enabled := true
var triangles := PackedVector3Array()
@export_range(0.1,120.0) var frames_per_second := FPS
var rest := Vector3.ZERO
var route := PackedVector3Array()
@export_storage var angles := PackedVector3Array()
@export_storage var marked := PackedVector3Array()
@export_storage var bounds := AABB()
signal clatter(at: Vector3, closing: float)
var grid: Grid
var travel := Vector3.ZERO
var thrown := false
var phase := 0.0
var tumble := 0.0
var launch_rng := RandomNumberGenerator.new()
var recoil := Vector3.ZERO
var yaw_impulse := 0.0
var rock_vertices := PackedVector3Array()
var rock_offset := 0.0
var hits := 0
var mirror := false

func read(file: FileAccess, vertices: PackedVector3Array, coords: PackedVector2Array,
		paint: ShaderMaterial, minimum: int) -> int:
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

# The Canadian tractor has a flat type-80 rectangle instead of type-300
# faces. Use those two triangles for the same traffic test as the train.
func canadian_traffic() -> void:
	if kind!=300:
		return
	var faces := triangles
	if faces.is_empty() and get_child_count():
		faces = (get_child(0) as MeshInstance3D).mesh.get_faces()
	# The locomotive's flat shadow starts 42 map units behind its nose.
	# Project the actual front triangles for bumper contact before the
	# centre reaches the ordinary traffic footprint.
	if faces.size()==99*3 and contact_enabled:
		for i in range(0,faces.size(),3):
			if minf(faces[i].x,minf(faces[i+1].x,faces[i+2].x))<bounds.position.x+41*Grid.XZ:
				contact_plate.append_array(faces.slice(i,i+3))
		return
	if faces.size()!=118*3 or contact_enabled:
		return
	var plate := faces.slice(58*3,60*3)
	var area := 0.0
	for p in plate:
		if absf(p.y-plate[0].y)>0.001:
			return
	for i in [0,3]:
		area += absf((plate[i+1]-plate[i]).cross(plate[i+2]-plate[i]).y)*0.5
	if area<30 or area>31:
		return
	tractor = true
	contact_plate = plate
	marked = plate
	bounds = AABB(plate[0],Vector3.ZERO)
	for p in plate:
		bounds = bounds.expand(p)
	contact_enabled = true

# MSH coordinates have the same unit on all three axes. Restore local
# height before POS rotation. Keep the unscaled mesh for contact tests.
func setup_model() -> void:
	# Even a stationary cone can rotate about X and Z after an impact.
	# Scale the local mesh once, never the rotated world axes.
	var model := get_child(0) as MeshInstance3D if get_child_count() else null
	if model:
		model.scale.y = Grid.XZ/Grid.Y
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

func move(time: float, dt: float) -> void:
	if not route.is_empty():
		var phase := fmod(time*frames_per_second,route.size())
		var i := int(phase)
		var j := mini(i+1,route.size()-1)
		position = route[i].lerp(route[j],phase-i)
		# 0x435710 advances the position but uses the departing angle.
		var a := angles[i-1]
		var b := angles[i]
		basis = Basis.from_euler(Vector3(lerp_angle(a.x,b.x,phase-i),lerp_angle(a.y,b.y,phase-i),
			lerp_angle(a.z,b.z,phase-i)))
		if mirror:
			basis.x *= -1
		if i == 0:
			reset_physics_interpolation()
	elif thrown:
		phase += dt*FPS
		while thrown and phase>=1-1e-8:
			phase -= 1
			_fly()
			if not rock_vertices.is_empty():
				_support_rock()

# Windows 0x42a01e. Rates are in MSH units and tenths of degrees per step.
func _fly() -> void:
	travel *= Vector3(0.99,1,0.99)
	travel.y -= 0.4
	rotate_object_local(Vector3.ONE.normalized(),sqrt(3)*tumble*PI/1800)
	tumble *= 0.98
	position += travel*Vector3(Grid.XZ,Grid.Y,Grid.XZ)
	if position.y <= -10000*Grid.Y or absf(position.x)>Grid.ORIGIN*Grid.XZ or absf(position.z)>Grid.ORIGIN*Grid.XZ:
		thrown = false
		hide()
		return
	if not grid:
		return
	# contact() already includes the car's 50-unit lookup offset.
	var probe := position+Vector3.UP*(100*Grid.Y)
	var sample := grid.contact(probe,mirror)
	if sample.x<0 or position.y>=sample.y+15*Grid.Y:
		return
	var speed := travel.length()
	if speed<=2:
		travel = Vector3.ZERO
		tumble = 0
		thrown = false
		return
	var normal := grid.face_normal(probe,mirror)
	travel = travel.bounce(normal)*Vector3(0.9,0.6,0.9)
	travel.y = minf(20,travel.y)
	position.y = sample.y+15*Grid.Y
	tumble = speed*5

# Windows 0x41bc52, 0x429230. The car always has mass 10 in this solver.
# Intersect the car outline with the 60-unit square at the PLC pivot.
func scatter(pose: Transform3D, box: AABB, velocity: Vector3, spin: float) -> bool:
	if thrown or not visible or not contact_enabled or kind not in [150,152,153,154]:
		return false
	var delta := position-pose.origin
	if absf(delta.y)>=50*Grid.Y or maxf(absf(delta.x),absf(delta.z))>=150*Grid.XZ:
		return false
	var axes := Basis(Vector3.UP,pose.basis.get_euler().y)
	var local := axes.inverse()*delta-box.get_center()
	var normal := Vector3.ZERO
	var depth := INF
	for axis: Vector3 in [axes.x,axes.z,Vector3.RIGHT,Vector3.BACK]:
		var radius := (axis*axes).abs().dot(box.size)*0.5+30*Grid.XZ*(absf(axis.x)+absf(axis.z))
		var distance := axis.dot(axes*local)
		var overlap := radius-absf(distance)
		if overlap<=0:
			return false
		if overlap<depth:
			depth = overlap
			normal = -axis if distance<0 else axis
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
	var closing := (velocity+Vector3.UP.cross(nearest)*spin).dot(normal)/(FPS*Grid.XZ)
	if closing<=0:
		return false
	var weight := 25.0 if kind==152 else (2.0 if kind==153 else 0.3)
	var inertia := 8000.0 if kind==152 else (1500.0 if kind==153 else 100.0)
	var impulse := 1.5*closing/(10+weight)
	travel = normal*(10*impulse/(1+arm*arm*weight/inertia))
	travel.y = launch_rng.randf_range(2,4)
	tumble = 5*travel.dot(normal)*arm*weight/inertia*(-1 if mirror else 1)
	var lever := nearest.cross(normal).y/Grid.XZ
	recoil = normal*(weight*impulse*FPS*Grid.XZ/(1+lever*lever*10/4000))
	yaw_impulse = -recoil.dot(normal)*lever*10/(Grid.XZ*4000)
	thrown = true
	phase = 0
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

# The tornado uses the car centre in the X/Z footprint, not a 3D
# intersection with the horizontal triangles above the pavement.
func _funnel(point: Vector3) -> bool:
	if absf(point.y+5*0.021-position.y)>=190*0.021:
		return false
	var local := transform.affine_inverse()*point
	if local.x<bounds.position.x or local.x>bounds.end.x or local.z<bounds.position.z or local.z>bounds.end.z:
		return false
	var inside := false
	for i in range(0,marked.size(),3):
		var a := marked[i]
		var b := marked[i+1]
		var c := marked[i+2]
		if Geometry2D.point_is_inside_triangle(Vector2(local.x,local.z),Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z)):
			inside = true
			break
	if not inside:
		return false
	# 0x4262a4 also requires a body within 50 height units of the road.
	var body := point+Vector3.UP*(5*0.021)
	var reach := Vector3.UP*(50*0.021)
	var ray := PhysicsRayQueryParameters3D.create(body+reach,body-reach,1)
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

# Windows 0x4288b5..0x4289d8 tests the centre against the X/Z
# projection. Use the same half-open Z range and truncated intersection.
func _traffic(point: Vector3, faces: PackedVector3Array) -> bool:
	var height := point.y/Grid.Y+5
	if rolling_rock:
		# Cape Thor has a separate three-axis check at 0x424795.
		var delta := (point-position).abs()
		return delta.x<30*Grid.XZ and delta.z<30*Grid.XZ and absf(height-position.y/Grid.Y)<30
	if absi(int(height)-roundi(position.y/Grid.Y))>=190:
		return false
	var local := transform.affine_inverse()*point
	if local.x<bounds.position.x-Grid.XZ or local.x>bounds.end.x+Grid.XZ \
			or local.z<bounds.position.z-Grid.XZ or local.z>bounds.end.z+Grid.XZ:
		return false
	if footprint.is_empty():
		for v in faces:
			footprint.append(Vector2(roundf(v.x/Grid.XZ),roundf(v.z/Grid.XZ)))
	var x := floori(local.x/Grid.XZ+0.0001)
	var z := floori(local.z/Grid.XZ+0.0001)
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

func _bumper(pose: Transform3D, box: AABB) -> bool:
	if contact_plate.is_empty() or absf(pose.origin.y+5*Grid.Y-position.y)>=190*Grid.Y:
		return false
	var local := pose.affine_inverse()*transform
	var half := box.size*0.5
	var center := box.get_center()
	var flat := Vector3(1,0,1)
	for i in range(0,contact_plate.size(),3):
		if _triangle((local*contact_plate[i]-center)*flat,(local*contact_plate[i+1]-center)*flat,
				(local*contact_plate[i+2]-center)*flat,half):
			return true
	return false

func touches(pose: Transform3D, box: AABB) -> bool:
	if not contact_enabled or not visible or thrown:
		return false
	if kind==302 and not marked.is_empty():
		return _funnel(pose.origin)
	# Packed scenes already carry the model. The data-only loader retains
	# its vertices even when running without a renderer.
	if marked.is_empty() and triangles.is_empty() and has_node("Model"):
		triangles = $Model.mesh.get_faces()
	var faces := triangles if marked.is_empty() else marked
	if kind==300:
		return _traffic(pose.origin,faces) or _bumper(pose,box)
	var local := pose.affine_inverse()*transform
	if not box.intersects(local*bounds):
		return false
	local.origin -= box.get_center()
	for i in range(0,faces.size(),3):
		if _triangle(local*faces[i],local*faces[i+1],local*faces[i+2],box.size*0.5):
			return true
	return false

func contact(car: Car, box: AABB) -> bool:
	if thrown or position.distance_squared_to(car.position) > 1600:
		return false
	var loose := kind >= 150 and kind <= 154
	if loose:
		if not scatter(car.transform.translated_local(Vector3.DOWN*car.height),box,car.linear_velocity,car.angular_velocity.y):
			return false
		car.linear_velocity -= recoil
		car.angular_velocity.y += yaw_impulse
		return true
	if kind not in [300,302,303,304,357]:
		return false
	if not touches(car.transform.translated_local(Vector3.DOWN*car.height),box):
		return false
	if kind == 302:
		# The moving funnel lifts the car. Drive controls its return.
		pass
	elif kind in [304,357] and route.size() > 1:
		# Drive takes over the vehicle along this avalanche's POS samples.
		pass
	elif kind in [303,304,357]:
		if car.flattened():
			return false
		car.squash()
	else:
		car.systems.wreck("Hindernis getroffen")
	hits += 1
	return true
