extends RefCounted
## A short aerodynamic pass-by and the rhythm of the bogies on rail joints.
var player: AudioStreamPlayer

func play(parent: Node, sound: AudioStreamWAV = null) -> void:
	if DisplayServer.get_name()=="headless" or not parent.is_inside_tree():
		return
	if not player:
		player = AudioStreamPlayer.new()
		if AudioServer.get_bus_index("SFX")>=0:
			player.bus = &"SFX"
		player.volume_db = -12
		parent.add_child(player)
		player.stream = sound if sound else sample()
	player.play()

# Generated once at conversion time, off the driving thread.
static func sample() -> AudioStreamWAV:
	const RATE := 22050
	var audio := AudioStreamWAV.new()
	var bytes := PackedByteArray()
	bytes.resize(RATE*6)
	var noise := RandomNumberGenerator.new()
	noise.seed = 1817
	var rumble := 0.0
	var hiss := 0.0
	for i in bytes.size()/2:
		var t := float(i)/RATE
		var air := noise.randf_range(-1,1)
		rumble = lerpf(rumble,air,.042)
		hiss = lerpf(hiss,air,.37)
		var wheels := fposmod(t,.55)
		var clack := exp(-48*wheels)+exp(-48*absf(wheels-.18))
		var envelope := smoothstep(0,.41,t)*(1-smoothstep(1.71,3,t))
		var amplitude := clampf((rumble*1.8+hiss*(.23+clack*.46))*envelope,-1,1)
		bytes.encode_s16(i*2,roundi(amplitude*32766))
	audio.mix_rate = RATE
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.data = bytes
	return audio
