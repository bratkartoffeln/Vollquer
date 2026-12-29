extends RefCounted
## Eigen. The original section endpoints stay fixed. All users of an edge,
## including the verge and collision mesh, share its intermediate samples.
const Rails = preload("rails.gd")
const Relief = preload("canada_relief.gd")
const Harbour = preload("tokyo_harbour.gd")
const STEPS := 6

class Bend:
	var start: Vector3
	var points := PackedVector3Array()

	func _init(a: Vector3, b: Vector3, u: Vector3, v: Vector3) -> void:
		start = a
		points.append(a)
		for j in range(1,STEPS):
			var t := float(j)/STEPS
			points.append(a.lerp(b,t)+t*(1.0-t)*u.lerp(v,t))
		points.append(b)

	func at(a: Vector3, i: int) -> Vector3:
		return points[i if a==start else STEPS-i]

	func relax(factor: float) -> void:
		for i in range(1,STEPS):
			var linear := start.lerp(points[-1],float(i)/STEPS)
			points[i] = linear.lerp(points[i],factor)

var harbour: Harbour
var bends := {}
var widths := {}
var codes := {}
var changes := {}
var neighbours := {}
var tapers := {}
var anchors := {}
var pavement := {}
var linked := {}
var patches := {}
var uv_weights := {}

static func _key(a: Vector3, b: Vector3) -> Array:
	return [a,b] if a<b else [b,a]

static func _flat(p: Vector3) -> Vector3:
	return Vector3(p.x,0,p.z)

# Bisect the two unit tangents, allowing for different distances between
# gates on either side of a bend. Sharp corners at forks stay pinned.
func _handle(a: Vector3, b: Vector3) -> Vector3:
	var sides: Array = neighbours.get(a,[])
	if sides.size()!=2:
		return Vector3.ZERO
	var next: Vector3 = tapers.get(_key(a,b),b)
	var before := _flat(a-(sides[0] if sides[1]==next else sides[1])).normalized()
	var along := _flat(b-a)
	if before.dot(along.normalized())<0.24:
		return Vector3.ZERO
	return ((before+along.normalized()).normalized()*along.length()-along).limit_length(5.2)

func _link(a: Vector3, b: Vector3, u: Vector3, v: Vector3) -> void:
	if maxf(u.length_squared(),v.length_squared())<0.012:
		return
	bends[_key(a,b)] = Bend.new(a,b,u,v)

# Where a shoulder widens into a triangular turnout, the main lane still
# runs between two gates. Trace that lane past the extra outside corner.
func _turnout(sides: Array, joints: Dictionary) -> Array:
	var main := []
	var ends := []
	var tip := Vector3.INF
	for edge: Array in sides:
		if joints[edge[0]].size()==2 and joints[edge[1]].size()==2:
			main.append(edge)
			continue
		var j := int(joints[edge[0]].size()==2)
		if joints[edge[j]].size()!=1 or joints[edge[1-j]].size()!=2 or (tip.is_finite() and tip!=edge[j]):
			return sides
		tip = edge[j]
		ends.append(edge[1-j])
	if main.size()!=1 or ends.size()!=2 or joints[ends[0]]==joints[ends[1]]:
		return sides
	tapers[_key(ends[0],ends[1])] = tip
	for end: Vector3 in ends:
		if _flat(end-tip).length()>8.0:
			_link(end,tip,_handle(end,tip),Vector3.ZERO)
	return [main[0],ends]

func _pavement(road: PackedVector3Array, sectors: PackedInt32Array, surfaces: PackedByteArray, route: PackedVector3Array) -> void:
	var exposed := {}
	var groups := {}
	var joints := {}
	for i in sectors.size():
		var id := sectors[i]
		var tri := [road[i*3],road[i*3+1],road[i*3+2]]
		codes[tri] = surfaces[i]
		if not groups.has(id):
			groups[id] = []
		groups[id].append(tri)
		for j in 3:
			var a: Vector3 = tri[j]
			pavement[a] = true
			var key := _key(a,tri[j-1])
			exposed[key] = -2 if exposed.has(key) else id
			if not joints.has(a):
				joints[a] = {}
			joints[a][id] = true
	var boundaries := {}
	for edge: Array in exposed:
		var id: int = exposed[edge]
		if id<0 or edge[0]==edge[1]:
			continue
		if not boundaries.has(id):
			boundaries[id] = []
		boundaries[id].append(edge)
		for j in 2:
			if not neighbours.has(edge[j]):
				neighbours[edge[j]] = []
			neighbours[edge[j]].append(edge[1-j])
	for id: int in boundaries:
		var sides: Array = boundaries[id]
		# Do not round transverse boundaries of ramps, gaps or open junctions.
		for e: Array in sides:
			if joints[e[0]].size()==2 and joints[e[1]].size()==2 and joints[e[0]]!=joints[e[1]]:
				_link(e[0],e[1],_handle(e[0],e[1]),_handle(e[1],e[0]))
		if sides.size()==3:
			sides = _turnout(sides,joints)
		if sides.size()!=2:
			continue
		var forward := route[(id+1)%route.size()]-route[id%route.size()]
		var flip := int(forward.dot(sides[0][1]-sides[0][0])<0)
		var a: Vector3 = sides[0][flip]
		var b: Vector3 = sides[0][1-flip]
		var c: Vector3 = sides[1][0]
		var d: Vector3 = sides[1][1]
		if (b-a).dot(d-c)<0:
			c = sides[1][1]
			d = sides[1][0]
		if _flat(b-a).normalized().dot(_flat(d-c).normalized())<0.7:
			continue
		if joints[a].size()!=2 or joints[b].size()!=2 or joints[a]!=joints[c] or joints[b]!=joints[d] or joints[a]==joints[b]:
			continue
		# Interpolate the offset across a section, including its diagonals.
		# Asphalt, shoulder and painted lines then follow one continuous arc.
		var au := _handle(a,b)
		var bu := _handle(b,a)
		var cu := _handle(c,d)
		var du := _handle(d,c)
		var signum := signf((b-a).cross(c-a).y)
		for tri: Array in groups[id]:
			for j in 3:
				var p: Vector3 = tri[j]
				var q: Vector3 = tri[j-1]
				if joints[p]!=joints[a]:
					p = tri[j-1]
					q = tri[j]
				if joints[p]!=joints[a] or joints[q]!=joints[b]:
					continue
				var x := _fraction(a,c,p)
				var y := _fraction(b,d,q)
				widths[p] = (x-0.5)*_flat(c-a).length()*signum
				widths[q] = (y-0.5)*_flat(d-b).length()*signum
				_link(p,q,au.lerp(cu,x),bu.lerp(du,y))
	# A dividing wall can already touch the navigation line where two
	# branches merge. Do not bend it further into the approach.
	for id: int in boundaries:
		if id+1>=route.size():
			continue
		for edge: Array in boundaries[id]:
			if not bends.has(edge):
				continue
			var pair := Geometry3D.get_closest_points_between_segments(
					_flat(edge[0]),_flat(edge[1]),_flat(route[id]),_flat(route[id+1]))
			if pair[0].distance_to(pair[1])<1.5:
				bends[edge].relax(0.0)

static func _fraction(a: Vector3, b: Vector3, p: Vector3) -> float:
	var across := _flat(b-a)
	return clampf(across.dot(p-a)/maxf(0.001,across.length_squared()),0,1)

# Give the top of a kerb, bank or retaining wall the same curve as its
# foot. Fade into the landscape and leave the far end of each patch fixed.
func _banks(v: PackedVector3Array) -> void:
	# A short retaining wall often consists of three parallel rings.
	# Walk its end faces as well so the coping tracks the foot of the wall.
	for ring in 3:
		_anchor_ring(v,ring)
	_follow_edges(v)

# Some original cliffs consist of two short faces meeting one long road
# edge. Do not bow the long edge out through a separate bank at a T-joint.
func _pin_junctions(level, v: PackedVector3Array) -> void:
	if not level.surface_grid:
		return
	var contacts := {}
	for i in level.contact_ids.size():
		if (level.contact_ids[i]&255) not in [80,90,110,131]:
			continue
		for j in 3:
			contacts[_key(v[i*3+j],v[i*3+(j+1)%3])] = true
	for edge: Array in bends:
		if not neighbours.has(edge[0]) or edge[1] not in neighbours[edge[0]]:
			continue
		var bow: Bend = bends[edge]
		# Short hairpins can share the wall foot and still run into a
		# second face above it. Check right up to each end on these spans.
		var tight: bool = edge[0].distance_to(edge[1])<8.0
		if not tight and contacts.has(edge):
			continue
		var margin := 1 if tight else 2
		for i in range(margin,STEPS+1-margin):
			var p := bow.points[i]
			var original: Vector3 = bow.start.lerp(bow.points[-1],float(i)/STEPS)
			if p.distance_to(original)<0.12:
				continue
			var probe: Vector2 = level.surface_grid.probe(p,level.reflected)
			var height := probe.y-p.y
			var separate := not contacts.has(edge) and int(probe.x) in [80,90,110] and absf(height)<2.0
			if separate or (tight and int(probe.x)==90 and height>2.0 and height<3.0):
				bow.relax(0.0)
				break

func _anchor_ring(v: PackedVector3Array, ring: int) -> void:
	for i in range(0,v.size(),3):
		for j in 3:
			var a := v[i+j]
			if (ring==0 and not neighbours.has(a)) or (ring>0 and not anchors.has(a)):
				continue
			var source: Vector3 = anchors.get(a,a)
			for k in [1,2]:
				var p := v[i+(j+k)%3]
				if pavement.has(p) or source.distance_squared_to(p)>49:
					continue
				if not anchors.has(p) or p.distance_squared_to(source)<p.distance_squared_to(anchors[p]):
					anchors[p] = source

func _follow_edges(v: PackedVector3Array) -> void:
	for i in range(0,v.size(),3):
		for j in 3:
			var a := v[i+j]
			var b := v[i+(j+1)%3]
			if not anchors.has(a) and not anchors.has(b):
				continue
			if bends.has(_key(a,b)):
				continue
			var x: Vector3 = anchors.get(a,a)
			var y: Vector3 = anchors.get(b,b)
			var link: Bend = bends.get(_key(x,y))
			if not link or _flat(b-a).normalized().dot(_flat(y-x).normalized())<0.55:
				continue
			var bow := Bend.new(a,b,Vector3.ZERO,Vector3.ZERO)
			var wa := 1.0-smoothstep(2.5,7.0,a.distance_to(x))
			var wb := 1.0-smoothstep(2.5,7.0,b.distance_to(y))
			for k in range(1,STEPS):
				var t := float(k)/STEPS
				bow.points[k] += (link.at(x,k)-x.lerp(y,t))*lerpf(wa,wb,t)
			bends[_key(a,b)] = bow
			if minf(wa,wb)>0.98:
				if not linked.has(link):
					linked[link] = [link]
				linked[link].append(bow)
				linked[bow] = linked[link]

# Consecutive rows span both long edges, including the shared diagonal.
# A lone curved edge in the surrounding terrain fans to the opposite tip.
func _split(tri: Array, weights: PackedVector3Array) -> PackedVector3Array:
	var cuts := []
	var n := 0
	var pivot := 0
	for j in 3:
		var bow: Bend = bends.get(_key(tri[j],tri[(j+1)%3]))
		cuts.append(bow)
		if bow:
			n += 1
			pivot = j
	var out := PackedVector3Array()
	if n==0 or (tri[1]-tri[0]).cross(tri[2]-tri[0]).length_squared()<0.000001:
		return out
	if n==2:
		pivot = (cuts.find(null)+2)%3
	var axis := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
	if n==3:
		var center: Vector3 = (tri[0]+tri[1]+tri[2])/3
		for j in 3:
			var cut: Bend = cuts[j]
			for i in STEPS:
				out.append_array([cut.at(tri[j],i),cut.at(tri[j],i+1),center])
				weights.append_array([axis[j].lerp(axis[(j+1)%3],float(i)/STEPS),axis[j].lerp(axis[(j+1)%3],float(i+1)/STEPS),Vector3.ONE/3])
		return out
	var other := (pivot+1)%3
	var tip := (pivot+2)%3
	var l: Bend = cuts[pivot]
	var r: Bend = cuts[tip]
	var a: Vector3 = tri[pivot]
	var p := a
	var q: Vector3 = a if r else tri[tip]
	var u: Vector3 = axis[pivot]
	var w: Vector3 = u if r else axis[tip]
	for i in range(1,STEPS+1):
		var t := float(i)/STEPS
		var b := l.at(a,i)
		var v: Vector3 = axis[pivot].lerp(axis[other],t)
		var c := r.at(a,i) if r else q
		var z: Vector3 = axis[pivot].lerp(axis[tip],t) if r else w
		out.append_array([p,b,c])
		weights.append_array([u,v,z])
		if r and i>1:
			out.append_array([p,c,q])
			weights.append_array([u,z,w])
		p = b
		q = c
		u = v
		w = z
	return out

# Eight filler triangles stitch the long back of the lighthouse parapet
# to pairs of shorter cliff edges. Keep this joint fixed while the coping
# and the road-facing side of the wall follow the upper hairpin.
func _lighthouse_wall(v: PackedVector3Array, uv: PackedVector2Array,
		solid: PackedInt32Array, original_vertices: int) -> Dictionary:
	var walls := {}
	for i in range(0,solid.size(),3):
		var a := solid[i]
		var cell := Vector2i(uv[a]*16)
		if cell.x+16*cell.y not in [230,231,244,245]:
			continue
		var b := solid[i+1]
		var c := solid[i+2]
		var mid := (v[a]+v[b]+v[c])/3.0
		if absf(absf(mid.x)-201.0)>36.0 or absf(mid.z+23.0)>22.0:
			continue
		if a>=original_vertices:
			for j in 3:
				var edge := _key(v[solid[i+j]],v[solid[i+(j+1)%3]])
				if bends.has(edge):
					bends[edge].relax(0.0)
		else:
			var n := (v[b]-v[a]).cross(v[c]-v[a])
			if absf(n.y)<0.2*n.length():
				walls[i] = true
	return walls

# Thin slivers at forks or the foot of a cliff can fold back on themselves.
# Limit the shared curve on both faces rather than cutting a hole in the bank.
func _limit(v: PackedVector3Array, solid: PackedInt32Array, walls := {}, fixed := {}) -> void:
	var adjacent := {}
	var queue := {}
	for i in range(0,solid.size(),3):
		var tri := [v[solid[i]],v[solid[i+1]],v[solid[i+2]]]
		for k in 3:
			var bend: Bend = bends.get(_key(tri[k],tri[k-1]))
			if bend and not fixed.has(bend):
				if not adjacent.has(bend):
					adjacent[bend] = []
				adjacent[bend].append(i)
				queue[i] = tri
	for pass_id in 8:
		var problem := {}
		for i: int in queue:
			var tri: Array = queue[i]
			var n: Vector3 = (tri[1]-tri[0]).cross(tri[2]-tri[0])
			if codes.has(tri) and absf(n.y)>0.2*n.length():
				n = Vector3.UP*n.y
			var weights := PackedVector3Array()
			var part := _split(tri,weights)
			patches[i] = part
			uv_weights[i] = weights
			# A near-vertical parapet can lean past vertical as its top
			# curves out. Its 3D normal still has to face the original way.
			var check_height := absf(n.y)>0.05 and not walls.has(i)
			for j in range(0,part.size(),3):
				var normal := (part[j+1]-part[j]).cross(part[j+2]-part[j])
				if n.dot(normal)<0.001*n.length_squared() or (check_height and n.y*normal.y<0):
					for k in 3:
						var bend: Bend = bends.get(_key(tri[k],tri[k-1]))
						if bend and not fixed.has(bend):
							for shared: Bend in linked.get(bend,[bend]):
								problem[shared] = true
					break
		if problem.is_empty():
			break
		queue.clear()
		if pass_id==7:
			break
		for bend: Bend in problem:
			bend.relax(0.55 if pass_id<5 else 0.0)
			for i: int in adjacent.get(bend,[]):
				queue[i] = [v[solid[i]],v[solid[i+1]],v[solid[i+2]]]

func _render(level, terrain: MeshInstance3D) -> void:
	var mesh := terrain.mesh
	var arrays := mesh.surface_get_arrays(0)
	var xyz: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var signs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var planes: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var colors = arrays[Mesh.ARRAY_COLOR]
	var solid: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var pose := terrain.transform
	var inverse := pose.affine_inverse()
	var indices := PackedInt32Array()
	var v := pose*xyz
	var outcrops := PackedVector3Array()
	_pin_junctions(level,v)
	_banks(v)
	var relief: Relief
	var walls := {}
	var contact_bends := {}
	var contact_patches := {}
	var fixed := {}
	var palms: bool = level.has_node("IslandPalms")
	var firs: bool = level.course_index==4 and level.has_node("AlpineForest")
	if level.course_index==6:
		harbour = Harbour.new()
		level.harbour = harbour
	if level.course_index in [0,1,2,3,4,5,6]:
		relief = Relief.new()
		relief.gold_rush = level.course_index==1
		relief.rainforest = level.course_index==3
		relief.alpine = level.course_index==4
		relief.volcanic = level.course_index==5
		relief.tokyo = level.course_index==6
		if relief.volcanic or relief.tokyo:
			# Cape Thor and Tokyo use decorative scenery as flight contacts.
			# Keep the existing road bends and contact planes independent
			# of the extra triangles on the render mesh.
			_limit(v,solid)
			contact_bends = bends.duplicate()
			contact_patches = patches.duplicate()
			for bend: Bend in bends.values():
				fixed[bend] = true
		if level.course_index==2:
			relief.island_vertices = level.layers.faces*3
			walls = _lighthouse_wall(v,coords,solid,relief.island_vertices)
		relief.prepare(self,v,coords,solid,level.reflected)
	_limit(v,solid,walls,fixed)
	if relief:
		relief.refine(self,v,solid)
		relief.shore(self,terrain,level.paint)
		colors = relief.shading(v,coords,solid,colors if colors!=null else PackedColorArray())
		if relief.volcanic or relief.tokyo:
			bends = contact_bends
	for i in range(0,solid.size(),3):
		var a := solid[i]
		var b := solid[i+1]
		var c := solid[i+2]
		if relief:
			var tile := relief.tile_id(coords[a])
			if harbour and tile in [11,182,183,238]:
				var face := floori(a/3.0)
				var contact: int = level.contact_ids[face]&255 if face<level.contact_ids.size() else 0
				if harbour.take(tile,contact,[v[a],v[b],v[c]],patches.get(i,PackedVector3Array())):
					continue
			if relief.volcanic and tile==208:
				# Two turf triangles were mapped to the back of a yellow
				# container. A third lies exactly on top of a timber gable.
				if a==384 and relief.tile_id(coords[213])==173 and v[a]==v[213] and v[b]==v[214] and v[c]==v[215]:
					continue
				if a in [375,378] and v[a].z>169.0 and v[a].z<176.0:
					for k in [a,b,c]:
						coords[k] += Vector2(6,-7)/relief.atlas_size
			# Keep the separate seam repair at the foot of the first rock.
			# The moving boulders also use tile 255 but have no area here.
			if relief.gold_rush and tile==255 and a<level.layers.faces*3 and v[a]!=v[b]:
				outcrops.append_array([v[a],v[b],v[c]])
				continue
			# Replacement plants use the original vertices as anchors.
			if (level.course_index==0 and tile in [75,119]) or (relief.gold_rush and tile in [97,103]) \
					or (palms and tile in [83,97,98,99]) or (firs and tile in [129,130,131,144,145,146]):
				continue
		var tri := [v[a],v[b],v[c]]
		var code: int = codes.get(tri,-1)
		# The contact list includes scenery such as the back of Canada's
		# waterfall chevrons. Keep the existing side test and black masks.
		if code>=0 and code<30 and coords[a].x>=0.0 and signs[a]==Vector2.ZERO:
			for k: int in [a,b,c]:
				signs[k] = Vector2(2.2+0.03*(code%10),widths.get(v[k],0.0))
				if relief and relief.rock_rim.has(v[k]):
					colors[k].r = 0.0
		if not patches.has(i) or patches[i].is_empty():
			indices.append_array([a,b,c])
			continue
		var points: PackedVector3Array = patches[i]
		var weights: PackedVector3Array = uv_weights[i]
		if relief and (relief.volcanic or relief.tokyo):
			if contact_patches.has(i):
				changes[tri] = contact_patches[i]
		else:
			changes[tri] = points
		for j in points.size():
			var w := weights[j]
			indices.append(xyz.size())
			xyz.append(inverse*points[j])
			coords.append(coords[a]*w.x+coords[b]*w.y+coords[c]*w.z)
			signs.append(signs[a]*w.x+signs[b]*w.y+signs[c]*w.z)
			planes.append(planes[a])
			if colors!=null:
				colors.append(colors[a]*w.x+colors[b]*w.y+colors[c]*w.z if relief else Color.WHITE)
	arrays[Mesh.ARRAY_VERTEX] = xyz
	arrays[Mesh.ARRAY_TEX_UV] = coords
	arrays[Mesh.ARRAY_TEX_UV2] = signs
	arrays[Mesh.ARRAY_CUSTOM0] = planes
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var result := ArrayMesh.new()
	var flags := Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
	result.surface_set_material(0,level.paint)
	for i in range(1,mesh.get_surface_count()):
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,mesh.surface_get_arrays(i),[],{},flags)
		result.surface_set_material(i,mesh.surface_get_material(i))
	terrain.mesh = result
	if harbour:
		harbour.attach(terrain,level.paint)
	if not outcrops.is_empty():
		preload("gold_rocks.gd").fixed(level,terrain,outcrops,changes)

func _walls(faces: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(0,faces.size(),6):
		var a := faces[i]
		var b := faces[i+1]
		var bend: Bend = bends.get(_key(a,b))
		if not bend:
			out.append_array(faces.slice(i,i+6))
			continue
		for j in STEPS:
			var p := bend.at(a,j)
			var q := bend.at(a,j+1)
			var top := p+(faces[i+2]-a)
			out.append_array([p,q,top,q,q+(faces[i+4]-b),top])
	return out

# These are one-sided repairs identified on the *original* spans. Running
# the endpoint detector again on each short segment would drop the middle
# of a repaired wall or close a deliberately open upper deck.
func _boundaries(old: Rails, rails: Rails) -> void:
	for a: Vector3 in old.lower_only:
		for b: Vector3 in old.lower_only[a]:
			var bow: Bend = bends.get(_key(a,b))
			if bow:
				for i in STEPS:
					rails._lower_only(bow.at(a,i),bow.at(a,i+1))
			else:
				rails._lower_only(a,b)
	for id in old.outward.size():
		var a := old.repairs[id*2]
		var b := old.repairs[id*2+1]
		var bow: Bend = bends.get(_key(a,b))
		var exists := rails.indexed.has(_key(a,b)) if not bow else rails.indexed.has(_key(a,bow.at(a,1)))
		for i in (STEPS if bow else 1):
			var p := bow.at(a,i) if bow else a
			var q := bow.at(a,i+1) if bow else b
			var normal := (q-p).cross(Vector3.UP).normalized()
			rails.add(p,q,rails.outward.size(),exists)
			rails.repairs.append(p)
			rails.repairs.append(q)
			rails.outward.append(normal if normal.dot(old.outward[id])>=0 else -normal)
	rails.indexed.clear()
	rails.endpoints.clear()

func _faces(faces: PackedVector3Array, ids: PackedInt32Array, result: PackedInt32Array,
		covers := PackedByteArray(), materials := PackedByteArray()) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(0,faces.size(),3):
		var tri := [faces[i],faces[i+1],faces[i+2]]
		var patch: PackedVector3Array = changes.get(tri,PackedVector3Array())
		# Seam repair can move one visual tip without changing the source
		# face in the collision data. Match its other edges independently.
		if patch.is_empty() and (bends.has(_key(tri[0],tri[1])) or bends.has(_key(tri[1],tri[2])) or bends.has(_key(tri[2],tri[0]))):
			patch = _split(tri,PackedVector3Array())
			if not patch.is_empty():
				changes[tri] = patch
		if patch.is_empty():
			out.append_array(tri)
		else:
			out.append_array(patch)
		if not ids.is_empty():
			for j in range(0,maxi(3,patch.size()),3):
				result.append(ids[i/3])
				if not covers.is_empty():
					materials.append(covers[i/3])
	return out

func _physics(level) -> void:
	var groups := {}
	var rails := Rails.new()
	rails.map_origin = level.guardrails.map_origin
	for body in level.get_children():
		if not body is StaticBody3D or not body.get_child_count():
			continue
		var shape := body.get_child(0) as CollisionShape3D
		if not shape or not shape.shape is ConcavePolygonShape3D:
			continue
		var pose: Transform3D = body.transform*shape.transform
		var points: PackedVector3Array = pose*shape.shape.get_faces()
		if body.collision_layer==4:
			points = _walls(points)
			if not shape.disabled:
				rails.configure(points)
		elif body.has_meta("sectors") or body.has_meta("contact_code"):
			var sectors := PackedInt32Array()
			points = _faces(points,body.get_meta("sectors",PackedInt32Array()),sectors)
			if body.has_meta("sectors"):
				body.set_meta("sectors",sectors)
			else:
				if harbour:
					points = harbour.contacts(body.get_meta("contact_code"),points)
				groups[body.get_meta("contact_code")] = points
		else:
			continue
		var revised := ConcavePolygonShape3D.new()
		revised.backface_collision = shape.shape.backface_collision
		revised.set_faces(pose.affine_inverse()*points)
		shape.shape = revised
	var sectors := PackedInt32Array()
	var covers := PackedByteArray()
	level.road = _faces(level.road,level.sectors,sectors,level.surfaces,covers)
	level.sectors = sectors
	level.surfaces = covers
	rails.bridge_edges(groups)
	_boundaries(level.guardrails,rails)
	level.guardrails = rails

# Native scenes rebuild the road by concatenating one collision body per
# tyre material. The exported surface IDs still follow the source order.
# Apply the same stable grouping, retaining the tens digit for each deck.
func _materials(level) -> PackedByteArray:
	var groups := {}
	for id in level.surfaces:
		var kind: int = id%10
		if not groups.has(kind):
			groups[kind] = PackedByteArray()
		groups[kind].append(id)
	var sorted := PackedByteArray()
	for body in level.get_children():
		if body is StaticBody3D and body.has_meta("surface_code"):
			var kind: int = body.get_meta("surface_code")
			if not groups.has(kind) or groups[kind].size()!=body.get_meta("sectors",PackedInt32Array()).size():
				return level.surfaces
			sorted.append_array(groups[kind])
	return sorted if sorted.size()==level.surfaces.size() else level.surfaces

func build(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if level.rounded_roads or not terrain or not level.shade or level.sectors.size()*3!=level.road.size() or level.surfaces.size()!=level.sectors.size():
		return
	level.original_start = level.start_center()
	if level.native():
		level.surfaces = _materials(level)
	_pavement(level.road,level.sectors,level.surfaces,level.route)
	_render(level,terrain)
	_physics(level)
	level.surface_grid = preload("curve_grid.gd").refine(level.surface_grid,changes,level.reflected)
	if harbour:
		level.surface_grid = harbour.flood(level.surface_grid)
	level.rounded_roads = true
