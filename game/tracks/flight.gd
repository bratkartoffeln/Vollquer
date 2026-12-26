extends RefCounted
## Original map units, with the ground sampled by the Godot wheel rays.
const STEP := 1.0/72.0
const UNIT := 0.021
const GRAVITY := 0.2
const TRAVEL := preload("handling.gd").TRAVEL
const NOSE_RATE := 0.01
var last_height := NAN
var prior_height := NAN
var rate := NAN
var age := 0.0
var yaw := 0.0
var spin := 0.0
var pitch := 0.0
var bank := 0.0

func reset() -> void:
	last_height = NAN
	prior_height = NAN
	rate = NAN
	age = 0

func sample(dt: float, height: float, supported: bool) -> void:
	# The previous complete set of wheel heights precedes the centre
	# leaving the road. Retain its rise through partial contact.
	if not supported:
		age += dt
		last_height = NAN
		prior_height = NAN
		return
	if is_finite(prior_height):
		# Interpolate one 72 Hz interval from two 120 Hz intervals.
		var old := lerpf(last_height,prior_height,clampf(STEP/dt-1,0,1))
		rate = (old-height)/UNIT
		age = dt
	else:
		rate = NAN
	prior_height = last_height
	last_height = height

func launch(speed: float, fallback: float, reach: float) -> float:
	var down := fallback
	if is_finite(rate) and age*speed*TRAVEL<=reach:
		down = rate
	reset()
	var kmh := speed*3.6
	if (kmh<50 and absf(down)>4) or down>kmh*0.05:
		return 0
	return down

func start(heading: float, rotation_rate: float, nose: float, roll: float) -> void:
	yaw = heading
	spin = rotation_rate
	pitch = nose
	bank = roll

func nose_at(steps: float) -> float:
	# Test the previous angle before adding the last increment.
	return pitch+NOSE_RATE*minf(steps,maxf(0,ceilf((PI/4-pitch)/NOSE_RATE)))

func travel(velocity: Vector3, start_time: float, end_time: float) -> Vector3:
	# Body velocity stays constant in the air. Resolve pitch and bank
	# along each map axis after the yaw step, as in the Windows version.
	var distance := Vector3.ZERO
	var t := start_time/STEP
	var end := end_time/STEP
	var roll := tan(bank)
	while t<end:
		var step := floorf(t)+1
		var heading := yaw+spin*step*STEP
		var x := -sin(heading)
		var z := -cos(heading)
		var nose := tan(nose_at(step))
		var grade_x := nose*x+roll*z
		var grade_z := nose*z+roll*x
		var duration := (minf(step,end)-t)*STEP*TRAVEL
		distance.x += velocity.x*duration/sqrt(1+grade_x*grade_x)
		distance.z += velocity.z*duration/sqrt(1+grade_z*grade_z)
		t = step
	return distance
