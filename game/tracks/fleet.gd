extends RefCounted
## Optional local VQC1. Eleven groups of one shell and four steerable wheels.
const Car = preload("../drive/kiesel.gd")
const Level = preload("level.gd")
const NAMES := ["Coop","Banana","Evac","Enforcer","Redneck","School Bus","Monster","Bug","Smoke","Vegas","Ignition"]
# Relative acceleration, turbo, speed, grip. Last two are estimates.
const RATINGS := [
	Vector4(7,5,7,9),Vector4(6,10,10,5),Vector4(5,4,4,9),Vector4(7,10,8,6),
	Vector4(7,7,8,6),Vector4(8,5,7,7),Vector4(8,7,10,5),Vector4(8,8,6,8),
	Vector4(10,4,5,12),Vector4(9,8,9,8),Vector4(10,10,10,9)]
const ORDER := [5,6,7,8,0,1,2,3,4,9,10]
var handling := preload("handling.gd").new()
var selected_class := 0
var unlocked_class := 0
var rival_order := PackedByteArray()
var physical := false
var meshes: Array[ArrayMesh] = []
var offsets := PackedVector3Array()
var material := StandardMaterial3D.new()
const Rules = preload("../classic/rules.gd")
const Vehicle = preload("../classic/car_scene.gd")
var rules: Rules
var places := PackedInt32Array([10,7,5,3,2,1])
var names := PackedStringArray(NAMES)
var paints: Array[Material] = []
# Per view. Never edit the materials shared by the imported car scenes.
var lighting: ShaderMaterial
var car_atlas: Texture2D
var detailed_models := false
# Per fleet, independent of the current level material. Keep meshes[] as
# the authoritative source for handling, bounds, tyre contacts and ghosts.
const Wheels = preload("eigen_wheels.gd")
const Body = preload("eigen_body.gd")
const Wipers = preload("wipers.gd")
var detailed := {}
var tyre_bounds: Array[AABB] = []
var arch_hubs := {}
var rear_pairs := {}
var sounds: Array[AudioStreamWAV] = []
var engine_curves: Array[PackedByteArray] = []

static func valid_curve(curve: PackedByteArray) -> bool:
	if curve.size()!=800:
		return false
	for value in curve:
		if value>100:
			return false
	return true

func decode_motors(raw: PackedByteArray) -> bool:
	if raw.size()<4 or raw.slice(0,4).get_string_from_ascii()!="VQM1":
		return false
	var offset := 4
	var profiles: Array[PackedByteArray] = []
	var samples: Array[AudioStreamWAV] = []
	for i in 11:
		if offset+800>raw.size():
			return false
		var curve := raw.slice(offset,offset+800)
		if not valid_curve(curve):
			return false
		profiles.append(curve)
		offset += 800
		for mode in 2:
			if offset+8>raw.size():
				return false
			var size := raw.decode_u32(offset)
			var end := raw.decode_u32(offset+4)
			offset += 8
			if size<2 or size>65536 or end not in [size,size-1] or offset+size>raw.size():
				return false
			var sample := AudioStreamWAV.new()
			sample.format = AudioStreamWAV.FORMAT_8_BITS
			sample.mix_rate = 22050
			sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
			sample.loop_end = end
			sample.data = raw.slice(offset,offset+size)
			samples.append(sample)
			offset += size
	if offset!=raw.size():
		return false
	engine_curves = profiles
	sounds = samples
	return true

var return_curve := PackedByteArray()

func set_return_curve(samples: PackedByteArray) -> bool:
	if samples.size()!=201 or samples[0]!=0 or samples[200]!=199:
		return false
	for i in range(1,201):
		if samples[i]<samples[i-1]:
			return false
	return_curve = samples
	return true

func set_rival_grip(values: PackedFloat32Array) -> bool:
	if values.size()!=45:
		return false
	for i in values.size():
		if not is_finite(values[i]) or values[i]<(0.5 if i else 0.25) or values[i]>(2 if i else 3):
			return false
	handling.rival_grip = values
	return true

func set_pull(values: PackedInt32Array) -> bool:
	if values.size()!=44:
		return false
	for value in values:
		if value< -100 or value>100:
			return false
	handling.rival_pull = values
	return true

func set_order(entries: PackedByteArray) -> bool:
	if entries.size()!=40:
		return false
	for i in range(0,40,10):
		var row := entries.slice(i,i+10)
		row.sort()
		for j in 10:
			if row[j]!=j:
				return false
	rival_order = entries
	return true

func opponent(player: int, skill: int, position: int) -> int:
	if rival_order.is_empty():
		return ORDER[(ORDER.find(player)+position)%ORDER.size()]
	var index := 10*skill
	var id := rival_order[index+position-1]
	return rival_order[index+5] if id==player else id

# 0x41963c..0x419717. Use four regular picks in a split race.
# Both occupied models are skipped, even in the reserve list.
func split_grid(first: int, second: int, skill: int) -> Array[int]:
	var grid: Array[int] = [first,second]
	var table := rival_order.slice(10*skill,10*skill+10)
	if table.is_empty():
		table = PackedByteArray(ORDER)
	var reserve := 5
	for i in 4:
		var model := table[i]
		if model==first or model==second:
			while table[reserve]==first or table[reserve]==second:
				reserve += 1
			model = table[reserve]
			reserve += 1
		grid.append(model)
	return grid

func native_fleet() -> bool:
	rules = load("res://classic/rules.tres")
	if not rules or rules.car_scenes.size()!=11 or rules.surface_grip.size()!=10:
		return false
	# Keep renamed slots from earlier imports when adding the new scene.
	if rules.track_names.size()==Level.GERMANY and Level.course_count()>Level.GERMANY:
		rules.track_names.append(Rules.TRACK_NAMES[Level.GERMANY])
	if rules.track_names.size()!=Level.course_count():
		return false
	if not rules.return_curve.is_empty() and not set_return_curve(rules.return_curve):
		return false
	if not handling.set_rival_steering(rules.rival_steering):
		return false
	if not rules.rival_grip.is_empty() and not set_rival_grip(rules.rival_grip):
		return false
	if not rules.rival_pull.is_empty() and not set_pull(rules.rival_pull):
		return false
	if not rules.rival_order.is_empty() and not set_order(rules.rival_order):
		return false
	if not rules.rival_engine.is_empty() and not handling.set_rivals(rules.rival_engine):
		return false
	selected_class = rules.selected_class
	unlocked_class = rules.unlocked_class
	handling.bus_reference = rules.bus_reference
	handling.surfaces = rules.surface_grip
	if handling.surfaces[1]<=0:
		return false
	for i in 11:
		var template := rules.car_scenes[i].instantiate() as Vehicle
		if not template:
			return false
		var row := template.driving_row()
		if row.size() not in [19,28]:
			template.free()
			return false
		if not handling.add_steering(Vector3(template.steering_knee_kmh,template.steering_span_kmh,template.steering_delay)):
			template.free()
			return false
		handling.rows.append(row)
		handling.acceleration_scales.append(template.acceleration_scale)
		handling.speed_scales.append(template.speed_scale)
		handling.vehicle_gears.append(int(template.use_vehicle_gears))
		handling.shift_delays.append(clampi(template.shift_delay_ticks,0,180))
		names[i] = template.display_name
		engine_curves.append(template.engine_curve if valid_curve(template.engine_curve) else PackedByteArray())
		sounds.append(template.idle)
		sounds.append(template.revs)
		for title in ["Body","FrontLeft","FrontRight","RearLeft","RearRight"]:
			var part := template.get_node_or_null(title) as MeshInstance3D
			if not part or not part.mesh:
				template.free()
				return false
			# Bake edited local orientation and scale into the wheel/body meshes.
			var mesh := part.mesh as ArrayMesh
			if not mesh or not part.basis.is_equal_approx(Basis.IDENTITY):
				var arrays := part.mesh.surface_get_arrays(0)
				arrays[Mesh.ARRAY_VERTEX] = Transform3D(part.basis,Vector3.ZERO)*arrays[Mesh.ARRAY_VERTEX]
				mesh = ArrayMesh.new()
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			meshes.append(_tread_mesh(mesh,meshes.size()))
			offsets.append(part.position)
			paints.append(part.get_active_material(0))
		template.free()
	physical = true
	return true

func load_file() -> bool:
	if Level.native():
		return native_fleet()
	var path := Level.path(0).get_base_dir().path_join("cars.vqc")
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length() < 8 or file.get_buffer(4).get_string_from_ascii() != "VQC1" or file.get_32() != 2:
		return false
	physical = handling.load_file(path.get_base_dir().path_join("handling.vqh"))
	var motors := path.get_base_dir().path_join("motors.vqa")
	if FileAccess.file_exists(motors) and FileAccess.get_size(motors)<=1500000:
		decode_motors(FileAccess.get_file_as_bytes(motors))
	var steering := path.get_base_dir().path_join("steering.vqa")
	if physical and FileAccess.file_exists(steering):
		if FileAccess.get_size(steering) not in [132,140]:
			return false
		var params := FileAccess.get_file_as_bytes(steering).to_float32_array()
		if params.size() not in [33,35]:
			return false
		if params.size()==35 and not handling.set_rival_steering(Vector2(params[33],params[34])):
			return false
		for i in range(0,33,3):
			if not handling.add_steering(Vector3(params[i],params[i+1],params[i+2])):
				return false
	var curve := path.get_base_dir().path_join("return.vqa")
	if FileAccess.file_exists(curve):
		if FileAccess.get_size(curve)!=201 or not set_return_curve(FileAccess.get_file_as_bytes(curve)):
			return false
	var grip := path.get_base_dir().path_join("grip.vqa")
	if FileAccess.file_exists(grip):
		if FileAccess.get_size(grip)!=180 or not set_rival_grip(FileAccess.get_file_as_bytes(grip).to_float32_array()):
			return false
	var pull := path.get_base_dir().path_join("pull.vqa")
	if FileAccess.file_exists(pull):
		if FileAccess.get_size(pull)!=176 or not set_pull(FileAccess.get_file_as_bytes(pull).to_int32_array()):
			return false
	var classes := path.get_base_dir().path_join("class.vqa")
	if FileAccess.file_exists(classes) and FileAccess.get_size(classes)==2:
		var settings := FileAccess.get_file_as_bytes(classes)
		if settings.size()==2 and settings[0]<=settings[1] and settings[1]<=3:
			selected_class = settings[0]
			unlocked_class = settings[1]
	var scores := path.get_base_dir().path_join("places.vqa")
	if FileAccess.file_exists(scores):
		if FileAccess.get_size(scores)!=24:
			return false
		places = FileAccess.get_file_as_bytes(scores).to_int32_array()
	var grid := path.get_base_dir().path_join("order.vqa")
	if FileAccess.file_exists(grid):
		if FileAccess.get_size(grid)!=40 or not set_order(FileAccess.get_file_as_bytes(grid)):
			return false
	var engine := path.get_base_dir().path_join("rivals.vqa")
	if physical and FileAccess.file_exists(engine):
		if FileAccess.get_size(engine)!=100 or not handling.set_rivals(FileAccess.get_file_as_bytes(engine).to_float32_array()):
			return false
	const PIXELS := 1024*512*4
	for i in 55:
		if file.get_position()+16+PIXELS > file.get_length():
			return false
		var offset := Vector3(file.get_float(),file.get_float(),file.get_float())
		var count := file.get_32()
		if not offset.is_finite() or offset.length() > 10 or count < 1 or count > 512 \
				or file.get_position()+count*60+PIXELS > file.get_length():
			return false
		var vertices := PackedVector3Array()
		var uv := PackedVector2Array()
		for j in count*3:
			var v := Vector3(file.get_float(),file.get_float(),file.get_float())
			var tex := Vector2(file.get_float(),file.get_float())
			if not v.is_finite() or v.length() > 10 or not tex.is_finite():
				return false
			vertices.append(v)
			uv.append(tex)
		meshes.append(_tread_mesh(_mesh(vertices,uv),i))
		offsets.append(offset)
	if file.get_length()-file.get_position() != PIXELS:
		return false
	for i in NAMES.size():
		var stock := spec(i)
		if stock.wheelbase_m < 1 or stock.wheelbase_m > 6 or stock.width < 1 or stock.width > 4 \
				or stock.radius < 0.2 or stock.radius > 1 or stock.length < 2 or stock.length > 8:
			return false
	var image := Image.create_from_data(1024,512,false,Image.FORMAT_RGBA8,file.get_buffer(PIXELS))
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return true

# Windows places all five parts at the same pivot, five units above
# the road. Use the displayed map scale here, not the physics Y scale.
const HUB_HEIGHT := 5*0.045

# Artwork only, in 45 mm model units. The bus arches are 13 and 12
# units above the sill, while the five-sided tyres reach 14 units.
# Keep the original hub, collision volume and flattened pose.
const BODY_LIFT := [2,2,4,4,2,4,2,3,3,5,2]

# Tyres extend different distances below the common pivot. Seat
# each tread on the road and carry the shell by the
# mean axle correction. Keep the original mount for collision queries.
func visual_lift(index: int, ghost := false) -> float:
	if not physical:
		return 0.0
	if index%5:
		var bounds := meshes[index].get_aabb() if ghost else _tyre_bounds(index)
		return maxf(0,-bounds.position.y-HUB_HEIGHT)
	var lift := 0.0
	for j in 4:
		lift += visual_lift(index+j+1,ghost)*0.25
	return lift

func visual_mount(index: int, ghost := false) -> Vector3:
	var point := mount(index)
	point.y += visual_lift(index,ghost)
	if detailed_models and physical and not ghost and index%5!=0:
		var mate := index+1 if index%5 in [1,3] else index-1
		point.x = (point.x-mount(mate).x)*0.5
	if physical and index%5==0:
		point.y += BODY_LIFT[index/5]*0.045
	return point

func mount(index: int) -> Vector3:
	var base := index-index%5
	if not physical:
		return offsets[index]+Vector3.UP*spec(base/5).radius
	# 0x41d27c aligns the shell bottom. 0x41d393 and 0x41d39f use
	# only the two horizontal distances from each hub to the shell.
	var point := offsets[index]-offsets[base]
	point.y = HUB_HEIGHT
	if index==base:
		point.y -= meshes[base].get_aabb().position.y
	return point

# Keep the obstacle footprint in the same frame as the visible parts.
func footprint(i: int) -> AABB:
	var base := i*5
	var box := meshes[base].get_aabb()
	box.position += mount(base)
	for j in range(base+1,base+5):
		var wheel := meshes[j].get_aabb()
		wheel.position += mount(j)
		box = box.merge(wheel)
	return box

# The two lever arms use the longitudinal wheel positions relative to the body.
func steering_length(i: int) -> float:
	var n := i*5
	var front := absf(offsets[n+1].z-offsets[n].z)
	var rear := absf(offsets[n+3].z-offsets[n].z)
	return maxf(0.1,(1.5*front+2.0*rear)*(0.04596/0.045))

# Same solo driver calibration for the circuits and the streamed city.
func configure_driver(car: Car, slot: int) -> void:
	handling.slot = slot
	handling.steering_length = steering_length(slot)
	handling.prepare(1)
	handling.select_class(2)
	car.handling = handling
	# The tyre model already applies grip. At a sharp crest the
	# chassis can rest on both road faces between the axles.
	# Keep their normal support without a second friction brake.
	car.physics_material_override = PhysicsMaterial.new()
	car.physics_material_override.friction = 0.0
	car.systems.classic_turbo = Car.Systems.Turbo.new()
	car.systems.refill_rate = handling.refill_rate()

func spec(i: int) -> Dictionary:
	var n := i*5
	var width := (offsets[n+2].x-offsets[n+1].x+offsets[n+4].x-offsets[n+3].x)*0.5
	var base := (offsets[n+3].z+offsets[n+4].z-offsets[n+1].z-offsets[n+2].z)*0.5
	var length := meshes[n].get_aabb().size.z
	var radius := 0.0
	for j in 4:
		radius += meshes[n+j+1].get_aabb().size.y*0.125
	var mass := clampf(length*width*165,760,2700)
	if physical:
		mass = handling.rows[i][1]
	return {"name":names[i],"id":"I%d" % i,"drive":"AWD","wheelbase_m":base,"width":width,
		"length":length,"kg":mass,"kw":mass*0.1,"radius":radius,"ratings":RATINGS[i]}

# Repair only the measured seams in the stock, unindexed wheel meshes.
# Never write back into the shared scene resource or change the tyre bounds.
func _tread_mesh(mesh: ArrayMesh, index: int) -> ArrayMesh:
	if index not in [6,8,31,32] or mesh.get_surface_count()!=1 or mesh.surface_get_array_index_len(0):
		return mesh
	var banana := index<10
	if mesh.surface_get_array_len(0)!=(54 if banana else 60):
		return mesh
	var arrays := mesh.surface_get_arrays(0)
	var xyz: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var low := mesh.get_aabb().position.y
	if banana:
		# Two triangles between the bottom edges of the adjacent tread strips.
		for i in [12,13,20,21]:
			if absf(xyz[i].y-low)>0.001:
				return mesh
		for i in [21,20,13,12,21,13]:
			xyz.append(xyz[i])
			uv.append(uv[i])
	else:
		# Monster's lower strip ends one map unit above the two sidewalls.
		var changed := false
		for i in range(24,30):
			for j in [12,13]:
				if (xyz[i]-xyz[j]).is_equal_approx(Vector3.UP*0.045):
					xyz[i] = xyz[j]
					changed = true
		if not changed:
			return mesh
	return _mesh(xyz,uv)

func _mesh(vertices: PackedVector3Array, uv: PackedVector2Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

# Each of Smoke's rear wheel groups contains two tyres. Split their meshes
# at the gap and keep both hubs on a shared suspension.
func _tandem_parts(i: int) -> Array[Dictionary]:
	var parts: Array[Dictionary] = []
	var arrays := meshes[i].surface_get_arrays(0)
	var xyz: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var center := meshes[i].get_aabb().get_center().z
	for side in [-1,1]:
		var vertices := PackedVector3Array()
		var uv := PackedVector2Array()
		for j in range(0,xyz.size(),3):
			if side*((xyz[j].z+xyz[j+1].z+xyz[j+2].z)/3-center) > 0:
				vertices.append_array(xyz.slice(j,j+3))
				uv.append_array(coords.slice(j,j+3))
		if vertices.is_empty():
			continue
		var bounds := AABB(vertices[0],Vector3.ZERO)
		for v in vertices:
			bounds = bounds.expand(v)
		var axle := bounds.get_center().z
		for j in vertices.size():
			vertices[j].z -= axle
		parts.append({vertices=vertices,uv=uv,axle=axle})
	return parts

# The showroom uses the same detailed bodies and wheels before a race
# has a terrain material to bind to.
func prepare_details() -> void:
	detailed_models = true
	var stock := (material if paints.is_empty() else paints[0]) as StandardMaterial3D
	car_atlas = stock.albedo_texture if stock else null

# Split views can share immutable geometry, never lighting or handling.
# Compare the actual parts too: edited transforms can bake new meshes
# even when the two fleets reference the same packed vehicle scenes.
func share_details(source) -> void:
	if not detailed_models or not source.detailed_models or not physical or not source.physical:
		return
	if not rules or not source.rules or rules.car_scenes!=source.rules.car_scenes:
		return
	if meshes!=source.meshes or offsets!=source.offsets:
		return
	detailed = source.detailed
	arch_hubs = source.arch_hubs
	rear_pairs = source.rear_pairs
	tyre_bounds = source.tyre_bounds

func bind_lighting(paint: ShaderMaterial) -> void:
	lighting = paint
	prepare_details()
	lighting.set_shader_parameter("car_atlas",car_atlas)

func _paint(part: MeshInstance3D, source: Material) -> void:
	var stock := source as StandardMaterial3D
	if not lighting or not stock or (stock.albedo_texture and stock.albedo_texture!=car_atlas):
		part.material_override = source
		return
	part.material_override = lighting
	part.set_instance_shader_parameter("vehicle",true)
	part.set_instance_shader_parameter("paint_colour",stock.albedo_color)
	part.set_instance_shader_parameter("paint_texture",stock.albedo_texture!=null)

func _rear_pair(i: int) -> Array:
	if not rear_pairs.has(i):
		var pair := []
		for part in _tandem_parts(i):
			var box := AABB(part.vertices[0],Vector3.ZERO)
			for v in part.vertices:
				box = box.expand(v)
			pair.append({mesh=Wheels.build(box,8,-1 if i==43 else 1),axle=part.axle})
		rear_pairs[i] = pair
	return rear_pairs[i]

func visual_mesh(i: int) -> ArrayMesh:
	if not detailed_models:
		return meshes[i]
	if detailed.has(i):
		return detailed[i]
	if i%5==0:
		var hubs := PackedVector4Array()
		var front_edges := Vector2.ZERO
		for j in range(i+1,i+5):
			var mount_point := visual_mount(j)-visual_mount(i)
			if j in [43,44]:
				for part in _rear_pair(j):
					var centre := mount_point+Vector3.BACK*float(part.axle)
					hubs.append(Vector4(centre.x,centre.y,centre.z,-meshes[j].get_aabb().position.y))
			else:
				var tyre := _tyre_bounds(j)
				hubs.append(Vector4(mount_point.x,mount_point.y,mount_point.z,-tyre.position.y))
				if j<=i+2:
					# Some tyre centres are offset from the steering pivot.
					front_edges[j-i-1] = tyre.size.x*0.5+signf(mount_point.x)*tyre.get_center().x
		detailed[i] = Body.build(meshes[i],i/5,hubs,front_edges)
		# Daytime lamps first appear at green. Build the mesh's cached ray
		# index with the car, so six shells never need indexing on that frame.
		detailed[i].generate_triangle_mesh()
		if physical and detailed[i]!=meshes[i]:
			arch_hubs[i] = hubs
	elif i in [43,44]:
		# The stationary showroom uses a single wheel group per side.
		var group := ArrayMesh.new()
		for part in _rear_pair(i):
			var arrays: Array = part.mesh.surface_get_arrays(0)
			arrays[Mesh.ARRAY_VERTEX] = Transform3D(Basis.IDENTITY,Vector3.BACK*part.axle)*arrays[Mesh.ARRAY_VERTEX]
			group.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		detailed[i] = group
	else:
		detailed[i] = Wheels.build(_tyre_bounds(i),i/5,-1 if i%5 in [1,3] else 1)
	return detailed[i]

func tandem(i: int) -> Node3D:
	var pivot := Node3D.new()
	for part in (_rear_pair(i) if lighting else _tandem_parts(i)):
		var tyre := MeshInstance3D.new()
		tyre.mesh = part.mesh if lighting else _mesh(part.vertices,part.uv)
		_paint(tyre,material if paints.is_empty() else paints[i])
		if lighting:
			tyre.set_instance_shader_parameter("tyre",true)
		tyre.position.z = part.axle
		pivot.add_child(tyre)
	return pivot

# Pair only the visible tyres on the same axle. Use the larger radius
# and the wider of the two steering-safe treads, leaving physics intact.
func _tyre_bounds(i: int) -> AABB:
	if not detailed_models or not physical or i%5==0:
		return meshes[i].get_aabb()
	# The same immutable wheel dimensions drive the arches, tread and
	# suspension at every physics tick. Compute them once per fleet.
	if tyre_bounds.is_empty():
		tyre_bounds.resize(meshes.size())
	if tyre_bounds[i].size.x>0:
		return tyre_bounds[i]
	var left := i if i%5 in [1,3] else i-1
	var right := left+1
	var centre := (meshes[left].get_aabb().get_center().x-meshes[right].get_aabb().get_center().x)*0.5
	if i==right:
		centre = -centre
	var front := left%5==1
	var radius := 0.0
	var half := 0.0
	if i in [31,32,33,34]:
		# Monster already uses the same front tyre on all four hubs.
		var tyre := meshes[31].get_aabb()
		radius = -tyre.position.y
		half = minf(tyre.size.x*.5,radius*.60-absf(tyre.get_center().x))
	else:
		for j in range(left,left+2):
			var tyre := meshes[j].get_aabb()
			var width := tyre.size.x*.5
			if front:
				width = minf(width,-tyre.position.y*.60-absf(tyre.get_center().x))
			half = maxf(half,width)
			radius = maxf(radius,-tyre.position.y)
		if front:
			# Move an off-centre tread only as far as necessary for full lock.
			var margin := radius*.60-half
			centre = clampf(centre,-margin,margin)
	tyre_bounds[i] = AABB(Vector3(centre-half,-radius,-radius),Vector3(half,radius,radius)*2)
	return tyre_bounds[i]

# X centre relative to the hub and half of the tread width.
func tread(i: int) -> Vector2:
	var bounds := _tyre_bounds(i)
	return Vector2(bounds.get_center().x,bounds.size.x*0.5)

# Contact points of the visible tyres in the vehicle's local frame.
# Smoke has two rear tyres on each side in a single mesh.
func tread_points(slot: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	if not physical:
		return points
	for i in range(5*slot+1,5*slot+5):
		var foot := mount(i).slide(Vector3.UP)
		if slot==8 and i%5>=3:
			for part in _tandem_parts(i):
				points.append(foot+Vector3.BACK*part.axle)
		else:
			points.append(foot)
	return points

# Cache the top tyre corners in the shell's rest frame. The bus and
# Vegas have low, flat arch roofs, measured in model units above the sill.
const ARCH_HEIGHTS := {5: Vector2(13,12),9: Vector2(8,10)}

func _wheel_tops(base: int, heights: Vector2) -> PackedVector4Array:
	var tops := PackedVector4Array()
	for i in range(1,5):
		var roof := meshes[base].get_aabb().position.y+0.045*(heights.x if i<=2 else heights.y)
		var offset := visual_mount(base+i)-visual_mount(base)
		var vertices: PackedVector3Array = meshes[base+i].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var top := meshes[base+i].get_aabb().end.y
		for point in vertices:
			if is_equal_approx(point.y,top):
				var corner := point+offset
				var sample := Vector4(corner.x,corner.y,corner.z,roof)
				if not tops.has(sample):
					tops.append(sample)
	return tops

func part(i: int, ghost := false) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = meshes[i] if ghost else visual_mesh(i)
	if i%5==0:
		preload("nitro.gd").attach(mesh,i/5)
		if lighting and not ghost and arch_hubs.has(i):
			mesh.set_meta("arch_hubs",arch_hubs[i])
		elif physical and ARCH_HEIGHTS.has(i/5):
			mesh.set_meta("wheel_tops",_wheel_tops(i,ARCH_HEIGHTS[i/5]))
	_paint(mesh,material if paints.is_empty() else paints[i])
	if lighting and i%5!=0:
		mesh.set_instance_shader_parameter("tyre",true)
	if lighting and mesh.has_meta("stacks"):
		for pipe: MeshInstance3D in mesh.get_children():
			_paint(pipe,pipe.material_override)
	if lighting and not ghost and i%5==0 and mesh.mesh!=meshes[i]:
		Wipers.attach(mesh,i/5)
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mesh

func body(car: Car, i: int) -> void:
	var n := i*5
	if lighting and physical:
		car.set_meta("wheel_roll",Wheels.Roll.new())
	car.set_meta("tread_points",tread_points(i))
	car.shell = part(n)
	car.add_child(car.shell)
	var mount := visual_mount(n)
	if lighting:
		car.shell.set_meta("base_mount",mount)
	car.shell.position = mount-Vector3.UP*car.height
	for j in 4:
		var wheel := car.wheels[j]
		var rim := tandem(n+j+1) if i == 8 and j >= 2 else part(n+j+1)
		# Smoke's tandem group shares the same strip at both hubs.
		wheel.set_meta("tread",tread(n+j+1))
		wheel.add_child(rim)
		car.rims.append(rim)
		var offset := visual_mount(n+j+1)
		rim.position.y = offset.y-car.height-wheel.position.y if physical else car.sag-car.travel
		# Keep physical probes at the original mounts.
		wheel.position.x = mount(n+j+1).x
		rim.position.x = offset.x-wheel.position.x
		wheel.position.z = offset.z
