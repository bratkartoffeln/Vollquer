extends MeshInstance3D
## Reuse the Canadian warning mask and clock. Batch the work lights
## separately from the short, red exposure in this player's viewport.
const Trails = preload("../../tracks/trails.gd")
const Actor = preload("attractions.gd")
const Traffic = preload("traffic.gd")
var motors: Array[Node3D] = []
var beams := PackedVector3Array()
var brakes := PackedVector3Array()
var indicators := PackedVector3Array()
var white: ShaderMaterial
var actor: Actor
var markers: Array[Node3D] = []
var lens: Node3D
var loader_beacon: Node3D
var batch := ImmediateMesh.new()
var amber := ShaderMaterial.new()
var red: ShaderMaterial
var screen := ColorRect.new()

func setup(source: Actor,masks: Texture2D) -> void:
	actor = source
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mesh = batch
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for site in actor.sites:
		if site.obstacle==1:
			markers.append(site.rig.get_node("Pieces/Beacon"))
	for fleet in ["Motorists","Haulage"]:
		for car in actor.root.get_node(fleet).get_children():
			motors.append(car)
	lens = actor.root.get_node("Radar/Flash")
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
	if not beams.is_empty():
		batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,white)
		var size := Trails.SpriteBatch.effect_size(camera,212)
		for p in beams:
			_star(camera,p,size,1)
		batch.surface_end()
	if not brakes.is_empty():
		batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,red)
		var size := Trails.SpriteBatch.effect_size(camera,95)
		for p in brakes:
			_star(camera,p,size,1)
		batch.surface_end()

func project(camera: Camera3D,view: Transform3D,tick: int,active: bool) -> void:
	batch.clear_surfaces()
	screen.hide()
	if not active:
		return
	if actor.enabled:
		_traffic(camera,view)
	var left := actor.flash_until-actor.elapsed
	if left>0 and lens.is_visible_in_tree():
		var age := Actor.FLASH_TIME-left
		var point := view*lens.global_position
		batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,red)
		_star(camera,point,Trails.SpriteBatch.effect_size(camera,650),1 if left>.045 else 2)
		batch.surface_end()
		screen.color = Color(1,0,0,1.0-smoothstep(.025,.12,age))
		screen.visible = age<.12
	var drawing := actor.enabled and not indicators.is_empty()
	if drawing:
		batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,amber)
		var size := Trails.SpriteBatch.effect_size(camera,96)
		for point in indicators:
			_star(camera,point,size,1)
	if loader_beacon.is_visible_in_tree():
		var point := view*loader_beacon.get_global_transform_interpolated().origin
		var pulse := beacon_frame(actor.elapsed)
		if pulse>=0 and point.distance_squared_to(camera.global_position)<6400 and not camera.is_position_behind(point):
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
		if p.distance_squared_to(camera.global_position)>6400 or camera.is_position_behind(p):
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,amber)
			drawing = true
		_star(camera,p,Trails.SpriteBatch.effect_size(camera,400),frame)
	if drawing:
		batch.surface_end()
