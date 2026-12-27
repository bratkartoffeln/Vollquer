extends Node3D
## Weather and hazards run on the 36 Hz clock of the imported motion samples.
const Level = preload("level.gd")
const Moving = preload("moving.gd")
const Car = preload("../drive/kiesel.gd")
const Rain = preload("precipitation.gd")
const Grid = Level.SurfaceGrid
const BOLT_FRAMES := 6
const WHITE := [0.4,0.8,0.4,0.0]
const STORM_COLOR := Color8(34,34,49)
const PERIOD := 55
# 0x42b955 skips phase 40. The eruption counter resets after 54.
const FIRST_HOT := 41
const EXTENT := 80*0.045
class Plume:
	const LIFE := 20
	var vent: Moving
	var born: int
	var origin: Vector3
	var drift: Vector3
	var width: int
	var growth: int

	func _init(source: Moving, tick: int, rng: RandomNumberGenerator) -> void:
		vent = source
		born = tick
		origin = source.position+Vector3(rng.randi_range(-25,24),0,rng.randi_range(-25,24))*0.045
		drift = Vector3(rng.randi_range(-1023,1023)*0.045,10240*0.021,rng.randi_range(-1023,1023)*0.045)/1024
		width = rng.randi_range(100*1024,250*1024-1)
		growth = rng.randi_range(3*1024,6*1024-1)

	func tile(age: int) -> int:
		return (age*399)>>10

	# The first draw uses the initial position and width on the next tick.
	func draw_age(frame: int) -> int:
		return frame-born-1

	func point(age: int) -> Vector3:
		return origin+drift*age

	func map_width(age: int) -> float:
		return (width+growth*age)/1024.0

var plumes: Array[Plume] = []
var precipitation := Rain.new()
var mist := preload("mist.gd").new()
var enabled := true
var original_centres := false
var struck := 0
var storm := PackedVector3Array()
var flares := PackedVector3Array()
var vents: Array[Moving] = []
var road := PackedVector3Array()
var bolt: Moving
var target := Vector3.ZERO
var remaining := 0
var replicated := false
var sparks: Array[Spark] = []
var angles := PackedVector2Array()
var flash_enabled := not OS.get_cmdline_user_args().has("--ohne-blitzlicht")
var frame := 0
var random := RandomNumberGenerator.new()
var mesh := ImmediateMesh.new()
var paint := StandardMaterial3D.new()
var thunder: AudioStreamPlayer
var crack: AudioStreamPlayer

# 0x4302c9 and 0x42e935. One moving point in 1/1024 map units.
class Spark:
	var origin: Vector3
	var offset := Vector3i.ZERO
	var velocity: Vector3i
	var width: int
	var age := 0

	func _init(at: Vector3, rng: RandomNumberGenerator) -> void:
		origin = at
		velocity = Vector3i(int((sample(rng)-1)*4096),int((1+sample(rng))*3072),int((sample(rng)-1)*4096))
		width = int((15-5*sample(rng))*1024)

	func step() -> void:
		offset += velocity
		velocity.x = int(velocity.x*993.0/1024)
		velocity.y -= 153
		velocity.z = int(velocity.z*993.0/1024)
		width -= 614
		age += 1

	func point() -> Vector3:
		return origin+Vector3(offset)*Vector3(Grid.XZ,Grid.Y,Grid.XZ)/1024

	# 0x446220 uses 14 bits for the fractional part.
	static func sample(rng: RandomNumberGenerator) -> float:
		return (rng.randi()&0x3fff)/16384.0

static func bolt_model() -> ArrayMesh:
	if Level.native():
		return load("res://geometry/bolt.res") if ResourceLoader.exists("res://geometry/bolt.res") else null
	var file := Level.path(0).get_base_dir().path_join("bolt.vqb")
	if not FileAccess.file_exists(file) or FileAccess.get_size(file)!=66*12:
		return null
	var data := FileAccess.get_file_as_bytes(file).to_float32_array()
	var vertices := PackedVector3Array()
	for i in range(0,data.size(),3):
		var point := Vector3(data[i],data[i+1],data[i+2])
		if not point.is_finite() or point.length()>150:
			return null
		vertices.append(point)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices.slice(0,60)
	var model := ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	model.set_meta("contact",vertices.slice(60))
	return model

func setup(level: Level, index: int) -> void:
	add_child(precipitation)
	precipitation.setup(index,level.reflected)
	mist.setup(level)
	for i in level.sources.size():
		if level.source_types[i]==301 and index==0:
			storm.append(level.sources[i])
		elif level.source_types[i]==354:
			flares.append(level.sources[i])
	if index == 5:
		for actor in level.actors:
			if actor.kind == 305:
				vents.append(actor)
	if index == 0 and level.route.size()>=Rain.RAIN_LAST+3:
		road = level.route
		if storm.size()!=road.size():
			# Earlier imports only include the gate positions.
			storm = road
		bolt = Moving.new()
		bolt.kind = 301
		add_child(bolt)
		bolt.hide()
		var model := bolt_model()
		if model:
			bolt.marked = model.get_meta("contact")
			bolt.bounds = AABB(bolt.marked[0],Vector3.ZERO)
			for p in bolt.marked:
				bolt.bounds = bolt.bounds.expand(p)
			var body := MeshInstance3D.new()
			body.mesh = model
			body.material_override = paint
			body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bolt.add_child(body)
		thunder = AudioStreamPlayer.new()
		crack = AudioStreamPlayer.new()
		if DisplayServer.get_name()!="headless" and ResourceLoader.exists("res://assets/thunder.wav") and ResourceLoader.exists("res://assets/lightning.wav"):
			thunder.stream = load("res://assets/thunder.wav")
			crack.stream = load("res://assets/lightning.wav")
		add_child(thunder)
		add_child(crack)
	else:
		storm.clear()
	if bolt:
		var marker := MeshInstance3D.new()
		marker.mesh = mesh
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(marker)
		paint.vertex_color_use_as_albedo = true
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED

# The imported route starts at slot 1. Windows 0x4350b7 looks up
# the PLC origin directly and keeps its height even above a second road.
func impact_point(slot: int, ahead: int, dx: float, dz: float) -> Vector3:
	var origin := storm[slot-1+ahead]
	# Truncation happens before the 25600-unit map offset is removed.
	var offset := Vector3(floorf(dx*200-100),0,floorf(dz*200-100))
	return origin+offset*Grid.XZ

func tint() -> Color:
	if not bolt:
		return Color.TRANSPARENT
	var age := BOLT_FRAMES-remaining
	if flash_enabled and age<WHITE.size():
		return Color(1,1,1,WHITE[age])
	return Color(STORM_COLOR,0.5 if remaining>0 and flash_enabled else precipitation.amount*0.01)

func strike(at: Vector3) -> void:
	target = at
	remaining = BOLT_FRAMES
	bolt.position = at
	bolt.show()
	bolt.reset_physics_interpolation()
	# Local decoration never consumes the next weather decision. Both
	# views and a guest can reconstruct the same angles from the target.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(at)
	for i in 8:
		sparks.append(Spark.new(at,rng))
	for i in 4:
		var rise := int((1+3*Spark.sample(rng))*1024)
		mist.lightning(at,rise)
	angles.clear()
	for i in BOLT_FRAMES:
		angles.append(Vector2(int(50*Spark.sample(rng)),int(3599*Spark.sample(rng)))*0.1)
	_draw_strike()
	if crack.stream:
		crack.play()
		thunder.play()

func phase(i: int) -> int:
	return (frame+i*8)%PERIOD

# 0x42b9c5 emits every other active step. Existing clouds keep rising
# across the phase wrap even when the vent can no longer hit a car.
func _smoke(next: int) -> void:
	if next<frame or not enabled:
		plumes.clear()
		return
	while not plumes.is_empty() and next-plumes[0].born>=Plume.LIFE:
		plumes.pop_front()
	for tick in range(maxi(frame+1,next-Plume.LIFE+1),next+1):
		for i in vents.size():
			var step := (tick+i*8)%PERIOD
			if vents[i].visible and step>=FIRST_HOT and step%2==0:
				plumes.append(Plume.new(vents[i],tick,random))

func hit(pose: Transform3D, box: AABB) -> bool:
	if not enabled:
		return false
	if remaining>0:
		if bolt.marked.is_empty():
			if original_centres:
				return pose.origin.distance_to(target)<2.7
			var local := pose.affine_inverse()*target
			return local.distance_to(local.clamp(box.position,box.end))<2.7
		# The two horizontal hit faces sit just above the road. Allow for
		# the vertical offset between a PLC origin and banked pavement.
		return bolt.touches(pose,box.grow(0.15))
	for i in vents.size():
		var vent := vents[i]
		if phase(i)<FIRST_HOT or not vent.contact_enabled or not vent.visible:
			continue
		var d := vent.position-pose.origin
		if absf(d.y)>=2.0:
			continue
		if original_centres:
			if absf(d.x)<EXTENT and absf(d.z)<EXTENT:
				return true
		elif Moving.square_normal(Moving.planar(pose),box,d,EXTENT)!=Vector3.ZERO:
			return true
	return false

func advance(car: Car, clock: float, sections: PackedInt32Array) -> void:
	var next := floori(clock*Moving.FPS+0.00001)
	if next==frame:
		return
	var first := frame
	if not vents.is_empty():
		_smoke(next)
	frame = next
	if not bolt or next<first or not enabled:
		mist.advance(first,next,car.position,enabled)
	if not bolt:
		return
	if not enabled or next<first:
		remaining = 0
		bolt.hide()
		sparks.clear()
		mesh.clear_surfaces()
		return
	# Live updates are usually one tick. Cover skipped render frames in
	# chronological order so the smoke keeps rising after the bolt fades.
	if next-first>mist.LONGEST:
		first = next-mist.LONGEST
		mist.clear()
	for tick in range(first,next):
		mist.advance(tick,tick+1,car.position,true)
		for i in range(sparks.size()-1,-1,-1):
			var spark := sparks[i]
			spark.step()
			if spark.age>=15:
				sparks.remove_at(i)
		if replicated:
			continue
		remaining = maxi(0,remaining-1)
		if remaining==0:
			for slot in sections:
				if Rain.active(0,slot) and int(Spark.sample(random)*200)==0:
					strike(impact_point(slot,int(Spark.sample(random)*4),Spark.sample(random),Spark.sample(random)))
					break
	_draw_strike()

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	mesh.surface_set_color(color)
	for v in [a,b,c,a,c,d]:
		mesh.surface_add_vertex(v)

func _draw_strike() -> void:
	bolt.visible = remaining>0
	if remaining>0:
		var angle := angles[BOLT_FRAMES-remaining]
		bolt.rotation_degrees = Vector3(angle.x,angle.y,0)
	if not bolt.marked.is_empty():
		return
	mesh.clear_surfaces()
	if not bolt.visible:
		return
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
	var side := Vector3.RIGHT*0.25
	_quad(target-side,target+side,target+side+Vector3.UP*19,target-side+Vector3.UP*19,Color.WHITE)
	mesh.surface_end()
