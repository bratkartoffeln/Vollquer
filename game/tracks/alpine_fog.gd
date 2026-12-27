extends "volume_smoke.gd"
## Elevated shade strips in AUSTRIA. Each bank consists of three double-sided
## panels. Keep the centre and slope of each panel, with overlapping edges.
const Level = preload("level.gd")
var panels: Array[Transform3D] = []

func bind(level: Level, dark: bool) -> void:
	name = "AlpineFog"
	setup(level.course_index,dark,level.paint)
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var faces: PackedInt32Array = level.layers.groups[0]
	var cursor := 0
	while cursor<faces.size():
		var i := 3*faces[cursor]
		var tile := Vector2i((uv[i]+Vector2.RIGHT*2)*16)
		var id := tile.y*16+tile.x
		if id not in [8,9,10,53,54,55]:
			cursor += 1
			continue
		# Four triangles use both diagonals. The first pair spans the quad.
		if cursor+3>=faces.size() or faces[cursor+3]!=faces[cursor]+3:
			panels.clear()
			return
		var a := terrain.transform*points[i]
		var b := terrain.transform*points[i+1]
		var c := terrain.transform*points[i+2]
		var d := terrain.transform*points[i+5]
		var centre := (a+b+c+d)*0.25
		var x := (b-a+c-d)*0.44
		var z := (c-b+d-a)*0.44
		if x.cross(z).y>0:
			z = -z
		var thickness := 3.8 if id in [9,54] else 3.0
		panels.append(Transform3D(Basis(x,Vector3.UP*thickness,z),centre))
		cursor += 4
	if not panels.is_empty():
		level.shade.set_shader_parameter("alpine_fog",true)
		paint.set_shader_parameter("alpine_fog",true)

func project(camera: Camera3D, view: Transform3D, clock: float, overview: bool) -> void:
	visible = not overview
	if overview:
		return
	begin(camera)
	# Move the density field with simulation time. Undo the vertical camera
	# offset so the texture stays in the mountains when the camera climbs.
	paint.set_shader_parameter("wind",Vector3(-0.74*clock,-view.origin.y,-0.23*clock))
	for panel in panels:
		var at := view*panel.origin
		var depth := (at-eye).dot(direction)
		if depth< -30 or eye.distance_squared_to(at)>22500:
			continue
		var item := Puff.new()
		var axes := view.basis*panel.basis
		axes.y = panel.basis.y
		item.pose = Transform3D(axes,at)
		item.depth = depth
		item.tint = Color("859fbe") if night else Color("f0f7ff")
		item.tint.a = 0.21
		entries.append(item)
	finish()
