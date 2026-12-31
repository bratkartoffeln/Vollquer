extends MeshInstance3D
## Bounded world-space effects, independent of engine sounds and HUD visibility.
const Volume = preload("volume_smoke.gd")
const EffectView = preload("effect_view.gd")
var frustum: Array[Plane] = []
var volume: Volume
const HoverWake = preload("hover_wake.gd")
var wake: HoverWake
const WaterfallSpray = preload("waterfall_spray.gd")
var falls: WaterfallSpray
const Debris = preload("../classic/germany/debris.gd")
var debris: Debris
const Level = preload("level.gd")
const MASK_SIZE := Vector2(256,896)
var masks: Texture2D
var flashes: ShaderMaterial
const SpriteBatch = preload("compositor.gd")
var composite: SpriteBatch
var lamps: Array[MeshInstance3D] = []
var smoke_shader: ShaderMaterial
var show_smoke := true
var show_marks := true
const Car = preload("../drive/kiesel.gd")
const Frame = preload("../race/input_frame.gd")
const LIFE := 8.0
const RECOVERY_LIFE := 60.0/36
const SPARK := 26.0/36.0
const Nitro = preload("nitro.gd")
var cone_map: Texture2D
var cone_glow: ShaderMaterial
var cones: Array[Level.Moving] = []
var sparks_map: Texture2D
var spark_shader: ShaderMaterial
var beacon_shader: ShaderMaterial
var dust_shader: ShaderMaterial
const LIMIT := 700
const Explosion = preload("explosion.gd")
var explosions := Explosion.new()
const Weather = preload("weather.gd")
const UV := [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]

class Mark:
	var a: Vector3
	var b: Vector3
	var c: Vector3
	var d: Vector3
	var time: float
	var radius: float

	func outside(at: Vector3, scale_y: float, planes: Array[Plane]) -> bool:
		var reach := radius*maxf(1,scale_y)
		for plane in planes:
			if plane.distance_to(at)>reach:
				return true
		return false

# A tyre can leave material behind even when it rolls without slipping.
# Distances are measured from the last contact with the source surface.
enum Residue { CLEAN, SNOW, MUD, CLAY }
const RESIDUE_COURSES := [0,3,4,5,Level.GERMANY]
class Imprint extends Mark:
	const LENGTH := [0.0,15.0,12.0,14.0]
	const DAY := [Color.TRANSPARENT,Color("f6faff"),Color("865332"),Color("59311c")]
	const NIGHT := [Color.TRANSPARENT,Color("7188ae"),Color("412e27"),Color("251e22")]
	var kind: int
	var start: float
	var end: float

var imprints: Array[Imprint] = []
var tread_material: StandardMaterial3D
static var tread_mask: ImageTexture

# Seamless 1.6 m repeat. Break up both shoulders and leave narrow grooves
# between the tread blocks. Use a private seed, independent of the race.
static func _tread_mask() -> ImageTexture:
	if not tread_mask:
		var rng := RandomNumberGenerator.new()
		rng.seed = 344
		var image := Image.create_empty(32,128,false,Image.FORMAT_RGBA8)
		for y in 128:
			var width := rng.randf_range(0.7,1.0)
			for x in 32:
				var u := absf((x-15.5)/16.0)
				var ink := 1.0-smoothstep(width-0.32,width,u)
				if (y+int(u*4))%8<2 or x in [9,22]:
					ink *= 0.26
				image.set_pixel(x,y,Color(1,1,1,ink*rng.randf_range(0.48,1.0)))
		image.generate_mipmaps()
		tread_mask = ImageTexture.create_from_image(image)
	return tread_mask

# Skids live for eight seconds. Most of the old line lies outside the
# picture. Keep one conservative bound for each occupied patch of road.
class Patch:
	var lines: Array[Mark] = []
	var bounds: AABB

	static func key(at: Vector3) -> Vector2i:
		return Vector2i(floori(at.x/12),floori(at.z/12))

	func add(mark: Mark) -> void:
		if lines.is_empty():
			bounds = AABB(mark.a,Vector3.ZERO)
		bounds = bounds.expand(mark.a).expand(mark.b).expand(mark.c).expand(mark.d)
		lines.append(mark)

class Star:
	var at: Vector3
	var drift: Vector3
	var recovery := false
	var time: float

	func point(age: float) -> Vector3:
		return at+drift*age

	func width(age: float) -> float:
		return 150+age*36

	func expired(age: float) -> bool:
		return age>=SPARK

# Type 11 (0x432b20) reads the car centre again on every effect step.
class RecoveryStar extends Star:
	var anchor: Node3D
	var height: float
	var sign_x: int
	var azimuth: int
	var phase: int

	func expired(age: float) -> bool:
		return age>=RECOVERY_LIFE-1e-8 or not is_instance_valid(anchor)

	func width(_age: float) -> float:
		return 150

	func angles(step: int) -> Vector3i:
		return Vector3i(0,azimuth*10/1024,((phase+step*10240)%(360*1024))*10/1024)

	func radius(step: int) -> int:
		return maxi(50,250-8*step)

	func center() -> Vector3i:
		var p := anchor.position
		return Vector3i(int(25600+sign_x*p.x/0.045),int(5+(p.y-height)/0.021),int(25600+p.z/0.045))

	func point(age: float) -> Vector3:
		var step := clampi(floori(age*36+1e-8),0,59)
		var rotation := Vector3(angles(step))*Vector3(0,-1,1)*(PI/1800)
		var offset := Basis.from_euler(rotation).x*radius(step)
		return (Vector3(center()-Vector3i(25600,5,25600))+offset)*Vector3(sign_x*0.045,0.021,0.045)

class Cloud:
	var surface := 0
	var at: Vector3
	var drift: Vector3
	var time: float
	var width: float
	var growth: float
	var rate := 204
	var life := 40
	var base := 0
	var drag := 1.0

	func point(age: float) -> Vector3:
		# Only the horizontal components decay in the particle list.
		var steps := age if drag==1 else (1-pow(drag,age))/(1-drag)
		return at+drift*Vector3(steps,age,steps)/36

var clouds: Array[Cloud] = []

# SRF probes run rear-left, rear-right, front-right, front-left.
const PROBE := [3,2,0,1]
const DROP_LIMIT := 200
const DROP_LIFE := 60
class Drop:
	var at: Vector3
	var velocity: Vector3
	var time: float

	func point(age: float) -> Vector3:
		const DRAG := 983.0/1024
		var distance := (1-pow(DRAG,age))/(1-DRAG)
		var gravity := 0.5*153/1024*0.021*age*(age+1)
		return at+velocity*Vector3(distance,age,distance)-Vector3.UP*gravity

var spray: Array[Drop] = []
var water_rng := RandomNumberGenerator.new()

# Windows 0x43336f..0x43382d, two type 8 particles per wet corner at 36 Hz.
func wet_tyre(code: int, point: Vector3, velocity: Vector3) -> void:
	if debris:
		if show_smoke:
			debris.scatter(code,point,velocity,now)
		return
	if code not in [6,16,26]:
		return
	var horizontal := velocity.slide(Vector3.UP)
	var kmh := horizontal.length()*3.6/Car.Handling.TRAVEL
	if kmh<=5:
		return
	for i in 2:
		var drop := Drop.new()
		drop.at = point
		drop.time = now
		drop.velocity = horizontal*(2.0/7/36)
		drop.velocity += Vector3(water_rng.randf_range(-2,2)*0.045,
			(1+kmh/15)*0.021,water_rng.randf_range(-2,2)*0.045)
		if spray.size()>=DROP_LIMIT:
			spray.pop_front()
		spray.append(drop)

var fragment_colors: Image
var puffs: Array[Star] = []
var dark := StandardMaterial3D.new()
const SMOKE_LIFE := 50.0/72
var marks: Array[Mark] = []
var patches: Dictionary[Vector2i,Patch] = {}
var stars: Array[Star] = []
var last: Dictionary[int,Vector3] = {}
var edges: Dictionary[int,Vector3] = {}
var now := 0.0
var batch := ImmediateMesh.new()
var rubber := StandardMaterial3D.new()
var fire := StandardMaterial3D.new()
var gold := StandardMaterial3D.new()
var random := RandomNumberGenerator.new()
var other
var weather: Weather
var terrain := Transform3D.IDENTITY
# World uses a centred chassis and uniform metres, without map projection.
var metric_vehicle := false

static func cone_masks() -> Image:
	if Level.native():
		return load("res://assets/cones.res") if ResourceLoader.exists("res://assets/cones.res") else null
	var file := Level.path(0).get_base_dir().path_join("cones.vqa")
	if not FileAccess.file_exists(file) or FileAccess.get_size(file)!=192*64:
		return null
	return Image.create_from_data(192,64,false,Image.FORMAT_R8,FileAccess.get_file_as_bytes(file))

# 0x41bd0e and 0x42a68b. The starting offset resets after 28.
static func warning_frame(tick: int, index: int) -> int:
	var phase := (tick+4*(index%8))%30
	if phase>=6:
		return -1
	return 0 if phase==0 else (2 if phase==5 else 1)

static func warning_point(cone: Level.Moving) -> Vector3:
	return cone.get_global_transform_interpolated().origin+Vector3.UP*(20*Level.SurfaceGrid.Y)

static func spark_masks() -> Image:
	if Level.native():
		return load("res://assets/sparks.res") if ResourceLoader.exists("res://assets/sparks.res") else null
	var file := Level.path(0).get_base_dir().path_join("sparks.vqa")
	if not FileAccess.file_exists(file) or FileAccess.get_size(file)!=256*256:
		return null
	return Image.create_from_data(256,256,false,Image.FORMAT_R8,FileAccess.get_file_as_bytes(file))

static func particle_masks() -> Image:
	if Level.native():
		return load("res://assets/particles.res") if ResourceLoader.exists("res://assets/particles.res") else null
	var file := Level.path(0).get_base_dir().path_join("particles.vqa")
	if not FileAccess.file_exists(file) or FileAccess.get_size(file)!=256*896:
		return null
	return Image.create_from_data(256,896,false,Image.FORMAT_R8,FileAccess.get_file_as_bytes(file))

func bind_palette(shade: ShaderMaterial, remap: Image) -> void:
	composite = null
	beacon_shader = null
	flashes = null
	smoke_shader = null
	spark_shader = null
	if not shade or not masks:
		return
	flashes = ShaderMaterial.new()
	if remap and sparks_map:
		composite = SpriteBatch.new()
		flashes.shader = preload("fire.gdshader")
		flashes.set_shader_parameter("sparks",sparks_map)
		if cone_map:
			flashes.set_shader_parameter("warnings",cone_map)
		flashes.set_shader_parameter("remap",ImageTexture.create_from_image(remap))
	else:
		flashes.shader = preload("spark.gdshader")
	flashes.render_priority = 1
	smoke_shader = ShaderMaterial.new()
	smoke_shader.shader = preload("shade.gdshader")
	for material in [smoke_shader,flashes]:
		material.set_shader_parameter("indices",masks)
		for key in ["cube","shades"]:
			material.set_shader_parameter(key,shade.get_shader_parameter(key))

	if sparks_map:
		spark_shader = ShaderMaterial.new()
		spark_shader.shader = preload("spark.gdshader")
		spark_shader.set_shader_parameter("light_background",0.18)
		spark_shader.set_shader_parameter("indices",sparks_map)
		for key in ["cube","shades"]:
			spark_shader.set_shader_parameter(key,shade.get_shader_parameter(key))
		spark_shader.render_priority = 1
		beacon_shader = spark_shader.duplicate()
		beacon_shader.set_shader_parameter("beacon",true)
		beacon_shader.render_priority = 2

func setup(sheet: Texture2D) -> void:
	var warning := cone_masks()
	if warning:
		cone_map = ImageTexture.create_from_image(warning)
	var atlas := spark_masks()
	if atlas:
		sparks_map = ImageTexture.create_from_image(atlas)
	var image := particle_masks()
	if image:
		masks = ImageTexture.create_from_image(image)
	if masks:
		dust_shader = ShaderMaterial.new()
		dust_shader.shader = preload("dust.gdshader")
		dust_shader.set_shader_parameter("indices",masks)
	mesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for material in [rubber,gold,dark,fire]:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.vertex_color_use_as_albedo = true
	if ResourceLoader.exists("res://assets/soot.png"):
		dark.albedo_texture = load("res://assets/soot.png")
	else:
		var file := preload("level.gd").path(0).get_base_dir().path_join("soot.vqa")
		if FileAccess.file_exists(file) and FileAccess.get_size(file)==256*128:
			var alpha := FileAccess.get_file_as_bytes(file)
			var pixels := PackedByteArray()
			pixels.resize(4*alpha.size())
			for i in alpha.size():
				pixels[i*4+3] = alpha[i]
			dark.albedo_texture = ImageTexture.create_from_image(Image.create_from_data(256,128,false,Image.FORMAT_RGBA8,pixels))
	# The impact can be inside an avalanche or train. Keep the flash
	# readable there, but let scenery hide solid shards and drifting soot.
	fire.no_depth_test = true
	fire.render_priority = 1
	fire.albedo_texture = sheet
	fire.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	gold.albedo_texture = sheet
	gold.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST

func interrupt(slot := 0) -> void:
	for i in 4:
		last.erase(slot*4+i)

func lights(shell: Node3D, active: bool, charge: float) -> void:
	var lamp := shell.get_node_or_null("Beacons") as MeshInstance3D
	if not lamp:
		return
	Nitro.lights(shell,active,charge,beacon_shader)
	# Keep the animated mount for both renderers, but draw it only once.
	lamp.layers = 0 if composite else 1
	if active and composite and not lamps.has(lamp):
		lamps.append(lamp)

func prepare_volume() -> void:
	if not volume:
		volume = Volume.new()
		add_child(volume)

func configure_volume(level: Level, night: bool) -> void:
	prepare_volume()
	volume.setup(level.course_index,night,level.paint)
	if DisplayServer.get_name()!="headless":
		level.paint.set_shader_parameter("coat_grain",Volume.density_field())
		if not tread_material and level.course_index in RESIDUE_COURSES:
			tread_material = rubber.duplicate()
			tread_material.albedo_texture = _tread_mask()
			tread_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	wake = HoverWake.new(level,night) if level.course_index==2 and level.shade else null
	if wake:
		level.add_child(wake)
	falls = WaterfallSpray.new(level,night) if level.shade and level.course_index in WaterfallSpray.TILES else null
	cone_glow = null
	# Eigen uses transparent fog by day too. The Classic palette pass
	# samples the opaque scene and would erase the fog within the flash.
	if cone_map and not cones.is_empty():
		cone_glow = ShaderMaterial.new()
		cone_glow.shader = preload("cone_glow.gdshader")
		cone_glow.set_shader_parameter("masks",cone_map)
		# After terrain overlays, before the smoke and elevated fog at priority 0.
		cone_glow.render_priority = -1

func clear() -> void:
	if volume:
		volume.reset()
	if is_instance_valid(wake):
		wake.rings.clear()
	lamps.clear()
	explosions.clear()
	last.clear()
	edges.clear()
	marks.clear()
	imprints.clear()
	patches.clear()
	spray.clear()
	if debris:
		debris.chips.clear()
	puffs.clear()
	clouds.clear()
	stars.clear()
	batch.clear_surfaces()

func advance(dt: float) -> void:
	explosions.advance(dt,show_smoke)
	advance_tracks(dt)

func advance_tracks(dt: float) -> void:
	now += dt
	if debris:
		debris.advance(now)
	for i in range(clouds.size()-1,-1,-1):
		if (now-clouds[i].time)*36>=clouds[i].life-1e-8:
			clouds.remove_at(i)
	while puffs and now-puffs[0].time>=SMOKE_LIFE:
		puffs.pop_front()
	while spray and (now-spray[0].time)*36>=DROP_LIFE:
		spray.pop_front()
	while marks and now-marks[0].time>=LIFE:
		_expire_mark()
	for i in range(stars.size()-1,-1,-1):
		if stars[i].expired(now-stars[i].time):
			stars.remove_at(i)

func soot(at: Vector3, tick: int) -> void:
	if not show_smoke or not dark.albedo_texture or (tick*3)%5>=3 or random.randi_range(0,5)!=0:
		return
	var puff := Star.new()
	puff.at = at+Vector3(random.randf_range(-1.125,1.125),0.21,random.randf_range(-1.125,1.125))
	puff.drift = 72*Vector3(random.randf_range(-0.0225,0.0225),random.randf_range(0.021,0.042),random.randf_range(-0.0225,0.0225))
	puff.time = now
	puffs.append(puff)
	if puffs.size()>96:
		puffs.pop_front()

# In car-local coordinates, yaw adds a different lateral speed to each axle.
# Windows 0x42bc37 and 0x42d076 use different thresholds. Only the rear
# axle accepts the wheelspin / hard braking countdown on a straight.
static func sliding(velocity: Vector3, yaw_rate: float, z: float, front: bool, code: int, slip: bool) -> bool:
	if code<0 or code>=30 or code%10 in [6,8]:
		return false
	var side := velocity.x+yaw_rate*z
	var kmh := velocity.slide(Vector3.UP).length()*3.6/Car.Handling.TRAVEL
	return (not front and slip) or (kmh>(10 if front else 8) and absf(side)>absf(velocity.z)*tan(PI/8))

func sample(car: Car, input: Frame, box: AABB) -> void:
	var velocity := car.linear_velocity
	var local := car.basis.inverse()*velocity
	var forward := -local.z
	var locking := (input.brake>0.1 and forward>1.5) or (input.gas>0.1 and forward< -1.5)
	var skid := locking or input.handbrake or absf(local.x)>3.5
	var road := car.transform.translated_local(Vector3.DOWN*car.height)
	var grounded := car.contacts>=2 and not car.flattened()
	# Extended suspension rays still see the road during a short hop.
	if car.handling and car.flight.tyres_clear(car.handling.road_phase):
		grounded = false
	for i in 4:
		var wheel := car.wheels[i]
		var front := i<2
		var active := not front and skid
		var code := car.rear_surface
		var other_code := code
		if car.handling:
			if car.flight.grid:
				# Classic samples the left corner of each axle. World has
				# individual tyre contacts, e.g. along a riverbank.
				var probe: int = PROBE[i] if metric_vehicle else (3 if front else 0)
				code = car.flight.codes[probe]
				other_code = car.flight.codes[probe^1]
				if grounded and input.tick*3%10<3 and wheel.is_colliding():
					wet_tyre(car.flight.codes[PROBE[i]],wheel.get_collision_point(),velocity)
			active = grounded and sliding(local,car.angular_velocity.y,wheel.position.z,front,code,car.skid_ticks>0.00001)
		if not active or velocity.length_squared()<2.25 or not wheel.is_colliding() or wheel.get_collision_normal().y<0.45:
			last.erase(i)
			continue
		var normal := wheel.get_collision_normal()
		var p := wheel.get_collision_point()+normal*0.045
		contact(i,p,normal,wheel,wheel.global_basis.x,input.tick,code,other_code,car.handling!=null)
	if car.handling and grounded:
		dust(road,box,input.tick,car.rear_surface,velocity.slide(Vector3.UP).length()*3.6/Car.Handling.TRAVEL,
			car.flight.landing_dust,input.tick==car.systems.kicked_at,car.shell)
		car.flight.landing_dust = false
	sample_nitro(car,box,velocity)

# The airborne chassis is frozen in Jolt. Use its flight velocity for
# particle drift and keep the beacon on the same clock as the gauge.
func sample_nitro(car: Car, box: AABB, velocity: Vector3) -> void:
	var active := car.systems.boosting and car.visible and not car.systems.wrecked
	if car.shell:
		lights(car.shell,active,car.systems.energy)
	if active:
		turbo(car.transform.translated_local(Vector3.DOWN*car.height),box,car.systems.tick,car.shell,velocity)

func contact(id: int, p: Vector3, normal: Vector3, wheel: Node3D, axis: Vector3,
		tick: int, code: int, other_code: int, smoke: bool) -> void:
	var tread: Vector2 = wheel.get_meta("tread")
	var across := axis.slide(normal).normalized()
	var center := p+across*tread.x
	if smoke:
		wheel_cloud(id,center,tick,code,other_code)
	track(id,center,across*tread.y)

func _expire_mark() -> void:
	var key := Patch.key(marks[0].a)
	marks.pop_front()
	var patch := patches[key]
	patch.lines.pop_front()
	if patch.lines.is_empty():
		patches.erase(key)

func _store_mark(mark: Mark, from: Vector3, to: Vector3, first_side: Vector3, last_side: Vector3) -> void:
	mark.a = from-first_side
	mark.b = from+first_side
	mark.c = to+last_side
	mark.d = to-last_side
	mark.radius = maxf(mark.a.distance_to(mark.b),maxf(mark.a.distance_to(mark.c),mark.a.distance_to(mark.d)))
	mark.time = now
	marks.append(mark)
	var key := Patch.key(mark.a)
	if not patches.has(key):
		patches[key] = Patch.new()
	patches[key].add(mark)
	if marks.size()>LIMIT:
		_expire_mark()

func track(id: int, p: Vector3, side: Vector3) -> void:
	if last.has(id):
		var length := last[id].distance_to(p)
		if length<0.28:
			return
		if show_marks and length<2.5:
			_store_mark(Mark.new(),last[id],p,edges[id],side)
	last[id] = p
	edges[id] = side

func imprint(kind: int, start: float, length: float, from: Vector3, to: Vector3,
		first: Vector3, last_side: Vector3) -> void:
	var mark := Imprint.new()
	mark.kind = kind
	mark.start = start
	mark.end = minf(start+length,Imprint.LENGTH[kind])
	var t := (mark.end-start)/length
	_store_mark(mark,from,from.lerp(to,t),first,first.lerp(last_side,t))

func recovery(node: Node3D, height: float, mirrored: bool, age: float) -> void:
	var rng := explosions.collision_random
	for i in 10:
		var star := RecoveryStar.new()
		star.recovery = true
		star.anchor = node
		star.height = height
		star.sign_x = -1 if mirrored else 1
		star.azimuth = rng.fixed(0,359)
		star.phase = rng.fixed(0,359)
		star.time = now-maxf(0,age)
		stars.append(star)
		if stars.size()>320:
			stars.pop_front()

func add_cloud(cloud: Cloud) -> void:
	if not show_smoke:
		return
	cloud.time = now
	clouds.append(cloud)
	if clouds.size()>200:
		clouds.pop_front()

# The first contact starts the strip. Each following 36 Hz step can
# emit one puff per tyre, except when either wheel is on surface 5.
func wheel_cloud(key: int, point: Vector3, tick: int, code: int, other_code: int) -> void:
	if not show_smoke or not last.has(key) or tick*3%10>=3 or code%10==5 or other_code%10==5:
		return
	var cloud := Cloud.new()
	cloud.surface = code
	cloud.at = point+Vector3.UP*0.06
	cloud.drift = 36*Vector3(random.randf()*0.09,0.021,random.randf()*0.09)
	cloud.drag = 0.5
	cloud.width = random.randf_range(50,150)
	cloud.growth = random.randf_range(4,8)
	var rate := random.randf_range(0.2,0.6)
	cloud.rate = int(rate*1024)
	cloud.life = int(8/rate)
	add_cloud(cloud)

# 0x4434dd emits ten puffs when firing. The wheel-sized clouds use
# the first half of SMOKE (0x433983), the burst uses the second half.
func dust(pose: Transform3D, box: AABB, tick: int, code: int, kmh: float, landed: bool,
		launch: bool, shell: Node3D = null) -> void:
	if not show_smoke:
		return
	if launch:
		for i in 10:
			var cloud := Cloud.new()
			cloud.at = exhaust(pose,box,shell,20,30)
			cloud.drift = 36*Vector3(random.randf_range(-0.09,0.09),random.randf_range(0,0.021),random.randf_range(-0.09,0.09))
			cloud.width = 200
			cloud.growth = 2
			cloud.base = 8
			cloud.rate = 153
			cloud.life = 50
			add_cloud(cloud)
	if landed and code in [1,3,4]:
		for axle in [box.position.z,box.end.z]:
			for side in [-1,1]:
				var cloud := Cloud.new()
				cloud.surface = code
				cloud.at = pose*Vector3(side*box.size.x*0.38,0.105,axle*0.68)
				cloud.drift = 36*Vector3(random.randf_range(-0.045,0.045),0.021,random.randf_range(-0.045,0.045))
				cloud.width = random.randf_range(50,100)
				cloud.growth = random.randf_range(2,4)
				add_cloud(cloud)
	# 0x433f40 uses the same squared speed term for frequency and growth.
	var intensity := kmh*kmh*0.001
	if tick*3%10<3 and code==4 and kmh>20 and random.randf()*70<intensity:
		var cloud := Cloud.new()
		cloud.surface = code
		cloud.at = pose*Vector3(0,0.105,box.end.z*0.68)
		cloud.drift = Vector3.DOWN*random.randf_range(0.5,1.0)*36*0.021
		cloud.width = random.randf_range(150,300)
		cloud.growth = random.randf()*2+intensity*0.125
		cloud.rate = 61
		cloud.base = 2
		cloud.life = 100
		add_cloud(cloud)

# 0x41e3f0 stores the rearmost body vertex in car+0x5b8, relative
# to the mesh origin, before the move to the axle centre. The offsets
# at 0x44380d and 0x44383c are local coordinates, not spin rates.
func exhaust(pose: Transform3D, box: AABB, shell: Node3D, inward: int, lateral: int) -> Vector3:
	var rear := box.end.z
	if not metric_vehicle and shell is MeshInstance3D and shell.mesh:
		rear = shell.mesh.get_aabb().end.z
	var z := -int(-roundf(rear/Nitro.UNIT)+random.randf()*inward)
	var x := int(random.randf_range(-lateral,lateral))
	return pose*Vector3(x*Nitro.UNIT,5*0.021,z*Nitro.UNIT)

# 0x4436d0 emits a pair of stars every 36 Hz step.
func turbo(pose: Transform3D, box: AABB, tick: int, shell: Node3D, velocity: Vector3) -> void:
	if not gold.albedo_texture or tick*3%10>=3:
		return
	for i in 2:
		var star := Star.new()
		star.at = exhaust(pose,box,shell,10,15)
		star.drift = velocity.slide(Vector3.UP)*0.25+36*Vector3(random.randf_range(-0.0225,0.0225),
				0.021,random.randf_range(-0.0225,0.0225))
		star.time = now
		stars.append(star)
		if stars.size()>320:
			stars.pop_front()
	if show_smoke and shell and shell.has_meta("stacks"):
		for mouth: Vector3 in shell.get_meta("stacks"):
			var puff := Star.new()
			if metric_vehicle:
				puff.at = shell.to_global(mouth)
			else:
				# Scenery is projected in map heights. Vehicle models already
				# use uniform units, so convert the exhaust height only once.
				var local := shell.transform*mouth
				local.y = (local.y-shell.position.y+box.end.y-Nitro.ROOF)*0.021/0.045
				puff.at = pose*local
			puff.drift = Vector3.UP*3.0+velocity.slide(Vector3.UP)*0.68+pose.basis.x*signf(mouth.x)*1.3
			puff.time = now
			puffs.append(puff)
			if puffs.size()>96:
				puffs.pop_front()

func rival(id: int, node: Node3D, tick: int, velocity: Vector3,
		yaw_rate: float, codes: PackedInt32Array, slip: bool) -> void:
	if tick*3%10>=3:
		return
	var pose := node.transform
	var local := pose.basis.inverse()*velocity
	for i in 4:
		var key := id*4+i
		var front := i<2
		var code := codes[3 if front else 0]
		var wheel := node.get_child(i+1) as Node3D
		var mount: Vector3 = wheel.get_meta("base_mount")
		wet_tyre(codes[PROBE[i]],pose*Vector3(mount.x,0,mount.z),velocity)
		if sliding(local,yaw_rate,mount.z,front,code,slip) and velocity.length_squared()>=2.25:
			var p := pose*Vector3(mount.x,0,mount.z)
			var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.5,p-Vector3.UP*1.5,1)
			var hit := get_world_3d().direct_space_state.intersect_ray(ray)
			if hit and hit.normal.y>0.45:
				var point: Vector3 = hit.position+hit.normal*0.045
				contact(key,point,hit.normal,wheel,pose.basis*wheel.basis.x,tick,code,codes[2 if front else 1],true)
				continue
		last.erase(key)

func _process(_dt: float) -> void:
	if DisplayServer.get_name()=="headless" or not EffectView.active(get_viewport()):
		return
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	batch.clear_surfaces()
	if volume:
		gather_volumes(camera)
		frustum = volume.frustum
	else:
		frustum = camera.get_frustum()
	if wake:
		wake.spray(batch,rubber,camera,terrain)
	if composite:
		composite.begin(camera)
		_atmosphere()
	elif not volume and weather and smoke_shader:
		_draw_mist(camera)
	if weather and not weather.sparks.is_empty():
		_draw_lightning(camera)
	_draw_player(self,camera)
	if is_instance_valid(other):
		_draw_player(other,camera)
	if composite:
		for i in range(lamps.size()-1,-1,-1):
			var lamp := lamps[i]
			if not is_instance_valid(lamp) or not lamp.is_visible_in_tree():
				lamps.remove_at(i)
				continue
			var frame := int(lamp.get_instance_shader_parameter("beacon_frame"))
			var mount := lamp.get_parent_node_3d().get_global_transform_interpolated()*lamp.position
			composite.effect(mount,300,SpriteBatch.LAMP+frame)
		composite.draw(batch,flashes)
	elif not volume and weather and weather.enabled and not weather.vents.is_empty() and gold.albedo_texture:
		_eruptions(camera)

func _draw_player(source, camera: Camera3D) -> void:
	_draw_trails(source.patches,source.stars,source.now,camera)
	_draw_spray(source.spray,source.now,camera)
	if source.debris and show_smoke:
		source.debris.draw(batch,rubber,terrain,camera,source.now,frustum)
	_draw_bursts(source.explosions,camera)
	if not composite:
		if volume:
			return
		_draw_clouds(source.clouds,source.now,camera)
		_draw_soot(source.puffs,source.now,camera)
		return
	_collect(source.explosions)
	var time: float = source.now
	if not volume:
		for cloud: Cloud in source.clouds:
			var age := (time-cloud.time)*36
			var tile := cloud.base+((int(age)*cloud.rate)>>10)
			var width := cloud.width+age*cloud.growth
			composite.effect(terrain*cloud.point(age),width,32+tile,true)
		for puff: Star in source.puffs:
			var age := time-puff.time
			var t := age/SMOKE_LIFE
			var tile := clampi(int(t*8),0,7)
			composite.add(terrain*(puff.at+puff.drift*age),2+3*t,48+tile,true,0.0,1.0)
	for star: Star in source.stars:
		var age := time-star.time
		var tile := SpriteBatch.RECOVERY if star.recovery else SpriteBatch.STAR
		if not star.expired(age):
			composite.effect(terrain*star.point(age),star.width(age),tile,true)

func _warning_cones() -> void:
	if cones.is_empty():
		return
	var camera := composite.camera
	var drawing := false
	var size := SpriteBatch.effect_size(camera,400)
	for i in cones.size():
		var frame := warning_frame(weather.frame,i)
		var cone := cones[i]
		if frame<0 or not cone.is_visible_in_tree():
			continue
		var point := terrain*warning_point(cone)
		if not cone_glow:
			composite.effect(point,400,SpriteBatch.WARNING+frame,true)
			continue
		if point.distance_squared_to(camera.global_position)>6400 \
				or not EffectView.sphere(frustum,point,size.length()*.5+.27):
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,cone_glow)
			drawing = true
		# Clear the bulb cap while retaining depth testing against scenery.
		point += camera.global_basis.z*0.27
		for uv: Vector2 in SpriteBatch.UV:
			var offset := (uv-Vector2.ONE*0.5)*size
			batch.surface_set_uv(Vector2((frame+uv.x)/3.0,uv.y))
			batch.surface_add_vertex(point+camera.global_basis*Vector3(offset.x,-offset.y,0))
	if drawing:
		batch.surface_end()

func _atmosphere() -> void:
	if not weather:
		return
	if cone_map:
		# Type 354 uses a static light at the imported height. The first
		# 64x64 LIGHT cell is also the first frame of the warning cones.
		if not weather.flares.is_empty():
			# The tips extend up to 32 units above the light. The Windows
			# glow covers them. Test depth just ahead of the tip while
			# keeping the center and sorting depth at the PLC position.
			var clearance := maxf(0,composite.camera.global_basis.z.y)*32*terrain.basis.y.y*Level.SurfaceGrid.Y+0.05
			for point in weather.flares:
				composite.effect(terrain*point,500,SpriteBatch.WARNING,true,clearance)
		_warning_cones()
	if volume:
		return
	for puff in weather.mist.clouds:
		if not puff.visible(show_smoke):
			continue
		composite.effect(terrain*puff.point(),puff.map_width(),(puff.page>>4)+puff.tile(),true)
	if weather.enabled:
		for plume in weather.plumes:
			var age := plume.draw_age(weather.frame)
			if age>=0 and plume.vent.visible:
				composite.effect(terrain*plume.point(age),plume.map_width(age),40+plume.tile(age),true)

func _collect(pool: Explosion) -> void:
	for puff in pool.sprites:
		if volume and puff.kind in [Explosion.DARK,Explosion.DUST]:
			continue
		var age := pool.clock-puff.born
		var width := puff.width+puff.growth*age
		var tile := puff.tile(age)
		if puff.kind==Explosion.EMBER:
			tile += 16
		elif puff.kind==Explosion.DARK:
			tile += 48
		elif puff.kind==Explosion.DUST:
			if not show_smoke:
				continue
			tile += 32
		composite.effect(terrain*puff.point(age),width,tile,puff.kind==Explosion.DUST)

func _draw_bursts(pool: Explosion, camera: Camera3D) -> void:
	if pool.count()==0 or not gold.albedo_texture:
		return
	var drawing := false
	for piece in pool.pieces:
		if piece.triangle.is_empty():
			continue
		var age := pool.clock-piece.born
		var point := terrain*piece.point(age)
		if point.distance_squared_to(camera.position)>6400 or not EffectView.sphere(frustum,point,.6):
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,rubber)
			drawing = true
		var axes := Basis.from_euler(piece.spin*age)
		var color := fragment_colors.get_pixel(piece.color_index,0) if fragment_colors else Color("140e0b")
		batch.surface_set_color(color)
		for vertex in piece.triangle:
			batch.surface_add_vertex(point+axes*vertex*Explosion.SCALE.x)
	if drawing:
		batch.surface_end()
	if composite:
		return
	for smoke in [true,false]:
		if smoke and (volume or (not smoke_shader and not dark.albedo_texture)):
			continue
		drawing = false
		for puff in pool.sprites:
			if puff.kind==Explosion.DUST and not show_smoke:
				continue
			if (puff.kind in [Explosion.DARK,Explosion.DUST])!=smoke:
				continue
			var age := pool.clock-puff.born
			var point := terrain*puff.point(age)
			if point.distance_squared_to(camera.position)>6400:
				continue
			var size := SpriteBatch.effect_size(camera,puff.width+puff.growth*age)
			if not EffectView.sphere(frustum,point,size.length()*.5):
				continue
			if not drawing:
				var material: Material = dark if smoke else fire
				if flashes:
					material = smoke_shader if smoke else flashes
				batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
				batch.surface_set_color(Color.WHITE)
				drawing = true
			var tile := puff.tile(age)
			var corner := Vector2(tile%4,tile>>2)*64
			var atlas := Vector2(256,128) if smoke else Vector2(1024,512)
			if flashes:
				atlas = MASK_SIZE
				if smoke:
					corner.y += 512 if puff.kind==Explosion.DUST else 768
				elif puff.kind==Explosion.EMBER:
					corner.y += 256
			elif not smoke:
				corner += Vector2(768,256 if puff.kind==Explosion.EMBER else 0)
			_sprite(camera,puff.point(age),corner+Vector2(0.5,0.5),63,size,atlas)
		if drawing:
			batch.surface_end()

func _draw_clouds(items: Array[Cloud], time: float, camera: Camera3D) -> void:
	if not dust_shader:
		return
	var material := smoke_shader if smoke_shader else dust_shader
	var drawing := false
	for cloud in items:
		var age := (time-cloud.time)*36
		var point := cloud.point(age)
		var centre := terrain*point
		if centre.distance_squared_to(camera.position)>6400:
			continue
		var size := SpriteBatch.effect_size(camera,cloud.width+age*cloud.growth)
		if not EffectView.sphere(frustum,centre,size.length()*.5):
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
			drawing = true
		var tile := cloud.base+((int(age)*cloud.rate)>>10)
		var origin := Vector2(tile%4,tile>>2)*64+Vector2(0.5,512.5)
		batch.surface_set_color(Color(1,1,1,1-smoothstep(0.55,1,age/cloud.life)))
		_sprite(camera,point,origin,63,size,MASK_SIZE)
	if drawing:
		batch.surface_end()

func _draw_soot(smoke: Array[Star], time: float, camera: Camera3D) -> void:
	var drawing := false
	for puff in smoke:
		var age := time-puff.time
		var point := terrain*(puff.at+puff.drift*age)
		if point.distance_squared_to(camera.position)>6400 or not EffectView.sphere(frustum,point,3.6):
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,dark)
			drawing = true
		var t := age/SMOKE_LIFE
		var tile := clampi(int(t*8),0,7)
		var origin := Vector2(tile%4,tile>>2)
		batch.surface_set_color(Color(1,1,1,1-smoothstep(0.6,1,t)))
		for uv: Vector2 in UV:
			batch.surface_set_uv((origin*64+Vector2(0.5,0.5)+uv*63)/Vector2(256,128))
			batch.surface_add_vertex(point+camera.basis*Vector3(uv.x-0.5,0.5-uv.y,0)*(2+3*t))
	if drawing:
		batch.surface_end()

func _draw_lightning(camera: Camera3D) -> void:
	batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,rubber)
	batch.surface_set_color(Color("fff699"))
	for spark in weather.sparks:
		var point := terrain*spark.point()
		var size := (spark.width>>10)*Level.SurfaceGrid.XZ
		for uv: Vector2 in UV:
			batch.surface_add_vertex(point+camera.basis*Vector3(uv.x-0.5,0.5-uv.y,0)*size)
	batch.surface_end()

func _draw_spray(drops: Array[Drop], time: float, camera: Camera3D) -> void:
	var drawing := false
	for drop in drops:
		var age := (time-drop.time)*36
		var point := terrain*drop.point(age)
		if point.distance_squared_to(camera.position)>6400 or point.y<(terrain*drop.at).y \
				or not EffectView.sphere(frustum,point,.12):
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,rubber)
			drawing = true
		batch.surface_set_color(Color(0.78,0.91,1,0.8*(1-age/DROP_LIFE)))
		var side := camera.basis.x*0.05
		var top := camera.basis.y*0.1
		batch.surface_add_vertex(point+top)
		batch.surface_add_vertex(point-side-top)
		batch.surface_add_vertex(point+side-top)
	if drawing:
		batch.surface_end()

func _draw_trails(areas: Dictionary[Vector2i,Patch], sparks: Array[Star], time: float, camera: Camera3D) -> void:
	var drawing := false
	var eye := camera.position
	for key in areas:
		var patch := areas[key]
		var box := terrain*patch.bounds
		if not EffectView.intersects(frustum,box):
			continue
		for m in patch.lines:
			if m.a.distance_squared_to(eye)>10000:
				continue
			var a := terrain*m.a
			if m.outside(a,terrain.basis.y.y,frustum):
				continue
			if m is Imprint:
				if show_marks:
					imprints.append(m)
				continue
			if not drawing:
				batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,rubber)
				drawing = true
			batch.surface_set_color(Color(0.075,0.046,0.03,0.49*(1-smoothstep(5,LIFE,time-m.time))))
			var c := terrain*m.c
			batch.surface_add_vertex(a)
			batch.surface_add_vertex(terrain*m.b)
			batch.surface_add_vertex(c)
			batch.surface_add_vertex(a)
			batch.surface_add_vertex(c)
			batch.surface_add_vertex(terrain*m.d)
	if drawing:
		batch.surface_end()
	if not imprints.is_empty():
		_draw_imprints(time)
		imprints.clear()
	if composite:
		return
	drawing = false
	for star in sparks:
		var age := time-star.time
		if star.expired(age):
			continue
		var p := star.point(age)
		var centre := terrain*p
		if centre.distance_squared_to(camera.position)>6400:
			continue
		var size := SpriteBatch.effect_size(camera,star.width(age)) if spark_shader else Vector2.ONE*1.14
		if not EffectView.sphere(frustum,centre,size.length()*.5):
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,spark_shader if spark_shader else gold)
			drawing = true
		if spark_shader:
			# The EXE entries at 0x4983c0 and 0x4983d0 point to two
			# different 33x33 masks, each with a transparent index zero.
			var xy := Vector2(33,84) if star.recovery else Vector2(0,148)
			_sprite(camera,p,xy+Vector2(0.5,0.5),32,size,Vector2(256,256))
			continue
		var life := RECOVERY_LIFE if star.recovery else SPARK
		var frame := clampi(int(age/life*5),0,4)
		var origin := Vector2(544+33*frame,360 if star.recovery else 320)
		batch.surface_set_color(Color(1,1,1,1-smoothstep(0.28,life,age)))
		_sprite(camera,p,origin,33,size)
	if drawing:
		batch.surface_end()

func _draw_imprints(time: float) -> void:
	batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,tread_material)
	for m in imprints:
		var ink: Color = Imprint.NIGHT[m.kind] if volume.night else Imprint.DAY[m.kind]
		var opacity := 0.94*(1.0-smoothstep(5,LIFE,time-m.time))
		var length: float = Imprint.LENGTH[m.kind]
		var start := Color(ink,opacity*(1.0-smoothstep(length*0.2,length,m.start)))
		var end := Color(ink,opacity*(1.0-smoothstep(length*0.2,length,m.end)))
		for uv: Vector2 in UV:
			var first := uv.y==0
			batch.surface_set_color(start if first else end)
			batch.surface_set_uv(Vector2(uv.x,(m.start if first else m.end)/1.6))
			var p := (m.a if uv.x==0 else m.b) if first else (m.d if uv.x==0 else m.c)
			batch.surface_add_vertex(terrain*p)
	batch.surface_end()

func _sprite(camera: Camera3D, p: Vector3, origin: Vector2, width: float, size: Vector2, atlas := Vector2(1024,512)) -> void:
	p = terrain*p
	for uv: Vector2 in UV:
		batch.surface_set_uv((origin+uv*width)/atlas)
		batch.surface_add_vertex(p+camera.basis*Vector3((uv.x-0.5)*size.x,(0.5-uv.y)*size.y,0))

# SMOKE and DARKSMOK contain indices into the current track's SHD table.
# Draw in world space with the same depth and elevation as the scenery.
func _draw_mist(camera: Camera3D) -> void:
	var drawing := false
	for puff in weather.mist.clouds:
		if not puff.visible(show_smoke):
			continue
		var point := puff.point()
		var at := terrain*point
		if at.distance_squared_to(camera.position)>6400:
			continue
		var size := SpriteBatch.effect_size(camera,puff.map_width())
		if not EffectView.sphere(frustum,at,size.length()*.5):
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,smoke_shader)
			batch.surface_set_color(Color.WHITE)
			drawing = true
		var tile := puff.tile()
		var corner := Vector2(tile%4*64,puff.page+(tile>>2)*64)+Vector2(0.5,0.5)
		_sprite(camera,point,corner,63,size,MASK_SIZE)
	if drawing:
		batch.surface_end()

func _eruptions(camera: Camera3D) -> void:
	var drawing := false
	for plume in weather.plumes:
		var age := plume.draw_age(weather.frame)
		if age<0 or not plume.vent.visible or plume.origin.distance_squared_to(camera.position)>6400:
			continue
		var point := plume.point(age)
		var size := SpriteBatch.effect_size(camera,plume.map_width(age))
		if not EffectView.sphere(frustum,terrain*point,size.length()*.5):
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,smoke_shader if smoke_shader else gold)
			drawing = true
		var tile := plume.tile(age)
		batch.surface_set_color(Color.WHITE)
		var corner := Vector2(tile%4*64,(tile>>2)*64+(640 if smoke_shader else 384))
		var atlas := MASK_SIZE if smoke_shader else Vector2(1024,512)
		_sprite(camera,point,corner,64,size,atlas)
	if drawing:
		batch.surface_end()

# Keep the original emitters and simulation clocks for both renderers.
# Widths below are in effect units, converted to world-space radii.
func gather_volumes(camera: Camera3D) -> void:
	volume.begin(camera)
	if weather:
		for puff in weather.mist.clouds:
			if not puff.visible(show_smoke):
				continue
			var kind := Volume.MIST
			match puff.kind:
				301,351: kind = Volume.SOOT
				302: kind = Volume.FUNNEL
				304,353: kind = Volume.SNOW
				359: kind = Volume.ASH
			volume.puff(kind,terrain*puff.point(),puff.map_width()*0.014,float(puff.age)/puff.life,puff.origin)
		if weather.enabled:
			for plume in weather.plumes:
				var age := plume.draw_age(weather.frame)
				if age>=0 and plume.vent.visible:
					volume.puff(Volume.STEAM,terrain*plume.point(age),plume.map_width(age)*0.012,
							float(age)/plume.LIFE,plume.origin+plume.drift)
	_vehicle_volumes(self)
	if is_instance_valid(other):
		_vehicle_volumes(other)
	if wake and show_smoke:
		wake.mist(volume,terrain)
	if falls and show_smoke:
		falls.mist(volume)
	volume.finish()

func _vehicle_volumes(source) -> void:
	var time: float = source.now
	if show_smoke:
		for cloud: Cloud in source.clouds:
			var age := (time-cloud.time)*36
			var size := (cloud.width+age*cloud.growth)*0.007
			volume.puff(volume.surface(cloud.surface),terrain*cloud.point(age),size,age/cloud.life,cloud.at)
		for puff: Star in source.puffs:
			var age := time-puff.time
			volume.puff(Volume.SOOT,terrain*puff.point(age),0.7+age*1.6,age/SMOKE_LIFE,puff.at)
	var pool: Explosion = source.explosions
	for puff in pool.sprites:
		if puff.kind!=Explosion.DARK and (puff.kind!=Explosion.DUST or not show_smoke):
			continue
		var age := pool.clock-puff.born
		var kind := Volume.ASH if puff.kind==Explosion.DARK else Volume.DUST
		volume.puff(kind,terrain*puff.point(age),(puff.width+puff.growth*age)*0.009,
				float(age)/puff.life,puff.origin)
