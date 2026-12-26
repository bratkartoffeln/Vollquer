extends RefCounted
## The classic gauge is shared by the declining impulse and subsequent refill.
signal charged
signal premature
const RATE := 36.0
const DRAIN := 2.5
const START_WINDOW := 0.25
var charge := 100.0
var active := false
var starts := 0
var click_wait := 0
var phase := 0.0
var fast_start := false

# 0x443102..0x44328c. The special start adds a velocity impulse as
# well as the force. Both use the charge AFTER this step's discharge.
func force(speed: float, strength: float) -> float:
	if not active or charge>=100:
		return 0
	return maxf(0,20-speed)*10000+charge*(20000 if fast_start else strength)

func kick() -> float:
	return charge*0.01 if fast_start and active and charge<100 else 0.0

# 0x44250f. A failed request below the threshold is silent.
func _click() -> void:
	if charge>20 and click_wait<=0:
		click_wait = 30
		premature.emit()

func countdown(held: bool) -> void:
	if held:
		_click()
	click_wait = maxi(0,click_wait-1)

func advance(dt: float, request: bool, fill: float, motor_phase := -1.0, launch := false) -> void:
	if request and not active and charge<100:
		_click()
	if request and not active and charge>=100:
		click_wait = 0
		active = true
		starts += 1
		fast_start = launch
		# 0x442180 runs before 0x44243e. A coupled engine first sees
		# activation at 100%, then 39 impulses from 97.5 down to 2.5.
		phase = motor_phase-1.0 if motor_phase>=0 else 0.0
	phase += dt*RATE
	while phase>=1-1e-8:
		phase -= 1
		click_wait = maxi(0,click_wait-1)
		if active:
			charge = maxf(0,charge-DRAIN)
			active = charge>0
			if not active:
				fast_start = false
		elif charge<100:
			charge += fill
			if charge>99.99998:
				charge = 100
				charged.emit()

func interrupt() -> void:
	if active:
		charge = 0
		active = false
		fast_start = false
		phase = 0
