extends RefCounted
## Per-shell snow in Eigen. Sample the unprojected road, never the spectator camera.
const Tunnel = preload("../classic/germany/tunnel.gd")
var tunnel: Curve3D
const Shower = preload("../classic/germany/shower.gd")
const Level = preload("level.gd")
const Precipitation = preload("precipitation.gd")
const PackedSnow = preload("packed_snow.gd")
const Plume = preload("snow_plume.gd")

class Layer:
	var cap: MeshInstance3D
	var pending := false
	var amount := 0.0
	var previous := Vector3.INF
	var boosting := false

var jobs: Dictionary[Mesh,PackedSnow] = {}
var level: Level
var weather: Precipitation
var plume := Plume.new()

func _init(course: Level, flakes: Precipitation, night: bool) -> void:
	level = course
	if level.has_meta("castle_tunnel"):
		tunnel = level.get_meta("castle_tunnel")
	weather = flakes
	level.add_child(plume)
	plume.setup(level.course_index,night,level.paint)

func _notification(what: int) -> void:
	if what==NOTIFICATION_PREDELETE:
		for job in jobs.values():
			job.join()

func layer_for(shell: MeshInstance3D) -> Layer:
	if shell.has_meta(&"snow_coat"):
		return shell.get_meta(&"snow_coat")
	var layer := Layer.new()
	shell.set_meta(&"snow_coat",layer)
	var initial := 0.0
	match Level.FILES[level.course_index]:
		"austria": initial = 0.36
		"iceland": initial = 0.235
	if initial>.20:
		_cap(shell,layer,false)
	_apply(shell,layer,initial)
	return layer

# Only Austria and Iceland need a visible cap on the grid. Elsewhere
# start sampling at the first flakes, well before the .20 threshold.
# The immutable shape lives exactly as long as the fleet's body mesh.
func _cap(shell: MeshInstance3D, layer: Layer, background: bool) -> void:
	var mesh := shell.mesh
	if not mesh:
		return
	if not mesh.has_meta(&"packed_snow_mesh") and not jobs.has(mesh):
		var job := PackedSnow.new()
		job.prepare(mesh,background)
		jobs[mesh] = job
	if jobs.has(mesh):
		var job := jobs[mesh]
		if job.task>=0 and not WorkerThreadPool.is_task_completed(job.task):
			layer.pending = true
			return
		job.join()
		jobs.erase(mesh)
		if not mesh.has_meta(&"packed_snow_mesh") and not job.arrays.is_empty():
			var shape := ArrayMesh.new()
			shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,job.arrays)
			mesh.set_meta(&"packed_snow_mesh",shape)
	layer.pending = false
	if not mesh.has_meta(&"packed_snow_mesh"):
		return
	layer.cap = MeshInstance3D.new()
	layer.cap.name = "PackedSnow"
	layer.cap.mesh = mesh.get_meta(&"packed_snow_mesh")
	layer.cap.material_override = shell.material_override
	layer.cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layer.cap.set_instance_shader_parameter(&"vehicle",true)
	shell.add_child(layer.cap)

func _deposit(point: Vector3, distance: float, dt: float) -> float:
	if not level.surface_grid:
		return 0.0
	var road := level.surface_grid.contact(point,level.reflected,true)
	var metre := Tunnel.distance_along(tunnel,point,-1 if level.reflected else 1)
	if metre>=0 and metre<=Tunnel.LENGTH:
		return 0.0
	if level.course_index==Level.GERMANY and weather.course!=4:
		var flakes := Shower.snowfall(point.y)*Tunnel.exposure(metre)
		var powder := distance*.0058 if absf(road.y-point.y)<.85 else 0.0
		var rain := Shower.intensity(point.y/Shower.Y)
		return flakes*(powder+.021*dt+.0023*distance)-(1.0-flakes)*dt*(.08+.22*rain)
	# Iceland's branch uses 4/14. Austria also has the snow ramp (9/19).
	var alpine: bool = Level.FILES[level.course_index]=="austria"
	var snowy: bool = (alpine and int(road.x) in [4,14,24,9,19]) or (
			Level.FILES[level.course_index]=="iceland" and int(road.x) in [4,14])
	var gain := 0.0
	if snowy and absf(road.y-point.y)<0.85:
		# The Iceland snowfield is short. The Alpine circuit is snowy throughout.
		gain = distance*(0.0058 if alpine else 0.016)
	# Light December snow outside the heavy showers. Only collect road
	# powder on contact, never while jumping or falling off the course.
	if weather.december and not weather.continuous and not Precipitation.active(4,int(road.z)):
		return gain+0.011*dt if gain>0 else gain
	if weather.course!=4 or not (weather.continuous or Precipitation.active(4,int(road.z))):
		return gain
	var density := 0.0
	if weather.showers:
		# Same centres and falloff as snow_shower.gdshader, including mirrored tracks.
		for slot in Precipitation.SHOWER_SLOTS:
			var delta := level.route[slot]-point
			density = maxf(density,1.0-smoothstep(25.0,65.0,Vector2(delta.x,delta.z).length()))
	return gain+(0.021*dt+0.0023*distance)*(1.0+2.1*density)

func _show(shell: MeshInstance3D, layer: Layer, amount: float, boost: bool) -> void:
	if boost and not layer.boosting and layer.amount>0.025:
		plume.burst(shell,layer.amount)
	layer.boosting = boost
	if layer.pending or (not layer.cap and amount>0 and layer.amount==0):
		_cap(shell,layer,true)
		_apply(shell,layer,amount)
	elif layer.amount!=amount:
		_apply(shell,layer,amount)

# A dry valley has no residual frost, even at the start of the race.
func cover(amount: float) -> float:
	return -1.0 if level.course_index==Level.GERMANY and amount<=0 else amount

func _apply(shell: MeshInstance3D, layer: Layer, amount: float) -> void:
	layer.amount = amount
	shell.set_instance_shader_parameter(&"snow_cover",cover(amount))
	if layer.cap:
		layer.cap.visible = amount>0.20
		layer.cap.set_instance_shader_parameter(&"snow_cover",amount)

func advance(shell: MeshInstance3D, point: Vector3, boost: bool, dt: float) -> void:
	var layer := layer_for(shell)
	var previous := layer.previous
	layer.previous = point if shell.is_visible_in_tree() else Vector3.INF
	if dt<=0 or not layer.previous.is_finite():
		return
	var amount := layer.amount
	if boost:
		amount = maxf(0.0,amount-3.6*dt)
	elif previous.is_finite() and (amount<1.0 or level.course_index==Level.GERMANY):
		if level.course_index==Level.GERMANY and weather.course!=4 and amount==0 and Shower.snowfall(point.y)==0:
			_show(shell,layer,0.0,false)
			return
		var delta := point-previous
		var travel := Vector2(delta.x,delta.z).length()
		# Teleports, course resets and large network corrections are not driving.
		if travel<=100.0*dt+0.5:
			amount = clampf(amount+_deposit(point,travel,dt),0,1)
	_show(shell,layer,amount,boost)

func mirror(source: MeshInstance3D, copy: MeshInstance3D) -> void:
	if not source.has_meta(&"snow_coat"):
		return
	var original: Layer = source.get_meta(&"snow_coat")
	_show(copy,layer_for(copy),original.amount,original.boosting)
