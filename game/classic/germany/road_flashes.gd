extends MeshInstance3D
## Reuse the Canadian warning mask and clock. Batch the work lights
## separately from the short, red exposure in this player's viewport.
const Trails = preload("../../tracks/trails.gd")
const EffectView = preload("../../tracks/effect_view.gd")
const Actor = preload("attractions.gd")
const Traffic = preload("traffic.gd")
var planes: Array[Plane]
var motors: Array[Node3D] = []
var beams := PackedVector3Array()
var brakes := PackedVector3Array()
var indicators := PackedVector3Array()
var white: ShaderMaterial
var actor: Actor
var markers: Array[Node3D] = []
var loader_beacon: Node3D
var batch := ImmediateMesh.new()
var amber := ShaderMaterial.new()
var red: ShaderMaterial
var screen := ColorRect.new()

# Store launch points before camera elevation correction. Detached sparks
# must keep travelling when the torch lifts or the camera changes height.
const BURST_HZ := 29
const LIFE := .41
# At up to 9.3 m/s a spark can enter the view from a hidden torch.
const BURST_RADIUS := 4.2
var bursts: Array[Vector4] = []
var last_tick := -1
var emitted := 0
var metal := StandardMaterial3D.new()

static func arc_power(time: float, arm: int) -> float:
	return .84+.16*sin(floorf(time*58)*13.73+arm*2.7)

func _welding(camera: Camera3D,view: Transform3D) -> void:
	var tick := floori(actor.elapsed*BURST_HZ)
	if tick<last_tick or tick-last_tick>13:
		bursts.clear()
	if tick!=last_tick:
		emitted = 0
	var arc := false
	for i in actor.welders.size():
		var torch := actor.welders[i]
		if not torch.is_visible_in_tree():
			continue
		var origin := torch.get_global_transform_interpolated().origin
		var p := view*origin
		if camera.global_position.distance_squared_to(p)>65*65 or not EffectView.sphere(planes,p,BURST_RADIUS):
			continue
		if not (emitted & (1<<i)):
			emitted |= 1<<i
			bursts.append(Vector4(origin.x,origin.y,origin.z,tick))
		if not arc:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,white)
			arc = true
		_star(camera,p,Trails.SpriteBatch.effect_size(camera,235*arc_power(actor.elapsed,i)),1)
	if arc:
		batch.surface_end()
	last_tick = tick
	var drawing := false
	for k in range(bursts.size()-1,-1,-1):
		var burst := bursts[k]
		var age := actor.elapsed-burst.w/BURST_HZ
		if age>=LIFE:
			bursts.remove_at(k)
			continue
		var origin := view*Vector3(burst.x,burst.y,burst.z)
		if not EffectView.sphere(planes,origin,BURST_RADIUS):
			continue
		var seed := burst.w*2.37+burst.x
		for j in (3 if actor.classic_art else 14):
			var angle := seed+j*2.4
			var life := LIFE*(.72+.28*sin(angle*7.1))
			if age>=life:
				continue
			var speed := 6.2+3.1*sin(angle*3.1)
			var v := Vector3(cos(angle)*speed,2.4+1.9*sin(angle*4.7),sin(angle)*speed)
			var head := origin+v*age+Vector3.DOWN*4.905*age*age
			var trail := (v+Vector3.DOWN*9.81*age)*minf(.047,age+.008)
			var edge := camera.global_basis.z.cross(trail).normalized()*.046
			if not drawing:
				batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,metal)
				drawing = true
			var heat := 1-age/life
			batch.surface_set_color(Color(1,.12+.7*heat,.02+.3*heat*heat,sqrt(heat)))
			batch.surface_add_vertex(head-edge)
			batch.surface_add_vertex(head+edge)
			batch.surface_set_color(Color(1,.18,.01,.26*heat))
			batch.surface_add_vertex(head-trail)
	if drawing:
		batch.surface_end()

func setup(source: Actor,masks: Texture2D) -> void:
	actor = source
	metal.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	metal.vertex_color_use_as_albedo = true
	metal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	metal.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for site in actor.sites:
		if site.obstacle==1:
			markers.append(site.rig.get_node("Pieces/Beacon"))
	for fleet in ["Motorists","Haulage","LineBus"]:
		for car in actor.root.get_node(fleet).get_children():
			motors.append(car)
	loader_beacon = actor.root.get_node("Loader/Machine/Beacon")
	amber.shader = preload("../../tracks/cone_glow.gdshader")
	amber.set_shader_parameter("masks",masks)
	amber.render_priority = -1
	white = amber.duplicate()
	white.set_shader_parameter("high_beam",true)
	red = amber.duplicate()
	red.set_shader_parameter("radar",true)
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.hide()
	layer.add_child(screen)

static func beacon_frame(time: float) -> int:
	# Follow the machinery clock even during a countdown or LAN correction.
	return Trails.warning_frame(posmod(floori(time*36),30),0)

func _star(camera: Camera3D,p: Vector3,size: Vector2,frame: int) -> void:
	for uv: Vector2 in Trails.SpriteBatch.UV:
		var offset := (uv-Vector2.ONE*.5)*size
		batch.surface_set_uv(Vector2((frame+uv.x)/3.0,uv.y))
		batch.surface_add_vertex(p+camera.global_basis*Vector3(offset.x,-offset.y,.36))

# Open the batch only once its first billboard can touch the image.
func _stars(camera: Camera3D,points: PackedVector3Array,width: float,paint: ShaderMaterial) -> bool:
	if points.is_empty():
		return false
	var size := Trails.SpriteBatch.effect_size(camera,width)
	var radius := size.length()*.5+.36
	var drawing := false
	for p in points:
		if not EffectView.sphere(planes,p,radius):
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
			drawing = true
		_star(camera,p,size,1)
	return drawing

func _bulbs(points: PackedVector3Array,pose: Transform3D,bulb: Vector3) -> void:
	points.append(pose*bulb)
	points.append(pose*Vector3(-bulb.x,bulb.y,bulb.z))

# Indicators share the amber batch with the roadworks and loader.
func _traffic(camera: Camera3D,view: Transform3D) -> void:
	beams.clear()
	brakes.clear()
	indicators.clear()
	var loader := loader_beacon.get_parent_node_3d()
	if loader.get_node("Hazards").is_visible_in_tree():
		var machine := view*loader.get_global_transform_interpolated()
		if machine.origin.distance_squared_to(camera.global_position)<6400:
			for p in preload("log_loader.gd").INDICATORS:
				indicators.append(machine*p)
				indicators.append(machine*Vector3(p.x,p.y,-p.z))
	for car in motors:
		var state: int = car.get_meta(&"warning_lights",0)
		if not state or not car.is_visible_in_tree():
			continue
		var pose := view*car.get_global_transform_interpolated()
		if pose.origin.distance_squared_to(camera.global_position)>100*100:
			continue
		var truck := (state & Traffic.TRUCK)!=0
		if state & Traffic.FLASH:
			_bulbs(beams,pose,Traffic.bulb(truck,true))
		if state & Traffic.BRAKE:
			_bulbs(brakes,pose,Traffic.bulb(truck,false))
		if state & Traffic.HAZARDS:
			for front in [true,false]:
				var bulb := Traffic.indicator(truck,front)
				if state & Traffic.LEFT:
					indicators.append(pose*bulb)
				if state & Traffic.RIGHT:
					indicators.append(pose*Vector3(-bulb.x,bulb.y,bulb.z))
	if _stars(camera,beams,212,white):
		batch.surface_end()
	if _stars(camera,brakes,95,red):
		batch.surface_end()

func project(camera: Camera3D,view: Transform3D,tick: int,active: bool) -> void:
	batch.clear_surfaces()
	screen.hide()
	if not active or not camera:
		return
	planes = camera.get_frustum()
	_welding(camera,view)
	if actor.enabled:
		_traffic(camera,view)
	var left := actor.flash_until-actor.elapsed
	var lens := actor.flash_lens
	if left>0 and lens and lens.is_visible_in_tree():
		var age := Actor.FLASH_TIME-left
		var point := view*lens.global_position
		var size := Trails.SpriteBatch.effect_size(camera,650)
		if EffectView.sphere(planes,point,size.length()*.5+.36):
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,red)
			_star(camera,point,size,1 if left>.045 else 2)
			batch.surface_end()
		# Exposure belongs to the followed driver, even as the lens leaves the frame.
		screen.color = Color(1,0,0,1.0-smoothstep(.025,.12,age))
		screen.visible = age<.12
	var drawing := actor.enabled and _stars(camera,indicators,96,amber)
	if loader_beacon.is_visible_in_tree():
		var point := view*loader_beacon.get_global_transform_interpolated().origin
		var pulse := beacon_frame(actor.elapsed)
		if pulse>=0 and point.distance_squared_to(camera.global_position)<6400 and EffectView.sphere(planes,point,6):
			if not drawing:
				batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,amber)
				drawing = true
			_star(camera,point,Trails.SpriteBatch.effect_size(camera,440),pulse)
	for i in markers.size():
		var frame := Trails.warning_frame(tick,i)
		if frame<0 or not markers[i].is_visible_in_tree():
			continue
		var pose := view*markers[i].get_global_transform_interpolated()
		var p := pose*(Vector3.UP*2.71)
		if p.distance_squared_to(camera.global_position)>6400 or not EffectView.sphere(planes,p,6):
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,amber)
			drawing = true
		_star(camera,p,Trails.SpriteBatch.effect_size(camera,400),frame)
	if drawing:
		batch.surface_end()
