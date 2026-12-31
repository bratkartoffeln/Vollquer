extends RefCounted
## Free driving has neither course sectors nor a finish line. Supply the
## contact and recovery information the race normally gets from the track.
const Car = preload("../drive/kiesel.gd")
const Frame = preload("../race/input_frame.gd")
const Audio = preload("../race/arcade_fx.gd")
const Impact = preload("../tracks/impact.gd")
const ReturnPath = preload("../tracks/return_path.gd")
const Effects = preload("effects.gd")
const Vehicle = preload("vehicle.gd")
const Ground = preload("ground.gd")
const RoadProbe = preload("road_probe.gd")

var car: Car
var vehicle: Vehicle
var fx: Audio
var effects := Effects.new()
var returning: ReturnPath
var safe: Transform3D
var candidate: Transform3D
var water_time := 0.0
var tipped := 0.0
var last_wall := -100

func setup(selected: Vehicle, audio: Audio, tiles: Dictionary) -> void:
	vehicle = selected
	car = selected.car
	fx = audio
	if vehicle.model<0:
		return
	fx.load_driving_sounds()
	fx.motor(vehicle.fleet,vehicle.model)
	if vehicle.fleet.physical:
		vehicle.fleet.configure_driver(car,vehicle.model)
		fx.bind_turbo(car)
		RoadProbe.bind_car(car,tiles)

func spawn(ground: Vector3, yaw: float) -> void:
	safe = Transform3D(Basis(Vector3.UP,yaw),ground)
	candidate = safe
	returning = null
	effects.clear()
	car.show()
	car.freeze = true
	car.systems.interrupt_boost()
	car.systems.pressed = false
	car.systems.energy = 100
	if car.systems.classic_turbo:
		car.systems.classic_turbo.charge = 100
	car.reset_at(ground+Vector3.UP*(car.height+0.07),0,yaw)
	vehicle.reset()
	water_time = 0
	tipped = 0
	last_wall = -100

func step(dt: float, frame: Frame, below_map: bool) -> int:
	var previous := car.selected_gear()
	if car.handling:
		_walls()
		var throttle := frame.brake if car.reversing and not car.handling.manual else frame.gas
		car.handling.rev(dt,car.classic_speed(),throttle,false,car.skidding,car.reversing)
	car.systems.power(frame.boost,car.contacts>=2,car.linear_velocity.length()*3.6,
			car.handling.phase if car.handling else -1.0)
	frame.apply(car,dt)
	if car.handling and previous!=car.selected_gear():
		fx.gear_change()
	vehicle.update(dt,frame)
	effects.step(dt,frame)
	var surface := Ground.contact(car)
	water_time = water_time+dt if surface==Ground.WATER else 0.0
	tipped = tipped+dt if car.basis.y.y<0.35 else 0.0
	if below_map or water_time>=0.3 or tipped>=0.3 or car.systems.wrecked:
		_recover(water_time>0 or car.systems.wreck_water)
		return surface
	# Keep one vehicle length of dry road behind the most recent sample.
	# In particular, never set the car down with its nose over the river.
	if car.contacts==4 and car.basis.y.y>0.9 and not car.skidding and car.systems.tick-last_wall>24 \
			and surface>0 and surface<Ground.SOFT and car.position.distance_squared_to(candidate.origin)>64:
		safe = candidate
		candidate = Transform3D(Basis(Vector3.UP,car.rotation.y),car.position-Vector3.UP*car.height)
	return surface

func _recover(water: bool) -> void:
	var from := car.transform.translated(Vector3.DOWN*car.height)
	car.systems.explode(car.position)
	car.hide()
	car.freeze = true
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	returning = ReturnPath.new(from,safe,-1,safe.origin.y,vehicle.fleet.return_curve)
	effects.impact(from.origin,water,returning)

func return_step(dt: float) -> void:
	if returning.advance(dt,false):
		fx.restart_sound(Vector3.ZERO)
	car.transform = returning.pose().translated(Vector3.UP*car.height)
	effects.advance(dt)
	if returning.released and not car.visible:
		car.show()
		car.reset_physics_interpolation()
	if returning.landed():
		car.freeze = false
		car.reset_at(safe.origin+Vector3.UP*car.height,0,safe.basis.get_euler().y)
		vehicle.reset()
		if car.handling:
			returning.touchdown(car.flight,car.position.y)
			fx.landing(Vector3.ZERO,car.flight.bounce_rate)
		candidate = safe
		returning = null
		water_time = 0
		tipped = 0

func _walls() -> void:
	if car.get_contact_count()==0:
		return
	var state := PhysicsServer3D.body_get_direct_state(car.get_rid())
	var hit := Impact.new()
	var count := 0
	var wall := 0
	# Average a face's contact points so a straight-on hit does not
	# spin the car around the first corner reported by the solver.
	for i in state.get_contact_count():
		var body := state.get_contact_collider_object(i) as StaticBody3D
		if not body or (body.collision_layer&4)==0:
			continue
		var normal := -state.get_contact_local_normal(i).slide(Vector3.UP).normalized()
		if normal==Vector3.ZERO or (count and normal.dot(hit.normal)<0.98):
			continue
		wall = body.get_instance_id()
		hit.normal = normal
		hit.point += state.get_contact_local_position(i)-car.position
		count += 1
	if not count:
		return
	hit.point /= count
	var incoming := car.before_velocity.slide(Vector3.UP)
	fx.scrape_rail(incoming.slide(hit.normal).length())
	if not hit.wall(car.mass,incoming,car.before_spin.y) or hit.closing<0.5:
		return
	car.systems.impact(wall,hit.closing,car.basis.inverse()*-hit.normal)
	# Jolt already separated the shapes. Replace its planar impulse
	# once per hit, retaining vertical support on the city terrain.
	if car.systems.tick-last_wall<4:
		return
	last_wall = car.systems.tick
	car.linear_velocity = hit.velocity+Vector3.UP*car.linear_velocity.y
	car.angular_velocity.y = hit.spin
	fx.rail(Vector3.ZERO,hit.closing)
	if hit.closing>15:
		effects.collision(car.position+hit.point,incoming/(72*0.045))
