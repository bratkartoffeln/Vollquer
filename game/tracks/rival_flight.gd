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
var facing := Basis.IDENTITY

func clear(keep_section := false) -> void:
	reset(keep_section)
	jump = -1
	hill_sector = -1
	recovery = 0
	offset = Vector3.ZERO

func run_up(level: Level, index: int, node: Node3D, prior: Vector3, planar: Vector3,
		angular: float, dt: float, motor: Handling = null) -> void:
	if index<0:
		if ramp>=0:
			reset(true)
		return
	var delta := node.position-level.lips[index]
	if delta.length_squared()>225:
		if ramp>=0:
			reset(true)
		return
	var forward := (level.landings[index]-level.lips[index]).slide(Vector3.UP).normalized()
	if planar.dot(forward)<=0:
		reset(true)
		return
	var heading := atan2(node.basis.z.x,node.basis.z.z)
	var along := delta.dot(forward)
	if ramp<0 and along>1:
		return
	# The route joins two markers across the gap. Its interpolated Y
	# can be metres below the ramp, outside the reach of the probes.
	var point := node.position
	var sampled := motor!=null and dt==STEP and previous_road.is_equal_approx(prior) and is_finite(rail_kmh)
	point.y = level.lips[index].y if not is_finite(bottom) else bottom
	prior.y = point.y
	var space := level.get_world_3d().direct_space_state
	var grade := motor.grade if motor else Vector2.ZERO
	var ready := approach(space,index,point,prior,heading,planar.length(),dt,grade,0.0,sampled)
	if is_finite(bottom):
		# The probe at the advanced point prepares the next movement.
		# Keep the height and angles of the step just driven until then.
		if sampled and not ready and is_finite(step_bottom):
			node.position.y = step_bottom
			ramp_lift = step_lift
			node.rotation = Vector3(-grade.x,heading,-grade.y)
		else:
			node.position.y = bottom
			ramp_lift = maxf(0,bottom-ground) if is_finite(ground) else 0.0
			node.rotation = Vector3(-pitch,heading,-bank)
	if ready and absf(along)<7:
		launch(index,node,planar,rate,heading,pitch,bank,angular)

# Keep the suspension clearance paired with the position being rendered.
# At the start of a free rebound, the first landing probe is still pending.
func display_clearance(y: float) -> float:
	if jump==CREST:
		var road := ground if elapsed==0 else landing_mean
		return clampf(y-road,0,CLEARANCE) if is_finite(road) else 0.0
	return ride_lift()

func launch(index: int, node: Node3D, planar: Vector3, down: float, heading: float, nose: float,
		roll: float, angular := 0.0) -> void:
	start(heading,angular,nose,roll,index==CREST)
	jump = index
	height = node.position.y
	velocity = planar
	drop = down
	elapsed = 0

func fly(level: Level, node: Node3D, dt: float) -> int:
	var end := elapsed+dt
	while end-elapsed>1e-8:
		var result := _advance_flight(level,node,substep(elapsed,end))
		if result!=FLYING:
			return result
	return FLYING

func _advance_flight(level: Level, node: Node3D, dt: float) -> int:
	var prior := node.position
	var time := elapsed
	sample_landing(prior,velocity,time,drop)
	elapsed += dt
	var steps := elapsed/STEP
	node.position += travel(velocity,time,elapsed)
	node.position.y = height-fall(drop,steps)
	var heading := yaw+spin*elapsed
	node.rotation = Vector3(-nose_at(steps),heading,-bank)
	if jump!=CREST:
		var stop := crossing_stop(drop,steps,node.position.y)
		if stop.is_finite():
			node.position = stop
			if absf(steps-roundf(steps))>1e-8:
				return FLYING
			return WATER if over_water else MISSED
	if jump==CREST:
		var hit := hill_rail(level,prior,node.position,velocity,elapsed,mass,dt)
		if hit:
			velocity = hit.velocity/TRAVEL
			heading = yaw+spin*elapsed
			node.position -= hit.normal*hit.SEPARATION
			rail_sound.emit(node.position,hit.closing)
	var rising := drop+GRAVITY*steps<0
	var space := level.get_world_3d().direct_space_state
	var face := space.intersect_ray(PhysicsRayQueryParameters3D.create(prior,node.position,Level.ROCK|Level.CROSSING))
	if face:
		var code: int = face.collider.get_meta("contact_code")
		var wall := code==110 and absf(face.normal.y)<0.70
		var clear_lip := rising and jump!=CREST and velocity.length()*elapsed<absf(corners[0].z)
		if wall and jump!=CREST and node.position.y<prior.y and node.get_child_count()>=5:
			var axle := node.get_child(1) as Node3D
			clear_lip = clears_lip(level,node.position,node.basis,axle.position.z,velocity.length()*3.6)
		var bank := code==110 and not wall and not crossing_point.is_finite()
		var defer_rock := code==110 and ground_before_wall(drop,elapsed)
		var water := code==131 and not over_water
		if not defer_rock and ((wall and not clear_lip) or (not rising and (water or bank))):
			node.position = face.position
			if code==131 and level.harbour:
				node.position = level.harbour.impact(node.position)
			return WATER if code==131 else MISSED
	if jump!=CREST:
		var hit := landing_rail(level,jump,prior,node.position,velocity,elapsed,mass,dt,rising)
		if hit:
			velocity = hit.velocity/TRAVEL
			heading = yaw+spin*elapsed
			node.position -= hit.normal*hit.SEPARATION
			rail_sound.emit(node.position,hit.closing)
		if rising:
			return FLYING
		var tick := floori(steps+1e-8)
		var at := prior.lerp(node.position,clampf((tick*STEP-time)/dt,0,1))
		if missed_landing(space,at,heading,velocity.length(),tick,drop+GRAVITY*tick,level.landings[jump].y):
			if crossing_point.is_finite():
				node.position = crossing_point
				if over_water:
					return WATER
			return MISSED
	if rising and not uphill_contact(node.position.y,elapsed):
		return FLYING
	var road := landing_road(space,prior,node.position,elapsed)
	if road:
		if jump!=CREST and level.deck_at(road.position)==20:
			return MISSED
		if supported(space,road.position,heading,node.get_children().slice(1,5)):
			node.position = road.position
			node.basis = landing_basis(heading,road.normal)
			return LANDED
	if elapsed>2.5:
		return MISSED
	if jump!=CREST and node.position.y<level.landings[jump].y-8 and not road_below(space,node.position,elapsed):
		return MISSED
	return FLYING

func rejoin(node: Node3D, pose: Transform3D, yaw_offset := 0.0) -> void:
	var landed := jump>=0
	var sampled := landed_on_grid
	var nose := nose_at(elapsed/STEP) if landed and not somersault else NAN
	clear(landed)
	if landed:
		touchdown(node.position.y,drop+GRAVITY*elapsed/STEP,nose,sampled)
	offset = node.position-pose.origin
	facing = node.basis.rotated(Vector3.UP,-yaw_offset)
	recovery = 1

func settle(node: Node3D, dt: float, prior_y := NAN) -> void:
	if bounce_time>=0:
		# Tyres sampled the road before this step. On a slope the route
		# can be well above those four contacts during the landing blend.
		node.position.y = bounce(rebound_road(prior_y,node.position.y),dt)

func on_rebound() -> bool:
	return grid!=null and bounce_time>=0

func ground_rail(level: Level, prior: Vector3, at: Vector3, heading: float, motion: Vector3,
		angular: float, forward: float, dt: float, spring_time := -1.0) -> Impact:
	if not on_rebound():
		return guardrail(level,prior,at,heading,mass,motion,angular,dt,Vector3.ZERO,spring_time)
	# Like the landing itself, the rebound uses the flag from the
	# footprint before travel and the position after travel (0x422ce9).
	var kmh := rail_kmh if is_finite(rail_kmh) else absf(forward)*3.6
	return level.guardrails.strike(at,heading,corners,mass,motion,angular,kmh,false,not rail_contact,contact_upper)

func align_to_road(node: Node3D) -> void:
	if recovery>0:
		node.position += offset*recovery
		node.basis = node.basis.slerp(facing,recovery)
