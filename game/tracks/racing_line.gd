extends RefCounted
## Each road has its own metre scale. Only the standings use a common distance.
const Level = preload("level.gd")

class Road:
	var points := PackedVector3Array()
	var lengths := PackedFloat64Array()
	var ramps := {}
	var first := 0
	var exit := 0
	var offset := 0
	var bit := 0
	var side := 0.0
	var entry_split := 0
	var scale := 1.0

	func segment(d: float) -> int:
		return clampi(lengths.bsearch(d,false)-1,0,points.size()-2)

	func at(d: float) -> Vector3:
		var j := segment(d)
		return points[j].lerp(points[j+1],inverse_lerp(lengths[j],lengths[j+1],d))

	func sector(j: int) -> int:
		if not bit:
			return j
		return first if j==0 else offset+j-1

	func mark_jumps(level: Level) -> void:
		for j in range(1,points.size()):
			if points[j-1].distance_to(points[j])<24:
				continue
			for k in level.landings.size():
				if level.landings[k].distance_to(points[j])<4:
					ramps[j-1] = k
					break

# A target stores the narrowed sight line and the original road edges.
# Both are shared by all drivers, including the player's victory lap.
class Gate:
	const UNIT := 0.045
	var bit: int
	var side_a: Vector2
	var side_b: Vector2
	var left: Vector2
	var right: Vector2
	var mid: Vector2
	var height: float
	var surface: int
	var heading: float

	func _init(level: Level, id: int, point: Vector3, arm := 0) -> void:
		bit = arm
		var edge := level.gate_edges[id]
		var center := Vector2(point.x,point.z)/UNIT
		var inset := Vector2(edge.x,edge.z)/UNIT
		var width := inset+inset.normalized()*18
		var a := (center-width).round()
		var b := (center+width).round()
		side_a = a*UNIT
		side_b = b*UNIT
		surface = int(edge.y)
		height = float(level.gate_heights[id]) if not level.gate_heights.is_empty() else 3*point.y/0.021
		if not level.gate_splits.is_empty() and level.gate_splits[id]:
			var half := a+Vector2(Vector2i((b-a)*0.5))
			if (level.gate_splits[id]==1)!=(arm!=0):
				a = half
				height = level.gate_mid_heights[id]
			else:
				b = half
			center = (a+b)*0.5
			inset = (b-a)*0.5-(b-a).normalized()*18
		# Integer midpoints truncate toward the first edge. The inset
		# endpoints truncate separately, before mirroring the course.
		var mirror := Vector2(-1,1) if level.reflected else Vector2.ONE
		mid = (a+Vector2(Vector2i((b-a)*0.5)))*UNIT
		left = (mirror*(center-inset)).floor()*mirror*UNIT
		right = (mirror*(center+inset)).floor()*mirror*UNIT

var main_gates: Array[Gate] = []
var side_gates: Array[Gate] = []
var padding_heights: Dictionary[int,int] = {}
var skip_canada_exit := false
var _redirect := PackedByteArray()

# The original numbers both arms in parallel. Padding on the short arm
# and the common merge gate all lead to the first gate beyond the merge.
func _target_slot(slot: int, mask: int) -> int:
	# Only padding and the shared merge can redirect a sight target.
	if not _redirect[slot]:
		return slot
	for road in roads:
		if not road.bit:
			continue
		var padding := mask & road.bit and slot>=road.first+road.points.size() and slot<=road.exit
		if slot==road.exit+1 or padding:
			slot = road.exit+2
	# Moosejaw Falls skips three slots at the second merge (0x415fe9).
	if skip_canada_exit and slot>=171 and slot<=173:
		slot = 174
	return slot%main_gates.size()

func _gate(slot: int, mask: int) -> Gate:
	var alternate := side_gates[slot]
	return alternate if alternate and alternate.bit & mask else main_gates[slot]

func _build_gates(level: Level) -> void:
	var count := level.route.size()
	if level.surface_grid:
		count = maxi(count,level.surface_grid.slot_count)
	skip_canada_exit = level.course_index==0 and count==179
	_redirect.resize(count)
	if skip_canada_exit:
		for slot in range(171,174):
			_redirect[slot] = 1
	side_gates.resize(count)
	for slot in count:
		var id := posmod(mini(slot,level.route.size()-1)-1,level.route.size())
		main_gates.append(Gate.new(level,id,level.route[id]))
	for road in roads:
		if not road.bit:
			continue
		# The entrance has two outgoing headings even if it is unsplit.
		var id := road.first
		while id>=0 and (id==road.first or (not level.gate_splits.is_empty() and level.gate_splits[id])):
			side_gates[id+1] = Gate.new(level,id,level.route[id],road.bit)
			id -= 1
		for j in range(1,road.points.size()-1):
			side_gates[road.first+1+j] = Gate.new(level,road.sector(j),road.points[j],road.bit)
		for slot in range(road.first+road.points.size(),road.exit+1):
			padding_heights[slot] = 0
			_redirect[slot] = 1
		if road.exit+1<count:
			_redirect[road.exit+1] = 1
	# 0x41581a packs missing gates as consecutive single bytes of value 1.
	# The grade lookup still reads four bytes at offset 6. Reproduce the
	# observed zero-filled tail without reading outside a gate record.
	var remaining := padding_heights.size()
	for slot in padding_heights:
		var ones := clampi(remaining-6,0,4)
		padding_heights[slot] = -(0x01010101 & ((1<<(8*ones))-1))
		remaining -= 1
	for slot in count:
		for gate: Gate in [main_gates[slot],side_gates[slot]]:
			if gate:
				var ahead := _target_slot((slot+1)%count,gate.bit)
				gate.heading = (_gate(ahead,gate.bit).mid-gate.mid).angle()

func _origin_slot(section: int) -> int:
	var slot := absi(section)
	# The last driving section owns the last copy of the padded gate.
	return main_gates.size()-1 if slot==points.size()-2 else slot

# 0x413aaa and 0x413bcc measure grade in the current road column,
# before redirecting sight past a merge or towards the next fork.
func grade_height(section: int, ahead: int, origin: Gate) -> float:
	var slot := (_origin_slot(section)+ahead)%main_gates.size()
	if origin.bit and padding_heights.has(slot):
		return padding_heights[slot]
	return _gate(slot,-1 if origin.bit else 0).height

func sight_gate(section: int, ahead: int, mask: int) -> Gate:
	var slot := _origin_slot(section)
	if ahead:
		# Inside a fork, all six lookups start in the occupied column.
		# The next junction may already be visible across the merge.
		if side_gates[slot]:
			mask = -1 if mask & side_gates[slot].bit else 0
		slot = (slot+ahead)%main_gates.size()
		if slot>=main_gates.size()-3:
			slot = main_gates.size()-1
		slot = _target_slot(slot,mask)
	return _gate(slot,mask)

var main := Road.new()
var roads: Array[Road] = [main]
var points := PackedVector3Array()
var lengths := PackedFloat64Array([0])
var length := 0.0
var player_mask := 0
# Most lookups are for the main road, even with an alternate route
# planned. Include a margin for the ±4 m steering probes and tyre travel.
const CELL := 32.0
const MARGIN := 8.0
var _fork_bits := PackedInt64Array()

func _init(route: PackedVector3Array, level: Level = null) -> void:
	for p in route:
		if points.is_empty() or points[-1].distance_to(p)>0.01:
			points.append(p)
	if points.size()<3:
		return
	if points[-1] != points[0]:
		points.append(points[0])
	for i in range(1,points.size()):
		length += points[i-1].distance_to(points[i])
		lengths.append(length)
	main.points = points
	main.lengths = lengths
	if not level or route.size()+1!=points.size():
		return
	_fork_bits.resize(floori(length/CELL)+1)
	main.mark_jumps(level)
	for i in range(0,level.forks.size(),4):
		var first := level.forks[i]
		var end := level.forks[i+1]
		var offset := level.forks[i+2]
		var count := level.forks[i+3]
		if end>=route.size() or offset+count>level.side_route.size():
			continue
		var road := Road.new()
		road.bit = 1 << (roads.size()-1)
		if not level.gate_splits.is_empty():
			road.entry_split = level.gate_splits[first]
		road.first = first
		road.exit = end
		road.offset = route.size()+offset
		road.points.append(points[first])
		road.points.append_array(level.side_route.slice(offset,offset+count))
		road.points.append(points[end])
		var incoming := points[first]-points[first-1]
		road.side = signf((road.points[1]-points[first+1]).dot(incoming.cross(Vector3.UP)))
		road.lengths.append(0)
		for j in range(1,road.points.size()):
			road.lengths.append(road.lengths[-1]+road.points[j-1].distance_to(road.points[j]))
		if road.lengths[-1]<0.01:
			continue
		road.scale = (lengths[end]-lengths[first])/road.lengths[-1]
		for j in road.lengths.size():
			road.lengths[j] = lengths[first]+road.lengths[j]*road.scale
		road.lengths[-1] = lengths[end]
		road.mark_jumps(level)
		roads.append(road)
		var begin := maxi(0,floori((road.lengths[0]-MARGIN)/CELL))
		var last := mini(_fork_bits.size()-1,floori((road.lengths[-1]+MARGIN)/CELL))
		for cell in range(begin,last+1):
			_fork_bits[cell] |= road.bit
	if level.gate_edges.size()==level.route.size()+level.side_route.size():
		_build_gates(level)

func road_at(d: float, mask: int) -> Road:
	if mask and d>=0 and d<length and not _fork_bits.is_empty():
		mask &= _fork_bits[floori(d/CELL)]
	if mask:
		for road in roads:
			if road.bit & mask and d>=road.lengths[0] and d<road.lengths[-1]:
				return road
	return main

# 0x4358ad reads the last confirmed rear-axle slot, including its
# sign at a shared entrance. Retain the geometric fallback for imports
# without slot data and for unnumbered surfaces.
func return_target(level: Level, slot: int, fallback: int) -> int:
	if slot!=Level.SurfaceGrid.NO_SLOT and level.surface_grid and absi(slot)<level.surface_grid.slot_count:
		if slot>=0:
			return level.recovery_target(level.route.size()-1 if slot==0 else mini(slot-1,level.route.size()-2))
		for road in roads:
			if not road.bit:
				continue
			var j := -slot-road.first-1
			if j==0:
				return road.sector(2) if road.points.size()>3 else road.exit
			if j>0 and j<road.points.size()-1:
				return level.recovery_target(road.sector(j))
	return level.recovery_target(fallback)

# Follow the signed branch's successors, including its merge, rather
# than searching for a nearby point on another deck or across a bend.
# The usual one-gate advance can leave the rear axle inside a crossing.
func clear_return(level: Level, target: int, body: CollisionShape3D = null,
		height := 0.0, bounds := AABB()) -> int:
	if level.course_index!=Level.GERMANY or target<0:
		return target
	var actor := level.get_node_or_null("Attractions")
	var first := level.centers[target]
	for step in 24:
		var center := level.centers[target]
		if center.distance_squared_to(first)>=10*10 and not main.ramps.has(target):
			var pose = level.placement(target,body,height,bounds)
			if pose!=null and _clear_crossing(level,actor,pose.origin):
				return target
		target = level.recovery_target(target)
		if target<0:
			break
	return -1

static func _clear_crossing(level: Level, actor: Node, point: Vector3) -> bool:
	var hit := level.surface_grid.contact(point,level.reflected,true)
	if hit.x<0 or hit.x>=30 or absf(hit.y-point.y)>1:
		return false
	if actor:
		const Germany = preload("../classic/germany/course.gd")
		var reflect := Vector3(-1 if level.reflected else 1,Germany.Y,1)
		for site in actor.sites:
			# Test the whole swept area. The machine can travel a fair
			# distance during the explosion and the subsequent drop.
			if site.obstacle in [10,13,17,19,24,27]:
				var radius := 12
				if site.obstacle==10:
					radius = 25 # Tractor and tank turn 18 m from the yard entrance.
				elif site.obstacle==27:
					radius = 30 # Clear the entire 54 m assembly line.
				if point.distance_squared_to(site.station*reflect)<radius*radius:
					return false
	return true

# 0x43652b restores the destination slot before the next tyre sample.
func return_slot(level: Level, sector: int) -> int:
	if sector<0 or not level.surface_grid or not level.surface_grid.slot_count:
		return Level.SurfaceGrid.NO_SLOT
	for road in roads:
		if not road.bit:
			continue
		if sector==road.first:
			return -(road.first+1)
		var j := sector-road.offset+1
		if j>0 and j<road.points.size()-1:
			return -(road.first+1+j)
	if sector==level.route.size()-1:
		return 0
	if sector==level.route.size()-2:
		return level.surface_grid.slot_count-1
	return sector+1 if sector<level.route.size() else Level.SurfaceGrid.NO_SLOT

func ramp_sector(index: int) -> int:
	for road in roads:
		for j in road.ramps:
			if road.ramps[j]==index:
				return road.sector(j)
	return -1

func road_for_sector(index: int) -> Road:
	for road in roads:
		if road.bit and index>=road.offset and index<road.offset+road.points.size()-2:
			return road
	return main

# Project only onto the target segment. A nearest-point search over all
# roads can switch decks or jump across the other arm of a fork.
func distance_at(index: int, point: Vector3, previous: float) -> float:
	var road := road_for_sector(index)
	var j := index-road.offset+1 if road.bit else index
	if j<0 or j+1>=road.points.size():
		return previous
	var p := Geometry3D.get_closest_point_to_segment(point,road.points[j],road.points[j+1])
	var d := road.lengths[j]+p.distance_to(road.points[j])*road.scale
	return d+roundf((previous-d)/length)*length

func section(distance: float, mask: int) -> int:
	var d := fposmod(distance,length)
	var road := road_at(d,mask)
	var j := road.segment(d)
	if road==main:
		return (j+1)%(points.size()-1)
	return -(road.first+j+1)

# The surface table pads its last gate. All padding belongs to the
# last section before slot zero, which is the start/finish strip.
func steering_section(slot: int, distance: float, mask: int) -> int:
	if slot==Level.SurfaceGrid.NO_SLOT:
		return section(distance,mask)
	return mini(slot,points.size()-2)

# Until the shared entrance the plan controls the split sight gates.
# At the entrance the Windows driver (0x41345c) reads the side measured
# on the previous decision. Once the arms separate, the slot sign wins.
func steering_mask(slot: int, mask: int, previous_side: float, locked: bool) -> int:
	for road in roads:
		if not road.bit or absi(slot)<road.first+1 or absi(slot)>road.exit:
			continue
		var alternate := slot<0
		if absi(slot)==road.first+1 and road.entry_split:
			if locked:
				return mask
			alternate = previous_side<0 if road.entry_split==1 else previous_side>0
		return mask | road.bit if alternate else mask & ~road.bit
	return mask

# Local steps (wheel travel, contact correction, sight distance) can straddle
# either end of a fork. Keep the portion beyond the fork in main-road metres.
func move(distance: float, step: float, mask: int) -> float:
	if not mask:
		return distance+step
	var d := fposmod(distance,length)
	if absf(step)<=MARGIN and not _fork_bits.is_empty():
		mask &= _fork_bits[floori(d/CELL)]
		if not mask:
			return distance+step
	for road in roads:
		if not (road.bit & mask):
			continue
		var start := road.lengths[0]
		var end := road.lengths[-1]
		var before := clampf(d,start,end)
		var remaining := step+d-before
		if (d<start and remaining<0) or (d>end and remaining>0):
			continue
		var after := clampf(before+remaining*road.scale,start,end)
		return distance+step+(after-before)*(1-1/road.scale)
	return distance+step

func at(meters: float, mask := 0) -> Vector3:
	var d := fposmod(meters,length)
	return road_at(d,mask).at(d)

func direction(d: float, mask := 0) -> Vector3:
	return (at(move(d,4,mask),mask)-at(move(d,-4,mask),mask)).normalized()

func pose(d: float, lane: float, mask := 0) -> Transform3D:
	var axes := Basis.looking_at(direction(d,mask))
	return Transform3D(axes,at(d,mask)+axes.x*lane)

# Both human seats and the field steer along the next stretch of road
# after the finish. Keep the lookahead short enough to follow the bend.
func run_out_steer(pose_now: Transform3D, progress: float, mask: int, speed: float, spin: float) -> float:
	var ahead := move(progress,clampf(speed*0.52,7,23),mask)
	var offset := (at(ahead,mask)-pose_now.origin).slide(Vector3.UP)
	var nose := -pose_now.basis.z.slide(Vector3.UP).normalized()
	var angle := nose.signed_angle_to(offset,Vector3.UP)
	return clampf(-angle*2.7+spin*0.22,-1,1)

const GAP_WEIGHT := .002

# The segment under the previous reading provides one valid score.
# Once the progress penalty alone exceeds it, even a point on the
# centre line cannot win. A very long segment may have no valid hint.
func _search_radius(point: Vector3, local: float, limit: float) -> float:
	var road := road_at(local,player_mask)
	var i := road.segment(local)
	var a := road.points[i]
	var p := Geometry3D.get_closest_point_to_segment(point,a,road.points[i+1])
	var gap := road.lengths[i]+a.distance_to(p)*road.scale-local
	if absf(gap)>limit:
		return limit
	return minf(limit,sqrt(gap*gap+point.distance_squared_to(p)/GAP_WEIGHT))

func project(point: Vector3, previous: float) -> float:
	if length<=0:
		return previous
	var best := INF
	var progress := previous
	var lap := floorf(previous/length)
	# Only segments intersecting the allowed progress window can win.
	# Each fork's lengths are already on the main road's lap scale. Scan
	# both pieces in ascending order across the line to retain ties.
	var limit := minf(length*.21,370)
	var local := fposmod(previous,length)
	# Allow for float32 endpoints before the exact gap test.
	var radius := _search_radius(point,local,limit)+.01
	var first := -1 if local+radius>=length else 0
	var last := 1 if local-radius<=0 else 0
	for road in roads:
		for turn in range(first,last+1):
			var centre := local+turn*length
			var start := maxi(1,road.lengths.bsearch(centre-radius))
			var end := mini(road.points.size()-1,road.lengths.bsearch(centre+radius,false))
			for i in range(start,end+1):
				var p := Geometry3D.get_closest_point_to_segment(point,road.points[i-1],road.points[i])
				var distance := point.distance_squared_to(p)
				if distance >= best:
					continue
				var d := road.lengths[i-1]+road.points[i-1].distance_to(p)*road.scale+lap*length
				d += roundf((previous-d)/length)*length
				var gap := absf(d-previous)
				if gap > limit:
					continue
				var score := distance+gap*gap*GAP_WEIGHT
				if score < best:
					best = score
					progress = d
					player_mask = road.bit
	return progress

func sign_at(d: float, velocity: Vector3, lips: PackedVector3Array) -> int:
	var f := direction(d,player_mask)
	if velocity.dot(f) < -3:
		return 15
	var distance := clampf(velocity.length(),14,44)
	for lip in lips:
		if lip.distance_to(at(move(d,distance*0.8,player_mask),player_mask)) < distance*0.65:
			return 8
	var ahead := direction(move(d,distance,player_mask),player_mask)
	var turn := f.slide(Vector3.UP).signed_angle_to(ahead.slide(Vector3.UP),Vector3.UP)
	if absf(turn)<0.31:
		return -1
	return (0 if turn < 0 else 1)+2*int(absf(turn)>0.6)+2*int(absf(turn)>1.05)+2*int(absf(turn)>1.45)
