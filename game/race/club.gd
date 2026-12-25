extends RefCounted
const Line = preload("line.gd")
const Frame = preload("input_frame.gd")
const Car = preload("../drive/kiesel.gd")
const Director = preload("director.gd")
const HZ := Director.HZ
const REACTION := 29 # 0.24 s
const PLAN := 12
const HOLD := 60
const HORIZON := 1.2

var slot: int
var line: Line
var index := 0
var lane := 0
var lane_until := 0
var factor: float
var response: int
var cruise := 0.0
var next_plan := 0
var next_speed := 0
var gap_limit := INF
var stalled := 0
var best_progress := -INF
var recovery := 0
var lap := -1
var rng := RandomNumberGenerator.new()
var routes: Array[String] = []
var jams: Array[int] = []
var reset_nodes: Array[int] = []
var passes := 0
var changes := 0
var braking := 0
var lane_ticks := [0,0,0]
var speed_sum := 0.0
var samples := 0
var peak := 0.0
var behind := {}

func _init(seat: int, start_seed: int, lines: Array, at: Vector3) -> void:
	slot = seat
	rng.seed = start_seed*137+slot
	response = REACTION+rng.randi_range(-2,2)
	lane = -1 if seat%2 == 0 else 1
	_choose(lines,0,at)
	lane_until = 2*HZ

func _choose(lines: Array, current: int, at: Vector3, service := false) -> void:
	lap = current
	factor = rng.randf_range(0.90,0.95)
	# With no damage or boost the shorter path saves distance, but has less grip.
	var yard := rng.randf() < (0.65 if slot%2 else 0.35)
	yard = yard and not service
	line = lines[int(yard)]
	index = line.nearest(at,0,23)
	routes.append("G" if yard else "W")

func on_reset(sector: int) -> void:
	reset_nodes.append(line.nodes[index])
	index = line.anchors[sector]
	stalled = 0
	recovery = 0
	best_progress = -INF
	lane = 0
	next_plan = 0
	next_speed = 0

func _traffic(cars: Array[Car], tick: int) -> void:
	var car := cars[slot]
	var lateral := line.right[index]
	var forward := Vector3.UP.cross(lateral)
	var speed := car.linear_velocity.dot(forward)
	var x := lateral.dot(car.position-line.points[index])
	var scores := [0.30,0.0,0.30]
	var clear := [true,true,true]
	var safe_speed := [INF,INF,INF]
	var ahead := (index+roundi(maxf(0,speed)*HORIZON/line.spacing))%line.size
	for other in cars:
		if other == car or other.collision_layer == 0:
			continue
		var delta := other.position-car.position
		var gap := forward.dot(delta)
		if gap < -14 or gap > 48:
			continue
		var relative := other.linear_velocity-car.linear_velocity
		var closing := -relative.dot(forward)
		var other_x := x+delta.dot(lateral)
		var vx := clampf(relative.dot(lateral),-4,4)
		var space := (car.track_width+other.track_width)*0.5+0.65
		for option in 3:
			var candidate := option-1
			var offset := line.offset(ahead,candidate)
			# Check the swept lane change as well as the final gap.
			for dt: float in [0.3,0.7,HORIZON]:
				var separation := gap-closing*dt
				var side := absf(lerpf(x,offset,minf(dt/0.7,1))-other_x-vx*dt)
				if side < space and absf(separation) < 5.5:
					clear[option] = false
					scores[option] += 12
			if gap > 0 and absf(other_x-offset) < space:
				scores[option] += maxf(0,24-gap+closing*HORIZON)*0.25
				if gap < 8+maxf(0,closing)*HORIZON:
					safe_speed[option] = minf(safe_speed[option],maxf(0,speed-closing+(gap-7)*0.7))
	var choice := lane+1
	scores[choice] -= 0.65
	if tick >= lane_until and line.junction(ahead) == 0:
		for i in 3:
			if clear[i] and scores[i] < scores[choice]:
				choice = i
	if lane != choice-1:
		changes += 1
		lane = choice-1
		lane_until = tick+HOLD
	gap_limit = safe_speed[choice]

func input(tick: int, d: Director.Driver, cars: Array[Car], lines: Array) -> Frame:
	var frame := Frame.new(tick,slot)
	var car := cars[slot]
	if tick < response or tick < d.hold_until or d.finish != INF:
		return frame
	if d.laps.size() != lap:
		_choose(lines,d.laps.size(),car.position,d.systems != null and d.systems.damage.max() > 15)
	index = line.nearest(car.position,index)
	# If contact pushed the car into the other route, follow the road it is on.
	if index > line.entry and index < line.exit_index and car.position.distance_squared_to(line.points[index]) > 49:
		var other: Line = lines[1-int(line.shortcut)]
		var near := other.nearest(car.position,(other.entry+other.exit_index)/2,(other.exit_index-other.entry)/2+1)
		if other.points[near].distance_squared_to(car.position) < 36:
			line = other
			index = near
			routes[-1] = "G" if line.shortcut else "W"
	var progress := d.progress() if d.started else -0.005*car.position.distance_to(line.points[0])
	if progress > best_progress+0.001:
		best_progress = progress
		stalled = 0
	else:
		stalled += 1
	if stalled == 2*HZ:
		jams.append(line.nodes[index])
		recovery = 112
	if stalled >= 5*HZ:
		frame.reset = true
		return frame
	if recovery > 0:
		recovery -= 1
		if recovery > 5:
			frame.brake = 0.7
			frame.steer = signf(car.to_local(line.target(index,10,0)).x)
		return frame
	if tick >= next_plan:
		_traffic(cars,tick)
		next_plan = tick+PLAN
	var speed := car.linear_velocity.length()
	if tick >= next_speed:
		var future := (index+roundi(speed*0.24/line.spacing))%line.size
		cruise = factor*line.limits[future]
		if d.systems and d.systems.arcade:
			cruise *= 1.12
		next_speed = tick+REACTION
	var target_speed := minf(cruise,gap_limit)
	var local := car.to_local(line.target(index,10+0.45*speed,lane))
	frame.steer = clampf(atan2(local.x,-local.z)*1.45,-1,1)
	frame.gas = clampf((target_speed-speed)*0.52,0,1)
	if car.front_drive == 0:
		# Ease off the rear axle while it is still rotating after turn-in.
		frame.gas *= 1.0-smoothstep(0.35,1.05,absf(car.angular_velocity.y))
	frame.brake = clampf((speed-target_speed)*0.24,0,1)
	if d.systems and tick >= d.protected_until:
		var s := d.systems
		frame.boost = frame.gas > 0.7 and absf(frame.steer) < 0.16 and speed > 12 and cruise > 24
		if s.arcade:
			# Save the pulse for a stretch with enough room to use it.
			var ahead := (index+roundi(speed*1.35/line.spacing))%line.size
			frame.boost = s.energy >= 100 and speed > 8 and frame.gas > 0.4 and absf(frame.steer) < 0.18 and gap_limit == INF and line.limits[ahead] >= 27
		if s.item and tick%PLAN == slot:
			match s.item:
				1: frame.item = s.energy <= 60
				2: frame.item = s.damage.max() > 0
				3: frame.item = true
				4,5,6: frame.item = tick >= 5*HZ
				7: frame.item = line.shortcut and index >= line.entry-5 and index < line.exit_index
				8: frame.item = cruise > 24
	if frame.brake > 0.05:
		braking += 1
	lane_ticks[lane+1] += 1
	samples += 1
	speed_sum += speed
	peak = maxf(peak,speed)
	return frame

func count_passes(race: Director) -> void:
	var driver := race.drivers[slot]
	for other in race.drivers:
		if other == driver or not other.started or not driver.started or other.finish != INF:
			continue
		var delta := driver.progress()-other.progress()
		if delta < -0.02:
			behind[other.slot] = true
		elif delta > 0.02 and behind.erase(other.slot):
			passes += 1

func report(d: Director.Driver) -> Dictionary:
	return {"slot":slot,"lanes":lane_ticks,"changes":changes,"passes":passes,
		"brake_ticks":braking,"kmh":snappedf(3.6*speed_sum/maxi(1,samples),0.1),
		"peak":snappedf(peak*3.6,0.1),"resets":reset_nodes,"jams":jams,"routes":routes,
		"time":snappedf(d.finish/HZ,0.001) if not d.dnf else -1.0}
