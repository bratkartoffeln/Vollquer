extends "volume_smoke.gd"
## Elevated shade panels. Other overlays (water, fences, lamps) stay intact.
const TILES := {
	"canada": [85,86,87,100],
	"brazil": [72,73,74,75,87,100,101,102,103,116,117,118,119],
	"austria": [8,9,10,53,54,55],
	"iceland": [83,96,97,98]
}
const Level = preload("level.gd")
const EffectView = preload("effect_view.gd")
const BOX := AABB(-Vector3.ONE,Vector3.ONE*2)
var panels: Array[Transform3D] = []

func bind(level: Level, dark: bool) -> void:
	name = "AlpineFog"
	setup(level.course_index,dark,level.paint)
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var track: String = Level.FILES[course]
	var tiles: Array = TILES[track]
	var scale := Vector2(level.layers.masks.get_size())/64
	# Austria duplicates each quad with reversed winding and the opposite diagonal.
	var stride := 4 if track=="austria" else 2
	var faces: PackedInt32Array = level.layers.groups.get(0,PackedInt32Array())
	var cursor := 0
	while cursor<faces.size():
		var i := 3*faces[cursor]
		var origin := uv[i]
		if origin.x<0:
			origin.x += 2
		var tile := Vector2i(origin*scale)
		var id := tile.y*16+tile.x
		if id not in tiles:
			cursor += 1
			continue
		if cursor+stride>faces.size() or faces[cursor+stride-1]!=faces[cursor]+stride-1:
			panels.clear()
			return
		var a := terrain.transform*points[i]
		var b := terrain.transform*points[i+1]
		var c := terrain.transform*points[i+2]
		# The second triangle can start or end at the fourth corner.
		var d := a
		for j in range(i+3,i+6):
			var corner := terrain.transform*points[j]
			if corner!=a and corner!=b and corner!=c:
				d = corner
				break
		if d==a:
			panels.clear()
			return
		var centre := (a+b+c+d)*0.25
		var x := (b-a+c-d)*0.44
		var z := (c-b+d-a)*0.44
		if x.cross(z).y>0:
			z = -z
		var thickness := 3.8 if id in [9,54] else 3.0
		panels.append(Transform3D(Basis(x,Vector3.UP*thickness,z),centre))
		cursor += stride
	if not panels.is_empty():
		level.shade.set_shader_parameter("alpine_fog",true)
		paint.set_shader_parameter("alpine_fog",true)

func project(camera: Camera3D, view: Transform3D, clock: float, overview: bool) -> void:
	if overview or not camera:
		hide()
		reset()
		return
	begin(camera)
	for panel in panels:
		var at := view*panel.origin
		var depth := (at-eye).dot(direction)
		if depth< -30 or eye.distance_squared_to(at)>22500:
			continue
		var axes := view.basis*panel.basis
		axes.y = panel.basis.y
		var pose := Transform3D(axes,at)
		if not EffectView.intersects(frustum,pose*BOX):
			continue
		var item := _next_puff()
		item.pose = pose
		item.depth = depth
		item.tint = Color("859fbe") if night else Color("f0f7ff")
		item.tint.a = 0.21 if course==4 else 0.16
		entries.append(item)
	visible = not entries.is_empty()
	if visible:
		# Use absolute time after a camera switch and undo the vertical
		# camera offset so the texture stays in the mountains.
		paint.set_shader_parameter("wind",Vector3(-0.74*clock,-view.origin.y,-0.23*clock))
	finish()
