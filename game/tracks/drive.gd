extends Node3D
const Fleet = preload("fleet.gd")
const Weather = preload("weather.gd")
var weather: Weather
const Level = preload("level.gd")
const Car = preload("../drive/kiesel.gd")
const Frame = preload("../race/input_frame.gd")
const Systems = preload("../race/systems.gd")
const Effects = preload("../race/arcade_fx.gd")
var camera := preload("../drive/chase.gd").new()
var fx: Effects
var blast := preload("../race/blast.gd").new()
var data := preload("../scripts/design_data.gd").new()
var art := preload("../drive/visuals.gd").new()
var hud := preload("hud.gd").new()
var level: Level
var car: Car
var index := 0
var model := 0
var fleet := Fleet.new()
var imported := false
var safe := 0
var air := 0.0
var overview := false
var inspect_car := false
var orbit := 0.0
var jump := -1
var takeoff := Vector3.ZERO
var takeoff_yaw := 0.0
var duration := 0.0
var elapsed_time := 0.0
var launch_speed := 0.0
var shell_scale := Vector3.ONE
var shell_y := 0.0

func _ready() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	canvas.add_child(hud)
	add_child(camera)
	camera.arcade = true
	art.lighting(self)
	for child in get_children():
		if child is WorldEnvironment:
			child.environment.fog_enabled = false
			child.environment.background_color = Color("243f50")
	if DisplayServer.get_name() != "headless":
		fx = Effects.new()
		add_child(fx)
	add_child(blast)
	imported = fleet.load_file()
	if imported:
		model = 3+Fleet.ORDER[0]
		hud.fleet = true
	if data.load_files().is_empty():
		for i in Level.FILES.size():
			if FileAccess.file_exists(Level.path(i)) and choose(i):
				return
	hud.info = "Import fehlt oder ist beschädigt"

func choose(i: int) -> bool:
	var next := Level.new()
	if not next.build(i):
		next.free()
		hud.info = "Strecke %d nicht lesbar" % (i+1)
		hud.queue_redraw()
		return false
	if level:
		level.free()
	level = next
	add_child(level)
	index = i
	weather = Weather.new()
	level.add_child(weather)
	weather.setup(level,index)
	safe = 0
	spawn(model)
	return true

func spawn(i: int) -> void:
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
		fx.explosions = 0
		fx.stamps.clear()
		fx.poses.clear()
	car = Car.new()
	car.setup(Car.EASY,stock)
	car.systems = Systems.new()
	car.systems.arcade = true
	car.systems.energy = 100
	add_child(car)
	if model >= 3:
		if fleet.physical:
			fleet.handling.slot = model-3
			car.handling = fleet.handling
		fleet.body(car,model-3)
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

func _inspect() -> void:
	inspect_car = not inspect_car
	orbit = 0.85
	car.freeze = inspect_car
	if not inspect_car:
		camera.reset(car.rotation.y)
		camera.ground_y = car.position.y-car.height

func restore() -> void:
	inspect_car = false
	jump = -1
	overview = false
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	var point := level.points[safe]
	var yaw := level.angles[safe]
	car.freeze = false
	car.show()
	car.reset_at(point+Vector3.UP*(car.height+0.16),0,yaw)
	car.reset_physics_interpolation()
	car.systems.shield_until = car.systems.tick+120
	car.systems.exploded_at = -1000
	blast.show_at(0,-1,point,point.y)
	camera.reset(yaw)
	camera.ground_y = point.y
	hud.info = ""
	air = 0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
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
		elif car and event.keycode == KEY_G and car.visible and jump < 0 and not overview:
			_inspect()
		elif car and event.keycode == KEY_M and car.visible and jump < 0 and not inspect_car:
			overview = not overview
			car.freeze = overview
			if overview:
				camera.projection = Camera3D.PROJECTION_ORTHOGONAL
				camera.size = 210/hud.zoom
				camera.position = Vector3(hud.center.x,650,hud.center.y)
				camera.rotation = Vector3(-PI/2,0,0)
			else:
				camera.projection = Camera3D.PROJECTION_PERSPECTIVE

# Match a ramp to its own landing, including gaps with a large vertical drop.
# A short arcade arc keeps the car controllable again immediately on touchdown.
func _launch() -> void:
	for i in level.lips.size():
		var across := level.landings[i]-level.lips[i]
		across.y = 0
		var distance := car.position.distance_to(level.lips[i])
		if distance > 5 or car.linear_velocity.dot(across.normalized()) < 4:
			continue
		jump = i
		takeoff = car.position
		takeoff_yaw = car.rotation.y
		launch_speed = clampf(car.linear_velocity.length(),16,40)
		duration = clampf(across.length()/launch_speed,0.8,1.55)
		elapsed_time = 0
		car.freeze = true
		car.systems.jumps += 1
		hud.info = "Sprung!"
		return

func _fly(dt: float) -> void:
	elapsed_time += dt
	var t := minf(elapsed_time/duration,1)
	var target := level.landings[jump]+Vector3.UP*(car.height+0.18)
	var yaw := level.directions[jump]
	car.position = takeoff.lerp(target,t)+Vector3.UP*(t*(1-t)*16)
	car.rotation = Vector3(0.18*cos(t*PI),lerp_angle(takeoff_yaw,yaw,t),0)
	camera.ground_y = lerpf(takeoff.y,target.y,t)-car.height
	if t >= 1:
		car.freeze = false
		var ray := PhysicsRayQueryParameters3D.create(target+Vector3.UP,target-Vector3.UP*2,1)
		var hit := get_world_3d().direct_space_state.intersect_ray(ray)
		car.reset_at(target,launch_speed,yaw)
		if hit:
			var forward := -car.global_basis.z.slide(hit.normal).normalized()
			car.look_at(target+forward,hit.normal)
			car.linear_velocity = forward*launch_speed
		car.systems.landings += 1
		car.systems.energy = 100
		jump = -1
		hud.info = ""
		air = 0

func _physics_process(dt: float) -> void:
	if not car:
		return
	if Input.is_action_just_pressed("reset_vehicle"):
		restore()
	if overview or inspect_car:
		return
	var s := car.systems
	s.tick += 1
	level.clock += dt
	weather.advance(car,dt,car.visible and jump < 0 and s.tick >= s.shield_until)
	for actor in level.actors:
		actor.move(level.clock,dt)
		if jump < 0 and car.visible and not s.wrecked and s.tick >= s.shield_until:
			actor.contact(car,absf(car.wheels[0].position.z)+0.6)
	var flat := clampf((s.flattened_until-s.tick)/12.0,0,1)
	car.shell.scale = shell_scale*Vector3(1+0.38*flat,1-0.8*flat,1+0.10*flat)
	car.shell.position.y = lerpf(shell_y,-car.height*0.62,flat)
	for rim in car.rims:
		rim.scale = Vector3(1+flat,1-0.72*flat,1-0.72*flat)
	if flat > 0:
		hud.info = "Platt!   ·   Lenkung vertauscht"
	elif hud.info.begins_with("Platt!"):
		hud.info = ""
	if jump >= 0:
		_fly(dt)
		return
	var grounded := car.contacts >= 2
	air = 0.0 if grounded else air+dt
	if grounded and s.tick % 12 == 0:
		var best := 18.0*18.0
		for i in level.points.size():
			var distance := car.position.distance_squared_to(level.points[i])
			if distance < best:
				best = distance
				safe = i
	if car.visible and (s.wrecked or air > 1.4 or car.global_basis.y.y < 0):
		s.explode(car.position)
		car.hide()
		car.freeze = true
		hud.info = "Zurück auf die Strecke!"
	if not car.visible:
		var elapsed := s.tick-s.exploded_at
		blast.show_at(0,elapsed,s.crash_position,camera.ground_y)
		if elapsed >= Systems.CRASH:
			restore()
		return
	if grounded:
		_launch()
		if jump >= 0:
			return
	var frame := Frame.new(s.tick,0)
	frame.gas = Input.get_action_strength("accelerate")
	frame.brake = Input.get_action_strength("brake")
	frame.steer = Input.get_axis("steer_left","steer_right")
	frame.handbrake = Input.is_action_pressed("handbrake")
	s.power(Input.is_action_pressed("boost"),grounded,car.linear_velocity.length()*3.6)
	frame.apply(car,dt)
	if model == 3+8:
		for i in [2,3]:
			var pivot := car.rims[i]
			for tyre: Node3D in pivot.get_children():
				tyre.rotate_x(-car.wheels[i].spin*dt)
			pivot.rotation = Vector3.ZERO

func _process(dt: float) -> void:
	if not car:
		return
	if inspect_car:
		orbit += dt*0.42
		var distance := 9.0 if model >= 3 and (car.shell as MeshInstance3D).mesh.get_aabb().size.z > 5 else 6.7
		var target := car.position+Vector3.UP*0.36
		camera.position = target+Vector3(0,0.56,-1).rotated(Vector3.UP,car.rotation.y+orbit)*distance
		camera.look_at(target)
		camera.fov = 43
	elif not overview:
		camera.surge = 1.0 if car.systems.boosting else 0.0
		camera.follow(dt,car.get_global_transform_interpolated().origin-Vector3.UP*car.height,
			car.linear_velocity,car.reversing,null,car.contacts >= 2,Input.is_action_pressed("look_back"))
	if fx:
		var pose := car.get_global_transform_interpolated()
		level.paint.set_shader_parameter("driver",pose.origin)
		level.paint.set_shader_parameter("heading",Vector2(pose.basis.z.x,pose.basis.z.z).normalized())
		level.paint.set_shader_parameter("overview",overview)
		level.paint.set_shader_parameter("mist",weather.fog)
		fx.muted = overview or inspect_car
		fx.update(car,dt)
	hud.hazard = ""
	if car.systems.tick < car.systems.jam_until:
		hud.hazard = "Blitztreffer   ·   Turbo gesperrt"
	elif weather.countdown > 0 and weather.cooldown > 0:
		hud.hazard = "Lava!   ·   Kreis verlassen" if weather.volcanic else "Blitz!   ·   Kreis verlassen"
	elif weather.fog > 0.65:
		hud.hazard = "Nebel   ·   Sicht eingeschränkt"
	hud.expanded = overview
	hud.inspect_car = inspect_car
	hud.speed = roundi(car.linear_velocity.length()*3.6)
	hud.charge = roundi(car.systems.energy)
	hud.marker = hud.project(car.position)
	hud.yaw = car.rotation.y
	hud.queue_redraw()
