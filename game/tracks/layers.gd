extends Resource
const Moving = preload("moving.gd")
## Original indexed textures for shading the colour already under a triangle.
@export_range(1,72) var ticks_per_frame := 1
@export var masks: Image
@export var conversion: Image
@export var colors: Image
@export var remap: Image
@export var frames: Image
@export_storage var groups: Dictionary = {}
@export_storage var faces := 0
@export_storage var actors := 0

func read(path: String) -> bool:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<28:
		return false
	var version := file.get_buffer(4).get_string_from_ascii()
	if version not in ["VQS1","VQS2"]:
		return false
	var rows := file.get_32()
	faces = file.get_32()
	actors = file.get_32()
	ticks_per_frame = file.get_32()
	var cycle := file.get_32()
	var count := file.get_32()
	if rows<1 or rows>5 or faces<1 or faces>50000 or actors>512 or count>faces \
			or ticks_per_frame<1 or ticks_per_frame>72 or cycle<1 or cycle>128:
		return false
	var pixels := 1024*256*rows
	var cells := 16*4*rows
	var extra := 65536 if version=="VQS2" else 0
	if file.get_length()!=28+4*count+2*cells*cycle+pixels+262144+196608+extra:
		return false
	groups.clear()
	for i in count:
		var model := file.get_16()
		var triangle := file.get_16()
		if model>actors or triangle>=faces:
			return false
		if not groups.has(model):
			groups[model] = PackedInt32Array()
		var ids: PackedInt32Array = groups[model]
		if ids.size() and ids[-1]>=triangle:
			return false
		ids.append(triangle)
	frames = Image.create_from_data(cells,cycle,false,Image.FORMAT_RG8,file.get_buffer(cells*cycle*2))
	masks = Image.create_from_data(1024,256*rows,false,Image.FORMAT_R8,file.get_buffer(pixels))
	conversion = Image.create_from_data(512,512,false,Image.FORMAT_R8,file.get_buffer(262144))
	remap = Image.create_from_data(256,256,false,Image.FORMAT_R8,file.get_buffer(extra)) if extra else null
	colors = Image.create_from_data(256,256,false,Image.FORMAT_RGB8,file.get_buffer(196608))
	return true

func frame_at(seconds: float) -> int:
	return floori(seconds*36/maxi(1,ticks_per_frame)+1e-6)%frames.get_height()

# The two faces of a sign can use opposite diagonals. Match the four
# corners of a vertical rectangle, never just a pair of triangles.
static func sign_normals(points: PackedVector3Array, pose: Transform3D, mirrored: bool) -> PackedVector2Array:
	var panels := {}
	var normals := PackedVector2Array()
	normals.resize(points.size())
	for i in range(0,points.size(),3):
		var a := points[i]
		var b := points[i+1]
		var c := points[i+2]
		var lo := minf(a.y,minf(b.y,c.y))
		var hi := maxf(a.y,maxf(b.y,c.y))
		if hi==lo or (a.y!=lo and a.y!=hi) or (b.y!=lo and b.y!=hi) or (c.y!=lo and c.y!=hi):
			continue
		var p := Vector2(a.x,a.z)
		var q := Vector2(b.x,b.z)
		var r := Vector2(c.x,c.z)
		if p==q:
			q = r
		elif p!=r and q!=r:
			continue
		if p==q:
			continue
		var key := [p,q,lo,hi] if p<q else [q,p,lo,hi]
		if not panels.has(key):
			panels[key] = []
		panels[key].append(i)
	for ids: Array in panels.values():
		if ids.size()!=4:
			continue
		var directions := PackedVector2Array()
		var sum := Vector2.ZERO
		var corners := [{},{}]
		for i: int in ids:
			var a := pose.basis*(points[i+1]-points[i])
			var b := pose.basis*(points[i+2]-points[i])
			var cross := a.cross(b)
			var n := Vector2(cross.x,cross.z).normalized()
			if mirrored:
				n = -n
			var face := 0 if directions.is_empty() or n.dot(directions[0])>0 else 1
			for corner in 3:
				corners[face][points[i+corner]] = true
			sum += n
			directions.append(n)
		if corners[0].size()!=4 or corners[1].size()!=4:
			continue
		if not sum.is_zero_approx() or directions.has(Vector2.ZERO):
			continue
		for j in 4:
			for corner in 3:
				normals[ids[j]+corner] = directions[j]
	return normals

# Join three unmatched edges only when the missing face is a narrow seam.
# Reuse the longest edge's UVs. No changes to SRF, jumps or road barriers.
static func seal(arrays: Array, solid: PackedInt32Array) -> int:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var sides: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var vertex := {}
	var edges := {}
	for i in range(0,points.size(),3):
		if points[i]==points[i+1] or points[i]==points[i+2] or points[i+1]==points[i+2]:
			continue
		for j in 3:
			var p := points[i+j]
			if not vertex.has(p):
				vertex[p] = i+j
		for j in 3:
			var a: int = vertex[points[i+j]]
			var b: int = vertex[points[i+(j+1)%3]]
			var key := Vector2i(mini(a,b),maxi(a,b))
			edges[key] = -1 if edges.has(key) else i+j
	var links := {}
	for key: Vector2i in edges:
		var id: int = edges[key]
		if id<0 or coords[id].x<0 or sides[id]!=Vector2.ZERO:
			continue
		var candidate := solid.bsearch(id)
		if candidate>=solid.size() or solid[candidate]!=id:
			continue
		if not links.has(key.x):
			links[key.x] = []
		links[key.x].append(key.y)
	var added := 0
	var used := {}
	for a: int in links:
		for b: int in links[a]:
			if not links.has(b):
				continue
			for c: int in links[b]:
				if c not in links[a]:
					continue
				var ring := [Vector2i(a,b),Vector2i(b,c),Vector2i(a,c)]
				if used.has(ring[0]) or used.has(ring[1]) or used.has(ring[2]):
					continue
				var longest := 0.0
				var edge := -1
				var other := -1
				for key: Vector2i in ring:
					var d := points[key.x].distance_squared_to(points[key.y])
					if d>longest:
						longest = d
						edge = edges[key]
						other = a+b+c-key.x-key.y
				var end := edge-edge%3+(edge+1)%3
				var opposite := edge-edge%3+(edge+2)%3
				var line := points[end]-points[edge]
				var v := points[other]-points[edge]
				var t := line.dot(v)/longest
				var gap := (v-line*t).length()
				if points[opposite]==points[other] or gap<0.0001 or gap>minf(0.9,0.12*sqrt(longest)):
					continue
				var start := points.size()
				points.append_array(PackedVector3Array([points[edge],points[end],points[other]]))
				coords.append_array(PackedVector2Array([coords[edge],coords[end],coords[edge].lerp(coords[end],t)]))
				solid.append_array(PackedInt32Array([start,start+1,start+2]))
				for key: Vector2i in ring:
					used[key] = true
				added += 1
	sides.resize(points.size())
	arrays[Mesh.ARRAY_TEX_UV2] = sides
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = coords
	return added

# Keep the collision mesh and the editable scene resources unchanged. The two
# draw lists reuse the same local coordinates, including on moving scenery.
# The four type-300 hovercraft have an open, eight-point skirt. Reuse
# its rim (including the rubber texture) only in the opaque draw list.
# Actor collision and the original shade indices keep their own geometry.
func _skirt(points: PackedVector3Array, solid: PackedInt32Array) -> bool:
	var low := INF
	for p in points:
		low = minf(low,p.y)
	var rim := {}
	for i in solid:
		if absf(points[i].y-low)<0.001:
			rim[Vector2(points[i].x,points[i].z)] = i
	if rim.size()!=8:
		return false
	var center := Vector2.ZERO
	for p: Vector2 in rim:
		center += p/8
	var ring := rim.keys()
	ring.sort_custom(func(a: Vector2,b: Vector2): return (a-center).angle()<(b-center).angle())
	var floor_ids := Geometry2D.triangulate_polygon(PackedVector2Array(ring))
	if floor_ids.size()!=18:
		return false
	for i in floor_ids:
		solid.append(rim[ring[i]])
	return true

func _split(node: MeshInstance3D, ids: PackedInt32Array, paint: ShaderMaterial, shade: ShaderMaterial,
		traffic := false, terrain := false, mirrored := false) -> void:
	var arrays := node.mesh.surface_get_arrays(0)
	if terrain:
		arrays[Mesh.ARRAY_TEX_UV2] = sign_normals(arrays[Mesh.ARRAY_VERTEX],node.transform,mirrored)
	if traffic:
		# Broad, flat contact polygons below the train and road traffic
		# have only one UV each. Keep the full mesh for collisions.
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		for j in range(0,points.size(),3):
			if uv[j]!=uv[j+1] or uv[j]!=uv[j+2]:
				continue
			var a := points[j+1]-points[j]
			var b := points[j+2]-points[j]
			if maxf(absf(a.y),absf(b.y))>0.022 or absf(a.cross(b).y)<1.0:
				continue
			for i in 3:
				uv[j+i] = Vector2(0,-1)
			ids.append(j/3)
		if ids.is_empty():
			return
		arrays[Mesh.ARRAY_TEX_UV] = uv
		node.set_meta("shadow_faces",ids.size())
	var count: int = arrays[Mesh.ARRAY_VERTEX].size()/3
	if ids.size()==count:
		node.material_override = shade
		return
	var solid := PackedInt32Array()
	var overlay := PackedInt32Array()
	var cursor := 0
	for i in count:
		var dest := solid
		if cursor<ids.size() and i==ids[cursor]:
			dest = overlay
			cursor += 1
		dest.append(3*i)
		dest.append(3*i+1)
		dest.append(3*i+2)
	if terrain:
		node.set_meta("seams",seal(arrays,solid))
	var actor := node.get_parent() as Moving
	if actor and actor.kind==300 and count==74 and ids.size()==20 and _skirt(arrays[Mesh.ARRAY_VERTEX],solid):
		node.set_instance_shader_parameter("opaque_skirt",true)
	var split := ArrayMesh.new()
	arrays[Mesh.ARRAY_INDEX] = solid
	split.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	split.surface_set_material(0,paint)
	arrays[Mesh.ARRAY_INDEX] = overlay
	split.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	split.surface_set_material(1,shade)
	node.material_override = null
	node.mesh = split

func apply(models: Array[MeshInstance3D], paint: ShaderMaterial, mirrored := false) -> ShaderMaterial:
	if models.size()!=actors+1 or not models[0] or models[0].mesh.surface_get_array_len(0)!=3*faces:
		return null
	for id in groups:
		var node := models[id]
		if not node or not node.mesh or node.mesh.get_surface_count()!=1 \
				or node.mesh.surface_get_array_index_len(0)>0 or 3*groups[id][-1]+2>=node.mesh.surface_get_array_len(0):
			return null
	var shade := ShaderMaterial.new()
	shade.shader = preload("shade.gdshader")
	shade.render_priority = -10
	shade.set_shader_parameter("indices",ImageTexture.create_from_image(masks))
	shade.set_shader_parameter("cube",ImageTexture.create_from_image(conversion))
	shade.set_shader_parameter("shades",ImageTexture.create_from_image(colors))
	if frames.get_height()>1:
		var tiles := ImageTexture.create_from_image(frames)
		for mat in [paint,shade]:
			mat.set_shader_parameter("tiles",tiles)
			mat.set_shader_parameter("frame",0)
	for id in groups:
		_split(models[id],groups[id],paint,shade,false,id==0,mirrored)
	for i in range(1,models.size()):
		var node := models[i]
		if not node or groups.has(i) or not node.mesh or node.mesh.get_surface_count()!=1:
			continue
		var actor := node.get_parent() as Moving
		if actor and actor.kind==300 and actor.contact_enabled and node.mesh.surface_get_array_index_len(0)==0:
			_split(node,PackedInt32Array(),paint,shade,true)
	return shade
