extends MeshInstance3D
## Cosmetic only. World-space trails and engine, tyre and air noise for the local seat.
const Car = preload("../drive/kiesel.gd")
const RATE := 22050
const Voice = preload("../tracks/engine_voice.gd")
const Level = preload("../tracks/level.gd")
const Field = preload("../tracks/field.gd")
var motors: Array[Voice] = []
var ribbon := ImmediateMesh.new()
var paint := StandardMaterial3D.new()
var stamps: Array[int] = []
var poses: Array[Transform3D] = []
var engine := AudioStreamPlayer.new()
var idle := AudioStreamPlayer.new()
static var loops: Array[AudioStreamWAV] = [null,null,null]
var tyres := AudioStreamPlayer.new()
const TyreBank = preload("../tracks/tyre_bank.gd")
var bank: TyreBank
var rolling: Array[AudioStreamPlayer] = []
var squeal := AudioStreamPlayer.new()
const AudioBank = preload("../tracks/course_audio.gd")
const ROAD_NAMES := {2:"mud",3:"sand",4:"snow",5:"grass",6:"water",9:"ice"}
const ROAD_LEVELS := {2:0.39,3:0.25,4:0.32,5:0.25,6:0.38,9:0.13}
var textures: Dictionary[int,AudioStreamWAV] = {}
var terrain := AudioStreamPlayer.new()
var skids: Array[AudioStreamPlayer] = []
var onset_left := PackedFloat64Array()
var focus := 0
var focus_speed := 0.0
var focus_boost := false
var focus_gear := -1
var local_gain := 1.0
var scrape := AudioStreamPlayer.new()
var scrape_time := 0.0
var wind := AudioStreamPlayer.new()
var muted := false:
	set(value):
		if value and not muted:
			terrain.stop()
			scrape.stop()
			for skid in skids:
				skid.stop()
			for channel in rolling:
				channel.volume_linear = 0
				channel.stop()
			for player in impacts:
				player.stop()
			_stop_all_nitro()
			boost_sample.stop()
			gauge.stop()
			ghost_voice.stop()
		muted = value
const HIT_NAMES := ["bump","metal","squash","spring","gear","ready","click","landing","restart","tiny","ghost","prop"]
var ghost_voice := AudioStreamPlayer.new()
var boost_sample := AudioStreamPlayer.new()
var gauge := AudioStreamPlayer.new()
var nitro: Array[AudioStreamWAV] = []
var specials: Array[AudioStreamPlayer] = []
const ENFORCER := 3
const SIREN_GAIN := 0.875
var siren_clip: AudioStreamPlaylist
var sirens: Dictionary[int,AudioStreamPlayer] = {}
var active_nitro := {}
var vehicle := -1
var crash_sample: AudioStreamWAV
var splash_sample: AudioStreamWAV
var hits: Dictionary[String,AudioStreamWAV] = {}
var impacts: Array[AudioStreamPlayer] = []
var signal_player := AudioStreamPlayer.new()
const SIGNAL_NAMES := ["00_redye","01_green","05_swosh"]
var signals: Array[AudioStreamWAV] = [null,null,null]
var launches := 0
var bang := AudioStreamPlayer.new()
var explosions := 0
var squashes := 0

func _ready() -> void:
	mesh = ribbon
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(engine)
	add_child(idle)
	add_child(squeal)
	skids.append(squeal)
	onset_left.append(0)
	add_child(terrain)
	add_child(scrape)
	scrape.stream = AudioBank.Mixer.extra("scrape")
	for name in ["funnel","rumble"]:
		var clip := AudioBank.Mixer.extra(name)
		if clip:
			hits[name] = clip
	add_child(tyres)
	add_child(wind)
	_loop(wind,2)
	add_child(bang)
	add_child(boost_sample)
	add_child(gauge)
	add_child(ghost_voice)
	for i in 11:
		var file := "nitro_%02d.wav" % i
		var path := "res://assets/"+file
		var sample: AudioStreamWAV
		if ResourceLoader.exists(path):
			sample = load(path)
		else:
			path = Voice.Fleet.Level.path(0).get_base_dir().path_join(file)
			if FileAccess.file_exists(path) and FileAccess.get_size(path)<524288:
				sample = AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(path))
		nitro.append(sample)
	add_child(signal_player)
	signal_player.volume_db = -6
	if ResourceLoader.exists("res://classic/rules.tres"):
		for name in HIT_NAMES:
			var file: String = "res://assets/"+name+".wav"
			if ResourceLoader.exists(file):
				hits[name] = load(file)
		for i in SIGNAL_NAMES.size():
			var path: String = "res://assets/"+SIGNAL_NAMES[i]+".wav"
			if ResourceLoader.exists(path):
				signals[i] = load(path)

func bind_turbo(car: Car) -> void:
	car.systems.classic_turbo.charged.connect(turbo_signal.bind(true))
	car.systems.classic_turbo.premature.connect(turbo_signal.bind(false))

func load_driving_sounds() -> void:
	if Level.native():
		boost_sample.stream = load("res://assets/boost.wav")
		boost_sample.volume_db = -6
		crash_sample = load("res://assets/crash.wav")
		if ResourceLoader.exists("res://assets/splash.wav"):
			splash_sample = load("res://assets/splash.wav")
	else:
		import_sounds(Level.path(0).get_base_dir())
	road_sounds(Level.path(0).get_base_dir())

func road_sounds(folder: String) -> void:
	if ResourceLoader.exists("res://assets/tyres.res"):
		bank = load("res://assets/tyres.res")
	else:
		var local := TyreBank.new()
		if not local.read_file(folder.path_join("tyres.vqa")):
			return
		bank = local
	if not bank or bank.samples.size()!=7 or bank.samples.has(null) or bank.rolling_hz.size()!=10 \
			or bank.skid_hz.size()!=10 or bank.skid_volume.size()!=10:
		bank = null
		return
	for code in ROAD_NAMES:
		var clip := AudioBank.Mixer.extra("roll_"+ROAD_NAMES[code])
		if clip:
			clip = clip.duplicate()
			clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
			clip.loop_end = roundi(clip.get_length()*clip.mix_rate)
			textures[code] = clip
	for i in 2:
		var voice := AudioStreamPlayer.new()
		voice.stream = bank.samples[i]
		voice.volume_linear = 0
		add_child(voice)
		rolling.append(voice)

func road_contact(surface: int, kmh: float, slipping: bool, dt := 1.0/36) -> void:
	if not bank:
		return
	if focus==0:
		_roll(surface,kmh)
	_skid(0,surface,kmh,slipping,dt,local_gain)

func _roll(surface: int, kmh: float) -> void:
	var code := 0 if surface==7 else surface
	if muted or kmh<=0 or code<0 or code>=10:
		code = -1
	var base := bank.rolling_hz[code] if code>=0 else 0
	var hz := int(base+kmh*100) if code>=0 else 1000
	for i in 2:
		if code!=i:
			if rolling[i].playing:
				rolling[i].stop()
				rolling[i].volume_linear = 0
			continue
		rolling[i].pitch_scale = maxf(1,hz)/RATE
		rolling[i].volume_linear = minf(1,int(base*kmh*0.01)/65536.0)
		if not rolling[i].playing:
			rolling[i].play()
	if not textures.has(code) or (code==6 and kmh<=5):
		terrain.stop()
		return
	if terrain.stream!=textures[code]:
		terrain.stream = textures[code]
	terrain.pitch_scale = clampf(0.58+kmh*0.0042,0.6,1.48)
	terrain.volume_linear = ROAD_LEVELS[code]*minf(1,kmh/100)
	if not terrain.playing:
		terrain.play()

func _skid(i: int, surface: int, kmh: float, slipping: bool, dt: float, gain: float) -> void:
	var player := skids[i]
	var code := 0 if surface==7 else surface
	if muted or not slipping or kmh<=0 or gain<=0 or code not in [0,1,2,3,4,5,9]:
		player.stop()
		return
	# Sand and snow have identical PCM. Use the granular bed for sliding
	# on sand, and the original high-friction sample on packed snow.
	var clip := bank.samples[2+mini(code,4)]
	var base := bank.skid_hz[code]
	var volume := bank.skid_volume[code]/65536.0
	if code==2:
		base = 11500
		volume = 0.27
	elif code in [3,5,9]:
		if not textures.has(code):
			player.stop()
			return
		clip = textures[code]
		base = 24000
		volume = 0.24 if code!=9 else 0.13
	var onset := not player.playing or player.stream!=clip
	onset_left[i] = 1.0/36 if onset else onset_left[i]-dt
	player.volume_linear = gain*volume
	if not onset and onset_left[i]>0:
		return
	var frequency := base+kmh*(100 if onset else 25)
	player.pitch_scale = maxf(1,int(frequency))/RATE
	if onset:
		player.stream = clip
		player.play()

func _stop_nitro(driver: int) -> void:
	if driver<specials.size():
		specials[driver].stop()
	if sirens.has(driver):
		sirens[driver].stop()

func _stop_all_nitro() -> void:
	for channel in specials:
		channel.stop()
	for channel in sirens.values():
		channel.stop()

func _nitro_gain(driver: int, gain: float) -> void:
	# Keep the pair within the same peak budget as the other vehicles.
	var level := gain*0.65
	if sirens.has(driver) and sirens[driver].playing:
		level /= 1.0+SIREN_GAIN
		sirens[driver].volume_linear = level*SIREN_GAIN
	if driver<specials.size() and specials[driver].playing:
		specials[driver].volume_linear = level

func _siren(driver: int, elapsed: float) -> void:
	# Windows 0x4434cf. 03_siren and 07_cop have identical audio. The
	# extra voice uses the PAT rate and repeats once, even past boost end.
	if not siren_clip:
		# Godot 4.8 playlists ignore the player's pitch_scale.
		var sample := nitro[ENFORCER].duplicate() as AudioStreamWAV
		sample.mix_rate = 22100
		siren_clip = AudioStreamPlaylist.new()
		siren_clip.shuffle = false
		siren_clip.loop = false
		siren_clip.fade_time = 0
		siren_clip.stream_count = 2
		for i in 2:
			siren_clip.set_list_stream(i,sample)
	if elapsed>=siren_clip.get_length():
		return
	if not sirens.has(driver):
		var channel := AudioStreamPlayer.new()
		channel.stream = siren_clip
		add_child(channel)
		sirens[driver] = channel
	if not sirens[driver].playing:
		sirens[driver].play(elapsed)

func play_nitro(driver: int, slot: int, gain: float, elapsed := 0.0) -> void:
	if muted or gain<=0 or slot<0 or slot>=nitro.size() or not nitro[slot]:
		return
	if slot==ENFORCER:
		_siren(driver,elapsed)
	elif sirens.has(driver):
		sirens[driver].stop()
	if elapsed<nitro[slot].get_length():
		while specials.size()<=driver:
			var next := AudioStreamPlayer.new()
			add_child(next)
			specials.append(next)
		var channel := specials[driver]
		channel.stream = nitro[slot]
		channel.play(elapsed)
	_nitro_gain(driver,gain)

func motor(fleet: Voice.Fleet, slot: int) -> void:
	vehicle = slot
	focus = 0
	local_gain = 1
	terrain.stop()
	scrape.stop()
	squeal.stop()
	while skids.size()>1:
		var old := skids.pop_back() as AudioStreamPlayer
		old.stop()
		old.queue_free()
	onset_left.resize(1)
	active_nitro.clear()
	_stop_all_nitro()
	boost_sample.stop()
	gauge.stop()
	launches = 0
	for old in motors:
		old.clear()
	motors.clear()
	idle.stop()
	var first := Voice.new()
	if first.start(self,fleet,slot):
		engine.stop()
		motors.append(first)
		return
	# Earlier projects only have a pair of WAVs without ENGINE.INF.
	var sounds := fleet.sounds
	if slot < 0 or sounds.is_empty() or not sounds[slot*2] or not sounds[slot*2+1]:
		_loop(engine,0)
		return
	for i in 2:
		var sample := sounds[slot*2+i].duplicate() as AudioStreamWAV
		sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sample.loop_end = roundi(sample.get_length()*sample.mix_rate)
		var player := idle if i==0 else engine
		player.stream = sample
		player.volume_db = -80
		player.play()

func rivals(fleet: Voice.Fleet, field: Field) -> void:
	if motors.size()!=1:
		return
	for i in range(1,field.models.size()):
		var pair := Voice.new()
		pair.start(self,fleet,field.models[i])
		motors.append(pair)
		var skid := AudioStreamPlayer.new()
		add_child(skid)
		skids.append(skid)
		onset_left.append(0)

func mix_motors(car: Car, field: Field, returning: bool, dt := 1.0/36, target := 0) -> void:
	if motors.is_empty():
		return
	var previous := focus
	focus = target if field and target>0 and target<motors.size() and target in field.order else 0
	focus_speed = 0.0
	focus_boost = false
	if previous!=focus:
		focus_gear = -1
		scrape.stop()
		boost_sample.stop()
	var listener := field.cars[focus].position if focus else car.position
	local_gain = Voice.distance_gain(car.position-listener)
	var audible := not muted and car.visible and not returning
	if audible:
		_nitro_gain(0,local_gain)
	else:
		_stop_nitro(0)
	motors[0].update(car.handling.engine_load if car.handling else 0.0,local_gain if audible else 0.0)
	for i in range(1,motors.size()):
		if muted or not field or i<field.first_cpu or i not in field.order or not field.cars[i].visible or field.effects[i].returning:
			motors[i].update(0,0)
			skids[i].stop()
			_stop_nitro(i)
			active_nitro.erase(i)
			if bank and i==focus:
				_roll(-1,0)
			continue
		var effect := field.effects[i]
		var driver := effect.driver
		var node := field.cars[i]
		var gain := Voice.distance_gain(node.position-listener)
		if not focus and field.first_cpu==2 and is_instance_valid(field.duel_car):
			gain = maxf(gain,Voice.distance_gain(node.position-field.duel_car.position))
		var pulse := effect.turbo
		_nitro_gain(i,gain)
		if i==focus:
			focus_speed = field.bodies[i].velocity.length()
			focus_boost = pulse
			if driver:
				var gear := 0 if driver.reverse_gear else driver.motor.gear
				if focus_gear>=0 and focus_gear!=gear:
					gear_change()
				focus_gear = gear
		if pulse and i==focus and previous!=focus and driver:
			# Join a boost already in progress, even when its start was out of earshot.
			var elapsed := (100.0-driver.turbo.charge)/(driver.turbo.DRAIN*driver.turbo.RATE)
			if i>=specials.size() or not specials[i].playing:
				play_nitro(i,field.models[i],gain,elapsed)
		elif pulse and not active_nitro.get(i,false):
			if i==focus:
				_boost_sound(false)
			play_nitro(i,field.models[i],gain)
		active_nitro[i] = pulse
		motors[i].update(driver.motor.engine_load if driver else 0.0,gain)
		if not bank:
			continue
		if gain<=0:
			# Keep the boost state above so a spectator can join mid-pulse.
			# The tyre probes and slip calculation only feed the audio mix.
			if skids[i].playing:
				skids[i].stop()
			continue
		var body := field.bodies[i]
		var local := node.basis.inverse()*body.velocity
		var speed := local.slide(Vector3.UP).length()*3.6/field.motion_scale
		var code := effect.flight.codes[0]
		var ground := effect.airtime<=0 and effect.flight.jump<0 and effect.flat<=0 and not effect.snow
		var surface := code%10 if ground and code>=0 and code<30 and not effect.flight.tyres_clear() else -1
		if i==focus:
			_roll(surface,speed)
		var mount: Vector3 = node.get_child(3).get_meta("base_mount")
		var slip := Field.Trails.sliding(local,body.spin,mount.z,false,code,effect.braking or effect.slip_time>0)
		# Reserve headroom for five opponents launching together.
		_skid(i,surface,speed,slip,dt,gain*(1.0 if i==focus else 0.26))

func import_sounds(folder: String) -> void:
	for name in ["boost","crash","splash"]+HIT_NAMES+SIGNAL_NAMES:
		var path := folder.path_join(name+".wav")
		if FileAccess.file_exists(path) and FileAccess.get_size(path) < 524288:
			# The retail WAVs have trailing metadata chunks. Decode the
			# mono 8-bit PCM payload without passing the tail to the mixer.
			var raw := FileAccess.get_file_as_bytes(path)
			if raw.size() < 44 or raw.decode_u32(24) != RATE or raw.decode_u16(34) != 8 \
					or raw.decode_u32(40) > raw.size()-44 or raw.slice(36,40).get_string_from_ascii() != "data":
				continue
			var sound := AudioStreamWAV.new()
			sound.format = AudioStreamWAV.FORMAT_8_BITS
			sound.mix_rate = RATE
			var samples := raw.slice(44,44+raw.decode_u32(40))
			for i in samples.size():
				samples[i] ^= 128
			sound.data = samples
			if name == "boost":
				boost_sample.stream = sound
				boost_sample.volume_db = -6
			elif name == "splash":
				splash_sample = sound
			elif name in HIT_NAMES:
				hits[name] = sound
			elif name=="crash":
				crash_sample = sound
			else:
				signals[SIGNAL_NAMES.find(name)] = sound

func bump(delta: Vector3, closing: float, hard: bool) -> void:
	if muted:
		return
	var gain := Voice.distance_gain(delta)
	if gain<=0:
		return
	_hit("bump",int(minf(65536,closing*800)*gain))
	if hard:
		_hit("metal",int(minf(65536,closing*30)*gain))

func scrape_rail(speed: float) -> void:
	if muted or not scrape.stream or speed<5:
		return
	scrape_time = 0.16
	scrape.volume_linear = minf(0.24,speed*0.009)
	scrape.pitch_scale = clampf(0.7+speed*0.012,0.75,1.35)
	if not scrape.playing:
		scrape.play()

func hazard_sound(delta: Vector3, kind: int) -> void:
	if not muted and kind in [302,304,357]:
		_hit("funnel" if kind==302 else "rumble",int(30000*Voice.distance_gain(delta)))

func rail(delta: Vector3, closing: float) -> void:
	if not muted and closing>5:
		_hit("bump",int(minf(65536,(closing-5)*2500)*Voice.distance_gain(delta)))

func prop_sound(delta: Vector3, closing: float) -> void:
	if not muted and closing>10:
		_hit("prop",int(minf(65536,(closing-10)*3000)*Voice.distance_gain(delta)))

func press_sound(delta: Vector3, released: bool) -> void:
	if not muted:
		_hit("spring" if released else "squash",int(65536*Voice.distance_gain(delta)))

# The local driver owns one gauge channel (Windows +0x544).
func turbo_signal(full: bool) -> void:
	var sound := "ready" if full else "click"
	if muted or not hits.has(sound):
		return
	gauge.stream = hits[sound]
	gauge.pitch_scale = 22000.0/gauge.stream.mix_rate
	gauge.volume_linear = 1.0 if full else 0x5000/65536.0
	gauge.play()

func landing(delta: Vector3, rebound: float) -> void:
	if not muted:
		var volume := minf(65536,4096+absf(rebound)*8192)
		_hit("landing",int(volume*Voice.distance_gain(delta)))

func restart_sound(delta: Vector3) -> void:
	if not muted:
		_hit("restart",int(0xe000*Voice.distance_gain(delta)))

func ghost_sound(delta: Vector3, visible: bool) -> void:
	var gain := maxf(0,1.0-delta.slide(Vector3.UP).length()/67.5)
	if not visible or muted or gain<=0 or not hits.has("ghost"):
		ghost_voice.stop()
		return
	if not ghost_voice.stream:
		var audio := hits["ghost"].duplicate() as AudioStreamWAV
		audio.loop_mode = AudioStreamWAV.LOOP_FORWARD
		audio.loop_end = roundi(audio.get_length()*audio.mix_rate)
		ghost_voice.stream = audio
		ghost_voice.pitch_scale = 22000.0/RATE
	ghost_voice.volume_linear = gain*35000/65536.0
	if not ghost_voice.playing:
		ghost_voice.play()

func tiny_sound(delta: Vector3) -> void:
	if not muted:
		_hit("tiny",int(0x4000*Voice.distance_gain(delta)))

func gear_change() -> void:
	if not muted:
		_hit("gear",0xd000)

func _hit(sample: String, volume: int) -> void:
	if volume<=0 or not hits.has(sample):
		return
	var voice: AudioStreamPlayer
	for player in impacts:
		if not player.playing:
			voice = player
			break
	if not voice:
		if impacts.size()>=12:
			return
		voice = AudioStreamPlayer.new()
		impacts.append(voice)
		add_child(voice)
	voice.stream = hits[sample]
	voice.pitch_scale = 1.0 if sample in ["funnel","rumble"] else 22000.0/RATE
	voice.volume_linear = minf(1,volume/65536.0)
	voice.play()

func signal_light(green: bool) -> void:
	play_signal(int(green))

func play_signal(index: int) -> void:
	var sound := signals[index]
	if sound:
		signal_player.stream = sound
		signal_player.play()

func _loop(voice: AudioStreamPlayer, kind: int) -> void:
	# Samples use a fixed seed. Share the PCM across restarts and screens
	# while keeping playback and gain independent for each listener.
	if not loops[kind]:
		loops[kind] = _sample(kind)
	voice.stream = loops[kind]
	voice.volume_db = -80
	voice.play()

static func _sample(kind: int) -> AudioStreamWAV:
	var stream := AudioStreamWAV.new()
	var bytes := PackedByteArray()
	var random := RandomNumberGenerator.new()
	random.seed = 73
	var low := 0.0
	var band := 0.0
	bytes.resize(2*RATE)
	for i in RATE:
		var noise := random.randf_range(-1,1)
		low += 0.08*(noise-low)
		band += 0.48*(noise-band)
		var edge := smoothstep(0,200,mini(i,RATE-1-i))
		var sample := low*2*edge
		if kind == 0:
			# Four uneven firing pulses over two revolutions at 3000 RPM.
			var phase := TAU*25*i/RATE
			sample = (0.50*sin(4*phase)+0.23*sin(8*phase)+0.14*sin(12*phase))*(0.78+0.22*sin(phase))
			sample += 0.12*sin(2*phase)+0.10*band*edge
		elif kind == 1:
			sample = (band-low)*edge*(0.6+0.4*sin(TAU*970*i/RATE))
		bytes.encode_s16(i*2,int(30000*clampf(sample,-1,1)))
	stream.data = bytes
	stream.mix_rate = RATE
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = RATE
	return stream

func _impact(flat: bool) -> void:
	var sound := AudioStreamWAV.new()
	sound.mix_rate = RATE
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	var bytes := PackedByteArray()
	bytes.resize(RATE)
	var noise := RandomNumberGenerator.new()
	noise.seed = 109
	var low := 0.0
	for i in RATE/2:
		var t := float(i)/RATE
		low += 0.12*(noise.randf_range(-1,1)-low)
		var pulse := sin(TAU*(390*t-500*t*t)) if flat else (low*2+0.4*sin(TAU*(103*t-82*t*t)))
		bytes.encode_s16(2*i,int(24000*clampf(pulse,-1,1)*exp(-t*(16 if flat else 10))))
	sound.data = bytes
	bang.stream = sound
	bang.volume_db = -8
	bang.play()

# 0x423770 plays the knockout at the listener, even for distant drivers.
func knockout_sound() -> void:
	if not crash_sample:
		return
	bang.stream = crash_sample
	bang.pitch_scale = 22000.0/RATE
	bang.volume_linear = 0.75
	bang.play()

func rival_impact(at: Vector3, water: bool) -> void:
	var sample := splash_sample if water else crash_sample
	if muted or not sample:
		return
	var camera := get_viewport().get_camera_3d()
	if not camera or camera.global_position.distance_squared_to(at)>80*80:
		return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = sample
	voice.unit_size = 18
	voice.max_distance = 80
	voice.volume_db = -7
	add_child(voice)
	voice.global_position = at
	voice.finished.connect(voice.queue_free)
	voice.play()

func _boost_sound(launch: bool) -> void:
	if not boost_sample.stream:
		return
	# 0x4426d4 requests boost #15 at full volume. The supplied
	# bank ends at #14, so keep the base whoosh at that level.
	boost_sample.volume_linear = 1.0 if launch else 0xa000/65536.0
	boost_sample.pitch_scale = 22000.0/RATE
	boost_sample.play()

func update(car: Car, dt: float, water := false, on_road := true) -> void:
	if scrape.playing:
		scrape_time -= dt
		if scrape_time<=0 or not on_road:
			scrape.stop()
		elif scrape_time<0.08:
			scrape.volume_linear *= exp(-32*dt)
	var s := car.systems
	if s.explosions != explosions or s.squashes != squashes:
		if not muted:
			bang.pitch_scale = 1.0
			if water and s.explosions > explosions:
				if splash_sample:
					bang.stream = splash_sample
					bang.volume_db = -5
					bang.play()
			elif crash_sample and s.explosions > explosions:
				bang.stream = crash_sample
				bang.volume_db = -5
				bang.play()
			elif s.squashes>squashes and hits.has("squash"):
				press_sound(Vector3.ZERO,false)
			elif s.explosions > explosions or s.squashes > squashes:
				_impact(s.squashes != squashes)
		explosions = s.explosions
		squashes = s.squashes
	if launches != s.launches:
		if not muted and not focus and launches < s.launches:
			gauge.stop()
			_boost_sound(s.classic_turbo!=null and s.classic_turbo.fast_start)
			play_nitro(0,vehicle,local_gain)
		launches = s.launches
	var speed := focus_speed if focus else car.linear_velocity.length()
	var drift := car.slide if not focus and car.contacts >= 2 and speed > 6 else 0.0
	if bank:
		var grounded := car.handling and on_road and car.visible and not car.freeze and car.contacts>=2
		if grounded and car.flight.tyres_clear(car.handling.road_phase):
			grounded = false
		road_contact(car.rear_surface if grounded else -1,absf(car.classic_speed())*3.6,car.skidding,dt)
		if car.handling:
			drift = 0
	var blend := 1-exp(-12*dt)
	var level := 0.0 if muted else 1.0
	if motors.is_empty():
		if not engine.stream:
			_loop(engine,0)
		engine.pitch_scale = lerpf(engine.pitch_scale,clampf(car.rpm/3000,0.35,2.25),blend)
		var load := 0.21 if car.driving_forward and not car.shift_left else 0.09
		if not car.visible:
			load = 0
		if idle.playing:
			var rev := smoothstep(0.0,9.0,speed)
			idle.volume_linear = lerpf(idle.volume_linear,level*load*(1-rev),blend)
			load *= rev
			engine.pitch_scale = clampf(0.8+car.rpm/9600.0,0.8,1.8)
		engine.volume_linear = lerpf(engine.volume_linear,level*load,blend)
	if not bank or not car.handling:
		if not tyres.stream:
			_loop(tyres,1)
		tyres.pitch_scale = 0.8+speed*0.012
		tyres.volume_linear = lerpf(tyres.volume_linear,level*0.45*drift,blend)
	elif tyres.stream:
		tyres.stream = null
	wind.pitch_scale = 0.65+speed*0.016
	var boosting := focus_boost if focus else s.boosting
	wind.volume_linear = lerpf(wind.volume_linear,level*(0.60 if boosting else 0.08*smoothstep(20,46,speed)),blend)
	if not boost_sample.stream:
		_trails(car,s.boosting)

func _trails(car: Car, active: bool) -> void:
	var tick := car.systems.tick
	if active and poses and (tick-stamps.back() > 12
			or poses.back().origin.distance_to(car.position) > 8):
		stamps.clear()
		poses.clear()
	if active and (not stamps or tick-stamps.back() >= 2):
		stamps.append(tick)
		poses.append(car.global_transform)
	var lifetime := 34
	while stamps and tick-stamps[0] > lifetime:
		stamps.pop_front()
		poses.pop_front()
	ribbon.clear_surfaces()
	if stamps.size() < 2:
		return
	for side: int in [-1,1]:
		var offset := Vector3(side*0.45,0,1.9)
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,paint)
		for i in stamps.size():
			var fade := 1.0-float(tick-stamps[i])/lifetime
			var width := 0.25*fade
			var color := Color(0.20,1,0.84,fade)
			ribbon.surface_set_color(color)
			ribbon.surface_add_vertex(poses[i]*(offset-Vector3.RIGHT*width))
			ribbon.surface_add_vertex(poses[i]*(offset+Vector3.RIGHT*width))
		ribbon.surface_end()
