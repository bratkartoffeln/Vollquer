extends RefCounted
## T01 geometry, in local metres. Both directions use exactly the same triangles.
const Data = preload("../scripts/design_data.gd")

var plan: Dictionary
var main: PackedVector3Array
var shortcut: PackedVector3Array
var asphalt := PackedVector3Array()
var gravel := PackedVector3Array()
var borders: Array[PackedVector3Array] = []
var gates: Array[Transform3D] = []
var grid: Array[Transform3D] = []
var reverse: bool
var split: int
var merge: int

func build(source: Dictionary, backwards: bool) -> String:
	plan = source
	reverse = backwards
	split = int(plan.split_node * plan.samples_per_segment)
	merge = int(plan.merge_node * plan.samples_per_segment)
	main = Data.samples(plan.loop,true)
	shortcut = Data.samples(plan.shortcut,false)
	if main[0] != main[-1] or shortcut[0] != main[split] or shortcut[-1] != main[merge]:
		return "Streckengraph ist nicht geschlossen."
	for i: int in plan.cp_nodes:
		if i >= plan.split_node and i <= plan.merge_node:
			return "Tor an oder zwischen den Weichen."
		gates.append(frame(i))
	if reverse:
		gates.reverse()
	for row in int(plan.grid_rows):
		for z: float in plan.grid_lateral_m:
			var x: float = plan.grid_x0 - row*plan.grid_step_m
			var start := Vector3(x,0,z) * (-1 if reverse else 1)
			grid.append(Transform3D(frame(0).basis,start))
	return _surface()

func frame(node: int) -> Transform3D:
	var i: int = node * plan.samples_per_segment
	var tangent := (main[i+1] - main[i-1 if i else -2]) * (-1 if reverse else 1)
	tangent.y = 0
	return Transform3D(Basis.looking_at(tangent),main[i])

func route(through_yard: bool) -> PackedVector3Array:
	var line := main.duplicate()
	if through_yard:
		line = main.slice(0,split)
		line.append_array(shortcut)
		line.append_array(main.slice(merge+1))
	if reverse:
		line.reverse()
	return line

static func edge(line: PackedVector3Array, offset: float, closed: bool) -> PackedVector3Array:
	var side := PackedVector3Array()
	var last := line.size()-1
	for i in line.size():
		var before := line[i-1] if i > 0 else line[last-1 if closed else 0]
		var after := line[i+1] if i < last else line[1 if closed else last]
		side.append(line[i] + (after-before).cross(Vector3.UP).normalized()*offset)
	return side

static func flat(p: Vector3) -> Vector2:
	return Vector2(p.x,p.z)

# Intersect in plan view. Interpolate the height on the asphalt edge once and
# reuse that exact vertex on both sides of the seam.
func _cut(inner: PackedVector3Array, side: PackedVector3Array, at: int) -> Dictionary:
	var step: int = plan.samples_per_segment
	var start := 0 if at == split else side.size()-1-step
	for i in range(at-step,at+step):
		var a := flat(inner[i])
		var b := flat(inner[i+1])
		for j in range(start,start+step):
			var hit: Variant = Geometry2D.segment_intersects_segment(a,b,flat(side[j]),flat(side[j+1]))
			if hit != null:
				var p := inner[i].lerp(inner[i+1],a.distance_to(hit)/a.distance_to(b))
				return {"i":i,"j":j,"point":p}
	return {}

func _surface() -> String:
	var inner := edge(main,-plan.width_m/2.0,true)
	var outer := edge(main,plan.width_m/2.0,true)
	var left := edge(shortcut,-plan.shortcut_width_m/2.0,false)
	var right := edge(shortcut,plan.shortcut_width_m/2.0,false)
	var cuts := [_cut(inner,left,split),_cut(inner,right,split),
		_cut(inner,right,merge),_cut(inner,left,merge)]
	var previous := -1
	for cut: Dictionary in cuts:
		if cut.is_empty() or cut.i <= previous:
			return "Keine zwei offenen Weichen an der Innenkante."
		previous = cut.i

	# Split the original asphalt triangles at the four intersections. Keep
	# alternating spans as guardrails or shared road edges, never both.
	var spans: Array[PackedVector3Array] = [PackedVector3Array([inner[0]])]
	var n := 0
	for i in main.size()-1:
		var a := inner[i]
		if n < cuts.size() and cuts[n].i == i:
			var p: Vector3 = cuts[n].point
			spans[n].append(p)
			spans.append(PackedVector3Array([p]))
			n += 1
			_triangle(asphalt,a,p,outer[i])
			a = p
		spans[n].append(inner[i+1])
		_triangle(asphalt,a,inner[i+1],outer[i])
		_triangle(asphalt,outer[i],inner[i+1],outer[i+1])

	left = _trim(left,cuts[0],cuts[3])
	right = _trim(right,cuts[1],cuts[2])
	borders = [outer,spans[0],spans[2],spans[4],left,right]
	var opposite := spans[1].duplicate()
	opposite.append_array(right.slice(1))
	opposite.append_array(spans[3].slice(1))
	_stitch(left,opposite)
	return ""

func _trim(line: PackedVector3Array, first: Dictionary, last: Dictionary) -> PackedVector3Array:
	var result := PackedVector3Array([first.point])
	result.append_array(line.slice(first.j+1,last.j+1))
	result.append(last.point)
	# Ease the elevation difference out over 18 m instead of making a step.
	for end: int in [0,-1]:
		var delta: float = result[end].y - line[first.j if end == 0 else last.j].y
		for i in range(1,result.size()-1):
			var j := i if end == 0 else -1-i
			var distance := result[j].distance_to(result[end])
			if distance >= 18:
				break
			result[j].y += delta*(1.0-smoothstep(0,18,distance))
	return result

# Advance whichever edge gives the shorter diagonal. The two chains have
# common endpoints and different sample counts, including the asphalt cuts.
func _stitch(a: PackedVector3Array, b: PackedVector3Array) -> void:
	var i := 1
	var j := 1
	_triangle(gravel,a[0],a[i],b[j])
	while i < a.size()-2 or j < b.size()-2:
		if j == b.size()-2 or (i < a.size()-2 and
				a[i+1].distance_squared_to(b[j]) < a[i].distance_squared_to(b[j+1])):
			_triangle(gravel,a[i],a[i+1],b[j])
			i += 1
		else:
			_triangle(gravel,a[i],b[j+1],b[j])
			j += 1
	_triangle(gravel,a[i],a[-1],b[j])

static func _triangle(faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	# Godot uses clockwise front faces as seen from above.
	faces.append(a)
	faces.append(b)
	faces.append(c)
