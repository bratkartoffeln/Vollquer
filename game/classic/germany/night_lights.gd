extends "../../tracks/lamp_pairs.gd"
## Independent of the race grid, including in the wide replay camera.
const Flashes = preload("road_flashes.gd")
const EffectView = preload("../../tracks/effect_view.gd")
const Traffic = preload("traffic.gd")
const Rail = preload("railway.gd")
# Road traffic, bus, loader and two independently visible cabs per train on both lines.
const TRAFFIC_LIMIT := Traffic.CARS+Traffic.TRUCKS+Traffic.ONCOMING+Traffic.BUSES+1+4*Rail.FLEET
var cabs: Array[Node3D] = []
var traffic_front := PackedVector4Array()
var traffic_rear := PackedVector4Array()
var traffic_axis := PackedVector4Array()
var tractor: Node3D
var trailer: Node3D
var actor: Flashes.Actor
var loader: Node3D
var loader_lights: Node3D
var loader_beacon: Node3D
var warning_pairs: Array[MeshInstance3D] = []

var fleets: Array[Flashes.Actor.Site] = []
var amber := _material(Vector3(1,.38,.015),1.22)
var green := _material(Vector3(.035,1,.32),1.25)
var signal_lenses := PackedVector3Array()
var arcs := PackedVector4Array()
var arc_glow := _material(Vector3(.5,.76,1),2.7)
var signals := PackedVector4Array()
var frustum: Array[Plane]

func setup(level: Node3D) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	arcs.resize(6)
	traffic_front.resize(TRAFFIC_LIMIT)
	traffic_rear.resize(TRAFFIC_LIMIT)
	traffic_axis.resize(TRAFFIC_LIMIT)
	var terrain := level.get_node("Terrain") as Node3D
	var lenses: PackedVector3Array = terrain.get_node("Environment").get_meta("signal_lenses",PackedVector3Array())
	signal_lenses = terrain.transform*lenses
	actor = level.get_node("Attractions")
	var scene := actor.root
	loader = scene.get_node("Loader/Machine")
	loader_lights = loader.get_node("Lights")
	loader_beacon = loader.get_node("Beacon")
	for train in scene.get_node("Railway").get_children():
		cabs.append(train.get_node("Cab0"))
		cabs.append(train.get_node("Cab%d"%Rail.CARS))
	tractor = scene.get_node("Tanker/Tractor")
	trailer = scene.get_node("Tanker/Trailer")
	for rig in scene.get_children():
		var pair := rig.get_node_or_null("Warning") as MeshInstance3D
		if pair:
			warning_pairs.append(pair)
	for fleet in ["Motorists","Haulage","LineBus","Traffic"]:
		for site in actor.sites:
			if site.rig.name==fleet:
				fleets.append(site)
				break
	_batch(red,2*TRAFFIC_LIMIT+4)
	_batch(white,2*TRAFFIC_LIMIT+4)
	_batch(amber,12)
	_batch(green,signal_lenses.size())
	_batch(arc_glow,arcs.size())

func _signal(p: Vector3, strength: float) -> void:
	# Match the taller warning pools under the trailer and loader beacon.
	if strength<0 or strength>1:
		if not EffectView.intersects(frustum,AABB(p-Vector3(5,14,5),Vector3(10,28,10))):
			return
	elif not EffectView.sphere(frustum,p,3.5):
		return
	_glow(p,red if strength<0 else amber)
	signals.append(Vector4(p.x,p.y,p.z,strength))

func project(paint: ShaderMaterial,view: Transform3D,eye: Vector3,
		fronts: PackedVector4Array,lamps: PackedVector4Array,axes: PackedVector4Array) -> void:
	signals.clear()
	var camera := get_viewport().get_camera_3d()
	if not camera or paint.get_shader_parameter("overview"):
		paint.set_shader_parameter("weld_count",0)
		paint.set_shader_parameter("warning_count",0)
		_traffic(paint,view,null)
		_finish()
		return
	frustum = camera.get_frustum()
	var count := 0
	for i in actor.welders.size():
		var torch := actor.welders[i]
		if not torch.is_visible_in_tree():
			continue
		var p := view*torch.get_global_transform_interpolated().origin
		if eye.distance_squared_to(p)<65*65 and EffectView.sphere(frustum,p+Vector3.UP*.18,9):
			_glow(p,arc_glow)
			arcs[count] = Vector4(p.x,p.y+.18,p.z,Flashes.arc_power(actor.elapsed,i))
			count += 1
	paint.set_shader_parameter("weld_count",count)
	if count:
		paint.set_shader_parameter("weld_arcs",arcs)
	for lens in signal_lenses:
		var point := view*lens
		if eye.distance_squared_to(point)<65*65 and EffectView.sphere(frustum,point,1):
			_glow(point,green)
	var cab := view*tractor.get_global_transform_interpolated()
	if tractor.is_visible_in_tree() and eye.distance_squared_to(cab.origin)<100*100 and lamps.size()<8:
		var tank := view*trailer.get_global_transform_interpolated()
		var back := -cab.basis.z.slide(Vector3.UP).normalized()
		var front := cab*Vector3(0,1.52,3.94)
		var rear := cab*Vector3(0,1.90,-.88)
		if _in_view(frustum,front,rear,back):
			fronts.append(_pair(front,back,.44,white))
			lamps.append(_pair(rear,back,.95,red,cab.origin.y))
			axes.append(Vector4(back.x,back.z,.78,0))
		for s in [-1,1]:
			_signal(tank*Vector3(s*.90,.77,-2.98),-.32)
		if tractor.get_node("Signal").visible:
			_signal(cab*Vector3(-.57,1.52,3.95),.68)
			_signal(cab*Vector3(-1.16,1.90,-.89),.95)
			_signal(tank*Vector3(-1.18,.75,-2.97),.72)
	_traffic(paint,view,camera)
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
	paint.set_shader_parameter("warning_count",signals.size())
	if not signals.is_empty():
		signals.resize(12)
		paint.set_shader_parameter("warnings",signals)
	_finish()

# A conservative hull around the rear glow, lenses and far end of the
# 19 m cone (26 m with high beams). An offscreen lorry can still illuminate the camera foreground.
static func _in_view(planes: Array[Plane], front: Vector3, rear: Vector3, back: Vector3, flash := false) -> bool:
	var tip := front-back*(26.0 if flash else 19.0)
	for plane in planes:
		if plane.distance_to(rear)>5 and plane.distance_to(tip)>(14 if flash else 11):
			return false
	return true

# Cab meshes share the same +X travel axis. Only the rear mesh itself
# is turned around. On curves each cab needs its own lighting direction.
func _trains(camera: Camera3D, planes: Array[Plane], view: Transform3D, count: int) -> int:
	for i in cabs.size():
		var cab := cabs[i]
		if not cab.is_visible_in_tree():
			continue
		var pose := view*cab.get_global_transform_interpolated()
		var leading := i%2==0
		var back := -pose.basis.x.slide(Vector3.UP).normalized()
		var point := pose*Vector3(6.08 if leading else -6.08,1.47,0)
		if camera.global_position.distance_squared_to(point)>160*160:
			continue
		if not (_in_view(planes,point,point,back,true) if leading else EffectView.sphere(planes,point,5)):
			continue
		# A zero width disables the unused half of this traffic slot.
		var off := Vector4(point.x,point.y,point.z,0)
		traffic_front[count] = off
		traffic_rear[count] = off
		if leading:
			var beam := _pair(point,back,1.04,white)
			beam.w *= -1 # Long-range cone
			traffic_front[count] = beam
		else:
			# Keep the halo at the lens, but project onto the rail under
			# the nose rather than the centre of the inclined carriage.
			var rail := pose*Vector3(-6.08,0,0)
			traffic_rear[count] = _pair(point,back,1.04,red,rail.y)
		traffic_axis[count] = Vector4(back.x,back.z,0,0)
		count += 1
	return count

func _traffic(paint: ShaderMaterial, view: Transform3D, camera: Camera3D) -> void:
	var count := 0
	if camera:
		var planes := frustum
		var frame := view*actor.root.global_transform
		for site in fleets:
			var fleet := site.rig
			if not fleet.is_visible_in_tree():
				continue
			# Test a complete route before asking for interpolated poses.
			# The 46 m light hull plus lane changes and lateral contact
			# offsets must fit even during an overtake in a mirrored race.
			if not EffectView.intersects(planes,(frame*site.corridor).grow(64)):
				continue
			var heavy := fleet.name in [&"Haulage",&"LineBus"]
			var opposing := fleet.name==&"Traffic"
			for i in fleet.get_child_count():
				var car := fleet.get_child(i) as Node3D
				if not car.visible:
					continue
				var pose := view*car.get_global_transform_interpolated()
				# Reject distant rows before constructing lamps. Include the
				# lorry nose, full high beam and cone width (6 + 26 + 14 m).
				if not EffectView.sphere(planes,pose.origin,46):
					continue
				var back := -pose.basis.z.slide(Vector3.UP).normalized()
				var truck := heavy or (opposing and i%3==0)
				var head := Traffic.bulb(truck,true)
				var tail := Traffic.bulb(truck,false)
				var front := pose*Vector3(0,head.y,head.z)
				var rear := pose*Vector3(0,tail.y,tail.z)
				var state: int = car.get_meta(&"warning_lights",0)
				var flash := (state & Traffic.FLASH)!=0
				if not _in_view(planes,front,rear,back,flash):
					continue
				# Signed half-width packs the warning into the current light
				# pair, without an extra pass over vehicles for warning lights.
				var headlights := _pair(front,back,head.x,white)
				var taillights := _pair(rear,back,tail.x,red)
				if flash:
					headlights.w *= -1
				if state & Traffic.BRAKE:
					taillights.w *= -1
				traffic_front[count] = headlights
				traffic_rear[count] = taillights
				# Pack the signed lens offset and double flash into the spare
				# components of the existing light pair, including mirrored views.
				var axis := Vector4(back.x,back.z,0,0)
				var blink := state & Traffic.HAZARDS
				if blink:
					var side := Traffic.indicator(truck,false).x
					if blink==Traffic.RIGHT:
						side = -side
					axis.z = side*signf(pose.basis.x.dot(Vector3.UP.cross(back)))
					axis.w = float(blink==Traffic.HAZARDS)
				traffic_axis[count] = axis
				count += 1
		count = _trains(camera,planes,view,count)
		if loader_lights.is_visible_in_tree() and eye_near_loader(camera,view):
			var pose := view*loader.get_global_transform_interpolated()
			var back := pose.basis.x.slide(Vector3.UP).normalized()
			var front := pose*Vector3(-1.30,3.52,0)
			var rear := pose*Vector3(2.62,1.62,0)
			var pulse := Flashes.beacon_frame(actor.elapsed)
			if pulse>=0 and loader_beacon.is_visible_in_tree():
				_signal(pose*loader_beacon.position,1.55 if pulse==1 else 1.05)
			# Retain the high work lamps on the cab but aim their cones down
			# at the clearing, including while the loader turns away from us.
			if _in_view(planes,front,rear,back) or EffectView.sphere(planes,rear,6):
				traffic_front[count] = _pair(front,back,.82,white,pose.origin.y)
				traffic_rear[count] = _pair(rear,back,.91,red,pose.origin.y)
				var blink: bool = loader.get_node("Hazards").visible
				var reverse: bool = loader.get_node("Reverse").visible
				if reverse:
					_pair(pose*Vector3(2.71,1.77,0),back,.68,white)
				# w carries the paired indicator flag and the reverse-light bit.
				traffic_axis[count] = Vector4(back.x,back.z,.93 if blink else 0,float(blink)+2*float(reverse))
				count += 1
	# Keep lights within 120 m first. Even a 26 m high beam with its
	# full width cannot cross the 40 m guard band into the near pixels.
	var nearby := 0
	if camera:
		var eye := camera.global_position
		for i in count:
			var a := traffic_front[i]
			var b := traffic_rear[i]
			if eye.distance_squared_to(Vector3(a.x,a.y,a.z))>120*120 and eye.distance_squared_to(Vector3(b.x,b.y,b.z))>120*120:
				continue
			if i!=nearby:
				traffic_front[i] = traffic_front[nearby]
				traffic_rear[i] = traffic_rear[nearby]
				traffic_front[nearby] = a
				traffic_rear[nearby] = b
				var axis := traffic_axis[nearby]
				traffic_axis[nearby] = traffic_axis[i]
				traffic_axis[i] = axis
			nearby += 1
	paint.set_shader_parameter("traffic_near",nearby)
	paint.set_shader_parameter("traffic_count",count)
	if count:
		paint.set_shader_parameter("traffic_front",traffic_front)
		paint.set_shader_parameter("traffic_rear",traffic_rear)
		paint.set_shader_parameter("traffic_axis",traffic_axis)

func eye_near_loader(camera: Camera3D,view: Transform3D) -> bool:
	return camera.global_position.distance_squared_to(view*loader.global_position)<80*80
