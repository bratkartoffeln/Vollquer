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
const Driving = preload("driving.gd")
const Audio = preload("../race/arcade_fx.gd")
const STARTS := {"Domplatz":Vector2(1087,934),"Krämerbrücke":Vector2(1540,783.05),
	"Bahnhofstraße":Vector2(1901.5,1321.5),"Juri-Gagarin-Ring":Vector2(1530,1504),
	"Gera · Riethstraße":Vector2(180.9,-1679.4),"Bindersleben":Vector2(-4371.6,1423.7),
	"Vieselbach":Vector2(9191.5,-1370.5),"Stotternheim":Vector2(2724.8,-7502.6),
	"Molsdorf":Vector2(-3349.9,9364.6),"Bahnübergang · Salinenstraße":Vector2(2334.2,-2113.0),
	"Abbiegespur · Leipziger Straße":Vector2(2802.87,-39.51)}
const YAW := [-1.23,-1.525,0.375,-1.072,-1.381,-1.004,-1.149,-0.064,1.976,-1.1769,2.228]
const LOAD_DISTANCE := 275.0
const DROP_DISTANCE := 380.0

class TileJob:
	var id: Vector2i
	var task: int
	var ground: Dictionary
	var scenery: Dictionary
	var roads: Array
	var minimap: Image

	func build(city: MapData) -> void:
		var elevation := city.elevation_for(id)
		var data := city.read_cell(id)
		if data.is_empty() or not elevation.is_valid():
			return
		roads = data.roads
		minimap = CityMap.bake_tile(data)
		ground = Ground.prepare(data,elevation,MapData.TILE)
		var surface: Callable = ground.surface
		if ground.tunnel:
			surface = Callable(ground.tunnel,"surface_height").bind(surface)
		scenery = Scenery.prepare(data,surface,MapData.TILE,ground.bridges.grid)

var city := MapData.new()
var starts := STARTS.duplicate()
var directions := YAW.duplicate()
var tunnel_starts := {}
var region := "ERFURT"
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
var fx: Audio
var driving := Driving.new()
var loading := Label.new()
var start := 0
var spawning := false
var failed := false
var street := ""
var surface := ""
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
	loading.text = "WORLD    /    Karte wird geladen …"
	initial_load = WorkerThreadPool.add_task(city.load_data)

func _init_drive() -> void:
	var tree := get_tree()
	var eigen: bool = tree.get_meta("world_eigen",false)
	var hd: bool = tree.get_meta("world_hd",false)
	if tree.has_meta("world_preferences"):
		preferences = tree.get_meta("world_preferences")
	if city.ready:
		car = vehicle.setup(self,tree.get_meta("world_car",0),eigen,hd)
	if not car:
		loading.text = "World konnte nicht geladen werden.   Esc   Zurück"
		push_error("Kartendaten oder Fahrzeug fehlen")
		return
	if eigen and previous_msaa<Viewport.MSAA_4X and DisplayServer.get_name()!="headless":
		get_viewport().msaa_3d = Viewport.MSAA_4X
	var art := Art.new()
	camera = Chase.new()
	chart = CityMap.new()
	instruments = Instruments.new()
	fx = Audio.new()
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
	driving.setup(vehicle,fx,loaded)
	if city.statewide:
		region = "THÜRINGEN"
		for place: String in city.starts:
			var point: Vector3 = city.starts[place]
			starts[place] = Vector2(point.x,point.y)
			directions.append(point.z)
	for tube: Dictionary in city.tubes:
		if tube.title in ["Jagdbergtunnel","Lobdeburgtunnel"] and tube.line[0].x<tube.line[-1].x:
			var dir: Vector2 = tube.line[0].direction_to(tube.line[1])
			tunnel_starts[tube.title] = [tube.line[0]-dir*36,atan2(-dir.x,-dir.y)]
	canvas.add_child(chart)
	chart.setup(city,starts,hd)
	chart.tunnel_keys = tunnel_starts.size()==2
	city.overview = null
	city.erfurt_overview = null
	chart.start_selected.connect(_spawn)
	canvas.add_child(instruments)
	instruments.setup_world(nameplate,hd,region)
	driving.effects.setup(self,car,vehicle.fleet,vehicle.model,instruments.panel.sheet,
			eigen,hd,preferences,instruments.layers)
	driving.effects.trails.explosions.tiny.connect(_tiny_sound)
	_spawn(0)

func _tiny_sound(at: Vector3) -> void:
	fx.tiny_sound(at-car.position)

func _spawn(index: int) -> void:
	_map(false)
	start = index
	chart.focus_start(index)
	spawning = true
	failed = false
	car.freeze = true
	car.hide()
	loading.text = region+"    /    "+starts.keys()[index]
	loading.show()
	chart.hide()
	instruments.hide()
	fx.muted = true
	scan_time = 0
	surface = ""

# Wait for the actual deck triangles. A DEM only describes the riverbed
# and banks, so spawning from a terrain sample could put us under a bridge.
func _place_car(pos: Vector2) -> void:
	var id := Vector2i((pos/MapData.TILE).floor())
	var height := Ground.road_height(loaded[id],pos-Vector2(id)*MapData.TILE)
	driving.spawn(Vector3(pos.x,height,pos.y),directions[start])
	camera.reset(directions[start])
	camera.height = 18*camera.height_scale
	camera.ground_y = height
	spawning = false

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
		if key in [KEY_J,KEY_K]:
			var title := "Jagdbergtunnel" if key==KEY_J else "Lobdeburgtunnel"
			if tunnel_starts.has(title):
				if not starts.has(title):
					starts[title] = tunnel_starts[title][0]
					directions.append(tunnel_starts[title][1])
				_spawn(starts.keys().find(title))
		elif key>=KEY_0 and key<=KEY_9 or key==KEY_L:
			var slot := 10 if key==KEY_L else 9 if key==KEY_0 else key-KEY_1
			var index := chart.start_at(slot)
			if index>=0:
				_spawn(index)
		elif event.is_action_pressed("reset_vehicle"):
			_spawn(start)
		elif key==KEY_C:
			_view(camera.pitch<0.4)
		elif key==KEY_M and not loading.visible:
			_map(not chart.overview)

static func _distance(id: Vector2i, pos: Vector2) -> float:
	var corner := Vector2(id)*MapData.TILE
	return pos.distance_to(pos.clamp(corner,corner+Vector2.ONE*MapData.TILE))

# The state boundary is a mask, with holes and detached areas. Only a
# missing neighbour can be within a car length of a covered point.
func _at_edge(pos: Vector2, margin: float) -> bool:
	var first := Vector2i(((pos-Vector2.ONE*margin)/MapData.TILE).floor())
	var last := Vector2i(((pos+Vector2.ONE*margin)/MapData.TILE).floor())
	for z in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var id := Vector2i(x,z)
			if not city.has_cell(id) and _distance(id,pos)<=margin:
				return true
	return false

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
		if job.ground.is_empty():
			failed = true
			push_error("Kartendaten fehlen für Kachel "+str(id))
			return false
		var tile := Node3D.new()
		tile.set_meta("roads",job.roads)
		chart.attach(id,job.minimap)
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
			chart.drop(id)
	var nearest := INF
	var wanted: Array[Vector2i] = []
	# Limit the search to the player's neighbourhood, independent of
	# the number of districts in the archive. Floor also works west of 0.
	var first := Vector2i(((pos-Vector2.ONE*LOAD_DISTANCE)/MapData.TILE).floor())
	var last := Vector2i(((pos+Vector2.ONE*LOAD_DISTANCE)/MapData.TILE).floor())
	for z in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var id := Vector2i(x,z)
			if loaded.has(id) or not city.has_cell(id):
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
	return nearest>185 if loading.visible else nearest>24

func _section(pos: Vector2) -> Vector3:
	var id := Vector2i((pos/MapData.TILE).floor())
	if loaded.has(id) and loaded[id].has_meta("tunnels"):
		var tunnel: Ground.Tunnels = loaded[id].get_meta("tunnels")
		return tunnel.section(pos-Vector2(id)*MapData.TILE)
	return Vector3(0,0,INF)

# Check the entire sight line. The vehicle can already be in daylight
# while the normal chase position is still above a deck or inside a house.
func _overhead_view(center: Vector3) -> float:
	var origin := Vector2(center.x,center.z)
	var eye := Vector2(camera.position.x,camera.position.z)
	var gap := 28.0
	for id: Vector2i in loaded:
		var corner := Vector2(id)*MapData.TILE
		if loaded[id].has_meta("passages"):
			gap = minf(gap,Scenery.Passages.view_gap(loaded[id].get_meta("passages"),
					origin-corner,eye-corner,center.y))
		if not loaded[id].has_meta("rail_spans"):
			continue
		for span in loaded[id].get_meta("rail_spans"):
			if span.level>center.y+2.5 and span.level<camera.position.y+2:
				gap = minf(gap,span.view_gap(origin-corner,eye-corner))
	return 1.0-smoothstep(3,28,gap)

func _process(dt: float) -> void:
	if initial_load>=0 and WorkerThreadPool.is_task_completed(initial_load):
		WorkerThreadPool.wait_for_task_completion(initial_load)
		initial_load = -1
		_init_drive()
	if not car or failed:
		return
	var pos: Vector2 = starts.values()[start] if spawning else Vector2(car.position.x,car.position.z)
	var waiting := not _stream(pos)
	if failed:
		car.freeze = true
		fx.muted = true
		loading.text = "Kartenabschnitt fehlt.   0–9 / L   Startort wechseln    Esc   Zurück"
		loading.show()
		return
	if spawning and not waiting:
		_place_car(pos)
	if waiting!=loading.visible:
		car.freeze = waiting or driving.returning!=null
		fx.muted = waiting or chart.overview
		if not waiting:
			chart.show()
			instruments.visible = not chart.overview
			loading.hide()
		else:
			loading.text = region+"    /    Umgebung wird geladen …"
			loading.show()
	if waiting:
		return
	var center := car.get_global_transform_interpolated().origin
	Scenery.focus(center)
	if not chart.overview:
		camera.surge = 1.0 if car.systems.boosting else 0.0
		camera.follow(dt,center-Vector3.UP*car.height,car.linear_velocity,car.reversing,
			null,car.contacts>=2,preferences.rear(true) if preferences else Input.is_action_pressed("look_back"))
		var section := _section(pos)
		var fog := 0.0
		var behind := Vector3.BACK.rotated(Vector3.UP,camera.rotation.y)
		var blend := _overhead_view(center)
		if section.z<1 and section.y> -42 and absf(center.y-section.x)<5.5:
			blend = maxf(blend,smoothstep(-42,-12,section.y))
			fog = smoothstep(0,70,section.y)
		if blend>0:
			var near := center+behind*8+Vector3.UP*2.9
			camera.position = camera.position.lerp(near,blend)
			camera.rotation.x = lerpf(camera.rotation.x,-0.19,blend)
		get_world_3d().environment.fog_light_color = Color("bed7e5").lerp(Color("242837"),fog)
	fx.mix_motors(car,null,driving.returning!=null,dt)
	fx.update(car,dt,driving.returning!=null and driving.returning.water,not driving.returning)
	scan_time -= dt
	if scan_time<=0:
		scan_time = 0.15
		var section := _section(pos)
		var below := section.z<1 and section.y>=0 and center.y<section.x+5.5
		street = MapData.street_at(pos,loaded,below)
		if pos.distance_to(STARTS.Domplatz)<85:
			street = "Domplatz"
		elif street.is_empty():
			street = "Thüringen" if city.statewide else "Erfurt"
	var status := ""
	if _at_edge(pos,55):
		status = "Kartenrand   ·   Bitte wenden"
	elif driving.returning:
		status = "Zurück auf die Straße"
	elif driving.water_time>0:
		status = "Wasser"
	var location := street+"  ·  "+surface
	chart.update_drive(pos,car.rotation.y,location)
	if instruments.visible:
		instruments.update_drive(car,location,status)

func _physics_process(dt: float) -> void:
	if not car or loading.visible or chart.overview:
		return
	car.systems.tick += 1
	if driving.returning:
		driving.return_step(dt)
		instruments.advance(dt,car)
		camera.ground_y = car.position.y-car.height
		return
	var pos := Vector2(car.position.x,car.position.z)
	if _at_edge(pos,3):
		_spawn(start)
		return
	var frame := Frame.new(car.systems.tick,0)
	if preferences:
		preferences.control(frame,car,true)
	else:
		frame.gas = Input.get_action_strength("accelerate")
		frame.brake = Input.get_action_strength("brake")
		frame.steer = Input.get_axis("steer_left","steer_right")
		frame.handbrake = Input.is_action_pressed("handbrake")
		frame.boost = Input.is_action_pressed("boost")
	var section := _section(pos)
	var id := Vector2i((pos/MapData.TILE).floor())
	var floor_y := Ground.road_height(loaded[id],pos-Vector2(id)*MapData.TILE,car.position.y) if loaded.has(id) else city.sample(pos)
	if section.z<1 and section.y> -12 and car.position.y<section.x+5.5:
		floor_y = section.x
	var material := driving.step(dt,frame,car.position.y<floor_y-3)
	surface = Ground.LABEL[material]
	instruments.advance(dt,car)

func _exit_tree() -> void:
	get_viewport().msaa_3d = previous_msaa
	if initial_load>=0:
		WorkerThreadPool.wait_for_task_completion(initial_load)
	for job: TileJob in jobs.values():
		WorkerThreadPool.wait_for_task_completion(job.task)
