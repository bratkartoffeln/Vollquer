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
var overlay := Control.new()
var overlays: Array[Control] = []
var winner := -1
var paused := false
const Squash = preload("../tracks/squash.gd")
const Contact = preload("../tracks/contact.gd")
var options := [0,0,1,3,true]

func _ready() -> void:
	options = get_tree().get_meta("duel",options)
	for i in 2:
		var frame := SubViewportContainer.new()
		frame.position = Vector2(0,i*360)
		frame.size = Vector2(1280,360)
		frame.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(frame)
		var view := SubViewport.new()
		view.size = Vector2i(1280,360)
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
		players.append(game)
		game.hud.hide()
		game.race.hide()
		game.race.track = options[0]
		game.race.slot = options[i+1]
		game.race.laps = options[3]
		game.race.obstacles = options[4]
		game.race.start()
		var other := Field.vehicle(game.fleet,Fleet.ORDER[options[2-i]])
		game.add_child(other)
		others.append(other)
	var seed_value := randi()
	for i in 2:
		players[i].trails.other = players[1-i].trails
		players[i].race.field.duel_car = players[1-i].car
		var effects := Control.new()
		views[i].add_child(effects)
		effects.draw.connect(_crashes.bind(i,effects))
		overlays.append(effects)
		players[i].weather.random.seed = seed_value
	if players[1].weather.bolt:
		players[1].weather.thunder.volume_db = -80
		players[1].weather.crack.volume_db = -80
	add_child(overlay)
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	overlay.draw.connect(_display)
	_sync()

func _crashes(seat: int, canvas: Control) -> void:
	var camera := players[seat].camera
	for game in players:
		var point := game.car.systems.crash_position
		if game!=players[seat]:
			point = camera.terrain*point
		var panel := game.hud.panel
		if game.returning and not game.returning.water and panel.sheet and camera.is_position_in_frustum(point):
			var age := game.car.systems.tick-game.car.systems.exploded_at
			panel.blast(canvas,camera.unproject_position(point),age,0.62)

func _sync() -> void:
	var drivers := PackedVector3Array()
	for player in players:
		if player.car.visible:
			drivers.append(player.car.position)
	for i in 2:
		overlays[i].queue_redraw()
		players[i].drivers = drivers
		players[i].other_return = players[1-i].returning
		var car := players[1-i].car
		var copy := others[i]
		copy.visible = car.visible
		copy.transform = car.transform
		copy.position = players[i].camera.terrain*(copy.position-Vector3.UP*car.height)+car.basis.y*car.radius
		Squash.model(copy,car.flattened())
		for wheel in 4:
			copy.get_child(wheel+1).rotation.x = car.rims[wheel].rotation.x

func _physics_process(dt: float) -> void:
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
	var first := _body(players[0])
	var second := _body(players[1])
	var pinned := Contact.pinned(first,second)
	if Contact.resolve(first,second):
		if first.impact>0:
			players[0].bump(first.point,first.impact,(first.velocity+second.velocity)*0.5)
		_push(players[0],first)
		_push(players[1],second)
	if pinned:
		players[0 if pinned==first else 1].car.squash()
	_sync()

func _body(game: Drive) -> Contact.Body:
	var body := game.race.field.bodies[0]
	body.read_player(game.car,game.flight_velocity*Contact.TRAVEL if game.jump>=0 else Vector3.INF,game.elapsed_time)
	return body

func _push(game: Drive, body: Contact.Body) -> void:
	var car := game.car
	if game.jump<0:
		body.write_player(car,car.height)
		return
	var before := car.position
	car.position = body.pose.origin+Vector3.UP*car.height
	game.flight_path += car.position-before
	game.flight_velocity = body.velocity/Contact.TRAVEL
	car.flight.redirect(body.spin,game.elapsed_time)

func _quiet(player: Drive) -> void:
	if player.fx:
		for voice in player.fx.get_children():
			if voice is AudioStreamPlayer:
				voice.stop()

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
	overlay.draw_rect(Rect2(0,358,1280,4),INK)
	for i in 2:
		var game := players[i]
		var race := game.race
		var y := 360*i
		overlay.draw_rect(Rect2(12,y+12,282,87),INK)
		_label(26,y+40,"P%d    %s" % [i+1,game.fleet.names[game.model-3]],20,COLORS[i])
		_label(26,y+67,"Runde %d/%d      %03d km/h" % [mini(race.laps,race.field.completed+1),race.laps,game.hud.speed],18)
		overlay.draw_rect(Rect2(26,y+79,250,8),Color("354753"))
		overlay.draw_rect(Rect2(26,y+79,2.5*game.hud.charge,8),COLORS[i])
		overlay.draw_rect(Rect2(1124,y+12,144,144),INK)
		var path := PackedVector2Array()
		var origin := Vector2(1196,y+84)
		var scale_by := game.hud.zoom*0.77
		for p in race.field.line.points:
			path.append(origin+(Vector2(p.x,p.z)-game.hud.center)*scale_by)
		overlay.draw_polyline(path,Color("d8e9ee"),3,true)
		for j in 2:
			var p := players[j].car.position
			overlay.draw_circle(origin+(Vector2(p.x,p.z)-game.hud.center)*scale_by,5,COLORS[j])
		var msg := game.hud.info if game.hud.info else game.hud.hazard
		game.hud.panel.start_lights(overlay,race.light,Vector2(640,y+46),1.0)
		if msg:
			_label(525,y+86,msg,24,COLORS[i])
	if paused or winner>=0:
		overlay.draw_rect(Rect2(350,289,580,142),INK)
		var title := "Pause" if paused else ("Gleichstand" if winner==2 else "Spieler %d gewinnt!" % (winner+1))
		_label(385,349,title,32,COLORS[0])
		_label(385,398,("Enter   Weiter      " if paused else "")+"R   Neustart      8   Menü",21)
