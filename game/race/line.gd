extends RefCounted
## Closed T01 racing line, sampled at about two metres in the chosen direction.
const Track = preload("../drive/kranbogen.gd")
var points := PackedVector3Array()
var right := PackedVector3Array()
var limits := PackedFloat32Array()
var widths := PackedFloat32Array()
var nodes := PackedInt32Array()
var spacing: float
var size: int
var shortcut: bool
var side: int
var entry: int
var exit_index: int
var anchors := PackedInt32Array([0])

func _init(track: Track, yard: bool) -> void:
	shortcut = yard
	side = 1 if yard == track.reverse else -1
	var path := track.route(yard)
	var s := PackedFloat64Array([0.0])
	for i in path.size()-1:
		s.append(s[i]+path[i].distance_to(path[i+1]))
	size = roundi(s[-1]/2.0)
	spacing = s[-1]/size
	entry = roundi(s[path.find(track.main[track.merge if track.reverse else track.split])]/spacing)
	exit_index = roundi(s[path.find(track.main[track.split if track.reverse else track.merge])]/spacing)
	for gate in track.gates:
		anchors.append(roundi(s[path.find(gate.origin)]/spacing))
	var j := 0
	for i in size:
		var distance := i*spacing
		while s[j+1] < distance:
			j += 1
		points.append(path[j].lerp(path[j+1],(distance-s[j])/(s[j+1]-s[j])))
		var node := roundi((j+0.0)/track.plan.samples_per_segment)
		nodes.append(posmod(-node if track.reverse else node,track.plan.loop.size()))
	for i in size:
		var a := points[i]-points[i-3]
		var b := points[(i+3)%size]-points[i]
		var curvature := a.angle_to(b)/(3*spacing)
		right.append((a+b).cross(Vector3.UP).normalized())
		var loose := yard and i > entry and i < exit_index
		var mu := 0.68 if loose else 1.0
		widths.append((track.plan.shortcut_width_m if loose else track.plan.width_m)*0.5)
		# Lateral capacity measured on the arcade tyres, with a margin for traffic.
		limits.append(minf(27.5 if loose else 34.0,sqrt(9.8*mu*1.50/maxf(curvature,0.001))))
		# Approach the fork and merge on separate sides of the divider.
		if junction(i) > 0:
			limits[i] = minf(limits[i],18.0)
	# Two backwards sweeps carry braking constraints through the lap boundary.
	for pass_id in 2:
		for i in range(size-1,-1,-1):
			var next := limits[(i+1)%size]
			var decel := 4.0 if widths[i] < 6 else 6.0
			limits[i] = minf(limits[i],sqrt(next*next+2*decel*spacing))

func nearest(at: Vector3, hint: int, reach := 4) -> int:
	var best := posmod(hint,size)
	var distance := points[best].distance_squared_to(at)
	for j in range(hint-reach,hint+reach+1):
		var i := posmod(j,size)
		var d := points[i].distance_squared_to(at)
		if d < distance:
			distance = d
			best = i
	return best

func junction(i: int) -> float:
	var distance := mini(absi(i-entry),absi(i-exit_index))*spacing
	return 1.0-smoothstep(18.0,45.0,distance)

func offset(i: int, lane: int) -> float:
	# On the narrow gravel branch stay near its centre beyond the split.
	var at_divider := side*(1.0 if widths[i] < 6 else 2.45)
	return lerpf(lane*(widths[i]-1.7)*0.69,at_divider,junction(i))

func target(i: int, look: float, lane: int) -> Vector3:
	var t := look/spacing
	var a := (i+floori(t))%size
	var b := (a+1)%size
	return (points[a]+right[a]*offset(a,lane)).lerp(points[b]+right[b]*offset(b,lane),t-floor(t))
