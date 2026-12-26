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
	motor.rival_pull = source.rival_pull
	motor.rival_engine = source.rival_engine
	motor.curves = source.curves
	motor.field_size = source.field_size
	motor.cpu = true
	motor.surfaces = source.surfaces
	motor.speed_scales = source.speed_scales
	motor.acceleration_scales = source.acceleration_scales
	profile = level.driving_profiles.slice(9*model,9*model+9)
	track = level.course_index

# Follow the chosen arm through the common gate. Skip the empty slots in
# the short column and continue on the main road after the merge.
func bearings(level: Level, line: Line, section: int, mask: int) -> void:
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
		if step<=1:
			boundaries.append(a*UNIT)
			boundaries.append(b*UNIT)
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
	var ray := Vector2.ZERO
	var blocked := 0
	while k>=0:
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
	throttle = clampi(int((power*(1+deficit)+0.25*deficit)*100),0,100)*0.01
	var facing := Vector2(forward.x,forward.z)
	var slip := facing.angle_to(Vector2(motion.x,motion.z))
	if absf(slip)<=PI/4:
		facing = facing.rotated(slip*0.15)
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
	elif zone>0:
		brake = clampi(int((speed*3.6-zone)*0.5),0,50)
		if brake:
			throttle = 0

func request(section: int, brake: bool, disabled: bool, ramp: bool, preference: float) -> bool:
	if brake or disabled or turbo.charge<100 or turbo.active:
		return false
	if track==4 and absi(section)>40 and absi(section)<54:
		return false
	if track==0 and ((section>-162 and section< -156) or (section>90 and section<102)):
		return false
	return ramp or (sight>3 and curve<1.07+0.13*preference and absf(steering)<3+5*preference)

func traction() -> float:
	return motor.longitudinal(motor.road_mean)*9.81

func accelerate(dt: float, speed: float, target: float, brake: int, pace: float) -> float:
	var pull := motor.advance(dt,speed,throttle)
	if throttle==0:
		pull = motor.pull
	if turbo.active:
		pull += motor.turbo_pull(speed,turbo,throttle>0)
	var grip := traction()
	if speed>target:
		return move_toward(speed,target,dt*minf(18+brake*0.2,grip*motor.class_grip))
	var acceleration := minf(pull*pace,grip)
	if motor.rival_grip.is_empty():
		acceleration = minf(pull,54 if turbo.active else 51)*pace
	return clampf(speed+dt*(acceleration-0.15),0,target)
