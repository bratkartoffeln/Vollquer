extends RefCounted
## Pure 120 Hz race rules. Times are ticks including the fraction at the gate.
const Systems = preload("systems.gd")
const Track = preload("../drive/kranbogen.gd")
const HZ := 120
const LIGHTS := 3*HZ
const HOLD := 180
const PROTECTION := 240
const GRACE := 30*HZ
enum Phase { LOBBY, LOADING, START, RUNNING, AFTER, RESULT }

class Driver:
	var slot: int
	var previous: Vector3
	var started := false
	var left_line := false
	var sector := 0
	var fraction := 0.0
	var lap_start := 0.0
	var laps: Array[float] = []
	var valid := true
	var best := INF
	var last_gate := INF
	var finish := INF
	var dnf := false
	var off := 0
	var reason := ""
	var respawning := false
	var resets := 0
	var hold_until := 0
	var protected_until := 0
	var systems: Systems

	func progress() -> float:
		return laps.size()*5 + sector + fraction

var phase := Phase.LOBBY
var run_id := 0
var tick := 0
var trial := false
var target := 1
var deadline := INF
var gates: Array[Transform3D] = []
var drivers: Array[Driver] = []
var results: Array[Driver] = []
var sectors: Array[Array] = []
var half_width := 6.5

func setup(track: Track, time_trial: bool, laps: int, starts: PackedVector3Array) -> void:
	phase = Phase.LOADING
	run_id += 1
	drivers.clear()
	results.clear()
	deadline = INF
	tick = -LIGHTS
	trial = time_trial
	target = clampi(laps,1,9)
	gates = track.gates.duplicate()
	gates.append(track.frame(0))
	half_width = track.plan.width_m/2.0
	sectors.clear()
	for i in 5:
		sectors.append([])
	for shortcut: bool in [false,true]:
		_index_route(track,shortcut)
	for marker in starts:
		var driver := Driver.new()
		driver.slot = drivers.size()
		driver.previous = marker
		driver.started = trial
		drivers.append(driver)
	phase = Phase.START

# Precompute arc lengths only within each confirmed sector. Map the two branches
# to the same interval of the main route, including the reversed course.
func _index_route(track: Track, shortcut: bool) -> void:
	var line := track.route(shortcut)
	var lengths := PackedFloat64Array([0.0])
	for i in line.size()-1:
		lengths.append(lengths[i]+line[i].distance_to(line[i+1]))
	var entry := track.main[track.merge if track.reverse else track.split]
	var exit_point := track.main[track.split if track.reverse else track.merge]
	var a := line.find(entry)
	var b := line.find(exit_point)
	var first := 0
	for k in 5:
		var last := line.find(gates[k].origin,first+1)
		if not shortcut or (first < a and b < last):
			var points := line.slice(first,last+1)
			var values := PackedFloat64Array()
			var lo := 0.0
			var hi := 1.0
			if shortcut:
				var main: Dictionary = sectors[k][0]
				lo = main.values_at[main.points.find(entry)]
				hi = main.values_at[main.points.find(exit_point)]
			for i in range(first,last+1):
				var t := (lengths[i]-lengths[first])/(lengths[last]-lengths[first])
				if shortcut:
					if i < a:
						t = lo*(lengths[i]-lengths[first])/(lengths[a]-lengths[first])
					elif i <= b:
						t = lerpf(lo,hi,(lengths[i]-lengths[a])/(lengths[b]-lengths[a]))
					else:
						t = lerpf(hi,1,(lengths[i]-lengths[b])/(lengths[last]-lengths[b]))
				values.append(t)
			sectors[k].append({"points":points,"values_at":values})
		first = last

func fraction_at(sector: int, at: Vector3) -> float:
	var best := INF
	var value := 0.0
	for branch: Dictionary in sectors[sector]:
		var points: PackedVector3Array = branch.points
		var distances: PackedFloat64Array = branch.values_at
		for i in points.size()-1:
			var segment := points[i+1]-points[i]
			var t := clampf((at-points[i]).dot(segment)/segment.length_squared(),0,1)
			var distance := at.distance_squared_to(points[i]+segment*t)
			if distance < best:
				best = distance
				value = lerpf(distances[i],distances[i+1],t)
	return value

func advance(frames: Array) -> void:
	if phase == Phase.START:
		tick += 1
		if tick == 0:
			phase = Phase.RUNNING
		return
	if phase not in [Phase.RUNNING,Phase.AFTER]:
		return
	tick += 1
	var finished := 0
	for d in drivers:
		if d.finish == INF and tick > d.hold_until:
			_step(d,frames[d.slot])
		if d.finish != INF:
			finished += 1
			if not trial:
				deadline = minf(deadline,d.finish+GRACE)
	if finished > 0 and not trial:
		phase = Phase.AFTER
	if finished == drivers.size() or tick >= deadline:
		for d in drivers:
			d.dnf = d.finish == INF
		results = drivers.duplicate()
		results.sort_custom(ahead)
		phase = Phase.RESULT

func ahead(a: Driver, b: Driver) -> bool:
	if a.finish != b.finish:
		return a.finish < b.finish
	if a.finish == INF and a.progress() != b.progress():
		return a.progress() > b.progress()
	if a.last_gate != b.last_gate:
		return a.last_gate < b.last_gate
	return a.slot < b.slot

func _step(d: Driver, frame: Dictionary) -> void:
	var marker: Vector3 = frame.marker
	d.off = d.off+1 if frame.get("outside",false) else 0
	if d.systems and d.systems.arcade and tick >= d.protected_until and (
			frame.get("crash",false) or d.off >= HZ/2):
		d.resets += 1
		d.reason = "Explosion"
		d.respawning = true
		d.hold_until = tick+Systems.CRASH
		d.protected_until = d.hold_until+HZ
		d.off = 0
		return
	if frame.get("reset",false) or d.off >= 3*HZ:
		_reset(d,"Strecke verlassen" if d.off >= 3*HZ else "Manuell")
		return
	if d.sector == 0 and d.started and marker.distance_squared_to(gates[-1].origin) > 100:
		d.left_line = true
	var hits: Array[Vector2] = []
	for i in gates.size():
		var gate := gates[i]
		var before := gate.inverse()*d.previous
		var after := gate.inverse()*marker
		if before.z <= 0 or after.z > 0:
			continue
		var t := before.z/(before.z-after.z)
		var point := before.lerp(after,t)
		if absf(point.x) <= half_width and point.y >= -0.5 and point.y <= 5:
			hits.append(Vector2(t,i))
	hits.sort()
	d.previous = marker
	for hit in hits:
		var index := int(hit.y)
		var time := tick-1+float(hit.x)
		if time > deadline:
			break
		# The time-trial nose starts on the plane. Suspension settling or
		# backing over the line before K1 must never count as a lap.
		if index == 4 and d.sector == 0 and not d.left_line:
			d.started = true
			continue
		if index < d.sector:
			continue
		if index != d.sector:
			_reset(d,"K%d verpasst" % (d.sector+1))
			return
		d.started = true
		if index < 4:
			d.last_gate = time
			d.sector += 1
		else:
			var duration := time-d.lap_start
			d.laps.append(duration if d.valid else -1.0)
			if d.valid:
				d.best = minf(d.best,duration)
			d.valid = true
			d.sector = 0
			d.left_line = false
			d.lap_start = time
			if d.laps.size() == target:
				d.finish = time
				return
	# Refresh intermediate standings at 10 Hz, and exactly at each crossing/deadline.
	if (tick+d.slot)%12 == 0 or not hits.is_empty() or tick >= deadline:
		d.fraction = fraction_at(d.sector,marker) if d.started else 0.0

func _reset(d: Driver, reason: String) -> void:
	d.left_line = false
	d.resets += 1
	d.respawning = false
	d.reason = reason
	d.hold_until = tick+HOLD
	d.protected_until = tick+PROTECTION
	d.off = 0
	d.fraction = 0
	if trial:
		d.valid = false

func anchor(d: Driver, occupied: Callable) -> Transform3D:
	var base := gates[d.sector-1]
	for depth: int in [0,6,12,18]:
		for side: int in [0,3,-3]:
			var pose := base.translated_local(Vector3(side,0,depth))
			if not occupied.call(pose):
				return pose
	return base

static func clock(ticks: float) -> String:
	if not is_finite(ticks) or ticks < 0:
		return "–:––,–––"
	var ms := roundi(ticks*1000/HZ)
	return "%d:%02d,%03d" % [ms/60000,(ms/1000)%60,ms%1000]
