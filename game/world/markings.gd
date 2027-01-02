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
	var interior: bool
	var slot: int

	func _init(offset: float, broken: bool, divider: bool, boundary: int) -> void:
		side = offset
		dashed = broken
		interior = divider
		slot = boundary

	func lateral(profile: Array, index: int) -> float:
		if profile.is_empty():
			return side
		var edge: float = profile[index][slot]*0.01
		return edge if interior else edge+(0.26 if slot==0 else -0.26)

static func _counts(road: Dictionary) -> Vector3i:
	if road.has("forward"):
		return Vector3i(road.forward,road.backward,road.both)
	# Older map extracts only carry the width and direction.
	if road.oneway:
		var count := maxi(1,roundi(road.width/3.2))
		if road.kind=="motorway":
			count = 3 if road.width>=14 else 2
		return Vector3i(count,0,0) if road.oneway>0 else Vector3i(0,count,0)
	return Vector3i(1,1,0) if road.width>=5.7 else Vector3i(0,0,1)

static func _paintable(road: Dictionary) -> bool:
	var kind: String = road.kind.trim_suffix("_link")
	return (kind in ARTERIAL or kind=="residential") and road.surface in ["","asphalt","paved","concrete"]

# Both the terrain mesh and the elevated bridge decks use this layout.
static func layout(road: Dictionary) -> Array[Stripe]:
	var result: Array[Stripe] = []
	if not _paintable(road):
		return result
	var lanes := _counts(road)
	var count := lanes.x+lanes.y+lanes.z
	var width: float = road.width
	var half := width*0.5
	if road.kind!="residential" and (width>=5.5 or (road.oneway and width>=3.2)):
		result.append(Stripe.new(half-0.26,false,false,count))
		result.append(Stripe.new(-half+0.26,false,false,0))
	if count<2 or (road.kind=="residential" and width<5.7) or width/count<2.0:
		return result
	# X points east and Z south. The negative normal is on the driver's
	# right, so the forward lanes start there. A 2+1 road separates opposing
	# traffic one lane off centre. A motorway carriageway has no such line.
	for i in range(1,count):
		var opposing := i==lanes.x and lanes.y>0 and lanes.z==0
		var side := width*i/count-half
		result.append(Stripe.new(side,not opposing or count==2,true,i))
	return result

static func junctions(roads: Array) -> Dictionary:
	var nodes := {}
	# Index outgoing arms at shared OSM nodes. A grade-separated crossing
	# has no such node, so a road under a bridge retains its markings.
	for road: Dictionary in roads:
		if road.kind in ["footway","path","steps","cycleway","bridleway","pedestrian"]:
			continue
		var line: PackedVector2Array = road.points
		var profile: Array = road.get("profile",[])
		var half: float = road.width*0.5
		for i in line.size()-1:
			var a := line[i]
			var b := line[i+1]
			if a==b:
				continue
			var dir := a.direction_to(b)
			# z and w are the right and left extents looking away from the
			# junction. A side pocket changes only one of these distances.
			var start := Vector4(dir.x,dir.y,half,half)
			var end := Vector4(-dir.x,-dir.y,half,half)
			if not profile.is_empty():
				start.z = -profile[i][0]*0.01
				start.w = profile[i][-1]*0.01
				end.z = profile[i+1][-1]*0.01
				end.w = -profile[i+1][0]*0.01
			nodes.get_or_add(a,[]).append(start)
			nodes.get_or_add(b,[]).append(end)
	return nodes

static func paint(roads: Array, size: float) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	var nodes := junctions(roads)
	var bounds := Rect2(Vector2.ZERO,Vector2.ONE*size).grow(HALF_PAINT)
	for road: Dictionary in roads:
		if road.bridge or road.get("buried",false) or road.points.size()<2:
			continue
		paint_road(result,road,nodes,bounds)
	return result

static func paint_road(result: Array[PackedVector2Array], road: Dictionary, nodes: Dictionary,
		bounds: Rect2) -> void:
	for stripe in layout(road):
		_stripe(result,road,nodes,bounds,stripe)
	if _paintable(road):
		_arrows(result,road,nodes,bounds.grow(2))

# Each OSM turn:lanes column is counted from the driver's left, including
# on backward ways. Unknown turns stay blank near junctions.
static func _arrows(result: Array[PackedVector2Array], road: Dictionary, nodes: Dictionary,
		bounds: Rect2) -> void:
	var lanes := _counts(road)
	var count := lanes.x+lanes.y+lanes.z
	if count==0 or road.width/count<2.0:
		return
	var turns: Array = road.get("turns",["","",""])
	var profile: Array = road.get("profile",[])
	var tagged: bool = turns[0]!="" or turns[1]!="" or turns[2]!=""
	if not tagged and (lanes.x==lanes.y or road.kind=="motorway"):
		return
	var line: PackedVector2Array = road.points
	var along := PackedFloat64Array([float(road.get("offset",0))])
	var gaps: Array[Vector2] = []
	for i in line.size():
		if i>0:
			along.append(along[-1]+line[i-1].distance_to(line[i]))
		var arms: Array = nodes.get(line[i],[])
		if arms.size()>2:
			var margin := 5.0
			for arm: Vector4 in arms:
				margin = maxf(margin,maxf(arm.z,arm.w)+2.5)
			gaps.append(Vector2(along[-1]-margin,along[-1]+margin))
	var length := float(road.get("length",along[-1]))
	if length<6.0:
		return
	var width: float = road.width/count
	for direction: int in [1,-1]:
		var n := lanes.x if direction>0 else lanes.y
		var commands := PackedStringArray()
		if tagged:
			var text: String = turns[0 if direction>0 else 1]
			if text!="":
				commands = text.split("|")
			# A broken column count must not move an arrow to another lane.
			if commands.size()!=n:
				commands.resize(0)
				for i in n:
					commands.append("")
			if lanes.z and turns[2]!="" and length>=14:
				var shared: PackedStringArray = turns[2].split("|")
				if shared.size()==lanes.z:
					shared.append_array(commands)
					commands = shared
		else:
			# Sparse travel-direction hints in the interior of a long way.
			for i in n:
				commands.append("through")
		if commands.is_empty():
			continue
		var distance := minf(13.0,length*(0.30 if lanes.z else 0.5)) if tagged else 28.0
		while distance<=length-(2.5 if tagged else 28.0):
			var at := length-distance if direction>0 else distance
			distance += 38.0 if tagged else 95.0
			if at<along[0] or at>along[-1]:
				continue
			var open := true
			for gap in gaps:
				if at>=gap.x and at<=gap.y:
					open = false
					break
			if not open:
				continue
			var idx := maxi(0,along.bsearch(at)-1)
			var dir := line[idx].direction_to(line[idx+1])
			var center := line[idx]+dir*(at-along[idx])
			var axis := dir*direction
			var t := inverse_lerp(along[idx],along[idx+1],at)
			var row_start := result.size()
			for j in commands.size():
				if commands[j] in ["","none"]:
					continue
				# Profiles count boundaries from the OSM way's right.
				var slot := commands.size()-1-j if direction>0 else count-commands.size()+j
				var side := width*(slot+0.5-count*0.5)
				var span := width
				if not profile.is_empty():
					var a := lerpf(profile[idx][slot],profile[idx+1][slot],t)*0.01
					var b := lerpf(profile[idx][slot+1],profile[idx+1][slot+1],t)*0.01
					span = b-a
					if span<2.1:
						# Suppress the whole row until both turn arrows fit.
						# A lone arrow would apply to the unsplit approach.
						result.resize(row_start)
						break
					side = (a+b)*0.5
				var p := center+dir.orthogonal()*side
				if bounds.has_point(p):
					_arrow(result,p,axis,span,commands[j])

# The road draper expects convex quads. Form one shaft with independent
# branches so combined indications such as through;right share their stem.
static func _arrow(result: Array[PackedVector2Array], p: Vector2, axis: Vector2,
		width: float, command: String) -> void:
	var span := minf(1.05,width*0.39)
	var base := p-axis*0.35
	var start := result.size()
	for turn in command.split(";"):
		if turn=="through":
			_stroke(result,base,p+axis*0.80)
			_head(result,p+axis*1.65,axis,0.95)
		elif turn=="reverse":
			var left := axis.orthogonal()*span*0.72
			var bend := p+axis*0.85
			_stroke(result,base,bend)
			_stroke(result,bend-axis*0.10,bend-axis*0.10+left)
			_stroke(result,bend+left,p+left)
			_head(result,p+left-axis*0.53,-axis,0.68)
		elif turn in ["left","right","slight_left","slight_right","merge_to_left","merge_to_right","sharp_left","sharp_right"]:
			var out := axis.orthogonal()*(1.0 if turn.ends_with("left") else -1.0)
			var tip := p+out*span+axis*0.28
			var joint := p+out*0.24+axis*0.28
			if turn.begins_with("slight_") or turn.begins_with("merge_"):
				tip += axis*0.95
				joint = base.lerp(tip,0.5)
			elif turn.begins_with("sharp_"):
				tip -= axis*0.55
			_stroke(result,base,joint)
			_stroke(result,joint,tip)
			_head(result,tip,joint.direction_to(tip),0.63)
	if result.size()>start:
		_stroke(result,p-axis*1.65,base+axis*0.08)

static func _stroke(result: Array[PackedVector2Array], a: Vector2, b: Vector2) -> void:
	var s := a.direction_to(b).orthogonal()*0.10
	result.append(PackedVector2Array([a-s,b-s,b+s,a+s]))

static func _head(result: Array[PackedVector2Array], tip: Vector2, axis: Vector2, length: float) -> void:
	var base := tip-axis*length
	var s := axis.orthogonal()*length*0.43
	result.append(PackedVector2Array([base-s,tip-s*0.03,tip+s*0.03,base+s]))

# Keep one side of a T-junction continuous. Project the incoming arm's
# width onto the through road, including the skew of angled junctions.
static func _opening(arms: Array, axis: Vector2, side: float, divider: bool) -> float:
	var gap := 0.0
	for arm: Vector4 in arms:
		var dir := Vector2(arm.x,arm.y)
		var across := axis.orthogonal().dot(dir)
		if absf(across)<0.25 or (not divider and side*across<0):
			continue
		var extent := arm.z if across>0 else arm.w
		var distance := side*axis.dot(dir)/across+(extent+0.35)/absf(across)
		gap = maxf(gap,minf(distance,14.0))
	return gap

# A shared miter keeps adjacent stripe ends coincident around corners,
# including bends split into two OSM ways.
static func _normal(arms: Array, dir: Vector2) -> Vector2:
	if arms.size()==2:
		var first: Vector4 = arms[0]
		var second: Vector4 = arms[1]
		var tangent := Vector2(first.x-second.x,first.y-second.y).normalized()
		var dot := tangent.dot(dir)
		if absf(dot)>0.75:
			return tangent.orthogonal()/dot
	return dir.orthogonal()

# At an aligned motorway fork one arm lies entirely outside the axis.
# Its inner edge and the through road's outer edge share one divider.
# Work in the frame pointing away from the node, even on reversed ways.
static func _merge_gaps(gaps: Array[Vector2], arms: Array, axis: Vector2, side: float,
		distance: float, sign_along: float, link: bool) -> void:
	for arm: Vector4 in arms:
		if axis.dot(Vector2(arm.x,arm.y))<0.995:
			continue
		var shared := -arm.z if arm.z<0 else arm.w
		if arm.z>=0 and arm.w>=0:
			continue
		# The two edge lines are inset 26 cm on opposite sides.
		var inset := 0.26 if link else -0.26
		if absf(side-shared-signf(shared)*inset)>0.08:
			continue
		var far := distance+sign_along*12.0
		if link:
			gaps.append(Vector2(minf(distance,far),maxf(distance,far)))
		else:
			for offset in [0.0,8.0]:
				var a: float = distance+sign_along*offset
				var b: float = a+sign_along*4
				gaps.append(Vector2(minf(a,b),maxf(a,b)))
		return

static func _stripe(result: Array[PackedVector2Array], road: Dictionary, nodes: Dictionary,
		bounds: Rect2, stripe: Stripe) -> void:
	var line: PackedVector2Array = road.points
	var profile: Array = road.get("profile",[])
	var start := float(road.get("offset",0.0))+PERIOD*0.5
	var distance := start
	# Carry openings past very short way segments, e.g. when a pedestrian
	# crossing or stop line adds another node inside an intersection.
	var gaps: Array[Vector2] = []
	for i in line.size():
		var arms: Array = nodes.get(line[i],[])
		if arms.size()>2:
			var side := stripe.lateral(profile,i)
			if not stripe.interior and road.kind.trim_suffix("_link") in ["motorway","trunk"]:
				var link: bool = road.kind.ends_with("_link")
				if i==0:
					_merge_gaps(gaps,arms,line[i].direction_to(line[1]),side,distance,1,link)
				elif i==line.size()-1:
					_merge_gaps(gaps,arms,line[i].direction_to(line[i-1]),-side,distance,-1,link)
			var left := distance
			var right := distance
			if i>0:
				left -= _opening(arms,line[i].direction_to(line[i-1]),-side,stripe.interior)
			if i+1<line.size():
				right += _opening(arms,line[i].direction_to(line[i+1]),side,stripe.interior)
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
		if stripe.interior and stripe.dashed and not profile.is_empty():
			# Wait until the pocket separates from the edge or centre stripe.
			var j := stripe.slot
			var row: Array = profile[i]
			var tail: Array = profile[i+1]
			if minf(row[j]-row[j-1],row[j+1]-row[j])<50 or minf(tail[j]-tail[j-1],tail[j+1]-tail[j])<50:
				distance = end
				continue
		var dir := a.direction_to(b)
		var na := _normal(nodes.get(a,[]),dir)
		var nb := _normal(nodes.get(b,[]),dir)
		a += stripe.lateral(profile,i)*na
		b += stripe.lateral(profile,i+1)*nb
		var pos := distance
		while pos<end-0.001:
			while next<gaps.size() and gaps[next].y<=pos:
				next += 1
			if next<gaps.size() and pos>=gaps[next].x:
				pos = gaps[next].y
				continue
			var stop := minf(end,gaps[next].x) if next<gaps.size() else end
			if stripe.dashed:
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
