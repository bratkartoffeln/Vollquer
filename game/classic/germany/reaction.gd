extends RefCounted
## Autobahnland. Keep the same timing and road-edge test for local
## players and rivals. The host already replicates their resulting poses.
enum { NONE, PUSH, FLAT, TURN, SLOW, EXPLODE }
const SLOW_FACTOR := .78
const TURN_TIME := .62
const PUSH_TIME := .52
var _slide := Vector3.ZERO
var action := NONE
var obstacle := 0
var elapsed := 0.0
var _start := Transform3D.IDENTITY
var _side := Vector3.RIGHT
var _width := 0.0
var _retreat := Vector3.ZERO
var _offset := Vector3.ZERO
var _done := false

func start(id: int, pose: Transform3D, side: Vector3, width: float) -> void:
	if active():
		return
	clear()
	obstacle = id
	match id:
		13,19,24:
			action = PUSH
		21:
			action = FLAT
		10,17:
			action = EXPLODE
		27:
			action = TURN
		1,2,3,4,7,8,9,11,12,16,26,29:
			action = SLOW
	_start = pose
	_side = side.slide(Vector3.UP).normalized()
	_width = width

# Lose speed linearly while the chassis rotates independently of the
# direction of travel. Stay on the flat factory straight even in reverse.
func skid(velocity: Vector3, forward: Vector3, local: Vector3) -> void:
	var coast := TURN_TIME*.5
	var distance := clampf(velocity.dot(forward)*coast,local.z-24,local.z+40)
	_slide = forward*distance
	# Allow some lateral drift, but bring even the longest bus inside
	# the rails before its broadside sweeps across the lane.
	var lane := clampf(local.x+velocity.dot(_side)*coast,-1.5,1.5)
	_offset = _side*(lane-local.x)

func clear() -> void:
	_slide = Vector3.ZERO
	action = NONE
	obstacle = 0
	elapsed = 0.0
	_retreat = Vector3.ZERO
	_offset = Vector3.ZERO
	_done = false

func active() -> bool:
	return action==PUSH or action==TURN

func finished() -> bool:
	return _done

static func _outside(level, point: Vector3) -> bool:
	var hit: Vector3 = level.surface_grid.contact(point,level.reflected,true)
	return hit.x<0 or hit.x>=30 or absf(hit.y-point.y)>2.0

# Prefer the near edge. The car must pass the rail and clear the road,
# including any second arm of a fork. A wall by itself is not a verge.
func _to_verge(level) -> Vector3:
	# The portcullis has stone towers immediately on either side. Knock
	# the car back towards the drawbridge before it crosses the rail.
	if obstacle==19:
		_retreat = _side.cross(Vector3.UP)*(-9.0 if level.reflected else 9.0)
	var origin := _start.origin+_retreat
	for step in range(1,ceili((_width+6)*4)):
		for sign_x: int in [-1,1]:
			var delta := _side*sign_x*step*.25
			if _outside(level,origin+delta):
				var clear := delta+_side*sign_x*1.6
				if _outside(level,origin+clear):
					return clear
	return _side*(_width+6)

func advance(dt: float, level) -> Transform3D:
	elapsed += dt
	var pose := _start
	if action==TURN:
		var t := minf(1,elapsed/TURN_TIME)
		var phase := smoothstep(0,1,t)
		pose.origin += _slide*t*(2-t)
		pose.origin += _offset*smoothstep(0,.5,phase)
		pose.basis = _start.basis.rotated(Vector3.UP,PI*phase*(-1 if level.reflected else 1))
		_done = elapsed>=TURN_TIME-1e-8
	elif action==PUSH:
		if _offset.is_zero_approx():
			_offset = _to_verge(level)
		var phase := elapsed/PUSH_TIME
		if obstacle==19:
			pose.origin += _retreat*smoothstep(0,.72,phase)
			phase = maxf(0,(phase-.28)/.72)
		pose.origin += _offset*phase
		# Carry over the barrier like the avalanche, but let the normal
		# off-track explosion and recovery run once the car is clear.
		pose.origin.y += sin(PI*minf(phase,1))*1.18
		_done = phase>=1 and _outside(level,pose.origin)
	return pose
