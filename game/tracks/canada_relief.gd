extends RefCounted
## Eigen. Build relief from the original mountains, keeping the
## banks of the river, jumps and roads connected to their adjoining faces.
const PATCH := [Vector3.RIGHT,Vector3.UP,Vector3.BACK]
const MEADOW := [216,218,219,233,244,245]
const STREAM := [30,31,44,45,46,65,66,67,80,81,82,83,96,97,98,99,112]
var faces := {}
var normals := {}
var layouts := {}
var banks := []
var noise := FastNoiseLite.new()
var mirror := 1.0
var gold_rush := false
var rainforest := false
var alpine := false
var volcanic := false
var tokyo := false
var atlas_size := Vector2(16,16)
var island_vertices := 0
var island: bool:
	get: return island_vertices>0
var sea_vertices := PackedInt32Array()
var rock_rim := {}
var shelves := {}
const Infill = preload("island_infill.gd")
var infill: Infill
var offshore := {}

func tile_id(uv: Vector2) -> int:
	var cell := Vector2i(uv*atlas_size)
	return cell.x+16*cell.y

# Exclude masonry, rail beds, tunnel arches and the thin sides of fields.
# Several of those also carry rock textures.
static func stone(id: int) -> bool:
	return (id>=76 and id<=79) or id==123 or (id>=140 and id<=143) or (id>=156 and id<=159) \
		or (id>=172 and id<=175) or (id>=187 and id<=189) or (id>=191 and id<=195) \
		or (id>=208 and id<=211) or (id>=224 and id<=227) or (id>=240 and id<=242) or id==251

# On Gold Rush the upper part of the sheet contains rolling desert soil
# and gravel. The last three cells of the cliff sheet are built structures.
# Never deform the mine mouths, rail bed, blue pool or town sidewalks.
func _ground(id: int) -> int:
	if tokyo:
		return 0 if id==11 else -1
	if volcanic:
		# Cape Thor. Separate lava-bearing slopes and basalt from the
		# turf and the glacier. Keep the crater pool, falls, quays,
		# tunnel portal and turf-covered roofs in their source shapes.
		if id in [70,71,84,85,182,183,195,219,244,245] or (id>=136 and id<=139) \
				or (id>=152 and id<=154) or (id>=169 and id<=171) \
				or (id>=226 and id<=235) or (id>=248 and id<=250):
			return 0
		if id in [148,165,179,203,246] or (id>=132 and id<=135) or (id>=216 and id<=218):
			return 1
		if id in [131,155,199,236,237,251] or (id>=141 and id<=147) or (id>=160 and id<=163) \
				or (id>=176 and id<=178) or (id>=184 and id<=186) or (id>=204 and id<=207) \
				or (id>=209 and id<=215) or (id>=220 and id<=224) or (id>=253 and id<=257):
			return 2
		return -1
	if alpine:
		# The white sheets include roofs and the tops of the parapets.
		# Only sculpt the exposed crags and the snowfields between them.
		if (id>=136 and id<=138) or (id>=155 and id<=159) or (id>=168 and id<=175) \
				or id in [181,184,188,196,213,214,218,232,233,239] \
				or (id>=208 and id<=211) or (id>=224 and id<=227) or (id>=240 and id<=243):
			return 0
		if id in [58,164,167] or (id>=132 and id<=143) or (id>=148 and id<=159) \
				or (id>=177 and id<=196) or (id>=200 and id<=235 and id!=223) or (id>=237 and id<=254):
			return 1
		return -1
	if rainforest:
		# Preserve the temple ledges, tree attachments and waterfall
		# curtains. The dark green hills beyond the gorge are larger
		# than the strips of moss and exposed stone near the road.
		if id in [192,193] or (id>=200 and id<=203) or (id>=212 and id<=215) \
				or (id>=224 and id<=231) or (id>=240 and id<=247) or (id>=252 and id<=255):
			return 0
		if (id>=76 and id<=79) or (id>=92 and id<=95) or id in [106,108,123] \
				or (id>=196 and id<=199) or (id>=208 and id<=211) or (id>=216 and id<=219):
			return 1
		return -1
	if island:
		# The rusty strips between the cliffs are bridge girders, not rock.
		if id in [190,191,192,196,197,198,199,204,205,206,207,212,213,214,215,220,221,222,223,228,229,252,253] \
				or (id>=236 and id<=243):
			return 0
		if id in [61,62,63,64,65,117,140,141]:
			return 1
		return -1
	if gold_rush:
		if id>=190 and id<=252:
			return 0
		if id in [6,136,137,143,153,154,166,167,168,172,173,174,175,181,188]:
			return 1
		return -1
	if id in MEADOW:
		return 1
	return 0 if stone(id) else -1

# The two mouths of the hovercraft channel share four corners with
# the rising horizon. Extend both the seabed and the wake to this rim,
# leaving enough of the final slope to hide the return trip.
static func channel_rim(p: Vector3, side: float, height: float) -> Vector3:
	if is_equal_approx(p.y,-36.12):
		var x := p.x*side
		if absf(x+225)<13 and absf(p.z+41)<4:
			return Vector3(p.x,height,p.z+11)
		if absf(x+198)<20 and absf(p.z-306)<13:
			return Vector3(p.x,height,p.z-9)
	return p

# Snake Island uses long, sloping water tiles opposite several much shorter
# cliff and beach faces. Reuse the dry outline, including its final bends.

static func _ocean(id: int) -> bool:
	return id in [74,75,88,89,90,91,104,105,106,107,120,121]

static func _shelf(id: int) -> bool:
	return (id>=131 and id<=135) or (id>=144 and id<=146) or (id>=148 and id<=154) \
			or (id>=160 and id<=165) or id==167 or (id>=176 and id<=182)

# Duplicate vertices may disagree by a few map units, even on the same
# side. Work on the render copy only. The ford keeps its road anchors.
func _weld(p: Vector3, grid: Dictionary) -> Vector3:
	var cell := Vector2i((Vector2(p.x*mirror,p.z)/0.25).floor())
	if grid.has(cell):
		return grid[cell]
	for dx in range(-1,2):
		for dz in range(-1,2):
			var q: Vector3 = grid.get(cell+Vector2i(dx,dz),p)
			if q!=p and p.distance_squared_to(q)<0.25*0.25:
				grid[cell] = q
				return q
	grid[cell] = p
	return p

func _island_coast(curves, v: PackedVector3Array, uv: PackedVector2Array, solid: PackedInt32Array) -> void:
	infill = Infill.new()
	var deep := {}
	var rim := {}
	var shore := {}
	var shallows := []
	var wet := {}
	var blocks := []
	for i in range(0,solid.size(),3):
		if solid[i]>=island_vertices:
			continue
		var tile := tile_id(uv[solid[i]])
		var moved := false
		if _ground(tile)>=0:
			for j in 3:
				var k := solid[i+j]
				var old := v[k]
				v[k] = infill.join_crest(old,mirror)
				moved = moved or old!=v[k]
		infill.inspect(tile,v[solid[i]],v[solid[i+1]],v[solid[i+2]],mirror)
		if not moved and not _ocean(tile) and minf(v[solid[i]].y,minf(v[solid[i+1]].y,v[solid[i+2]].y)) > -36.1:
			continue
		var sea := _shelf(tile) or _ocean(tile)
		for j in 3:
			var k := solid[i+j]
			var p := v[k]
			if sea and p.y> -31 and p.x*mirror> -170 and p.x*mirror< -100 and p.z< -40:
				v[k].y = -45.633
			elif p.y < -45.6:
				# The tile below the eastern pier collapses to a line when
				# the sea is raised. Pull its offshore corner into open water.
				if Vector2(p.x*mirror,p.z).distance_to(Vector2(150.075,-111.735))<0.25:
					p.z += 4.0
					moved = true
				if Vector2(p.x*mirror,p.z).distance_to(Vector2(-322.65,176.625))<1.0:
					p = Vector3(-322.65*mirror,-45.633,176.625)
					moved = true
				v[k] = _weld(p,deep)
			elif p.y < -39.35 and not curves.pavement.has(p):
				# Northern sand and the bottom of the quay have distinct
				# endpoints. Keep the vertical quay and meet it with sand.
				if Vector2(p.x*mirror,p.z).distance_to(Vector2(107.955,-224.685))<0.15:
					p = Vector3(109.17*mirror,-39.396,-225.09)
					moved = true
				v[k] = _weld(Vector3(p.x,maxf(p.y,-39.5),p.z),rim)
			else:
				v[k] = channel_rim(p,mirror,-45.633)
			if _ocean(tile):
				offshore[v[k]] = true
			moved = moved or p!=v[k]
		if moved or sea:
			blocks.append(i)
		if moved:
			curves.patches[i] = PackedVector3Array([v[solid[i]],v[solid[i+1]],v[solid[i+2]]])
			curves.uv_weights[i] = PackedVector3Array(PATCH)
		for j in 3:
			var a := v[solid[i+j]]
			var b := v[solid[i+(j+1)%3]]
			if sea:
				infill.water_edge(a,b,_ocean(tile))
			if minf(a.y,b.y) < -39.51 or maxf(a.y,b.y) > -39.35 or a==b:
				continue
			if sea:
				if _shelf(tile):
					shallows.append(Vector2i(i,j))
					wet[a] = a
					wet[b] = b
			else:
				if not shore.has(a):
					shore[a] = {}
				if not shore.has(b):
					shore[b] = {}
				shore[a][b] = true
				shore[b][a] = true
	infill.outline(mirror)
	# All copies of a sea vertex must agree on water depth, even where
	# an ocean tile meets a sandy corner at the back of the west cliff.
	for p: Vector3 in shore:
		offshore.erase(p)
	if not infill.rim.is_empty():
		infill.rim[-2] = _weld(infill.rim[-2],rim)
		for i in [0,-1]:
			banks.append(curves._key(infill.rim[i],infill.rim[i-1]))
	# At some bridge ends a long water tile stops partway along a shorter
	# dry edge. Slide this joint to the nearest end of that edge.
	for p: Vector3 in wet:
		if shore.has(p):
			continue
		var nearest := 8.0
		for a: Vector3 in shore:
			if p.distance_to(a)>=nearest:
				continue
			for b: Vector3 in shore[a]:
				if p.distance_to(Geometry3D.get_closest_point_to_segment(p,a,b))<0.6:
					wet[p] = a
					nearest = p.distance_to(a)
	for i: int in blocks:
		for j in 3:
			var p := v[solid[i+j]]
			if wet.has(p) and wet[p]!=p:
				v[solid[i+j]] = wet[p]
				curves.patches[i] = PackedVector3Array([v[solid[i]],v[solid[i+1]],v[solid[i+2]]])
				curves.uv_weights[i] = PackedVector3Array(PATCH)
	# Trace the full bank and join the water only if the chain reaches b.
	for edge: Vector2i in shallows:
		var i := edge.x
		var j := edge.y
		var a := v[solid[i+j]]
		var b := v[solid[i+(j+1)%3]]
		if not shore.has(a) or (not shore.has(b) and not offshore.has(b)) or a==b:
			continue
		var chain := PackedVector3Array([a])
		var start := a
		var progress := 0.0
		while start!=b:
			var next := start
			for tip: Vector3 in shore[start]:
				var t := (tip-a).dot(b-a)/a.distance_squared_to(b)
				if t<=progress or t>1.0 or tip.distance_to(a.lerp(b,t))>0.65:
					continue
				progress = t
				next = tip
				break
			if next==start:
				# At the cape the long side runs past the last beach
				# vertex into open water. Split it at the tip as well.
				if chain.size()>1 and offshore.has(b):
					chain.append(b)
					start = b
				break
			chain.append(next)
			start = next
		if start==b:
			for n in range(1,chain.size()):
				if not offshore.has(chain[n]):
					banks.append(curves._key(chain[n-1],chain[n]))
			if chain.size()>2:
				shelves[edge] = chain

# Each beach segment shares one triangle with the offshore tip. Keep the
# horizontal footprint valid when the shader raises the deep end of a
# narrow bay. The final pass reuses the bends validated on the cliff side.
func _stitch(curves, v: PackedVector3Array, solid: PackedInt32Array, fit: bool) -> void:
	for edge: Vector2i in shelves:
		var i := edge.x
		var j := edge.y
		var chain: PackedVector3Array = shelves[edge]
		var a := chain[0]
		var b := chain[-1]
		var c := v[solid[i+(j+2)%3]]
		var points := PackedVector3Array()
		var weights := PackedVector3Array()
		var u: Vector3 = PATCH[j]
		for n in range(1,chain.size()):
			var r := chain[n-1]
			var s := chain[n]
			if fit:
				var bend = curves.bends.get(curves._key(r,s))
				if bend:
					var direction := (s-r).cross(c-r).y
					for iteration in 6:
						var folded := false
						for k in curves.STEPS:
							var p: Vector3 = bend.at(r,k)
							var q: Vector3 = bend.at(r,k+1)
							if (q-p).cross(c-p).y*direction<=0.0:
								folded = true
								break
						if not folded:
							break
						bend.relax(0.5 if iteration<5 else 0.0)
				continue
			var t := clampf((s-a).dot(b-a)/a.distance_squared_to(b),0.0,1.0)
			if offshore.has(b) and s!=b:
				t = 0.0 # The shelf stays shallow all the way to the cape.
			var w: Vector3 = PATCH[j].lerp(PATCH[(j+1)%3],t)
			var local := PackedVector3Array()
			var slice: PackedVector3Array = curves._split([r,s,c],local)
			if slice.is_empty():
				points.append_array([r,s,c])
				weights.append_array([u,w,PATCH[(j+2)%3]])
			else:
				points.append_array(slice)
				for m in local:
					weights.append(u*m.x+w*m.y+PATCH[(j+2)%3]*m.z)
			u = w
		if not fit:
			curves.patches[i] = points
			curves.uv_weights[i] = weights

func prepare(curves, v: PackedVector3Array, uv: PackedVector2Array, solid: PackedInt32Array, reflected: bool) -> void:
	mirror = -1.0 if reflected else 1.0
	noise.seed = 264
	noise.frequency = 0.082 if alpine else 0.125
	noise.fractal_octaves = 2
	var edges := {}
	var stream := {}
	if volcanic:
		atlas_size.y = 20
	if island:
		_island_coast(curves,v,uv,solid)
	for i in range(0,solid.size(),3):
		var id := tile_id(uv[solid[i]])
		if gold_rush and id==255:
			# The same corner can have different UVs on the road and rock.
			for j in 3:
				rock_rim[v[solid[i+j]]] = true
			continue
		# The elevated water tanks use the same tiles as the canyon pool.
		var water := (id in [178,179] and v[solid[i]].y<0.0) if gold_rush else id in STREAM
		if tokyo:
			# Only sculpt the southern hillside and outer breakwater.
			if id!=11 or v[solid[i]].z> -225 and v[solid[i]].z<230:
				continue
			if maxf(v[solid[i]].y,maxf(v[solid[i+1]].y,v[solid[i+2]].y))< -14.2 and v[solid[i]].z<0:
				continue
			water = false
		elif volcanic:
			water = id in [114,115,130]
		elif alpine:
			water = false
		elif rainforest:
			water = id==126
		elif island:
			var ocean := _ocean(id)
			# The outer edge meets the deep sea. The inner edge is shared
			# by the beach or rock and the sloped turquoise shallows.
			water = _shelf(id)
			# The seam filler is a second, deeper layer under the shore.
			# Raising it to sea level would cut triangles out of the beach.
			if (ocean or water) and solid[i]<island_vertices:
				for j in 3:
					sea_vertices.append(solid[i+j])
			if ocean or water:
				continue
		if water:
			for j in 3:
				stream[curves._key(v[solid[i+j]],v[solid[i+(j+1)%3]])] = true
			continue
		var ground := _ground(id)
		if ground<0:
			continue
		var tri := [v[solid[i]],v[solid[i+1]],v[solid[i+2]]]
		if curves.codes.has(tri):
			continue
		var a: Vector3 = tri[0]
		var b: Vector3 = tri[1]
		var c: Vector3 = tri[2]
		var cross := (b-a).cross(c-a)
		var width := maxf(a.distance_to(b),maxf(b.distance_to(c),c.distance_to(a)))
		var height := cross.length()/maxf(width,0.01)
		if height<1.6 or width<5.0 or width>(140.0 if rainforest or alpine or volcanic or tokyo else 40.0):
			continue
		var normal := cross.normalized()
		var depth := (0.15 if ground else 0.58) if gold_rush else (0.075 if ground else 0.42)
		if rainforest:
			depth = lerpf(0.18,2.4,smoothstep(18.0,66.0,width)) if ground else 0.62
		elif alpine:
			# Narrow snowbanks accumulate less relief than broad glacier slopes.
			depth = lerpf(0.16,0.82,smoothstep(14.0,44.0,width)) if ground else 0.68
		elif volcanic:
			# Broken basalt, softer turf and wind-smoothed snow. Limit the
			# displacement near the molten seams and the narrow rock ledges.
			depth = [0.72,0.43,0.29][ground]*lerpf(0.46,1.0,smoothstep(10.0,26.0,width))
			if id in [70,71,84,85,226]:
				depth *= 0.5
		faces[i] = depth*smoothstep(1.6,6.0,height)
		for j in 3:
			var p: Vector3 = tri[j]
			var q: Vector3 = tri[(j+1)%3]
			normals[p] = normals.get(p,Vector3.ZERO)+normal
			# River margins may meet the end of a road at a single point.
			# A shared road vertex stays fixed, even on a curved bank.
			if curves.pavement.has(p) and curves.pavement.has(q):
				continue
			var key: Array = curves._key(p,q)
			if not edges.has(key):
				edges[key] = []
			edges[key].append(normal)
	for p: Vector3 in normals:
		normals[p] = normals[p].normalized()
	# Project the two handles on the tangent planes, with just one cubic
	# curve for both sides. Do not bend open boundaries or sharp creases.
	for edge: Array in edges:
		var pair: Array = edges[edge]
		if pair.size()!=2 or pair[0].dot(pair[1])<0.08:
			continue
		var a: Vector3 = edge[0]
		var b: Vector3 = edge[1]
		if curves.anchors.has(a) or curves.anchors.has(b) or curves.pavement.has(a) or curves.pavement.has(b):
			continue
		# Use the same sample order in map space. Reversing the lerp
		# on mirrored cliffs can round an exact half-cell the other way.
		if (island or rainforest or alpine or volcanic or tokyo) and a.x*mirror>b.x*mirror:
			a = edge[1]
			b = edge[0]
		var u: Vector3 = normals[a]
		var w: Vector3 = normals[b]
		var reach := minf(3.8,0.32*a.distance_to(b))
		curves._link(a,b,(-u*u.dot(b-a)).limit_length(reach),(w*w.dot(b-a)).limit_length(reach))
	_banks(curves,edges,stream)
	_stitch(curves,v,solid,true)

# Only round shared dry/wet edges, never an internal diagonal of the
# channel. Heights and the vertical curtain at the lip stay unchanged.
func _banks(curves, edges: Dictionary, stream: Dictionary) -> void:
	var along := {}
	if not island:
		for edge: Array in stream:
			if edges.has(edge) and edges[edge].size()==1 and not curves.bends.has(edge):
				banks.append(edge)
	for edge: Array in banks:
		for i in 2:
			if not along.has(edge[i]):
				along[edge[i]] = []
			along[edge[i]].append(edge[1-i])
	for edge: Array in banks:
		var a: Vector3 = edge[0]
		var b: Vector3 = edge[1]
		if island and (curves.bends.has(edge) or curves.pavement.has(a) or curves.pavement.has(b)):
			continue
		if (island or rainforest or alpine or volcanic or tokyo) and a.x*mirror>b.x*mirror:
			a = edge[1]
			b = edge[0]
		curves._link(a,b,_tangent(along[a],a,b),_tangent(along[b],b,a))

func _tangent(adjacent: Array, a: Vector3, b: Vector3) -> Vector3:
	if adjacent.size()!=2:
		return Vector3.ZERO
	var last: Vector3 = adjacent[0] if adjacent[1]==b else adjacent[1]
	var enter := (a-last).slide(Vector3.UP).normalized()
	var leave := (b-a).slide(Vector3.UP)
	if enter.dot(leave.normalized())<(-0.9 if island else 0.05):
		return Vector3.ZERO
	return ((enter+leave.normalized()).normalized()*leave.length()-leave).limit_length(26.0 if island else 2.4)

# Small partially submerged stones follow the actual curved shore.
# They are decoration, like the grass, and never close the crossing.
func shore(curves, terrain: MeshInstance3D, paint: ShaderMaterial) -> void:
	if banks.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 84
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var inverse := terrain.transform.affine_inverse()
	var first := 0
	for edge: Array in banks:
		if island and (edge[0].y < -39.6 or edge[1].y < -39.6 or rng.randf()<0.68):
			continue
		var start: Vector3 = edge[0] if mirror>0 or edge[0].x==edge[1].x else edge[1]
		var end: Vector3 = edge[1] if start==edge[0] else edge[0]
		var bend = curves.bends.get(edge)
		var length := start.distance_to(end)
		var t := rng.randf_range(0.03,0.27)
		var stop := t+rng.randf_range(0.13,0.42) if island else 0.98
		while t<stop:
			var radius := rng.randf_range(0.21,0.97)
			if volcanic:
				radius *= 1.65
			var p := start.lerp(end,t)
			if bend:
				var k := floori(t*curves.STEPS)
				p = bend.at(start,k).lerp(bend.at(start,k+1),t*curves.STEPS-k)
			_stone(surface,first,inverse,p,radius,rng)
			first += 17 # two rings of eight vertices and the crown
			t += (radius+rng.randf_range(0.10,0.55))/length
			if rng.randf()<0.22:
				t += rng.randf_range(0.06,0.25)
	if island:
		infill.build(surface,first,inverse,mirror,noise,curves)
	if first==0:
		return
	var rocks := MeshInstance3D.new()
	rocks.name = "Shore"
	if island:
		rocks.name = "IslandShore"
	elif gold_rush:
		rocks.name = "CanyonShore"
	elif rainforest:
		rocks.name = "RuinsShore"
	elif volcanic:
		rocks.name = "VolcanicShore"
	rocks.mesh = surface.commit()
	rocks.material_override = paint
	rocks.extra_cull_margin = 28
	rocks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.add_child(rocks)

func _stone(mesh: SurfaceTool, first: int, inverse: Transform3D, p: Vector3, radius: float, rng: RandomNumberGenerator) -> void:
	var size := radius*Vector3(mirror,rng.randf_range(0.27,0.56),rng.randf_range(0.65,1.13))
	var shift := Vector3(rng.randf_range(-0.3,0.3),0,rng.randf_range(-0.25,0.25))
	var phase := rng.randf()*TAU
	var tile := Vector2(rng.randi_range(0,3),13) if gold_rush else Vector2(rng.randi_range(13,15),8)
	if island:
		tile = Vector2(rng.randi_range(12,15),14)
	elif rainforest:
		tile = Vector2(rng.randi_range(0,3),15)
	elif volcanic:
		tile = Vector2(rng.randi_range(8,10),15)
		size.y *= 1.75
	tile += Vector2.ONE*0.5
	for row in 3:
		for i in (1 if row==2 else 8):
			var angle := phase+TAU*i/8
			var out := Vector3(cos(angle),0,sin(angle))
			var v := out*rng.randf_range(0.86,1.1)-Vector3.UP*0.42
			if row==1:
				v = out*rng.randf_range(0.61,0.88)+Vector3.UP*rng.randf_range(0.54,0.82)
			elif row==2:
				v = Vector3.UP+shift
			var n := (v/size).normalized()*0.5+Vector3.ONE*0.5
			mesh.set_color(Color(n.x,n.y,n.z,0.8 if island else 0.0))
			mesh.set_uv((tile+Vector2(v.x,v.z)*0.4)/atlas_size)
			mesh.set_uv2(Vector2.ZERO)
			mesh.add_vertex(inverse*(p+v*size))
	for i in 8:
		var a := first+i
		var b := first+(i+1)%8
		for k in [a,b,a+8,a+8,b,b+8,a+8,b+8,first+16]:
			mesh.add_index(k)

# Triangulate in barycentric space once per rim layout. The outer
# samples are exactly the ones already validated by RoadCurves._limit.
# A straight side remains a single edge, including at the water's edge.
func _layout(mask: int, steps: int) -> Array:
	if layouts.has(mask):
		return layouts[mask]
	var weights := PackedVector3Array()
	for j in 3:
		var count := steps if mask&(1<<j) else 1
		for k in count:
			weights.append(PATCH[j].lerp(PATCH[(j+1)%3],float(k)/count))
	var rim := weights.size()
	var rows := steps if mask==7 else 4
	for u in range(1,rows-1):
		for v in range(1,rows-u):
			weights.append(Vector3(rows-u-v,u,v)/rows)
	var xy := PackedVector2Array()
	for w in weights:
		xy.append(Vector2(w.y+w.z*0.5,w.z*sqrt(0.75)))
	var indices := Geometry2D.triangulate_delaunay(xy)
	var uv := PackedVector3Array()
	for j in range(0,indices.size(),3):
		var a := xy[indices[j]]
		var b := xy[indices[j+1]]
		var c := xy[indices[j+2]]
		if (b-a).cross(c-a)<0.0:
			var swap := indices[j+1]
			indices[j+1] = indices[j+2]
			indices[j+2] = swap
	for index in indices:
		uv.append(weights[index])
	layouts[mask] = [weights,rim,indices,uv]
	return layouts[mask]

# Pack the smooth world normal independently of the original UV seams.
# Alpha marks stone (0), ground cover (0.5) and untouched scenery (1).
# Cape Thor separates glacier ice and snow (0.25) from grassy hills.
func shading(v: PackedVector3Array, uv: PackedVector2Array, solid: PackedInt32Array,
		colors := PackedColorArray()) -> PackedColorArray:
	if colors.is_empty():
		colors.resize(v.size())
		colors.fill(Color.WHITE)
	# The original seabed slopes down from the shoreline. Use its height
	# for the depth gradient, but draw the water at the hovercraft level.
	for k in sea_vertices:
		# The raised horizon is still deep water, never a sandy shelf.
		var depth := 1.0 if offshore.has(v[k]) or v[k].y> -39.35 else clampf((-39.41-v[k].y)/6.22,0.0,1.0)
		colors[k] = Color(0,0,depth,0.96)
	for i: int in faces:
		var ground := _ground(tile_id(uv[solid[i]]))
		var kind := 0.25 if ground==2 else 0.5*ground
		# Snake Island reserves alpha below 0.75 for animated fabric.
		if island:
			kind = 0.8+kind*0.2
		for j in 3:
			var k := solid[i+j]
			var n: Vector3 = normals[v[k]]*(0.5*mirror)+Vector3.ONE*0.5
			colors[k] = Color(n.x,n.y,n.z,kind)
	return colors

func refine(curves, v: PackedVector3Array, solid: PackedInt32Array) -> void:
	for i: int in faces:
		var tri := [v[solid[i]],v[solid[i+1]],v[solid[i+2]]]
		var points := PackedVector3Array()
		var bows := PackedVector3Array([Vector3.ZERO,Vector3.ZERO,Vector3.ZERO])
		var mask := 0
		for j in 3:
			var a: Vector3 = tri[j]
			var b: Vector3 = tri[(j+1)%3]
			var bend = curves.bends.get(curves._key(a,b))
			if not bend:
				points.append(a)
				continue
			mask |= 1<<j
			for k in curves.STEPS:
				points.append(bend.at(a,k))
			bows[j] = bend.at(a,curves.STEPS>>1)-(a+b)*0.5
		var layout := _layout(mask,curves.STEPS)
		var weights: PackedVector3Array = layout[0]
		var indices: PackedInt32Array = layout[2]
		var normal: Vector3 = (tri[1]-tri[0]).cross(tri[2]-tri[0])
		# Extend the three bows into the face. Shallow undulations follow
		# the same strata in world space even across separate atlas tiles.
		var axis := normal.normalized()*mirror*float(faces[i])
		for j in range(layout[1],weights.size()):
			var w := weights[j]
			var p: Vector3 = tri[0]*w.x+tri[1]*w.y+tri[2]*w.z
			p += 4.0*(bows[0]*w.x*w.y+bows[1]*w.y*w.z+bows[2]*w.z*w.x)
			points.append(p+axis*noise.get_noise_3d(mirror*p.x,p.y*2.35,p.z))
		# At a very steep cliff the new triangles can face back over
		# the track. Preserve the existing safe triangulation in that case.
		var patch := PackedVector3Array()
		for j in range(0,indices.size(),3):
			var a := points[indices[j]]
			var b := points[indices[j+1]]
			var c := points[indices[j+2]]
			var n := (b-a).cross(c-a)
			if normal.dot(n)<0.001*normal.length_squared() or (absf(normal.y)>0.05 and normal.y*n.y<=0.0):
				patch.clear()
				break
			patch.append(a)
			patch.append(b)
			patch.append(c)
		if not patch.is_empty():
			curves.patches[i] = patch
			curves.uv_weights[i] = layout[3]
	_stitch(curves,v,solid,false)
