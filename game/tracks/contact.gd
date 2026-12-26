extends RefCounted
## Shared contact step for the race grid and the two separate duel worlds.
class Body:
	var bounds: AABB
	var mass: float
	var pose: Transform3D
	var velocity: Vector3
	var active := true

	func _init(box: AABB, kg: float) -> void:
		bounds = box
		mass = kg

	func read_player(car: RigidBody3D, height: float) -> void:
		active = car.visible and not car.freeze
		pose = car.transform.translated_local(Vector3.DOWN*height)
		velocity = car.linear_velocity

	func write_player(car: RigidBody3D, height: float) -> void:
		car.position = pose.origin+pose.basis.y*height
		car.linear_velocity = velocity

# Test both vehicles' longitudinal and transverse axes. Resolve only in
# the road plane, so a side swipe cannot launch the other car into the air.
static func penetration(a: Body, b: Body) -> Vector3:
	if not a.active or not b.active:
		return Vector3.ZERO
	var delta := b.pose*b.bounds.get_center()-a.pose*a.bounds.get_center()
	var first := a.bounds.size*0.5
	var second := b.bounds.size*0.5
	var reach := first.length()+second.length()
	if delta.length_squared() >= reach*reach:
		return Vector3.ZERO
	var depth := INF
	var normal := Vector3.ZERO
	for axis: Vector3 in [Vector3.UP,a.pose.basis.x,a.pose.basis.z,b.pose.basis.x,b.pose.basis.z]:
		if axis != Vector3.UP:
			axis = axis.slide(Vector3.UP).normalized()
			if axis.is_zero_approx():
				continue
		var extent := (axis*a.pose.basis).abs().dot(first)+(axis*b.pose.basis).abs().dot(second)
		var separation := axis.dot(delta)
		var overlap := extent-absf(separation)
		if overlap <= 0:
			return Vector3.ZERO
		if axis != Vector3.UP and overlap < depth:
			normal = -axis if separation < 0 else axis
			depth = overlap
	if normal == Vector3.ZERO:
		return Vector3.ZERO
	return normal*depth

static func resolve(a: Body, b: Body) -> bool:
	var overlap := penetration(a,b)
	if overlap.is_zero_approx():
		return false
	var normal := overlap.normalized()
	var share := b.mass/(a.mass+b.mass)
	var correction := overlap.limit_length(0.65)
	a.pose.origin -= correction*share
	b.pose.origin += correction*(1-share)
	var closing := (a.velocity-b.velocity).dot(normal)
	if closing > 0:
		# Low restitution, with no minimum kick and no repeated impulse
		# when the cars already move apart.
		var change := normal*closing*1.12
		a.velocity -= change*share
		b.velocity += change*(1-share)
	return true
