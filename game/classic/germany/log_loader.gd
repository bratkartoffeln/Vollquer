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

const INDICATORS := [Vector3(-1.29,3.32,.93),Vector3(2.62,1.85,.93)]
const BACK_START := 8.7
const BACK_END := 10.8
const PULSE := .7
var alarm: AudioStreamPlayer
var last_pulse := -1

func move(rig: Node3D,clock: float,enabled: bool,night: bool,focus: Vector3) -> bool:
	var returning := enabled and clock>=LEG
	var t := clock-LEG if returning else (clock if enabled else 0.0)
	var machine := rig.get_node("Machine") as Node3D
	var travel := smoothstep(1.42,7.42,t)*(DEPOT+WAIT)
	var pos := Vector3(WAIT-travel,0,0)
	var yaw := 0.0
	var back := 0.0
	var forward := 0.0
	# Reverse out of the timber rack on a quarter circle, then pull
	# forward on opposite lock. Both arcs meet at zero speed.
	if t>=BACK_START:
		back = smoothstep(BACK_START,BACK_END,t)*PI*.5
		forward = smoothstep(BACK_END,12.9,t)*PI*.5
		yaw = back+forward
		pos.x += RADIUS*(sin(back)+1-cos(forward))
		pos.z = RADIUS*(cos(back)-1+sin(forward))
	if returning:
		pos = -pos
		yaw += PI
	machine.transform = Transform3D(Basis(Vector3.UP,yaw),pos)
	# The chassis turns about its centre. Front and rear counter-steer
	# around the same pivot, swapping inside tyres when changing gear.
	var reverse_lock := smoothstep(8.42,8.85,t)*(1-smoothstep(10.61,10.8,t))
	var forward_lock := smoothstep(10.8,11.0,t)*(1-smoothstep(12.72,12.99,t))
	for side: int in [-1,1]:
		var inner := RADIUS-side*1.08
		var outer := RADIUS+side*1.08
		var reverse_radius := Vector2(outer,1.65).length()
		var forward_radius := Vector2(inner,1.65).length()
		var leg := DEPOT+WAIT+(forward_radius-reverse_radius)*PI*.5
		var distance := travel-back*reverse_radius+forward*forward_radius
		if returning:
			distance += leg
		# The two complete legs end at the initial wheel orientation.
		var spin := distance*roundf(2*leg/(.89*TAU))*TAU/(2*leg)
		var lock := atan2(1.65,inner)*forward_lock-atan2(1.65,outer)*reverse_lock
		var rolling := Basis(Vector3.BACK,spin)
		machine.get_node("Front%d"%side).basis = Basis(Vector3.UP,lock)*rolling
		machine.get_node("Rear%d"%side).basis = Basis(Vector3.UP,-lock)*rolling
	var working := enabled and clock>=.35 and clock<LEG*2+.1
	machine.get_node("Lights").visible = working and night
	machine.get_node("Beacon").visible = working
	var reversing := enabled and t>=BACK_START and t<BACK_END
	machine.get_node("Reverse").visible = reversing
	# Keep flashing through the turn and the empty forward crossing.
	machine.get_node("Hazards").visible = enabled and clock>=BACK_START and clock<LEG+7.42 \
			and fposmod(clock-BACK_START,PULSE)<PULSE*.5
	_warn(machine,rig.transform*pos-focus,t-BACK_START if reversing else -1.0)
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

func _warn(machine: Node3D,relative: Vector3,seconds: float) -> void:
	var gain := 0.0
	if seconds>=0 and relative.is_finite():
		gain = preload("../../tracks/engine_voice.gd").distance_gain(relative)
	if gain<=0:
		if is_instance_valid(alarm) and alarm.playing:
			alarm.stop()
		last_pulse = -1
		return
	if not is_instance_valid(alarm):
		alarm = AudioStreamPlayer.new()
		if AudioServer.get_bus_index("SFX")>=0:
			alarm.bus = &"SFX"
		alarm.stream = _beep()
		machine.add_child(alarm)
	alarm.volume_linear = .19*gain
	var pulse := floori(seconds/PULSE)
	if pulse!=last_pulse:
		last_pulse = pulse
		var offset := seconds-pulse*PULSE
		if offset<alarm.stream.get_length():
			alarm.play(offset)

static func _beep() -> AudioStreamWAV:
	const RATE := 22050
	const LENGTH := .27
	var data := PackedByteArray()
	data.resize(roundi(RATE*LENGTH)*2)
	for i in data.size()/2:
		var t := float(i)/RATE
		var envelope := smoothstep(0,.009,t)*(1-smoothstep(LENGTH-.024,LENGTH,t))
		var phase := TAU*1020*t
		data.encode_s16(i*2,roundi(envelope*(27000*sin(phase)+4600*sin(phase*2))))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = data
	return sound
