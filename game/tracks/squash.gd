extends RefCounted
## Windows starts the flat counter at one and attempts release at 200.
const STEP := 1.0/72
const DURATION := 199*STEP
const TICKS := ceili(DURATION*120)
const HIT := 25*0.045
const CLEARANCE := 30*0.045
const SCALE := Vector3(1.6,0.2,1.2)
const POP := 6.0
const POP_TIME := 59*STEP

static func near(a: Vector3, b: Vector3, limit := CLEARANCE) -> bool:
	return absf(a.x-b.x)<limit and absf(a.z-b.z)<limit

static func reversed_ai(remaining: float, skill: int) -> bool:
	return remaining>0 and 1+(DURATION-remaining)/STEP<32.4-9*skill

static func lift(time: float) -> float:
	var steps := time/STEP
	return maxf(0,(POP-0.1*(steps+1))*steps*0.021)

# The shell stretches about the axle height. Wheels stay round. The
# original moves their hubs outwards by half the track half-width.
static func mount(base: Vector3, hub: float, shell: bool) -> Vector3:
	if shell:
		base.y = hub+(base.y-hub)*SCALE.y
	else:
		base.x *= 1.5
	return base

static func model(node: Node3D, flat: bool) -> void:
	var shell := node.get_child(0) as Node3D
	if (shell.scale.y<0.5)==flat:
		return
	shell.scale = SCALE if flat else Vector3.ONE
	for part: Node3D in node.get_children():
		var base: Vector3 = part.get_meta("base_mount")
		if flat and part==shell:
			base = part.get_meta("flat_base",base)
		var at := mount(base,node.get_meta("hub_height"),part==shell) if flat else base
		part.set_meta("mount",at)
		part.position = at
