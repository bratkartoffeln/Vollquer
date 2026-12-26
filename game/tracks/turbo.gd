extends RefCounted
## The classic gauge is shared by the declining impulse and subsequent refill.
signal charged
signal premature
const RATE := 36.0
const DRAIN := 2.5
var charge := 100.0
var active := false
var starts := 0
var click_wait := 0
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
	# 0x44250f. A failed request below the threshold is silent.
	if request and not active and charge>20 and charge<100 and click_wait<=0:
		click_wait = 30
		premature.emit()
	if request and not active and charge>=100:
		click_wait = 0
		active = true
		starts += 1
		phase = 0
		impulse_step = -1
		thrust = 0
	phase += dt*RATE
	while phase>=1-1e-8:
		phase -= 1
		click_wait = maxi(0,click_wait-1)
		if active:
			charge = maxf(0,charge-DRAIN)
			active = charge>0
		elif charge<100:
			charge += fill
			if charge>99.99998:
				charge = 100
				charged.emit()

func interrupt() -> void:
	if active:
		charge = 0
		active = false
		phase = 0
