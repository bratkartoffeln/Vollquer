extends RefCounted
## Cape Thor has no original tree meshes. Keep both paths through the pass
## open, including the upper fork that uses snow as its road texture.
const Grove = preload("alpine_forest.gd")
const SNOW := [
	Vector2(-156,-184),Vector2(-151,-189),Vector2(-148,-185),
	Vector2(-145,-193),Vector2(-147,-197),Vector2(-150,-201),
	Vector2(-130,-256),Vector2(-123,-258),Vector2(-119,-262),Vector2(-116,-256),
	Vector2(-93,-257),Vector2(-91,-253),Vector2(-85,-251),
	Vector2(-68,-233),Vector2(-62,-232),Vector2(-61,-226),
	Vector2(-55,-221),Vector2(-55,-215),Vector2(-50,-215),
	Vector2(-51,-209),Vector2(-47,-205),Vector2(-44,-200),Vector2(-39,-204)
]
# The snowy shortcut (tile 28) is drivable. The lower stands instead
# follow the basalt shelves and snowbanks beside the regular route.
const LEDGES := {
	235: [Vector2(-135,-126),Vector2(-136,-119),Vector2(-160,-170),Vector2(-104,-194)],
	254: [Vector2(-111,-135)],
	207: [Vector2(-103,-148),Vector2(-122,-168)],
	222: [Vector2(-102,-152)],
	250: [Vector2(-158,-158),Vector2(-155,-155),Vector2(-100,-197)],
	138: [Vector2(-96,-199),Vector2(-74,-167)],
	152: [Vector2(-85,-202),Vector2(-79,-201),Vector2(-73,-183)],
	186: [Vector2(-49,-194),Vector2(-49,-189)],
	257: [Vector2(-74,-140),Vector2(-74,-131)]
}

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or not level.shade or level.has_node("AlpineForest"):
		return
	var grove := Grove.new(282,level.reflected)
	var arrays := terrain.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = grove.trees.transform*terrain.transform*arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# Sample the finished render mesh. The collision grid omits these banks.
	var roots := {}
	for i in range(0,ids.size(),3):
		var first := ids[i]
		var cell := Vector2i(uv[first]*Vector2(16,20))
		var tile := cell.x+16*cell.y
		if tile!=155 and not LEDGES.has(tile):
			continue
		var a := points[first]
		var b := points[ids[i+1]]
		var c := points[ids[i+2]]
		var sites: Array = SNOW if tile==155 else LEDGES[tile]
		var low := a.min(b).min(c)
		var high := a.max(b).max(c)
		for p: Vector2 in sites:
			if p.x<low.x or p.x>high.x or p.y<low.z or p.y>high.z or roots.has(p):
				continue
			var hit = Geometry3D.ray_intersects_triangle(Vector3(p.x,50,p.y),Vector3.DOWN,a,b,c)
			if hit!=null:
				roots[p] = hit
	# Use a fixed order so both cameras and the mirrored course agree.
	var rng := grove.plants.rng
	for p: Vector2 in SNOW:
		if roots.has(p):
			var height := rng.randf_range(5.5,10.5)
			grove.plant(roots[p],height,height*rng.randf_range(0.20,0.27),rng.randf_range(0.78,1.04))
	for row: Array in LEDGES.values():
		for p: Vector2 in row:
			if roots.has(p):
				var height := rng.randf_range(4.5,7.3)
				grove.plant(roots[p],height,height*rng.randf_range(0.21,0.26),rng.randf_range(0.76,0.97))
	grove.attach(level)
