extends Node3D
## A placed mesh, either animated from POS samples or displaced on contact.
const Car = preload("../drive/kiesel.gd")
const FPS := 30.0
@export var kind := 0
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
	kind = file.get_32()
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
	position = rest if route.is_empty() else route[0]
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

func move(time: float, dt: float) -> void:
	if not route.is_empty():
		var phase := fmod(time*frames_per_second,route.size())
		var i := int(phase)
		var j := mini(i+1,route.size()-1)
		position = route[i].lerp(route[j],phase-i)
		var a := angles[i]
		var b := angles[j]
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

func overlaps(front: Vector3, back: Vector3, radius: float) -> bool:
	var padding := Vector3(radius,0.65,radius)
	var box := AABB(bounds.position-padding,bounds.size+padding*2)
	if not box.intersects_segment(front,back):
		return false
	if marked.is_empty():
		return true
	# A broad box would make the empty space between wings lethal.
	for j in range(0,marked.size(),3):
		for edge in 3:
			var closest := Geometry3D.get_closest_points_between_segments(front,back,
				marked[j+edge],marked[j+(edge+1)%3])
			if closest[0].distance_squared_to(closest[1]) < radius*radius:
				return true
		for point: Vector3 in [front,back]:
			if Geometry3D.segment_intersects_triangle(point+Vector3.UP*0.65,point-Vector3.UP*0.65,
					marked[j],marked[j+1],marked[j+2]) != null:
				return true
	return false

func contact(car: Car, half_length: float) -> bool:
	if thrown > 0 or position.distance_squared_to(car.position) > 1600:
		return false
	var loose := kind >= 150 and kind <= 154
	if not loose and kind not in [300,302,303,304,357]:
		return false
	var along := car.global_basis.z*half_length
	if not overlaps(to_local(car.position-along),to_local(car.position+along),0.5*car.track_width):
		return false
	if loose:
		if car.linear_velocity.length() < 1:
			return false
		var outward := (position-car.position).slide(Vector3.UP).normalized()
		travel = car.linear_velocity.slide(Vector3.UP).limit_length(24)*0.32+outward*2.4
		thrown = 4
		car.linear_velocity *= 0.98
	elif kind in [304,357] and route.size() > 1:
		# Drive takes over the vehicle along this avalanche's POS samples.
		pass
	elif kind in [303,304,357]:
		car.systems.squash()
		car.linear_velocity *= 0.72
		car.systems.shield_until = car.systems.flattened_until+36
	else:
		car.systems.wrecked = true
	hits += 1
	return true
