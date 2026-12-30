extends RefCounted
## The converted course and its resources are shared with Eigen. Change
## only the new scene's instances, including the batches of planted trees.
const M = preload("model.gd")
const Woods = preload("woods.gd")
const PACK := "res://geometry/germany_classic.res"
# Mesh slots in Woods.build(), recorded in each grove's name.
const BUSH := 6
const GRASS := 7
const SUNFLOWER := 8

static func apply(level: Node3D) -> void:
	var terrain: Node = level.get_node("Terrain")
	# Pre-existing conversions still have their original distance meshes.
	var models := {}
	var ground := {}
	if ResourceLoader.exists(PACK):
		var pack := load(PACK)
		# Let Godot reuse the same resource for both views in a duel.
		terrain.set_meta("classic_scenery",pack)
		models = pack.get_meta("meshes")
		ground = pack.get_meta("terrain",{})
	for part in terrain.get_children():
		if ground.has(part.name):
			# Retain the original projected bounds and per-instance paint.
			part.mesh = ground[part.name]
		elif part is MeshInstance3D and (part.name.begins_with("Roadside_") or part.name.begins_with("Contour_")):
			part.lod_bias = .01
	for part in terrain.get_node("Environment").get_children():
		if part is MeshInstance3D:
			# Prefer the baked index buffers without the little facade,
			# roof, fence and roadside fittings even at driving distance.
			part.lod_bias = .001
			if models.has(part.name):
				part.mesh = models[part.name]
			var id := String(part.name)
			if (id in ["Fireflies","ValleyLine"] or id.begins_with("Catenary")
					or id.begins_with("Reeds_") or id.begins_with("Schilf")):
				part.hide()
	_groves(terrain.get_node("Vegetation"))

static func _groves(vegetation: Node) -> void:
	var models := {}
	for patch in vegetation.get_children():
		if not patch is MultiMeshInstance3D or not patch.name.begins_with("Grove_"):
			continue
		var species := String(patch.name).get_slice("_",3).to_int()
		if species in [BUSH,GRASS]:
			patch.hide()
			continue
		# A whole grove uses its nearest tree's detail level. Keep even
		# that shape cheap and share a crossed silhouette for distant stands.
		var stand: MultiMesh = patch.multimesh
		if not stand.has_meta("placements") or species>Woods.BIRCH:
			patch.lod_bias = .001
			continue
		if not models.has(species):
			models[species] = _plant(species)
		var simple := MultiMesh.new()
		simple.transform_format = MultiMesh.TRANSFORM_3D
		simple.mesh = models[species]
		simple.instance_count = stand.instance_count
		simple.buffer = stand.get_meta("placements")
		patch.multimesh = simple

static func _plant(species: int) -> Mesh:
	var tree := M.new()
	if species==SUNFLOWER:
		var head := Vector3(0,1.83,.12)
		var petal := Vector3(0,.24,-.16)
		tree.tri(Vector3.LEFT*.06+Vector3.DOWN*.04,Vector3.RIGHT*.06+Vector3.DOWN*.04,head,Color("667c36"))
		tree.quad(head+petal,head+Vector3.RIGHT*.27,head-petal,head+Vector3.LEFT*.27,Color("ffc429"))
		return tree.mesh()
	var birch := species==Woods.BIRCH
	var pine := species<3
	var bark := Color("dedbc9") if birch else Color("613522")
	var tint: Color = Woods.NEEDLES[species] if pine else Woods.LEAVES[1 if birch else species-3]
	var base := Vector3.UP*(2.0 if pine else 3.8)
	var tip := Vector3.UP*(14.16+.87*species if pine else 10.4)
	var middle := Vector3.UP*6.95
	var radius := 3.0 if pine else 3.56
	var flat := M.new()
	# Trunks are double sided, like all the scenery. Keep the faceted
	# upper surfaces nearby so the steep chase camera sees a full crown.
	for model: M in [tree,flat]:
		if birch:
			model.transform.basis = Basis.from_scale(Vector3(.74,1.29,.74))
		model.tile = M.BARK
		for side: Vector3 in [Vector3.RIGHT,Vector3.BACK]:
			# The coarse hills can run below the detailed planting grid.
			model.tri(Vector3.DOWN*2.5-side*.45,Vector3.DOWN*2.5+side*.45,middle,bark)
		model.tile = M.FOLIAGE
	for i in 4:
		var a := Vector3.RIGHT.rotated(Vector3.UP,i*PI*.5)*radius
		var b := a.rotated(Vector3.UP,PI*.5)
		if pine:
			tree.tri(base+a,base+b,Vector3.UP*9,tint.lightened(.05))
			tree.tri(middle+a*.67,middle+b*.67,tip,tint.lightened(.11))
			if i<2:
				flat.tri(base-a,base+a,tip,tint.lightened(.08))
		else:
			tree.tri(middle+a,middle+b,base,tint.darkened(.13))
			tree.tri(middle+a,middle+b,tip,tint.lightened(.06))
			if i<2:
				flat.quad(base,middle+a,tip,middle-a,tint)
	tree.silhouette(flat,.085)
	return tree.mesh()
