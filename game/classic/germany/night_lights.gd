extends "../../tracks/lamp_pairs.gd"
## Project only nearby vehicles. The eight shared light pairs always
## reserve the first slots for the racing grid.
var tractor: Node3D
var trailer: Node3D
var warning_pairs: Array[MeshInstance3D] = []
var fleets: Array[Node3D] = []
var amber := _material(Vector3(1,.38,.015),1.22)
var signals := PackedVector4Array()

func setup(level: Node3D) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var scene := level.get_node("Attractions/Diorama")
	tractor = scene.get_node("Tanker/Tractor")
	trailer = scene.get_node("Tanker/Trailer")
	for rig in scene.get_children():
		var pair := rig.get_node_or_null("Warning") as MeshInstance3D
		if pair:
			warning_pairs.append(pair)
	for fleet in ["Motorists","Haulage","Traffic"]:
		fleets.append(scene.get_node(fleet))

func _signal(p: Vector3, strength: float) -> void:
	_glow(p,red if strength<0 else amber)
	signals.append(Vector4(p.x,p.y,p.z,strength))

func project(paint: ShaderMaterial,view: Transform3D,eye: Vector3,
		fronts: PackedVector4Array,lamps: PackedVector4Array,axes: PackedVector4Array) -> void:
	used = 0
	signals.clear()
	var cab := view*tractor.get_global_transform_interpolated()
	if tractor.is_visible_in_tree() and eye.distance_squared_to(cab.origin)<100*100 and lamps.size()<8:
		var tank := view*trailer.get_global_transform_interpolated()
		var back := -cab.basis.z.slide(Vector3.UP).normalized()
		fronts.append(_pair(cab*Vector3(0,1.52,3.94),back,.44,white))
		lamps.append(_pair(cab*Vector3(0,1.90,-.88),back,.95,red,cab.origin.y))
		axes.append(Vector4(back.x,back.z,.78,0))
		for s in [-1,1]:
			_signal(tank*Vector3(s*.90,.77,-2.98),-.32)
		if tractor.get_node("Signal").visible:
			_signal(cab*Vector3(-.57,1.52,3.95),.68)
			_signal(cab*Vector3(-1.16,1.90,-.89),.95)
			_signal(tank*Vector3(-1.18,.75,-2.97),.72)
	# Both bulbs share one symmetric mesh. Reuse its bounds and the
	# animation visibility so the road flashes on exactly the same tick.
	for pair in warning_pairs:
		if signals.size()>10 or not pair.is_visible_in_tree():
			continue
		var mount := view*pair.get_global_transform_interpolated()
		var bounds := pair.get_aabb()
		var center := bounds.get_center()
		if eye.distance_squared_to(mount*center)<65*65:
			var offset := Vector3.RIGHT*(bounds.size.x*.5-.28)
			_signal(mount*(center-offset),.72)
			_signal(mount*(center+offset),.72)
	# Opposing traffic also casts light when optional obstacles are off.
	for fleet in fleets:
		if not fleet.is_visible_in_tree() or absf(eye.z)>240:
			continue
		for i in fleet.get_child_count():
			if lamps.size()>=8:
				break
			var car := fleet.get_child(i) as Node3D
			if eye.distance_squared_to(car.global_position)>80*80:
				continue
			var pose := view*car.get_global_transform_interpolated()
			var back := -pose.basis.z.slide(Vector3.UP).normalized()
			var truck := fleet.name==&"Haulage" or (fleet.name==&"Traffic" and i%3==0)
			var front := Vector3(0,.66,5.97) if truck else Vector3(0,.68,2.34)
			var rear := Vector3(0,.89,-5.9) if truck else Vector3(0,.68,-2.34)
			fronts.append(_pair(pose*front,back,.95 if truck else .59,white))
			lamps.append(_pair(pose*rear,back,.94 if truck else .63,red))
			axes.append(Vector4(back.x,back.z,.72,0))
	paint.set_shader_parameter("warning_count",signals.size())
	if not signals.is_empty():
		signals.resize(12)
		paint.set_shader_parameter("warnings",signals)
	for i in range(used,get_child_count()):
		get_child(i).hide()
