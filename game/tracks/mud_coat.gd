extends RefCounted
## Eigen only. Each side picks up mud or dry dust at its own tyres.
const Level = preload("level.gd")
const Car = preload("../drive/kiesel.gd")
const Flight = preload("flight.gd")
const Precipitation = preload("precipitation.gd")
const MUD := [2,12,22]
const WATER := [6,16,26]
const DUST := [1,11,21]

class Layer:
	var amount := Vector2.ZERO
	var previous := Vector3.INF
	# The ash layer and the wipers use this same driver's road sample.
	var distance := 0.0
	var water := 0.0
	var wet_points := PackedVector2Array()
	var travel := Vector2.ZERO
	var raining := false
	var snowing := false
	var treads: PackedVector3Array
	var wheels: Array[MeshInstance3D] = []
	var sides := PackedInt32Array()

	func _init(body: Node3D) -> void:
		treads = body.get_meta(&"tread_points",PackedVector3Array())
		for i in 4:
			var rim := body.rims[i] if body is Car else body.get_child(i+1) as Node3D
			# The rear wheels of Smoke are pairs attached to a shared hub.
			if rim is MeshInstance3D:
				wheels.append(rim)
			else:
				wheels.append_array(rim.get_children())
		if treads.size()==wheels.size():
			for point in treads:
				sides.append(int(point.x>0))

	func apply(shell: MeshInstance3D, next: Vector2) -> void:
		if amount==next:
			return
		amount = next
		var box := shell.mesh.get_aabb()
		shell.set_instance_shader_parameter(&"mud_cover",Vector4(amount.x,amount.y,box.position.y,1.0/box.size.y))
		for i in sides.size():
			var dirt := amount[sides[i]]
			wheels[i].set_instance_shader_parameter(&"mud_cover",Vector4(dirt,dirt,0,0))

var level: Level
var weather: Precipitation
var sample_treads := false
var gold_rush := false

func _init(course: Level, precipitation: Precipitation) -> void:
	level = course
	weather = precipitation
	gold_rush = Level.FILES[course.course_index]=="usa"
	# Check the actual course once. Even without mud or water the
	# per-car distance and local weather still drive ash and wipers.
	if course.surface_grid:
		if course.course_index==Level.GERMANY:
			sample_treads = true
			return
		var strips := course.surface_grid.strips
		for i in range(5,strips.size(),Level.SurfaceGrid.STRIDE):
			if strips[i] in MUD or strips[i] in WATER or (gold_rush and strips[i] in DUST):
				sample_treads = true
				break

static func has_road_contact(flight: Flight, jump: int, spring: float) -> bool:
	return jump<0 and spring<0 and not flight.somersault and not flight.tyres_clear()

func layer_for(shell: MeshInstance3D) -> Layer:
	if shell.has_meta(&"mud_coat"):
		return shell.get_meta(&"mud_coat")
	var layer := Layer.new(shell.get_parent())
	shell.set_meta(&"mud_coat",layer)
	return layer

# Preserve the full SRF code. Canada's four small puddles use 26, while
# the fifth shares code 6 with the river but sits on a separate side road.
func _per_metre(code: int, slot: int) -> float:
	# Bratwurst Blitz uses code 2 for cobbles and 6 for liquid manure.
	# Wet planks at the waterfall and sawmill clean both treads.
	if level.course_index==Level.GERMANY:
		match code:
			4: return 0.0016
			5: return 0.003 if slot<0 else -0.035
			6: return 0.05
			7: return 0.012
			8: return 0.016
			9: return 0.002
			_: return 0.0
	# Most of Gold Rush is unpaved. Let a dry film build over several bends.
	if gold_rush and code in DUST:
		return 0.0016
	if code in MUD:
		return 0.012
	if Level.FILES[level.course_index]=="canada" and (code==26 or (code==6 and slot==-161)):
		return 0.12
	if code in WATER:
		return -0.10
	return 0.0

func advance(shell: MeshInstance3D, point: Vector3, grounded: bool, dt: float) -> void:
	var layer := layer_for(shell)
	layer.distance = 0.0
	layer.water = 0.0
	layer.wet_points.clear()
	layer.raining = false
	layer.snowing = false
	var previous := layer.previous
	layer.previous = point if shell.is_visible_in_tree() else Vector3.INF
	if dt<=0 or not layer.previous.is_finite() or not previous.is_finite():
		return
	var motion := point-previous
	layer.travel = Vector2(motion.x,motion.z)
	var distance := layer.travel.length()
	# Don't drag a trail across the map on respawn or network corrections.
	if distance>100.0*dt+0.5:
		return
	layer.distance = distance
	var grid := level.surface_grid
	# Weather belongs to this driver, even when the camera follows a rival.
	if weather.course in [0,4]:
		var inside := weather.continuous
		if not inside and grid:
			inside = Precipitation.active(weather.course,int(grid.contact(point,level.reflected,true).z))
		layer.raining = inside and weather.course==0
		layer.snowing = inside and weather.course==4
	var change := Vector2.ZERO
	# Gold Rush has no water crossings. Rain settles the dust and washes
	# the car even while driving. A fully coated car needs no more probes.
	var sample := sample_treads and not (gold_rush and (layer.raining or layer.amount==Vector2.ONE))
	if sample and grounded and grid and distance>0.0001 and not layer.sides.is_empty():
		var axes := shell.get_parent_node_3d().basis
		for i in layer.sides.size():
			var at := point+axes*layer.treads[i]
			var road := grid.contact(at,level.reflected,true)
			if absf(road.y-at.y)<0.65:
				var rate := _per_metre(int(road.x),int(road.z))
				change[layer.sides[i]] += rate
				if rate<0:
					layer.water += 1.0/layer.sides.size()
					if level.course_index==2:
						layer.wet_points.append(Vector2(at.x,at.z))
		change *= distance*2.0/layer.sides.size()
	if layer.raining and layer.amount!=Vector2.ZERO:
		for side in 2:
			if change[side]<=0.0:
				change[side] -= dt*0.075
	layer.apply(shell,(layer.amount+change).clampf(0.0,1.0))

func mirror(source: MeshInstance3D, copy: MeshInstance3D) -> void:
	if source.has_meta(&"mud_coat"):
		var original: Layer = source.get_meta(&"mud_coat")
		var layer := layer_for(copy)
		layer.distance = original.distance
		layer.water = original.water
		layer.raining = original.raining
		layer.snowing = original.snowing
		layer.apply(copy,original.amount)
