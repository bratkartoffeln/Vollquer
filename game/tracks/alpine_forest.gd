extends RefCounted
## Eigen snow-covered spruces. Yodel Peaks uses the original cones as
## anchors. Cape Thor plants small stands on the refined snowfield.
const Forest = preload("canada_forest.gd")
const Stand = Forest.Stand
const TOPS := {129: 1.04, 131: 0.90, 145: 0.78}
const LOWER := [130,144,146]
const UP := Forest.VERTICAL

var trees := Node3D.new()
var plants := Forest.new()
var wind := RandomNumberGenerator.new()

func _init(seed_value: int, reflected: bool) -> void:
	trees.name = "AlpineForest"
	if reflected:
		trees.scale.x = -1.0
	plants.rng.seed = seed_value
	wind.seed = Forest.wind_seed

func plant(root: Vector3, height: float, radius: float, cover: float) -> void:
	var mesh := plants._stand(root)
	var first := mesh.points.size()
	plants._pine(mesh,root,height,radius,wind.randf()*TAU)
	_snow(mesh,first,root,height,cover,plants.rng)

func attach(level) -> void:
	if plants.stands.is_empty():
		trees.free()
		return
	for batch: Stand in plants.stands.values():
		batch.add(trees,level.paint)
	level.add_child(trees)

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or not level.shade or level.has_node("AlpineForest"):
		return
	var grove := new(281,level.reflected)
	var arrays := terrain.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = grove.trees.transform*terrain.transform*arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var tips := {}
	var skirts := {}
	for i in range(0,ids.size(),3):
		var first := ids[i]
		var cell := Vector2i(uv[first]*16)
		var tile := cell.x+16*cell.y
		if not TOPS.has(tile) and tile not in LOWER:
			continue
		var top := points[ids[i+2]]
		if TOPS.has(tile):
			tips[top] = TOPS[tile]
			continue
		var shape: Vector2 = skirts.get(top,Vector2(top.y,0))
		for j in 2:
			var p := points[ids[i+j]]
			shape.x = minf(shape.x,p.y)
			shape.y = maxf(shape.y,Vector2(p.x-top.x,p.z-top.z).length())
		skirts[top] = shape
	for top: Vector3 in tips:
		# Two trees on the steep slope lean by up to 0.63 map units.
		# Use their lowest ring for the footing rather than the top cone.
		var root := top
		var radius := 0.0
		for axis: Vector3 in skirts:
			if Vector2(axis.x-top.x,axis.z-top.z).length_squared()>1.0:
				continue
			var shape: Vector2 = skirts[axis]
			if shape.x<root.y:
				root = Vector3(axis.x,shape.x,axis.z)
				radius = shape.y
		if radius<=0.0:
			continue
		# The old cone skirt is suspended above the snow. Start the
		# trunk lower, keeping the tree tip at its original elevation.
		root.y -= 0.70
		grove.plant(root,(top.y-root.y)/UP.y,radius*0.94,tips[top])
	grove.attach(level)

# Raise the centre of each spray and let its tips sag under the weight.
# Snow and needles share one continuous surface, even in a strong gust.
static func _snow(mesh: Stand, first: int, root: Vector3, height: float,
		cover: float, rng: RandomNumberGenerator) -> void:
	var drift := cover
	for i in range(first,mesh.points.size()):
		var st := mesh.veins[i]
		if st.x<1.0:
			# The steepest slope falls another 1.65 below the skirt.
			# Bury the fixed foot ring beyond that even after smoothing.
			if mesh.points[i].y<root.y:
				mesh.points[i].y -= 1.5
			continue
		var t := clampf((mesh.points[i].y-root.y)/(height*UP.y),0.0,1.0)
		if st.x==1.0:
			drift = cover*rng.randf_range(0.84,1.09)
		var tip := st.x-1.0
		var pile := drift+0.17*t-0.38*absf(st.y)-0.53*pow(tip,3)
		pile += rng.randf_range(-0.09,0.09)
		mesh.points[i] += UP*(0.39*maxf(pile,0.0)-0.14*tip*drift)
		# UV.x keeps the wind lever arm. UV.y is now local snow depth.
		mesh.veins[i].y = pile
