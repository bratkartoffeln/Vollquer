extends MeshInstance3D
## Cosmetic only. World-space trails and engine, tyre and air noise for the local seat.
const Car = preload("../drive/kiesel.gd")
const RATE := 22050
var ribbon := ImmediateMesh.new()
var paint := StandardMaterial3D.new()
var stamps: Array[int] = []
var poses: Array[Transform3D] = []
var turbo := false
var engine := AudioStreamPlayer.new()
var tyres := AudioStreamPlayer.new()
var wind := AudioStreamPlayer.new()
var muted := false

func _ready() -> void:
	mesh = ribbon
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_loop(engine,0)
	_loop(tyres,1)
	_loop(wind,2)

func _loop(voice: AudioStreamPlayer, kind: int) -> void:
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
	voice.stream = stream
	voice.volume_db = -80
	add_child(voice)
	voice.play()

func update(car: Car, dt: float) -> void:
	var s := car.systems
	var speed := car.linear_velocity.length()
	var drift := car.slide if car.contacts >= 2 and speed > 6 else 0.0
	var blend := 1-exp(-12*dt)
	var level := 0.0 if muted else 1.0
	engine.pitch_scale = lerpf(engine.pitch_scale,clampf(car.rpm/3000,0.35,2.25),blend)
	var load := 0.21 if car.driving_forward and not car.shift_left else 0.09
	engine.volume_linear = lerpf(engine.volume_linear,level*load,blend)
	tyres.pitch_scale = 0.8+speed*0.012
	tyres.volume_linear = lerpf(tyres.volume_linear,level*0.45*drift,blend)
	wind.pitch_scale = 0.65+speed*0.016
	wind.volume_linear = lerpf(wind.volume_linear,level*(0.60 if s.boosting else 0.08*smoothstep(20,46,speed)),blend)
	_trails(car,drift > 0.12 or s.boosting)

func _trails(car: Car, active: bool) -> void:
	var tick := car.systems.tick
	if active and poses and (turbo != car.systems.boosting or tick-stamps.back() > 12
			or poses.back().origin.distance_to(car.position) > 8):
		stamps.clear()
		poses.clear()
	if active and (not stamps or tick-stamps.back() >= 2):
		turbo = car.systems.boosting
		stamps.append(tick)
		poses.append(car.global_transform)
	var lifetime := 34 if turbo else 156
	while stamps and tick-stamps[0] > lifetime:
		stamps.pop_front()
		poses.pop_front()
	ribbon.clear_surfaces()
	if stamps.size() < 2:
		return
	for side: int in [-1,1]:
		var offset := Vector3(side*0.45,0,1.9) if turbo else Vector3(side*car.track_width/2,0.055-car.height,1.2)
		ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,paint)
		for i in stamps.size():
			var fade := 1.0-float(tick-stamps[i])/lifetime
			var width := 0.25*fade if turbo else 0.13
			var color := Color(0.20,1,0.84,fade) if turbo else Color(0.05,0.07,0.09,fade*0.72)
			ribbon.surface_set_color(color)
			ribbon.surface_add_vertex(poses[i]*(offset-Vector3.RIGHT*width))
			ribbon.surface_add_vertex(poses[i]*(offset+Vector3.RIGHT*width))
		ribbon.surface_end()
