extends Node3D
## A placed mesh, either animated from POS samples or displaced on contact.
const Car = preload("../drive/kiesel.gd")
const FPS := 36.0
const Grid = preload("surface_grid.gd")
var rolling_rock := false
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
var travel := Vector3.ZERO
var thrown := 0.0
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

# MSH coordinates have the same unit on all three axes. Restore local
# height before POS rotation. Keep the unscaled mesh for contact tests.
func setup_model() -> void:
	if not (rolling_rock or kind in [303,304,357]) or not get_child_count():
		return
	var model := get_child(0) as MeshInstance3D
	if model:
		model.scale.y = Grid.XZ/Grid.Y
		model.set_instance_shader_parameter("rigid_roll",true)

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
	elif thrown > 0:
		thrown -= dt
		var t := minf(1,4-thrown)
		position = rest + travel*t + Vector3.UP*8*t*(1-t)
		basis = Basis.from_euler(Vector3(t*7.85,t*5.5,t*TAU))
		if mirror:
			basis.x *= -1
		if thrown <= 0:
			position = rest
			basis = Basis.IDENTITY
			if mirror:
				basis.x *= -1
			reset_physics_interpolation()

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

func touches(pose: Transform3D, box: AABB) -> bool:
	if not contact_enabled or not visible or thrown > 0:
		return false
	if kind==302 and not marked.is_empty():
		return _funnel(pose.origin)
	# Packed scenes already carry the model. The data-only loader retains
	# its vertices even when running without a renderer.
	if marked.is_empty() and triangles.is_empty() and has_node("Model"):
		triangles = $Model.mesh.get_faces()
	var faces := triangles if marked.is_empty() else marked
	if kind==300:
		return _traffic(pose.origin,faces)
	var local := pose.affine_inverse()*transform
	if not box.intersects(local*bounds):
		return false
	local.origin -= box.get_center()
	for i in range(0,faces.size(),3):
		if _triangle(local*faces[i],local*faces[i+1],local*faces[i+2],box.size*0.5):
			return true
	return false

func contact(car: Car, box: AABB) -> bool:
	if thrown > 0 or position.distance_squared_to(car.position) > 1600:
		return false
	var loose := kind >= 150 and kind <= 154
	if not loose and kind not in [300,302,303,304,357]:
		return false
	if not touches(car.transform.translated_local(Vector3.DOWN*car.height),box):
		return false
	if loose:
		if car.linear_velocity.length() < 1:
			return false
		var outward := (position-car.position).slide(Vector3.UP).normalized()
		travel = car.linear_velocity.slide(Vector3.UP).limit_length(24)*0.32+outward*2.4
		thrown = 4
		car.linear_velocity *= 0.98
	elif kind == 302:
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
