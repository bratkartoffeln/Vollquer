extends RefCounted
## A driver's sight line is limited by the inside edges of the road gates.
const Level = preload("level.gd")
const Line = preload("racing_line.gd")
const Handling = preload("handling.gd")
const Turbo = preload("turbo.gd")
var motor := Handling.new()
var turbo := Turbo.new()
var profile := PackedFloat32Array()
var sight := 0
var curve := 1.0
var steering := 0.0
var throttle := 0.0
var track := -1
const UNIT := 0.045
var gates := PackedVector2Array()
var left := PackedVector2Array()
var right := PackedVector2Array()
var heights := PackedFloat32Array()
var side := 0.0
var brake := 0
var heading_error := 0.0
var stuck := 0
var backing := false
var reverse_gear := false
var reverse_pressure := 0
var locked := false
var avoiding := false
var origin := Vector2.ZERO
var boundaries := PackedVector2Array()
var headings := PackedFloat32Array()
var cached_section := -999
var cached_mask := -1
var surface := 0
var origin_height := 0.0

func setup(source: Handling, model: int, level: Level) -> void:
	motor.slot = model
	motor.rows = source.rows
	motor.rival_grip = source.rival_grip
	motor.rival_steering = source.rival_steering
	motor.rival_pull = source.rival_pull
	motor.rival_engine = source.rival_engine
	motor.curves = source.curves
	motor.field_size = source.field_size
	motor.human_count = source.human_count
	motor.cpu = true
	motor.surfaces = source.surfaces
	motor.speed_scales = source.speed_scales
	motor.acceleration_scales = source.acceleration_scales
	profile = level.driving_profiles.slice(9*model,9*model+9)
	track = level.course_index

# Follow the chosen arm through the common gate. Skip the empty slots in
# the short column and continue on the main road after the merge.
func bearings(level: Level, line: Line, section: int, mask: int) -> void:
	mask = line.steering_mask(section,mask)
	if section==cached_section and mask==cached_mask:
		return
	cached_section = section
	cached_mask = mask
	gates.clear()
	left.clear()
	right.clear()
	heights.clear()
	boundaries.clear()
	headings.clear()
	var index := posmod(absi(section)-1,level.route.size())
	var road := line.road_at(line.lengths[index],mask)
	var j := index-road.first
	var next := 0
	var mirror := Vector2(-1,1) if level.reflected else Vector2.ONE
	for step in level.lookahead[-1]+2:
		var id := road.sector(j)
		var point := road.points[j]
		var edge := level.gate_edges[id]
		# Integer midpoints truncate the half-width toward the first edge.
		# The usable ends are truncated separately after the 18-unit inset.
		var center := Vector2(point.x,point.z)/UNIT
		var inset := Vector2(edge.x,edge.z)/UNIT
		var width := inset+inset.normalized()*18
		var a := (center-width).round()
		var b := (center+width).round()
		# The Windows driver measures lateral position across the whole
		# approach, even when it already aims for one half of a split gate.
		if step<=1:
			boundaries.append(a*UNIT)
			boundaries.append(b*UNIT)
		var height := float(level.gate_heights[id]) if not level.gate_heights.is_empty() else 3*point.y/0.021
		if not level.gate_splits.is_empty() and level.gate_splits[id]:
			var alternate := false
			for fork in line.roads:
				if fork.bit and fork.first>=id:
					alternate = (mask & fork.bit)!=0
					break
			var half := a+Vector2(Vector2i((b-a)*0.5))
			if (level.gate_splits[id]==1)!=alternate:
				a = half
				height = level.gate_mid_heights[id]
			else:
				b = half
			center = (a+b)*0.5
			inset = (b-a)*0.5-(b-a).normalized()*18
		var mid := (a+Vector2(Vector2i((b-a)*0.5)))*UNIT
		if next>headings.size():
			headings.append((mid-gates[-1]).angle())
		if not step:
			origin = mid
			origin_height = height
			surface = int(edge.y)
		elif next<level.lookahead.size() and step==level.lookahead[next]:
			gates.append(mid)
			heights.append(height)
			left.append((mirror*(center-inset)).floor()*mirror*UNIT)
			right.append((mirror*(center+inset)).floor()*mirror*UNIT)
			next += 1
		index += 1
		j += 1
		if road.bit and j==road.points.size()-1:
			index = road.exit
		if index==level.route.size():
			index = 0
		if road==line.main or j==road.points.size()-1:
			road = line.road_at(line.lengths[index],mask)
			j = index-road.first

func aim(position: Vector3, forward: Vector3, level: Level, skill: int, speed: float,
		motion: Vector3, gap := INF, axle_delta := Vector2.ZERO, other_side := 0.0) -> void:
	motor.select_class(skill)
	var eye := Vector2(position.x,position.z)
	var first := eye.distance_to(boundaries[0])+eye.distance_to(boundaries[2])
	var second := eye.distance_to(boundaries[1])+eye.distance_to(boundaries[3])
	side = first/maxf(0.001,second) if first>=second else -second/maxf(0.001,first)
	if level.reflected:
		side = -side
	var k := gates.size()-1
	var ray := gates[0]-eye
	var blocked := 0
	# When the second target is blocked, the original keeps its bearing
	# for steering but uses the first target for speed and gradient.
	while k>0:
		ray = gates[k]-eye
		var clear := true
		for i in k:
			var a := ray.angle_to(gates[k]-left[i])
			var b := ray.angle_to(gates[k]-right[i])
			if a*b>=0:
				clear = false
				blocked = -1 if a<0 else 1
				break
		if clear:
			break
		k -= 1
	sight = level.lookahead[k]
	var bend := 0.0
	var count := mini(k+1,headings.size()-1)
	for i in count:
		var delta := angle_difference(headings[i],headings[i+1])
		bend += delta*delta
	var roughness := maxf(0,(8-motor.surfaces[surface])*0.125)
	curve = 1+(0.8+roughness)*bend*(0.6+0.4*profile[6])*1.6/count
	var grade := (heights[k]-origin_height)/(40*sight)
	var uphill := sqrt(maxf(1,1+grade*profile[7]*1.1))
	var setting: float = profile[0]*[1.0,0.7,0.4,0.4][skill]
	var power := (0.8+0.5*setting)*uphill/(1+profile[2]*6/(k*3+6))/(1+0.4*(curve-1))
	var deficit := maxf(0,1-speed*3.6/(120+profile[3]*60))*profile[3]*1.5
	var percent := clampf((power*(1+deficit)+0.25*deficit)*100,0,100)
	throttle = int(percent)*0.01
	reverse_pressure = mini(100,int(percent*1.5))
	var facing := Vector2(forward.x,forward.z)
	var slip := facing.angle_to(Vector2(motion.x,motion.z))
	if absf(slip)<=PI/4:
		facing = facing.rotated(slip*0.15)
	heading_error = facing.angle_to(gates[0]-origin)
	steering = facing.angle_to(ray)*75*(1+0.25*(curve-1))
	if motor.slot in [5,8]:
		steering *= 1.2
	steering = clampf(steering*[1.0,0.9,0.8,0.75][skill],-100,100)
	avoid(facing.angle_to(axle_delta),gap,other_side,skill)
	if blocked and k>2 and curve<2 and absf(angle_difference((gates[0]-origin).angle(),headings[0]))<0.3:
		var goal := -blocked*(curve-1)*50
		steering += (goal-steering)/(2.5*maxf(1,-blocked*side))

func avoid(angle: float, gap: float, other_side: float, skill: int) -> void:
	var reach := (0.4+0.19*skill)*800*UNIT
	avoiding = gap<reach and absf(angle)<0.3
	if not avoiding:
		return
	var angle_left := (PI/2 if angle>=0 else -PI/2)-3*angle
	var goal := -40*angle_left*(1-gap/reach)
	if (other_side< -1.9 and goal<0) or (other_side>1.9 and goal>0):
		goal = -goal
	steering += (goal-steering)/curve

func zone_command(zone: int, speed: float) -> void:
	brake = 0
	if zone==500:
		throttle = 1
		reverse_pressure = 100
	if zone>0 and zone!=500:
		brake = clampi(int((speed*3.6-zone)*0.5),0,50)
		if brake:
			throttle = 0

# The counter at +0x60 advances once per decision in units of 36 Hz
# steps. Three local trouble spots keep a manoeuvre going after release.
func manoeuvre(section: int, forward: float, slots: int, flying := false, mirrored := false) -> void:
	var gate := absi(section)
	var special := (track==1 and gate>=85 and gate<=94 and (side>0 if mirrored else side<0)) \
			or (track==4 and section>=62 and section<=64) or (track==5 and gate>=146 and gate<=148)
	if absf(heading_error)>1.4 or (forward<25.0/3.6 and not flying) or (stuck>43.2 and special):
		stuck += slots
		if stuck>=151.2:
			stuck = 0
	else:
		stuck = 0
	backing = stuck>43.2 and stuck<97.2
	if backing:
		throttle = 0
		brake = reverse_pressure
		if stuck<54:
			steering = 0
		elif special:
			steering = 100 if mirrored else -100
		else:
			steering = minf(-70,steering) if steering<0 else maxf(70,steering)
	elif (stuck>97.2 and stuck<108) or flying:
		steering = 0

func reset() -> void:
	stuck = 0
	heading_error = 0
	backing = false
	reverse_gear = false
	locked = false
	reverse_pressure = 0
	throttle = 0
	brake = 0
	steering = 0
	turbo.interrupt()
	motor.reset()

func request(section: int, brake: bool, disabled: bool, ramp: bool, preference: float) -> bool:
	if backing or brake or disabled or turbo.charge<100 or turbo.active:
		return false
	if track==4 and absi(section)>40 and absi(section)<54:
		return false
	if track==0 and ((section>-162 and section< -156) or (section>90 and section<102)):
		return false
	return ramp or (sight>3 and curve<1.07+0.13*preference and absf(steering)<3+5*preference)

func traction() -> float:
	return motor.traction(motor.road_mean)

# 0x444d91 and 0x444e6c. All computer drivers use the twelfth steering
# row and write the angle directly. Only the visible wheels ease in.
func steer(speed: float) -> void:
	var input := int(steering)*(-0.01 if backing else 0.01)
	var row := motor.rival_steering
	var gain := 0.3+maxf(0,row.x-absf(speed)*3.6)/row.y
	motor.lock_angle = input*gain*5/maxf(0.01,motor.road_mean)
	motor.wheel_display = lerpf(motor.wheel_display,input,0.1)

func engine_step(dt: float, speed: float) -> float:
	var sample := motor.phase+dt*Turbo.RATE>=1-1e-8
	if sample:
		steer(speed)
	if not backing:
		reverse_gear = false
	locked = brake>50 and not reverse_gear
	var pedal := -brake*0.01 if reverse_gear else throttle
	var drive := motor.advance(dt,speed,pedal,true,turbo)
	if sample and backing and brake>5 and speed<=2:
		reverse_gear = true
	return drive

# XZ carry velocity in m/s. Y returns spin, with the same sign as Godot yaw.
func integrate(dt: float, velocity: Vector3, facing: Vector3, spin: float, pace: float) -> Vector3:
	# The fixed 72 Hz field step ends at or before the next motor sample.
	var drive := motor.pull
	engine_step(dt,velocity.dot(facing))
	return motor.motion(dt,velocity,facing,spin,drive*pace,traction(),locked,motor.road_mean)
