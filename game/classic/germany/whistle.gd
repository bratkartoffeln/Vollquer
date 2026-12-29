extends RefCounted
## Short original sound effects. Generate one sample on demand, then reuse
## the buffer for each pass by the clock or the steam engine.
var player: AudioStreamPlayer
var sounds := {}

func play(parent: Node, clock: bool) -> void:
	if DisplayServer.get_name()=="headless" or not parent.is_inside_tree():
		return
	if not player:
		player = AudioStreamPlayer.new()
		if AudioServer.get_bus_index("SFX")>=0:
			player.bus = &"SFX"
		player.volume_db = -12
		parent.add_child(player)
	if not sounds.has(clock):
		sounds[clock] = _sample(clock)
	player.stream = sounds[clock]
	player.play()

static func _sample(clock: bool) -> AudioStreamWAV:
	const RATE := 22050
	var audio := AudioStreamWAV.new()
	var bytes := PackedByteArray()
	bytes.resize(RATE*3)
	var noise := RandomNumberGenerator.new()
	noise.seed = 1817
	for i in bytes.size()/2:
		var t := float(i)/RATE
		var wave: float
		if clock:
			var ratchet := fposmod(t,0.109)
			wave = exp(-84*ratchet)*noise.randf_range(-1,1)
			if t>=1:
				wave = sin(TAU*(731*t-58*t*t))*smoothstep(1,1.03,t)*0.82
		else:
			var air := noise.randf_range(-0.2,0.2)
			wave = (0.44*sin(TAU*371*t)+0.32*sin(TAU*476*t)+air)*smoothstep(0,0.1,t)
		var sample := clampf(wave*(1-smoothstep(1.17,1.5,t)),-1,1)
		bytes.encode_s16(i*2,roundi(sample*32766))
	audio.mix_rate = RATE
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.data = bytes
	return audio
