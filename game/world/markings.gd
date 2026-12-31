extends RefCounted
## Worker-local paint strips. All distances are measured along the source
## centreline so bends and tile cuts do not restart the dash pattern.
const ARTERIAL := ["motorway","trunk","primary","secondary","tertiary","unclassified"]
const DASH := 3.0
const PERIOD := 8.0
const HALF_PAINT := 0.08

class Stripe:
	var side: float
	var dashed: bool

	func _init(offset: float, divider: bool) -> void:
		side = offset
		dashed = divider

# Both the terrain mesh and the elevated bridge decks use this layout.
static func layout(road: Dictionary) -> Array[Stripe]:
	var result: Array[Stripe] = []
	if road.surface not in ["","asphalt","paved","concrete"]:
		return result
	var kind: String = road.kind.trim_suffix("_link")
	var major := kind in ARTERIAL
	if not major and kind!="residential":
		return result
	var width: float = road.width
	var half := width*0.5
	if major and (width>=5.5 or (road.oneway and width>=3.5)):
		result.append(Stripe.new(half-0.26,false))
		result.append(Stripe.new(-half+0.26,false))
	if width>=5.7:
		# The importer uses 3.2 m per tagged lane. Its 8–9 m fallback
		# widths for undivided main roads still mean two lanes.
		var lanes := clampi(roundi(width/3.2),2,4)
		if not road.oneway and width<9.6:
			lanes = 2
		elif kind=="motorway" and road.oneway:
			# A motorway carriageway can include a shoulder.
			lanes = 3 if width>=14 else 2
		for i in range(1,lanes):
			result.append(Stripe.new(width*i/lanes-half,true))
	return result

static func junctions(roads: Array) -> Dictionary:
	var nodes := {}
	# Index outgoing arms at shared OSM nodes. A grade-separated crossing
	# has no such node, so a road under a bridge retains its markings.
	for road: Dictionary in roads:
		if road.kind in ["footway","path","steps","cycleway","bridleway","pedestrian"]:
			continue
		var line: PackedVector2Array = road.points
		for i in line.size()-1:
			var a := line[i]
			var b := line[i+1]
			if a==b:
				continue
			var dir := a.direction_to(b)
			nodes.get_or_add(a,[]).append(Vector3(dir.x,dir.y,road.width*0.5))
			nodes.get_or_add(b,[]).append(Vector3(-dir.x,-dir.y,road.width*0.5))
	return nodes

static func paint(roads: Array, size: float) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	var nodes := junctions(roads)
	var bounds := Rect2(Vector2.ZERO,Vector2.ONE*size).grow(HALF_PAINT)
	for road: Dictionary in roads:
		if road.bridge or road.points.size()<2:
			continue
		for stripe in layout(road):
			_stripe(result,road,nodes,bounds,stripe.side,stripe.dashed)
	return result

# Keep one side of a T-junction continuous. Project the incoming arm's
# width onto the through road, including the skew of angled junctions.
static func _opening(arms: Array, axis: Vector2, side: float, divider: bool) -> float:
	var gap := 0.0
	for arm: Vector3 in arms:
		var dir := Vector2(arm.x,arm.y)
		var across := axis.orthogonal().dot(dir)
		if absf(across)<0.25 or (not divider and side*across<0):
			continue
		var distance := side*axis.dot(dir)/across+(arm.z+0.35)/absf(across)
		gap = maxf(gap,minf(distance,14.0))
	return gap

# A shared miter keeps adjacent stripe ends coincident around corners,
# including bends split into two OSM ways.
static func _normal(arms: Array, dir: Vector2) -> Vector2:
	if arms.size()==2:
		var first: Vector3 = arms[0]
		var second: Vector3 = arms[1]
		var tangent := Vector2(first.x-second.x,first.y-second.y).normalized()
		var dot := tangent.dot(dir)
		if absf(dot)>0.75:
			return tangent.orthogonal()/dot
	return dir.orthogonal()

static func _stripe(result: Array[PackedVector2Array], road: Dictionary, nodes: Dictionary,
		bounds: Rect2, side: float, divider: bool) -> void:
	var line: PackedVector2Array = road.points
	var start := float(road.get("offset",0.0))+PERIOD*0.5
	var distance := start
	# Carry openings past very short way segments, e.g. when a pedestrian
	# crossing or stop line adds another node inside an intersection.
	var gaps: Array[Vector2] = []
	for i in line.size():
		var arms: Array = nodes.get(line[i],[])
		if arms.size()>2:
			var left := distance
			var right := distance
			if i>0:
				left -= _opening(arms,line[i].direction_to(line[i-1]),-side,divider)
			if i+1<line.size():
				right += _opening(arms,line[i].direction_to(line[i+1]),side,divider)
			if right>left:
				gaps.append(Vector2(left,right))
		if i+1<line.size():
			distance += line[i].distance_to(line[i+1])
	gaps.sort_custom(func(a,b): return a.x<b.x)
	var next := 0
	distance = start
	for i in line.size()-1:
		var a := line[i]
		var b := line[i+1]
		var length := a.distance_to(b)
		var end := distance+length
		var dir := a.direction_to(b)
		var na := _normal(nodes.get(a,[]),dir)
		var nb := _normal(nodes.get(b,[]),dir)
		a += side*na
		b += side*nb
		var pos := distance
		while pos<end-0.001:
			while next<gaps.size() and gaps[next].y<=pos:
				next += 1
			if next<gaps.size() and pos>=gaps[next].x:
				pos = gaps[next].y
				continue
			var stop := minf(end,gaps[next].x) if next<gaps.size() else end
			if divider:
				var phase := fposmod(pos,PERIOD)
				if phase>=DASH:
					pos += PERIOD-phase
					continue
				stop = minf(stop,pos+(DASH-phase))
			var u := (pos-distance)/length
			var v := (stop-distance)/length
			var p := a.lerp(b,u)
			var q := a.lerp(b,v)
			if (q-p).dot(dir)>0.001 and bounds.intersects(Rect2(p,q-p).abs(),true):
				var s := na.lerp(nb,u)*HALF_PAINT
				var t := na.lerp(nb,v)*HALF_PAINT
				result.append(PackedVector2Array([p-s,q-t,q+t,p+s]))
			pos = stop
		distance = end
