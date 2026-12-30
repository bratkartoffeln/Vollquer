extends RefCounted
## Editor-time scene assembly. All static region meshes are children of
## Terrain and inherit its reflection. Moving actors live beside it.
const M = preload("model.gd")

func build(level,course) -> void:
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
	preload("motorway.gd").new(world,landscape).build()
	preload("town.gd").new(world,landscape).build()
	preload("forest.gd").new(world,landscape).build()
	preload("lakeside.gd").new(world,landscape).build()
	preload("farms.gd").new(world,landscape).build()
	preload("castle.gd").new(world,landscape).build()
	preload("works.gd").new(world,landscape).build()
	preload("valley.gd").new(world,landscape).build()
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
