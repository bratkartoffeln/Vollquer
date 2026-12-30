extends MeshInstance3D
## The weather volume repeats in 1000 x 800 x 1000 map units.
const Level = preload("level.gd")
const Grid = preload("surface_grid.gd")
const EffectView = preload("effect_view.gd")
const UNIT := 0.045
const PERIOD := 1000*UNIT
const HEIGHT := 800*UNIT
const MAX_PAIRS := 50
const RAIN_FIRST := 46
const RAIN_LAST := 119
const SHOWER_SLOTS := [35,60,83]
const SHOWER_RADIUS := 65.0 # Outer density cutoff in snow_shower.gdshader.
const UV := [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]
var course := -1
var continuous := false
var december := false
var section := Grid.NO_SLOT
var volume := 0
var pairs := PackedVector3Array()
var amount := 0
var frame := 0
var sound: AudioStreamPlayer
var batch := ImmediateMesh.new()
var paint := ShaderMaterial.new()
var offset := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var mirror := 1
var showers: MultiMeshInstance3D
var centres := PackedVector2Array()

func add_showers(level: Level, night: bool, festive := false, regional := false) -> void:
	if level.route.is_empty() or (not regional and level.route.size()<=SHOWER_SLOTS[-1]):
		return
	centres.clear()
	var bounds := AABB(level.route[0 if regional else SHOWER_SLOTS[0]],Vector3.ZERO)
	if not regional:
		# Open slopes and the hairpin on the Alpine course.
		for slot in SHOWER_SLOTS:
			var at := level.route[slot]
			centres.append(Vector2(at.x,at.z))
			bounds = bounds.expand(at)
	december = festive
	if december or regional:
		for point in level.route:
			bounds = bounds.expand(point)
	var snow := ShaderMaterial.new()
	snow.shader = preload("snow_shower.gdshader")
	snow.render_priority = paint.render_priority
	if not regional:
		snow.set_shader_parameter("centres",centres)
	snow.set_shader_parameter("night",night)
	snow.set_shader_parameter("december",december)
	snow.set_shader_parameter("mirror",float(mirror))
	var flakes := MultiMesh.new()
	flakes.transform_format = MultiMesh.TRANSFORM_3D
	flakes.mesh = QuadMesh.new()
	flakes.instance_count = 6144 if december else 4096
	# Static seeds for the vertex shader. Leave the original weather RNG alone.
	var seeds := RandomNumberGenerator.new()
	seeds.seed = 254
	for i in flakes.instance_count:
		var point := Vector3(seeds.randf()*PERIOD,seeds.randf()*HEIGHT,seeds.randf()*PERIOD)
		flakes.set_instance_transform(i,Transform3D(Basis.IDENTITY,point))
	showers = MultiMeshInstance3D.new()
	showers.multimesh = flakes
	showers.material_override = snow
	showers.custom_aabb = bounds.grow(90)
	showers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	showers.hide()
	add_child(showers)

# Windows 0x4344ff, 0x4345e1 and 0x4346cd use the signed road slot.
static func active(index: int, slot: int) -> bool:
	match index:
		0: return slot>=RAIN_FIRST and slot<=RAIN_LAST
		1: return absi(slot)>0 and absi(slot)<30
		4: return absi(slot)>28 and absi(slot)<100
	return false

func setup(index: int, reflected: bool, preset := "original") -> void:
	course = index
	# Reuse the two particle styles without changing the level or hazards.
	match preset:
		"clear": course = -1
		"rain": course = 0
		"snow": course = 4
	continuous = preset in ["rain","snow"]
	setup_volume(course,reflected)
	if course not in [0,1]:
		return
	var file := "00_rain.wav" if course==0 else "02_syrsa.wav"
	var clip: AudioStreamWAV
	if Level.native():
		if ResourceLoader.exists("res://assets/"+file):
			clip = load("res://assets/"+file).duplicate()
	else:
		var path := Level.path(index).get_base_dir().path_join(file)
		if FileAccess.file_exists(path) and FileAccess.get_size(path)<524288:
			clip = AudioStreamWAV.load_from_file(path)
	if clip:
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = roundi(clip.get_length()*clip.mix_rate)
		sound = AudioStreamPlayer.new()
		sound.stream = clip
		add_child(sound)

func setup_volume(index: int, reflected: bool) -> void:
	course = index
	mirror = -1 if reflected else 1
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if course in [0,4]:
		mesh = batch
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		paint.shader = preload("precipitation.gdshader")
		paint.set_shader_parameter("rain",course==0)
		paint.render_priority = 2
		seed_volume()

func seed_volume() -> void:
	pairs.clear()
	for i in MAX_PAIRS:
		pairs.append(Vector3(rng.randf()*PERIOD,rng.randf()*HEIGHT,rng.randf()*PERIOD))

func advance(next: int, slot: int) -> void:
	if next<frame:
		offset = Vector3.ZERO
		amount = 0
		frame = 0
		section = Grid.NO_SLOT
		volume = 0
	if slot!=Grid.NO_SLOT:
		section = slot
	var steps := next-frame
	var change := next/2-frame/2
	frame = next
	if steps<=0:
		return
	var inside := continuous or december or active(course,section)
	# 0x435232 ramps the regional sound independently of movement.
	volume = clampi(volume+(steps if inside else -steps)*2500,0,30000)
	if pairs.is_empty():
		return
	amount = clampi(amount+(change if inside else -change),0,MAX_PAIRS)
	# 0x434cfb and 0x434dcf. Two copies of each element wrap vertically.
	if course==0:
		offset.x = fposmod(offset.x+steps*5*UNIT,PERIOD)
		offset.y = fposmod(offset.y-steps*25*UNIT,HEIGHT)
	elif course==4:
		offset.x = 20*UNIT*sin(next*0.11781)
		offset.y = fposmod(offset.y-steps*5*UNIT,HEIGHT)

func mix(muted: bool, paused: bool) -> void:
	if not sound:
		return
	sound.stream_paused = paused
	if muted or volume==0:
		if sound.playing:
			sound.stop()
		return
	sound.volume_linear = volume/65536.0
	if not sound.playing and not paused:
		sound.play()

func particle_position(i: int, eye: Vector3) -> Vector3:
	var point := pairs[i]+offset
	point.x = eye.x+wrapf(mirror*point.x-eye.x,-PERIOD/2,PERIOD/2)
	point.z = eye.z+wrapf(point.z-eye.z,-PERIOD/2,PERIOD/2)
	point.y = eye.y+wrapf(point.y-eye.y,-HEIGHT,0)
	return point

# Flakes wrap around the eye. Only the part of this volume overlapping
# a local shower can be visible, even when the road slot still says snow.
func _shower_visible(camera: Camera3D) -> bool:
	if december or centres.is_empty():
		return true # Background snow or the altitude-controlled castle weather.
	var eye := camera.global_position
	var here := Vector2(eye.x,eye.z)
	const REACH := SHOWER_RADIUS+PERIOD*.5
	for centre in centres:
		if here.distance_squared_to(centre)>=REACH*REACH:
			continue
		var column := AABB(Vector3(centre.x-SHOWER_RADIUS,eye.y-HEIGHT,centre.y-SHOWER_RADIUS),
				Vector3(SHOWER_RADIUS*2,HEIGHT,SHOWER_RADIUS*2))
		var box := AABB(eye-Vector3(PERIOD*.5,HEIGHT,PERIOD*.5),Vector3(PERIOD,HEIGHT,PERIOD))
		if EffectView.sees(camera,column.intersection(box).grow(.2)):
			return true
	return false

func draw_weather(camera: Camera3D, enabled: bool) -> void:
	batch.clear_surfaces()
	if showers:
		showers.visible = enabled and amount>0 and _shower_visible(camera)
		if showers.visible:
			showers.material_override.set_shader_parameter("clock",frame/Level.Moving.FPS)
	if not enabled or amount==0 or pairs.is_empty():
		return
	var eye := camera.global_position
	var side := camera.global_basis.x
	var up := camera.global_basis.y
	var drawing := false
	# Wrap around the camera instead of building nine copies of the volume.
	for i in amount:
		var point := particle_position(i,eye)
		var depth := (eye-point).dot(camera.global_basis.z)
		if depth<2 or not camera.is_position_in_frustum(point):
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
			drawing = true
		var right := side*(0.045 if course==0 else 0.32)
		var vertical := Vector3(4*UNIT*mirror,60*UNIT,0) if course==0 else up*0.32
		var size := minf(1,depth/9)
		for uv: Vector2 in UV:
			batch.surface_set_uv(uv)
			batch.surface_add_vertex(point+size*(right*(uv.x-0.5)+vertical*(0.5-uv.y)))
	if drawing:
		batch.surface_end()
