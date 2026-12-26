extends "flight.gd"
## Keep the road index for scoring, but move the body freely across the gap.
signal rail_sound(at: Vector3, closing: float)
var mass: float
enum {FLYING, LANDED, MISSED, WATER}
var jump := -1
var velocity := Vector3.ZERO
var elapsed := 0.0
var drop := 0.0
var height := 0.0
var offset := Vector3.ZERO
var recovery := 0.0
var facing := Basis.IDENTITY

func clear() -> void:
	reset()
	jump = -1
	recovery = 0
	offset = Vector3.ZERO

func run_up(level: Level, index: int, node: Node3D, prior: Vector3, speed: float, dt: float) -> void:
	if index<0 or speed<=0:
		if ramp>=0:
			reset()
		return
	var delta := node.position-level.lips[index]
	if delta.length_squared()>225:
		if ramp>=0:
			reset()
		return
	var forward := (level.landings[index]-level.lips[index]).slide(Vector3.UP).normalized()
	var heading := atan2(-forward.x,-forward.z)
	var along := delta.dot(forward)
	if ramp<0 and along>1:
		return
	# The route joins two markers across the gap. Its interpolated Y
	# can be metres below the ramp, outside the reach of the probes.
	var point := node.position
	point.y = level.lips[index].y if not is_finite(bottom) else bottom
	prior.y = point.y
	var space := level.get_world_3d().direct_space_state
	var ready := approach(space,index,point,prior,heading,speed,dt)
	if is_finite(bottom):
		node.position.y = bottom
		node.rotation = Vector3(-pitch,heading,-bank)
	if ready and absf(along)<7:
		launch(index,node,speed*forward,rate,heading,pitch,bank)

func reach(landing_y: float) -> float:
	var distance := maxf(0,height-landing_y)/UNIT
	var down := drop+0.5*GRAVITY
	var steps := (sqrt(down*down+2*GRAVITY*distance)-down)/GRAVITY
	return travel(velocity,0,steps*STEP).length()

func aim_at(origin: Vector3, target: Vector3) -> void:
	# Pick a heading at takeoff. The road can already be curving away
	# beyond the landing gate when a turbo carries us over it.
	var heading := (target-origin).slide(Vector3.UP)
	var turn := clampf(velocity.signed_angle_to(heading,Vector3.UP),-0.28,0.28)
	velocity = velocity.rotated(Vector3.UP,turn)
	yaw += turn

func launch(index: int, node: Node3D, planar: Vector3, down: float, heading: float, nose: float,
		roll: float, angular := 0.0) -> void:
	start(heading,angular,nose,roll)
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
	if drop+GRAVITY*steps<0:
		return FLYING
	var space := level.get_world_3d().direct_space_state
	var face := space.intersect_ray(PhysicsRayQueryParameters3D.create(prior,node.position,Level.ROCK|Level.CROSSING))
	if face and face.collider.get_meta("contact_code") in [110,131]:
		node.position = face.position
		return WATER if face.collider.get_meta("contact_code")==131 else MISSED
	var reach := height_range(velocity.length()*3.6)
	var deck := space.intersect_ray(PhysicsRayQueryParameters3D.create(
		node.position+Vector3.UP*0.12,node.position-Vector3.UP*reach,Level.DECK))
	if deck and deck.collider.get_meta("contact_code")==10:
		var hit := rail(level,prior,deck.position,velocity,elapsed,mass,dt)
		if hit:
			velocity = hit.velocity/TRAVEL
			node.position -= hit.normal*hit.SEPARATION
			rail_sound.emit(node.position,hit.closing)
	var tick := floori(steps+1e-8)
	var at := prior.lerp(node.position,clampf((tick*STEP-time)/dt,0,1))
	if hits_rock(space,at,heading,velocity.length(),tick,drop+GRAVITY*tick,level.landings[jump].y):
		return MISSED
	var top := Vector3(node.position.x,prior.y+STEP_UP,node.position.z)
	var road := space.intersect_ray(PhysicsRayQueryParameters3D.create(top,node.position,1))
	if road and road.normal.y>0.45:
		if level.deck_at(road.position)==20:
			return MISSED
		node.position = road.position
		node.basis = Basis.looking_at(velocity.slide(road.normal),road.normal)
		return LANDED
	if node.position.y<level.landings[jump].y-8 or elapsed>2.5:
		return MISSED
	return FLYING

func rejoin(node: Node3D, pose: Transform3D) -> void:
	clear()
	offset = node.position-pose.origin
	facing = node.basis
	recovery = 1

func align_to_road(node: Node3D) -> void:
	if recovery>0:
		node.position += offset*recovery
		node.basis = node.basis.slerp(facing,recovery)
