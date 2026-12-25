extends RefCounted
## Kranbogen spring lane and rolling cable drum. Simulation uses race ticks only.
const Car = preload("../drive/kiesel.gd")
const Track = preload("../drive/kranbogen.gd")
const TAKEOFF := 13.0
const WIDTH := 5.0
const MIN_SPEED := 15.0
const RADIUS := 0.88
var frame: Transform3D
var lane: float
var width: float
var offset: int
var last_lap := {}
var last_bump := {}

func _init(track: Track, site: int) -> void:
	var road := track.shortcut if site == 1 else track.main
	var x: float = [64.0,-19.0,-65.0][site]
	var nearest := 0
	for i in road.size()-1:
		if absf(road[i].x-x) < absf(road[nearest].x-x) and (site == 1 or road[i].z > -10):
			nearest = i
	var tangent := (road[nearest+1]-road[nearest-1]).slide(Vector3.UP)
	frame = Transform3D(Basis.looking_at(-tangent if track.reverse else tangent),road[nearest])
	width = (track.plan.shortcut_width_m if site == 1 else track.plan.width_m)*0.5
	lane = [-1.75,1.35,-1.75][site]
	offset = site*143+94

func side_at(tick: int) -> float:
	# Two seconds to cross. Reverse beyond the barriers, not in the racing line.
	return (width+1.6)*(1-absf(posmod(tick+offset,480)-240)/120.0)

func step(car: Car, before: Vector3, slot: int, lap: int) -> void:
	if car.position.distance_squared_to(frame.origin) > 400:
		return
	var at := frame.inverse()*car.position
	var prev := frame.inverse()*before
	var speed := -frame.basis.z.dot(car.linear_velocity)
	var s := car.systems
	if prev.z > TAKEOFF and at.z <= TAKEOFF and speed >= MIN_SPEED and car.contacts >= 2:
		if absf(at.x-lane) <= WIDTH/2 and last_lap.get(slot,-1) != lap:
			last_lap[slot] = lap
			s.jumps += 1
			s.lift = s.tick
			s.reward = true
			# The spring bed guides takeoff along its painted arrows.
			var lateral := frame.basis.x*frame.basis.x.dot(car.linear_velocity)
			var jump := Vector3.UP*(5.8-car.linear_velocity.y)-frame.basis.z*4.5-lateral*0.85
			car.apply_central_impulse(car.mass*jump)
			s.note("Abflug!")
	if s.reward or absf(at.z) > 2.45 or at.y-car.height > 1.15 or s.tick-last_bump.get(slot,-500) < 180:
		return
	var x := side_at(s.tick)
	if absf(at.x-x) > 1.55:
		return
	last_bump[slot] = s.tick
	if s.shield_until > s.tick:
		s.shield_until = 0
		s.note("Trommel abgewehrt")
		return
	s.bumps += 1
	s.reward = false
	s.lift = s.tick
	var push := signf(side_at(s.tick+1)-x)
	var kick := frame.basis.x*push*2.7 + frame.basis.z*maxf(0,speed)*0.19
	car.apply_central_impulse(car.mass*(kick+Vector3.UP*(3.25-car.linear_velocity.y)))
	s.squash()

static func flight(car: Car) -> void:
	var s := car.systems
	var elapsed := s.tick-s.lift
	if s.lift < 0:
		return
	if elapsed > 210:
		s.lift = -1000
		s.reward = false
		return
	if elapsed > 24 and car.contacts >= 2:
		if s.reward:
			s.landings += 1
			s.energy = 100
			s.note("Landung!   ·   Turbo voll")
		s.reward = false
		s.lift = -1000
		return
	# Keep the landing level without changing horizontal travel or steering on the road.
	if car.contacts == 0:
		car.angular_velocity *= 0.94
		if car.linear_velocity.y < -3.0:
			car.apply_central_force(Vector3.UP*car.mass*14.0)
