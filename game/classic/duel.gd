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
var fps := preload("../tracks/fps_display.gd").new()
const Results = preload("../tracks/results.gd")
var results := Control.new()
var pause_layer := Control.new()
var cup_round := 0
var random_cd := false
var cd_initialized := false
var board := Results.new()
var mode := Race.SINGLE
var boxes := PackedInt32Array([0,1,2,3,4,5])
var points := [0,0,0,0,0,0]
var retries := Race.RETRIES
var page := Race.TIMES
var winner := -1
var paused := false
var local_seat := -1
const Squash = preload("../tracks/squash.gd")
const Contact = preload("../tracks/contact.gd")
var options := [0,0,1,3,true]

var upcoming := preload("course_queue.gd").new()
var loading := Drive.CourseLoading.new()

func _ready() -> void:
	add_child(loading)
	add_child(upcoming)
	options = get_tree().get_meta("duel",options)
	process_physics_priority = 1
	process_priority = 1 # Apply the second camera after both views have followed their cars.
	if options.size()>6:
		mode = options[6]
	for layer in [overlay,results,pause_layer]:
		layer.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		layer.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(layer)
	overlay.draw.connect(_display)
	overlay.add_child(fps)
	results.draw.connect(_draw_results)
	pause_layer.draw.connect(_draw_pause)
	_start_round()

func _start_round() -> void:
	overlay.hide()
	for view in views:
		var frame := view.get_parent()
		remove_child(frame)
		frame.queue_free()
	views.clear()
	players.clear()
	others.clear()
	rivals.clear()
	paused = false
	winner = -1
	page = Race.TIMES
	results.hide()
	pause_layer.hide()
	for i in 2:
		var frame := SubViewportContainer.new()
		# The Windows split puts the first driver's instruments on the right.
		frame.position = Vector2((1-i)*640,0)
		frame.size = Vector2(640,720)
		frame.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(frame)
		move_child(frame,i)
		var view := SubViewport.new()
		view.size = Vector2i(frame.size)
		view.world_3d = World3D.new()
		# Keep both worlds out of the loading screen's intermediate draws.
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		frame.add_child(view)
		views.append(view)
		var game := Drive.new()
		game.loading = loading
		game.seat = i+1
		game.race.duel = true
		view.add_child(game)
		if not game.fleet.rules:
			loading.finish(false)
			push_error("Duell benötigt das konvertierte Projekt")
			return
		if i==1:
			game.fleet.share_details(players[0].fleet)
			# Both finishes can arrive in one physics step.
			game.race.config = players[0].race.config
		players.append(game)
		game.hud.hide()
		var panel := game.hud.panel
		panel.reparent(game.hud.get_parent(),false)
		panel.split = true
		panel.scale = Vector2.ONE*(2.0/3)
		game.race.hide()
		game.race.mode = mode
		game.race.track = options[0]
		game.race.cup_round = cup_round
		if not cd_initialized:
			random_cd = game.race.random_cd
			cd_initialized = true
		game.race.random_cd = random_cd
		game.race.cup_boxes = boxes.duplicate()
		game.race.points = points.duplicate()
		game.race.retries = retries
		panel.pursuit.seat = i+1
		panel.pursuit.names = Array(game.preferences.names)
		game.race.slot = options[i+1]
		game.race.laps = options[3]
		game.race.obstacles = options[4]
		if options.size()>5:
			game.race.skill = options[5]
		if i==0:
			game.race.second_model = Fleet.ORDER[options[2]]
		game.race.start()
		if game.race.state!=Race.GRID:
			loading.finish(false)
			return
		if i==0:
			field = game.race.field
			field.second_contact.connect(_push_second)
			field.knockout.connect(_knockout)
			others.append(field.cars[1])
		else:
			game.race.field.duel_field = field
			game.race.field.route_random = field.route_random
			game.race.field.collision_random = field.collision_random
			game.trails.explosions.collision_random = field.collision_random
			for j in game.level.actors.size():
				var prop := game.level.actors[j]
				if prop.kind in [150,152,153,154]:
					prop.shared_prop = players[0].level.actors[j]
				elif prop is Drive.Attractions:
					prop.shared = players[0].level.actors[j]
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
	var panel := players[0].hud.panel
	fps.instruments = panel.instruments
	fps.position = Vector2(1120,8)
	board = Results.new()
	board.setup(panel.instruments)
	board.set_hd(panel.board.hd_results!=null)
	overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if panel.hd else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	board.set_initials(panel.instruments,players[0].preferences.art,players[0].preferences.names[0])
	board.second_name = players[1].hud.panel.board.texture
	board.field = field
	board.replay = mode!=Race.CUP
	board.pursuit = mode==Race.PURSUIT
	results.material = panel.paint
	pause_layer.material = panel.paint
	_sync()
	loading.graphics()
	for view in views:
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if loading.active:
		# A scene change can draw before the first idle callback. Position
		# both cameras and the second view's replicas without advancing time.
		for player in players:
			player._process(0.0)
		_process(0.0)
	players[0].finish_loading(true)
	overlay.show()
	overlay.queue_redraw()

func _knockout(index: int, point: Vector3) -> void:
	if index==1:
		players[1].knockout(0,point)

func _sync() -> void:
	# One participant list drives the panels, engine bonuses and both maps.
	for i in 2:
		players[i].race.duel_place = field.pursuit_place(i)
	var second := players[1]
	field.second_velocity = second.flight_velocity if second.jump>=0 else Vector3.INF
	field.second_elapsed = second.elapsed_time
	var drivers := PackedVector3Array()
	var slots := PackedInt32Array()
	for player in players:
		if player.car.visible:
			drivers.append(player.car.position)
			slots.append(player.weather_slot())
	for i in 2:
		players[i].drivers = drivers
		players[i].storm_slots = slots
		players[i].other_return = players[1-i].returning
		var car := players[1-i].car
		var copy := others[i]
		copy.visible = car.visible
		copy.transform = car.transform
		copy.position = car.position-Vector3.UP*car.height
		Squash.model(copy,car.flattened())
		players[i].mirror_coats(car.shell,copy.get_child(0))
		if players[i].rear_lights:
			var other := players[1-i]
			players[i].rear_lights.show_on(copy.get_child(0),field.models[1-i],other.rear_state(),other.airborne_lights())
		players[i].trails.lights(copy.get_child(0),car.systems.boosting,car.systems.energy)
		for wheel in 4:
			copy.get_child(wheel+1).basis = car.wheels[wheel].basis
			copy.get_child(wheel+1).set_meta("steering",car.wheels[wheel].basis)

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
		second.mirror_coats(source.get_child(0),copy.get_child(0))
		for wheel in range(1,5):
			copy.get_child(wheel).set_meta("steering",source.get_child(wheel).get_meta("steering",Basis.IDENTITY))
		if second.rival_lights:
			second.rival_lights.show_rival(copy,field,id,second.race.state==Race.GRID)
		if field.models[id]==3:
			var turbo := effect.driver.turbo if effect.driver else effect.spare_turbo
			second.trails.lights(copy.get_child(0),effect.turbo and effect.flat<=0,turbo.charge)

func _process(dt: float) -> void:
	if players.size()==2:
		var first := players[0]
		var target := upcoming.following(first.race) if players[1].race.state==Race.RESULTS else -1
		upcoming.advance(target,first.race.skill==3,first.variants.active=="eigen",dt,first.hud.panel.hd,false)
	if players.size()!=2 or paused or results.visible:
		return
	var camera := players[1].camera
	var fraction := Engine.get_physics_interpolation_fraction()
	var motor := players[0].car.handling
	camera.vehicle(others[1],Vector3.INF,players[1].level,motor,fraction,
			players[0].car.flight.ride_lift(motor.road_phase) if motor else 0.0,dt)
	for j in rivals.size():
		var slot := j+field.first_cpu
		camera.vehicle(rivals[j],field.display_position(slot,fraction),players[1].level,
				field.display_motor(slot),fraction,field.display_lift(slot,fraction),dt)
	var second := players[1]
	if second.day_shadows and second.race.field and second.race.field.duel_field:
		second._ground_effects(second.car.get_global_transform_interpolated(),fraction,others[1],rivals)

func _physics_process(dt: float) -> void:
	if players.size()!=2 or paused:
		return
	overlay.queue_redraw()
	_sync()
	# 0x420d33 and 0x4237ad require both human finish flags.
	var first := players[0].race
	var second := players[1].race
	if first.state!=Race.RESULTS or second.state!=Race.RESULTS:
		return
	if winner<0:
		winner = 0 if field.pursuit_place(0)<field.pursuit_place(1) else 1
		if mode!=Race.PURSUIT and is_equal_approx(first.time,second.time):
			winner = 2
		board.start_time = field.race_clock+Race.FINISH_SECONDS
	if minf(first.finish_age,second.finish_age)<Race.FINISH_SECONDS:
		return
	if mode in [Race.SINGLE,Race.CUP] and (first.rolling() or second.rolling()):
		return
	if not results.visible:
		# Keep both finish views until both drivers have stopped.
		board.start_time = maxf(board.start_time,field.race_clock)
		_show_results()
	board.age += dt
	if page==Race.REVIEW:
		board.review_age += dt
	results.queue_redraw()

func _full_view(seat: int) -> void:
	fps.position.x = 1036
	views[1-seat].get_parent().hide()
	views[1-seat].render_target_update_mode = SubViewport.UPDATE_DISABLED
	var frame := views[seat].get_parent() as SubViewportContainer
	frame.show()
	frame.position = Vector2.ZERO
	frame.size = Vector2(1280,720)
	views[seat].size = Vector2i(frame.size)
	views[seat].render_target_update_mode = SubViewport.UPDATE_ALWAYS

func _show_results() -> void:
	_full_view(0)
	players[0].race.duel_overview = true
	results.show()
	for player in players:
		player.hud.panel.hide()
	# The first view keeps the shared field and its running audio loops.
	_quiet(players[1])

func _draw_results() -> void:
	if not players.is_empty() and not players[0].race.table_hidden:
		board.draw(results)

func _result_input(event: InputEvent) -> bool:
	if results.visible and event is InputEventKey and players[0].race.result_key(Race.result_code(event)):
		results.queue_redraw()
		return true
	return false

func _advance_cup() -> void:
	var race := players[0].race
	race.advance_results()
	match page:
		Race.TIMES:
			race._score_cup()
			race.focus = -1
			page = Race.HEAT
			board.scores = race.heat
		Race.HEAT:
			if race.qualified:
				page = Race.TOTAL
				board.scores = race.points
				board.ranking = race.totals
				board.next_course = race.has_next_course()
			else:
				page = Race.REVIEW
				board.retries = retries
		Race.TOTAL:
			if board.next_course:
				points = race.points.duplicate()
				for i in field.order.size():
					boxes[field.order[i]] = field.order.size()-1-i
				cup_round += 1
				_start_round()
			else:
				# 0x421372 selects page 8. Only the solo path promotes a driver.
				page = Race.DUEL_FINAL
				var prefs := players[0].preferences
				board.prepare_duel_final(race.skill,prefs.art,prefs.names)
		Race.DUEL_FINAL:
			_leave()
			return
		Race.REVIEW:
			if board.quit_selected or retries==0:
				_leave()
			else:
				retries -= 1
				_start_round()
	if results.visible:
		race.cup_page = page
		results.queue_redraw()

func _leave() -> void:
	if get_tree().has_meta("duel"):
		get_tree().remove_meta("duel")
	get_tree().change_scene_to_file("res://classic/main.tscn")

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

func _overlay_input(event: InputEvent) -> bool:
	if players.size()!=2 or event.is_echo() or not event.is_pressed():
		return true
	var prefs := players[maxi(0,local_seat)].preferences
	return fps.toggle(event,prefs.fps_keys[int(local_seat<0)]) or _result_input(event)

func _unhandled_input(event: InputEvent) -> void:
	if _overlay_input(event):
		return
	var key: Key = KEY_NONE
	if event is InputEventKey:
		key = event.keycode
	elif event is InputEventJoypadButton:
		if event.button_index==JOY_BUTTON_START or (event.button_index==JOY_BUTTON_B and (paused or results.visible)):
			key = KEY_ESCAPE
		elif paused or results.visible:
			key = {
				JOY_BUTTON_A:KEY_J if paused and players[0].race.confirming else KEY_ENTER,
				JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,
				JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
			}.get(event.button_index,KEY_NONE)
	if results.visible:
		if key in [KEY_ESCAPE,KEY_8] or (key==KEY_N and mode!=Race.CUP):
			_leave()
		elif mode==Race.CUP:
			if key==KEY_ENTER:
				_advance_cup()
			elif page==Race.REVIEW and retries>0 and key in [KEY_UP,KEY_DOWN]:
				board.quit_selected = not board.quit_selected
		elif key in [KEY_J,KEY_ENTER,KEY_R]:
			_start_round()
		return
	if paused:
		var menu := players[0].race
		var action := menu.pause_action(key)
		random_cd = menu.random_cd
		match action:
			Race.RESUME:
				paused = false
				pause_layer.hide()
				for i in 2:
					players[i].race.resume_race()
					views[i].render_target_update_mode = SubViewport.UPDATE_ALWAYS
			Race.LEAVE:
				_leave()
			Race.RESTART:
				if mode==Race.CUP:
					retries -= 1
				_start_round()
			_:
				pause_layer.queue_redraw()
	elif key in [KEY_ESCAPE,KEY_P,KEY_8]:
		paused = true
		for i in 2:
			players[i].race.suspend()
			views[i].render_target_update_mode = SubViewport.UPDATE_DISABLED if players[i].frame_ready else SubViewport.UPDATE_ONCE
		pause_layer.show()
		pause_layer.queue_redraw()
	elif key in [KEY_R,KEY_K]:
		var player := players[0 if key==KEY_R else 1]
		if player.race.state==Race.RUNNING:
			player.set_meta("reset_requested",true)

func _label(x: float, y: float, title: String, size: int, color := Color.WHITE) -> void:
	if not players.is_empty() and players[0].hud.panel.hd:
		preload("lettering.gd").hint(overlay,Vector2(x,y),title,size,color)
		return
	overlay.draw_string(ThemeDB.fallback_font,Vector2(x,y),title,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _display() -> void:
	var single := results.visible or local_seat>=0
	if not single:
		overlay.draw_rect(Rect2(638,0,4,720),INK)
	for j_view in (1 if single else 2):
		var i := local_seat if local_seat>=0 else j_view
		var game := players[i]
		var race := game.race
		var x := 320 if single else 640*(1-i)
		var frame := Rect2(1045,18,212,182) if single else Rect2(x+489,12,138,119)
		var minimap := game.hud.minimap
		if minimap.track>=0:
			minimap.draw(overlay,frame)
			for j in range(field.first_cpu,field.cars.size()):
				if j in field.dropped:
					continue
				var point := minimap.project(field.cars[j].position,frame)
				overlay.draw_circle(point,4,INK)
				overlay.draw_circle(point,3,Color("53edbb"))
			for j: int in [1-i,i]:
				if j in field.dropped:
					continue
				var pos := minimap.project(players[j].car.position,frame)
				overlay.draw_circle(pos,6,INK)
				overlay.draw_circle(pos,4,COLORS[int(j!=i) if local_seat>=0 else j])
		if results.visible:
			continue
		if (race.previous if paused else race.state)==Race.RESULTS and winner<0:
			var status := "Ausgeschieden" if i in field.dropped else "Im Ziel"
			overlay.draw_rect(Rect2(x+176,140,288,46),INK)
			_label(x+192,171,status+"   ·   Platz %d"%race.duel_place,22,COLORS[i])
		var msg := game.hud.info if game.hud.info else game.hud.hazard
		race.draw_opening(overlay,Rect2(0,0,1280,720) if single else Rect2(x,0,640,720))
		game.hud.panel.start_lights(overlay,race.light,Vector2(x+320,72),0.9)
		if msg:
			_label(x+194,112,msg,18,COLORS[i])
	if not paused and not results.visible:
		loading.grid_drawn()

func _draw_pause() -> void:
	var menu := players[0].race
	board.pause_row = menu.pause_row
	board.pause_retries = retries if mode==Race.CUP else -1
	board.confirming = menu.confirming
	board.random_cd = menu.random_cd
	board.draw_pause(pause_layer)
