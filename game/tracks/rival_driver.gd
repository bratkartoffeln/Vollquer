extends RefCounted
## A driver's sight line is limited by the inside edges of the road gates.
const Level = preload("level.gd")
const Line = preload("racing_line.gd")
const Handling = preload("handling.gd")
const Turbo = preload("turbo.gd")
var motor := Handling.new()
var turbo := Turbo.new()
var profile := PackedFloat32Array()
var high := false
var shifting := 0.0
var sight := 0
var curve := 1.0
var steering := 0.0
var throttle := 0.0
var track := -1
var gates := PackedVector3Array()
var edges := PackedVector3Array()
var headings := PackedFloat32Array()
var cached_section := -999
var cached_mask := -1
var surface := 0
var origin_height := 0.0

func setup(source: Handling, model: int, level: Level) -> void:
	motor.slot = model
	motor.rows = source.rows.duplicate()
	if not source.rival_engine.is_empty():
		motor.rival_engine = source.rival_engine
		var row := source.rows[model].duplicate()
		for j in 17:
			row[j+2] = source.rival_engine[j]
		motor.rows[model] = row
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
	edges.clear()
	headings.clear()
	var index := posmod(absi(section)-1,level.route.size())
	var road := line.road_at(line.lengths[index],mask)
	var j := index-road.first
	var next := 0
	for step in level.lookahead[-1]+1:
		var id := road.offset+j-1 if road.bit and j else index
		var edge := level.gate_edges[id]
		var point := road.points[j]
		if not step:
			origin_height = point.y
			surface = int(edge.y)
		elif step==level.lookahead[next]:
			gates.append(point)
			edges.append(Vector3(edge.x,0,edge.z))
			var forward := road.points[j+1]-point
			headings.append(atan2(forward.z,forward.x))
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

func aim(position: Vector3, forward: Vector3, level: Level, skill: int, speed: float) -> void:
	motor.select_class(skill)
	var eye := Vector2(position.x,position.z)
	var k := gates.size()-1
	var ray := Vector2.ZERO
	while k>=0:
		ray = Vector2(gates[k].x,gates[k].z)-eye
		var clear := true
		for i in k:
			var relative := Vector2(gates[i].x,gates[i].z)-eye
			var edge := Vector2(edges[i].x,edges[i].z)
			if ray.cross(relative-edge)*ray.cross(relative+edge)>0:
				clear = false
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
	var grade := (gates[k].y-origin_height)/(0.021*40*sight)
	var uphill := sqrt(maxf(1,1+grade*profile[7]*1.1))
	var setting: float = profile[0]*[1.0,0.7,0.4,0.4][skill]
	var power := (0.8+0.5*setting)*uphill/(1+profile[2]*6/(k*3+6))
	var desired := (120+profile[3]*60)/(1+0.4*(curve-1))
	var deficit := maxf(0,1-speed*3.6/desired)*profile[3]*1.5
	throttle = clampf(power*(1+deficit)+0.25*deficit,0,1)
	var angle := Vector2(forward.x,forward.z).angle_to(ray)
	steering = angle*75*(1+0.25*(curve-1))
	if motor.slot in [5,8]:
		steering *= 1.2
	steering = clampf(steering*[1.0,0.9,0.8,0.75][skill],-100,100)

func request(section: int, brake: bool, disabled: bool, ramp: bool, preference: float) -> bool:
	if brake or disabled or turbo.charge<100 or turbo.active:
		return false
	if track==4 and absi(section)>40 and absi(section)<54:
		return false
	if track==0 and ((section>-162 and section< -156) or (section>90 and section<102)):
		return false
	return ramp or (sight>3 and curve<1.07+0.13*preference and absf(steering)<3+5*preference)

func accelerate(dt: float, speed: float, target: float, brake: int, pace: float) -> float:
	var threshold := motor.low_speed()
	if speed<threshold*0.75:
		high = false
		shifting = 0
	elif not high and speed>threshold*0.91:
		shifting += dt
		high = shifting>=0.57 or speed>threshold*1.04
	else:
		shifting = 0
	var pull := motor.acceleration(absf(speed),high)*throttle
	if turbo.active:
		pull += motor.turbo_pull(speed,turbo,true)
	if speed>target:
		return move_toward(speed,target,dt*(18+brake*0.2))
	return minf(target,speed+dt*(pull*pace-0.15))
