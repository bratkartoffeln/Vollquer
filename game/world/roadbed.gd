extends RefCounted
## Cut and fill the shared terrain before deriving the render and collision
## triangles. All inputs are local to the worker, including the OSM overlap.
const PAVED := ["motorway","trunk","primary","secondary","tertiary","residential",
		"unclassified","living_street","service","busway"]
const FALL := 0.025
const REACH := 14.8 # cached ways have a 15 m overlap, rounded to decimetres
const JOIN := 5.0
const MAX_CUT := 5.5
const MAX_FILL := 3.0
var step: float
var last: int
var stride: int
var source: Callable
var original: PackedFloat32Array
var sums := PackedFloat64Array()
var weights := PackedFloat64Array()
var strength := PackedFloat32Array()
var protection := PackedFloat32Array()

# Protect the existing approach ramps, which already connect to a deck
# or portal with their own absolute elevation.
func _protect(at: Vector2) -> void:
	var lo := Vector2i(((at-Vector2.ONE*5)/step).ceil()).maxi(-1)
	var hi := Vector2i(((at+Vector2.ONE*5)/step).floor()).mini(last)
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var k := (z+1)*stride+x+1
			protection[k] = minf(protection[k],smoothstep(2.9,4.5,at.distance_to(Vector2(x,z)*step)))

static func _edges(road: Dictionary, i: int) -> Vector2:
	if road.profile.is_empty():
		return Vector2(-0.5,0.5)*road.width
	var row: Array = road.profile[i]
	return Vector2(row[0],row[-1])*0.01

func _segment(a: Vector2,b: Vector2,start: Vector2,end: Vector2,fall: float) -> void:
	var length := a.distance_to(b)
	if length<0.05:
		return
	var along := (b-a)/length
	var left := along.orthogonal()
	var lo := Vector2i(((a.min(b)-Vector2.ONE*REACH)/step).ceil()).maxi(-1)
	var hi := Vector2i(((a.max(b)+Vector2.ONE*REACH)/step).floor()).mini(last)
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			var p := Vector2(x,z)*step
			var station := (p-a).dot(along)
			if station<=-JOIN or station>=length+JOIN:
				continue
			var lateral := (p-a).dot(left)
			var over := maxf(-station,station-length)
			if lateral*lateral+maxf(0,over)**2>=REACH*REACH:
				continue
			var edges := start.lerp(end,clampf(station/length,0,1))
			var width := edges.y if lateral>=0 else -edges.x
			# One triangle beyond the edge supports both tyres and kerbs.
			# Return gradually to the hillside rather than leaving a ledge.
			var outer := minf(REACH,width+10)
			var inner := minf(outer-2,width+4)
			var coverage := 1-smoothstep(inner,outer,absf(lateral))
			if coverage<=0:
				continue
			var fade := 1-smoothstep(0,JOIN,over)
			coverage *= 1-smoothstep(REACH-1,REACH,Vector2(lateral,maxf(over,0)).length())
			var k := (z+1)*stride+x+1
			# Project normal to the road. Sampling at the same station
			# preserves longitudinal grade and does not flatten a climb.
			var axis := (p-left*lateral).snapped(Vector2.ONE/256)
			var y: float = source.call(axis)
			var delta := y-original[k]
			if is_finite(fall):
				delta += lateral*fall
			else:
				var allowed := absf(lateral)*FALL
				delta -= clampf(delta,-allowed,allowed)
			# Integrate the weight along the span. Splitting a straight
			# OSM way into short pieces must not give it extra votes.
			var share := smoothstep(-JOIN,JOIN,station)-smoothstep(-JOIN,JOIN,station-length)
			var weight := share*coverage/(1+pow(lateral/maxf(2,width),4))
			sums[k] += delta*weight
			weights[k] += weight
			strength[k] = maxf(strength[k],coverage*fade)

func fit(data: Dictionary, height: Callable, grid: PackedFloat32Array, size: float, steps: int) -> void:
	if data.roads.is_empty():
		return
	source = height
	original = grid
	step = size/steps
	last = steps+1
	stride = steps+3
	for buf in [sums,weights,strength,protection]:
		buf.resize(grid.size())
	protection.fill(1)
	for road: Dictionary in data.roads:
		var line: PackedVector2Array = road.points
		if line.size()<2:
			continue
		if road.bridge:
			_protect(line[0])
			_protect(line[-1])
			continue
		if road.tunnel or road.kind.trim_suffix("_link") not in PAVED:
			continue
		var fall: float = road.get("crossfall",INF)
		for i in line.size()-1:
			_segment(line[i],line[i+1],_edges(road,i),_edges(road,i+1),fall)
	for tube: Dictionary in data.get("tubes",[]):
		_protect(tube.line[0])
		_protect(tube.line[-1])
	for k in grid.size():
		if weights[k]>0:
			grid[k] += clampf(sums[k]/weights[k],-MAX_CUT,MAX_FILL)*strength[k]*protection[k]
