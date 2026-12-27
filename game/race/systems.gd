extends RefCounted
## Per-driver race state. All deadlines use physics ticks and survive a reset.
const Turbo = preload("../tracks/turbo.gd")
var classic_turbo: Turbo
const HZ := 120
const BURST := 108
const REFILL := 20.0
const SYSTEMS := ["Antrieb","Fahrwerk","Bremsen","Speicher"]
const LOSS := [0.20,0.12,0.15,0.40]
const FRONT := [0.60,0.25,0.15,0.0]
const SIDE := [0.0,0.65,0.20,0.15]
const REAR := [0.30,0.0,0.20,0.50]
const CRASH := 96
const FLAT := 144
var arcade := false
var refill_rate := REFILL
var flattened_until := 0
var wrecked := false
var wreck_reason := ""
var wreck_water := false
var exploded_at := -1000
var crash_position := Vector3.ZERO
var last_road := Vector3.INF
var explosions := 0
var squashes := 0
var lift := -1000
var reward := false
var jumps := 0
var landings := 0
var bumps := 0
var burst := 0
var pressed := false
var launches := 0
var kicked_at := -1000
var tick := 0
var damage := [0.0,0.0,0.0,0.0]
var energy := 50.0
var boosting := false
var charge_at := 0
var item := 0
var shield_until := 0
var grip_until := 0
var wind_until := 0
var glue_until := 0
var jam_until := 0
var immune_until := 0
var inverted := 0
var impacts := 0
var contacts := {}
var taken := {}
var message := ""
var message_until := 0
var last_action := -1
var boosts := 0
var services := 0
var collected := 0
var used := 0
var hits := 0

func squash(duration := FLAT) -> void:
	flattened_until = tick+duration
	squashes += 1
	note("Platt!   ·   Lenkung vertauscht")
	message_until = flattened_until

func steering_for(value: float) -> float:
	return -value if arcade and tick < flattened_until else value

func wreck(reason: String, water := false) -> void:
	wreck_water = water
	wrecked = true
	wreck_reason = reason

func explode(at: Vector3) -> void:
	wreck_water = false
	wrecked = false
	wreck_reason = ""
	exploded_at = tick
	crash_position = at
	explosions += 1
	flattened_until = 0
	message_until = 0
	interrupt_boost()
	reward = false
	lift = -1000

func note(text: String) -> void:
	message = text
	message_until = tick+2*HZ

func factor(zone: int) -> float:
	return 1.0-damage[zone]*LOSS[zone]/100.0

func lateral() -> float:
	return factor(1)*(0.85 if tick < glue_until else 1.0)

func strongest() -> int:
	return damage.find(damage.max())

func repair(points: float, multi: bool) -> float:
	var remaining := points
	for i in 4:
		var zone := strongest()
		var amount := minf(remaining,damage[zone])
		damage[zone] -= amount
		remaining -= amount
		if not multi or remaining <= 0 or amount == 0:
			break
	return points-remaining

func service() -> void:
	services += 1
	var amount := repair(25,true)
	if amount > 0:
		note("Service   ·   %.1f repariert" % amount)
	else:
		var before := energy
		energy = minf(100,energy+35)
		note("Service   ·   +%d Schub" % roundi(energy-before))

func interrupt_boost() -> void:
	burst = 0
	boosting = false
	if classic_turbo:
		classic_turbo.interrupt()
		energy = classic_turbo.charge

func power(held: bool, ground: bool, kmh: float, motor_phase := -1.0, launch := false) -> void:
	boosting = false
	if classic_turbo:
		if tick < jam_until:
			interrupt_boost()
		elif ground:
			classic_turbo.charge = energy
			classic_turbo.advance(1.0/HZ,held and not pressed,refill_rate*factor(3)/Turbo.RATE,motor_phase,launch)
			if launches!=classic_turbo.starts:
				launches = classic_turbo.starts
				kicked_at = tick
			energy = classic_turbo.charge
			boosting = classic_turbo.active
			if boosting:
				boosts += 1
		pressed = held
		return
	if arcade:
		# One press fires a pulse. A held key never spends the next charge.
		if held and not pressed and ground and tick >= jam_until and energy >= 100 and not burst:
			burst = BURST
			energy = 0
			launches += 1
			kicked_at = tick
		pressed = held
		if tick < jam_until:
			burst = 0
		if not ground:
			return
		if burst > 0:
			burst -= 1
			boosting = true
			boosts += 1
		else:
			energy = minf(100,energy+refill_rate*factor(3)/HZ)
			if energy > 99.9999:
				energy = 100
		return
	if held:
		charge_at = tick+1+HZ
		if ground and tick >= jam_until and energy >= 40.0/HZ-0.000001:
			energy = maxf(0,energy-40.0/HZ)
			if energy < 0.000001:
				energy = 0
			boosting = true
			boosts += 1
	elif ground and tick >= charge_at and kmh > 20:
		energy = minf(100,energy+2.0*factor(3)/HZ)

func block_attack() -> bool:
	if tick < immune_until:
		return true
	immune_until = tick+2*HZ
	if tick < shield_until:
		shield_until = 0
		note("Angriff abgewehrt")
		return true
	hits += 1
	return false

func impact(pair: int, speed: float, normal: Vector3) -> void:
	# Normals point into the car. Keep just the running maximum per contact phase.
	var entry: Dictionary = contacts.get(pair,{})
	if entry.is_empty() or tick-entry.last > 24:
		entry = {"peak":0.0,"scale":1.0}
		contacts[pair] = entry
	entry.last = tick
	var points := minf(45.0,0.2*pow(maxf(0,speed-3),2))
	if points <= entry.peak:
		return
	# Classic contacts count for sound and collision feedback. The
	# arcade damage model would permanently reduce grip after a slide.
	if classic_turbo:
		if entry.peak == 0:
			impacts += 1
		entry.peak = points
		return
	if entry.peak == 0:
		impacts += 1
		if tick < shield_until:
			shield_until = 0
			entry.scale = 0.5
		entry.applied = [0.0,0.0,0.0,0.0]
	entry.direction = "Front" if normal.z > 0 else "Heck"
	entry.parts = FRONT if normal.z > 0 else REAR
	if absf(normal.x) > absf(normal.z):
		entry.direction = "Links" if normal.x > 0 else "Rechts"
		entry.parts = SIDE
	entry.peak = points
	for i in 4:
		var base := maxf(0,damage[i]-entry.applied[i])
		damage[i] = minf(100,base+entry.parts[i]*points*entry.scale)
		entry.applied[i] = damage[i]-base
	var main: int = entry.parts.find(entry.parts.max())
	note("%s   ·   %s −%.1f %%" % [entry.direction,SYSTEMS[main],100*(1-factor(main))])
