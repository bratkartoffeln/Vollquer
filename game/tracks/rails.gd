extends RefCounted
## Runtime index of the lower edges of the imported guardrail quads.
const Impact = preload("impact.gd")
const CELL := 12.0
var map_origin := Vector3(-1152,0,-1152) # 25600 map units along each axis.
var cells := {}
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

func add(a: Vector3, b: Vector3) -> void:
	var start := Vector2i(floori(minf(a.x,b.x)/CELL),floori(minf(a.z,b.z)/CELL))
	var end := Vector2i(floori(maxf(a.x,b.x)/CELL),floori(maxf(a.z,b.z)/CELL))
	# Record every segment once per nearby cell, so a car spanning a cell
	# boundary cannot count the same intersection twice.
	for x in range(start.x-1,end.x+2):
		for z in range(start.y-1,end.y+2):
			var key := Vector2i(x,z)
			if not cells.has(key):
				cells[key] = PackedVector3Array()
			cells[key].append(a)
			cells[key].append(b)

func configure(faces: PackedVector3Array) -> void:
	# VQT and the native course scene both use A B C / B D C.
	for i in range(0,faces.size()-5,6):
		add(faces[i],faces[i+1])

# The position display and road sampling use 21.76 units per metre.
# The wall routine converts the mesh with 0.04596 metres per unit.
# These are not exact reciprocals. Convert around the original map
# origin, including its reflection on the mirrored route.
func strike(position: Vector3, heading: float, corners: PackedVector3Array, mass: float,
		velocity: Vector3, spin: float, kmh: float, over_gap := false) -> Impact:
	var at := position+(position-map_origin).slide(Vector3.UP)*(Impact.UNIT/Impact.TRAVEL-1)
	var key := Vector2i(floori(at.x/CELL),floori(at.z/CELL))
	if not over_gap and not cells.has(key):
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
	var hits := crossings(at,edges,hull,radius,over_gap)
	if hits.size()<2 or hits.size()>8:
		return null
	var hit := Impact.new()
	if not hit.fit(hits) or not hit.wall(mass,velocity,spin):
		return null
	# The unconverted probe must already have reached the road boundary.
	# Otherwise the unit conversion alone can trigger an early impact.
	if crossings(position,edges,hull,radius,over_gap).is_empty():
		return null
	return hit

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
