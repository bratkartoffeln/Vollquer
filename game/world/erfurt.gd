extends Node3D
## Free driving on a finite offline extract. Only nearby 3D tiles are live.
const MapData = preload("map_data.gd")
const Ground = preload("ground.gd")
const Scenery = preload("scenery.gd")
const CityMap = preload("city_map.gd")
const Instruments = preload("classic_hud.gd")
const Vehicle = preload("vehicle.gd")
const Preferences = preload("../classic/preferences.gd")
const Car = preload("../drive/kiesel.gd")
const Art = preload("../drive/visuals.gd")
const Chase = preload("../drive/chase.gd")
const Frame = preload("../race/input_frame.gd")
const Effects = preload("../race/arcade_fx.gd")
const STARTS := {"Domplatz":Vector2(1087,934),"Krämerbrücke":Vector2(1540,783.05),
	"Bahnhofstraße":Vector2(1901.5,1321.5),"Juri-Gagarin-Ring":Vector2(1530,1504)}
const YAW := [-1.23,-1.525,0.375,-1.072]
const BOUNDS := Rect2(Vector2.ZERO,MapData.SIZE)
const LOAD_DISTANCE := 275.0
const DROP_DISTANCE := 380.0

class TileJob:
	var id: Vector2i
	var task: int
	var ground: Dictionary
	var scenery: Dictionary

	func build(city: MapData) -> void:
		var elevation := city.sample.bind(Vector2(id)*MapData.TILE)
		var data: Dictionary = city.cells[id]
		ground = Ground.prepare(data,elevation,MapData.TILE)
		scenery = Scenery.prepare(data,elevation,MapData.TILE)

var city := MapData.new()
var initial_load := -1
var jobs: Dictionary[Vector2i,TileJob] = {}
var loaded: Dictionary[Vector2i,Node3D] = {}
var car: Car
var camera: Chase
var chart: CityMap
var instruments: Instruments
var vehicle := Vehicle.new()
var preferences: Preferences
var previous_msaa: Viewport.MSAA
var fx: Effects
var loading := Label.new()
var start := 0
var street := ""
var surface := ""
var water_time := 0.0
var held_gas := 0.0
var scan_time := 0.0
var canvas := CanvasLayer.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	previous_msaa = get_viewport().msaa_3d
	get_viewport().scaling_3d_scale = 1.0
	add_child(canvas)
	canvas.add_child(loading)
	loading.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	loading.add_theme_font_size_override("font_size",28)
	loading.text = "ERFURT    /    Stadtkarte wird geladen …"
	initial_load = WorkerThreadPool.add_task(city.load_data)

func _init_drive() -> void:
	var tree := get_tree()
	var eigen: bool = tree.get_meta("world_eigen",false)
	var hd: bool = tree.get_meta("world_hd",false)
	if tree.has_meta("world_preferences"):
		preferences = tree.get_meta("world_preferences")
	if not city.roads.is_empty():
		car = vehicle.setup(self,tree.get_meta("world_car",0),eigen,hd)
	if not car:
		loading.text = "Erfurt konnte nicht geladen werden.   Esc   Zurück"
		push_error("Kartendaten oder Fahrzeug fehlen")
		return
	if eigen and previous_msaa<Viewport.MSAA_4X and DisplayServer.get_name()!="headless":
		get_viewport().msaa_3d = Viewport.MSAA_4X
	var art := Art.new()
	camera = Chase.new()
	chart = CityMap.new()
	instruments = Instruments.new()
	fx = Effects.new()
	art.lighting(self)
	var sun := get_tree().get_first_node_in_group("track_sun") as DirectionalLight3D
	sun.shadow_enabled = true
	sun.light_energy = 0.48
	var env := get_world_3d().environment
	env.background_color = Color("bed7e5")
	env.fog_light_color = env.background_color
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 110
	env.fog_depth_end = 250
	env.fog_density = 1.0
	sun.rotation_degrees = Vector3(-57,-126,0)
	add_child(camera)
	camera.arcade = true
	_view(false)
	camera.far = 255
	if preferences:
		fx.child_entered_tree.connect(Preferences.route_sfx)
		instruments.fps_key = preferences.fps_keys[0] as Key
	add_child(fx)
	var nameplate := "Kiesel 73"
	if vehicle.model>=0:
		nameplate = vehicle.fleet.names[vehicle.model]
		fx.motor(vehicle.fleet,vehicle.model)
	canvas.add_child(chart)
	chart.setup(city.roads,city.land,STARTS,hd)
	canvas.add_child(instruments)
	instruments.setup_world(nameplate,hd)
	_spawn(0)

func _spawn(index: int) -> void:
	_map(false)
	start = index
	var p: Vector2 = STARTS.values()[index]
	car.freeze = true
	car.systems.energy = 100
	car.systems.burst = 0
	car.reset_at(Vector3(p.x,city.sample(p)+car.height+0.07,p.y),0,YAW[index])
	camera.reset(YAW[index])
	camera.height = 18*camera.height_scale
	camera.ground_y = city.sample(p)
	loading.text = "ERFURT    /    "+STARTS.keys()[index]
	loading.show()
	chart.hide()
	instruments.hide()
	fx.muted = true
	scan_time = 0
	water_time = 0
	held_gas = 0
	surface = ""

func _view(high: bool) -> void:
	camera.pitch = deg_to_rad(40 if high else 16)
	camera.height_scale = 1.0 if high else 0.47
	camera.height = camera.height_scale*18

func _map(open: bool) -> void:
	chart.overview = open
	instruments.visible = not open
	get_tree().paused = open
	fx.muted = open

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: Key = event.keycode if event is InputEventKey else KEY_NONE
	if key==KEY_ESCAPE or event.is_action_pressed("pause"):
		get_tree().paused = false
		if get_tree().has_meta("classic_started"):
			get_tree().set_meta("world_return",true)
			get_tree().change_scene_to_file("res://classic/main.tscn")
		else:
			get_tree().change_scene_to_file("res://scenes/start.tscn")
	elif car:
		if instruments.fps.toggle(event,instruments.fps_key):
			return
		if key>=KEY_1 and key<=KEY_4:
			_spawn(key-KEY_1)
		elif event.is_action_pressed("reset_vehicle"):
			_spawn(start)
		elif key==KEY_C:
			_view(camera.pitch<0.4)
		elif key==KEY_M and not loading.visible:
			_map(not chart.overview)

static func _distance(id: Vector2i, pos: Vector2) -> float:
	var corner := Vector2(id)*MapData.TILE
	return pos.distance_to(pos.clamp(corner,corner+Vector2.ONE*MapData.TILE))

func _stream(pos: Vector2) -> bool:
	# Workers never touch the scene tree. Limit uploads and physics body
	# creation to one district per frame, even after a teleport.
	for id: Vector2i in jobs.keys():
		var job := jobs[id]
		if not WorkerThreadPool.is_task_completed(job.task):
			continue
		WorkerThreadPool.wait_for_task_completion(job.task)
		jobs.erase(id)
		if _distance(id,pos)>DROP_DISTANCE:
			continue
		var tile := Node3D.new()
		tile.position = Vector3(id.x,0,id.y)*MapData.TILE
		add_child(tile)
		Ground.attach(tile,job.ground)
		Scenery.attach(tile,job.scenery)
		loaded[id] = tile
		break
	for id: Vector2i in loaded.keys():
		if _distance(id,pos)>DROP_DISTANCE:
			loaded[id].queue_free()
			loaded.erase(id)
	var nearest := INF
	var wanted: Array[Vector2i] = []
	for id: Vector2i in city.cells:
		if loaded.has(id):
			continue
		var distance := _distance(id,pos)
		nearest = minf(nearest,distance)
		if distance<LOAD_DISTANCE and not jobs.has(id):
			wanted.append(id)
	wanted.sort_custom(func(a,b): return _distance(a,pos)<_distance(b,pos))
	for id in wanted:
		if jobs.size()>=2:
			break
		var job := TileJob.new()
		job.id = id
		jobs[id] = job
		job.task = WorkerThreadPool.add_task(job.build.bind(city))
	return nearest>185 if car.freeze else nearest>24

func _process(dt: float) -> void:
	if initial_load>=0 and WorkerThreadPool.is_task_completed(initial_load):
		WorkerThreadPool.wait_for_task_completion(initial_load)
		initial_load = -1
		_init_drive()
	if not car:
		return
	var pos := Vector2(car.position.x,car.position.z)
	var waiting := not _stream(pos)
	if car.freeze!=waiting:
		car.freeze = waiting
		fx.muted = car.freeze or chart.overview
		if not waiting:
			chart.show()
			instruments.visible = not chart.overview
			loading.hide()
		else:
			loading.text = "ERFURT    /    Umgebung wird geladen …"
			loading.show()
	var center := car.get_global_transform_interpolated().origin
	Scenery.focus(center)
	if not chart.overview:
		camera.surge = 1.0 if car.systems.boosting else 0.0
		camera.follow(dt,center-Vector3.UP*car.height,car.linear_velocity,car.reversing,
			null,car.contacts>=2,preferences.rear(true) if preferences else Input.is_action_pressed("look_back"))
	fx.update(car,dt)
	if not fx.motors.is_empty():
		fx.motors[0].update(clampf(car.rpm/75.0,0,100),0.0 if fx.muted else 1.0)
	scan_time -= dt
	if scan_time<=0:
		scan_time = 0.15
		street = city.street_at(pos)
		if pos.distance_to(STARTS.Domplatz)<85:
			street = "Domplatz"
		elif street.is_empty():
			street = "Erfurt"
	var status := ""
	if not BOUNDS.grow(-55).has_point(pos):
		status = "Kartenrand   ·   Bitte wenden"
	elif water_time>0:
		status = "Wasser   ·   Zurück zum Start"
	var location := street+"  ·  "+surface
	chart.update_drive(pos,car.rotation.y,location)
	if instruments.visible:
		instruments.update_drive(car,dt,location,status)

func _physics_process(dt: float) -> void:
	if not car or car.freeze or chart.overview:
		return
	var pos := Vector2(car.position.x,car.position.z)
	surface = Ground.contact(car)
	water_time = water_time+dt if surface=="Wasser" else 0.0
	if not BOUNDS.grow(-3).has_point(pos) or car.position.y<city.sample(pos)-3 or water_time>0.6:
		_spawn(start)
		return
	car.systems.tick += 1
	var frame := Frame.new(car.systems.tick,0)
	if preferences:
		preferences.control(frame,car,true)
	else:
		frame.gas = Input.get_action_strength("accelerate")
		frame.brake = Input.get_action_strength("brake")
		frame.steer = Input.get_axis("steer_left","steer_right")
		frame.handbrake = Input.is_action_pressed("handbrake")
		frame.boost = Input.is_action_pressed("boost")
	# Imported arcade cars can reach 100 km/h within one city block.
	# Let a short key press manoeuvre the car and a sustained one accelerate.
	if vehicle.model>=0:
		held_gas = held_gas+dt if frame.gas>0 else 0.0
		if not car.systems.boosting and not frame.boost:
			frame.gas *= lerpf(0.35,1.0,smoothstep(1.0,5.0,held_gas))
	car.systems.power(frame.boost,car.contacts>=2,car.linear_velocity.length()*3.6)
	frame.apply(car,dt)
	vehicle.update(dt)

func _exit_tree() -> void:
	get_viewport().msaa_3d = previous_msaa
	if initial_load>=0:
		WorkerThreadPool.wait_for_task_completion(initial_load)
	for job: TileJob in jobs.values():
		WorkerThreadPool.wait_for_task_completion(job.task)
