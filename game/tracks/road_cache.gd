extends Resource
## Offline Eigen subdivision. Keep the paint, moving actors and clocks per
## view. A changed mesh, route, collision body or tyre grid invalidates the bake.
const Curves = preload("road_curves.gd")
const Level = preload("level.gd")
const VERSION := 1
@export_storage var signature := PackedInt64Array()
@export_storage var mesh: ArrayMesh
@export_storage var details: Array[Dictionary] = []
@export_storage var shapes: Array[Shape3D] = []
@export_storage var ids: Array[PackedInt32Array] = []
@export_storage var road := PackedVector3Array()
@export_storage var surfaces := PackedByteArray()
@export_storage var sectors := PackedInt32Array()
@export_storage var grid: Level.SurfaceGrid
@export_storage var rails := {}
@export_storage var harbour := {}
const RAIL_KEYS := ["cells","lower_only","repairs","outward","extended","debug_edges","guides"]
const PORT_KEYS := ["water","sides","hulls","outline","rings"]

static func path(index: int, mirror: bool) -> String:
	return "res://geometry/%s_curves%s.res" % [Level.FILES[index],"_reverse" if mirror else ""]

static func _bodies(level: Level) -> Array[StaticBody3D]:
	var result: Array[StaticBody3D] = []
	for child in level.get_children():
		if child is StaticBody3D and child.get_child_count() and child.get_child(0) is CollisionShape3D:
			result.append(child)
	return result

static func fingerprint(level: Level) -> PackedInt64Array:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	var floor_grid := level.surface_grid
	if not terrain or not terrain.mesh or not floor_grid or not level.shade or not level.layers:
		return PackedInt64Array()
	var key := PackedInt64Array([VERSION,Curves.STEPS,level.course_index,int(level.reflected),
			hash(terrain.transform),level.layers.faces,hash(level.route),hash(level.contact_ids),
			hash(level.road),hash(level.sectors),hash(level.surfaces),hash(floor_grid.strips),
			hash(floor_grid.slots),hash(floor_grid.offsets),hash(floor_grid.entries),hash(floor_grid.bases),
			floor_grid.slot_count,int(level.has_node("IslandPalms")),int(level.has_node("AlpineForest"))])
	for i in terrain.mesh.get_surface_count():
		key.append(hash(terrain.mesh.surface_get_arrays(i)))
	for body in _bodies(level):
		var collider := body.get_child(0) as CollisionShape3D
		var shape := collider.shape as ConcavePolygonShape3D
		if not shape:
			return PackedInt64Array()
		key.append(hash([body.transform,collider.transform,collider.disabled,body.collision_layer,
				body.get_meta("contact_code",-1),body.get_meta("surface_code",-1),shape.backface_collision,
				body.get_meta("sectors",PackedInt32Array()),shape.get_faces()]))
	return key

func bake(level: Level) -> bool:
	signature = fingerprint(level)
	if signature.is_empty():
		return false
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var first := terrain.get_child_count()
	Curves.new().build(level)
	if not level.rounded_roads:
		return false
	mesh = terrain.mesh as ArrayMesh
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i,null)
	for i in range(first,terrain.get_child_count()):
		var part := terrain.get_child(i) as MeshInstance3D
		details.append({name=part.name,mesh=part.mesh,pose=part.transform,margin=part.extra_cull_margin})
	for body in _bodies(level):
		shapes.append(body.get_child(0).shape)
		ids.append(body.get_meta("sectors",PackedInt32Array()))
	road = level.road
	surfaces = level.surfaces
	sectors = level.sectors
	grid = level.surface_grid
	for key in RAIL_KEYS:
		rails[key] = level.guardrails.get(key)
	if level.harbour:
		for key in PORT_KEYS:
			harbour[key] = level.harbour.get(key)
	return true

func apply(level: Level) -> bool:
	if not mesh or signature.is_empty() or signature!=fingerprint(level):
		return false
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var bodies := _bodies(level)
	if bodies.size()!=shapes.size() or ids.size()!=shapes.size() or mesh.get_surface_count()!=terrain.mesh.get_surface_count():
		return false
	level.original_start = level.start_center()
	# The two viewports can share all vertex buffers, never their materials.
	for i in mesh.get_surface_count():
		terrain.set_surface_override_material(i,terrain.mesh.surface_get_material(i))
	terrain.mesh = mesh
	for data in details:
		var part := MeshInstance3D.new()
		part.name = data.name
		part.mesh = data.mesh
		part.transform = data.pose
		part.extra_cull_margin = data.margin
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.material_override = level.paint
		terrain.add_child(part)
	for i in bodies.size():
		bodies[i].get_child(0).shape = shapes[i]
		if bodies[i].has_meta("sectors"):
			bodies[i].set_meta("sectors",ids[i])
	level.road = road
	level.surfaces = surfaces
	level.sectors = sectors
	level.surface_grid = grid
	var borders := Curves.Rails.new()
	borders.map_origin = level.guardrails.map_origin
	for key in RAIL_KEYS:
		borders.set(key,rails[key])
	level.guardrails = borders
	if not harbour.is_empty():
		level.harbour = Curves.Harbour.new()
		for key in PORT_KEYS:
			if key=="hulls":
				# Dictionary values lose the outer Array type on disk. Keep
				# the spray and its visibility bounds at the actual waterline.
				level.harbour.hulls.assign(harbour[key])
			else:
				level.harbour.set(key,harbour[key])
	level.rounded_roads = true
	return true

static func build(level: Level) -> void:
	if level.native() and not level.rounded_roads:
		var file := path(level.course_index,level.reflected)
		if ResourceLoader.exists(file):
			var cached = load(file)
			if cached and cached.apply(level):
				return
	Curves.new().build(level)
