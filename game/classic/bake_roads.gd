extends SceneTree
## Can also refresh a converted project after editing a native level.
const Level = preload("level_scene.gd")
const Cache = preload("../tracks/road_cache.gd")

func _initialize() -> void:
	quit(0 if build_all() else 1)

static func build_all() -> bool:
	for i in Level.GERMANY:
		var packed := load(Level.path(i)) as PackedScene
		if not packed:
			return false
		for mirror in [false,true]:
			var level := packed.instantiate() as Level
			var success := bake(level,i,mirror)
			level.free()
			if not success:
				push_error("Kurven fehlen für "+Cache.path(i,mirror))
				return false
		print("Kurven und Kollisionen ",Level.FILES[i])
	return true

static func bake(level: Level, index: int, mirror: bool) -> bool:
	if not level.prepare(mirror):
		return false
	level.course_index = index
	level.setup_surfaces(index,true)
	if index==2:
		level.paint.set_shader_parameter("island_wind",true)
	level.setup_layers(index,true)
	# These two forests replace triangles in the original terrain.
	if index==2:
		preload("../tracks/island_palms.gd").add_to(level)
	elif index==4:
		preload("../tracks/alpine_forest.gd").add_to(level)
	var cache := Cache.new()
	return cache.bake(level) and ResourceSaver.save(cache,Cache.path(index,mirror),ResourceSaver.FLAG_COMPRESS)==OK
