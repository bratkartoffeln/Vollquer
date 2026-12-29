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

# Gold Rush shop prints, diamond warnings and the motel cutout.
static func _gold_sign(tile: Vector2i) -> bool:
	return (tile.y==7 and tile.x in range(12,16)) or (tile.y==8 and tile.x in range(7)) or tile==Vector2i(2,9)

# A sign may have a sloping top or a leaning post. Pair triangles by
# their shared diagonal, then require exactly the same four vertices on
# the reverse side. The two sides need not use the same diagonal.
func sign_normals(points: PackedVector3Array, uv: PackedVector2Array, pose: Transform3D,
		mirrored: bool, planes: PackedFloat32Array, course: int) -> PackedVector2Array:
	var scale := Vector2(masks.get_size())/64
	var halves := {}
	var panels := {}
	var normals := PackedVector2Array()
	normals.resize(points.size())
	planes.resize(points.size())
	for i in range(0,points.size(),3):
		var a := points[i]
		var b := points[i+1]
		var c := points[i+2]
		var cross := (b-a).cross(c-a)
		if cross.is_zero_approx() or absf(cross.y)>0.08*cross.length():
			continue
		# Diamond warnings and skewed shop signs have no reliable vertical
		# edge. Their diagonal spans both axes of the printed rectangle.
		var gold := course==1 and _gold_sign(Vector2i(uv[i]*scale))
		for j in 3:
			var corner := points[i+j]
			var p := points[i+(j+1)%3]
			var q := points[i+(j+2)%3]
			var u := p-corner
			var v := q-corner
			if absf(u.y)<absf(v.y):
				u = q-corner
				v = p-corner
			if gold:
				var span := ((uv[i+(j+1)%3]-uv[i+(j+2)%3])*scale).abs()
				if minf(span.x,span.y)<0.1:
					continue
			elif Vector2(u.x,u.z).length()>0.10*absf(u.y) or absf(v.y)>0.10*minf(absf(u.y),v.length()):
				continue
			var diagonal := [p,q] if p<q else [q,p]
			for other: int in halves.get(diagonal,[]):
				var start := other-other%3
				var n := (points[start+1]-points[start]).cross(points[start+2]-points[start])
				if n.normalized().dot(cross.normalized())<0.99 or points[other]==corner:
					continue
				var key := [p,q,corner,points[other]]
				key.sort()
				if not panels.has(key):
					panels[key] = []
				panels[key].append([start,i])
			if not halves.has(diagonal):
				halves[diagonal] = []
			halves[diagonal].append(i+j)
			break
	for corners: Array in panels:
		var pairs: Array = panels[corners]
		if pairs.size()!=2:
			continue
		# FISH and Gold Rush signs carry artwork on both sides.
		# Swap those faces on mirrored tracks to keep the writing legible.
		var tile := Vector2i(uv[pairs[0][0]]*scale)
		var reverse := Vector2i(uv[pairs[1][0]]*scale)
		var gold := course==1 and _gold_sign(tile) and _gold_sign(reverse)
		var printed := gold or (course==2 and tile==Vector2i(12,0) and reverse==tile)
		if not _sign_faces(corners,pairs,uv,scale,printed):
			continue
		var directions := PackedVector2Array()
		for pair: Array in pairs:
			var sum := Vector3.ZERO
			for i: int in pair:
				var a := pose.basis*(points[i+1]-points[i])
				var b := pose.basis*(points[i+2]-points[i])
				sum += a.cross(b)
			var n := Vector2(sum.x,sum.z).normalized()
			directions.append(-n if mirrored and not printed else n)
		if directions[0].is_zero_approx() or not (directions[0]+directions[1]).is_zero_approx():
			continue
		# Use one plane for all four triangles, even with different
		# diagonals and slightly skewed posts on opposite sides.
		var center := Vector3.ZERO
		for p: Vector3 in corners:
			center += pose*p*0.25
		var distance := directions[0].dot(Vector2(center.x,center.z))
		for j in 2:
			for i: int in pairs[j]:
				for corner in 3:
					normals[i+corner] = directions[0] if j==0 else -directions[0]
					planes[i+corner] = distance if j==0 else -distance
	return normals

# Keep existing rectangular panels. Accept skewed ones only with
# distinct atlas tiles or a known two-sided print. This excludes waves and foliage.
static func _sign_faces(corners: Array, pairs: Array, uv: PackedVector2Array, scale: Vector2, shared_print: bool) -> bool:
	var heights := {}
	var columns := {}
	for p: Vector3 in corners:
		heights[p.y] = true
		columns[Vector2(p.x,p.z)] = true
	if heights.size()==2 and columns.size()==2:
		return true
	var tiles := []
	for pair: Array in pairs:
		var tile := Vector2i(uv[pair[0]]*scale)
		if tile.x<0 or (tile in tiles and not shared_print):
			return false
		for i: int in pair:
			for j in 3:
				if Vector2i(uv[i+j]*scale)!=tile:
					return false
		tiles.append(tile)
	return true

# At the Canadian fork two adjacent rock triangles end one map height
# unit apart under a longer fence edge. Only move isolated tips when both
# triangles share the same opposite corner and all three borders are open.
static func _align_tips(points: PackedVector3Array, borders: Dictionary, unique: Dictionary) -> void:
	for a: int in borders:
		var neighbors: Dictionary = borders[a]
		for b: int in neighbors:
			if b<=a:
				continue
			var line := points[b]-points[a]
			for c: int in neighbors:
				if c==b or not unique.has(c):
					continue
				for d: int in borders[b]:
					if d==a or not unique.has(d) or neighbors[c]!=borders[b][d]:
						continue
					var delta := points[c]-points[d]
					if delta.x!=0 or delta.z!=0 or absf(absf(delta.y)-0.021)>0.0001:
						continue
					var middle := (points[c]+points[d])*0.5
					var t := line.dot(middle-points[a])/line.length_squared()
					var join := points[a]+line*t
					if t<=0.05 or t>=0.95 or middle.distance_to(join)>minf(0.9,0.12*line.length()):
						continue
					points[c] = join
					points[d] = join
					unique.erase(c)
					unique.erase(d)
					break

# At the fields in Canada, three short edges face one or two longer
# ones. Walk only open edges that progress along the same narrow strip.
static func _chain(path: Array, end: int, axis: Vector3, length: float, borders: Dictionary,
		points: PackedVector3Array, limit: int, results: Array) -> void:
	var start := points[path[0]]
	var previous := (points[path[-1]]-start).dot(axis)
	for next: int in borders[path[-1]]:
		if next==end:
			results.append(path+[end])
			continue
		if path.size()>=limit:
			continue
		var delta := points[next]-start
		var along := delta.dot(axis)
		if along<=previous or along>=length or (delta-axis*along).length()>minf(0.6,0.04*length):
			continue
		_chain(path+[next],end,axis,length,borders,points,limit,results)

static func _strips(borders: Dictionary, edges: Dictionary, used: Dictionary, points: PackedVector3Array,
		coords: PackedVector2Array, solid: PackedInt32Array) -> int:
	var added := 0
	for a: int in borders:
		for b: int in borders[a]:
			for c: int in borders[b]:
				if c==a:
					continue
				for d: int in borders[c]:
					if d<=a or d==b or borders[a].has(c) or borders[b].has(d):
						continue
					var length := points[a].distance_to(points[d])
					if length<1:
						continue
					var axis := (points[d]-points[a])/length
					if (points[b]-points[a]).dot(axis)<=0 or (points[c]-points[b]).dot(axis)<=0:
						continue
					var paths := []
					_chain([a],d,axis,length,borders,points,3,paths)
					if not paths.has([a,b,c,d]):
						continue
					for path: Array in paths:
						if path.size()>3 or b in path or c in path:
							continue
						var ring := [a,b,c,d]
						if path.size()==3:
							ring.append(path[1])
						var keys := []
						var longest := 0.0
						var edge := -1
						for j in ring.size():
							var x: int = ring[j-1]
							var y: int = ring[j]
							var key := Vector2i(mini(x,y),maxi(x,y))
							if used.has(key) or borders[x][y] in ring:
								break
							keys.append(key)
							var dist := points[x].distance_squared_to(points[y])
							if dist>longest:
								longest = dist
								edge = edges[key]
						if keys.size()!=ring.size():
							continue
						var end := edge-edge%3+(edge+1)%3
						var along := points[end]-points[edge]
						# Join the three short segments to the opposing vertex.
						var tip: int = ring[-1]
						for j in range(ring.size()-2):
							for id: int in [tip,ring[j],ring[j+1]]:
								var t := clampf(along.dot(points[id]-points[edge])/longest,0,1)
								solid.append(points.size())
								points.append(points[id])
								coords.append(coords[edge].lerp(coords[end],t))
							added += 1
						for key in keys:
							used[key] = true
	return added

# A long open edge can meet several shorter edges without sharing a
# vertex. Stitch their common interval only where two solid surfaces
# face the gap from opposite sides. Leave water, signs and drops alone.
static func _join(a: Vector3, b: Vector3, inside: Vector3, other: int,
		points: PackedVector3Array, coords: PackedVector2Array, solid: PackedInt32Array) -> int:
	var c := points[other]
	var end := other-other%3+(other+1)%3
	var d := points[end]
	var axis := (d-c).normalized()
	var length := d.distance_to(c)
	var slope := (b-a).dot(axis)
	if absf(slope)<0.975*a.distance_to(b):
		return 0
	var left := (a-c).dot(axis)
	var right := left+slope
	var lo := maxf(0,minf(left,right))
	var hi := minf(length,maxf(left,right))
	if hi-lo<0.5:
		return 0
	var p := a.lerp(b,(lo-left)/slope)
	var q := a.lerp(b,(hi-left)/slope)
	var u := c+axis*lo
	var v := c+axis*hi
	var width := maxf(p.distance_to(u),q.distance_to(v))
	if width<0.001 or width>minf(0.85,0.18*(hi-lo)):
		return 0
	var opposite := points[other-other%3+(other+2)%3]
	var side := (inside-a).slide(axis).normalized()
	if side.dot((opposite-c).slide(axis).normalized())>-0.25:
		return 0
	var gap := (u+v-p-q)*0.5
	if side.dot(gap)>0.01 or (opposite-c).slide(axis).normalized().dot(gap)<-0.01:
		return 0
	var added := 0
	for tri: Array in [[p,u,v],[p,v,q]]:
		if tri[0].distance_squared_to(tri[1])<1e-8 or tri[1].distance_squared_to(tri[2])<1e-8:
			continue
		for point: Vector3 in tri:
			solid.append(points.size())
			points.append(point)
			coords.append(coords[other].lerp(coords[end],clampf((point-c).dot(axis)/length,0,1)))
		added += 1
	return added

static func _stitch(edges: Dictionary, used: Dictionary, points: PackedVector3Array,
		coords: PackedVector2Array, solid: PackedInt32Array) -> int:
	var cells := {}
	var added := 0
	for key: Vector2i in edges:
		var id: int = edges[key]
		if used.has(key):
			continue
		var a := points[id]
		var b := points[id-id%3+(id+1)%3]
		var inside := points[id-id%3+(id+2)%3]
		if a.distance_squared_to(b)<0.25 or absf((a-b).normalized().y)>0.8:
			continue
		var start := Vector3i(((a.min(b)-Vector3.ONE)/8).floor())
		var finish := Vector3i(((a.max(b)+Vector3.ONE)/8).floor())
		var seen := {}
		for x in range(start.x,finish.x+1):
			for z in range(start.z,finish.z+1):
				var cell := Vector2i(x,z)
				if not cells.has(cell):
					cells[cell] = []
				for other: int in cells[cell]:
					if seen.has(other):
						continue
					seen[other] = true
					added += _join(a,b,inside,other,points,coords,solid)
				cells[cell].append(id)
	return added

# The Canadian grain elevators have six open bays facing the hillside.
# Join each pair of foundation corners to the eaves and ridge above
# them. Require the complete original profile before adding any faces.
static func _barn(points: PackedVector3Array, coords: PackedVector2Array, solid: PackedInt32Array) -> int:
	var columns := {}
	for p in points:
		if absf(p.z+185.85)>0.15 or absf(p.x)<36 or absf(p.x)>104.3:
			continue
		var col := roundi((absf(p.x)-36.25)/5.66)
		if absf(absf(p.x)-36.25-col*5.66)>0.5:
			continue
		if not columns.has(col):
			columns[col] = [p,p]
		var pair: Array = columns[col]
		if p.y<pair[0].y:
			pair[0] = p
		if p.y>pair[1].y:
			pair[1] = p
	if columns.size()!=13:
		return 0
	for i in 13:
		var pair: Array = columns[i]
		var low := 2.24 if i%2 else -4.0
		var high := 3.85 if i%2 else (1.18 if i%4==0 else 4.89)
		if absf(pair[0].y-low)>0.15 or absf(pair[1].y-high)>0.15:
			return 0
	for i in range(0,12,2):
		var bay: Array = columns[i]+columns[i+1]+columns[i+2]
		# Alternate the high end of each bay.
		var order := [0,1,2,0,2,4,4,2,3,4,3,5] if i%4==0 else [0,1,3,0,3,2,0,2,4,4,2,5]
		for index: int in order:
			var p: Vector3 = bay[index]
			solid.append(points.size())
			points.append(p)
			# Plain boards below the windows on the front wall.
			var u := absf(p.x)-absf(bay[0].x)
			coords.append(Vector2(843+u*1.6,436-p.y*2)/1024.0)
	return 24

# Clipping adjacent faces can join two loops at one vertex or leave
# a zero-width spur. Split those loops before triangulating the water.
static func _water_parts(poly: PackedVector2Array, parts: Array) -> void:
	if poly.size()<3:
		return
	for i in poly.size():
		for j in range(i+1,poly.size()):
			if poly[i].distance_squared_to(poly[j])<1e-8:
				_water_parts(poly.slice(i,j),parts)
				_water_parts(poly.slice(0,i)+poly.slice(j),parts)
				return
	parts.append(poly)

# The Caribbean sea ends in steps within the widescreen view. Extend
# only cells near real sea triangles. Subtract the original faces first
# so the new pieces meet their edges without a second coplanar surface.
static func _ocean(points: PackedVector3Array, coords: PackedVector2Array,
		solid: PackedInt32Array, atlas_size: Vector2) -> int:
	const STEP := 24.0
	var sea := INF
	for p in points:
		sea = minf(sea,p.y)
	var cells := {}
	var existing := {}
	for index in range(0,solid.size(),3):
		var j := solid[index]
		var a := points[j]
		var b := points[j+1]
		var c := points[j+2]
		if a.y!=sea or b.y!=sea or c.y!=sea:
			continue
		var face := PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z)])
		if absf((face[1]-face[0]).cross(face[2]-face[0]))<0.001:
			continue
		var tile := Vector2i((coords[j]+coords[j+1]+coords[j+2])*atlas_size/192)
		var water := Rect2i(8,4,4,4).has_point(tile)
		var lo := Vector2i((face[0].min(face[1]).min(face[2])/STEP).floor())
		var hi := Vector2i((face[0].max(face[1]).max(face[2])/STEP).floor())
		for x in range(lo.x,hi.x+1):
			for z in range(lo.y,hi.y+1):
				var cell := Vector2i(x,z)
				if not existing.has(cell):
					existing[cell] = []
				existing[cell].append(face)
				if water:
					for dx in range(-2,3):
						for dz in range(-2,3):
							cells[cell+Vector2i(dx,dz)] = true
	var added := 0
	for cell: Vector2i in cells:
		var origin := Vector2(cell)*STEP
		var parts := [PackedVector2Array([origin,origin+Vector2.RIGHT*STEP,
				origin+Vector2.ONE*STEP,origin+Vector2.DOWN*STEP])]
		for face: PackedVector2Array in existing.get(cell,[]):
			var rest := []
			for part: PackedVector2Array in parts:
				var pieces := Geometry2D.clip_polygons(part,face)
				# A face enclosed in a cell yields a hole, which triangulate_polygon
				# would refill. Split through the face before cutting both halves.
				if pieces.any(Geometry2D.is_polygon_clockwise):
					var mid := (face[0].x+face[1].x+face[2].x)/3
					var left := PackedVector2Array([origin,Vector2(mid,origin.y),
							Vector2(mid,origin.y+STEP),origin+Vector2.DOWN*STEP])
					var halves := Geometry2D.intersect_polygons(part,left)
					halves.append_array(Geometry2D.clip_polygons(part,left))
					for half in halves:
						rest.append_array(Geometry2D.clip_polygons(half,face))
				else:
					rest.append_array(pieces)
			parts = rest
		# Only the middle two rows contain uninterrupted open water.
		# Reflect this 4 x 2 region at its edges to avoid hard repeats.
		var u := posmod(-cell.y,8)
		var v := posmod(cell.x,4)
		var tile := Vector2(8+mini(u,7-u),5+mini(v,3-v))
		var clean := []
		for part: PackedVector2Array in parts:
			_water_parts(part,clean)
		for part: PackedVector2Array in clean:
			var triangles := Geometry2D.triangulate_polygon(part)
			for j in range(0,triangles.size(),3):
				var a := part[triangles[j]]
				var b := part[triangles[j+1]]
				var c := part[triangles[j+2]]
				if absf((b-a).cross(c-a))<0.00002:
					continue
				for p: Vector2 in [a,b,c]:
					var uv := (p-origin)/STEP
					solid.append(points.size())
					points.append(Vector3(p.x,sea,p.y))
					coords.append((tile*64+Vector2.ONE*2+Vector2(1-uv.y if u<4 else uv.y,uv.x if v<2 else 1-uv.x)*60)/atlas_size)
				added += 1
	return added

# A tile may contain a strip of grass next to an unrelated cutout.
# Restrict the opacity test to the texels actually used by this triangle.
func _opaque(coords: PackedVector2Array, first: int, cache: Dictionary) -> bool:
	var size := Vector2(masks.get_size())
	var a := coords[first]*size
	var b := coords[first+1]*size
	var c := coords[first+2]*size
	var lo := Vector2i(a.min(b).min(c).floor())
	var hi := Vector2i(a.max(b).max(c).floor())
	if lo.x<0 or lo.y<0 or hi.x>=size.x or hi.y>=size.y or lo/64!=hi/64:
		return false
	var area := Rect2i(lo,hi-lo+Vector2i.ONE)
	if not cache.has(area):
		cache[area] = not masks.get_region(area).get_data().has(0)
	return cache[area]

# A sign normal has unit length. Reserve a longer UV2 vector for solid
# artwork using palette zero as black. In Japan only the low tunnel
# floor, end wall and portals use black. Higher cutouts stay transparent.
const SOLID_BLACK := Vector2(2,0)

func _solid_black(arrays: Array, course: int) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var sides: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var scale := Vector2(masks.get_size())/64
	for j in range(0,points.size(),3):
		var tile := Vector2i((coords[j]+coords[j+1]+coords[j+2])*scale/3)
		if course==5:
			if tile!=Vector2i(2,12) and tile!=Vector2i(2,14):
				continue
		elif tile==Vector2i(12,13):
			if minf(points[j].y,minf(points[j+1].y,points[j+2].y))> -11:
				continue
		elif tile==Vector2i(15,5):
			if maxf(points[j].y,maxf(points[j+1].y,points[j+2].y))> -11:
				continue
		elif tile!=Vector2i(4,0):
			continue
		for k in 3:
			sides[j+k] = SOLID_BLACK
	arrays[Mesh.ARRAY_TEX_UV2] = sides

# Four cliff joints and one roof joint at the lighthouse have different
# top corners. Weld the render vertices before counting open edges so
# seal() can close the remaining triangles against the parapet.
static func _island_seams(points: PackedVector3Array) -> void:
	var joins := {
		Vector3(199.26,-18.438,-21.24): Vector3(199.215,-18.438,-21.24),
		Vector3(193.05,-24.675,-5.49): Vector3(192.96,-24.675,-5.67),
		Vector3(219.915,-26.481,-11.835): Vector3(219.87,-26.481,-11.88),
		Vector3(223.335,-27.3,-21.51): Vector3(223.29,-27.342,-21.51),
		Vector3(208.395,-29.274,-41.175): Vector3(208.44,-29.274,-41.175),
	}
	for i in points.size():
		var p := points[i]
		if absf(p.x)<192.0 or absf(p.x)>224.0 or p.z < -42.0 or p.z > -5.0:
			continue
		var side := Vector3(signf(p.x),1,1)
		for tip: Vector3 in joins:
			if p.is_equal_approx(tip*side):
				points[i] = joins[tip]*side
				break

# Join three unmatched edges only when the missing face is a narrow seam.
# Reuse the longest edge's UVs. No changes to SRF, jumps or road barriers.
func seal(arrays: Array, solid: PackedInt32Array, course := -1) -> int:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var sides: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	if course==2:
		_island_seams(points)
	var vertex := {}
	var unique := {}
	var edges := {}
	for i in range(0,points.size(),3):
		if points[i]==points[i+1] or points[i]==points[i+2] or points[i+1]==points[i+2]:
			continue
		for j in 3:
			var p := points[i+j]
			if not vertex.has(p):
				vertex[p] = i+j
				unique[i+j] = true
			else:
				unique.erase(vertex[p])
		for j in 3:
			var a: int = vertex[points[i+j]]
			var b: int = vertex[points[i+(j+1)%3]]
			var key := Vector2i(mini(a,b),maxi(a,b))
			edges[key] = -1 if edges.has(key) else i+j
	var links := {}
	var borders := {}
	var open_edges := {}
	var opaque := {}
	for key: Vector2i in edges:
		var id: int = edges[key]
		if id<0 or coords[id].x<0 or sides[id]!=Vector2.ZERO:
			continue
		var candidate := solid.bsearch(id)
		if candidate>=solid.size() or solid[candidate]!=id:
			continue
		# Never stitch across cutout artwork such as the US timber tower.
		if _opaque(coords,id-id%3,opaque):
			open_edges[key] = id
		if not links.has(key.x):
			links[key.x] = []
		links[key.x].append(key.y)
		var opposite_id: int = vertex[points[id-id%3+(id+2)%3]]
		if not borders.has(key.x):
			borders[key.x] = {}
		if not borders.has(key.y):
			borders[key.y] = {}
		borders[key.x][key.y] = opposite_id
		borders[key.y][key.x] = opposite_id
	_align_tips(points,borders,unique)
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
	added += _strips(borders,edges,used,points,coords,solid)
	added += _stitch(open_edges,used,points,coords,solid)
	if course==0:
		added += _barn(points,coords,solid)
	elif course==2:
		added += _ocean(points,coords,solid,Vector2(masks.get_size()))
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
		traffic := false, terrain := false, mirrored := false, course := -1, eigen := false) -> void:
	var arrays := node.mesh.surface_get_arrays(0)
	var planes := PackedFloat32Array()
	if terrain:
		arrays[Mesh.ARRAY_TEX_UV2] = sign_normals(arrays[Mesh.ARRAY_VERTEX],
				arrays[Mesh.ARRAY_TEX_UV],node.transform,mirrored,planes,course)
	var actor := node.get_parent() as Moving
	if traffic and actor and actor.tractor:
		# Omit just the collision plate. Flat tyre tread triangles stay opaque.
		var tractor_mesh := ArrayMesh.new()
		var indices := PackedInt32Array()
		for i in 118*3:
			if i<58*3 or i>=60*3:
				indices.append(i)
		arrays[Mesh.ARRAY_INDEX] = indices
		tractor_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		node.mesh = tractor_mesh
		return
	if traffic:
		# Broad, flat contact polygons below the train and road traffic
		# have only one UV each. Keep the full mesh for collisions.
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		for j in range(0,points.size(),3):
			if not Moving.shadow_face(points,uv,j):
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
			if terrain and eigen and course==4 and preload("alpine_towers.gd").replaces(i,arrays[Mesh.ARRAY_TEX_UV]):
				continue
			if terrain and eigen and course==2:
				# Tile 22 is the old palette wave film. Keep its vertices
				# for HoverWake but draw the moving sea only once.
				var st: Vector2 = arrays[Mesh.ARRAY_TEX_UV][3*i]
				if Vector2i(Vector2(fposmod(st.x,1.0),st.y)*16)==Vector2i(6,1):
					continue
		dest.append(3*i)
		dest.append(3*i+1)
		dest.append(3*i+2)
	if terrain:
		node.set_meta("seams",seal(arrays,solid,course))
		if course==2 and paint.get_shader_parameter("island_wind")==true:
			solid = preload("island_wind.gd").prepare(arrays,solid)
		if course in [5,6]:
			_solid_black(arrays,course)
		if eigen:
			solid = preload("traffic_detail.gd").terrain(node,course,arrays,solid,paint,mirrored)
			if course==4:
				solid = preload("alpine_towers.gd").align(arrays,solid)
				solid = preload("alpine_cannons.gd").trim(arrays,solid)
	if actor and actor.kind==300 and count==74 and ids.size()==20 and _skirt(arrays[Mesh.ARRAY_VERTEX],solid):
		node.set_instance_shader_parameter("opaque_skirt",true)
	var flags := 0
	if terrain:
		planes.resize(arrays[Mesh.ARRAY_VERTEX].size())
		arrays[Mesh.ARRAY_CUSTOM0] = planes
		flags = Mesh.ARRAY_CUSTOM_R_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var split := ArrayMesh.new()
	arrays[Mesh.ARRAY_INDEX] = solid
	split.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
	split.surface_set_material(0,paint)
	arrays[Mesh.ARRAY_INDEX] = overlay
	split.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},flags)
	split.surface_set_material(1,shade)
	node.material_override = null
	node.mesh = split

# Ground textures only. A 64 px cell may be fully opaque yet contain
# a sign, road marking or lettering. Check these against the local atlas.
const DISTANT_TILES := [
	Vector2i(11,13), Vector2i(15,10), Vector2i(8,5), Vector2i(11,7),
	Vector2i(10,3), Vector2i(3,12), Vector2i(2,0)
]

# Extend the *lowest* terrain around open scenery, including the coast.
# Each grid corner is below every triangle touching its four cells, so
# no patch can cover a road, a tunnel floor or an existing cliff face.
# The shared material projects these vertices with the rest of the map.
func _backdrop(terrain: MeshInstance3D, paint: ShaderMaterial, tile: Vector2i) -> void:
	var atlas := paint.get_shader_parameter("atlas") as Texture2D
	if not atlas:
		return
	var bounds := terrain.get_aabb()
	var step := maxf(20,maxf(bounds.size.x,bounds.size.z)/40)
	var origin := Vector2(bounds.position.x,bounds.position.z)-Vector2.ONE*step*2
	var size := Vector2i(ceilf(bounds.size.x/step),ceilf(bounds.size.z/step))+Vector2i(5,5)
	var low := PackedFloat32Array()
	low.resize(size.x*size.y)
	low.fill(INF)
	var points: PackedVector3Array = terrain.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for i in range(0,points.size(),3):
		var a := points[i].min(points[i+1]).min(points[i+2])
		var b := points[i].max(points[i+1]).max(points[i+2])
		var first := Vector2i(((Vector2(a.x,a.z)-origin)/step).floor())
		var last := Vector2i(((Vector2(b.x,b.z)-origin)/step).floor())
		for z in range(first.y,last.y+2):
			for x in range(first.x,last.x+2):
				var index := z*size.x+x
				low[index] = minf(low[index],a.y-1)
	var vertices := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for z in size.y:
		for x in size.x:
			var index := z*size.x+x
			var p := origin+Vector2(x,z)*step
			var height := low[index] if is_finite(low[index]) else bounds.position.y-2
			# Close the horizon beyond the last empty cell. In Brazil the
			# upper pixels can look level with the canopy after a crest.
			if x==0 or x==size.x-1 or z==0 or z==size.y-1:
				height = bounds.end.y+60
				if x==0 or x==size.x-1:
					p.x += -360 if x==0 else 360
				if z==0 or z==size.y-1:
					p.y += -360 if z==0 else 360
			vertices.append(Vector3(p.x,height,p.y))
			var pixel := Vector2(tile*64)+Vector2(2+59*(x%2),2+59*(z%2))
			uv.append(pixel/Vector2(atlas.get_size()))
			if x>0 and z>0:
				var prior := index-size.x
				indices.append_array(PackedInt32Array([prior-1,prior,index,index,index-1,prior-1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	var ground := ArrayMesh.new()
	ground.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "DistantTerrain"
	floor_mesh.mesh = ground
	floor_mesh.material_override = paint
	floor_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.add_child(floor_mesh)

func palette() -> ShaderMaterial:
	var shade := ShaderMaterial.new()
	shade.shader = preload("shade.gdshader")
	shade.render_priority = -10
	shade.set_shader_parameter("cube",ImageTexture.create_from_image(conversion))
	shade.set_shader_parameter("shades",ImageTexture.create_from_image(colors))
	return shade

func apply(models: Array[MeshInstance3D], paint: ShaderMaterial, mirrored := false,
		course := -1, eigen := false) -> ShaderMaterial:
	if models.size()!=actors+1 or not models[0] or models[0].mesh.surface_get_array_len(0)!=3*faces:
		return null
	for id in groups:
		var node := models[id]
		if not node or not node.mesh or node.mesh.get_surface_count()!=1 \
				or node.mesh.surface_get_array_index_len(0)>0 or 3*groups[id][-1]+2>=node.mesh.surface_get_array_len(0):
			return null
	var shade := palette()
	shade.set_shader_parameter("indices",ImageTexture.create_from_image(masks))
	if frames.get_height()>1:
		var tiles := ImageTexture.create_from_image(frames)
		for mat in [paint,shade]:
			mat.set_shader_parameter("tiles",tiles)
			mat.set_shader_parameter("frame",0)
	for id in groups:
		var ids: PackedInt32Array = groups[id]
		if course==1 and id==0:
			# USA.TEX page 8, tile (0,2) is cutout timber. Index zero is
			# empty space. The brown beams must write colour and depth.
			var uv: PackedVector2Array = models[id].mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
			var overlays := PackedInt32Array()
			for face in ids:
				var pixel := uv[3*face]*Vector2(masks.get_size())
				if not Rect2(0,640,64,64).has_point(pixel):
					overlays.append(face)
			ids = overlays
		_split(models[id],ids,paint,shade,false,id==0,mirrored,course,eigen)
	if course>=0 and course<DISTANT_TILES.size():
		_backdrop(models[0],paint,DISTANT_TILES[course])
	for i in range(1,models.size()):
		var node := models[i]
		if not node or groups.has(i) or not node.mesh or node.mesh.get_surface_count()!=1:
			continue
		var actor := node.get_parent() as Moving
		if actor and actor.kind==300 and actor.contact_enabled and node.mesh.surface_get_array_index_len(0)==0:
			_split(node,PackedInt32Array(),paint,shade,true)
	return shade
