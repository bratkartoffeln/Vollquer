extends "../tracks/level.gd"
## Rebuild runtime state from the edited scene. All paths are in level space.
const Attractions = preload("germany/attractions.gd")
@export_storage var reset_angles: PackedFloat32Array
@export_storage var surface_ids: PackedByteArray

func _ready() -> void:
	# F6 on a standalone asset opens that scene in the driving environment.
	if get_tree().current_scene==self and ResourceLoader.exists("res://classic/rules.tres"):
		get_tree().set_meta("preview_scene",scene_file_path)
		get_tree().change_scene_to_file.call_deferred("res://classic/main.tscn")

func prepare(mirrored: bool) -> bool:
	points = _points($ResetPoints)
	angles = reset_angles.duplicate()
	route = _points($RacingLine)
	side_route = side_route.duplicate()
	gate_edges = gate_edges.duplicate()
	if has_node("Recovery"):
		centers = _points($Recovery)
		if has_node("SideRecovery"):
			centers.append_array(_points($SideRecovery))
		recovery_angles = recovery_angles.duplicate()
	surfaces = surface_ids
	if points.is_empty() or points.size()!=angles.size() or route.size()<3:
		return false
	points[0] = $Start.position
	angles[0] = $Start.rotation.y
	for ramp in $Jumps.get_children():
		lips.append(ramp.position)
		landings.append(ramp.transform*ramp.get_node("Landing").position)
		directions.append(ramp.rotation.y+ramp.get_node("Landing").rotation.y)
	for emitter in $Mist.get_children():
		sources.append(emitter.position)
		source_types.append(emitter.get_meta("kind"))
	if has_node("Flares"):
		for lamp in $Flares.get_children():
			sources.append($Flares.transform*lamp.position)
			source_types.append(354)
	if has_node("Storm"):
		for p in _points($Storm):
			sources.append(p)
			source_types.append(301)
	var original: Material = $Terrain.material_override
	paint = original.duplicate()
	$Terrain.material_override = paint
	if paint.get_shader_parameter("germany")==true:
		paint.set_shader_parameter("german_mirror",mirrored)
		for model in find_children("*","GeometryInstance3D",true,false):
			model.material_override = paint
			if model is MultiMeshInstance3D and model.multimesh.has_meta("placements"):
				model.multimesh.buffer = model.multimesh.get_meta("placements")
	for node in get_children():
		if node is Moving:
			# Earlier conversions stored automatic @Node3D@ names. A change to
			# the startup UI can shift the runtime name counter onto a marker,
			# displacing it from the level when the starting grid is added.
			if node is Attractions and node.name!=&"Attractions":
				# Restore the path used by debris and warning lights in 0.0.326 conversions.
				node.name = "Attractions"
			elif node.kind>=400 and String(node.name).begins_with("@"):
				node.name = "Marker_%03d" % (node.get_index()+1)
			actors.append(node)
			node.rest = node.position
			if node.has_node("Motion"):
				node.route = _points(node.get_node("Motion"))
				if node.route.size()!=node.angles.size():
					return false
				for i in node.route.size():
					node.route[i] += node.position
			# Some markers kept auto-generated child names in older imports.
			# Leaving their original material bound also compiles the full
			# editor shader on the very first frame of the race.
			for child in node.get_children():
				if child is MeshInstance3D and child.material_override==original:
					child.material_override = paint
		elif node is StaticBody3D:
			var rails: bool = node.collision_layer == 4
			node.add_to_group("Bande" if rails else "Tarmac")
			var collider := node.get_node("Collision") as CollisionShape3D
			var shape := collider.shape as ConcavePolygonShape3D
			var faces := shape.get_faces()
			if not rails:
				road.append_array(node.transform*faces)
				sectors.append_array(node.get_meta("sectors",PackedInt32Array()))
			if mirrored:
				for i in faces.size():
					faces[i].x *= -1
				collider.shape = shape.duplicate()
				collider.shape.set_faces(faces)
			if rails and not collider.disabled:
				var bars: PackedVector3Array = node.transform*collider.transform*faces
				guardrails.configure(bars)
				if node.has_meta("flight_edges"):
					var guides: PackedVector3Array = node.get_meta("flight_edges")
					if mirrored:
						guides = Transform3D(Basis.FLIP_X,Vector3.ZERO)*guides
					guardrails.ramp_guides(guides)
				if node.has_meta("splitter_edges"):
					preload("germany/course.gd").register_splitters(guardrails,bars,node.get_meta("splitter_edges"),mirrored)
	if mirrored:
		$Terrain.scale.x *= -1
		reflect_layout()
	if not contact_ids.is_empty():
		var terrain: PackedVector3Array = $Terrain.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		if not flight_shapes($Terrain.transform*terrain):
			return false
	return not road.is_empty()

func _points(path: Path3D) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i in path.curve.point_count:
		result.append(path.transform*path.curve.get_point_position(i))
	return result
