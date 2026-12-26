extends RefCounted
## The classic gauge is shared by the declining impulse and subsequent refill.
const RATE := 36.0
const DRAIN := 2.5
var charge := 100.0
var active := false
var starts := 0
var phase := 0.0
var thrust := 0.0
var impulse_step := -1

func pull(speed: float, gas: bool, strength: float, mass: float) -> float:
	var step := roundi((100-charge)/DRAIN)
	if impulse_step!=step:
		# The motor carries 80 percent of the previous force forward.
		# At idle the original overwrites it with a speed-dependent drag.
		var launch := maxf(0,20-speed)*10000
		var carry := thrust*0.8 if gas else -500*speed
		thrust = carry+launch+charge*strength
		impulse_step = step
	return minf(54,thrust/mass)

func advance(dt: float, request: bool, fill: float) -> void:
	if request and not active and charge>=100:
		active = true
		starts += 1
		phase = 0
		impulse_step = -1
		thrust = 0
	phase += dt*RATE
	while phase>=1-1e-8:
		phase -= 1
		if active:
			charge = maxf(0,charge-DRAIN)
			active = charge>0
		else:
			charge = minf(100,charge+fill)
			if charge>99.99998:
				charge = 100

func interrupt() -> void:
	if active:
		charge = 0
		active = false
		phase = 0
