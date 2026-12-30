extends RefCounted
## Conversion-only index. A single batch can cover a whole village.
## Index its triangles, allowing a car under a canopy or beside a wall.
const CELL := 8.0
var cells := {}
var vertices := PackedVector3Array()
var corners := PackedInt32Array()
var batches := {}
var parked := []

func _init(terrain: Node3D) -> void:
	_add(terrain)
	for part in terrain.get_children():
		if part is MeshInstance3D and (part.name.begins_with("Roadside_") or part.name.begins_with("Deck_")):
			_add(part)
	for part in terrain.get_node("Environment").get_children():
		if part is MeshInstance3D and part.name!=&"Fireflies":
			_add(part)
	_fixtures(terrain.get_node("../Attractions/Diorama"),Transform3D.IDENTITY)

# Some fixed vehicles and buildings are attached to a moving attraction
# so their coordinates are relative to its joints rather than the terrain.
func _fixtures(part: Node3D,parent: Transform3D) -> void:
	var pose := parent*part.transform
	if part is MeshInstance3D:
		if part.name in [&"Excavator",&"Lorry",&"Hub"]:
			var start := vertices.size()
			_add(part,pose)
			parked.append([start,vertices.size(),pose,part.name])
		elif part.name in [&"BlackForestHouse",&"Gantry",&"Trestles",&"Tower",&"Roof",&"Rails",&"Conveyors"]:
			_add(part,pose)
	for child in part.get_children():
		_fixtures(child,pose)

static func _cell(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x/CELL),floori(p.z/CELL))

func _add(part: MeshInstance3D,pose := Transform3D.IDENTITY) -> void:
	var start := vertices.size()
	var arrays := part.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if pose!=Transform3D.IDENTITY:
		points = pose*points
	var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	vertices.append_array(points)
	batches[start] = part.name
	for car: Array in part.get_meta("parked",[]):
		parked.append([start+car[0],start+car[1],car[2],part.name])
	for i in range(0,ids.size(),3):
		var a := points[ids[i]]
		var b := points[ids[i+1]]
		var c := points[ids[i+2]]
		var lo := _cell(a.min(b).min(c))
		var hi := _cell(a.max(b).max(c))
		var offset := corners.size()
		corners.append(start+ids[i])
		corners.append(start+ids[i+1])
		corners.append(start+ids[i+2])
		for z in range(lo.y,hi.y+1):
			for x in range(lo.x,hi.x+1):
				var key := Vector2i(x,z)
				if not cells.has(key):
					cells[key] = PackedInt32Array()
				cells[key].append(offset)

static func radius(mesh: Mesh) -> float:
	var r := 0.0
	for p: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		r = maxf(r,p.x*p.x+p.z*p.z)
	return sqrt(r)

static func _xz(v: Vector3) -> Vector2:
	return Vector2(v.x,v.z)

# The crown may be several metres wider than the trunk. Test the full
# envelope in plan view, including triangles that span the centre.
func blocked(p: Vector3, r: float, h: float) -> bool:
	var lo := _cell(p-Vector3(r,0,r))
	var hi := _cell(p+Vector3(r,0,r))
	var q := _xz(p)
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			for i in cells.get(Vector2i(x,z),[]):
				var a := vertices[corners[i]]
				var b := vertices[corners[i+1]]
				var c := vertices[corners[i+2]]
				var high := a.max(b).max(c)
				var low := a.min(b).min(c)
				if high.y<p.y-.2 or low.y>p.y+h or low.x>p.x+r or low.z>p.z+r or high.x<p.x-r or high.z<p.z-r:
					continue
				var u := _xz(a)
				var v := _xz(b)
				var w := _xz(c)
				if Geometry2D.point_is_inside_triangle(q,u,v,w) \
						or q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,u,v))<r*r \
						or q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,v,w))<r*r \
						or q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,w,u))<r*r:
					return true
	return false
