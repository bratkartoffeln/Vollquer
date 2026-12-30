extends RefCounted
## Runtime index of the lower edges of the imported guardrail quads.
const Impact = preload("impact.gd")
const CELL := 12.0
const HEIGHT := 1.4
var map_origin := Vector3(-1152,0,-1152) # 25600 map units along each axis.
var cells := {}
var lower_only := {}
var indexed := {}
var endpoints := {}
var repairs := PackedVector3Array()
var outward := PackedVector3Array()
var extended := {}
var debug_edges := PackedVector3Array()
var guides := PackedVector3Array()
var ramp_cells := {}

# Autobahnland has long approach and landing strips. Look up only the
# adjacent pieces at each tyre tick, also on the mirrored circuit.
func ramp_guides(edges: PackedVector3Array) -> void:
	guides = edges
	ramp_cells.clear()
	for i in range(0,edges.size(),2):
		_index(ramp_cells,edges[i],edges[i+1])

# The crossing has no road in the gap. A strip of barrier triangles
# borders the water instead. Only join points on the marked upper deck,
# never a shoreline or the exposed edges of a cliff.
func bridge_edges(groups: Dictionary) -> void:
	guides.clear()
	ramp_cells.clear()
	_decks(groups)
	if not (groups.has(10) and groups.has(80) and groups.has(131)):
		return
	var deck := {}
	for p: Vector3 in groups[10]:
		deck[p] = true
	var shores := {}
	for code in [131,80]:
		var points: PackedVector3Array = groups[code]
		for i in range(0,points.size(),3):
			for j in 3:
				var a := points[i+j]
				var b := points[i+(j+1)%3]
				if not deck.has(a) or not deck.has(b) or a==b:
					continue
				var key := [a,b] if a<b else [b,a]
				if code==131:
					shores[key] = true
				elif shores.erase(key):
					guides.append(a)
					guides.append(b)

func add(a: Vector3, b: Vector3, repair := -1, existing := false) -> void:
	_index(cells,a,b,repair,existing)

func _index(table: Dictionary, a: Vector3, b: Vector3, repair := -1, existing := false) -> void:
	var start := Vector2i(floori(minf(a.x,b.x)/CELL),floori(minf(a.z,b.z)/CELL))
	var end := Vector2i(floori(maxf(a.x,b.x)/CELL),floori(maxf(a.z,b.z)/CELL))
	# Record every segment once per nearby cell, so a car spanning a cell
	# boundary cannot count the same intersection twice.
	for x in range(start.x-1,end.x+2):
		for z in range(start.y-1,end.y+2):
			var key := Vector2i(x,z)
			if not table.has(key):
				table[key] = PackedVector3Array()
			if repair>=0:
				if not extended.has(key):
					extended[key] = PackedInt32Array()
				extended[key].append(repair)
			if not existing:
				table[key].append(a)
				table[key].append(b)

func configure(faces: PackedVector3Array) -> void:
	# VQT and the native course scene both use A B C / B D C.
	for i in range(0,faces.size()-5,6):
		var a := faces[i]
		var b := faces[i+1]
		indexed[[a,b] if a<b else [b,a]] = true
		add(a,b)
		if OS.is_debug_build():
			debug_edges.append(a)
			debug_edges.append(b)
		endpoints[a] = null if endpoints.has(a) else b
		endpoints[b] = null if endpoints.has(b) else a

# A wall strip can span several road triangles or be set back from the
# pavement. Follow exposed triangles with a confirmed wall on the
# outside. Never join arbitrary endpoints across a fork or a jump.
func complete(road: PackedVector3Array, grid: LevelGrid, mirrored: bool) -> void:
	if endpoints.is_empty():
		return
	var boundary := {}
	for i in range(0,road.size(),3):
		# Zero-area filler triangles at bridge entrances repeat the
		# same edge twice. They do not provide a second driving surface.
		if road[i]==road[i+1] or road[i+1]==road[i+2] or road[i+2]==road[i]:
			continue
		for j in 3:
			var a := road[i+j]
			var b := road[i+(j+1)%3]
			var key := [a,b] if a<b else [b,a]
			boundary[key] = null if boundary.has(key) else road[i+(j+2)%3]
	var slopes := {}
	for key: Array in boundary:
		if boundary[key]==null:
			continue
		var a: Vector3 = key[0]
		var b: Vector3 = key[1]
		var side := (b-a).cross(Vector3.UP).normalized()
		if side.is_zero_approx() or (a-b).slide(Vector3.UP).length()<0.5:
			continue
		if side.dot(boundary[key]-a)>0:
			side = -side
		if indexed.has(key):
			# Cape Thor has two consecutive side rails over scenery (79).
			# A tyre entering scenery alone does not set the collision flag.
			_scenery_rail(slopes,grid,mirrored,a,b,side)
			continue
		var crossing := _lower_border(grid,mirrored,a,b,side)
		if crossing:
			_lower_only(a,b)
		if crossing or ((endpoints.get(a)!=null or endpoints.get(b)!=null) and _border(grid,mirrored,a,b,side)):
			repairs.append(a)
			repairs.append(b)
			outward.append(side)
			add(a,b,outward.size()-1)
	indexed.clear()
	endpoints.clear()

# Only accept a continuous imported barrier spanning the change from a
# landing to ordinary road. Leave isolated rims and jump lips open.
func _scenery_rail(slopes: Dictionary, grid: LevelGrid, mirrored: bool, a: Vector3, b: Vector3, side: Vector3) -> void:
	var mid := a.lerp(b,0.5)
	if grid.probe(mid+side*0.6,mirrored).x!=79 or open_above(a,b):
		return
	var road := grid.probe(mid-side,mirrored)
	if road.x<0 or road.x>=20 or absf(road.y-mid.y)>HEIGHT:
		return
	for t in [0.25,0.5,0.75]:
		var p := a.lerp(b,t)
		var outer := grid.probe(p+side*0.6,mirrored)
		if outer.x!=79 or absf(outer.y-p.y)>HEIGHT or _blocks_at(grid,mirrored,p,side):
			return
	var current := {a=a,b=b,side=side,upper=road.x>=10}
	for point: Vector3 in [a,b]:
		if not slopes.has(point):
			continue
		var other: Dictionary = slopes[point]
		if other.upper==current.upper or side.dot(other.side)<=0.98:
			continue
		slopes.erase(other.a)
		slopes.erase(other.b)
		for segment: Dictionary in [other,current]:
			# Already in cells. Register only for unflagged contacts.
			add(segment.a,segment.b,outward.size(),true)
			repairs.append(segment.a)
			repairs.append(segment.b)
			outward.append(segment.side)
		return
	slopes[a] = current
	slopes[b] = current

const LevelGrid = preload("surface_grid.gd")

# Windows 0x428b00 includes faces 110..131 only on the upper route.
# Opposite edges cancel in projection (0x428eb5, strict 16 map units
# on each horizontal axis). Keep the lower road's rim for ground cars.
const SEAM := 16*LevelGrid.XZ

static func _matching(a: Vector3, b: Vector3) -> bool:
	# Round the difference back to map units before the strict test.
	return roundi(absf(a.x-b.x)/LevelGrid.XZ)<16 and roundi(absf(a.z-b.z)/LevelGrid.XZ)<16

func _decks(groups: Dictionary) -> void:
	var seams := {}
	for code in [110,131]:
		if not groups.has(code):
			continue
		var faces: PackedVector3Array = groups[code]
		for i in range(0,faces.size(),3):
			for j in 3:
				var a := faces[i+j]
				var b := faces[i+(j+1)%3]
				var key := Vector2i(floori(a.x/CELL),floori(a.z/CELL))
				if not seams.has(key):
					seams[key] = PackedVector3Array()
				seams[key].append(a)
				seams[key].append(b)
	if seams.is_empty():
		return
	for code in [10,20]:
		if not groups.has(code):
			continue
		var faces: PackedVector3Array = groups[code]
		for i in range(0,faces.size(),3):
			for j in 3:
				var a := faces[i+j]
				var b := faces[i+(j+1)%3]
				if _seam(seams,b,a):
					_lower_only(a,b)

func _lower_only(a: Vector3, b: Vector3) -> void:
	if not lower_only.has(a):
		lower_only[a] = PackedVector3Array()
	if b not in lower_only[a]:
		lower_only[a].append(b)

func open_above(a: Vector3, b: Vector3) -> bool:
	return (lower_only.has(a) and b in lower_only[a]) or (lower_only.has(b) and a in lower_only[b])

# A crossing face can span several shorter road edges. Check the
# lower road on the inside and the crossing surface on the outside.
# A regular road can also end at the foot of a rock face (Brazil).
# Include the wet landing (6) at the Canadian waterfall. The upper
# approach stays open, and the one-sided contact lets jumpers enter.
func _lower_border(grid: LevelGrid, mirrored: bool, a: Vector3, b: Vector3, side: Vector3) -> bool:
	for t in [0.5,0.2,0.8]:
		var p := a.lerp(b,t)
		var road := grid.probe(p-side*0.6,mirrored)
		if road.x<0 or (road.x>=10 and road.x<20) or road.x>=30 or absf(road.y-p.y)>HEIGHT:
			return false
		var outside := int(grid.probe(p+side*0.4,mirrored).x)
		if outside!=110 and not ((road.x==6 or road.x>=20) and outside==131):
			return false
	return true

func _seam(seams: Dictionary, a: Vector3, b: Vector3) -> bool:
	for x in range(floori((a.x-SEAM)/CELL),floori((a.x+SEAM)/CELL)+1):
		for z in range(floori((a.z-SEAM)/CELL),floori((a.z+SEAM)/CELL)+1):
			var key := Vector2i(x,z)
			if not seams.has(key):
				continue
			var list: PackedVector3Array = seams[key]
			for i in range(0,list.size(),2):
				if _matching(a,list[i]) and _matching(b,list[i+1]):
					return true
	return false

func _border(grid: LevelGrid, mirrored: bool, a: Vector3, b: Vector3, side: Vector3) -> bool:
	# Arch decorations (79) sometimes cover the outer samples at a
	# post. Require a majority on the same deck, with no open drop.
	var confirmed := 0
	for t in [0.15,0.35,0.5,0.65,0.85]:
		var p := a.lerp(b,t)
		var inside := grid.contact(p-side*1.0,mirrored,true)
		if inside.x<0 or inside.x>=30 or absf(inside.y-p.y)>0.75:
			continue
		for distance in [0.18,0.45,0.8]:
			var sample := grid.contact(p+side*distance,mirrored,true)
			if int(sample.x) in [80,90] and absf(sample.y-p.y)<1.4:
				confirmed += 1
				break
			if int(sample.x) in [110,131] or (sample.x>=0 and sample.x<30 and absf(sample.y-p.y)<1.4):
				return false
	return confirmed>=3

# The imported quads also include open lips. Sample across the rail
# from the drivable side, on its own deck, before building debug meshes.
func _blocks_at(grid: LevelGrid, mirrored: bool, at: Vector3, side: Vector3) -> bool:
	var height := at.y
	at.y += 5*LevelGrid.Y
	for signum: int in [-1,1]:
		var step := side*signum
		var road := grid.probe(at-step*1.25,mirrored)
		if road.x<0 or road.x>=30 or absf(road.y-height)>HEIGHT:
			road = grid.probe(at-step*0.4,mirrored)
			if road.x<0 or road.x>=30 or absf(road.y-height)>HEIGHT:
				continue
		var upper := road.x>=10 and road.x<20
		for distance in [0.2,0.6,1.0]:
			var code := int(grid.probe(at+step*distance,mirrored).x)
			if LevelGrid.blocks_car(code,upper):
				return true
			if code in [110,131]:
				break
	return false

func _active_edges(grid: LevelGrid, mirrored: bool) -> PackedVector3Array:
	if not grid:
		return debug_edges
	var active := PackedVector3Array()
	for i in range(0,debug_edges.size(),2):
		var a := debug_edges[i]
		var b := debug_edges[i+1]
		var side := (b-a).cross(Vector3.UP).normalized()
		if side.is_zero_approx():
			continue
		if _blocks_at(grid,mirrored,a.lerp(b,0.5),side) or (
				_blocks_at(grid,mirrored,a.lerp(b,0.25),side) and
				_blocks_at(grid,mirrored,a.lerp(b,0.75),side)):
			active.append(a)
			active.append(b)
	return active

func overlay(grid: LevelGrid = null, mirrored := false) -> MeshInstance3D:
	if not OS.is_debug_build() or debug_edges.is_empty():
		return null
	var display := _walls([_active_edges(grid,mirrored),repairs],[Color("21f6ff"),Color("ff46dd")])
	display.name = "DebugRails"
	if not guides.is_empty():
		var jump := _walls([guides],[Color("ffbc27")])
		jump.name = "Guides"
		jump.visible = false
		display.add_child(jump)
	return display

func _walls(groups: Array, colors: Array) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for group in groups.size():
		var edges: PackedVector3Array = groups[group]
		var color: Color = colors[group]
		for i in range(0,edges.size(),2):
			var a := edges[i]
			var b := edges[i+1]
			_strip(surface,a,b,-HEIGHT,HEIGHT-0.08,Color(color,0.28))
			_strip(surface,a,b,HEIGHT-0.08,HEIGHT,color)
			_strip(surface,a,b,0,0.08,color)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var display := MeshInstance3D.new()
	display.mesh = surface.commit()
	display.material_override = material
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return display

# The body test is a horizontal rectangle. Height is checked on the
# wall, so draw only the four sides of the footprint, even under roofs.
func footprint() -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_LINES)
	var points := [Vector3(-1,0,1),Vector3(1,0,1),Vector3(1,0,-1),Vector3(-1,0,-1)]
	for i in 4:
		surface.add_vertex(points[i])
		surface.add_vertex(points[(i+1)%4])
	var display := MeshInstance3D.new()
	display.mesh = surface.commit()
	display.name = "DebugFootprint"
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("99ff3c")
	material.no_depth_test = true
	material.render_priority = 1
	display.material_override = material
	return display

func _strip(surface: SurfaceTool, a: Vector3, b: Vector3, low: float, high: float, color: Color) -> void:
	var start := Vector3.UP*low
	var end := Vector3.UP*high
	surface.set_color(color)
	for point in [a+start,b+start,a+end,b+start,b+end,a+end]:
		surface.add_vertex(point)

# The position display and road sampling use 21.76 units per metre.
# The wall routine converts the mesh with 0.04596 metres per unit.
# These are not exact reciprocals. Convert around the original map
# origin, including its reflection on the mirrored route.
func strike(position: Vector3, heading: float, corners: PackedVector3Array, mass: float,
		velocity: Vector3, spin: float, kmh: float, over_gap := false, unmarked := false, upper := false) -> Impact:
	if unmarked and repairs.is_empty():
		return null
	var at := position+(position-map_origin).slide(Vector3.UP)*(Impact.UNIT/Impact.TRAVEL-1)
	var hit := _strike(position,at,heading,corners,mass,velocity,spin,kmh,over_gap,unmarked,upper)
	if hit or ramp_cells.is_empty():
		return hit
	# A fast car can span both rails with its expanded probes, or miss
	# the tyre raster altogether on the first bounce. Check its real hull.
	return _strike(position,position,heading,corners,mass,velocity,spin,0,true,false,upper)

# When the converted probe is past the wall, use the actual footprint
# on the selected deck without a speed-dependent lead.
func contact(at: Vector3, heading: float, corners: PackedVector3Array,
		mass: float, velocity: Vector3, spin: float, upper := false) -> Impact:
	return _strike(at,at,heading,corners,mass,velocity,spin,0,false,false,upper)

func _strike(position: Vector3, at: Vector3, heading: float, corners: PackedVector3Array,
		mass: float, velocity: Vector3, spin: float, kmh: float, over_gap: bool, unmarked: bool, upper: bool) -> Impact:
	var key := Vector2i(floori(at.x/CELL),floori(at.z/CELL))
	if not over_gap and (not cells.has(key) or (unmarked and not extended.has(key))):
		return null
	var edges: PackedVector3Array = guides if over_gap else cells[key]
	if over_gap and not ramp_cells.is_empty():
		if not ramp_cells.has(key):
			return null
		edges = ramp_cells[key]
	var axes := Basis(Vector3.UP,heading)
	var reach := 1+kmh/220
	if not over_gap and extended.has(key):
		var low := corners[3]*reach-Vector3.UP*HEIGHT
		var high := corners[1]*reach+Vector3.UP*HEIGHT
		var repair := _repair_hit(extended[key],position,axes,AABB(low,high-low),mass,velocity,spin,upper)
		if repair or unmarked:
			return repair
	var hull := PackedVector2Array()
	var radius := 0.0
	for corner in corners:
		var p := axes*corner*reach
		hull.append(Vector2(p.x,p.z))
		radius = maxf(radius,maxf(absf(p.x),absf(p.z)))
	var hits := crossings(at,edges,hull,radius,over_gap,upper)
	if hits.size()<2 or hits.size()>8:
		return null
	var hit := Impact.new()
	if not hit.fit(hits) or not hit.wall(mass,velocity,spin):
		return null
	# The unconverted probe must already have reached the road boundary.
	# Otherwise the unit conversion alone can trigger an early impact.
	if at!=position and crossings(position,edges,hull,radius,over_gap,upper).is_empty():
		return null
	return hit

# Clip the rail to the oriented footprint. Its contact point is the
# midpoint of the chord, including when a short rail ends inside it.
# Projecting the centre onto the wall would always give zero torque.
func _repair_hit(indices: PackedInt32Array, at: Vector3, axes: Basis, box: AABB,
		mass: float, velocity: Vector3, spin: float, upper: bool) -> Impact:
	var inverse := axes.transposed()
	var point := Vector3.ZERO
	var normal := Vector3.ZERO
	var length := 0.0
	for i in indices:
		if upper and open_above(repairs[2*i],repairs[2*i+1]):
			continue
		var a := repairs[2*i]-at
		var b := repairs[2*i+1]-at
		if a.dot(outward[i])<0:
			continue
		var start := inverse*a
		var end := inverse*b
		var first = box.intersects_segment(start,end)
		if first==null:
			continue
		var last = box.intersects_segment(end,start)
		if last==null:
			continue
		var span: float = first.distance_to(last)
		if span<1e-6:
			continue
		var midpoint: Vector3 = (first+last)*0.5
		var center := (axes*midpoint).slide(Vector3.UP)
		# Adjacent pieces of the same girder must act as one wall.
		if length>0 and normal.dot(outward[i])>0.999 and absf((center-point).dot(normal))<0.05:
			point = point.lerp(center,span/(span+length))
			length += span
		elif span>length:
			normal = outward[i]
			point = center
			length = span
	if length<=0:
		return null
	var hit := Impact.new()
	hit.normal = normal
	hit.point = point
	return hit if hit.wall(mass,velocity,spin) else null

func crossings(at: Vector3, edges: PackedVector3Array, hull: PackedVector2Array,
		radius: float, over_gap := false, upper := false) -> PackedVector2Array:
	var hits := PackedVector2Array()
	for i in range(0,edges.size(),2):
		var a := edges[i]-at
		var b := edges[i+1]-at
		if minf(a.x,b.x)>radius or maxf(a.x,b.x)<-radius or minf(a.z,b.z)>radius or maxf(a.z,b.z)<-radius:
			continue
		if upper and not over_gap and open_above(edges[i],edges[i+1]):
			continue
		var q := Vector2(a.x,a.z)
		var v := Vector2(b.x,b.z)-q
		for j in hull.size():
			var u := hull[(j+1)%hull.size()]-hull[j]
			var divisor := u.cross(v)
			if absf(divisor)<1e-7:
				continue
			var diff := q-hull[j]
			var t := diff.cross(u)/divisor
			# Test height at the crossing to exclude rails on other decks.
			var height := lerpf(a.y,b.y,t)
			if t<0 or t>1 or height>HEIGHT or (not over_gap and height< -HEIGHT):
				continue
			var s := diff.cross(v)/divisor
			if s>=0 and s<=1:
				hits.append(hull[j]+s*u)
	return hits
