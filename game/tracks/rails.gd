extends RefCounted
## Runtime index of the lower edges of the imported guardrail quads.
const Impact = preload("impact.gd")
const CELL := 12.0
var map_origin := Vector3(-1152,0,-1152) # 25600 map units along each axis.
var cells := {}
var endpoints := {}
var repairs := PackedVector3Array()
var outward := PackedVector3Array()
var extended := {}
var debug_edges := PackedVector3Array()
var guides := PackedVector3Array()

# The crossing has no road in the gap. A strip of barrier triangles
# borders the water instead. Only join points on the marked upper deck,
# never a shoreline or the exposed edges of a cliff.
func bridge_edges(groups: Dictionary) -> void:
	guides.clear()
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

func add(a: Vector3, b: Vector3, repair := false) -> void:
	var start := Vector2i(floori(minf(a.x,b.x)/CELL),floori(minf(a.z,b.z)/CELL))
	var end := Vector2i(floori(maxf(a.x,b.x)/CELL),floori(maxf(a.z,b.z)/CELL))
	# Record every segment once per nearby cell, so a car spanning a cell
	# boundary cannot count the same intersection twice.
	for x in range(start.x-1,end.x+2):
		for z in range(start.y-1,end.y+2):
			var key := Vector2i(x,z)
			if not cells.has(key):
				cells[key] = PackedVector3Array()
			if repair:
				extended[key] = true
			cells[key].append(a)
			cells[key].append(b)

func configure(faces: PackedVector3Array) -> void:
	# VQT and the native course scene both use A B C / B D C.
	for i in range(0,faces.size()-5,6):
		var a := faces[i]
		var b := faces[i+1]
		add(a,b)
		if OS.is_debug_build():
			debug_edges.append(a)
			debug_edges.append(b)
		endpoints[a] = null if endpoints.has(a) else b
		endpoints[b] = null if endpoints.has(b) else a

# A wall strip can span several road triangles or be set back from the
# pavement. Only extend dangling rails along exposed road edges. Never
# connect arbitrary nearby endpoints across a fork, lip or lower road.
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
			if endpoints.get(a)==null and endpoints.get(b)==null:
				continue
			if endpoints.get(a)==b or endpoints.get(b)==a:
				continue
			var key := [a,b] if a<b else [b,a]
			boundary[key] = null if boundary.has(key) else road[i+(j+2)%3]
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
		if _border(grid,mirrored,a,b,side):
			repairs.append(a)
			repairs.append(b)
			outward.append(side)
			add(a,b,true)
	endpoints.clear()

const LevelGrid = preload("surface_grid.gd")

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

# Draw each indexed segment once, before cell duplication. The ribbon
# indicates the collision line, not a ceiling on airborne contacts.
func overlay() -> MeshInstance3D:
	if not OS.is_debug_build() or debug_edges.is_empty():
		return null
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors := [Color("21f6ff"),Color("ff46dd"),Color("ffbc27")]
	var groups := [debug_edges,repairs,guides]
	for group in groups.size():
		var edges: PackedVector3Array = groups[group]
		var color: Color = colors[group]
		for i in range(0,edges.size(),2):
			var a := edges[i]
			var b := edges[i+1]
			_strip(surface,a,b,0.03,0.72,Color(color,0.28))
			_strip(surface,a,b,0.72,0.81,color)
			_strip(surface,a,b,0.03,0.09,color)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var display := MeshInstance3D.new()
	display.name = "DebugRails"
	display.mesh = surface.commit()
	display.material_override = material
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		velocity: Vector3, spin: float, kmh: float, over_gap := false, unmarked := false) -> Impact:
	var at := position+(position-map_origin).slide(Vector3.UP)*(Impact.UNIT/Impact.TRAVEL-1)
	return _strike(position,at,heading,corners,mass,velocity,spin,kmh,over_gap,unmarked)

# When the converted probe is past the wall, use the actual footprint
# on the selected deck without a speed-dependent lead.
func contact(at: Vector3, heading: float, corners: PackedVector3Array,
		mass: float, velocity: Vector3, spin: float) -> Impact:
	return _strike(at,at,heading,corners,mass,velocity,spin,0,false,false)

func _strike(position: Vector3, at: Vector3, heading: float, corners: PackedVector3Array,
		mass: float, velocity: Vector3, spin: float, kmh: float, over_gap: bool, unmarked: bool) -> Impact:
	var key := Vector2i(floori(at.x/CELL),floori(at.z/CELL))
	if not over_gap and (not cells.has(key) or (unmarked and not extended.has(key))):
		return null
	var edges: PackedVector3Array = guides if over_gap else cells[key]
	var hull := PackedVector2Array()
	var axes := Basis(Vector3.UP,heading)
	var reach := 1+kmh/220
	var radius := 0.0
	for corner in corners:
		var p := axes*corner*reach
		hull.append(Vector2(p.x,p.z))
		radius = maxf(radius,maxf(absf(p.x),absf(p.z)))
	if not over_gap and extended.has(key):
		var repair := _repair_hit(position,hull,mass,velocity,spin)
		if repair or unmarked:
			return repair
	var hits := crossings(at,edges,hull,radius,over_gap)
	if hits.size()<2 or hits.size()>8:
		return null
	var hit := Impact.new()
	if not hit.fit(hits) or not hit.wall(mass,velocity,spin):
		return null
	# The unconverted probe must already have reached the road boundary.
	# Otherwise the unit conversion alone can trigger an early impact.
	if at!=position and crossings(position,edges,hull,radius,over_gap).is_empty():
		return null
	return hit

# Repaired edges have a known road side. A short piece can fit inside
# the footprint without producing the two intersections of a long wall.
func _repair_hit(at: Vector3, hull: PackedVector2Array, mass: float, velocity: Vector3, spin: float) -> Impact:
	for i in outward.size():
		var a := repairs[2*i]-at
		var b := repairs[2*i+1]-at
		var along := (b-a).slide(Vector3.UP)
		var t := -a.dot(along)/along.length_squared()
		if t<0 or t>1:
			continue
		var contact := a.lerp(b,t)
		if absf(contact.y)>1.4 or contact.dot(outward[i])<0:
			continue
		if not Geometry2D.is_point_in_polygon(Vector2(contact.x,contact.z),hull):
			continue
		var hit := Impact.new()
		hit.normal = outward[i]
		hit.point = contact.slide(Vector3.UP)
		if hit.wall(mass,velocity,spin):
			return hit
	return null

func crossings(at: Vector3, edges: PackedVector3Array, hull: PackedVector2Array,
		radius: float, over_gap := false) -> PackedVector2Array:
	var hits := PackedVector2Array()
	for i in range(0,edges.size(),2):
		var a := edges[i]-at
		var b := edges[i+1]-at
		if minf(a.x,b.x)>radius or maxf(a.x,b.x)<-radius or minf(a.z,b.z)>radius or maxf(a.z,b.z)<-radius:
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
			if t<0 or t>1 or height>1.4 or (not over_gap and height< -1.4):
				continue
			var s := diff.cross(v)/divisor
			if s>=0 and s<=1:
				hits.append(hull[j]+s*u)
	return hits
