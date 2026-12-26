extends RefCounted
## Planar contact frame, relative to the first vehicle in Godot coordinates.
const UNIT := 0.045/0.04596
const TRAVEL := preload("handling.gd").TRAVEL
const INERTIA := 8000.0
const RESTITUTION := 0.6
const SEPARATION := 0.25*UNIT

var point := Vector3.ZERO
var normal := Vector3.ZERO
var closing := 0.0
var velocity: Vector3
var spin: float

# All crossings contribute to the contact point. The longest chord
# determines the tangent, even across a bend in a segmented barrier.
func fit(hits: PackedVector2Array) -> bool:
	var center := Vector2.ZERO
	var longest := 1e-8
	for i in hits.size():
		center += hits[i]
		for j in i:
			var chord := hits[i]-hits[j]
			if chord.length_squared()>longest:
				longest = chord.length_squared()
				normal = Vector3(-chord.y,0,chord.x).normalized()
	if normal==Vector3.ZERO:
		return false
	center /= hits.size()
	point = Vector3(center.x,0,center.y)
	if normal.dot(point)<0:
		normal = -normal
	return true

# Fixed obstacle, Windows 0x40f5a0. Unlike a pair of vehicles, there
# is only one moving mass and the angular response has a hard limit.
func wall(mass: float, incoming: Vector3, yaw_rate: float) -> bool:
	var arm := point.cross(normal).y/UNIT
	closing = incoming.dot(normal)/TRAVEL+arm*yaw_rate
	if closing<=0:
		return false
	var turn := clampf(arm*mass/INERTIA,-0.1,0.1)
	var change := -(1+0.3*RESTITUTION)*closing/(1+turn*arm)
	velocity = incoming+normal*(change*TRAVEL)
	spin = yaw_rate+change*turn
	return true
