extends "duel.gd"
## Two complete local views, one authoritative race. A guest never advances
## contacts, standings or the physics bodies, even between host updates.
const Link = preload("lan.gd")
const State = preload("lan_state.gd")
var link: Link
var replica := State.new()
var ready_to_race := false
var clock := 0
var request_reset := false
var ending := false
var input := Drive.Frame.new(0,0)
var last_input := PackedByteArray()

func _ready() -> void:
	link = get_tree().get_meta("lan")
	get_tree().remove_meta("lan")
	local_seat = 0 if link.hosting else 1
	super()
	_full_view(local_seat)
	for i in 2:
		var game := players[i]
		game.set_physics_process(false)
		game.weather.random.seed = link.weather_seed
		game.weather.replicated = not link.hosting
		game.weather.mist.random.seed = link.weather_seed
		game.hud.panel.split = false
		game.hud.panel.scale = Vector2.ONE
		game.preferences.names = link.players.duplicate()
		game.race.records.initials = link.players.duplicate()
		game.race.network = true
		if i==local_seat:
			game.preferences.seat = 0
			game.preferences.split = false
			game.preferences.scale_view(views[i])
	var panel := players[0].hud.panel
	board.set_initials(panel.instruments,players[0].preferences.art,link.players[0])
	board.second_name = board.name_texture(panel.instruments,players[0].preferences.art,link.players[1])
	board.replay = false
	if link.hosting:
		players[1].preferences.remote = PackedByteArray([0,0,127,0,1])

func _exit_tree() -> void:
	if link:
		link.close()

func _leave() -> void:
	if ending:
		return
	ending = true
	link.send(Link.LEAVE)
	link.close()
	if link.failure:
		get_tree().set_meta("lan_failure",link.failure)
	super()

func _input(_event: InputEvent) -> void:
	pass # Each computer uses its own single-player bindings.

func _unhandled_input(event: InputEvent) -> void:
	if _overlay_input(event):
		return
	var accept := event.is_action_pressed("ui_accept")
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or (results.visible and accept):
		_leave()
	elif event.is_action_pressed("reset_vehicle") and players[local_seat].race.state==Race.RUNNING:
		request_reset = true

func _command() -> void:
	var shift := players[1].preferences.sample(input,true)
	var flags := int(input.handbrake)+2*int(input.boost)+4*int(request_reset)
	var data := PackedByteArray([roundi(255*input.gas),roundi(255*input.brake),roundi(127*(1+input.steer)),flags,1+shift])
	if data!=last_input or clock%12==0:
		link.send(Link.CONTROL,data)
		last_input = data
	request_reset = false

func _receive(packet: PackedByteArray) -> bool:
	if not link.hosting:
		if packet[0]==Link.PROP and ready_to_race:
			return replica.place_prop(packet.slice(1),players[0].level)
		if packet[0]!=Link.SNAPSHOT or not replica.accept(packet.slice(1)):
			return false
		replica.apply(self)
		if players[1].rival_lights:
			_remote_lights()
		ready_to_race = true
		return true
	if not ready_to_race:
		if packet[0]!=Link.READY or packet.size()!=2 or packet[1]>1:
			return false
		players[1].preferences.values.auto1 = int(packet[1])
		ready_to_race = true
		for game in players:
			game.set_physics_process(true)
		return true
	if packet[0]!=Link.CONTROL or packet.size()!=6 or packet[3]>254 or packet[4]>7 or packet[5]>2:
		return false
	players[1].preferences.remote = packet.slice(1)
	if packet[4]&4 and players[1].race.state==Race.RUNNING:
		players[1].set_meta("reset_requested",true)
	return true

# The existing LAN frame carries the two human gears, but no brake
# switches or CPU gears. Estimate other cars from consecutive samples.
func _remote_lights() -> void:
	var lamps := players[1].rival_lights
	var dt := (replica.frame[State.TICK]-replica.previous[State.TICK])/Engine.physics_ticks_per_second
	lamps.remote.resize(6)
	for i in 6:
		if i<2 and lamps.brakes_only:
			continue
		var j := State.VEHICLES+i*State.BODY
		var v := Vector2(replica.frame[j+State.VX],replica.frame[j+State.VZ])
		var before := Vector2(replica.previous[j+State.VX],replica.previous[j+State.VZ])
		var yaw := replica.frame[j+State.RY]
		var speed := -v.dot(Vector2(sin(yaw),cos(yaw)))
		var braking := dt>0 and before.length()-v.length()>10.0*dt
		if i==0:
			players[0].rear_lights.pedal = braking
		elif i==1:
			lamps.input(input,players[1].car.reversing,not players[1].preferences.values.auto0,speed>2)
		else:
			lamps.remote[i] = int(braking)*Drive.RearLights.BRAKE | int(speed< -0.5)*Drive.RearLights.REVERSE

func _physics_process(dt: float) -> void:
	if ending or loading.waiting_for_grid:
		return
	# The host waits for both displays. READY must precede all guest inputs.
	if clock==0:
		link.last_packet = Time.get_ticks_msec()
		if not link.hosting:
			link.send(Link.READY,PackedByteArray([players[1].preferences.values.auto0]))
	for packet in link.poll(Link.TIMEOUT if ready_to_race else Link.LOAD_TIMEOUT):
		if not _receive(packet):
			link.close("DATENFEHLER")
			break
	if link.failure:
		_leave()
		return
	clock += 1
	if not link.hosting:
		_command()
	if not ready_to_race:
		return
	if link.hosting:
		if request_reset:
			players[0].set_meta("reset_requested",true)
			request_reset = false
		super(dt)
		if clock%maxi(1,Engine.physics_ticks_per_second/State.RATE)==0:
			link.send(Link.SNAPSHOT,State.encode(self,clock))
			replica.send_props(link,players[0].level)
	else:
		replica.present(self,dt)
		_sync()
		for player in players:
			_present(player,dt)
		overlay.queue_redraw()

func _present(game: Drive, dt: float) -> void:
	var car := game.car
	var race := game.race
	var warning := game.signs.tile
	game._camera_step(dt)
	game.signs.tile = warning
	var grid := race.state==Race.GRID
	# Keep particles and the start lights moving between two network frames.
	game._advance_course(dt,grid)
	game.trails.advance_tracks(dt)
	if game.returning and not grid and game.returning.take_burst():
		if game.fx:
			game.fx.restart_sound(Vector3.ZERO)
		game.trails.recovery(car,car.height,game.level.reflected,game.returning.elapsed-Drive.ReturnPath.CUE)
	if car.visible and not grid:
		var current := Drive.Frame.new(car.systems.tick,0)
		game.trails.sample(car,current,game.footprint)
	else:
		game.trails.interrupt()
