extends "flight.gd"
## Keep the road index for scoring, but move the body freely across the gap.
signal rail_sound(at: Vector3, closing: float)
var mass: float
enum {FLYING, LANDED, MISSED, WATER}
var jump := -1
var hill_sector := -1
var velocity := Vector3.ZERO
var elapsed := 0.0
var drop := 0.0
var height := 0.0
var offset := Vector3.ZERO
var recovery := 0.0
var bounce_time := -1.0
var bounce_rate := 0.0
var bounce_y := 0.0
var facing := Basis.IDENTITY

func clear() -> void:
	reset()
	jump = -1
	hill_sector = -1
	recovery = 0
	bounce_time = -1
	offset = Vector3.ZERO

func run_up(level: Level, index: int, node: Node3D, prior: Vector3, planar: Vector3,
		angular: float, dt: float) -> void:
	if index<0:
		if ramp>=0:
			reset()
		return
	var delta := node.position-level.lips[index]
	if delta.length_squared()>225:
		if ramp>=0:
			reset()
		return
	var forward := (level.landings[index]-level.lips[index]).slide(Vector3.UP).normalized()
	if planar.dot(forward)<=0:
		reset()
		return
	var heading := atan2(node.basis.z.x,node.basis.z.z)
	var along := delta.dot(forward)
	if ramp<0 and along>1:
		return
	# The route joins two markers across the gap. Its interpolated Y
	# can be metres below the ramp, outside the reach of the probes.
	var point := node.position
	point.y = level.lips[index].y if not is_finite(bottom) else bottom
	prior.y = point.y
	var space := level.get_world_3d().direct_space_state
	var ready := approach(space,index,point,prior,heading,planar.length(),dt)
	if is_finite(bottom):
		node.position.y = bottom
		node.rotation = Vector3(-pitch,heading,-bank)
	if ready and absf(along)<7:
		launch(index,node,planar,rate,heading,pitch,bank,angular)

func launch(index: int, node: Node3D, planar: Vector3, down: float, heading: float, nose: float,
		roll: float, angular := 0.0) -> void:
	start(heading,angular,nose,roll,index==CREST)
	jump = index
	height = node.position.y
	velocity = planar
	drop = down
	elapsed = 0

func fly(level: Level, node: Node3D, dt: float) -> int:
	var prior := node.position
	var time := elapsed
	elapsed += dt
	var steps := elapsed/STEP
	node.position += travel(velocity,time,elapsed)
	node.position.y = height-fall(drop,steps)
	var heading := yaw+spin*elapsed
	node.rotation = Vector3(-nose_at(steps),heading,-bank)
	if jump==CREST:
		var hit := hill_rail(level,prior,node.position,velocity,elapsed,mass,dt)
		if hit:
			velocity = hit.velocity/TRAVEL
			heading = yaw+spin*elapsed
			node.position -= hit.normal*hit.SEPARATION
			rail_sound.emit(node.position,hit.closing)
	if drop+GRAVITY*steps<0:
		return FLYING
	var space := level.get_world_3d().direct_space_state
	var face := space.intersect_ray(PhysicsRayQueryParameters3D.create(prior,node.position,Level.ROCK|Level.CROSSING))
	if face and face.collider.get_meta("contact_code") in [110,131] and (jump!=CREST or face.normal.y>0.45):
		node.position = face.position
		return WATER if face.collider.get_meta("contact_code")==131 else MISSED
	if jump!=CREST:
		var reach := height_range(velocity.length()*3.6)
		var deck := space.intersect_ray(PhysicsRayQueryParameters3D.create(
			node.position+Vector3.UP*0.12,node.position-Vector3.UP*reach,Level.DECK))
		if deck and deck.collider.get_meta("contact_code")==10:
			var hit := rail(level,prior,deck.position,velocity,elapsed,mass,dt)
			if hit:
				velocity = hit.velocity/TRAVEL
				heading = yaw+spin*elapsed
				node.position -= hit.normal*hit.SEPARATION
				rail_sound.emit(node.position,hit.closing)
		var tick := floori(steps+1e-8)
		var at := prior.lerp(node.position,clampf((tick*STEP-time)/dt,0,1))
		if hits_rock(space,at,heading,velocity.length(),tick,drop+GRAVITY*tick,level.landings[jump].y):
			return MISSED
	var top := Vector3(node.position.x,prior.y+STEP_UP,node.position.z)
	var road := space.intersect_ray(PhysicsRayQueryParameters3D.create(top,node.position,1))
	if road and road.normal.y>0.45:
		if jump!=CREST and level.deck_at(road.position)==20:
			return MISSED
		if supported(space,road.position,heading,node.get_children().slice(1,5)):
			node.position = road.position
			node.basis = landing_basis(heading,road.normal)
			return LANDED
	if elapsed>2.5 or (jump!=CREST and node.position.y<level.landings[jump].y-8):
		return MISSED
	return FLYING

func rejoin(node: Node3D, pose: Transform3D, yaw_offset := 0.0) -> void:
	var landed := jump>=0
	clear()
	if landed:
		bounce_rate = rebound(drop+GRAVITY*elapsed/STEP)
		bounce_time = 0
		bounce_y = node.position.y
	offset = node.position-pose.origin
	facing = node.basis.rotated(Vector3.UP,-yaw_offset)
	recovery = 1

func settle(node: Node3D, dt: float) -> void:
	if bounce_time<0:
		return
	bounce_time += dt
	var y := bounce_y-fall(bounce_rate,bounce_time/STEP)
	if y<=node.position.y:
		bounce_time = -1
	else:
		node.position.y = y

func align_to_road(node: Node3D) -> void:
	if recovery>0:
		node.position += offset*recovery
		node.basis = node.basis.slerp(facing,recovery)
