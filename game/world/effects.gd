extends RefCounted
## Drive the race effects in the same metre coordinates as the streamed tiles.
const Trails = preload("../tracks/trails.gd")
const Splash = preload("../tracks/splash.gd")
const ReturnPath = preload("../tracks/return_path.gd")
const Fleet = preload("../tracks/fleet.gd")
const HD = preload("../tracks/hd.gd")
const Level = preload("../tracks/level.gd")
const Frame = preload("../race/input_frame.gd")
const Car = preload("../drive/kiesel.gd")
const Preferences = preload("../classic/preferences.gd")

var trails: Trails
var splashes: Splash
var car: Car
var footprint: AABB
var returning: ReturnPath

func setup(parent: Node3D, driver: Car, fleet: Fleet, model: int, sheet: Texture2D,
		eigen: bool, hd: bool, preferences: Preferences, layers: Level.Layers = null) -> void:
	car = driver
	trails = Trails.new()
	splashes = Splash.new()
	# The world itself keeps processing while the full map is open.
	for node in [trails,splashes]:
		node.process_mode = Node.PROCESS_MODE_PAUSABLE
		parent.add_child(node)
	trails.metric_vehicle = true
	trails.setup(sheet)
	if hd:
		HD.new().effects(trails,splashes,true)
	if layers:
		trails.bind_palette(layers.palette(),layers.remap)
		trails.fragment_colors = layers.colors
	if eigen:
		trails.prepare_volume()
		trails.volume.setup(Level.GERMANY,false,fleet.lighting)
	if preferences:
		trails.show_marks = bool(preferences.values.get("marks",true))
		trails.show_smoke = bool(preferences.values.get("smoke",true))
	if model>=0:
		footprint = fleet.footprint(model)
		footprint.position += (car.chassis.position-footprint.get_center()).slide(Vector3.UP)

func step(dt: float, frame: Frame) -> void:
	advance(dt)
	# The unconverted fallback car has no race tyre mounts.
	if footprint.has_volume() and car.visible and not car.systems.wrecked:
		trails.sample(car,frame,footprint)

func collision(point: Vector3, axle_step: Vector3) -> void:
	trails.explosions.collision(point,axle_step)

func impact(point: Vector3, water: bool, path: ReturnPath) -> void:
	trails.interrupt()
	if car.shell:
		trails.lights(car.shell,false,car.systems.energy)
	path.water = water
	path.blast = trails.explosions.impact(point,water)
	returning = path
	splashes.sync(returning,null,null)

func advance(dt: float) -> void:
	trails.advance(dt)
	if returning:
		splashes.sync(returning,null,null)
		# The driver advances ReturnPath. The splash has ended by the time
		# the recovery stars appear, and they follow the car independently.
		if returning.elapsed>=ReturnPath.CUE-1e-8:
			trails.recovery(car,car.height,false,returning.elapsed-ReturnPath.CUE)
			returning = null

func clear() -> void:
	returning = null
	splashes.sync(null,null,null)
	trails.clear()
	if car.shell:
		trails.lights(car.shell,false,car.systems.energy)
