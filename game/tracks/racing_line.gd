extends RefCounted
## Closed main route in metres. Progress near a crossing stays on the current deck.
var points := PackedVector3Array()
var lengths := PackedFloat64Array([0])
var length := 0.0

func _init(route: PackedVector3Array) -> void:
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

func at(meters: float) -> Vector3:
	var d := fposmod(meters,length)
	var i := clampi(lengths.bsearch(d,false),1,points.size()-1)
	return points[i-1].lerp(points[i],inverse_lerp(lengths[i-1],lengths[i],d))

func direction(d: float) -> Vector3:
	return (at(d+4)-at(d-4)).normalized()

func pose(d: float, lane: float) -> Transform3D:
	var forward := direction(d)
	var axes := Basis.looking_at(forward)
	var p := at(d)+axes.x*lane
	var i := clampi(lengths.bsearch(fposmod(d,length),false),1,points.size()-1)
	if lengths[i]-lengths[i-1] > 35:
		var t := inverse_lerp(lengths[i-1],lengths[i],fposmod(d,length))
		p.y += 14*t*(1-t)
	return Transform3D(axes,p)

func project(point: Vector3, previous: float) -> float:
	var best := INF
	var progress := previous
	var lap := floorf(previous/length)
	for i in range(1,points.size()):
		var p := Geometry3D.get_closest_point_to_segment(point,points[i-1],points[i])
		var distance := point.distance_squared_to(p)
		if distance >= best:
			continue
		var d := lengths[i-1]+points[i-1].distance_to(p)+lap*length
		d += roundf((previous-d)/length)*length
		# Allow the parallel shortcut to rejoin but never count a jump
		# across the circuit or a reverse crossing as a completed lap.
		var gap := absf(d-previous)
		if gap > minf(length*0.21,370):
			continue
		var score := distance+gap*gap*0.002
		if score < best:
			best = score
			progress = d
	return progress

func sign_at(d: float, velocity: Vector3, lips: PackedVector3Array) -> int:
	var f := direction(d)
	if velocity.dot(f) < -3:
		return 15
	var distance := clampf(velocity.length(),14,44)
	for lip in lips:
		if lip.distance_to(at(d+distance*0.8)) < distance*0.65:
			return 8
	var turn := f.slide(Vector3.UP).signed_angle_to(direction(d+distance).slide(Vector3.UP),Vector3.UP)
	if absf(turn)<0.31:
		return -1
	return (0 if turn < 0 else 1)+2*int(absf(turn)>0.6)+2*int(absf(turn)>1.05)+2*int(absf(turn)>1.45)
