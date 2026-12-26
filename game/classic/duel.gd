extends Control
## Two local views on a common physics clock. Each camera keeps its own terrain cutaway.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Fleet = preload("../tracks/fleet.gd")
const Race = preload("../tracks/competition.gd")
const COLORS := [Color("ffcc29"),Color("49edec")]
const INK := Color("0d1926e8")
var players: Array[Drive] = []
var views: Array[SubViewport] = []
var others: Array[Node3D] = []
var rivals: Array[Node3D] = []
var field: Field
var overlay := Control.new()
var winner := -1
var paused := false
const Squash = preload("../tracks/squash.gd")
const Contact = preload("../tracks/contact.gd")
var options := [0,0,1,3,true]

func _ready() -> void:
	options = get_tree().get_meta("duel",options)
	process_physics_priority = 1
	process_priority = 1 # Apply the second camera after both views have followed their cars.
	for i in 2:
		var frame := SubViewportContainer.new()
		# The Windows split puts the first driver's instruments on the right.
		frame.position = Vector2((1-i)*640,0)
		frame.size = Vector2(640,720)
		frame.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(frame)
		var view := SubViewport.new()
		view.size = Vector2i(frame.size)
		view.world_3d = World3D.new()
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		frame.add_child(view)
		views.append(view)
		var game := Drive.new()
		game.seat = i+1
		game.race.duel = true
		view.add_child(game)
		if not game.fleet.rules:
			push_error("Duell benötigt das konvertierte Projekt")
			return
		if i==1:
			# Both finishes can arrive in one physics step.
			game.race.config = players[0].race.config
		players.append(game)
		game.hud.hide()
		var panel := game.hud.panel
		panel.reparent(game.hud.get_parent(),false)
		panel.split = true
		panel.scale = Vector2.ONE*(2.0/3)
		game.race.hide()
		game.race.track = options[0]
		game.race.slot = options[i+1]
		game.race.laps = options[3]
		game.race.obstacles = options[4]
		if options.size()>5:
			game.race.skill = options[5]
		if i==0:
			game.race.second_model = Fleet.ORDER[options[2]]
		game.race.start()
		if i==0:
			field = game.race.field
			field.second_contact.connect(_push_second)
			others.append(field.cars[1])
		else:
			game.race.field.duel_field = field
			for j in game.level.actors.size():
				var prop := game.level.actors[j]
				if prop.kind in [150,152,153,154]:
					prop.shared_prop = players[0].level.actors[j]
			var other := Field.vehicle(game.fleet,field.models[0])
			game.add_child(other)
			others.append(other)
			for index in range(field.first_cpu,field.cars.size()):
				var copy := Field.vehicle(game.fleet,field.models[index])
				game.add_child(copy)
				rivals.append(copy)
	var seed_value := randi()
	for i in 2:
		players[i].trails.other = players[1-i].trails
		players[i].race.field.duel_car = players[1-i].car
		players[i].weather.random.seed = seed_value
		players[i].weather.mist.random.seed = seed_value
	if players[1].weather.bolt:
		players[1].weather.thunder.volume_db = -80
		players[1].weather.crack.volume_db = -80
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(overlay)
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	overlay.draw.connect(_display)
	_sync()

func _sync() -> void:
	# One participant list drives the panels, engine bonuses and both maps.
	for i in 2:
		players[i].race.duel_place = field.order.find(i)+1
	var second := players[1]
	field.second_velocity = second.flight_velocity if second.jump>=0 else Vector3.INF
	field.second_elapsed = second.elapsed_time
	var drivers := PackedVector3Array()
	for player in players:
		if player.car.visible:
			drivers.append(player.car.position)
	for i in 2:
		players[i].drivers = drivers
		players[i].other_return = players[1-i].returning
		var car := players[1-i].car
		var copy := others[i]
		copy.visible = car.visible
		copy.transform = car.transform
		copy.position = car.position-Vector3.UP*car.height
		Squash.model(copy,car.flattened())
		players[i].trails.lights(copy.get_child(0),car.systems.boosting,car.systems.energy)
		for wheel in 4:
			copy.get_child(wheel+1).rotation.x = car.rims[wheel].rotation.x

	# The second world contains render copies only. Never run rival
	# steering, timing, contacts, turbo or obstacle reactions twice.
	for j in rivals.size():
		var id := field.first_cpu+j
		var source := field.cars[id]
		var copy := rivals[j]
		copy.visible = source.visible
		copy.transform = source.transform
		var effect := field.effects[id]
		Squash.model(copy,effect.flat>0)
		for wheel in range(1,5):
			copy.get_child(wheel).basis = source.get_child(wheel).basis
		if field.models[id]==3:
			var turbo := effect.driver.turbo if effect.driver else effect.spare_turbo
			second.trails.lights(copy.get_child(0),effect.turbo and effect.flat<=0,turbo.charge)

func _process(_dt: float) -> void:
	if players.size()!=2 or paused or winner>=0:
		return
	var camera := players[1].camera
	camera.vehicle(others[1])
	var fraction := Engine.get_physics_interpolation_fraction()
	for j in rivals.size():
		camera.vehicle(rivals[j],field.display_position(j+field.first_cpu,fraction))

func _physics_process(_dt: float) -> void:
	if players.size()!=2 or paused or winner>=0:
		return
	overlay.queue_redraw()
	for i in 2:
		if players[i].race.state==Race.RESULTS:
			winner = i
			if players[1-i].race.state==Race.RESULTS:
				winner = 2
			for view in views:
				view.process_mode = PROCESS_MODE_DISABLED
			for player in players:
				player.car.freeze = true
				_quiet(player)
			return
	_sync()

func _push_second(body: Contact.Body) -> void:
	var game := players[1]
	var car := game.car
	if game.jump<0:
		body.write_player(car,car.height)
		return
	var before := car.position
	car.position = body.pose.origin+Vector3.UP*car.height
	game.flight_path += car.position-before
	game.flight_velocity = body.velocity.slide(Vector3.UP)/Contact.TRAVEL
	field.second_velocity = game.flight_velocity
	car.flight.redirect(body.spin,game.elapsed_time)

func _quiet(player: Drive) -> void:
	if player.fx:
		for voice in player.fx.get_children():
			if voice is AudioStreamPlayer:
				voice.stop()

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		for game in players:
			if game.preferences:
				game.preferences.shift_down = false

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.keycode==KEY_SHIFT:
		# DirectInput distinguishes right Shift (boost) and left Shift (gear).
		var index := 1 if event.location==KEY_LOCATION_LEFT else 0
		if index<players.size() and players[index].preferences:
			players[index].preferences.shift_down = event.pressed

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.is_echo():
		return
	var key: Key = event.keycode
	if winner>=0 or paused:
		if key==KEY_8 or (key==KEY_ESCAPE and winner>=0):
			get_tree().remove_meta("duel")
			get_tree().change_scene_to_file("res://classic/main.tscn")
			return
		if key==KEY_R or (winner>=0 and key==KEY_ENTER):
			get_tree().reload_current_scene()
			return
	if winner>=0:
		return
	if key==KEY_ESCAPE or (paused and key==KEY_ENTER):
		paused = not paused
		for game in players:
			game.race.input_key(KEY_ESCAPE)
		overlay.queue_redraw()
	elif not paused and key in [KEY_R,KEY_K]:
		players[0 if key==KEY_R else 1].set_meta("reset_requested",true)

func _label(x: float, y: float, title: String, size: int, color := Color.WHITE) -> void:
	overlay.draw_string(ThemeDB.fallback_font,Vector2(x,y),title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _display() -> void:
	overlay.draw_rect(Rect2(638,0,4,720),INK)
	for i in 2:
		var game := players[i]
		var race := game.race
		var x := 640*(1-i)
		var frame := Rect2(x+489,12,138,119)
		var minimap := game.hud.minimap
		if minimap.track>=0:
			minimap.draw(overlay,frame)
			for j in range(field.first_cpu,field.cars.size()):
				var point := minimap.project(field.cars[j].position,frame)
				overlay.draw_circle(point,4,INK)
				overlay.draw_circle(point,3,Color("53edbb"))
			for j: int in [1-i,i]:
				var pos := minimap.project(players[j].car.position,frame)
				overlay.draw_circle(pos,6,INK)
				overlay.draw_circle(pos,4,COLORS[j])
		var msg := game.hud.info if game.hud.info else game.hud.hazard
		game.hud.panel.start_lights(overlay,race.light,Vector2(x+320,72),0.9)
		if msg:
			_label(x+194,112,msg,18,COLORS[i])
	if paused or winner>=0:
		overlay.draw_rect(Rect2(350,289,580,142),INK)
		var title := "Pause" if paused else "Gleichstand"
		if winner in [0,1]:
			title = "Duellsieg für Spieler %d  ·  Platz %d/6" % [winner+1,field.order.find(winner)+1]
		_label(385,349,title,32,COLORS[0])
		_label(385,398,("Enter   Weiter      " if paused else "")+"R   Neustart      8   Menü",21)
