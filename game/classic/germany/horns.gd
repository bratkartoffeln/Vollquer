extends RefCounted
## Two shared horn samples and at most one audible voice per vehicle type.
## Match the engines' listener space, independent of chase-camera elevation.
const Voice = preload("../../tracks/engine_voice.gd")
const RATE := 22050
var samples: Array[AudioStreamWAV] = [null,null]
var players: Array[AudioStreamPlayer] = [null,null]

static func bake(fleet: Node3D) -> void:
	fleet.set_meta("car_horn",sample(false))
	fleet.set_meta("truck_horn",sample(true))

func setup(fleet: Node3D) -> void:
	samples[0] = fleet.get_meta("car_horn",null)
	samples[1] = fleet.get_meta("truck_horn",null)

func play(parent: Node3D, truck: bool, relative: Vector3) -> void:
	if not parent.is_inside_tree() or DisplayServer.get_name()=="headless" or not relative.is_finite():
		return
	var gain := Voice.distance_gain(relative)
	if gain<=0:
		return
	var i := int(truck)
	var player := players[i]
	if not is_instance_valid(player):
		player = AudioStreamPlayer.new()
		if AudioServer.get_bus_index("SFX")>=0:
			player.bus = &"SFX"
		if not samples[i]:
			samples[i] = sample(truck)
		player.stream = samples[i]
		parent.add_child(player)
		players[i] = player
	if not player.playing:
		player.volume_linear = gain*(.34 if truck else .28)
		player.play()

# Twin diaphragm buzz for cars. Air horns take longer to reach full pressure
# and have a deeper, raspier attack. Bake both during track conversion.
static func sample(truck: bool) -> AudioStreamWAV:
	var duration := .61 if truck else .32
	var attack := .062 if truck else .012
	var release := .11 if truck else .047
	var low := 173.0 if truck else 409.0
	var high := 226.0 if truck else 503.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 871
	var bytes := PackedByteArray()
	bytes.resize(roundi(duration*RATE)*2)
	for i in bytes.size()/2:
		var t := float(i)/RATE
		var envelope := smoothstep(0,attack,t)*(1-smoothstep(duration-release,duration,t))
		var phase := TAU*(t-.055*attack*(1-exp(-t/attack)))
		var a := phase*low
		var b := phase*high
		var signal_level := .31*sin(a)+.24*sin(b)+.14*sin(2*a)+.11*sin(3*b)+.09*sin(4*a)
		signal_level += rng.randf_range(-1,1)*(.054 if truck else .014)
		bytes.encode_s16(i*2,roundi(signal_level*envelope*32766))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = bytes
	return sound
