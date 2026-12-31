extends RefCounted
## Eigen only. Dirt accumulates per side, prints follow each tyre independently.
const Level = preload("level.gd")
const Car = preload("../drive/kiesel.gd")
const Flight = preload("flight.gd")
const Precipitation = preload("precipitation.gd")
const Trails = preload("trails.gd")
const Residue = Trails.Residue
const Tunnel = preload("../classic/germany/tunnel.gd")
const Course = preload("../classic/germany/course.gd")
const Shower = preload("../classic/germany/shower.gd")
const MUD := [2,12,22]
const WATER := [6,16,26]
const DUST := [1,11,21]

class Tread:
	var shape: Vector2
	var kind := Residue.CLEAN
	var distance := 0.0
	var previous: Vector3
	var edge: Vector3

	func _init(profile: Vector2) -> void:
		shape = profile

	func roll(surface: int, point: Vector3, across: Vector3, trails: Trails) -> void:
		if surface==Residue.CLEAN and kind==Residue.CLEAN:
			return
		var center := point+across*shape.x+Vector3.UP*0.045
		var side := across*shape.y
		if surface!=Residue.CLEAN:
			kind = surface
			distance = 0.0
		else:
			var step := previous.distance_to(center)
			if step<0.28:
				return
			if step>3.5:
				kind = Residue.CLEAN
				return
			trails.imprint(kind,distance,step,previous,center,edge,side)
			distance += step
			if distance>=Trails.Imprint.LENGTH[kind]:
				kind = Residue.CLEAN
		previous = center
		edge = side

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
	var tyres: Array[Tread] = []

	func _init(body: Node3D, prints: bool) -> void:
		treads = body.get_meta(&"tread_points",PackedVector3Array())
		for i in 4:
			var rim := body.rims[i] if body is Car else body.get_child(i+1) as Node3D
			# The rear wheels of Smoke are pairs attached to a shared hub.
			if rim is MeshInstance3D:
				wheels.append(rim)
			else:
				wheels.append_array(rim.get_children())
			if prints:
				var hub: Node3D = body.wheels[i] if body is Car else rim
				while tyres.size()<wheels.size():
					tyres.append(Tread.new(hub.get_meta(&"tread")))
		if treads.size()==wheels.size():
			for point in treads:
				sides.append(int(point.x>0))

	func clean_tyres() -> void:
		for tyre in tyres:
			tyre.kind = Residue.CLEAN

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
var trails: Trails
var tunnel: Curve3D

func _init(course: Level, precipitation: Precipitation, effects: Trails = null) -> void:
	level = course
	weather = precipitation
	if course.course_index in Trails.RESIDUE_COURSES:
		trails = effects
	if course.has_meta("castle_tunnel"):
		tunnel = course.get_meta("castle_tunnel")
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
	var layer := Layer.new(shell.get_parent(),trails!=null)
	shell.set_meta(&"mud_coat",layer)
	return layer

# Preserve the full SRF code. Canada's four small puddles use 26, while
# the fifth shares code 6 with the river but sits on a separate side road.
func _per_metre(code: int, slot: int) -> float:
	# Autobahnland uses code 2 for cobbles and 6 for liquid manure.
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

func _residue(code: int, slot: int, at: Vector3, rate: float) -> int:
	match level.course_index:
		0,3:
			if rate>0:
				return Residue.CLAY if code in MUD else Residue.MUD
		4:
			# The cleared village road (tile 22) still has snow grip.
			if not (slot>=156 and slot<=173) and code in [4,14,24,9,19]:
				return Residue.SNOW
		5:
			if code in [4,14]:
				return Residue.SNOW
		Level.GERMANY:
			if code in [6,8]:
				return Residue.CLAY
			if Shower.snowfall(at.y)>0.5:
				var metre := Tunnel.distance_along(tunnel,at,-1 if level.reflected else 1)
				if metre<0 or metre>Tunnel.LENGTH:
					return Residue.SNOW
			if code in [0,1,10,20] and Course.tyre_mud(level,at,slot):
				return Residue.MUD
	return Residue.CLEAN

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
		layer.clean_tyres()
		return
	var motion := point-previous
	layer.travel = Vector2(motion.x,motion.z)
	var distance := layer.travel.length()
	# Don't drag a trail across the map on respawn or network corrections.
	if distance>100.0*dt+0.5:
		layer.clean_tyres()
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
	var prints := trails!=null and trails.show_marks
	if trails and (not grounded or not prints):
		layer.clean_tyres()
	if (sample or prints) and grounded and grid and distance>0.0001 and not layer.sides.is_empty():
		var axes := shell.get_parent_node_3d().basis
		for i in layer.sides.size():
			var at := point+axes*layer.treads[i]
			var road := grid.contact(at,level.reflected,true)
			if road.x<0 or road.x>=30 or absf(road.y-at.y)>=0.65:
				if prints:
					layer.tyres[i].kind = Residue.CLEAN
				continue
			var rate := _per_metre(int(road.x),int(road.z)) if sample else 0.0
			change[layer.sides[i]] += rate
			if rate<0:
				layer.water += 1.0/layer.sides.size()
				if level.course_index==2:
					layer.wet_points.append(Vector2(at.x,at.z))
				if prints:
					layer.tyres[i].kind = Residue.CLEAN
			elif prints:
				at.y = road.y
				layer.tyres[i].roll(_residue(int(road.x),int(road.z),at,rate),at,axes.x,trails)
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
