extends RefCounted
## Local -X points across the road. Use absolute race time so spectators,
## LAN clients and collision tests can sample either leg independently.
const LEG := 13.0
const PERIOD := LEG*2+2.0
const RADIUS := 3.0
const DEPOT := 17.0
const WAIT := DEPOT-2*RADIUS
const LOAD := Vector3(-4.1,1.31,0)
const LOWER := .7

static func move(rig: Node3D,clock: float,enabled: bool,night: bool) -> bool:
	var returning := enabled and clock>=LEG
	var t := clock-LEG if returning else (clock if enabled else 0.0)
	var machine := rig.get_node("Machine") as Node3D
	var travel := smoothstep(1.42,7.42,t)*(DEPOT+WAIT)
	var pos := Vector3(WAIT-travel,0,0)
	var yaw := 0.0
	# Reverse out of the timber rack on a quarter circle, then pull
	# forward on opposite lock. Both arcs meet at zero speed.
	if t>=8.7:
		var back := smoothstep(8.7,10.8,t)*PI*.5
		var forward := smoothstep(10.8,12.9,t)*PI*.5
		yaw = back+forward
		pos.x += RADIUS*(sin(back)+1-cos(forward))
		pos.z = RADIUS*(cos(back)-1+sin(forward))
		travel += RADIUS*(forward-back)
	if returning:
		pos = -pos
		yaw += PI
	machine.transform = Transform3D(Basis(Vector3.UP,yaw),pos)
	# Five revolutions per crossing keep the treads continuous at wrap.
	var spin := travel*TAU*5/(DEPOT+WAIT)
	machine.get_node("Front").rotation.z = spin
	machine.get_node("Rear").rotation.z = spin
	var working := enabled and clock>=.35 and clock<LEG*2+.1
	machine.get_node("Lights").visible = working and night
	machine.get_node("Beacon").visible = working
	var lower := smoothstep(6.7,7.8,t)*(1-smoothstep(8.5,9.42,t))
	var transfer := smoothstep(7.7,8.52,t)
	var open := 1-transfer if returning else transfer
	var fork := machine.get_node("Fork") as Node3D
	fork.position.y = -LOWER*lower
	fork.get_node("Claw").rotation.z = -open*1.14
	var loaded := returning if t>=8.1 else not returning
	fork.get_node("Timber").visible = loaded
	# The receiving cradle rolls the bundle out and the supply cradle
	# feeds the next one in while the empty loader crosses the road.
	var left := rig.get_node("Delivered") as Node3D
	var right := rig.get_node("Supply") as Node3D
	left.visible = enabled and clock>=8.1 and clock<18.0
	right.visible = enabled and clock>=13.0 and clock<LEG+8.1
	left.position.x = -DEPOT+LOAD.x-2.25*smoothstep(9.4,15.95,clock)
	right.position.x = DEPOT-LOAD.x+2.25*(1-smoothstep(16,19.5,clock))
	return loaded
