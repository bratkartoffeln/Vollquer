extends RefCounted
## Editor-time scene assembly. All static region meshes are children of
## Terrain and inherit its reflection. Moving actors live beside it.
const M = preload("model.gd")

func build(level,course) -> RefCounted:
	M.signs.clear()
	level.set_meta("castle_tunnel",preload("tunnel.gd").guide(course))
	var landscape := preload("land.gd").new(level,course)
	var terrain := preload("road.gd").new().build(level,course,landscape)
	landscape.build(terrain)
	preload("sailboats.gd").new().build(terrain)
	var world := Node3D.new()
	world.name = "Environment"
	terrain.add_child(world)
	var vegetation := Node3D.new()
	vegetation.name = "Vegetation"
	terrain.add_child(vegetation)
	_environment(world,landscape,false)
	preload("attractions.gd").new().build(level,course)
	var trees := preload("woods.gd").new(vegetation,landscape)
	trees.build()
	level.paint.shader = preload("../../tracks/terrain.gdshader")
	level.paint.set_shader_parameter("atlas",preload("atlas.gd").texture())
	level.paint.set_shader_parameter("germany",true)
	var light := preload("sun.gd").new()
	level.paint.set_shader_parameter("blitz_origin",light.ORIGIN)
	level.paint.set_shader_parameter("blitz_sun",light.bake(world,trees.points))
	level.paint.set_shader_parameter("blitz_lamps",ImageTexture.create_from_image(light.illumination))
	terrain.material_override = level.paint
	return landscape

func _environment(root: Node3D,landscape,classic: bool) -> void:
	for region in [preload("motorway.gd"),preload("town.gd"),preload("forest.gd"),preload("lakeside.gd"),
			preload("farms.gd"),preload("castle.gd"),preload("works.gd"),preload("valley.gd")]:
		region.new(root,landscape,classic).build()

# Bake Classic against exactly the same heights, gates and sign atlas.
# Only Classic loads this pack. Neither scene needs a second set of
# collision bodies, racing lines or moving obstacles.
func classic_scenery(landscape) -> Resource:
	var simple := Node3D.new()
	_environment(simple,landscape,true)
	var meshes := {}
	var original: Node = landscape.level.get_node("Terrain/Environment")
	for part: MeshInstance3D in simple.get_children():
		var source := original.get_node_or_null(NodePath(part.name)) as MeshInstance3D
		if source and (part.has_meta("traffic_signs")
				or part.mesh.surface_get_array_index_len(0)<source.mesh.surface_get_array_index_len(0)*.8):
			meshes[part.name] = part.mesh
	var ground := preload("road.gd").new().build(simple,landscape.course,landscape,true)
	landscape.classic_geometry(ground)
	var terrain := {}
	# Store adjoining strips together even when one short patch happens
	# to have the original triangle count. They must share all endpoints.
	for part: MeshInstance3D in ground.get_children():
		terrain[part.name] = part.mesh
	simple.free()
	var pack := Resource.new()
	pack.set_meta("meshes",meshes)
	pack.set_meta("terrain",terrain)
	return pack
