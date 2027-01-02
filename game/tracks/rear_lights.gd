extends RefCounted
const GermanLights = preload("../classic/germany/night_lights.gd")
const TownLights = preload("town_lights.gd")
const Level = preload("level.gd")
const Flight = preload("flight.gd")
const CanadaLights = preload("canada_lights.gd")
const Trails = preload("trails.gd")
const EffectView = preload("effect_view.gd")
## Lens centres and half sizes in shell space, measured at
## 80 pixels per Godot unit. The last two values centre the pair and
## exclude the front and sides of the car from the projection.
const LENSES := [
	[Vector4(55,-21,7,7),Vector4(54,-6,7,6),-3,1.30], # Coop
	[Vector4(55,-9,11,4),Vector4(38,-10,5,4),0,1.74], # Banana
	[Vector4(53,-12,7,14),Vector4(53,-34,6,6),-4,1.80], # Evac
	[Vector4(54,1,13,4),Vector4(27,1,8,4),-3,1.58], # Enforcer
	[Vector4(47,1,10,5),Vector4(31,1,5,5),0,1.58], # Redneck
	[Vector4(66,-2,8,8),Vector4(46,-2,8,8),1,3.70], # School Bus
	[Vector4(64,2,9,7),Vector4(64,16,8,5),-2,2.04], # Monster
	[Vector4(61,-9,6,6),Vector4(61,-16,5,2),0,1.34], # Bug
	[Vector4(49,-37,17,5),Vector4(24,-37,6,5),1,3.80], # Smoke
	[Vector4(51,7,13,4),Vector4(25,7,8,4),-2,1.58], # Vegas
	[Vector4(53,9,8,6),Vector4(39,9,5,6),0,1.47], # Ignition
]
# Front lens spacing, height and horizontal centre, same scale as LENSES.
const FRONT := [
	Vector3(46,-2,-3),Vector3(56,4,0),Vector3(27,5,-3),Vector3(45,-15,-3),
	Vector3(52,-2,0),Vector3(37,-3,2),Vector3(63,20,-2),Vector3(59,-8,0),
	Vector3(64,-12,2),Vector3(50,-9,-2),Vector3(48,2,1)
]
const HEADLIGHT := 3
const OFF := -1
const BRAKE := 1
const REVERSE := 2
var effects := preload("night_effects.gd").new()
var materials := {}
var glows := {}
var sources: Array[Node3D] = []
var night := false:
	set(value):
		if night!=value:
			glows.clear()
		night = value
var quad := QuadMesh.new()
var pedal := false
var remote := PackedInt32Array()
var brakes_only := false

# In automatic mode one pedal serves as brake and reverse throttle.
func input(frame, reverse: bool, manual: bool, automatic_brake: bool) -> void:
	pedal = frame.handbrake or (frame.brake>0.5 and (manual or automatic_brake or (not reverse and frame.gas<=0.5)))

func grid_state() -> int:
	return 0 if night else OFF

func player(reverse: bool) -> int:
	return int(pedal)*BRAKE | int(reverse)*REVERSE

func rival(field, i: int) -> int:
	var effect = field.effects[i]
	if effect.returning or effect.snow:
		return OFF
	if not remote.is_empty():
		return remote[i]
	if effect.driver:
		# Normal zone braking uses 1..50. The wheels only lock above
		# 50, and once in reverse the same pedal drives the car back.
		var driver = effect.driver
		var pressed: bool = driver.locked or (driver.brake>0 and not driver.reverse_gear)
		return int(pressed)*BRAKE | int(driver.reverse_gear)*REVERSE
	return int(effect.braking)*BRAKE

# Drive and the second viewport use the same commands and lens models.
# Outside Eigen, show only the brake lights while the pedal is pressed.
func show_rival(body: Node3D, field, i: int, grid: bool) -> void:
	var state := grid_state() if grid else rival(field,i)
	if brakes_only:
		state = BRAKE if state>0 and state&BRAKE else OFF
	show_on(body.get_child(0),field.models[i],state,night and rival_airborne(field,i))

# The front probes cross the edge before the last driven tick. Include
# short suspension hops and the rebound after a car has been flattened.
static func uses_air_beams(flight: Flight, jump: int, spring: float) -> bool:
	return jump>=0 or flight.somersault or spring>=0 or (flight.ramp>=0 and flight.shortened) or flight.ride_lift()>0.12

func rival_airborne(field, i: int) -> bool:
	var effect = field.effects[i]
	return uses_air_beams(effect.flight,effect.flight.jump,effect.spring_time)

func show_on(shell: MeshInstance3D, model: int, state: int, airborne := false) -> void:
	if not shell or model<0 or model>=LENSES.size():
		return
	var pair := shell.get_node_or_null("RearLights") as Node3D
	if state==OFF:
		if pair and pair.visible:
			pair.hide()
			shell.material_overlay = null
		return
	if not pair:
		pair = _attach(shell,model)
	elif pair.visible and pair.get_meta("state")==state and pair.get_meta("night")==night and pair.get_meta("airborne")==airborne:
		return
	pair.show()
	pair.set_meta("state",state)
	pair.set_meta("airborne",airborne)
	pair.set_meta("night",night)
	if night and pair.get_child_count()==4:
		_headlights(shell,pair,model)
	for i in range(4,mini(6,pair.get_child_count())):
		pair.get_child(i).visible = night
	if not night and pair.get_child_count()>6:
		pair.get_child(6).hide()
	for i in 4:
		var lamp := pair.get_child(i) as MeshInstance3D
		lamp.visible = i<2 or bool(state&REVERSE)
		lamp.material_override = _glow(REVERSE if i>=2 else state&BRAKE)
	var centered := shell.mesh.has_meta(&"symmetric")
	var key := model*8+state+4*int(night)+128*int(centered)
	if not materials.has(key):
		var lens: Array = LENSES[model]
		var paint := ShaderMaterial.new()
		paint.shader = preload("rear_lights.gdshader")
		paint.set_shader_parameter("brake_lens",lens[0])
		paint.set_shader_parameter("reverse_lens",lens[1])
		paint.set_shader_parameter("centre",0.0 if centered else float(lens[2]))
		paint.set_shader_parameter("rear",lens[3])
		paint.set_shader_parameter("tail",0.7 if night else 0.46)
		paint.set_shader_parameter("braking",bool(state&BRAKE))
		paint.set_shader_parameter("reversing",bool(state&REVERSE))
		materials[key] = paint
	if shell.material_overlay!=materials[key]:
		shell.material_overlay = materials[key]

func _glow(mode: int) -> ShaderMaterial:
	if not glows.has(mode):
		var paint := ShaderMaterial.new()
		paint.shader = preload("rear_glow.gdshader")
		paint.set_shader_parameter("night",night)
		var colour := Vector3(0.75,0.88,1) if mode==REVERSE else Vector3(1,0.045,0.012)
		paint.set_shader_parameter("colour",Vector3(1,0.94,0.76) if mode==HEADLIGHT else colour)
		paint.set_shader_parameter("diameter",[1.16 if night else 0.87,1.42,1.02,1.31][mode])
		paint.set_shader_parameter("intensity",[0.62 if night else 0.41,0.95,0.86,0.88][mode]*(1.25 if night else 1.0))
		glows[mode] = paint
	return glows[mode]

func _attach(shell: MeshInstance3D, model: int) -> Node3D:
	var pair := Node3D.new()
	pair.name = "RearLights"
	shell.add_child(pair)
	if not brakes_only:
		sources.append(pair)
	var centre: float = 0 if shell.mesh.has_meta(&"symmetric") else LENSES[model][2]
	var body := shell.mesh.generate_triangle_mesh()
	for kind in 2:
		var rect: Vector4 = LENSES[model][kind]
		for sign_x in [-1,1]:
			var lamp := MeshInstance3D.new()
			lamp.mesh = quad
			lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var from := Vector3((centre+sign_x*rect.x)/80.0,rect.y/80.0,shell.mesh.get_aabb().end.z+1)
			var depth: float = LENSES[model][3]
			var hit := body.intersect_ray(from,Vector3.FORWARD) if body else {}
			if not hit.is_empty():
				depth = maxf(depth,hit.position.z)
			lamp.position = Vector3(from.x,from.y,depth+0.045)
			pair.add_child(lamp)
	return pair

func _headlights(shell: MeshInstance3D, pair: Node3D, model: int) -> void:
	var lens: Vector3 = FRONT[model]
	if shell.mesh.has_meta(&"symmetric"):
		lens.z = 0
	var body := shell.mesh.generate_triangle_mesh()
	for side in [-1,1]:
		var origin := Vector3((lens.z+side*lens.x)/80.0,lens.y/80.0,shell.mesh.get_aabb().position.z-1)
		var hit := body.intersect_ray(origin,Vector3.BACK) if body else {}
		var depth: float = hit.position.z if not hit.is_empty() else origin.z+1
		var lamp := MeshInstance3D.new()
		lamp.mesh = quad
		lamp.material_override = _glow(HEADLIGHT)
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.rotation.y = PI
		lamp.position = Vector3(origin.x,origin.y,depth-0.055)
		pair.add_child(lamp)

# A faint volume keeps the beams visible when neither hits the road.
func _shafts(pair: Node3D) -> void:
	var left := (pair.get_child(4) as Node3D).position
	var right := (pair.get_child(5) as Node3D).position
	var box := BoxMesh.new()
	box.size = Vector3(16,12,19)
	var beam := ShaderMaterial.new()
	beam.shader = preload("lighthouse.gdshader")
	beam.set_shader_parameter("lens_spacing",absf(right.x-left.x)*0.5)
	box.material = beam
	var volume := MeshInstance3D.new()
	volume.mesh = box
	volume.position = (left+right)*0.5+Vector3.FORWARD*9.5
	volume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pair.add_child(volume)

# Bound the whole light, including the 19 m cone and its scattering in
# fog. The rear, reverse and beacon glows reach up to 5.5 m past a car.
func _reaches(planes: Array[Plane], pose: Transform3D, slopes: bool) -> bool:
	if not night:
		return EffectView.sphere(planes,pose.origin,10)
	var tip := pose.origin-pose.basis.z.normalized()*22
	# Be conservative before querying the deck on the Canadian hills.
	var reach := 22.0 if slopes else 16.0
	for plane in planes:
		if plane.distance_to(pose.origin)>10 and plane.distance_to(tip)>reach:
			return false
	return true

# The road is unshaded. Supply each viewport with its own visible
# light sources in the same height space as the rendered scenery.
func project(paint: ShaderMaterial, level: Level = null, view := Transform3D.IDENTITY,
		canada: CanadaLights = null, trails: Trails = null, tick := 0, town: TownLights = null,
		german: GermanLights = null, planes: Array[Plane] = []) -> void:
	var fronts := PackedVector4Array()
	var backs := PackedVector4Array()
	var rights := PackedVector4Array()
	var reverse := PackedVector4Array()
	backs.resize(8)
	rights.resize(8)
	reverse.resize(8)
	var lenses := PackedVector2Array()
	var beacons := PackedVector4Array()
	var lamps := PackedVector4Array()
	var axes := PackedVector4Array()
	for i in range(sources.size()-1,-1,-1):
		var pair := sources[i]
		if not is_instance_valid(pair):
			sources.remove_at(i)
			continue
		if not pair.is_visible_in_tree() or pair.get_meta("night")!=night or lamps.size()>=6:
			continue
		var shell := pair.get_parent_node_3d()
		var pose := shell.get_global_transform_interpolated()
		if not planes.is_empty() and not _reaches(planes,pose,canada!=null):
			if pair.get_child_count()>6:
				pair.get_child(6).hide()
			continue
		# The original roof sprite already supplies the side and blink
		# phase. Use its mount even when drawn by the indexed compositor.
		var beacon := shell.get_node_or_null("Beacons") as MeshInstance3D
		if beacon and beacon.visible:
			var point := pose*beacon.position
			var frame := int(beacon.get_instance_shader_parameter("beacon_frame"))
			var pulse: float = [0.55,0.9,1.0,0.7][frame%4]
			beacons.append(Vector4(point.x,point.y,point.z,-pulse if frame<4 else pulse))
		var a: Vector3 = pair.get_child(0).position
		var b: Vector3 = pair.get_child(1).position
		var mount := pose
		var airborne: bool = night and pair.get_meta("airborne")
		if night and not airborne and level:
			var ground := _ground_y(pose,level,view)
			# LAN rivals can have a pose without a flight flag. Leave room
			# for the starting grid's initial 25 or 35 map units of lift.
			var rest: Vector3 = shell.get_meta("base_mount",Vector3.UP)
			airborne = pose.origin.y-ground>rest.y+40*Level.SurfaceGrid.Y*view.basis.y.y
			if not airborne:
				pose = _road_pose(pose,ground)
		if airborne:
			var frame := pose.basis.orthonormalized()
			backs[lamps.size()] = Vector4(frame.z.x,frame.z.y,frame.z.z,1)
			rights[lamps.size()] = Vector4(frame.x.x,frame.x.y,frame.x.z,0)
			var left: Vector3 = pair.get_child(2).position
			var right: Vector3 = pair.get_child(3).position
			var centre := pose*((left+right)*0.5)
			reverse[lamps.size()] = Vector4(centre.x,centre.y,centre.z,absf(left.x-right.x)*0.5*pose.basis.x.length())
			if pair.get_child_count()==6:
				_shafts(pair)
		if pair.get_child_count()>6:
			pair.get_child(6).visible = airborne
		var p := pose*((a+b)*0.5)
		if night:
			var left: Vector3 = pair.get_child(4).position
			var right: Vector3 = pair.get_child(5).position
			var front := pose*((left+right)*0.5)
			if canada:
				lenses.append(Vector2((mount*left).y,(mount*right).y))
			fronts.append(Vector4(front.x,front.y,front.z,absf(left.x-right.x)*0.5*pose.basis.x.length()))
		var axis := pose.basis.z.normalized()
		var state: int = pair.get_meta("state")
		lamps.append(Vector4(p.x,p.y,p.z,absf(a.x-b.x)*0.5*(pose.basis.x.length() if night else 1.0)))
		var tail := 0.59 if night else 0.24
		axes.append(Vector4(axis.x,axis.z,1.05 if state&BRAKE else tail,1.25 if state&REVERSE else 0.0))
	paint.set_shader_parameter("stunt_back",backs)
	paint.set_shader_parameter("stunt_right",rights)
	paint.set_shader_parameter("reverse_lamps",reverse)
	if night and trails and level:
		var camera := level.get_viewport().get_camera_3d()
		effects.project(paint,trails,view,camera.global_position if camera else Vector3.ZERO,planes)
	else:
		paint.set_shader_parameter("flash_count",0)
		paint.set_shader_parameter("spark_count",0)
	if canada and night:
		canada.project(level,view,trails,tick,fronts,lamps,axes,planes)
		var profiles := PackedVector4Array()
		for i in fronts.size():
			if backs[i].w>0:
				profiles.resize(profiles.size()+2)
				continue
			var heights := lenses[i] if i<lenses.size() else Vector2.ONE*fronts[i].y
			profiles.append_array(effects.profile(level,view,fronts[i],axes[i],heights))
		profiles.resize(16)
		paint.set_shader_parameter("beam_profiles",profiles)
		paint.set_shader_parameter("follow_road",true)
	if german and night:
		var camera := level.get_viewport().get_camera_3d()
		if camera:
			german.project(paint,view,camera.global_position,fronts,lamps,axes)
	if town and night:
		town.project(level,view,fronts,lamps,axes,planes)
	paint.set_shader_parameter("night",night)
	if not fronts.is_empty():
		fronts.resize(8)
		paint.set_shader_parameter("headlights",fronts)
	paint.set_shader_parameter("beacon_count",beacons.size())
	if beacons.size():
		beacons.resize(6)
		paint.set_shader_parameter("beacon_lights",beacons)
	paint.set_shader_parameter("rear_count",lamps.size())
	if lamps.size():
		lamps.resize(8)
		axes.resize(8)
		paint.set_shader_parameter("rear_lamps",lamps)
		paint.set_shader_parameter("rear_axes",axes)
		paint.set_shader_parameter("rear_intensity",1.0 if night else 0.24)

func _ground_y(pose: Transform3D, level: Level, view: Transform3D) -> float:
	if level.surface_grid:
		var point := view.affine_inverse()*pose.origin
		var hit := level.surface_grid.contact(point,level.reflected,true)
		if hit.x>=0 and hit.x<40 and hit.y<=point.y+1:
			return view.basis.y.y*hit.y+view.origin.y
		return -INF
	return INF

# Preserve the road profile for tall vehicles and steep supported slopes.
func _road_pose(pose: Transform3D, ground: float) -> Transform3D:
	if pose.basis.y.normalized().y<0.85 or pose.origin.y-ground>1.45:
		var right := pose.basis.x.slide(Vector3.UP).normalized()
		if right!=Vector3.ZERO:
			pose.basis = Basis(right,Vector3.UP,right.cross(Vector3.UP)).scaled_local(pose.basis.get_scale())
		if is_finite(ground):
			pose.origin.y = ground+0.7
	return pose
