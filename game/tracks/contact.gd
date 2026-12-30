extends RefCounted
## Planar collision of the four body edges in the Windows driving model.
const Squash = preload("squash.gd")
const Car = preload("../drive/kiesel.gd")
const Fleet = preload("fleet.gd")
const Impact = preload("impact.gd")
const UNIT := Impact.UNIT
const TRAVEL := Impact.TRAVEL
const INERTIA := Impact.INERTIA
const RESTITUTION := Impact.RESTITUTION
const SEPARATION := Impact.SEPARATION

class Body:
	var bounds: AABB
	var hull: AABB
	var reach: float
	var mass: float
	var pose: Transform3D
	var velocity: Vector3
	var spin := 0.0
	var down := 0.0
	var active := true
	var contact_time := 0.0
	var projected_change := Vector3.ZERO
	var impact := 0.0
	var point := Vector3.ZERO
	var axle_step := Vector3.ZERO
	var reset_count := -1
	var last_center := Vector3.INF
	var last_forward := Vector3.ZERO
	var axle_offset: float

	func _init(fleet: Fleet, model: int) -> void:
		bounds = fleet.footprint(model)
		mass = fleet.spec(model).kg
		var base := model*5
		axle_offset = fleet.offsets[base].z-(fleet.offsets[base+1].z+fleet.offsets[base+3].z)*0.5
		var shell := fleet.meshes[model*5].get_aabb()
		# Keep all five parts in bounds for traffic, recovery and effects.
		hull = preload("flight.gd").contact_hull(shell)
		# Enclose the off-centre hull for every yaw, even during a spin.
		var corner := hull.position.abs().max(hull.end.abs())
		reach = Vector2(corner.x,corner.z).length()+0.001

	# 0x427ce0 averages the two axle displacements before the next
	# contact pass. Keep the centre difference separate for precision.
	func sample_axles() -> void:
		axle_step = Vector3.ZERO
		if not active:
			last_center = Vector3.INF
			return
		var forward := -flat().z
		if last_center.is_finite():
			var delta := pose.origin-last_center+(forward-last_forward)*axle_offset
			axle_step = Vector3(delta.x,0,delta.z)/0.045
		last_center = pose.origin
		last_forward = forward

	func read_player(car: Car, airborne := Vector3.INF, elapsed := 0.0, offset := 0.0) -> void:
		if reset_count!=car.reset_count:
			reset_count = car.reset_count
			last_center = Vector3.INF
			axle_step = Vector3.ZERO
		contact_time = 0.0
		projected_change = Vector3.ZERO
		active = car.visible and not car.flattened()
		# Wheel probes and flight both subtract the height along world Y.
		# A local offset would slide the hull sideways on banked roads.
		pose = car.transform.translated(Vector3.DOWN*car.height)
		if airborne.is_finite():
			# A flip must not reverse the horizontal contact hull.
			if car.flight.somersault:
				pose.basis = Basis(Vector3.UP,car.flight.yaw+car.flight.spin*elapsed)
			velocity = airborne
			spin = car.flight.spin
			down = car.flight.rate*car.flight.UNIT/car.flight.STEP
		else:
			active = active and not car.freeze
			velocity = car.linear_velocity
			spin = car.angular_velocity.y
			down = -velocity.y
			if active and offset>0:
				contact_time = offset
				pose.origin += velocity.slide(Vector3.UP)*contact_time
				pose.basis = pose.basis.rotated(Vector3.UP,spin*contact_time)
				projected_change = car.contact_velocity_change(contact_time)
				velocity += projected_change

	func write_player(car: Car, height: float) -> void:
		if contact_time>0 and car.handling:
			car.handling.before_impact(car.classic_speed(),contact_time)
		# Apply only the impulse. Jolt still integrates the drive force.
		var result := pose.origin
		var outgoing := velocity-projected_change
		if contact_time>0:
			result -= outgoing.slide(Vector3.UP)*contact_time
		car.position = result+Vector3.UP*height
		car.linear_velocity = outgoing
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
	if absf(delta.y)>=70*0.021:
		return Vector3.ZERO
	var reach := a.reach+b.reach
	if delta.x*delta.x+delta.z*delta.z>reach*reach:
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
	var frame := Impact.new()
	var fitted := frame.fit(hits)
	var normal := frame.normal if fitted else overlap.normalized()
	var point := frame.point if fitted else delta*0.5
	point.y = delta.y*0.5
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
