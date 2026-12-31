extends Node3D
## Data-only VQT1–7 sidecar. No ResourceLoader access to external files.
const Moving = preload("moving.gd")
var actors: Array[Moving] = []
var clock := 0.0
var course_index := -1
var surfaces := PackedByteArray()
const Circuit = preload("../drive/circuit.gd")
const GERMANY := 7
# Keep the menu index stable. The previous village ghosts would turn
# onto the motorway before the new bends and skip the last part of the lap.
const GERMANY_LAYOUT := "HARZBOGEN"
const FILES := ["canada","usa","carib","brazil","austria","iceland","japan","germany"]
const TITLES := ["Kanada","USA","Karibik","Brasilien","Österreich","Island","Japan","Deutschland"]
const AI_MARKERS := [-21,79,90,97]
var paint := ShaderMaterial.new()
const SurfaceGrid = preload("surface_grid.gd")
@export var use_surface_grid := true
var surface_grid: SurfaceGrid
var original_return_heading := true
var reflected := false
const Layers = preload("layers.gd")
var layers: Layers
var shade: ShaderMaterial
var texture_frame := -1
var points := PackedVector3Array()
var angles := PackedFloat32Array()
var lips := PackedVector3Array()
var volcano_crossing := false
# Side ramps outside the racing line have no pair of navigation gates.
var ski_lip := Vector3.INF
var ski_direction := Vector3.ZERO
var landings := PackedVector3Array()
var directions := PackedFloat32Array()
var route := PackedVector3Array()
var sources := PackedVector3Array()
var source_types := PackedInt32Array()
var guardrails := preload("rails.gd").new()
var debug_rails: MeshInstance3D
var debug_footprint: MeshInstance3D
var road := PackedVector3Array()
var rounded_roads := false
const Harbour = preload("tokyo_harbour.gd")
var harbour: Harbour
var original_start := Vector3.INF
var sectors := PackedInt32Array()
var centers := PackedVector3Array()
var retry_x := -0.9
# Query-only layers. Neither the chassis nor wheel rays touch this geometry.
const DECK := 8
const ROCK := 16
const CROSSING := 32
@export_storage var contact_ids := PackedInt32Array()
@export_storage var recovery_ids := PackedInt32Array()
@export_storage var recovery_angles := PackedFloat32Array()
## PLC camera heights, first the main route, then each alternate road.
@export var camera_codes := PackedByteArray()
@export var sign_codes := PackedByteArray()
@export var decisions := PackedInt32Array()
@export var speed_zones := PackedInt32Array()
var _indexed_zones := PackedInt32Array()
var _zone_limits: Dictionary[int,int] = {}
@export var preferences := PackedFloat32Array()
@export_storage var forks := PackedInt32Array()
@export var side_route := PackedVector3Array()
@export var lookahead := PackedInt32Array()
@export var driving_profiles := PackedFloat32Array()
@export_storage var gate_edges := PackedVector3Array()
@export_storage var gate_heights := PackedInt32Array()
@export_storage var gate_mid_heights := PackedInt32Array()
@export_storage var gate_splits := PackedByteArray()

static var source_folder := ""

# Generated courses append pairs and the editor can change single entries
# without invoking a setter. Compare packed data before using the index.
func speed_limit(section: int) -> int:
	if _indexed_zones!=speed_zones:
		_indexed_zones = speed_zones.duplicate()
		_zone_limits.clear()
		for i in range(0,speed_zones.size()-1,2):
			# Keep the first match, including signed slots on a side road.
			if not _zone_limits.has(speed_zones[i]):
				_zone_limits[speed_zones[i]] = speed_zones[i+1]
	return _zone_limits.get(section & ~1,0)

# Cache only the programs. Textures, uniforms and scenes belong to each
# view. Classic needs just the shared atlas program and the German swatches.
const TERRAIN = preload("terrain.gdshader")
const CLASSIC_TERRAIN = preload("classic_terrain.gdshader")
static var _programs: Dictionary[int,Shader] = {}

func select_terrain(index: int, classic: bool, night: bool) -> void:
	if paint.shader==TERRAIN:
		paint.shader = terrain_program(index,classic,night)

static func terrain_program(index: int, classic: bool, night: bool) -> Shader:
	if classic and index!=GERMANY:
		return CLASSIC_TERRAIN
	# Time of day is fixed for the race. Let the driver discard the other
	# lighting path at compile time, including on the very first draw.
	var key := -1 if classic else index + (FILES.size() if night else 0)
	if not _programs.has(key):
		var shader := Shader.new()
		var source := CLASSIC_TERRAIN if classic else TERRAIN
		var lighting := "" if classic else "#define VQ_NIGHT %s\n" % ("true" if night else "false")
		shader.code = "#define VQ_SINGLE\n#define %s\n" % FILES[index].to_upper()+lighting+source.code
		_programs[key] = shader
	return _programs[key]

static func native() -> bool:
	return ResourceLoader.exists("res://classic/rules.tres")

# The raw Windows archive and earlier local conversions contain seven tracks.
static func course_count() -> int:
	return FILES.size() if native() and ResourceLoader.exists(path(GERMANY)) else GERMANY

# The PAN tables, cube and particle colours form a matching set. Use the
# daylight palette on the generated course, without importing overlay faces.
static func palette_course(index: int) -> int:
	return 0 if index==GERMANY else index

static func path(index: int) -> String:
	if source_folder:
		return source_folder.path_join(FILES[index]+".vqt")
	if native():
		return "res://levels/"+FILES[index]+".tscn"
	var folder := OS.get_executable_path().get_base_dir().path_join("strecken")
	if not FileAccess.file_exists("res://project.binary"):
		folder = ProjectSettings.globalize_path("res://../build/strecken").simplify_path()
	return folder.path_join(FILES[index]+".vqt")

static func first() -> int:
	for i in FILES.size():
		if (native() and ResourceLoader.exists(path(i))) or FileAccess.file_exists(path(i)):
			return i
	return -1

func _vertices(file: FileAccess, triangles: int) -> PackedVector3Array:
	var xyz := file.get_buffer(36*triangles).to_float32_array()
	var vertices := PackedVector3Array()
	vertices.resize(triangles*3)
	for i in vertices.size():
		var v := Vector3(xyz[3*i],xyz[3*i+1],xyz[3*i+2])
		if not v.is_finite() or v.length_squared() > 1e8:
			return PackedVector3Array()
		vertices[i] = v
	return vertices

func nearest_frame(at: Vector3) -> Transform3D:
	var closest := 0
	var distance := INF
	for i in points.size():
		var d := points[i].distance_squared_to(at)
		if d < distance:
			distance = d
			closest = i
	return Transform3D(Basis(Vector3.UP,angles[closest]),points[closest])

func read_navigation(pathname: String) -> bool:
	if not FileAccess.file_exists(pathname):
		return true
	var file := FileAccess.open(pathname,FileAccess.READ)
	if not file or file.get_length()<168 or file.get_length()>65536:
		return false
	var version := file.get_buffer(4).get_string_from_ascii()
	if version not in ["VQI1","VQI2","VQI3","VQI4"] or file.get_32()!=route.size():
		return false
	var count := file.get_32()
	if count<1 or count>16:
		return false
	decisions = file.get_buffer(48).to_int32_array()
	speed_zones = file.get_buffer(64).to_int32_array()
	preferences = file.get_buffer(44).to_float32_array()
	for value in preferences:
		if not is_finite(value) or value<0 or value>1:
			return false
	var last := 0
	for k in count:
		if file.get_position()+12>file.get_length():
			return false
		var first := file.get_32()
		var end := file.get_32()
		var n := file.get_32()
		if first<last or end>=route.size() or n<1 or first+n>=end or file.get_position()+12*n>file.get_length():
			return false
		forks.append_array([first,end,side_route.size(),n])
		for j in n:
			var p := Vector3(file.get_float(),file.get_float(),file.get_float())
			if not p.is_finite() or p.length_squared()>1e8:
				return false
			side_route.append(p)
		last = end
	if version!="VQI1":
		var stride := 12 if version=="VQI2" else (21 if version=="VQI3" else 22)
		var total := route.size()+side_route.size()
		if file.get_position()+420+stride*total!=file.get_length():
			return false
		lookahead = file.get_buffer(24).to_int32_array()
		var previous := 0
		for step in lookahead:
			if step<=previous or step>24:
				return false
			previous = step
		driving_profiles = file.get_buffer(396).to_float32_array()
		for value in driving_profiles:
			if not is_finite(value) or value<0 or value>10:
				return false
		for j in total:
			var x := file.get_float()
			var z := file.get_float()
			var surface := file.get_float()
			var edge := Vector3(x,surface,z)
			if not edge.is_finite() or Vector2(x,z).length_squared()>800:
				return false
			if surface!=floorf(surface) or surface< -128 or surface>127:
				return false
			if (surface<0 or surface>9) and int(surface) not in AI_MARKERS:
				return false
			gate_edges.append(edge)
			if version!="VQI2":
				var height := file.get_buffer(4).decode_s32(0)
				var middle := file.get_buffer(4).decode_s32(0)
				var split := file.get_8()
				if absi(height)>1500000 or absi(middle)>1500000 or split>2:
					return false
				gate_heights.append(height)
				gate_mid_heights.append(middle)
				gate_splits.append(split)
		if version=="VQI4":
			sign_codes = file.get_buffer(total)
	return file.get_position()==file.get_length()

func build(index: int, mirror := false) -> bool:
	var file := FileAccess.open(path(index),FileAccess.READ)
	if not file or file.get_length() < 28:
		return false
	var version := file.get_buffer(4).get_string_from_ascii()
	if version not in ["VQT1","VQT2","VQT3","VQT4","VQT5","VQT6","VQT7"]:
		return false
	var rows := file.get_32()
	var faces := file.get_32()
	var ground := file.get_32()
	var walls := file.get_32()
	var gates := file.get_32()
	var jumps := file.get_32()
	if rows < 1 or rows > 5 or faces < 1 or faces > 50000 or ground < 1 or ground > faces \
			or walls > 6*ground or gates < 1 or gates > 2048 or jumps > 32:
		return false
	var pixels := rows*1024*256*4
	var end := 28+gates*16+jumps*28+faces*60+(ground+walls)*36+pixels
	if (version == "VQT1" and file.get_length() != end) or file.get_length() < end or file.get_length() > end+4194304:
		return false
	for i in gates:
		var point := Vector3(file.get_float(),file.get_float(),file.get_float())
		var yaw := file.get_float()
		if not point.is_finite() or point.length_squared() > 1e8 or not is_finite(yaw):
			return false
		points.append(point)
		angles.append(yaw)
	for i in jumps:
		var lip := Vector3(file.get_float(),file.get_float(),file.get_float())
		var landing := Vector3(file.get_float(),file.get_float(),file.get_float())
		var yaw := file.get_float()
		if not lip.is_finite() or not landing.is_finite() or not is_finite(yaw) \
				or lip.length_squared() > 1e8 or lip.distance_to(landing) > 90:
			return false
		lips.append(lip)
		landings.append(landing)
		directions.append(yaw)
	var vertices := _vertices(file,faces)
	var uv := file.get_buffer(24*faces).to_float32_array()
	road = _vertices(file,ground)
	var rails := _vertices(file,walls)
	if vertices.is_empty() or road.is_empty() or rails.size() != walls*3:
		return false
	var coords := PackedVector2Array()
	if source_folder or DisplayServer.get_name() != "headless":
		coords.resize(vertices.size())
		for i in coords.size():
			coords[i] = Vector2(uv[2*i],uv[2*i+1])
			if not coords[i].is_finite():
				return false
		paint.shader = preload("terrain.gdshader")
		if source_folder:
			paint.set_shader_parameter("atlas",load("res://assets/"+FILES[index]+".png"))
		else:
			var atlas := Image.create_from_data(1024,256*rows,false,Image.FORMAT_RGBA8,file.get_buffer(pixels))
			paint.set_shader_parameter("atlas",ImageTexture.create_from_image(atlas))
	file.seek(end)
	if version != "VQT1":
		if file.get_length() < end+ground+4:
			return false
		surfaces = file.get_buffer(ground)
		var count := file.get_32()
		if count > 512:
			return false
		var cursor := 0
		for i in count:
			var actor := Moving.new()
			cursor = actor.read(file,vertices,coords,paint,cursor,uv)
			if cursor < 0:
				actor.free()
				return false
			actors.append(actor)
			add_child(actor)
		if version in ["VQT3","VQT4","VQT5","VQT6","VQT7"]:
			var n := file.get_32()
			var effects := file.get_32()
			var contact_bytes := faces*4 if version in ["VQT6","VQT7"] else 0
			var extra := 12*n+2*ground if version=="VQT4" else 0
			if version in ["VQT5","VQT6","VQT7"]:
				extra = file.get_length()-file.get_position()-12*n-16*effects-contact_bytes
				if extra < 4+18*n+2*ground:
					return false
			if n < 1 or n > 2048 or effects > 512 or file.get_position()+12*n+16*effects+extra+contact_bytes != file.get_length():
				return false
			for i in n+effects:
				if i >= n:
					source_types.append(file.get_32())
				var v := Vector3(file.get_float(),file.get_float(),file.get_float())
				if not v.is_finite() or v.length() > 10000:
					return false
				if i < n:
					route.append(v)
				else:
					sources.append(v)
			if version in ["VQT4","VQT5","VQT6","VQT7"]:
				var total := n
				if version in ["VQT5","VQT6","VQT7"]:
					total = file.get_32()
					var stride := 19 if version=="VQT7" else 18
					if total < n or total > 2048 or extra != 4+stride*total+2*ground:
						return false
				for i in total:
					var v := Vector3(file.get_float(),file.get_float(),file.get_float())
					if not v.is_finite() or v.length() > 10000:
						return false
					centers.append(v)
				if version in ["VQT5","VQT6","VQT7"]:
					for i in total:
						var target := file.get_16()
						var yaw := file.get_float()
						if target >= total or not is_finite(yaw):
							return false
						recovery_ids.append(target)
						recovery_angles.append(yaw)
				for i in ground:
					var id := file.get_16()
					if id != 65535 and id >= total:
						return false
					sectors.append(-1 if id==65535 else id)
				if version in ["VQT6","VQT7"]:
					contact_ids = file.get_buffer(contact_bytes).to_int32_array()
				if version=="VQT7":
					camera_codes = file.get_buffer(total)
					for code in camera_codes:
						if code>20:
							return false
		if file.get_position() != file.get_length():
			return false
	if not read_navigation(path(index).get_basename()+".vqi"):
		return false
	if mirror:
		reflect_layout()
		for array: PackedVector3Array in [vertices,rails]:
			for i in array.size():
				array[i].x *= -1
	if not source_folder and not flight_shapes(vertices):
		return false
	var patches := {}
	var sector_ids := {}
	for i in ground:
		var code := int(surfaces[i])%10 if surfaces.size() else 0
		if not patches.has(code):
			patches[code] = PackedVector3Array()
			sector_ids[code] = PackedInt32Array()
		if sectors.size():
			sector_ids[code].append(sectors[i])
		patches[code].append_array(road.slice(i*3,i*3+3))
	for code in patches:
		var body := Circuit.collision(self,"Tarmac",patches[code],1,true)
		body.set_meta("surface_code",code)
		if sectors.size():
			body.set_meta("sectors",sector_ids[code])
	if walls:
		Circuit.collision(self,"Bande",rails,4)
		guardrails.configure(rails)
	if coords.is_empty():
		return true
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = coords
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var terrain := MeshInstance3D.new()
	terrain.name = "Terrain"
	terrain.mesh = mesh
	terrain.material_override = paint
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain)
	return true

func setup_surfaces(index: int, eigen := false) -> void:
	if not use_surface_grid:
		return
	if native():
		var file: String = "res://geometry/"+FILES[index]+"_surface.res"
		if ResourceLoader.exists(file):
			surface_grid = load(file) as SurfaceGrid
	else:
		var file := path(index).get_basename()+".vqh"
		if FileAccess.file_exists(file):
			var grid := SurfaceGrid.new()
			if grid.read(file):
				surface_grid = grid
			else:
				push_warning("Ungültiges Fahrbahnraster "+file)

	if surface_grid:
		if index==GERMANY:
			# The generated section table already contains the bridge and forks.
			surface_grid = surface_grid.duplicate() as SurfaceGrid
			return
		if eigen and FILES[index]=="brazil":
			# The three wet spans use 6 between upper roads (11). Keep
			# the wet surface digit but continue the upper deck across
			# the spray: 110 is a drop, 80 remains a solid rock wall.
			# Never modify the cached grid shared with Classic.
			surface_grid = surface_grid.duplicate() as SurfaceGrid
			var strips := surface_grid.strips.duplicate()
			for i in range(5,strips.size(),SurfaceGrid.STRIDE):
				if strips[i]==6:
					strips[i] = 16
			surface_grid.strips = strips
		_upgrade_section_table()
		guardrails.complete(road,surface_grid,reflected)

# Earlier VQR1 imports assigned the shared fork to the positive column
# and wrapped at the last unique section instead of the last table slot.
func _upgrade_section_table() -> void:
	var n := route.size()
	if not surface_grid.slot_count or n<3:
		return
	if surface_grid.slot_count>n and recovery_ids.size()>=n and recovery_ids[n-3]==n-1:
		recovery_ids[n-3] = n-2
	var entrances := {}
	for i in range(0,forks.size(),4):
		entrances[forks[i]+1] = true
	var slots := surface_grid.slots
	for j in slots.size():
		if entrances.has(slots[j]):
			slots[j] = -slots[j]
	surface_grid.slots = slots

func show_rails(enabled: bool, view: Transform3D, over_gap := false) -> void:
	if not OS.is_debug_build():
		return
	if enabled and not debug_rails:
		debug_rails = guardrails.overlay(surface_grid,reflected)
		if debug_rails:
			add_child(debug_rails)
	if debug_rails:
		debug_rails.visible = enabled
		debug_rails.transform = view
		if not guardrails.guides.is_empty():
			debug_rails.get_node("Guides").visible = over_gap
		if debug_footprint:
			debug_footprint.visible = false

func show_footprint(at: Vector3, yaw: float, corners: PackedVector3Array, kmh: float) -> void:
	if not OS.is_debug_build() or not debug_rails or not debug_rails.visible or corners.size()!=4:
		return
	if not debug_footprint:
		debug_footprint = guardrails.footprint()
		debug_rails.add_child(debug_footprint)
	var axes := Basis(Vector3.UP,yaw)
	var reach := 1+kmh/220
	var size := (corners[1]-corners[3])*(0.5*reach)
	var center := (corners[1]+corners[3])*(0.5*reach)
	debug_footprint.transform = Transform3D(axes.scaled_local(Vector3(size.x,1,size.z)),at+axes*center)
	debug_footprint.visible = true

func setup_layers(index: int, eigen := false) -> void:
	var models: Array[MeshInstance3D] = []
	for child in get_children():
		if child is MeshInstance3D and child.material_override==paint:
			models.append(child)
			break
	if models.is_empty():
		return
	if native():
		var file: String = "res://geometry/"+FILES[palette_course(index)]+"_layers.res"
		if ResourceLoader.exists(file):
			layers = load(file) as Layers
	else:
		var file := path(index).get_basename()+".vqs"
		if FileAccess.file_exists(file):
			layers = Layers.new()
			if not layers.read(file):
				layers = null
	if not layers:
		return
	if index==GERMANY:
		shade = layers.palette()
		return
	for actor in actors:
		models.append(actor.get_child(0) as MeshInstance3D if actor.get_child_count() else null)
	shade = layers.apply(models,paint,reflected,index,eigen)
	if not shade:
		push_warning("Schattierung passt nicht zur Streckengeometrie")
		return
	update_layers()

func update_layers() -> void:
	if not shade or course_index==GERMANY:
		return
	shade.set_shader_parameter("elevation",paint.get_shader_parameter("elevation"))
	var frame := layers.frame_at(clock)
	if frame!=texture_frame and layers.frames.get_height()>1:
		texture_frame = frame
		paint.set_shader_parameter("frame",frame)
		shade.set_shader_parameter("frame",frame)

func flight_shapes(vertices: PackedVector3Array) -> bool:
	if contact_ids.is_empty():
		return true
	if vertices.size()!=contact_ids.size()*3:
		return false
	var groups := {}
	var ski_faces := PackedVector3Array()
	for i in contact_ids.size():
		var code := contact_ids[i]&255
		var section := (contact_ids[i]>>8)-1
		if section < -1 or section>=centers.size():
			return false
		if code==0:
			continue
		if code==19:
			ski_faces.append_array(vertices.slice(i*3,i*3+3))
		if code>=10 and code<30:
			code -= code%10
		elif code not in [80,90,110,131]:
			return false
		if not groups.has(code):
			groups[code] = PackedVector3Array()
		groups[code].append_array(vertices.slice(i*3,i*3+3))
	guardrails.bridge_edges(groups)
	# The ski jump in Yodel Peaks is a type 8 side road. Find the
	# exposed end of its upper snow strip, including in mirrored scenes.
	for i in range(0,ski_faces.size(),3):
		for j in 3:
			var a := ski_faces[i+j]
			var b := ski_faces[i+(j+1)%3]
			if guardrails.open_above(a,b) and a!=b:
				ski_lip = (a+b)*0.5
				ski_direction = (b-a).cross(Vector3.UP).normalized()
				if ski_direction.dot(ski_faces[i+(j+2)%3]-a)>0:
					ski_direction = -ski_direction
	for code in groups:
		var layer := DECK if code<30 else ROCK if code<100 else CROSSING
		var body := Circuit.collision(self,"Flight_%d" % code,groups[code],layer,true)
		body.collision_mask = 0
		body.set_meta("contact_code",code)
	return true

func deck_at(point: Vector3) -> int:
	if surface_grid:
		var sample := surface_grid.probe(point,reflected)
		var code := int(sample.x)
		if code>=0 and code<30 and absf(sample.y-point.y)<0.12:
			return code-code%10
	if contact_ids.is_empty():
		return 0
	var offset := Vector3.UP*0.12
	var ray := PhysicsRayQueryParameters3D.create(point+offset,point-offset,DECK)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	return hit.collider.get_meta("contact_code") if hit else 0

# Slot zero is the final road sector in Godot order. Recover its PLC
# origin from the same weighted corners as import_levels.navigation_center.
# Signed truncation differs from the shifted coordinates used for respawns.
func start_center() -> Vector3:
	if original_start.is_finite():
		return original_start
	var last := route.size()-1
	if last<0 or last>=recovery_angles.size() or sectors.size()*3!=road.size() or surfaces.size()!=sectors.size():
		return Vector3.INF
	var unit := Vector3(SurfaceGrid.XZ,SurfaceGrid.Y,SurfaceGrid.XZ)
	var sum := Vector3i.ZERO
	var count := 0
	for j in sectors.size():
		if sectors[j]!=last or surfaces[j]>=40 or surfaces[j]%10 not in [0,1,2,3,4,6]:
			continue
		for k in 3:
			sum += Vector3i((road[3*j+k]/unit).round())
			count += 1
	return Vector3(sum/count)*unit if count else Vector3.INF

# Resolve only on a crash. A wheel contact identifies the last road triangle
# even where two decks overlap or a shortcut runs beside the main route.
func sector_at(contact: Vector3) -> int:
	if not contact.is_finite() or sectors.size()*3 != road.size():
		return -1
	var offset := Vector3.UP*0.12
	for i in sectors.size():
		var j := 3*i
		if Geometry3D.segment_intersects_triangle(contact+offset,contact-offset,
				road[j],road[j+1],road[j+2]) != null:
			return sectors[i]
	return -1

func recovery_target(sector: int) -> int:
	if sector < 0 or sector >= centers.size():
		return -1
	if recovery_ids.size()==centers.size() and recovery_angles.size()==centers.size():
		return recovery_ids[sector]
	if centers.size()!=route.size():
		return -1
	return sector+2 if sector+2 < route.size() else 0

func recovery(sector: int, body: CollisionShape3D = null, height := 0.0) -> Variant:
	return placement(recovery_target(sector),body,height)

# The Windows road probe uses integer edge intersections. A point on a
# shared diagonal can fall outside both triangles after truncation. Test
# in unmirrored map coordinates so rounding is the same in both directions.
func _inside_section(target: int, offset: int) -> bool:
	var x_unit := 0.045 if retry_x<0 else -0.045
	var x := roundi(centers[target].x/x_unit)+offset
	var z := roundi(centers[target].z/0.045)
	for i in sectors.size():
		if sectors[i]!=target:
			continue
		var inside := false
		var b := road[i*3+2]
		for j in 3:
			var a := road[i*3+j]
			var az := roundi(a.z/0.045)
			var bz := roundi(b.z/0.045)
			if (az>z)!=(bz>z):
				var ax := roundi(a.x/x_unit)
				var bx := roundi(b.x/x_unit)
				@warning_ignore("integer_division")
				var edge := ax+(bx-ax)*(z-az)/(bz-az)
				if edge>x:
					inside = not inside
			b = a
		if inside:
			return true
	return false

func placement(target: int, body: CollisionShape3D = null, height := 0.0, bounds := AABB()) -> Variant:
	if target<0 or target>=centers.size():
		return null
	var basis: Basis
	if recovery_angles.size()==centers.size():
		# 0x41692b sees two copies of the final driving gate. Its
		# zero heading applies only to placement, not signs or cameras.
		var padded := surface_grid and surface_grid.slot_count>route.size()
		var repeated := padded and target==route.size()-2
		basis = Basis(Vector3.UP,0.0 if original_return_heading and repeated else recovery_angles[target])
	else:
		var forward := (route[(target+1)%route.size()]-route[target]).slide(Vector3.UP)
		if forward.is_zero_approx():
			return null
		basis = Basis.looking_at(forward)
	var space := get_world_3d().direct_space_state
	var offsets := [Vector3.ZERO,Vector3.RIGHT*retry_x]
	if sectors.size()*3==road.size() and not _inside_section(target,0) and _inside_section(target,-20):
		offsets.reverse()
	var clearance := PhysicsShapeQueryParameters3D.new()
	clearance.collision_mask = 4
	var local := Transform3D.IDENTITY
	if body:
		clearance.shape = body.shape
		local = body.transform.translated(Vector3.UP*height)
	elif bounds.has_volume():
		var box := BoxShape3D.new()
		box.size = bounds.size
		clearance.shape = box
		local.origin = bounds.get_center()
	# A merge can have a central divider behind the target. Only try a
	# short forward adjustment if the original point intersects geometry.
	var blocked := false
	if clearance.shape:
		for step in range(1,6):
			offsets.append(-basis.z*step)
	# On banked sections the mean can be over the shoulder. Try the
	# midpoint of this section's two gates before using the last safe point.
	var gate_index := offsets.size()
	if clearance.shape and target<route.size():
		var midpoint := route[target].lerp(route[(target+1)%route.size()],0.5)
		if midpoint.distance_to(centers[target])<10:
			offsets.append(midpoint-centers[target])
	for i in offsets.size():
		if i>=2 and i<gate_index and not blocked:
			continue
		var p: Vector3 = centers[target]+offsets[i]
		var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.99,p-Vector3.UP*3,1)
		var hit := space.intersect_ray(ray)
		if hit and hit.normal.y>0.45:
			if i==gate_index and sector_at(hit.position)!=target:
				continue
			var pose := Transform3D(basis,hit.position)
			if clearance.shape:
				clearance.transform = pose*local
				if not space.intersect_shape(clearance,1).is_empty():
					blocked = true
					continue
			return pose
	return null

func reflect_layout() -> void:
	reflected = true
	guardrails.map_origin.x *= -1
	retry_x *= -1
	for array: PackedVector3Array in [points,road,lips,landings,route,sources,centers,side_route,gate_edges]:
		for i in array.size():
			array[i].x *= -1
	for array: PackedFloat32Array in [angles,directions,recovery_angles]:
		for i in array.size():
			array[i] *= -1
	for actor in actors:
		actor.position.x *= -1
		actor.rest.x *= -1
		actor.mirror = true
		actor.scale.x *= -1
		for i in actor.route.size():
			actor.route[i].x *= -1
			actor.angles[i] *= Vector3(1,-1,-1)
