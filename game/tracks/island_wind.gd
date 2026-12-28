extends RefCounted
## Only the display mesh changes. Keep the original vertex positions for
## collision, the minimap, lamp mounts and the indexed shade layer.
const STEPS := 8
const FLAGS := [137,168,184,185,186]
# Both split-screen views use the same gusts. Leave the racing RNG alone.
static var phase := float(Time.get_ticks_usec()%100000000)/100000.0

static func tile(uv: Vector2) -> int:
	var cell := Vector2i(uv*16)
	return cell.y*16+cell.x

static func prepare(arrays: Array, solid: PackedInt32Array) -> PackedInt32Array:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var sides: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var weights := PackedColorArray()
	weights.resize(points.size())
	weights.fill(Color.WHITE)
	var trunks := {}
	var trunk_indices := PackedInt32Array()
	var indices := PackedInt32Array()
	for i in range(0,solid.size(),3):
		var first := solid[i]
		var id := tile(coords[first])
		if id in FLAGS:
			_cloth(first,id,points,coords,sides,weights,indices)
			continue
		for j in 3:
			var k := solid[i+j]
			indices.append(k)
			if id==83:
				# The trunk's middle ring is both top and bottom in the atlas.
				trunk_indices.append(k)
				var edge := 1 if fposmod(coords[k].y*16,1.0)>0.5 else 2
				trunks[points[k]] = trunks.get(points[k],0)|edge
			elif id in [97,98,99]:
				# The shared edge of two frond segments must move as one.
				var root := fposmod(coords[k].y*16,1.0)>0.5
				var segment := 2 if id==98 else (1 if id==97 else 0)
				weights[k] = Color(1.0,(segment+int(not root))/3.0,0,0)
	for k in trunk_indices:
		var ring: int = trunks[points[k]]
		weights[k] = Color(0.0 if ring==1 else (0.32 if ring==3 else 1.0),0,0,0)
	arrays[Mesh.ARRAY_COLOR] = weights
	return indices

static func _cloth(first: int, id: int, points: PackedVector3Array, coords: PackedVector2Array,
		sides: PackedVector2Array, weights: PackedColorArray, indices: PackedInt32Array) -> void:
	var a := points[first]
	var b := points[first+1]
	var c := points[first+2]
	var normal := (b-a).cross(c-a).slide(Vector3.UP).normalized()
	# Opposite sides use different diagonals. Subdivide only one sheet
	# so folds cannot reveal a second, independently moving surface.
	var reversed_face := normal.x<0 or (normal.x==0 and normal.z<0)
	if id==168:
		# The mast pennants have one upside-down print. Keep the upright
		# one, with the transparent tip pointing away from the pole.
		if (b.y-a.y)*(coords[first+1].y-coords[first].y)+(c.y-a.y)*(coords[first+2].y-coords[first].y)>0:
			return
		if reversed_face:
			normal = -normal
	elif reversed_face:
		return
	var start := points.size()
	var freedom := Vector3.ZERO
	for corner in 3:
		var t := coords[first+corner]*16
		# Star pennants attach to vertical poles, banners to horizontal arms.
		freedom[corner] = float(fposmod(t.x if id==168 else t.y,1.0)>0.5)
	for row in STEPS+1:
		var length := STEPS+1-row
		for col in length:
			var u := float(col)/STEPS
			var v := float(row)/STEPS
			var w := 1.0-u-v
			var uv := coords[first]*w+coords[first+1]*u+coords[first+2]*v
			var point := a*w+b*u+c*v
			var free := freedom.dot(Vector3(w,u,v))
			if id in [185,186]:
				# The two halves of the chequered banner meet at the centre.
				var along := smoothstep(0.04,0.96,fposmod(uv.x*16,1.0))
				free *= along if id==185 else 1.0-along
			points.append(point)
			coords.append(uv)
			# The shared sheet must not inherit one-sided sign culling.
			sides.append(Vector2.ZERO)
			weights.append(Color(free,normal.x*0.5+0.5,normal.z*0.5+0.5,0.5))
			var k := start+col
			if col<length-1:
				indices.append_array(PackedInt32Array([k,k+1,k+length]))
			if col<length-2:
				indices.append_array(PackedInt32Array([k+1,k+length+1,k+length]))
		start += length
