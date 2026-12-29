extends RefCounted
## Tokyo Bullet has no natural tree meshes. The level pavements and the
## raised shopping terrace have room for small snow-covered street trees.
const Grove = preload("alpine_forest.gd")
const UP = Grove.UP
const SIDES := 12
# Surveyed in the original course coordinates. Leave the double-decker
# crossings, service lanes, harbour apron and racing shortcuts clear.
const STREET := [
	Vector2(-32,186),Vector2(-20,174),Vector2(-13,167),Vector2(1,153),Vector2(13,141),
	Vector2(-21,143),Vector2(-10,132),Vector2(33,122),Vector2(45,111),Vector2(54,101),
	Vector2(-85,34),Vector2(-98,34),Vector2(-113,34),Vector2(-142,29),
	Vector2(-157,-6),Vector2(-173,-11),Vector2(-171,14),Vector2(-179,12),
	Vector2(154,20),Vector2(166,31),Vector2(174,44),Vector2(174,56),Vector2(172,68),Vector2(164,78),
	Vector2(174,-1),Vector2(185,15),Vector2(196,37),Vector2(197,68),Vector2(186,90),
	Vector2(-127,-185),Vector2(-159,-216),
	Vector2(-41,-210),Vector2(-41,-200),Vector2(-10,-214),Vector2(-11,-200),Vector2(-41,-146),Vector2(-11,-146),
	Vector2(-11,-25),Vector2(-11,-12),Vector2(-23,59),Vector2(-40,84),Vector2(-56,67),
	Vector2(-67,76),Vector2(-75,84),Vector2(-86,95),Vector2(-95,104),
	Vector2(-104,113),Vector2(-114,124),Vector2(-122,133),Vector2(-136,148),
	Vector2(-151,162),Vector2(-160,171),Vector2(-174,186),Vector2(-188,200),
	Vector2(-200,212),Vector2(-207,219),Vector2(-129,283),Vector2(-117,271),
	Vector2(-105,259),Vector2(-96,250),Vector2(-84,238),Vector2(-77,231),Vector2(-58,212),Vector2(-51,205)
]
# Parked lorries are drawn in a separate mesh. Keep both loading bays clear.
const TERRACE := [
	Vector2(126,110),Vector2(114,120),Vector2(92,139),Vector2(80,149),
	Vector2(143,134),Vector2(128,146),Vector2(114,151),Vector2(100,163)
]

static func add_to(level) -> void:
	if not level.shade or not level.has_node("Terrain") or level.has_node("AlpineForest"):
		return
	var grove := Grove.new(284,level.reflected)
	_avenue(grove,STREET,-12.02)
	_avenue(grove,TERRACE,-6.96)
	grove.attach(level)

static func _avenue(grove: Grove, sites: Array, deck: float) -> void:
	var rng := grove.plants.rng
	for site: Vector2 in sites:
		var ground := Vector3(site.x,deck,site.y)
		var mesh := grove.plants._stand(ground)
		_planter(mesh,ground)
		var first := mesh.points.size()
		var height := rng.randf_range(5.3,7.4)
		grove.plant(ground+UP*0.68,height,height*rng.randf_range(0.20,0.23),rng.randf_range(0.72,0.95))
		# The mountain spruce has a long buried trunk for steep snowbanks.
		# Keep its lowest ring inside the tub on the raised deck.
		for i in range(first,first+7):
			mesh.points[i].y = deck+UP.y*0.2

# Batch the stone base, bronze lip and raised snow cap with the branches.
# Positive trim tags exclude all planter vertices from the pine wind.
static func _planter(mesh: Grove.Stand, ground: Vector3) -> void:
	mesh.tag.y = 1.0
	var start := mesh.points.size()
	for i in SIDES:
		var a := TAU*i/SIDES
		var dir := Vector3(cos(a),0,sin(a))
		var light := 0.79+0.21*dir.dot(Grove.Forest.SUN)
		mesh.point(ground+dir*0.89-UP*0.25,Color("242630")*light,1.0)
		mesh.point(ground+dir*1.03+UP*0.48,Color("68636a")*light,1.0)
		mesh.point(ground+dir*1.08+UP*0.51,Color("764f29")*light,1.0)
		mesh.point(ground+dir*1.07+UP*0.61,Color("c49c64")*light,1.0)
		mesh.point(ground+dir*0.93+UP*0.61,Color("c1d0d9"),1.0)
	var peak := mesh.point(ground+UP*0.78,Color("f7fbff"),1.0)
	for i in SIDES:
		var a := start+5*i
		var b := start+5*((i+1)%SIDES)
		for j in 4:
			mesh.face(a+j,b+j,a+j+1)
			mesh.face(b+j,b+j+1,a+j+1)
		mesh.face(a+4,b+4,peak)
	mesh.tag.y = 0.0
