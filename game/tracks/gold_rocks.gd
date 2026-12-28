extends RefCounted
## Gold Rush, Eigen. Weld the original corners across UV seams before
## subdivision. Keep the four edges at the foot of each outcrop straight.
const Grid = preload("surface_grid.gd")
const SCALE := Vector3(1,Grid.XZ/Grid.Y,1)
var points := PackedVector3Array()
var indices := PackedInt32Array()
var rim := PackedVector3Array()
var tags := PackedVector2Array()

func _init(faces: PackedVector3Array) -> void:
	var corners := {}
	for p in faces:
		if not corners.has(p):
			corners[p] = points.size()
			points.append(p)
		indices.append(corners[p])

# Each child triangle stays in its parent's contiguous range. This allows
# the flight collision mesh to use the exact same triangles as the renderer.
func _subdivide() -> void:
	var edges := {}
	var neighbours: Array[Array] = []
	for i in points.size():
		neighbours.append([])
	var next := PackedInt32Array()
	var refined := points.duplicate()
	for i in range(0,indices.size(),3):
		var mid := Vector3i()
		for j in 3:
			var a := indices[i+j]
			var b := indices[i+(j+1)%3]
			var c := indices[i+(j+2)%3]
			var key := Vector2i(mini(a,b),maxi(a,b))
			if not edges.has(key):
				edges[key] = Vector2i(refined.size(),c)
				refined.append((points[a]+points[b])*0.5)
				neighbours[a].append(b)
				neighbours[b].append(a)
			else:
				# Loop edge rule, softened slightly to retain clefts in the rock.
				var pair: Vector2i = edges[key]
				refined[pair.x] = refined[pair.x].lerp((points[c]+points[pair.y])*0.5,0.21)
				edges[key] = Vector2i(pair.x,-1)
			mid[j] = edges[key].x
		next.append_array([indices[i],mid.x,mid.z, mid.x,indices[i+1],mid.y,
				mid.z,mid.y,indices[i+2], mid.x,mid.y,mid.z])
	var pinned := {}
	var first := rim.is_empty()
	for edge: Vector2i in edges:
		if edges[edge].y>=0:
			pinned[edge.x] = true
			pinned[edge.y] = true
			if first:
				rim.append(points[edge.x])
				rim.append(points[edge.y])
	for i in points.size():
		if pinned.has(i):
			continue
		var mean := Vector3.ZERO
		for j: int in neighbours[i]:
			mean += points[j]
		var count := neighbours[i].size()
		refined[i] = points[i].lerp(mean/count,0.45 if count==3 else 0.32)
	points = refined
	indices = next

# Bring the outer skirt down into the sand, keeping every point shared
# with the road fixed. Local erosion breaks up the otherwise uniform dome.
func _weather() -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.62
	noise.fractal_octaves = 2
	for i in points.size():
		var p := points[i]
		var nearest := INF
		var ground := p.y
		for j in range(0,rim.size(),2):
			var q := Geometry3D.get_closest_point_to_segment(p,rim[j],rim[j+1])
			var d := p.distance_squared_to(q)
			if d<nearest:
				nearest = d
				ground = q.y
		var wear := noise.get_noise_3dv(p)
		var edge := smoothstep(0.01,1.35+0.48*wear,sqrt(nearest))
		tags.append(Vector2(3,3+edge))
		if nearest<0.000001:
			continue
		var offset := Vector3(wear,noise.get_noise_3dv(p+Vector3.UP*5),noise.get_noise_3dv(p+Vector3.RIGHT*9))
		p.y = lerpf(ground,p.y,0.12+0.88*edge)
		points[i] = p+edge*offset*Vector3(0.28,0.13,0.28)

func _bounds() -> AABB:
	var box := AABB(points[0],Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box

func _mesh() -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for i in range(0,indices.size(),3):
		var a := indices[i]
		var b := indices[i+1]
		var c := indices[i+2]
		var n := (points[b]-points[a]).cross(points[c]-points[a])
		normals[a] += n
		normals[b] += n
		normals[c] += n
	if tags.is_empty():
		tags.resize(points.size())
		tags.fill(Vector2(3,4))
	for i in normals.size():
		normals[i] = normals[i].normalized()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV2] = tags
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func fixed(level, terrain: MeshInstance3D, faces: PackedVector3Array, changes: Dictionary) -> void:
	# Subdivide in the original orientation, even on a baked mirrored map.
	var flip := Transform3D.IDENTITY
	if level.reflected:
		flip.basis.x *= -1
	var rock := new(flip*faces)
	for step in 3:
		rock._subdivide()
	rock._weather()
	var block := MeshInstance3D.new()
	block.name = "GoldRocks"
	block.mesh = rock._mesh()
	block.transform = terrain.transform.affine_inverse()*flip
	block.material_override = level.paint
	block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.extra_cull_margin = 32
	terrain.add_child(block)
	var surface := flip*rock.points
	@warning_ignore("integer_division")
	var patch_size := 3*rock.indices.size()/faces.size()
	var at := 0
	for i in range(0,faces.size(),3):
		var patch := PackedVector3Array()
		for j in patch_size:
			patch.append(surface[rock.indices[at]])
			at += 1
		changes[[faces[i],faces[i+1],faces[i+2]]] = patch

static func moving(actor) -> void:
	var model := actor.get_child(0) as MeshInstance3D if actor.get_child_count() else null
	if not model or not model.mesh or not model.mesh.get_aabb().has_volume():
		return
	var rock := new(model.mesh.get_faces())
	var original := rock._bounds()
	rock._subdivide()
	var supports := rock.points.size()
	rock._subdivide()
	# Compensate for subdivision shrinkage without moving the original
	# pivot or changing the contact hull, launch velocity or POS animation.
	var box := rock._bounds()
	var scale := original.size/box.size
	for i in rock.points.size():
		rock.points[i] = original.position+(rock.points[i]-box.position)*scale
	model.mesh = rock._mesh()
	if actor.kind==152:
		# The first ring of vertices survives refinement. Probe these actual
		# surface points during a bounce instead of probing every triangle.
		actor.rock_vertices = rock.points.slice(0,supports)
		for i in supports:
			actor.rock_vertices[i] *= SCALE
		actor._support_rock()
