extends RefCounted
## Planar collision of the four body edges in the Windows driving model.
const Squash = preload("squash.gd")
const Car = preload("../drive/kiesel.gd")
const Fleet = preload("fleet.gd")
const UNIT := 0.045/0.04596
const TRAVEL := preload("handling.gd").TRAVEL
const INERTIA := 8000.0
const RESTITUTION := 0.6
const SEPARATION := 0.25*UNIT

class Body:
	var bounds: AABB
	var hull: AABB
	var mass: float
	var pose: Transform3D
	var velocity: Vector3
	var spin := 0.0
	var down := 0.0
	var active := true
	var impact := 0.0
	var point := Vector3.ZERO

	func _init(fleet: Fleet, model: int) -> void:
		bounds = fleet.footprint(model)
		mass = fleet.spec(model).kg
		var shell := fleet.meshes[model*5].get_aabb()
		# Only the shell participates in car-to-car contacts. Keep all five
		# parts in bounds for traffic, the recovery checks and the effects.
		hull = AABB(shell.position*1.1,shell.size*1.1)

	func read_player(car: Car, airborne := Vector3.INF) -> void:
		active = car.visible and not car.flattened()
		if airborne.is_finite():
			# During a jump Drive moves the frozen car around a world-up pivot.
			pose = car.transform.translated(Vector3.DOWN*car.height)
			velocity = airborne
			spin = car.flight.spin
			down = car.flight.rate*car.flight.UNIT/car.flight.STEP
		else:
			active = active and not car.freeze
			pose = car.transform.translated_local(Vector3.DOWN*car.height)
			velocity = car.linear_velocity
			spin = car.angular_velocity.y
			down = -velocity.y

	func write_player(car: RigidBody3D, height: float) -> void:
		car.position = pose.origin+pose.basis.y*height
		car.linear_velocity = velocity
		car.angular_velocity = Vector3(car.angular_velocity.x,spin,car.angular_velocity.z)

	func flat() -> Basis:
		return Basis(Vector3.UP,atan2(pose.basis.z.x,pose.basis.z.z))

	func corners(offset: Vector3) -> PackedVector2Array:
		var result := PackedVector2Array()
		var axes := flat()
		for xz: Vector2 in [Vector2(hull.position.x,hull.end.z),Vector2(hull.end.x,hull.end.z),
				Vector2(hull.end.x,hull.position.z),Vector2(hull.position.x,hull.position.z)]:
			var p := offset+axes.x*xz.x+axes.z*xz.y
			result.append(Vector2(p.x,p.z))
		return result

	func kick(normal: Vector3, arm: float, speed: float) -> void:
		# The original computes one denominator per body, using its own
		# signed lever and mass. Spin around Godot Y has the opposite sign
		# to the angle on the original X/Z map.
		var turn := 2*mass*arm/INERTIA
		var change := speed/(1+turn*arm)
		velocity += normal*(change*TRAVEL)
		spin += change*turn
		pose.origin += normal*signf(change)*SEPARATION

# At very close range the smaller downward velocity loses. The second
# slot loses a tie. The normal impulse still applies to this first pair.
static func pinned(a: Body, b: Body) -> Body:
	if not a.active or not b.active or absf(a.pose.origin.y-b.pose.origin.y)>=70*0.021:
		return null
	if not Squash.near(a.pose.origin,b.pose.origin,Squash.HIT):
		return null
	return a if a.down<b.down else b

static func penetration(a: Body, b: Body) -> Vector3:
	if not a.active or not b.active:
		return Vector3.ZERO
	var delta := b.pose.origin-a.pose.origin
	if absf(delta.y)>=70*0.021 or delta.x*delta.x+delta.z*delta.z>64*UNIT*UNIT:
		return Vector3.ZERO
	var axes := a.flat()
	var other := b.flat()
	delta += other*b.hull.get_center()-axes*a.hull.get_center()
	var first := a.hull.size*0.5
	var second := b.hull.size*0.5
	var depth := INF
	var normal := Vector3.ZERO
	for axis: Vector3 in [axes.x,axes.z,other.x,other.z]:
		var extent := (axis*axes).abs().dot(first)+(axis*other).abs().dot(second)
		var separation := axis.dot(delta)
		var overlap := extent-absf(separation)
		if overlap <= 0:
			return Vector3.ZERO
		if overlap < depth:
			normal = -axis if separation < 0 else axis
			depth = overlap
	return normal*depth

# Average all crossings for the impact point. The two furthest apart
# determine the tangent. Keep coordinates local for precision on large maps.
static func crossings(a: Body, b: Body, delta: Vector3) -> PackedVector2Array:
	var p := a.corners(Vector3.ZERO)
	var q := b.corners(delta)
	var hits := PackedVector2Array()
	for i in 4:
		var u := p[(i+1)%4]-p[i]
		for j in 4:
			var v := q[(j+1)%4]-q[j]
			var divisor := u.cross(v)
			if absf(divisor)<1e-7:
				continue
			var diff := q[j]-p[i]
			var s := diff.cross(v)/divisor
			var t := diff.cross(u)/divisor
			if s>=0 and s<=1 and t>=0 and t<=1:
				hits.append(p[i]+s*u)
	return hits

static func resolve(a: Body, b: Body, allow_impulse := true) -> bool:
	a.impact = 0
	b.impact = 0
	var overlap := penetration(a,b)
	if overlap.is_zero_approx():
		return false
	if not allow_impulse:
		separate(a,b,overlap)
		return true
	var delta := b.pose.origin-a.pose.origin
	var hits := crossings(a,b,delta)
	var normal := overlap.normalized()
	var center := Vector2.ZERO
	var longest := 0.0
	for i in hits.size():
		center += hits[i]
		for j in i:
			var chord := hits[i]-hits[j]
			if chord.length_squared()>longest:
				longest = chord.length_squared()
				normal = Vector3(-chord.y,0,chord.x).normalized()
	var point := delta*0.5
	if longest>1e-8:
		center /= hits.size()
		point = Vector3(center.x,delta.y*0.5,center.y)
		if normal.dot(point)<0:
			normal = -normal
	var first := point.cross(normal).y/UNIT
	var second := (point-delta).cross(normal).y/UNIT
	var closing := (a.velocity-b.velocity).dot(normal)/TRAVEL+first*a.spin-second*b.spin
	if closing>0:
		a.point = a.pose.origin+point
		b.point = a.point
		a.impact = closing
		b.impact = closing
		var impulse := closing*(1+RESTITUTION*RESTITUTION)/(a.mass+b.mass)
		a.kick(normal,first,-impulse*b.mass)
		b.kick(normal,second,impulse*a.mass)
	else:
		separate(a,b,overlap)
	return true

# Lane projection can leave a deep overlap. Subsequent passes in this
# physics tick can correct positions without repeating the impulse.
static func separate(a: Body, b: Body, overlap: Vector3) -> void:
	var correction := overlap.limit_length(2*SEPARATION)*0.5
	a.pose.origin -= correction
	b.pose.origin += correction
