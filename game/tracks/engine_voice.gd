extends RefCounted
## Two looping instruments per audible vehicle. Keep mixer headroom
## for six engines, tyres, weather, the countdown and impact sounds.
const LEVEL := 0.21
const Fleet = preload("fleet.gd")
var channels: Array[AudioStreamPlayer] = []
var curve: PackedByteArray
var settings := Vector4i.ZERO

func start(parent: Node, fleet: Fleet, slot: int) -> bool:
	if slot<0 or slot>=fleet.engine_curves.size() or fleet.engine_curves[slot].size()!=800 \
			or not fleet.sounds[slot*2] or not fleet.sounds[slot*2+1]:
		return false
	curve = fleet.engine_curves[slot]
	for i in 2:
		var player := AudioStreamPlayer.new()
		var sample := fleet.sounds[slot*2+i]
		if sample.loop_mode==AudioStreamWAV.LOOP_DISABLED:
			sample = sample.duplicate()
			sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
			sample.loop_end = roundi(sample.get_length()*sample.mix_rate)
		parent.add_child(player)
		channels.append(player)
		player.stream = sample
		player.volume_linear = 0
	return true

func clear() -> void:
	for player in channels:
		player.stop()
		player.queue_free()
	channels.clear()
	settings = Vector4i.ZERO

static func distance_gain(delta: Vector3) -> float:
	var offset := Vector2(delta.x,delta.z)*(0.8/0.045)
	return maxf(0,1.0-sqrt(int(offset.length_squared()))/1500.0)

static func mix(profile: PackedByteArray, revs: float, gain: float) -> Vector4i:
	# The original truncates before doubling. Its volume reads deliberately
	# use one position before the matching frequency indices.
	var i := clampi(2*int(revs),1,199)
	return Vector4i(20000+600*profile[i],int(650*profile[i+199]*gain),
			20000+600*profile[i+400],int(650*profile[i+599]*gain))

func update(revs: float, gain: float) -> void:
	if channels.is_empty():
		return
	# Stopping a distant pair also keeps it silent when the pause menu
	# resumes all voices. Frequency is always positive for an active pair.
	var silent := settings==Vector4i.ZERO
	if gain<=0:
		if not silent:
			for voice in channels:
				voice.stop()
				voice.volume_linear = 0
			settings = Vector4i.ZERO
		return
	var next := mix(curve,revs,gain)
	if next==settings:
		return
	settings = next
	for i in 2:
		var voice := channels[i]
		var sample := voice.stream as AudioStreamWAV
		voice.pitch_scale = float(settings[2*i])/sample.mix_rate
		voice.volume_linear = settings[2*i+1]*LEVEL/65536.0
		if silent:
			voice.play()
