extends MeshInstance3D
## Bounded world-space effects, independent of engine sounds and HUD visibility.
const Level = preload("level.gd")
const MASK_SIZE := Vector2(256,896)
var masks: Texture2D
var flashes: ShaderMaterial
var smoke_shader: ShaderMaterial
const Car = preload("../drive/kiesel.gd")
const Frame = preload("../race/input_frame.gd")
const LIFE := 8.0
const SPARK := 0.38
const LIMIT := 480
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

class Star:
	var at: Vector3
	var drift: Vector3
	var recovery := false
	var time: float

class Chip:
	var at: Vector3
	var velocity: Vector3
	var turn: Vector3
	var time: float

const CHIP_TICKS := 15
const CHIP_HZ := 36.0
var chips: Array[Chip] = []
var puffs: Array[Star] = []
var dark := StandardMaterial3D.new()
const SMOKE_LIFE := 50.0/72
var marks: Array[Mark] = []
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

static func particle_masks() -> Image:
	if Level.native():
		return load("res://assets/particles.res") if ResourceLoader.exists("res://assets/particles.res") else null
	var file := Level.path(0).get_base_dir().path_join("particles.vqa")
	if not FileAccess.file_exists(file) or FileAccess.get_size(file)!=256*896:
		return null
	return Image.create_from_data(256,896,false,Image.FORMAT_R8,FileAccess.get_file_as_bytes(file))

func bind_palette(shade: ShaderMaterial) -> void:
	flashes = null
	smoke_shader = null
	if not shade or not masks:
		return
	flashes = ShaderMaterial.new()
	flashes.shader = preload("fire.gdshader")
	flashes.render_priority = 1
	smoke_shader = ShaderMaterial.new()
	smoke_shader.shader = preload("shade.gdshader")
	smoke_shader.set_shader_parameter("cutaway",false)
	for material in [smoke_shader,flashes]:
		material.set_shader_parameter("indices",masks)
		for key in ["cube","shades"]:
			material.set_shader_parameter(key,shade.get_shader_parameter(key))

func setup(sheet: Texture2D) -> void:
	var image := particle_masks()
	if image:
		masks = ImageTexture.create_from_image(image)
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

func interrupt() -> void:
	last.erase(2)
	last.erase(3)

func clear() -> void:
	explosions.clear()
	last.clear()
	edges.clear()
	marks.clear()
	chips.clear()
	puffs.clear()
	stars.clear()
	batch.clear_surfaces()

func advance(dt: float) -> void:
	explosions.advance(dt)
	now += dt
	while puffs and now-puffs[0].time>=SMOKE_LIFE:
		puffs.pop_front()
	while chips and (now-chips[0].time)*CHIP_HZ>=CHIP_TICKS:
		chips.pop_front()
	while marks and now-marks[0].time>=LIFE:
		marks.pop_front()
	while stars and now-stars[0].time>=SPARK:
		stars.pop_front()

func soot(at: Vector3, tick: int) -> void:
	if not dark.albedo_texture or (tick*3)%5>=3 or random.randi_range(0,5)!=0:
		return
	var puff := Star.new()
	puff.at = at+Vector3(random.randf_range(-1.125,1.125),0.21,random.randf_range(-1.125,1.125))
	puff.drift = 72*Vector3(random.randf_range(-0.0225,0.0225),random.randf_range(0.021,0.042),random.randf_range(-0.0225,0.0225))
	puff.time = now
	puffs.append(puff)
	if puffs.size()>96:
		puffs.pop_front()

func debris(at: Vector3, drift: Vector3) -> void:
	for i in 6:
		var chip := Chip.new()
		chip.time = now
		chip.at = at
		chip.velocity = drift.slide(Vector3.UP)/CHIP_HZ+Vector3(
			random.randf_range(-3,3)*0.045,random.randf_range(3,6)*0.021,random.randf_range(-3,3)*0.045)
		chip.turn = Vector3(random.randf_range(-50,50),random.randf_range(-50,50),random.randf_range(-50,50))*PI/180
		chips.append(chip)
		if chips.size()>96:
			chips.pop_front()

func sample(car: Car, input: Frame, box: AABB) -> void:
	var velocity := car.linear_velocity
	var forward := -velocity.dot(car.basis.z)
	var locking := (input.brake>0.1 and forward>1.5) or (input.gas>0.1 and forward< -1.5)
	var skid := locking or input.handbrake or absf(velocity.dot(car.basis.x))>3.5
	if car.handling:
		skid = car.skidding
	for i in [2,3]:
		var wheel := car.wheels[i]
		if not skid or velocity.length_squared()<2.25 or not wheel.is_colliding() or wheel.get_collision_normal().y<0.45:
			last.erase(i)
			continue
		var normal := wheel.get_collision_normal()
		var p := wheel.get_collision_point()+normal*0.045
		track(i,p,car.basis.x.slide(normal).normalized()*0.16)
	if car.systems.boosting and input.tick%4==0:
		turbo(car.transform.translated_local(Vector3.DOWN*car.height),box)

func track(id: int, p: Vector3, side: Vector3) -> void:
	if last.has(id):
		var length := last[id].distance_to(p)
		if length<0.28:
			return
		if length<1.6:
			var mark := Mark.new()
			mark.a = last[id]-edges[id]
			mark.b = last[id]+edges[id]
			mark.c = p+side
			mark.d = p-side
			mark.time = now
			marks.append(mark)
			if marks.size()>LIMIT:
				marks.pop_front()
	last[id] = p
	edges[id] = side

func recovery(pose: Transform3D, box: AABB) -> void:
	if not gold.albedo_texture:
		return
	var star := Star.new()
	star.recovery = true
	star.at = pose*Vector3(random.randf_range(box.position.x,box.end.x),box.end.y,
			random.randf_range(box.position.z,box.end.z))
	star.drift = Vector3.UP*random.randf_range(0.5,2.0)
	star.time = now
	stars.append(star)
	if stars.size()>160:
		stars.pop_front()

func turbo(pose: Transform3D, box: AABB) -> void:
	if not gold.albedo_texture:
		return
	for side in [-1,1]:
		var star := Star.new()
		star.at = pose*Vector3(side*box.size.x*0.29,0.55,box.end.z+0.18)
		star.drift = pose.basis*Vector3(random.randf_range(-3,3),random.randf_range(0.6,4.0),random.randf_range(2,7))
		star.time = now
		stars.append(star)
		if stars.size()>160:
			stars.pop_front()

func rival(id: int, pose: Transform3D, box: AABB, braking: bool) -> void:
	# Kinematic rivals have no RayCast wheels. Sample the pavement beneath
	# their rear axle only while braking, once every four physics ticks.
	for i in 2:
		var key := id*2+i+2
		if braking:
			var p := pose*Vector3((i*2-1)*box.size.x*0.39,0,box.end.z*0.64)
			var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*1.5,p-Vector3.UP*1.5,1)
			var hit := get_world_3d().direct_space_state.intersect_ray(ray)
			if hit and hit.normal.y>0.45:
				track(key,hit.position+hit.normal*0.045,pose.basis.x.slide(hit.normal).normalized()*0.16)
				continue
		last.erase(key)

func _process(_dt: float) -> void:
	if DisplayServer.get_name()=="headless":
		return
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return
	batch.clear_surfaces()
	_draw_trails(marks,stars,now,camera)
	_draw_chips(chips,now,camera)
	_draw_soot(puffs,now,camera)
	_draw_bursts(explosions,camera)
	if weather and weather.enabled and not weather.vents.is_empty() and gold.albedo_texture:
		_eruptions(camera)
	if is_instance_valid(other):
		_draw_trails(other.marks,other.stars,other.now,camera)
		_draw_chips(other.chips,other.now,camera)
		_draw_soot(other.puffs,other.now,camera)
		_draw_bursts(other.explosions,camera)

func _draw_bursts(pool: Explosion, camera: Camera3D) -> void:
	if pool.count()==0 or not gold.albedo_texture:
		return
	var drawing := false
	for piece in pool.pieces:
		var age := pool.clock-piece.born
		var point := terrain*piece.point(age)
		if point.distance_squared_to(camera.position)>6400:
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,rubber)
			drawing = true
		var axes := Basis.from_euler(piece.spin*age)
		batch.surface_set_color(Color("140e0b"))
		for vertex in piece.triangle:
			batch.surface_add_vertex(point+axes*vertex*Explosion.SCALE.x)
	if drawing:
		batch.surface_end()
	for smoke in [true,false]:
		if smoke and not smoke_shader and not dark.albedo_texture:
			continue
		drawing = false
		for puff in pool.sprites:
			if (puff.kind==Explosion.DARK)!=smoke:
				continue
			var age := pool.clock-puff.born
			var point := terrain*puff.point(age)
			if point.distance_squared_to(camera.position)>6400:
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
				corner.y += 768 if smoke else (256 if puff.kind==Explosion.EMBER else 0)
			elif not smoke:
				corner += Vector2(768,256 if puff.kind==Explosion.EMBER else 0)
			var width := (puff.width+puff.growth*age)*Explosion.SCALE.x*0.25
			for uv: Vector2 in UV:
				batch.surface_set_uv((corner+Vector2(0.5,0.5)+uv*63)/atlas)
				batch.surface_add_vertex(point+camera.basis*Vector3(uv.x-0.5,(0.5-uv.y)*1.2,0)*width)
		if drawing:
			batch.surface_end()

func _draw_soot(smoke: Array[Star], time: float, camera: Camera3D) -> void:
	var drawing := false
	for puff in smoke:
		var age := time-puff.time
		var point := terrain*(puff.at+puff.drift*age)
		if point.distance_squared_to(camera.position)>6400:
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

func _draw_chips(pieces: Array[Chip], time: float, camera: Camera3D) -> void:
	var drawing := false
	for chip in pieces:
		var ticks := (time-chip.time)*CHIP_HZ
		var point := chip.at+chip.velocity*ticks-Vector3.UP*(0.5*614/1024*0.021*ticks*(ticks+1))
		if point.distance_squared_to(camera.position)>6400:
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,rubber)
			drawing = true
		var axes := Basis.from_euler(chip.turn*ticks)
		var sheen := absf(axes.y.dot(camera.basis.z))
		batch.surface_set_color(Color("423e39").lerp(Color("f0e2c3"),sheen*sheen))
		for p in [point+axes.z*0.25,point-axes.x*0.14-axes.z*0.13,point+axes.x*0.14-axes.z*0.13]:
			batch.surface_add_vertex(terrain*p)
	if drawing:
		batch.surface_end()

func _draw_trails(lines: Array[Mark], sparks: Array[Star], time: float, camera: Camera3D) -> void:
	var drawing := false
	for m in lines:
		if m.a.distance_squared_to(camera.position)>10000:
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,rubber)
			drawing = true
		batch.surface_set_color(Color(0.075,0.046,0.03,0.72*(1-smoothstep(5,LIFE,time-m.time))))
		for v in [m.a,m.b,m.c,m.a,m.c,m.d]:
			batch.surface_add_vertex(terrain*v)
	if drawing:
		batch.surface_end()
	drawing = false
	for star in sparks:
		var age := time-star.time
		var p := star.at+star.drift*age
		if p.distance_squared_to(camera.position)>6400:
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,gold)
			drawing = true
		var frame := clampi(int(age/SPARK*5),0,4)
		var origin := Vector2(544+33*frame,360 if star.recovery else 320)
		batch.surface_set_color(Color(1,1,1,1-smoothstep(0.28,SPARK,age)))
		_sprite(camera,p,origin,33,1.14)
	if drawing:
		batch.surface_end()

func _sprite(camera: Camera3D, p: Vector3, origin: Vector2, width: float, size: float, atlas := Vector2(1024,512)) -> void:
	p = terrain*p
	for uv: Vector2 in UV:
		batch.surface_set_uv((origin+uv*width)/atlas)
		batch.surface_add_vertex(p+camera.basis*Vector3(uv.x-0.5,0.5-uv.y,0)*size)

func _eruptions(camera: Camera3D) -> void:
	var drawing := false
	for plume in weather.plumes:
		if not plume.vent.visible or plume.origin.distance_squared_to(camera.position)>6400:
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,smoke_shader if smoke_shader else gold)
			drawing = true
		var age := weather.frame-plume.born
		var tile := plume.tile(age)
		batch.surface_set_color(Color.WHITE)
		var corner := Vector2(tile%4*64,(tile>>2)*64+(640 if smoke_shader else 384))
		var atlas := MASK_SIZE if smoke_shader else Vector2(1024,512)
		_sprite(camera,plume.origin+plume.drift*age,corner,64,plume.size_at(age),atlas)
	if drawing:
		batch.surface_end()
