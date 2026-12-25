extends RefCounted
## Falling scrap press in the gravel yard. Only one side of the road is exposed.
const Track = preload("../drive/kranbogen.gd")
const Car = preload("../drive/kiesel.gd")
const CYCLE := 288
var pose: Transform3D
var struck := {}

func _init(track: Track) -> void:
	var road := track.shortcut
	var i: int = track.plan.samples_per_segment
	if track.reverse:
		i = road.size()-1-i
	var tangent := (road[i+1]-road[i-1]).slide(Vector3.UP)
	pose = Transform3D(Basis.looking_at(-tangent if track.reverse else tangent),road[i])
	pose = pose.translated_local(Vector3.LEFT*2.35)

func clearance(tick: int) -> float:
	var t := posmod(tick,CYCLE)
	if t < 144:
		return 4.5
	if t < 174:
		return 4.5-4.1*pow((t-144)/30.0,2)
	return 0.4+4.1*smoothstep(214,282,t)

func step(car: Car, slot: int) -> void:
	if car.position.distance_squared_to(pose.origin) > 40:
		return
	var s := car.systems
	var local := pose.inverse()*car.position
	var cycle := floori(float(s.tick)/CYCLE)
	if absf(local.x) > 2.45 or absf(local.z) > 3 or clearance(s.tick) > 1.4 or struck.get(slot,-1) == cycle:
		return
	struck[slot] = cycle
	if s.shield_until > s.tick:
		s.shield_until = 0
		s.note("Presse abgewehrt")
	else:
		s.squash()
