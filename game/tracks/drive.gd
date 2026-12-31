extends Node3D
const Fleet = preload("fleet.gd")
const EffectView = preload("effect_view.gd")
const Weather = preload("weather.gd")
var weather: Weather
const SnowCoat = preload("snow_coat.gd")
var snow_coat: SnowCoat
const MudCoat = preload("mud_coat.gd")
var mud_coat: MudCoat
const AshCoat = preload("ash_coat.gd")
var ash_coat: AshCoat
const Preferences = preload("../classic/preferences.gd")
var preferences: Preferences
const CourseLoading = preload("../classic/course_loading.gd")
var loading: CourseLoading
const TRACK_BACKGROUND := Color("243f50")
const Shower = preload("../classic/germany/shower.gd")
var shower: Shower
const RoadFlashes = preload("../classic/germany/road_flashes.gd")
var road_flashes: RoadFlashes
var horizon := TRACK_BACKGROUND
const GAP_BACKGROUND := Color("ff1493")
var track_environment: Environment
var previous_msaa := Viewport.MSAA_DISABLED
const HD = preload("hd.gd")
var hd := HD.new()
const RearLights = preload("rear_lights.gd")
var rear_lights: RearLights
var rival_lights: RearLights
const CanadaLights = preload("canada_lights.gd")
var canada_lights: CanadaLights
var german_lights: RearLights.GermanLights
const AustriaLights = preload("austria_lights.gd")
var austria_lights: AustriaLights
const TownLights = preload("town_lights.gd")
var town_lights: TownLights
const GoldLift = preload("gold_lift.gd")
var gold_lift: GoldLift
const GoldSun = preload("gold_sun.gd")
var gold_sun: GoldSun
const AlpineFog = preload("alpine_fog.gd")
var alpine_fog: AlpineFog
const AlpineAvalanche = preload("alpine_avalanche.gd")
var avalanche: AlpineAvalanche
const AlpineTunnels = preload("alpine_tunnels.gd")
const AlpineSnow = preload("alpine_snow.gd")
var alpine_snow: AlpineSnow
var variants := preload("../classic/variants.gd").new()
const Music = preload("../classic/music.gd")
var music: Music
var trails := preload("trails.gd").new()
var drivers := PackedVector3Array()
var storm_slots := PackedInt32Array()
var weather_tint := ColorRect.new()
var start_glow: ColorRect
var tornado: Moving
const Competition = preload("competition.gd")
var race := Competition.new()
const Level = preload("level.gd")
const Car = preload("../drive/kiesel.gd")
const Frame = preload("../race/input_frame.gd")
const Systems = preload("../race/systems.gd")
const Effects = preload("../race/arcade_fx.gd")
const CourseSigns = preload("course_signs.gd")
var signs := CourseSigns.new()
var camera := preload("classic_camera.gd").new()
var watched := -1
const Driver = preload("rival_driver.gd")
var parade_driver: Driver
var parade_plan := Competition.Field.RoutePlan.new()
var parade_distance := 0.0
var paused_audio := false
var frame_ready := false
var fx: Effects
var ambience := preload("course_audio.gd").Mixer.new()
var blast := preload("../race/blast.gd").new()
var data := preload("../scripts/design_data.gd").new()
var art := preload("../drive/visuals.gd").new()
var hud := preload("hud.gd").new()
var level: Level
var car: Car
var rear_locked := false
var solo_body: Competition.Field.Contact.Body
var solo_phase := 0.0
var index := 0
var model := 0
var fleet := Fleet.new()
var imported := false
var safe := 0
var last_contact := Vector3.INF
const ReturnPath = preload("return_path.gd")
var returning: ReturnPath
var other_return: ReturnPath
var splashes := preload("splash.gd").new()
var crash_sector := -1
var restored_at := Vector3.ZERO
var air := 0.0
var footprint := AABB()
const MAX_SHADOWS := 6
const VehicleShadows = preload("vehicle_shadows.gd")
var day_shadows: VehicleShadows
var shadow_axes := PackedVector4Array()
var shadow_bounds := PackedVector4Array()
var tipped := 0.0
var overview := false
var shake_enabled := not OS.get_cmdline_user_args().has("--ohne-kamerawackeln")
# The Windows game lets signs and overhead roads obscure the driver.
var classic_cutaway: bool = ProjectSettings.get_setting("vollquer/classic/cutaway",false)
var inspect_car := false
var orbit := 0.0
var jump := -1
var takeoff := Vector3.ZERO
var drop := 0.0
var elapsed_time := 0.0
var flight_velocity := Vector3.ZERO
var flight_path := Vector3.ZERO
var flight_hits := 0
var upper_deck := false
var shell_scale := Vector3.ONE
var shell_y := 0.0
const Squash = preload("squash.gd")
const Moving = preload("moving.gd")
const Attractions = preload("../classic/germany/attractions.gd")
const Germany = preload("../classic/germany/course.gd")
const GermanyReaction = preload("../classic/germany/reaction.gd")
var attractions: Attractions
var reaction: GermanyReaction
var snow: Moving:
	set(value):
		snow = value
		if car:
			car.carried_by_snow = value!=null
var stunt_time := 0.0
var stunt_yaw := 0.0
var flipping := false
var snow_start := Transform3D.IDENTITY
const Line = preload("racing_line.gd")
var free_line: Line
const DebugLine = preload("debug_line.gd")
var debug_line: DebugLine
var free_distance := 0.0
var seat := 0
var grid_boost := false

# Keep positional effects in the same (unprojected) space as the engines.
func _listener() -> Vector3:
	return race.field.cars[race.focus].position if race.focus>0 and race.field else car.position

func landing_sound(at: Vector3, rebound: float) -> void:
	fx.landing(at-_listener(),rebound)

func restart_sound(at: Vector3) -> void:
	fx.restart_sound(at-_listener())

func rail_sound(at: Vector3, closing: float) -> void:
	if fx:
		var delta := at-_listener()
		fx.rail(delta,closing)
		if delta.is_zero_approx():
			var velocity := race.field.bodies[race.focus].velocity if race.focus>0 else car.linear_velocity
			var speed := velocity.slide(Vector3.UP).length()
			fx.scrape_rail(sqrt(maxf(0,speed*speed-closing*closing)))

func hazard_sound(at: Vector3, kind: int) -> void:
	if fx:
		fx.hazard_sound(at-_listener(),kind)

func pressed(at: Vector3, released: bool) -> void:
	if fx:
		fx.press_sound(at-_listener(),released)

func bump(at: Vector3, closing: float, axle_step: Vector3) -> void:
	var hard := closing>15
	if hard:
		trails.explosions.collision(at,axle_step)
	if fx:
		fx.bump(at-_listener(),closing,hard)

func _ready() -> void:
	# Standalone driving scenes need a default course. In split screen and
	# LAN, Duel starts the selected race immediately after adding each seat.
	if not _setup_driver() or race.duel:
		return
	for i in Level.FILES.size():
		if (Level.native() or FileAccess.file_exists(Level.path(i))) and choose(i):
			if "--serie" in OS.get_cmdline_user_args():
				race.menu()
			return
	hud.info = "Import fehlt oder ist beschädigt"

func _setup_driver() -> bool:
	if not loading:
		loading = CourseLoading.new()
		add_child(loading)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	weather_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weather_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	weather_tint.hide()
	canvas.add_child(weather_tint)
	canvas.add_child(hud)
	add_child(splashes)
	add_child(trails)
	trails.setup(hud.panel.sheet)
	trails.set_process(false)
	race.host = self
	if Level.native():
		race.save_path = variants.setup(race.save_path)
	canvas.add_child(race)
	add_child(camera)
	camera.arcade = true
	art.lighting(self)
	for child in get_children():
		if child is WorldEnvironment:
			track_environment = child.environment
			track_environment.fog_enabled = false
			track_environment.background_color = TRACK_BACKGROUND
	if DisplayServer.get_name() != "headless":
		Preferences.effects_bus()
		trails.explosions.tiny.connect(_tiny_sound)
	add_child(blast)
	imported = fleet.load_file()
	if imported:
		race.unlock = maxi(race.unlock,clampi(fleet.unlocked_class,0,3))
		race.skill = clampi(int(race.config.get_value("cup","selected",fleet.selected_class)),0,race.unlock)
		model = 3+Fleet.ORDER[0]
		hud.fleet = true
	if fleet.rules and imported:
		fleet.rules = variants.apply(fleet.rules)
		rival_lights = RearLights.new()
		rival_lights.brakes_only = variants.active!="eigen"
		if variants.active=="eigen":
			fleet.prepare_details()
			rear_lights = rival_lights
			previous_msaa = get_viewport().msaa_3d
			if previous_msaa<Viewport.MSAA_4X and DisplayServer.get_name()!="headless":
				get_viewport().msaa_3d = Viewport.MSAA_4X
			start_glow = ColorRect.new()
			start_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			start_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			var glow := ShaderMaterial.new()
			glow.shader = preload("start_glow.gdshader")
			start_glow.material = glow
			start_glow.hide()
			canvas.add_child(start_glow)
			canvas.move_child(start_glow,weather_tint.get_index()+1)
		race.laps = clampi(fleet.rules.default_laps,1,9)
		hud.titles = fleet.rules.track_names
		if ResourceLoader.exists(Preferences.PATH):
			if DisplayServer.get_name()!="headless" and seat!=2:
				music = Music.new()
				add_child(music)
			preferences = Preferences.new()
			preferences.setup(race,seat)
			get_viewport().size_changed.connect(_resize_view)
	if not data.load_files().is_empty():
		hud.info = "Import fehlt oder ist beschädigt"
		return false
	return true

func _setup_race_audio() -> void:
	fx = Effects.new()
	fx.child_entered_tree.connect(Preferences.route_sfx)
	add_child(fx)
	if Level.native():
		fx.boost_sample.stream = load("res://assets/boost.wav")
		fx.boost_sample.volume_db = -6
		fx.crash_sample = load("res://assets/crash.wav")
		if ResourceLoader.exists("res://assets/splash.wav"):
			fx.splash_sample = load("res://assets/splash.wav")
	else:
		fx.import_sounds(Level.path(0).get_base_dir())
	fx.road_sounds(Level.path(0).get_base_dir())

func _exit_tree() -> void:
	if rear_lights and previous_msaa<Viewport.MSAA_4X and get_viewport().msaa_3d==Viewport.MSAA_4X:
		get_viewport().msaa_3d = previous_msaa

func _resize_view() -> void:
	preferences.scale_view(get_viewport())

func night_course(track: int) -> bool:
	if not rear_lights:
		return false
	var time := variants.extras.time_of_day
	var default_night: bool = time=="night" or (time=="original" and Level.FILES[track]=="japan")
	return race.config.get_value("night",str(track),default_night)==true

func _release_course() -> void:
	if not level:
		return
	# Stop independent renderers before their weather, emitters and cars
	# disappear. Keep the menu music, profiles and shared artwork alive.
	trails.set_process(false)
	trails.clear()
	trails.cones.clear()
	trails.weather = null
	trails.wake = null
	trails.falls = null
	trails.debris = null
	if trails.volume:
		trails.volume.road = null
	splashes.sync(null,null,null)
	blast.show_at(0,-1,Vector3.ZERO,0)
	weather_tint.hide()
	if start_glow:
		start_glow.hide()
	if fx:
		fx.free()
		fx = null
		ambience = preload("course_audio.gd").Mixer.new()
		paused_audio = false
	race.field = null
	race.ghost = null
	race.trial = null
	hud.panel.board.field = null
	hud.panel.pursuit.field = null
	fleet.lighting = null
	free_line = null
	debug_line = null
	attractions = null
	reaction = null
	snow_coat = null
	mud_coat = null
	ash_coat = null
	gold_lift = null
	gold_sun = null
	weather = null
	car.free()
	car = null
	level.free()
	level = null
	shower = null
	road_flashes = null

func _december() -> bool:
	return Time.get_date_dict_from_system().month==12

func choose(i: int, mirror := false, vehicle := -1, racing := false) -> bool:
	var next: Level
	var loaded := false
	var start_textures: Array[Texture2D]
	var use_hd := preferences!=null and HD.enabled(variants.active,preferences.pixels())
	loading.begin(self,i,use_hd)
	if Level.native():
		var path := Level.path(i)
		var scene: PackedScene
		var parallel := (loading.active or (i==Level.GERMANY and seat==0)) and not ResourceLoader.has_cached(path)
		if parallel and ResourceLoader.load_threaded_request(path,"PackedScene")==OK:
			if use_hd and i==Level.GERMANY:
				start_textures = HD.prepare_race()
			if not fx and DisplayServer.get_name()!="headless":
				_setup_race_audio()
			scene = loading.collect(path)
		else:
			scene = load(path) as PackedScene
		if scene:
			loading.step(38)
			next = scene.instantiate() as Level
			loading.step(45)
			loaded = next and next.call("prepare",mirror)
	else:
		next = Level.new()
		loaded = next.build(i,mirror)
	if not loaded:
		loading.finish(false)
		if next:
			next.free()
		hud.info = "Strecke %d nicht lesbar" % (i+1)
		hud.queue_redraw()
		return false
	if level:
		level.free()
	loading.step(51)
	level = next
	shower = null
	road_flashes = null
	var night := night_course(i)
	level.select_terrain(i,variants.active=="classic",night)
	if use_hd:
		hd.request_course(Level.FILES[i])
	if not fx and DisplayServer.get_name()!="headless":
		_setup_race_audio()
	horizon = TRACK_BACKGROUND
	if i==Level.GERMANY:
		horizon = Color("172438") if night else Color("add1df")
	if track_environment:
		track_environment.background_color = horizon
	if rear_lights:
		fleet.bind_lighting(level.paint)
		level.paint.set_shader_parameter("canada",i==0)
		rear_lights.night = night
		level.paint.set_shader_parameter("tokyo",Level.FILES[i]=="japan")
		level.paint.set_shader_parameter("night",rear_lights.night)
		if Level.FILES[i]=="brazil":
			level.paint.set_shader_parameter("rainforest",true)
		if Level.FILES[i]=="carib":
			level.paint.set_shader_parameter("island_wind",true)
	level.course_index = i
	level.volcano_crossing = variants.active=="classic" and Level.FILES[i]=="iceland"
	level.original_return_heading = fleet.rules==null or fleet.rules.original_return_heading
	var eigen := variants.active=="eigen"
	var classic_germany := i==Level.GERMANY and variants.active=="classic"
	var december := eigen and i==4 and _december()
	level.setup_surfaces(i,eigen)
	if i==Level.GERMANY:
		Germany.set_grip(fleet)
		level.paint.set_shader_parameter("german_eigen",eigen)
		level.paint.set_shader_parameter("german_classic",classic_germany)
		if classic_germany:
			preload("../classic/germany/classic_scenery.gd").apply(level)
		trails.debris = trails.Debris.new(level)
	elif index==Level.GERMANY:
		# Free driving changes the level directly, without a menu teardown.
		fleet.handling.surfaces = fleet.rules.surface_grip
		trails.debris = null
	var centres := fleet.rules==null or fleet.rules.original_obstacle_centres
	for actor in level.actors:
		actor.prepare_contacts(i,centres)
	level.setup_layers(i,eigen)
	loading.step(59)
	if eigen:
		if i==0:
			preload("canada_props.gd").add_to(level)
			preload("canada_river.gd").add_to(level)
			preload("canada_forest.gd").add_to(level)
		elif i==1:
			preload("gold_town.gd").add_to(level)
			preload("gold_props.gd").add_to(level)
		elif i==2:
			level.paint.set_shader_parameter("river_sign",-1.0 if level.reflected else 1.0)
			preload("island_town.gd").add_to(level)
			preload("island_props.gd").add_to(level)
			preload("island_palms.gd").add_to(level)
		elif i==3:
			level.paint.set_shader_parameter("river_sign",-1.0 if level.reflected else 1.0)
			preload("ruins_facades.gd").bind(level.paint)
			preload("ruins_town.gd").add_to(level)
			preload("rainforest_foliage.gd").add_to(level)
		elif i==4:
			level.paint.set_shader_parameter("alpine",true)
			level.paint.set_shader_parameter("river_sign",-1.0 if level.reflected else 1.0)
			preload("alpine_facades.gd").bind(level.paint)
			preload("alpine_town.gd").add_to(level)
			preload("alpine_forest.gd").add_to(level)
			if december:
				preload("alpine_christmas.gd").add_to(level)
		elif i==5:
			level.paint.set_shader_parameter("iceland",true)
			level.paint.set_shader_parameter("river_sign",-1.0 if level.reflected else 1.0)
			preload("iceland_facades.gd").bind(level.paint)
			preload("iceland_town.gd").add_to(level)
		elif i==6:
			level.paint.set_shader_parameter("river_sign",-1.0 if level.reflected else 1.0)
			preload("tokyo_town.gd").add_to(level)
		# Moving obstacles also need the finished grid for ground contact.
		if i!=Level.GERMANY:
			preload("road_cache.gd").build(level)
		if i==1:
			preload("gold_vegetation.gd").add_to(level)
		elif i==4:
			AlpineTunnels.add_to(level)
			preload("alpine_edges.gd").add_to(level)
			preload("alpine_towers.gd").add_to(level)
			preload("alpine_cannons.gd").add_to(level)
		elif i==5:
			preload("iceland_forest.gd").add_to(level)
		elif i==6:
			preload("tokyo_forest.gd").add_to(level)
	loading.step(69)
	splashes.use_harbour(level.harbour!=null)
	alpine_fog = null
	if rear_lights and level.shade and Level.FILES[i] in AlpineFog.TILES:
		alpine_fog = AlpineFog.new()
		level.add_child(alpine_fog)
		alpine_fog.bind(level,rear_lights.night)
	if rear_lights and level.shade and Level.FILES[i]=="japan":
		level.shade.set_shader_parameter("tokyo_day",not rear_lights.night)
	if rear_lights:
		hd.effects(trails,splashes,use_hd)
	if i==0 and trails.masks:
		level.paint.set_shader_parameter("mark_masks",trails.masks)
	if preferences:
		preferences.graphics(get_viewport(),level.paint,trails)
		camera.resolution = mini(preferences.values.resolution,Preferences.CLASSIC_WIDTHS.size()-1)
		if use_hd:
			hd.bind(level.paint,i,Level.FILES[i])
			if level.shade:
				level.shade.set_shader_parameter("hd_layers",true)
				var indices := HD.fetch(Level.FILES[i]+"_layers")
				if indices:
					level.shade.set_shader_parameter("indices",indices)
	trails.cones.clear()
	loading.step(76)
	reaction = null
	attractions = null
	for actor in level.actors:
		if actor is Attractions:
			attractions = actor
			if classic_germany:
				attractions.use_classic_art()
			reaction = actor.reaction
		if actor.kind==154:
			trails.cones.append(actor)
		if actor.kind in [150,152,153,154]:
			actor.grid = level.surface_grid
			actor.launch_rng = trails.explosions.collision_random
			if fx:
				actor.clatter.connect(_clatter)
		actor.setup_model()
		if eigen:
			if i==1 and actor.kind in [152,303]:
				preload("gold_rocks.gd").moving(actor)
			preload("traffic_detail.gd").actor(actor,i,level.paint)
	if i==Level.GERMANY and trails.cone_map and DisplayServer.get_name()!="headless":
		road_flashes = RoadFlashes.new()
		level.add_child(road_flashes)
		road_flashes.setup(level.get_node("Attractions"),trails.cone_map)
	alpine_snow = AlpineSnow.add_to(level) if eigen and i==4 else null
	avalanche = AlpineAvalanche.add_to(level) if eigen and i==4 else null
	if rear_lights:
		trails.configure_volume(level,rear_lights.night)
	trails.bind_palette(level.shade,level.layers.remap if level.layers else null)
	trails.fragment_colors = level.layers.colors if level.layers else null
	hud.panel.bind(i,level.shade)
	if rear_lights:
		hd.instruments(hud,trails,use_hd)
	start_textures.clear()
	camera.bind_course(level)
	loading.step(84)
	free_line = Line.new(level.route,level)
	free_distance = 0
	add_child(level)
	day_shadows = null
	if rear_lights and not rear_lights.night:
		day_shadows = VehicleShadows.new()
		level.add_child(day_shadows)
		day_shadows.bind(level.paint)
	index = i
	weather = Weather.new()
	weather.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(weather)
	weather.original_centres = centres
	weather.child_entered_tree.connect(Preferences.route_sfx)
	weather.precipitation.child_entered_tree.connect(Preferences.route_sfx)
	weather.setup(level,index,variants.extras.weather if variants.extras else "original")
	if i==Level.GERMANY and weather.precipitation.course==i:
		shower = Shower.new()
		level.add_child(shower)
		shower.setup(level,eigen and rear_lights.night,eigen)
	mud_coat = MudCoat.new(level,weather.precipitation,trails) if eigen else null
	ash_coat = AshCoat.new(mud_coat,weather,trails) if eigen else null
	if eigen and Level.FILES[i]=="austria" and weather.precipitation.course==4:
		weather.precipitation.add_showers(level,rear_lights.night,december)
	snow_coat = null
	if eigen and (i==Level.GERMANY or Level.FILES[i] in ["austria","iceland"] or weather.precipitation.course==4):
		snow_coat = SnowCoat.new(level,weather.precipitation,rear_lights.night)
	canada_lights = null
	german_lights = null
	austria_lights = null
	town_lights = null
	gold_lift = GoldLift.new(level) if eigen and Level.FILES[i]=="usa" else null
	gold_sun = GoldSun.bake(level,gold_lift.hooks) if gold_lift and not night_course(i) else null
	if eigen and i in [2,3,4,5,6] and not night_course(i):
		GoldSun.bake(level,PackedVector4Array())
	if rear_lights and rear_lights.night and Level.FILES[i]=="canada":
		canada_lights = CanadaLights.new()
		level.add_child(canada_lights)
		canada_lights.setup(level)
	elif rear_lights and rear_lights.night and Level.FILES[i]=="austria":
		austria_lights = AustriaLights.new()
		level.add_child(austria_lights)
		austria_lights.setup(level)
	elif rear_lights and rear_lights.night and i==Level.GERMANY:
		german_lights = RearLights.GermanLights.new()
		level.add_child(german_lights)
		german_lights.setup(level)
	elif rear_lights and rear_lights.night:
		town_lights = TownLights.new()
		level.add_child(town_lights)
		town_lights.setup(level,i,gold_lift)
	# A solo race advances the atmosphere once. Split-screen uses two
	# synchronized copies and must not consume the same draws twice.
	if seat==0:
		weather.mist.random = trails.explosions.collision_random
	if seat!=2:
		weather.mist.debris.connect(trails.explosions.whirlwind)
	if fx and seat!=2:
		ambience.bind(fx,level)
	trails.weather = weather
	trails.set_process(true)
	safe = 0
	spawn(model if vehicle<0 else vehicle)
	if not racing:
		finish_loading()
	else:
		loading.step(92)
	return true

func finish_loading(grid := false) -> void:
	if seat==0:
		loading.graphics()
	preload("effect_warmup.gd").prepare(self)
	loading.finish(true,grid)

func spawn(i: int) -> void:
	if reaction:
		reaction.clear()
	parade_driver = null
	frame_ready = false
	signs = CourseSigns.new()
	trails.clear()
	var stay := inspect_car
	if car:
		car.free()
	model = i
	var stock: Dictionary
	if model >= 3:
		stock = fleet.spec(model-3)
	else:
		stock = data.lookup("cars","V0%d" % (model+1)).value
	if fx:
		fx.motor(fleet,model-3)
		fx.explosions = 0
		fx.squashes = 0
		fx.launches = 0
		fx.stamps.clear()
		fx.poses.clear()
	solo_body = Competition.Field.Contact.Body.new(fleet,model-3) if model>=3 else null
	solo_phase = 0.0
	car = Car.new()
	car.setup(Car.EASY,stock)
	if model >= 3:
		footprint = fleet.footprint(model-3)
	else:
		var size := Vector3(car.track_width+0.16,1.3,stock.wheelbase_m+1.27)
		footprint = AABB(Vector3(-size.x*0.5,0,-size.z*0.5),size)
	car.systems = Systems.new()
	car.systems.arcade = true
	car.systems.energy = 100
	add_child(car)
	if model >= 3:
		if fleet.physical:
			fleet.handling.slot = model-3
			fleet.handling.steering_length = fleet.steering_length(model-3)
			fleet.handling.prepare(1)
			fleet.handling.select_class(2)
			car.handling = fleet.handling
			# The tyre model already applies grip. At a sharp crest the
			# chassis can rest on both road faces between the axles.
			# Keep their normal support without a second friction brake.
			car.physics_material_override = PhysicsMaterial.new()
			car.physics_material_override.friction = 0.0
			# Keep the Jolt shape for ray queries and the generic cars.
			# A second physical impulse would cancel the classic response.
			for node in level.get_children():
				if node is StaticBody3D and node.is_in_group("Bande"):
					car.add_collision_exception_with(node)
			car.flight.configure(fleet.meshes[(model-3)*5].get_aabb(),level)
			car.systems.classic_turbo = Systems.Turbo.new()
			if fx:
				car.systems.classic_turbo.charged.connect(fx.turbo_signal.bind(true))
				car.systems.classic_turbo.premature.connect(fx.turbo_signal.bind(false))
			car.systems.refill_rate = car.handling.refill_rate()
		fleet.body(car,model-3)
		if snow_coat:
			snow_coat.layer_for(car.shell)
	else:
		art.body(car)
	shell_y = car.shell.position.y
	shell_scale = car.shell.scale
	hud.ratings = car.ratings
	if car.handling:
		var tune := car.handling
		hud.ratings = Vector4(tune.acceleration(0)/1.2,tune.boost()/3.5,
			tune.max_speed()/5.5,tune.grip(1)*8)
	hud.setup(level,index,stock.name)
	restore()
	if stay:
		_inspect()

func _clatter(at: Vector3, closing: float) -> void:
	fx.prop_sound(at-_listener(),closing)

func _tiny_sound(at: Vector3) -> void:
	fx.tiny_sound(at-_listener())

func _inspect() -> void:
	inspect_car = not inspect_car
	orbit = 0.85
	car.freeze = inspect_car
	if car.handling:
		_inspection_height(inspect_car)
	if not inspect_car:
		if car.handling:
			_seat_model()
		camera.reset(car.rotation.y)
		camera.ground_y = car.position.y-car.height

# In the low orbit view the road would hide the lower halves of the
# tyres. Raise only the frozen artwork, keeping the wheel probes in place.
func _inspection_height(active: bool) -> void:
	var base := (model-3)*5
	var lift := 0.0
	if active:
		_model_pose(Transform3D.IDENTITY)
		for i in car.rims.size():
			var index := base+i+1
			lift = maxf(lift,-fleet.visual_mount(index).y-fleet.visual_mesh(index).get_aabb().position.y)
	car.shell.position.y = _shell_height(car.flattened())+lift
	for i in car.rims.size():
		car.rims[i].position.y = fleet.visual_mount(base+i+1).y-car.height-car.wheels[i].position.y+lift

func _shell_height(flat: bool) -> float:
	if not flat:
		return shell_y
	var hub := (Fleet.HUB_HEIGHT if car.handling else car.radius)-car.height
	var bottom := fleet.mount((model-3)*5).y-car.height if car.handling else shell_y
	var lift := fleet.visual_lift((model-3)*5) if car.handling else 0.0
	return hub+(bottom-hub)*Squash.SCALE.y+lift

func _return_path() -> ReturnPath:
	var sector := crash_sector if crash_sector>=0 else level.sector_at(last_contact)
	if sector<0 and level.course_index==Level.GERMANY:
		# Autobahnland stores its safe points in the same order as its
		# sectors. Even without a tyre sample, follow the road forward.
		sector = safe
	var target := free_line.return_target(level,car.flight.steering_slot,sector)
	target = free_line.clear_return(level,target,car.chassis,car.height)
	var pose = level.placement(target,car.chassis,car.height)
	if pose==null:
		target = -1
		pose = Transform3D(Basis(Vector3.UP,level.angles[safe]),level.points[safe])
	var center_y: float = level.centers[target].y if target>=0 else pose.origin.y
	var from := car.transform.translated(Vector3.DOWN*car.height)
	var path := ReturnPath.new(from,pose,target,center_y,fleet.return_curve,level)
	if target>=0:
		path.approach = level.centers[target]+Vector3.UP*ReturnPath.RISE
	return path

func _return_step(dt: float) -> void:
	var held := not returning.released and returning.elapsed+dt>=ReturnPath.DURATION-1e-8 \
			and race.field and race.field.occupied(0,returning,car)
	var restart := returning.advance(dt,held)
	car.transform = returning.pose().translated(Vector3.UP*car.height)
	camera.ground_y = car.position.y-car.height
	if fx and restart:
		fx.restart_sound(Vector3.ZERO)
	if returning.take_burst():
		trails.recovery(car,car.height,level.reflected,returning.elapsed-ReturnPath.CUE)
	if returning.released:
		if returning.placed():
			car.flight.steering_slot = free_line.return_slot(level,returning.target)
		if not car.visible:
			car.show()
			car.reset_physics_interpolation()
		if returning.landed():
			restore(true)

# On a steep road a horizontal chassis can intersect the pavement at
# one end. Keep the requested horizontal speed when matching the slope.
func place_on_road(point: Vector3, normal: Vector3, yaw: float, speed: float, clearance := 0.0) -> void:
	if not car.handling or normal.y<=0.45:
		car.reset_at(point+Vector3.UP*(car.height+clearance),speed,yaw)
		return
	car.reset_at(point+Vector3.UP*(car.height/normal.y+clearance),speed,yaw)
	car.global_basis = Flight.landing_basis(yaw,normal)
	car.reset_physics_interpolation()

func restore(after_crash := false) -> void:
	if mud_coat and car.shell.has_meta(&"mud_coat"):
		mud_coat.layer_for(car.shell).clean_tyres()
	if reaction:
		reaction.clear()
	var roll := Fleet.Wheels.Roll.of(car)
	if roll:
		roll.reset()
	if race.trial:
		race.trial.cut()
	tipped = 0
	snow = null
	flipping = false
	tornado = null
	trails.interrupt()
	if inspect_car and car.handling:
		_inspection_height(false)
	inspect_car = false
	jump = -1
	overview = false
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	var point := level.points[safe]
	var yaw := level.angles[safe]
	var landing := returning if after_crash and returning and returning.landed() else null
	if after_crash:
		var path := returning if returning else _return_path()
		point = path.road.origin
		yaw = path.road.basis.get_euler().y
	returning = null
	last_contact = Vector3.INF
	crash_sector = -1
	restored_at = point
	car.freeze = false
	car.show()
	var clearance := 0.0 if landing else 0.16
	car.reset_at(point+Vector3.UP*(car.height+clearance),0,yaw)
	if landing and car.handling:
		car.flight.steering_slot = free_line.return_slot(level,landing.target)
		landing.touchdown(car.flight,car.position.y)
	_flat_model()
	car.reset_physics_interpolation()
	car.systems.shield_until = car.systems.tick+120
	car.systems.exploded_at = -1000
	blast.show_at(0,-1,point,point.y)
	if not after_crash:
		camera.reset(yaw)
	else:
		camera.heading = yaw
	camera.ground_y = point.y
	hud.info = ""
	air = 0

func _unhandled_input(event: InputEvent) -> void:
	if seat or event.is_echo():
		return
	if race.state!=Competition.MENU and hud.fps.toggle(event,hud.fps_key):
		return
	if event is InputEventKey and event.pressed:
		var code: Key = Competition.result_code(event) if race.state==Competition.RESULTS else event.keycode
		if race.input_key(code):
			return
	if event.is_action_pressed("pause") or (event is InputEventKey and event.pressed and event.keycode in [KEY_8,KEY_ESCAPE]):
		get_tree().set_meta("back_to_menu",true)
		get_tree().change_scene_to_file("res://scenes/start.tscn")
		return
	if event is InputEventKey and event.pressed:
		if event.keycode >= KEY_1 and event.keycode <= KEY_7:
			choose(event.keycode-KEY_1)
		elif car and event.keycode >= KEY_F1 and event.keycode <= KEY_F3:
			spawn(event.keycode-KEY_F1)
		elif car and imported and event.keycode in [KEY_V,KEY_C]:
			var step := 1 if event.keycode == KEY_V else -1
			var idx := Fleet.ORDER.find(model-3)
			var next := posmod(idx+step,Fleet.ORDER.size()) if idx >= 0 else 0
			spawn(3+Fleet.ORDER[next])
		elif car and event.keycode == KEY_G and car.visible and not flipping and not snow and jump < 0 and not overview:
			_inspect()
		elif car and event.keycode == KEY_M and car.visible and not flipping and not snow and jump < 0 and not inspect_car:
			overview = not overview
			car.freeze = overview
			if overview:
				camera.projection = Camera3D.PROJECTION_ORTHOGONAL
				camera.size = 210/hud.zoom
				camera.position = Vector3(hud.center.x,650,hud.center.y)
				camera.rotation = Vector3(-PI/2,0,0)
			else:
				camera.projection = Camera3D.PROJECTION_PERSPECTIVE

# German Windows version, 0x423a10. Positive drop points down. One
# horizontal step is 1/72 s, scaled by the imported track coordinates.
const Flight = preload("flight.gd")
const STEP := Flight.STEP
const TRAVEL := Flight.TRAVEL
const UNIT := Flight.UNIT
const GRAVITY := Flight.GRAVITY
const STEP_UP := Flight.STEP_UP

# The previous Jolt tick used the old slope throughout. On a straight
# approach, apply the new gravity and projection only to the fraction
# after the 72 Hz tyre probe. The probe itself stays at the same point.
func _ramp_slope(old_grade: Vector2, planar: Vector3) -> void:
	var sensor := car.flight
	var grade := Vector2(sensor.pitch,sensor.bank)
	if grade==old_grade:
		return
	var forward := -car.global_basis.z.slide(Vector3.UP).normalized()
	var gravity := 9.81 if car.surface_mean>0.4 else 39.24
	var gain := gravity*(sin(grade.x)-sin(old_grade.x))*sensor.phase
	car.linear_velocity += forward*gain*TRAVEL
	var change := Flight.projection(forward,grade)-Flight.projection(forward,old_grade)
	var offset := planar*change*TRAVEL*sensor.phase
	car.position += offset
	sensor.previous += offset
	sensor.previous_speed = (planar+forward*gain).length()

func _launch(dt: float) -> void:
	var space := get_world_3d().direct_space_state
	var sensor := car.flight
	var ski := car.handling!=null and sensor.grid!=null and level.ski_lip.is_finite()
	for i in level.lips.size()+int(ski):
		var shortcut := i==level.lips.size()
		var offset := car.position-(level.ski_lip if shortcut else level.lips[i])
		var planar := car.linear_velocity.slide(Vector3.UP)
		if offset.length_squared()>196 or absf(offset.y-car.height)>4:
			continue
		var across := level.ski_direction if shortcut else (level.landings[i]-level.lips[i]).slide(Vector3.UP).normalized()
		if shortcut and sensor.ramp!=i and not sensor.codes.has(19):
			continue
		if planar.dot(across)<=0:
			continue
		var floor_point := car.position-Vector3.UP*car.height
		var remainder := 0.0
		if car.handling:
			planar /= TRAVEL
			if sensor.ramp!=i:
				if car.contacts<2 or offset.dot(across)>1:
					continue
				upper_deck = false
			if not sensor.grid and not upper_deck and not level.contact_ids.is_empty():
				var ray := PhysicsRayQueryParameters3D.create(floor_point+Vector3.UP,floor_point-Vector3.UP,Level.DECK)
				var deck := space.intersect_ray(ray)
				upper_deck = deck and deck.collider.get_meta("contact_code")==10
			# Entering the ramp's search radius must not restart the
			# 72 Hz probe clock. The previous position is one tick old.
			var prior_ticks := car.handling.phase*2-dt/STEP
			var prior_phase := maxf(0,prior_ticks-floorf(prior_ticks+1e-8))*STEP
			var continuing := sensor.ramp==i
			var old_grade := Vector2(sensor.pitch,sensor.bank)
			var ready := sensor.approach(space,i,floor_point,car.before_position-Vector3.UP*car.height,
					car.rotation.y,planar.length(),dt,car.handling.grade,prior_phase)
			sensor.ski_ramp = shortcut
			if not ready:
				if continuing and sensor.grid and dt<STEP and sensor.phase>1e-8 and sensor.phase<dt-1e-8 \
						and not car.rail_locked and car.handling.lock_angle==0 and planar.length()>1:
					_ramp_slope(old_grade,planar)
				return
			if sensor.grid:
				upper_deck = sensor.upper
			if absf(offset.dot(across))>7 or not upper_deck and not level.contact_ids.is_empty():
				sensor.reset(true)
				return
			drop = sensor.rate
			# Jolt may already have crossed the 72 Hz takeoff sample.
			# Use the same instant for all three axes and carry the rest
			# of the completed tick into the free arc.
			remainder = clampf(sensor.phase,0,dt)
			takeoff = car.position.lerp(car.before_position,remainder/dt)
			takeoff.y = sensor.bottom+car.height
			sensor.start(car.rotation.y,car.angular_velocity.y,sensor.pitch,sensor.bank)
			car.position = takeoff
		else:
			if absf(offset.dot(across))>3:
				continue
			var ray := PhysicsRayQueryParameters3D.create(floor_point+Vector3.UP*0.5,floor_point-Vector3.UP*0.5,1)
			if space.intersect_ray(ray):
				continue
			var behind := planar.normalized()*1.25
			ray.from -= behind
			ray.to -= behind
			var ramp := space.intersect_ray(ray)
			if ramp.is_empty() or ramp.normal.y<0.45:
				continue
			var normal: Vector3 = ramp.normal
			drop = Flight.limit(planar.dot(normal)/normal.y*STEP*TRAVEL/UNIT,planar.length()*3.6)
			upper_deck = level.deck_at(ramp.position)==10
			takeoff = car.position
			sensor.start(car.rotation.y,0,0,0)
		_depart(Flight.CREST if shortcut else i,planar)
		if remainder>0:
			_fly(remainder)
		return
	if sensor.ramp>=0:
		sensor.reset(true)
	if not car.handling or car.contacts<2:
		return
	var heading := car.rotation.y
	var spin := car.angular_velocity.y
	var remainder := 0.0
	var lifted := false
	if dt<=STEP:
		# The suspension has integrated the step. Release only once its
		# horizontal motion has reached the same tyre sample boundary.
		var progress := car.handling.road_phase
		lifted = progress>=1-1e-8 and sensor.hill_lift()>Flight.CLEARANCE
		remainder = clampf((progress-1)*STEP,0,dt)
	else:
		var offset := Vector3.UP*car.height
		lifted = sensor.crest(car.before_position-offset,car.position-offset,heading-spin*dt,heading,absf(car.classic_speed())*3.6,dt)
	if lifted:
		upper_deck = false
		drop = sensor.hill_rate
		takeoff = car.position.lerp(car.before_position,remainder/dt)
		takeoff.y = sensor.hill_y+car.height
		var grade := car.handling.grade
		var planar := car.linear_velocity.slide(Vector3.UP)/TRAVEL
		var yaw := heading-spin*remainder
		if remainder>1e-8 and car.boundary_motion.is_finite() and car.get_contact_count()==0:
			# Tyre forces end at takeoff, even midway through a Jolt tick.
			yaw = car.boundary_yaw
			spin = car.boundary_motion.y
			planar = car.boundary_motion.slide(Vector3.UP)
		sensor.start(yaw,spin,grade.x,grade.y,true)
		car.position = takeoff
		_depart(Flight.CREST,planar)
		if remainder>0:
			_fly(remainder)

func _depart(index_at_lip: int, planar: Vector3) -> void:
	jump = index_at_lip
	flight_velocity = planar
	flight_path = Vector3.ZERO
	flight_hits = 0
	elapsed_time = 0
	car.freeze = true
	car.contacts = 0
	# Keep the last supported section. The race counts marked ramps only.
	if jump==Flight.CREST:
		crash_sector = level.sector_at(last_contact if last_contact.is_finite() else takeoff)
	else:
		crash_sector = free_line.ramp_sector(jump)
		car.systems.jumps += 1
		hud.info = "Sprung!"

# Sweep along the path as well as downwards. A vertical probe alone
# misses a steep cliff when the car has already crossed its face.
func _flight_contact(start: Vector3, end: Vector3) -> void:
	if level.contact_ids.is_empty():
		return
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(start,end,Level.ROCK|Level.CROSSING)
	var hit := space.intersect_ray(ray)
	if not hit:
		return
	var code: int = hit.collider.get_meta("contact_code")
	var normal: Vector3 = hit.normal
	# The top of the takeoff face can protrude through the road mesh.
	if car.handling and upper_deck and code==110 and end.y>start.y and flight_path.length()<absf(car.wheels[2].position.z):
		return
	if code==110 and upper_deck and car.handling and car.flight.ground_before_wall(drop,elapsed_time):
		return
	if code==131 and upper_deck and car.handling and car.flight.over_water:
		return
	if absf(normal.y)<0.70 and code!=131:
		if code==110 and upper_deck and car.handling and end.y<start.y \
				and Flight.clears_lip(level,end,car.global_basis,car.wheels[0].position.z,flight_velocity.length()*3.6):
			return
		if code==110:
			car.position = hit.position+Vector3.UP*car.height
			_missed("Am Felsen abgestürzt")
			return
		var side := normal.slide(Vector3.UP).normalized()
		var speed := -flight_velocity.dot(side)
		if speed<=0:
			return
		# Preserve motion along the face and deflect away from it. Keep
		# the vertical trajectory and its elapsed time through the impact.
		var change := side*speed*1.08
		flight_velocity += change
		var correction: Vector3 = side*(0.05+(hit.position-end).dot(side))
		car.position += correction
		flight_path += correction
		flight_hits += 1
	elif code in [110,131] and end.y<start.y:
		# A sloping bank can pass below the centre before the road
		# probes reach it. Keep the steep wall sweep above active.
		if code==110 and car.handling and upper_deck and car.flight.crossing_point.is_finite():
			return
		if code==131:
			car.position = hit.position+Vector3.UP*car.height
			_missed("Ins Wasser gefallen",true)
		else:
			_missed("Am Felsen abgestürzt")

func _missed(reason: String, water := false) -> void:
	car.systems.wreck(reason,water)
	jump = -1

func _missed_crossing() -> void:
	var sensor := car.flight
	if sensor.over_water:
		_missed("Ins Wasser gefallen",true)
	elif sensor.codes[0]>=20 and sensor.codes[0]<30:
		_missed("Sprung verfehlt")
	else:
		_missed("Am Felsen abgestürzt")

func _fly(dt: float) -> void:
	# A wall impulse changes the velocity at the original 72 Hz sample.
	# Travel the remainder of this Godot frame with the new velocity.
	var end := elapsed_time+dt
	while jump>=0 and end-elapsed_time>1e-8:
		_advance_flight(Flight.substep(elapsed_time,end))
	if jump<0 and flipping:
		flipping = false
		tornado = null
		car.flight.somersault = false

func _advance_flight(dt: float) -> void:
	var previous := car.position-Vector3.UP*car.height
	var start_time := elapsed_time
	if car.handling:
		car.flight.sample_landing(previous,flight_velocity,start_time,drop)
	elapsed_time += dt
	var steps := elapsed_time/STEP
	var fall := Flight.fall(drop,steps)
	var vertical := -(drop+GRAVITY*steps)*UNIT/STEP
	car.flight.rate = drop+GRAVITY*steps
	var yaw := car.flight.yaw
	if car.handling or flipping:
		flight_path += car.flight.travel(flight_velocity,start_time,elapsed_time)
		yaw += car.flight.spin*elapsed_time
		car.rotation = Vector3(-car.flight.nose_at(steps),yaw,-car.flight.bank)
	else:
		flight_path += flight_velocity*TRAVEL*dt
		car.rotation = Vector3(clampf(atan2(vertical,flight_velocity.length()),-0.45,0.45),yaw,0)
	car.position = takeoff+flight_path-Vector3.UP*fall
	if car.handling and upper_deck:
		var stop := car.flight.crossing_stop(drop,steps,car.position.y-car.height)
		if stop.is_finite():
			car.position = stop+Vector3.UP*car.height
			camera.ground_y = stop.y
			if absf(steps-roundf(steps))<=1e-8:
				_missed_crossing()
			return
	camera.ground_y = car.position.y-car.height
	_flight_contact(previous,car.position-Vector3.UP*car.height)
	if jump<0:
		return
	var bottom := car.position-Vector3.UP*car.height
	# Most Autobahnland jumps are ordinary road crests. They have
	# their own side guides but no upper-deck landing penalties.
	if jump==Flight.CREST or (car.handling and (upper_deck or index==Level.GERMANY)):
		var hit := car.flight.hill_rail(level,previous,bottom,flight_velocity,elapsed_time,car.mass,dt) if jump==Flight.CREST \
				else car.flight.landing_rail(level,jump,previous,bottom,flight_velocity,elapsed_time,car.mass,dt,vertical>0)
		if hit:
			flight_velocity = hit.velocity/TRAVEL
			yaw = car.flight.yaw+car.flight.spin*elapsed_time
			flight_path -= hit.normal*hit.SEPARATION
			car.position -= hit.normal*hit.SEPARATION
			if jump==Flight.CREST or index==Level.GERMANY:
				bottom = car.position-Vector3.UP*car.height
			rail_sound(car.position,hit.closing)
			flight_hits += 1
	if car.handling and upper_deck:
		var space := get_world_3d().direct_space_state
		if vertical>0:
			return
		# Evaluate contact at the last 72 Hz sample within this frame.
		var tick := floori(steps+1e-8)
		var at := previous.lerp(bottom,clampf((tick*STEP-start_time)/dt,0,1))
		var landing_y := level.ski_lip.y if jump==Flight.CREST else level.landings[jump].y
		if car.flight.missed_landing(space,at,yaw,flight_velocity.length(),tick,drop+GRAVITY*tick,landing_y):
			var crossing := car.flight.crossing_point
			if crossing.is_finite():
				car.position = crossing+Vector3.UP*car.height
				_missed_crossing()
			else:
				_missed("Am Felsen abgestürzt")
			return
	var road := car.flight.landing_road(get_world_3d().direct_space_state,previous,bottom,elapsed_time)
	var caught := jump==Flight.CREST and car.handling and car.flight.uphill_contact(bottom.y,elapsed_time)
	if (vertical<=0 or caught) and road and (
			not car.handling or level.deck_at(road.position)==20 or
			Flight.supported(get_world_3d().direct_space_state,road.position,yaw,car.wheels)):
		# A lower road (20..29) is drivable from below. Falling onto it
		# from the upper ramp triggers the original landing check.
		if upper_deck and level.deck_at(road.position)==20:
			_missed("Sprung verfehlt")
			return
		if upper_deck and car.handling and car.flight.rear_on_rock() and is_finite(car.flight.ground):
			if road.position.y-bottom.y>STEP_UP:
				_missed("Am Felsen abgestürzt")
			return
		var normal: Vector3 = road.normal
		car.position = road.position
		car.global_basis = Flight.landing_basis(yaw,normal)
		car.position.y += car.height if car.handling and car.flight.landed_on_grid else car.height/normal.y
		car.freeze = false
		car.linear_velocity = flight_velocity*(TRAVEL if car.handling else 1.0)
		if car.handling:
			var nose := NAN if flipping else car.flight.nose_at(steps)
			car.flight.touchdown(car.position.y,drop+GRAVITY*steps,nose,car.flight.landed_on_grid)
			car.handling.road_phase = 1.0
			if is_finite(nose):
				car.handling.grade = Vector2(nose,car.flight.bank)
			car.linear_velocity.y = -car.flight.bounce_rate*UNIT/STEP
		else:
			# The regular suspension already supplies its own rebound.
			car.linear_velocity.y = -flight_velocity.dot(normal)/normal.y
		car.angular_velocity = Vector3.UP*car.flight.spin
		car.reset_wheels(flight_velocity.length())
		if jump!=Flight.CREST:
			car.systems.landings += 1
		if fx and car.handling:
			fx.landing(Vector3.ZERO,car.flight.bounce_rate)
		crash_sector = -1
		last_contact = road.position
		jump = -1
		hud.info = ""
		air = 0
	elif elapsed_time>=1.4 and vertical<0:
		# The road can descend beyond the far marker. Finish the arc
		# over that road instead of handing it to the suspension midair.
		if car.handling and car.flight.road_below(get_world_3d().direct_space_state,bottom,elapsed_time):
			return
		# Continue as an ordinary fall, including the road probes in _fell.
		car.freeze = false
		car.linear_velocity = flight_velocity*(TRAVEL if car.handling else 1.0)+Vector3.UP*vertical
		car.angular_velocity = Vector3.UP*car.flight.spin
		air = elapsed_time
		jump = -1
		hud.info = ""

func _strike(funnel: Moving = null) -> void:
	tornado = funnel
	if not funnel:
		trails.explosions.strike(car.position-Vector3.UP*car.height)
	if fx and funnel:
		fx.hazard_sound(Vector3.ZERO,302)
	var grade := car.handling.grade if car.handling else Vector2(-car.rotation.x,-car.rotation.z)
	car.flight.strike(car.rotation.y,car.angular_velocity.y,grade,trails.explosions.collision_random if tornado else null)
	drop = car.flight.rate
	takeoff = car.position
	upper_deck = false
	flipping = true
	hud.info = "Wirbelsturm!" if tornado else ("Blitztreffer!" if weather.bolt else "Geysir!")
	_depart(Flight.CREST,car.linear_velocity.slide(Vector3.UP)/(TRAVEL if car.handling else 1.0))

func _avalanche(actor: Moving) -> void:
	snow = actor
	if fx:
		fx.hazard_sound(Vector3.ZERO,actor.kind)
	snow_start = car.transform
	stunt_yaw = car.rotation.y
	stunt_time = 0
	hud.info = "Lawine!"
	car.systems.interrupt_boost()
	car.linear_velocity = Vector3.ZERO
	car.angular_velocity = Vector3.ZERO
	car.freeze = true

func _carry(dt: float) -> void:
	stunt_time += dt
	car.transform = snow.avalanche_pose(snow_start,stunt_time)
	camera.ground_y = car.position.y-car.height
	if stunt_time>=Moving.AVALANCHE_TIME-1e-8:
		snow = null
		car.systems.wreck("Von der Lawine erfasst")

# A frozen vehicle is excluded from pairwise impacts. Keep the last
# road slot for recovery while its body is carried across the guardrail.
func _obstacle_step(dt: float) -> bool:
	if reaction.action==GermanyReaction.SLOW:
		car.linear_velocity *= Vector3(GermanyReaction.SLOW_FACTOR,1,GermanyReaction.SLOW_FACTOR)
	elif reaction.action==GermanyReaction.FLAT:
		car.squash()
	elif reaction.action==GermanyReaction.EXPLODE:
		car.systems.wreck("Vom Gülletraktor erfasst" if reaction.obstacle==10 else "Vom Holzlader erfasst")
	elif reaction.active():
		if reaction.elapsed==0:
			trails.interrupt()
			car.systems.interrupt_boost()
			car.linear_velocity = Vector3.ZERO
			car.angular_velocity = Vector3.ZERO
			car.freeze = true
		car.transform = reaction.advance(dt,level)
		if not reaction.finished():
			return true
		if reaction.action==GermanyReaction.PUSH:
			car.systems.wreck("Von der Strecke geschoben")
		else:
			# Resume facing backwards. Discard tyre samples from before
			# the turn so they don't inject the old steering impulse.
			car.flight.reset(true)
			var ground := car.position-Vector3.UP*car.height
			car.flight.steering_slot = roundi(level.surface_grid.contact(ground,level.reflected,true).z)
			car.handling.reset()
			car.reset_wheels(0)
			car.before_position = car.position
			car.freeze = false
			reaction.clear()
			return true
	reaction.clear()
	return false

# Wheel rays can point sideways after hitting a rail. Check the actual SRF
# collision surfaces below the chassis before treating lost contact as a fall.
func _fell(dt: float) -> bool:
	# A car leaving an unmarked cliff stays under suspension physics.
	# Sweep its last step before the delayed off-course recovery can
	# carry it through the rock or find another road underneath.
	if air>0 and car.linear_velocity.y<=0 and car.flight.ramp<0 and not level.contact_ids.is_empty():
		var base := Vector3.UP*car.height
		var at := car.position-base
		var prior := car.before_position-base
		if prior.distance_to(at)<car.linear_velocity.length()*dt+0.6 and prior!=at:
			var face := get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(prior,at,Level.CROSSING))
			if face:
				var water: bool = face.collider.get_meta("contact_code")==131
				var hit: Vector3 = face.position
				if water and level.harbour:
					hit = level.harbour.impact(hit)
				car.position = hit+base
				car.systems.wreck("Ins Wasser gefallen" if water else "Am Felsen abgestürzt",water)
				return true
	tipped = tipped+dt if car.global_basis.y.y < 0.35 else 0.0
	if air < 1.4 and tipped < 0.3:
		return false
	var space := get_world_3d().direct_space_state
	var probes := [car.position]
	for wheel in car.wheels:
		probes.append(wheel.global_position)
	for point: Vector3 in probes:
		var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.45,point-Vector3.UP*32,1)
		var road := space.intersect_ray(ray)
		if road.is_empty():
			continue
		# A long jump can still land. Only right a car close to the pavement.
		if car.position.y-road.position.y < 2.8 and (tipped >= 0.3 or car.linear_velocity.length() < 1):
			var yaw := level.nearest_frame(road.position).basis.get_euler().y
			place_on_road(road.position,road.normal,yaw,0,0.18)
			car.systems.shield_until = car.systems.tick+72
			tipped = 0
			air = 0
		return false
	return air >= 1.4 and car.linear_velocity.y <= 0

func _camera_step(dt: float) -> void:
	if model<3 or inspect_car or overview or (race.state not in [Competition.FREE,Competition.GRID,Competition.RUNNING] and not race.show_finish() and not race.celebration()):
		return
	var contact := last_contact
	var nose := car.flight.pitch
	var kmh := absf(car.classic_speed())*3.6
	var yaw := car.rotation.y
	if jump>=0:
		kmh = flight_velocity.length()*3.6/Car.Handling.TRAVEL
		nose = camera.last_pitch if car.flight.somersault else -car.rotation.x
		yaw = car.flight.yaw+car.flight.spin*elapsed_time
	elif returning:
		kmh = 0
		nose = 0
		if returning.placed():
			contact = returning.road.origin
	elif snow:
		yaw = stunt_yaw
		nose = 0
	if not contact.is_finite():
		contact = restored_at
	camera.advance(dt,level,contact,yaw,car.position.y-car.height,nose,kmh,race.state==Competition.GRID,returning!=null)
	if race.state!=Competition.GRID and not level.sign_codes.is_empty():
		signs.advance(dt,level,camera.sector,yaw,camera,car.flight.rear_contacts)

func _rev(dt: float) -> void:
	if not car.handling or returning or overview or inspect_car or not car.visible:
		return
	if race.state not in [Competition.GRID,Competition.RUNNING,Competition.FREE]:
		return
	var gas := Input.get_action_strength("accelerate")
	var brake := Input.get_action_strength("brake")
	var grid := race.state==Competition.GRID
	if grid:
		grid_boost = Input.is_action_pressed("boost")
	if preferences:
		if grid:
			var frame := Frame.new(0,0)
			grid_boost = preferences.control(frame,car,seat==0)
			gas = frame.gas
			brake = frame.brake
		else:
			brake = preferences.braking(seat==0)
			gas = preferences.throttle(seat==0,brake)
	elif seat:
		if grid:
			grid_boost = Input.is_physical_key_pressed(KEY_E if seat==1 else KEY_SHIFT)
		gas = float(Input.is_physical_key_pressed(KEY_W if seat==1 else KEY_UP))
		brake = float(Input.is_physical_key_pressed(KEY_S if seat==1 else KEY_DOWN))
	var throttle := brake if car.reversing and not car.handling.manual else gas
	if grid and car.handling.engine_phase+dt*Car.Handling.Turbo.RATE>=1-1e-8:
		car.systems.classic_turbo.countdown(grid_boost)
		var previous := car.selected_gear()
		car.select_classic(gas,brake)
		if fx and previous!=car.selected_gear():
			fx.gear_change()
	var speed := flight_velocity.length() if jump>=0 else car.classic_speed()
	var free := race.state==Competition.GRID or jump>=0 or flipping
	car.handling.rev(dt,speed,throttle,free,car.skidding and not free,car.reversing)

# Physics uses compressed map heights, but the road shader restores
# the vertical scale. Keep the tyres aligned while the body settles.
# Leave the wheel rays, original pitch, contact box and flight arc alone.
func _seat_model(dt := 0.0) -> void:
	var pose := Transform3D.IDENTITY
	var tilt := Transform3D.IDENTITY
	if not (overview or returning or snow or flipping or car.flattened() or car.flight.somersault):
		var base := car.position-Vector3.UP*car.height
		var lift := car.flight.ride_lift(car.handling.road_phase)
		if jump==Flight.CREST and is_finite(car.flight.landing_mean):
			lift = maxf(0,base.y-car.flight.landing_mean)
		var treads: PackedVector3Array = car.get_meta("tread_points")
		pose = camera.sprung_alignment(level,base,car.basis,lift,treads,car.handling.tyre_grade,car,dt)
		pose.origin += (pose.basis.y-car.basis.transposed().y)*car.height
		tilt = camera.shell_pose(car.basis*pose.basis,car.handling.shell_grade,treads,car.shell)
	elif car.has_meta("suspension"):
		car.remove_meta("suspension")
	_model_pose(pose,tilt)

func _model_pose(pose: Transform3D, tilt := Transform3D.IDENTITY) -> void:
	var flat := car.flattened()
	var base := (model-3)*5
	var mount := fleet.visual_mount(base)
	mount.y = _shell_height(flat)
	var size := shell_scale*Squash.SCALE if flat else shell_scale
	car.shell.transform = pose*Transform3D(tilt.basis*Basis.from_scale(size),mount+tilt.origin)
	var roll := Fleet.Wheels.Roll.of(car)
	if roll:
		roll.sample(car.position,car.basis,car.visible and not returning and not inspect_car)
	for i in car.rims.size():
		var wheel := car.wheels[i]
		var hub := fleet.visual_mount(base+i+1)-Vector3.UP*car.height
		if flat:
			hub.x *= 1.5
		car.rims[i].transform = wheel.transform.affine_inverse()*pose*Transform3D(wheel.basis,hub)
		if roll:
			roll.apply(car.rims[i],hub,wheel.basis,i>=2 and rear_locked)

func _flat_model() -> void:
	var flat := car.flattened()
	car.shell.scale = shell_scale*Squash.SCALE if flat else shell_scale
	car.shell.position.y = _shell_height(flat)
	for i in car.rims.size():
		car.rims[i].position.x = car.wheels[i].position.x*0.5 if flat else 0.0
	if flat:
		trails.soot(car.position-Vector3.UP*car.height,car.systems.tick)
		hud.info = "Platt!   ·   Lenkung vertauscht"
	elif hud.info.begins_with("Platt!"):
		hud.info = ""

func _release() -> void:
	var s := car.systems
	if s.flattened_until<=0 or s.tick<s.flattened_until:
		return
	if race.field and race.field.covered(0,car):
		s.flattened_until = s.tick+1
		return
	s.flattened_until = 0
	if car.handling and car.contacts>=2 and not car.freeze:
		car.spring_time = 0
	pressed(car.position,true)

func _rail(dt: float) -> void:
	# The flight already checked barriers up to the landing point.
	if car.flight.landing_remainder>=0:
		dt = car.flight.landing_remainder
		car.flight.landing_remainder = -1
		if dt<=1e-8:
			return
	# The road probes use a world-vertical offset even on a banked road.
	var road := car.position-Vector3.UP*car.height
	var yaw := atan2(car.basis.z.x,car.basis.z.z)
	var velocity := car.linear_velocity
	var prior := car.before_position-Vector3.UP*car.height
	var spin := car.angular_velocity.y
	# Sample the incoming velocities at the same boundary as the
	# contact point. Never rewind a collision already resolved by Jolt.
	var late := car.flight.rail_phase+dt-Flight.STEP
	var incoming := velocity
	var rate := spin
	var acceleration := Vector3.ZERO
	if car.flight.grid and late>1e-8 and late<dt and car.get_contact_count()==0:
		if car.boundary_motion.is_finite():
			incoming = car.boundary_motion.slide(Vector3.UP)*TRAVEL+Vector3.UP*velocity.y
			rate = car.boundary_motion.y
			acceleration = (incoming-car.before_velocity).slide(Vector3.UP)/(dt-late)
		else:
			incoming = velocity.lerp(car.before_velocity,late/dt)
			rate = lerpf(spin,car.before_spin.y,late/dt)
	else:
		late = 0.0
	var hit := car.flight.guardrail(level,prior,road,yaw,car.mass,incoming,rate,dt,acceleration,car.spring_time)
	if hit:
		if late>0 and car.boundary_motion.is_finite():
			car.resume_after_rail(hit.velocity,hit.spin,late)
		else:
			car.position -= hit.normal*hit.SEPARATION
			var impulse := hit.velocity-incoming
			car.linear_velocity += impulse
			car.angular_velocity.y += hit.spin-rate
			if late>0:
				car.position += impulse*late
				car.rotate_y((hit.spin-rate)*late)
		car.systems.impact(level.get_instance_id(),hit.closing,car.basis.inverse()*-hit.normal)
		rail_sound(car.position,hit.closing)

func weather_slot() -> int:
	# 0x434520 reads the same signed section (+0x364) as the driving
	# logic. Keep the last confirmed pair while straddling a boundary.
	if car.flight.steering_slot!=Level.SurfaceGrid.NO_SLOT:
		return car.flight.steering_slot
	var probes := car.flight.road_slots
	if probes.size()==4 and probes[0]==probes[1]:
		return probes[0]
	return signs.current if signs.confirmed>=0 else Level.SurfaceGrid.NO_SLOT

func _coat(shell: MeshInstance3D, point: Vector3, grounded: bool, boost: bool, dt: float) -> void:
	mud_coat.advance(shell,point,grounded,dt)
	if trails.wake and trails.show_marks:
		var contact := mud_coat.layer_for(shell)
		trails.wake.tyres(contact.wet_points,contact.travel,level.clock,dt)
	ash_coat.advance(shell,point,grounded,dt)
	if snow_coat:
		snow_coat.advance(shell,point,boost,dt)
	var blades := shell.get_node_or_null("Wipers") as Fleet.Wipers
	if blades:
		var snow_load := snow_coat.cover(snow_coat.layer_for(shell).amount) if snow_coat else -1.0
		var ash := ash_coat.layer_for(shell)
		blades.advance(ash.road,snow_load,ash.amount,dt)

func _advance_coats(dt: float) -> void:
	if model>=3:
		var point := car.position-Vector3.UP*car.height
		var grounded := not flipping and not returning and MudCoat.has_road_contact(car.flight,jump,car.spring_time)
		_coat(car.shell,point,grounded,car.systems.boosting,dt)
	var field := race.field
	if field and field.course==level:
		for i in range(field.first_cpu,field.cars.size()):
			var rival := field.cars[i]
			var effect := field.effects[i]
			var grounded := not effect.returning and MudCoat.has_road_contact(effect.flight,effect.flight.jump,effect.spring_time)
			_coat(rival.get_child(0),rival.position,grounded,effect.turbo,dt)

func mirror_coats(source: MeshInstance3D, copy: MeshInstance3D) -> void:
	if attractions:
		attractions.wash.copy(source,copy)
	if mud_coat:
		mud_coat.mirror(source,copy)
		ash_coat.mirror(source,copy)
		Fleet.Wipers.mirror(source,copy)
	if snow_coat:
		snow_coat.mirror(source,copy)

# Weather and the animated textures keep their elapsed time at green.
# The separate POS clock controls only the motion of the placed meshes.
func _advance_course(dt: float, grid: bool) -> void:
	var slot := weather_slot()
	# 0x4177d2 runs all effects for this frame before 0x417830 advances
	# POS. Use the last completed sample even when rendering between two.
	var sample_time := weather.source_frame/Moving.FPS
	if grid:
		if race.state==Competition.RUNNING:
			race.grid_motion = sample_time
		level.clock = race.duration-race.countdown
	else:
		level.clock += dt
	if not seat:
		drivers.clear()
		storm_slots.clear()
		if car.visible:
			drivers.append(car.position)
			storm_slots.append(slot)
	var motion := race.motion_time()
	for actor in level.actors:
		if actor is Attractions:
			actor.prepare_view(self)
		actor.move(motion,dt,sample_time)
	# 0x43410e updates live fragments before 0x434224 emits exhaust
	# and 0x434232 visits the funnel. Use the same clock during the grid.
	var racing := race.state!=Competition.FREE and race.state!=Competition.GRID
	var pos_clock := race.time+race.finish_age if racing else level.clock
	var delay := race.field.grid_delay if race.field and race.state!=Competition.FREE else 0.0
	var next := weather.course_frame(level.clock,pos_clock,delay,race.grid_motion if racing else 0.0)
	if mud_coat and next!=weather.frame:
		_advance_coats(clampf((next-weather.frame)/Moving.FPS,0.0,0.25))
	if next<weather.frame or (weather.replicated and next-weather.frame>weather.mist.LONGEST):
		# Let Weather bound the work after a large network correction.
		weather.advance(car,next/Moving.FPS,storm_slots,motion,trails.show_smoke)
	for tick in range(weather.frame+1,next+1):
		var time := tick/Moving.FPS
		trails.explosions.advance(1.0/Moving.FPS,trails.show_smoke)
		weather.advance(car,time,storm_slots,sample_time,trails.show_smoke)
	if weather.replicated:
		slot = weather.precipitation.section
	elif race.field and race.focus>0 and race.focus<race.field.racers.size():
		slot = race.field.racers[race.focus].section
	weather.precipitation.advance(weather.frame,slot)
	if alpine_snow and not grid:
		var field := race.field if race.state!=Competition.FREE else null
		alpine_snow.advance(dt,drivers,field.duel_field if field and field.duel_field else field)
	var gear := car.selected_gear() if car.handling else (0 if car.reversing else (2 if hud.speed>=100 else 1))
	hud.panel.advance(dt,gear,car.systems.energy,car.systems.boosting)

func knockout(i: int, point: Vector3) -> void:
	if seat==1 and i==1:
		return # The second Drive owns that explosion.
	if i==0:
		if reaction:
			reaction.clear()
		flipping = false
		snow = null
		jump = -1
		returning = null
		point = car.position
		car.systems.explode(point)
		car.hide()
		car.freeze = true
		if fx:
			fx.explosions = car.systems.explosions
	trails.interrupt(i)
	trails.explosions.impact(point,false)
	if fx:
		fx.knockout_sound()

func _finish_course(dt: float) -> void:
	car.systems.tick += 1
	_advance_course(dt,false)
	trails.advance_tracks(dt)
	if race.moving_rivals():
		race.field.hazards(level,weather,trails,car.systems.tick)
	_spectator_step(dt)

func _spectator_step(dt: float) -> void:
	var i := race.focus
	if i>0:
		var rival := race.field.cars[i]
		var flight := race.field.effects[i].flight
		var yaw := flight.yaw+flight.spin*flight.elapsed if flight.somersault else atan2(rival.basis.z.x,rival.basis.z.z)
		if watched!=i:
			camera.reset(yaw)
		# 0x43cb00 and 0x43cc64 skip the camera pitch update during a flip.
		var nose := camera.last_pitch if flight.somersault else -rival.rotation.x
		camera.advance(dt,level,rival.position,yaw,rival.position.y,nose,
			absf(race.field.speed[i])*3.6,false,race.field.effects[i].returning!=null)
	watched = i

func _run_out(dt: float) -> void:
	var s := car.systems
	_finish_course(dt)
	if jump>=0:
		s.power(false,car.handling!=null,flight_velocity.length()*3.6)
		_physics_flight(dt)
		return
	if car.contacts>=2:
		last_contact = car.position-car.basis.y*car.height
	if car.handling:
		_rail(dt)
	var frame := Frame.new(s.tick,0)
	# Lock the wheels without engaging automatic reverse at low speed.
	var field := race.field
	frame.handbrake = field.finish_brake(0,race.finish_age)
	if rear_lights:
		rear_lights.pedal = frame.handbrake
	frame.gas = 0.0 if frame.handbrake else 1.0
	parade_distance = field.line.project(car.position,parade_distance)
	frame.steer = field.line.run_out_steer(car.transform,parade_distance,field.line.player_mask,
			car.classic_speed(),car.angular_velocity.y)
	if frame.handbrake and car.contacts>=2 and car.linear_velocity.length()<0.25 and not race.show_finish():
		car.linear_velocity = Vector3.ZERO
		car.angular_velocity = Vector3.ZERO
		race.stopped()
		if race.focus>0:
			_spectator_step(0.0)
		return
	if car.handling and car.visible and not returning:
		car.handling.auto_finish = true
		car.handling.rev(dt,car.classic_speed(),frame.gas,false,car.skidding,car.reversing)
	s.power(false,car.contacts>=2,car.linear_velocity.length()*3.6)
	frame.apply(car,dt)
	trails.sample(car,frame,footprint)

# 0x439ac9 hands the winner back to automatic control. Follow the
# imported route with the player's own car, separate from timed progress.
func begin_parade() -> void:
	if car.handling:
		car.handling.auto_finish = false
	parade_plan = Competition.Field.RoutePlan.new()
	parade_distance = race.field.line.project(car.position,race.field.progress[0])
	parade_driver = race.field.make_driver(fleet,race.field.models[0],race.skill)
	if parade_driver:
		# 0x414d5c starts loading profiles at slot one. Slot zero still
		# uses its own vehicle's steering multiplier (0x41413f).
		parade_driver.profile.fill(0)
	camera.reset(car.rotation.y)
	camera.ground_y = car.position.y-car.height
	if car.visible and jump<0 and not returning and not snow:
		car.freeze = false

func _parade_input(frame: Frame, dt: float) -> void:
	frame.handbrake = false
	if not parade_driver:
		_follow_route(frame)
		return
	var field := race.field
	var line := field.line
	var speed := car.flight.forward_speed(flight_velocity,elapsed_time) if jump>=0 else car.classic_speed()
	# 0x4234b7 updates the command only on the driver's 36 Hz slot.
	# Keep the normal player steering and gearbox between decisions.
	if field.decisions(dt) & 1:
		parade_distance = line.project(car.position,parade_distance)
		var section := line.steering_section(car.flight.steering_slot,parade_distance,line.player_mask)
		var motion := flight_velocity if jump>=0 else car.linear_velocity
		field.plan_bearings(parade_plan,section,parade_driver)
		field.aim_driver(0,parade_driver,car,race.skill,speed,motion)
		parade_driver.zone_command(field.speed_zone(level,section),speed)
		parade_driver.manoeuvre(section,speed,field.cars.size(),jump>=0,level.reflected)
	frame.steer = clampf(int(parade_driver.steering)*0.01,-1,1)
	frame.gas = parade_driver.throttle
	frame.brake = parade_driver.brake*0.01

func _follow_route(frame: Frame) -> void:
	# Older imports lack the sight gates and driver tables.
	var line := race.field.line
	if frame.tick%4==0:
		parade_distance = line.project(car.position,parade_distance)
	var speed := maxf(0,car.classic_speed())
	var ahead := line.move(parade_distance,clampf(speed*0.55,9,24),line.player_mask)
	var offset := line.at(ahead,line.player_mask)-car.position
	var angle := atan2(offset.dot(car.basis.x),offset.dot(-car.basis.z))
	var target := lerpf(36,12,clampf(absf(angle),0,1))
	frame.steer = clampf(angle*2.7+car.angular_velocity.y*0.4,-1,1)
	frame.gas = float(speed<target)
	frame.brake = float(speed>target+4)

func _physics_process(dt: float) -> void:
	if not car or (race.state==Competition.GRID and loading.waiting_for_grid):
		return
	rear_locked = false
	if rear_lights and race.state!=Competition.PAUSED:
		rear_lights.pedal = false
	_update_drive(dt)
	if car and car.handling and not inspect_car:
		var target := Vector2.INF
		if car.visible and not (overview or returning or snow or flipping or car.flattened() or car.flight.somersault):
			# On touchdown the suspension rays still report the last airborne
			# tick. The tyre samples already carry the bounded landing angle.
			var grounded := car.contacts>=2 or car.flight.landing_samples>0
			if jump>=0 or (not grounded and car.handling.shell_grade.is_finite()):
				target = Vector2(-car.rotation.x,-car.rotation.z)
			elif grounded and (car.handling.shell_grade.is_finite() or car.linear_velocity.slide(Vector3.UP).length_squared()>0.01):
				target = car.handling.grade
		car.handling.suspend(target,dt)
		_seat_model(dt)

# The time trial and free drive have no pairwise contact pass.
# Sample the player at the same 72 Hz boundaries as the race field.
func _prop_step(dt: float) -> Vector3:
	if not solo_body:
		return Vector3.INF
	if race.field:
		var field: Competition.Field = race.field.duel_field if race.field.duel_field else race.field
		if field.bodies.size()>1:
			return field.bodies[1 if seat==2 else 0].axle_step
	solo_phase += dt
	while solo_phase>=STEP-1e-9:
		solo_phase = maxf(0,solo_phase-STEP)
		solo_body.read_player(car,Vector3.INF,0,dt-solo_phase)
		solo_body.sample_axles()
	return solo_body.axle_step

func _update_drive(dt: float) -> void:
	if race.state!=Competition.RESULTS:
		watched = -1
	_camera_step(dt)
	_rev(dt)
	var grid := race.state==Competition.GRID
	if not race.step(dt):
		if grid:
			_advance_course(dt,true)
		elif race.results_view() or (race.state==Competition.RESULTS and (race.duel or race.mode==Competition.PURSUIT)):
			_finish_course(dt)
		return
	if race.state==Competition.RESULTS and not race.celebration():
		_run_out(dt)
		return
	var reset := not race.celebration() and Input.is_action_just_pressed("reset_vehicle")
	if seat:
		reset = has_meta("reset_requested")
		if reset:
			remove_meta("reset_requested")
	if reset and not snow and not flipping and car.visible:
		restore()
	if overview or inspect_car:
		return
	var s := car.systems
	s.tick += 1
	_release()
	_advance_course(dt,false)
	var vulnerable := car.visible and not returning and not flipping and not snow and s.tick >= s.shield_until \
			and not (reaction and reaction.active())
	trails.advance_tracks(dt)
	if vulnerable and jump<0 and weather.hit(car.transform.translated_local(Vector3.DOWN*car.height),footprint):
		weather.struck += 1
		_strike()
	var axle_step := _prop_step(dt)
	for actor in level.actors:
		if jump>=0 and not actor.rolling_rock:
			continue
		if (weather.enabled or actor.kind < 200) and vulnerable and not flipping and not snow and not s.wrecked and s.tick >= s.shield_until:
			if actor.contact(car,footprint,axle_step):
				if actor.rolling_rock:
					jump = -1
				elif actor.kind == 302:
					_strike(actor)
				elif actor.kind in [304,357] and actor.route.size() > 1:
					_avalanche(actor)
	if race.field and race.state==Competition.RUNNING:
		race.field.hazards(level,weather,trails,s.tick)
	if reaction and reaction.action!=GermanyReaction.NONE and _obstacle_step(dt):
		return
	if returning:
		if not returning.water and not returning.avalanche and not hud.panel.sheet:
			blast.show_at(0,s.tick-s.exploded_at,s.crash_position,camera.ground_y)
		_return_step(dt)
		return
	if flipping or snow or jump>=0 or s.wrecked or not car.visible:
		trails.interrupt()
	var buried := snow!=null
	if snow:
		_carry(dt)
		if snow:
			return
	_flat_model()
	if jump >= 0:
		_drive_flight(dt)
		return
	var grounded := car.contacts >= 2
	air = 0.0 if grounded else air+dt
	if grounded and car.visible and not s.wrecked:
		crash_sector = -1
		for wheel in car.wheels:
			if wheel.is_colliding() and wheel.get_collision_normal().y > 0.45:
				last_contact = wheel.get_collision_point()
				break
	if grounded and car.visible and s.tick % 12 == 0:
		var best := 18.0*18.0
		for i in level.points.size():
			var distance := car.position.distance_squared_to(level.points[i])
			if distance < best:
				best = distance
				safe = i
	if car.visible and (s.wrecked or _fell(dt)):
		hud.info = s.wreck_reason if s.wrecked else "Von der Strecke abgekommen"
		var water := s.wreck_water
		s.explode(car.position)
		car.hide()
		car.freeze = true
		returning = _return_path()
		returning.water = water
		if buried:
			returning.after_avalanche(stunt_time,snow_start.origin.y-car.height)
		else:
			returning.blast = trails.explosions.impact(returning.origin.origin,water)
		trails.interrupt()
		return
	if not car.visible:
		return
	var lost_support := not grounded and car.flight.landing_remainder<0
	if car.spring_time<0 and car.flight.bounce_time>=0 and (lost_support or car.flight.bounce_gap>Flight.CLEARANCE):
		# A hard landing can send the body above the crest threshold
		# again. Continue its existing arc without scoring another ramp.
		var sensor := car.flight
		upper_deck = false
		drop = sensor.bounce_rate+GRAVITY*sensor.bounce_time/STEP
		takeoff = car.position
		sensor.hill_ground = takeoff.y-car.height-sensor.bounce_gap
		var grade := Vector2(sensor.rebound_pitch(-car.rotation.x),-car.rotation.z)
		if grounded and sensor.landed_on_grid and not sensor.upper and car.handling:
			# As at the initial crest, retain the sampled tyre angles.
			# The centre triangle can flatten before the rear axle arrives.
			grade = car.handling.grade
		sensor.start(car.rotation.y,car.angular_velocity.y,grade.x,grade.y,true)
		_depart(Flight.CREST,car.linear_velocity.slide(Vector3.UP)/TRAVEL)
		_drive_flight(dt)
		return
	if car.spring_time<0 and car.flight.bounce_time<0 and (grounded or car.flight.ramp>=0):
		_launch(dt)
		if jump >= 0:
			_drive_flight(dt)
			return
	elif car.handling and car.flight.landing_remainder<0:
		car.flight.reset_hill()
	if car.handling and not car.freeze:
		_rail(dt)
	var frame := _drive_input(dt,grounded)
	trails.sample(car,frame,footprint)

# The takeoff probes use the movement completed by the preceding Jolt
# tick. Once frozen, the car must travel the next tick in flight.
func _drive_flight(dt: float) -> void:
	# Motor and turbo keep their 36 Hz clock even during a strike.
	var frame: Frame
	if car.handling:
		frame = _drive_input(dt,false)
	_physics_flight(dt,frame)

func _physics_flight(dt: float, frame: Frame = null) -> void:
	var end := elapsed_time+dt
	_fly(dt)
	trails.sample_nitro(car,footprint,flight_velocity*TRAVEL)
	if jump<0 and car.handling and not car.freeze and air==0 and not car.systems.wrecked:
		var locked := frame!=null and (frame.handbrake or (frame.brake>0.5 and not car.reversing))
		car.finish_landing(dt,maxf(0,end-elapsed_time),locked)

func _drive_input(dt: float, grounded: bool) -> Frame:
	var s := car.systems
	var frame := Frame.new(s.tick,0)
	frame.gas = Input.get_action_strength("accelerate")
	frame.brake = Input.get_action_strength("brake")
	frame.steer = Input.get_axis("steer_left","steer_right")
	frame.handbrake = Input.is_action_pressed("handbrake")
	var boost := Input.is_action_pressed("boost")
	if race.celebration():
		_parade_input(frame,dt)
		if car.handling:
			car.handling.manual = false
			var free := jump>=0 or flipping
			var speed := flight_velocity.length() if jump>=0 else car.classic_speed()
			car.handling.rev(dt,speed,frame.brake if car.reversing else frame.gas,
					free,car.skidding and not free,car.reversing)
		boost = false
	elif preferences:
		boost = preferences.control(frame,car,seat==0)
	elif seat:
		var first := seat==1
		frame.gas = float(Input.is_physical_key_pressed(KEY_W if first else KEY_UP))
		frame.brake = float(Input.is_physical_key_pressed(KEY_S if first else KEY_DOWN))
		frame.steer = float(Input.is_physical_key_pressed(KEY_D if first else KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A if first else KEY_LEFT))
		frame.handbrake = Input.is_physical_key_pressed(KEY_SPACE if first else KEY_PERIOD)
		boost = Input.is_physical_key_pressed(KEY_E if first else KEY_SHIFT)
	# 0x441695. Only a fresh press in the first quarter second
	# after green gets the special launch. Holding early fires normally.
	var starting := race.state==Competition.RUNNING and race.time<Systems.Turbo.START_WINDOW-1e-8
	var phase := car.handling.phase if car.handling else -1.0
	var supported := car.flight.ramp>=0 and (car.flight.shortened or car.flight.released)
	var running := grounded or (car.handling!=null and (starting or supported or jump>=0))
	s.power(boost,running,car.linear_velocity.length()*3.6,
			phase,starting and not grid_boost)
	grid_boost = false
	var previous := car.selected_gear()
	if jump>=0:
		car.flight_input(dt,flight_velocity,elapsed_time,frame.gas,frame.brake,
				s.steering_for(frame.steer),frame.handbrake)
	else:
		if index==Level.GERMANY and grounded:
			var chute := Germany.chute(level,car.flight.steering_slot)
			if chute!=Vector3.ZERO:
				frame.steer *= Germany.CHUTE_STEER
				car.linear_velocity = Germany.slide(car.linear_velocity,chute,dt)
		frame.apply(car,dt)
	if rear_lights and car.handling:
		rear_locked = frame.handbrake
		rear_lights.input(frame,car.reversing,car.handling.manual,car.automatic_brake)
	if fx and car.handling and previous!=car.selected_gear() and not race.celebration():
		fx.gear_change()
	return frame

# Keep the road probe and window occlusion in map coordinates. Only
# the last component of the bounds carries the rendered base height.
func _shadow(pose: Transform3D, box: AABB, vehicle: Node3D, planes: Array[Plane] = []) -> void:
	var axis := Vector2(pose.basis.z.x,pose.basis.z.z).normalized()
	if axis==Vector2.ZERO:
		axis = Vector2(-pose.basis.x.z,pose.basis.x.x).normalized()
	var offset := box.get_center()
	var center := Vector2(pose.origin.x,pose.origin.z)+axis*offset.z+Vector2(axis.y,-axis.x)*offset.x
	var y := pose.origin.y
	if level.surface_grid:
		var hit := level.surface_grid.contact(Vector3(center.x,y,center.y),level.reflected,true)
		if not is_finite(hit.y) or hit.x<0 or hit.x>=40 or hit.y>y+1.0:
			return
		y = hit.y
	var height := 0.0
	if day_shadows and not overview:
		height = (camera.terrain*pose.origin).y
		if not planes.is_empty():
			var ground := camera.terrain*Vector3(center.x,y,center.y)
			if not VehicleShadows.reaches_view(planes,ground,height-ground.y):
				return
		day_shadows.project(shadow_axes.size(),vehicle,Vector3(center.x,height,center.y))
	shadow_axes.append(Vector4(center.x,center.y,axis.x,axis.y))
	shadow_bounds.append(Vector4(box.size.z*0.5,box.size.x*0.5,y,height))

func _rival_position(field: Competition.Field, i: int, fraction: float) -> Vector3:
	# In a duel, both views must sample the second human and their
	# shadow at the same instant, even between two physics updates.
	if day_shadows and i<field.first_cpu:
		return field.cars[i].get_global_transform_interpolated().origin
	return field.display_position(i,fraction)

func _ground_effects(pose: Transform3D, fraction: float, opponent: Node3D = null,
		copies: Array[Node3D] = []) -> void:
	shadow_axes.clear()
	shadow_bounds.clear()
	if car.visible and not returning:
		_shadow(pose.translated(Vector3.DOWN*car.height),footprint,car)
	var field := race.field
	if field and field.course==level:
		var planes: Array[Plane] = []
		if day_shadows and not overview and race.state==Competition.RUNNING:
			planes = camera.get_frustum()
		if opponent:
			field = field.duel_field
			if opponent.visible and not other_return:
				_shadow(opponent.get_global_transform_interpolated(),field.bodies[0].bounds,opponent,planes)
		for i in range(field.first_cpu if opponent else 1,mini(field.cars.size(),MAX_SHADOWS)):
			var source := copies[i-field.first_cpu] if opponent else field.cars[i]
			if not source.visible:
				continue
			if day_shadows and (other_return if i<field.first_cpu else field.effects[i].returning):
				continue
			var other := source.get_global_transform_interpolated()
			other.origin = _rival_position(field,i,fraction)
			_shadow(other,field.bodies[i].bounds,source,planes)
	if day_shadows:
		day_shadows.finish()
	level.paint.set_shader_parameter("shadow_count",shadow_axes.size())
	if not shadow_axes.is_empty():
		shadow_axes.resize(MAX_SHADOWS)
		shadow_bounds.resize(MAX_SHADOWS)
		level.paint.set_shader_parameter("shadow_axes",shadow_axes)
		level.paint.set_shader_parameter("shadow_bounds",shadow_bounds)
	if weather.bolt and trails.masks:
		var marks := weather.marks.duplicate()
		level.paint.set_shader_parameter("mark_count",marks.size())
		if not marks.is_empty():
			marks.resize(Weather.MAX_MARKS)
			level.paint.set_shader_parameter("marks",marks)

func course_tint() -> Color:
	var storm := weather.tint(canada_lights!=null)
	if rear_lights:
		if rear_lights.night:
			# Ambient road lighting is applied before the weather overlay.
			return Color("08153533").blend(variants.extras.filter).blend(storm)
		if variants.extras.time_of_day=="night":
			return variants.extras.filter.blend(storm)
	if variants.extras and variants.extras.tint.a>0:
		return variants.extras.tint.blend(storm)
	return storm

func rear_state() -> int:
	if not rear_lights or not car.visible or returning or snow or (flipping and not rear_lights.night) or inspect_car \
			or race.state==Competition.MENU or (race.state==Competition.GRID and not rear_lights.night):
		return RearLights.OFF
	return rear_lights.player(car.reversing)

func airborne_lights() -> bool:
	return RearLights.uses_air_beams(car.flight,jump,car.spring_time)

func _start_glow() -> void:
	var active := race.state==Competition.GRID or race.state==Competition.RUNNING
	start_glow.visible = active and race.light in [1,2,3]
	if not start_glow.visible:
		return
	var glow := start_glow.material as ShaderMaterial
	# Derive the pulse from the race clock, including replicated LAN starts.
	var age := race.time if race.light==3 else race.duration*(3-race.light)/4.0-race.countdown
	var power := 0.19 if rear_lights.night else 0.14
	power *= 1.0-0.42*smoothstep(0.0,0.48,age)
	if race.light==3:
		power *= 1.0-smoothstep(0.22,50.0/36.0,age)
	glow.set_shader_parameter("strength",power)
	glow.set_shader_parameter("stage",race.light)
	glow.set_shader_parameter("duel",race.duel and not race.network)

func _show_ideal_line(debug: bool, view: Transform3D) -> void:
	if not debug or inspect_car or not car.handling or not level.surface_grid or free_line.main_gates.is_empty():
		if debug_line:
			debug_line.hide()
		return
	if not debug_line:
		debug_line = DebugLine.new()
		level.add_child(debug_line)
	var i := race.focus
	if i>0 and race.field and i>=race.field.first_cpu and race.field.effects[i].driver:
		var effect := race.field.effects[i]
		debug_line.present(level,free_line,fleet,race.field.models[i],effect.driver.motor,
				effect.flight.steering_slot,effect.mask,view)
	else:
		debug_line.present(level,free_line,fleet,model-3,car.handling,car.flight.steering_slot,0,view)

func _process(dt: float) -> void:
	var debug: bool = OS.is_debug_build() and preferences!=null and preferences.values.debug_rails==1 and race.state!=Competition.MENU
	if OS.is_debug_build() and track_environment:
		# Only uncovered pixels change, even on mirrored tracks and during jumps.
		var backdrop := GAP_BACKGROUND if debug else horizon
		if track_environment.background_color!=backdrop:
			track_environment.background_color = backdrop
	if start_glow:
		_start_glow()
	if not car:
		return
	var paused := race.state==Competition.PAUSED
	var board := hud.panel.board
	board.pause_row = race.pause_row if paused and not race.duel else -1
	board.pause_retries = race.retries if race.mode==Competition.CUP else -1
	board.confirming = race.confirming
	board.random_cd = race.random_cd
	if fx and paused!=paused_audio:
		paused_audio = paused
		weather.precipitation.mix(fx.muted or seat==2,paused)
		for voice in fx.get_children():
			if voice is AudioStreamPlayer or voice is AudioStreamPlayer3D:
				voice.stream_paused = paused
	if paused and frame_ready:
		# Keep the last racing frame including speed, position, signs and camera.
		hud.panel.queue_redraw()
		return
	# The pause key can arrive before the first frame of a new grid.
	frame_ready = true
	if rear_lights:
		rear_lights.show_on(car.shell,model-3,rear_state(),airborne_lights())
	if rival_lights:
		var field := race.field
		if field and field.course==level:
			for i in range(field.first_cpu,field.cars.size()):
				rival_lights.show_rival(field.cars[i],field,i,race.state==Competition.GRID)
	var render_fraction := Engine.get_physics_interpolation_fraction()
	var fraction := render_fraction if race.state==Competition.RUNNING or race.focus>0 else 1.0
	var weather_position := car.position-Vector3.UP*car.height
	var finish_view := race.finish_view()
	if inspect_car:
		orbit += dt*0.42
		var distance := 9.0 if model >= 3 and (car.shell as MeshInstance3D).mesh.get_aabb().size.z > 5 else 6.7
		var target := car.position+Vector3.UP*0.36
		if car.handling:
			var center := footprint.get_center()
			center.y = footprint.size.y*0.5-car.height
			target = car.transform*center
			distance = maxf(distance,footprint.size.length()*1.55)
		camera.position = target+Vector3(0,0.56,-1).rotated(Vector3.UP,car.rotation.y+orbit)*distance
		camera.look_at(target)
		camera.fov = 43
	elif finish_view:
		var ground := car.get_global_transform_interpolated().origin.y-car.height
		camera.finish_line(race.finish_grid,level.route[-1],ground,race.finish_age)
	elif race.focus>0:
		# Physics and the player's mesh keep their original height. Use the
		# same projection for the camera centre and all the rival meshes.
		var reference := car.get_global_transform_interpolated().origin.y-car.height
		camera.ground_y = reference
		camera.scenery(true)
		weather_position = race.field.display_position(race.focus,fraction)
		camera.present(camera.terrain*weather_position,true,0,render_fraction)
		camera.ground_y = reference
	elif race.retry_menu():
		camera.retry(race.finish_grid)
	elif race.results_view() and not race.celebration():
		var data := hud.panel.instruments
		camera.results(race.finish_grid,level,car.position.y-car.height,
			data.cameras if data else PackedFloat32Array(),race.fixed_camera())
	elif not overview and model>=3:
		camera.present(car.get_global_transform_interpolated().origin-Vector3.UP*car.height,
			not race.celebration() and (preferences.rear(seat==0) if preferences else not seat and Input.is_action_pressed("look_back")),
			returning.camera_lift() if returning and shake_enabled else 0.0,render_fraction)
	elif not overview:
		camera.surge = 1.0 if car.systems.boosting else 0.0
		var velocity := flight_velocity if jump>=0 else car.linear_velocity
		if returning:
			velocity = Vector3.ZERO
			if returning.elapsed>ReturnPath.DURATION*0.5:
				camera.heading = lerp_angle(camera.heading,returning.road.basis.get_euler().y,1-exp(-4*dt))
		camera.follow(dt,car.get_global_transform_interpolated().origin-Vector3.UP*car.height,
			velocity,car.reversing,null,car.contacts >= 2 and not flipping and not snow,not seat and Input.is_action_pressed("look_back"))
	splashes.sync(returning,other_return,race.field.duel_field if race.field and race.field.duel_field else race.field)
	hud.racing = race.state != Competition.FREE
	hud.has_races = race.available()
	var metre := camera.Tunnel.distance_along(camera.tunnel,weather_position,camera.crossing_side)
	var rendering := EffectView.active(get_viewport())
	var local_effects := rendering and not overview and not inspect_car and race.state!=Competition.MENU
	var planes: Array[Plane] = []
	if rendering and (race.field or rear_lights or trails.wake or level.harbour or gold_sun):
		planes = camera.get_frustum()
	camera.scenery(model>=3 and not overview and not inspect_car)
	if level.harbour and rendering:
		level.harbour.ripples(level.paint,splashes,camera.terrain,planes)
	if shower:
		shower.update_weather(weather_position.y,weather.frame,local_effects,camera,camera.Tunnel.exposure(metre))
	if canada_lights:
		var strength := weather.sky_light() if local_effects else 0.0
		var strike := weather.target
		level.paint.set_shader_parameter("lightning",Vector4(strike.x,strike.y,strike.z,strength))
	if rear_lights and level.course_index in [0,1,4,5,6,Level.GERMANY]:
		level.paint.set_shader_parameter("wind_time",level.clock)
		if level.course_index==5:
			var swell := preload("iceland_ships.gd").swell(level.clock,level.reflected)
			level.paint.set_shader_parameter("vessel_tilt",swell)
			if town_lights:
				town_lights.vessel_tilt = swell
	if rear_lights and level.shade and Level.FILES[level.course_index]=="brazil":
		level.paint.set_shader_parameter("wind_time",level.clock)
		level.shade.set_shader_parameter("rainforest_wind",not overview)
		level.shade.set_shader_parameter("wind_time",level.clock+preload("island_wind.gd").phase)
	if gold_lift:
		gold_lift.move(level.paint,level.clock)
	if fx:
		var pose := car.get_global_transform_interpolated()
		if not day_shadows:
			_ground_effects(pose,fraction)
		var view := camera.terrain
		if attractions:
			attractions.project_scenery(camera if rendering else null,view,planes,render_fraction)
			attractions.project_spray(camera if local_effects else null,view,german_lights!=null)
		if road_flashes:
			road_flashes.project(camera,view,weather.frame,local_effects)
		if OS.is_debug_build() and preferences:
			level.show_rails(debug,view,jump>=0 and (index==Level.GERMANY or (jump!=Flight.CREST and upper_deck)))
			_show_ideal_line(debug,view)
			if debug and car.handling and car.visible and not returning and race.focus<=0:
				var kmh := car.flight.landing_kmh if jump>=0 else car.flight.rail_kmh
				level.show_footprint(pose.origin-Vector3.UP*car.height,atan2(pose.basis.z.x,pose.basis.z.z),
						car.flight.corners,kmh if is_finite(kmh) else 0.0)
		level.paint.set_shader_parameter("elevation",Vector2(view.basis.y.y,view.origin.y))
		if rear_lights and Level.FILES[level.course_index]=="carib":
			level.paint.set_shader_parameter("wind_time",level.clock+preload("island_wind.gd").phase)
		if alpine_fog:
			alpine_fog.project(camera,view,level.clock,not local_effects)
		if avalanche:
			avalanche.project(camera,view,race.motion_time(),not local_effects,weather.enabled and trails.show_smoke)
		weather.transform = view
		trails.terrain = view
		for i in splashes.active:
			var spray := splashes.get_child(i) as Node3D
			spray.position = view*spray.position
		if race.field and race.field.course==level:
			if race.focus>0:
				pose = race.field.cars[race.focus].get_global_transform_interpolated()
				pose.origin = view*race.field.display_position(race.focus,fraction)
			for i in range(1,race.field.cars.size()):
				camera.vehicle(race.field.cars[i],_rival_position(race.field,i,fraction),level,
						race.field.display_motor(i),fraction,race.field.display_lift(i,fraction),dt,planes)
			if is_instance_valid(race.ghost):
				camera.vehicle(race.ghost,Vector3.INF,level)
		# The second split-screen camera aligns its copies later in Duel.
		if day_shadows and not (race.field and race.field.duel_field):
			_ground_effects(car.get_global_transform_interpolated(),fraction)
		level.paint.set_shader_parameter("cutaway",(model<3 or classic_cutaway) and not snow and not returning)
		level.paint.set_shader_parameter("driver",pose.origin)
		if gold_sun and rendering:
			gold_sun.project_stones(level.paint,pose.origin,view,planes)
		level.paint.set_shader_parameter("overview",overview)
		level.update_layers()
		if rear_lights and rendering:
			rear_lights.project(level.paint,level,view,canada_lights,trails,weather.frame,town_lights,
					german_lights,planes)
			if german_lights:
				german_lights.visible = not overview and not inspect_car
		if snow_coat:
			if alpine_snow:
				alpine_snow.project(snow_coat.plume,view,local_effects and trails.show_smoke)
			snow_coat.plume.advance(dt)
		if town_lights:
			town_lights.visible = not overview
		if austria_lights and rendering:
			austria_lights.project(view,overview,planes)
		var shared_audio := seat==1 and not race.duel_overview
		var watching := race.focus>0
		var live_finish := finish_view or (race.show_finish() and race.mode==Competition.TRIAL) \
				or watching or shared_audio or race.celebration()
		fx.muted = overview or inspect_car or race.state==Competition.MENU \
				or (race.state==Competition.RESULTS and not live_finish)
		weather.precipitation.draw_weather(camera,local_effects
				and (metre<0 or metre>camera.Tunnel.LENGTH))
		# 0x434961 and 0x43056e change the palette only for one view.
		weather_tint.color = course_tint()
		weather_tint.visible = (not seat or race.network or race.duel_overview) and weather_tint.color.a>0 \
				and not overview and not inspect_car and race.state!=Competition.MENU
		weather.precipitation.mix(fx.muted or seat==2,paused)
		if seat!=2 and not paused:
			var listeners := drivers
			if not seat or watching:
				listeners = PackedVector3Array([_listener()])
			ambience.mix(listeners,fx.muted,weather.enabled,level.clock)
		var ghost_visible := is_instance_valid(race.ghost) and race.ghost.visible
		fx.ghost_sound(race.ghost.position-car.position if ghost_visible else Vector3.ZERO,ghost_visible)
		var stopped := watching or (shared_audio and race.state==Competition.RESULTS and not race.rolling())
		fx.mix_motors(car,race.field,returning!=null or stopped,dt,race.focus)
		if returning and returning.avalanche:
			fx.explosions = car.systems.explosions
		fx.update(car,dt,returning!=null and returning.water,not returning and jump<0 and not flipping and not snow)
	if trails.wake:
		var other_wake = trails.other.wake if is_instance_valid(trails.other) else null
		trails.wake.project(level.clock,camera.terrain,not local_effects,other_wake,trails.show_marks,planes)
	if trails.falls:
		trails.falls.project(camera,camera.terrain,level.clock,not local_effects)
	hud.hazard = ""
	if weather.mist.obscured(car.position):
		hud.hazard = "Nebel   ·   Sicht eingeschränkt"
	hud.expanded = overview
	hud.inspect_car = inspect_car
	if returning and returning.released:
		hud.speed = 0
	elif car.handling and jump<0:
		hud.speed = int(absf(car.classic_speed())*3.6)
	else:
		hud.speed = roundi((flight_velocity if jump>=0 else car.linear_velocity).length()*3.6)
	hud.charge = roundi(car.systems.energy)
	hud.rivals.clear()
	hud.last_rival = -1
	hud.player_out = race.field!=null and race.field.eliminated
	hud.focused = -1
	if race.field and race.state in [Competition.GRID,Competition.RUNNING,Competition.PAUSED,Competition.RESULTS]:
		for i in race.field.order:
			if i:
				if race.focus==i:
					hud.focused = hud.rivals.size()
				if race.field.last_driver==i:
					hud.last_rival = hud.rivals.size()
				hud.rivals.append(hud.project(race.field.cars[i].position))
	hud.marker = hud.project(car.position)
	hud.yaw = car.flight.yaw+car.flight.spin*elapsed_time if jump>=0 else car.rotation.y
	var panel := hud.panel
	if panel.sheet:
		panel.speed = hud.speed
		panel.tick = car.systems.tick
		panel.free_drive = not hud.racing
		if not panel.paint or not car.handling:
			panel.energy = maxi(hud.charge,roundi(99.0*car.systems.burst/Systems.BURST))
		panel.timer = race.time if hud.racing else level.clock
		panel.lap_time = race.time-race.lap_start if hud.racing else level.clock
		panel.completed_times = race.lap_times if hud.racing else PackedFloat64Array()
		panel.show_points = race.close_age>=0 or (race.standings() and race.table_hidden) \
				or (race.results_view() and race.cup_page==Competition.REVIEW and not race.show_table())
		panel.finished = race.state==Competition.RESULTS and race.mode!=Competition.PURSUIT
		panel.award_scale = race.award_scale()
		if race.records and not panel.notices:
			panel.notices = ImageTexture.create_from_image(race.records.notices)
		panel.lap_notice = race.record_notice(race.lap_notice)
		panel.total_notice = race.record_notice(race.total_notice)
		panel.board.field = race.field if race.standings() or race.retry_menu() or race.celebration() else null
		panel.board.celebration = race.celebration()
		if panel.board.celebration:
			panel.board.ceremony.prepare(race.skill,race.totals.find(0)+1,race.points[0])
		panel.board.retries = race.retries if race.retry_menu() else -1
		panel.board.quit_selected = race.quit_selected
		panel.board.review_age = race.review_age
		panel.board.age = race.finish_age-race.table_delay
		panel.board.scores = race.heat if race.cup_page==Competition.HEAT else (race.points if race.cup_page==Competition.TOTAL else [])
		panel.board.ranking = race.totals if race.cup_page==Competition.TOTAL else []
		panel.board.start_time = race.time+race.table_delay
		panel.board.replay = race.mode!=Competition.CUP
		panel.board.pursuit = race.mode==Competition.PURSUIT
		panel.pursuit.field = null
		if panel.board.pursuit and (race.state in [Competition.GRID,Competition.RUNNING,Competition.PAUSED] or race.show_finish() or race.duel):
			panel.pursuit.field = race.field.duel_field if race.field.duel_field else race.field
			panel.pursuit.age = panel.pursuit.field.race_clock
		panel.board.next_course = race.cup_page==Competition.TOTAL and race.has_next_course()
		panel.rank = 0
		panel.waiting = race.state==Competition.GRID or (paused and race.previous==Competition.GRID)
		panel.arrow_tip = Vector2.INF
		if race.show_arrow() and not camera.is_position_behind(car.position):
			panel.arrow_tip = camera.unproject_position(car.position-2*car.basis.z)-Vector2(0,8)
		panel.warning = -1
		if race.field and (race.state in [Competition.GRID,Competition.RUNNING,Competition.PAUSED] or race.show_finish() or finish_view):
			panel.rank = race.trial.rank if race.trial else (race.duel_place if race.duel else race.field.pursuit_place(0))
		if race.state in [Competition.RUNNING,Competition.FREE]:
			if model>=3 and not level.sign_codes.is_empty():
				panel.warning = signs.tile
			elif race.state==Competition.RUNNING and race.field:
				panel.warning = race.field.line.sign_at(race.field.progress[0],car.linear_velocity,level.lips)
			elif free_line.length>50:
				free_distance = free_line.project(car.position,free_distance)
				panel.warning = free_line.sign_at(free_distance,car.linear_velocity,level.lips)
		panel.reverse = car.reversing
		panel.high = car.gear == 2 if car.handling else hud.speed >= 100
		panel.rpm = car.handling.dial/270 if car.handling else clampf(car.rpm/7500.0,0,1)
		panel.queue_redraw()
	hud.queue_redraw()
