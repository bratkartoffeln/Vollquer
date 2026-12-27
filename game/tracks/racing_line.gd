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

var main := Road.new()
var roads: Array[Road] = [main]
var points := PackedVector3Array()
var lengths := PackedFloat64Array([0])
var length := 0.0
var player_mask := 0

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

func road_at(d: float, mask: int) -> Road:
	if mask:
		for road in roads:
			if road.bit & mask and d>=road.lengths[0] and d<road.lengths[-1]:
				return road
	return main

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

# The sign identifies the occupied arm after a fork. Keep the chosen
# approach to future forks, including the shared entrance gate.
func steering_mask(slot: int, mask: int) -> int:
	for road in roads:
		if road.bit and absi(slot)>road.first+1 and absi(slot)<=road.exit:
			return mask | road.bit if slot<0 else mask & ~road.bit
	return mask

# Local steps (wheel travel, contact correction, sight distance) can straddle
# either end of a fork. Keep the portion beyond the fork in main-road metres.
func move(distance: float, step: float, mask: int) -> float:
	if not mask:
		return distance+step
	var d := fposmod(distance,length)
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

func project(point: Vector3, previous: float) -> float:
	var best := INF
	var progress := previous
	var lap := floorf(previous/length)
	for road in roads:
		for i in range(1,road.points.size()):
			var p := Geometry3D.get_closest_point_to_segment(point,road.points[i-1],road.points[i])
			var distance := point.distance_squared_to(p)
			if distance >= best:
				continue
			var d := road.lengths[i-1]+road.points[i-1].distance_to(p)*road.scale+lap*length
			d += roundf((previous-d)/length)*length
			var gap := absf(d-previous)
			if gap > minf(length*0.21,370):
				continue
			var score := distance+gap*gap*0.002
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
