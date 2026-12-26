extends RefCounted
## Six places on the grid, with kinematic rivals using the imported AI ratings.
const Fleet = preload("fleet.gd")
const Level = preload("level.gd")
const Line = preload("racing_line.gd")
var line: Line
var order: Array[int] = [0]
var models: Array[int] = []
var cars: Array[Node3D] = []
var progress := PackedFloat64Array([0])
var speed := PackedFloat32Array([0])
var lane := PackedFloat32Array([0])
var delay := PackedFloat32Array([0])
var guard := PackedFloat32Array([0])
var profiles := PackedFloat32Array()
var completed := 0
var cutoff := 0
var eliminated := false
var bomb := -1
var pace := 1.0

static func vehicle(fleet: Fleet, slot: int, ghost := false) -> Node3D:
	var node := Node3D.new()
	var radius: float = fleet.spec(slot).radius
	for j in 5:
		var part := fleet.part(slot*5+j)
		part.position = fleet.offsets[slot*5+j]+Vector3.UP*radius
		if ghost:
			part.transparency = 0.58
		node.add_child(part)
	return node

func setup(level: Level, fleet: Fleet, player: int, solo: bool) -> void:
	line = Line.new(level.route)
	models.append(player)
	cars.append(null)
	if solo:
		return
	var path := Level.path(0).get_base_dir().path_join("drivers.vqa")
	if fleet.rules:
		if fleet.rules.drivers.size()==42:
			profiles = fleet.rules.drivers.duplicate()
		pace = fleet.rules.rival_speed
	elif FileAccess.file_exists(path) and FileAccess.get_size(path) == 168:
		profiles = FileAccess.get_file_as_bytes(path).to_float32_array()
	for value in profiles:
		if not is_finite(value) or value < 0 or value > 1:
			profiles.clear()
			break
	for i in range(1,6):
		var id: int = Fleet.ORDER[(Fleet.ORDER.find(player)+i)%Fleet.ORDER.size()]
		var rival := vehicle(fleet,id)
		level.add_child(rival)
		cars.append(rival)
		models.append(id)
		order.append(i)
		progress.append(-1.0-8.5*floorf(i/2.0))
		speed.append(0)
		lane.append(-2.2 if i%2 else 2.2)
		delay.append(0)
		guard.append(0)
		rival.transform = line.pose(progress[i],lane[i])

func rating(i: int, key: int) -> float:
	return 0.65 if profiles.is_empty() else profiles[(i-1)*6+key]

func advance(dt: float, level: Level, car: RigidBody3D, difficulty: int, obstacles: bool, pursuit: bool) -> void:
	progress[0] = line.project(car.position,progress[0])
	var now := level.clock
	for i in order:
		if i == 0:
			continue
		var node := cars[i]
		delay[i] -= dt
		guard[i] -= dt
		if delay[i] > 0:
			continue
		node.show()
		var d := progress[i]
		var f := line.direction(d)
		var ahead := line.direction(d+25)
		var corner := clampf(1-f.dot(ahead),0,1)
		var target := pace*(22+4*difficulty+6*rating(i,2))*(1-0.65*corner*rating(i,3)-ahead.y*rating(i,4))
		if fmod(now+i*1.87,6.7)<1.1 and corner<0.15:
			target += 8
		var offset := 2.3*sin(now*0.68+i*4.0)
		for j in order:
			if j == i:
				continue
			var gap := fposmod(progress[j]-d,line.length)
			if gap < 12:
				var other := lane[j] if j else (car.position-line.at(d)).dot(node.basis.x)
				offset = -2.6 if other>0 else 2.6
				if absf(other-lane[i]) < 2.1 and gap < 6.5:
					target *= 1-0.72*rating(i,5)
		lane[i] = move_toward(lane[i],offset,dt*(2+3*rating(i,1)))
		speed[i] = move_toward(speed[i],target,dt*(10+14*rating(i,0)))
		progress[i] += speed[i]*dt
		node.transform = line.pose(progress[i],lane[i])
		for j in range(1,5):
			node.get_child(j).rotate_x(-speed[i]*dt*2.7)
		if guard[i]>0:
			continue
		if obstacles:
			for actor in level.actors:
				if actor.kind not in [300,302,303,304,357] or actor.position.distance_squared_to(node.position)>1600:
					continue
				var axis := node.basis.z*1.7
				if actor.overlaps(actor.to_local(node.position+axis),actor.to_local(node.position-axis),0.9):
					node.hide()
					delay[i] = 1.25
					guard[i] = 3.2
					speed[i] = 0
					break
		if node.visible and car.visible and not car.freeze:
			var rel := car.position-node.position
			if absf(rel.y)<1.9 and absf(rel.dot(node.basis.x))<1.9 and absf(rel.dot(node.basis.z))<3.6:
				var side := 1 if rel.dot(node.basis.x)>0 else -1
				car.linear_velocity += node.basis.x*side*(2.5+rating(i,1))
				speed[i] *= 0.82
				lane[i] = clampf(lane[i]-side,-2.8,2.8)
				guard[i] = 0.48
	order.sort_custom(func(a,b): return progress[a]>progress[b])
	if pursuit and order.size()>1:
		if progress[order[0]] >= (cutoff+1)*line.length:
			cutoff += 1
			var loser: int = order.pop_back()
			if loser:
				cars[loser].hide()
			else:
				eliminated = true
		bomb = order.back() if order.size()>1 else -1
