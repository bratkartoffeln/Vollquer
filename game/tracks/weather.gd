extends Node3D
## Weather and hazards run on the 36 Hz clock of the imported motion samples.
const Level = preload("level.gd")
const Moving = preload("moving.gd")
const Car = preload("../drive/kiesel.gd")
const Rain = preload("precipitation.gd")
const Random = preload("classic_random.gd")
const Grid = Level.SurfaceGrid
const BOLT_FRAMES := 6
const MARK_FRAMES := 50
# At most one new strike every six ticks. Matches terrain.gdshader.
const MAX_MARKS := 9
# One blue-white peak and a short decay on the existing six bolt ticks.
const SKY_LIGHT := [0.72,1.0,0.73,0.45,0.22,0.08]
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

	func _init(source: Moving, tick: int, point: Vector3, rng: Random) -> void:
		vent = source
		born = tick
		origin = point
		var x := rng.fixed(-1,2)
		rng.draw() # 0x42ba1d discards a draw before the fixed rise.
		var z := rng.fixed(-1,2)
		drift = Vector3(x*Grid.XZ,10240*Grid.Y,z*Grid.XZ)/1024
		width = rng.fixed(100,150)
		growth = rng.fixed(3,3)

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
var marks := PackedVector4Array()
var ground: Grid
var replicated := false
var sparks: Array[Spark] = []
var angles := PackedVector2Array()
var flash_enabled := not OS.get_cmdline_user_args().has("--ohne-blitzlicht")
var frame := 0
var source_frame := 0
var last_motion := 0.0
var motion_rest := 0.0
var last_elapsed := 0.0
var effect_rest := 0.0
var random := Random.new()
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

	func _init(at: Vector3, rng: Random) -> void:
		origin = at
		velocity = Vector3i(int((rng.sample()-1)*4096),int((1+rng.sample())*3072),int((rng.sample()-1)*4096))
		width = int((15-5*rng.sample())*1024)

	func step() -> void:
		offset += velocity
		velocity.x = int(velocity.x*993.0/1024)
		velocity.y -= 153
		velocity.z = int(velocity.z*993.0/1024)
		width -= 614
		age += 1

	func point() -> Vector3:
		return origin+Vector3(offset)*Vector3(Grid.XZ,Grid.Y,Grid.XZ)/1024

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

func setup(level: Level, index: int, preset := "original") -> void:
	add_child(precipitation)
	precipitation.setup(index,level.reflected,preset)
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
		ground = level.surface_grid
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

func sky_light() -> float:
	if not bolt or not enabled or not flash_enabled or remaining<=0:
		return 0.0
	return SKY_LIGHT[BOLT_FRAMES-remaining]

func tint(scene_light := false) -> Color:
	if not bolt:
		return Color.TRANSPARENT
	if scene_light:
		# Keep the rain tint without covering the lit scenery in white.
		return Color(STORM_COLOR,precipitation.amount*0.01*(1.0-sky_light()))
	var age := BOLT_FRAMES-remaining
	if flash_enabled and age<WHITE.size():
		return Color(1,1,1,WHITE[age])
	return Color(STORM_COLOR,0.5 if remaining>0 and flash_enabled else precipitation.amount*0.01)

func strike(at: Vector3) -> void:
	target = at
	# Keep the PLC height for contact. Project the dark trace onto the
	# road even when the smoke starts below a sloping triangle.
	var y := at.y
	if ground:
		var hit := ground.contact(at,precipitation.mirror<0,true)
		if hit.x>=0 and hit.x<30 and is_finite(hit.y):
			y = hit.y
	if marks.size()==MAX_MARKS:
		marks.remove_at(0)
	marks.append(Vector4(at.x,y,at.z,0))
	remaining = BOLT_FRAMES
	bolt.position = at
	bolt.show()
	bolt.reset_physics_interpolation()
	# Local decoration never consumes the next weather decision. Both
	# views and a guest can reconstruct the same angles from the target.
	var rng := Random.new(hash(at))
	for i in 8:
		sparks.append(Spark.new(at,rng))
	for i in 4:
		var rise := int((1+3*rng.sample())*1024)
		mist.lightning(at,rise)
	angles.clear()
	for i in BOLT_FRAMES:
		angles.append(Vector2(int(50*rng.sample()),int(3599*rng.sample()))*0.1)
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
	# Only retain live clouds. When catching up, old draws still determine
	# which side of a vent the next cloud appears on.
	for tick in range(frame+1,next+1):
		for i in vents.size():
			var step := (tick+i*8)%PERIOD
			# The last active counter (15) is reset before contact testing.
			# 0x42b97c still draws X and Z on this and every odd step.
			if not vents[i].visible or (step>0 and step<FIRST_HOT):
				continue
			var x := int(50*random.sample())-25
			var z := int(50*random.sample())-25
			if step>0 and step%2==0:
				if next-tick>=Plume.LIFE:
					for draw in 5:
						random.draw()
					continue
				var point := vents[i].position+Vector3(x,0,z)*Grid.XZ
				plumes.append(Plume.new(vents[i],tick,point,random))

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

# 0x420b60, 0x4176a8 and 0x4177f6. A slow frame can contain several
# effects with the same source position. The race clock resets at green
# and leaves a negative POS remainder until it catches up.
func course_frame(elapsed: float, motion: float, delay: float, grid_end: float) -> int:
	var ms := elapsed*1000.0
	var ticks := roundf(ms)*0.036
	var pos := roundf(motion*1000.0)*0.036
	var delta := ticks-last_elapsed
	var loading := last_elapsed==0 and delay>0
	last_elapsed = ticks
	if delta<=1.00001 or absf(ms-roundf(ms))>0.00001 or replicated or (delta>10.8 and not loading):
		# Fixed physics may subdivide a Windows tick. Keep exact boundaries
		# and rebase on absolute time after a network correction.
		var target := (elapsed-delay)*Moving.FPS
		var next := floori(target+0.00001)
		effect_rest = target-next
		source_frame = floori(maxf(motion,grid_end)*Moving.FPS+0.00001)
		motion_rest = motion*Moving.FPS-source_frame
		last_motion = motion*Moving.FPS
		last_elapsed = elapsed*Moving.FPS
		return next
	effect_rest += 300*0.036 if loading else delta
	var due := maxi(0,ceili(effect_rest)-1)
	effect_rest -= due
	motion_rest += pos-last_motion
	last_motion = pos
	var steps := maxi(0,floori(motion_rest))
	source_frame += steps
	motion_rest -= steps
	return frame+due

func advance(car: Car, clock: float, sections: PackedInt32Array, motion := NAN, smoke := true) -> void:
	var next := floori(clock*Moving.FPS+0.00001)
	if next==frame:
		return
	var first := frame
	if not vents.is_empty():
		_smoke(next)
	frame = next
	if not bolt or next<first or not enabled:
		mist.advance(first,next,car.position,enabled,motion,smoke)
	if not bolt:
		return
	if not enabled or next<first:
		remaining = 0
		marks.clear()
		bolt.hide()
		sparks.clear()
		mesh.clear_surfaces()
		return
	# Live updates are usually one tick. Cover skipped render frames in
	# chronological order so the smoke keeps rising after the bolt fades.
	if next-first>mist.LONGEST:
		first = next-mist.LONGEST
		mist.clear()
		marks.clear()
	for tick in range(first,next):
		mist.advance(tick,tick+1,car.position,true,motion,smoke)
		for i in range(marks.size()-1,-1,-1):
			marks[i].w += 1
			if marks[i].w>=MARK_FRAMES:
				marks.remove_at(i)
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
				if Rain.active(0,slot) and int(random.sample()*200)==0:
					strike(impact_point(slot,int(random.sample()*4),random.sample(),random.sample()))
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
