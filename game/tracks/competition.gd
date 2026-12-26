extends Control
## Single-player rules for VQT3 imports. Physics remains in drive.gd.
const Field = preload("field.gd")
const Turbo = preload("turbo.gd")
const Level = preload("level.gd")
const Fleet = preload("fleet.gd")
const MODES := ["Einzelrennen","Meisterschaft","Zeitrennen","Verfolgermodus"]
const SKILL := ["Einsteiger","Amateur","Profi","Spiegel"]
enum {TIMES, HEAT, TOTAL, REVIEW}
# 0x419286 looks up the course by class and round in the table at
# 0x498438. Omit the unused padding at the ends of the first two rows.
const CUP_TRACKS := [
	[0,1,2,3,4],
	[3,2,0,4,1,5],
	[4,3,5,1,0,2,6],
	[5,0,4,6,2,1,3],
]
const RETRIES := 3
const LABELS := ["Modus","Strecke","Wagen","Runden","Klasse","Hindernisse"]
enum {FREE, MENU, GRID, RUNNING, PAUSED, RESULTS}
enum {SINGLE, CUP, TRIAL, PURSUIT}
var state := FREE
var mode := SINGLE
var previous := FREE
var cursor := 0
var track := 0
var cup_round := 0
var slot := 0
var laps := 3
var skill := 0
var obstacles := true
var host
var field: Field
var points := [0,0,0,0,0,0]
var time := 0.0
var lap_start := 0.0
var best := INF
const Records = preload("../classic/records.gd")
var records: Records
var fastest_lap := INF
var lap_notice := -INF
var total_notice := -INF
var countdown := 0.0
var duration := Fleet.Rules.START_SECONDS
var grid_motion := 0.0
var light := -1
var unlock := 0
var config := ConfigFile.new()
var save_path := "user://serie.cfg"
var duel := false
var duel_place := 1
var duel_overview := false
var second_model := -1
var show_ghost := true
var ghost: Node3D
var samples := PackedVector4Array()
var recording := PackedVector4Array()
var last_lap := 0.0
var lap_times := PackedFloat64Array()
var finish_age := 0.0
var focus := -1
var cup_scored := false
var cup_page := TIMES
var retries := RETRIES
var quit_selected := false
var review_age := 0.0
# 0x41fe9c and 0x438260. Radius 800 at 800x600, closing in about
# 50 simulation ticks in the captured race. Stretch to the viewport.
const CLOSE_TICKS := 50
const RETRY_DELAY := 20
var close_age := -1.0
var cup_boxes := PackedInt32Array([0,1,2,3,4,5])
var heat := [0,0,0,0,0,0]
var totals: Array[int] = []
var qualified := false
var finish_grid := Transform3D.IDENTITY
const FINISH_SECONDS := 120.0/36
var result := ""
var held_pose := Transform3D.IDENTITY
var held_velocity := Vector3.ZERO
var held_spin := Vector3.ZERO
var frozen := false
enum {RESUME, RESTART, LEAVE, CD}
var pause_row := RESUME
var confirming := false
var random_cd := false
var focus_delay := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/menu/records.res"):
		records = load("res://assets/menu/records.res")
	if config.load(save_path) == OK:
		unlock = clampi(int(config.get_value("cup","class",0)),0,3)

func available() -> bool:
	return host.imported and host.level and host.level.route.size()>3

func menu() -> void:
	if not available():
		return
	if celebration() and totals[0]==0:
		skill = mini(3,skill+1)
	if state==RESULTS and host.fx:
		host.fx.signal_player.stop()
	if host.overview or host.inspect_car:
		host.restore()
	slot = maxi(0,Fleet.ORDER.find(host.model-3))
	track = host.index
	cursor = 0
	focus = -1
	state = MENU
	host.car.freeze = true
	host.hud.panel.warning = -1
	queue_redraw()

func select(delta: int) -> void:
	match cursor:
		0: mode = posmod(mode+delta,4)
		1:
			if mode != CUP:
				track = posmod(track+delta,7)
		2: slot = posmod(slot+delta,Fleet.ORDER.size())
		3: laps = 1+posmod(laps-1+delta,9)
		4: skill = posmod(skill+delta,unlock+1)
		5: obstacles = not obstacles

func can_restart() -> bool:
	return mode!=CUP or retries>0

# 0x42156e skips the restart row when no reserve tyres remain.
# The two seats share this selection but apply the decision together.
func pause_action(code: Key) -> int:
	if confirming:
		if code in [KEY_ESCAPE,KEY_N,KEY_P]:
			confirming = false
		elif code==KEY_J:
			confirming = false
			if pause_row==LEAVE or (pause_row==RESTART and can_restart()):
				return pause_row
		return -1
	if code in [KEY_UP,KEY_DOWN]:
		var delta := 1 if code==KEY_DOWN else -1
		pause_row = posmod(pause_row+delta,4)
		if pause_row==RESTART and not can_restart():
			pause_row += delta
	elif code in [KEY_LEFT,KEY_RIGHT] and pause_row==CD:
		# No audio CD mounted. The Windows menu still accepts -1 and 0.
		random_cd = code==KEY_LEFT
	elif code in [KEY_ESCAPE,KEY_P] or (code==KEY_ENTER and pause_row==RESUME):
		return RESUME
	elif code==KEY_8 or (code==KEY_R and can_restart()):
		pause_row = LEAVE if code==KEY_8 else RESTART
		confirming = true
	elif code==KEY_ENTER and pause_row in [RESTART,LEAVE]:
		confirming = true
	return -1

func resume_race() -> void:
	state = previous
	host.car.freeze = frozen
	host.car.linear_velocity = held_velocity
	host.car.angular_velocity = held_spin

func input_key(code: Key) -> bool:
	if close_age>=0:
		return true
	if state == FREE:
		if code == KEY_ENTER and available():
			menu()
			return true
		return false
	var back := code in [KEY_ESCAPE,KEY_8,KEY_P]
	if state == MENU:
		if back:
			state = FREE
			field = null
			host.choose(host.index)
		elif code == KEY_ENTER:
			reset_series()
			start()
		elif code in [KEY_UP,KEY_DOWN]:
			cursor = posmod(cursor+(1 if code == KEY_DOWN else -1),6)
		elif code in [KEY_LEFT,KEY_RIGHT]:
			select(1 if code == KEY_RIGHT else -1)
	elif state == RESULTS:
		if retry_menu() and retries>0 and code in [KEY_UP,KEY_DOWN]:
			quit_selected = not quit_selected
		elif mode==CUP and code==KEY_ENTER:
			_advance_cup()
		elif mode in [SINGLE,PURSUIT] and code==KEY_J:
			start()
		elif mode in [SINGLE,PURSUIT] and code==KEY_N:
			menu()
		elif back or code == KEY_ENTER:
			menu()
	elif state == PAUSED:
		match pause_action(code):
			RESUME: resume_race()
			LEAVE: menu()
			RESTART:
				if mode==CUP:
					retries -= 1
				start()
	elif back:
		suspend()
	queue_redraw()
	return true

func suspend() -> void:
	pause_row = RESUME
	confirming = false
	previous = state
	state = PAUSED
	held_pose = host.car.transform
	frozen = host.car.freeze
	held_velocity = host.car.linear_velocity
	held_spin = host.car.angular_velocity
	host.car.freeze = true

func record_key() -> String:
	return "%d-%d-%d" % [track,int(skill==3),int(obstacles)]

func cup_length() -> int:
	return CUP_TRACKS[skill].size()

func cup_track(round_index: int) -> int:
	return CUP_TRACKS[skill][round_index]

func has_next_course() -> bool:
	return cup_round+1<cup_length()

func reset_series() -> void:
	cup_round = 0
	points.fill(0)
	retries = RETRIES
	cup_boxes = PackedInt32Array([0,1,2,3,4,5])

func start() -> void:
	if mode==CUP:
		track = cup_track(cup_round)
	focus = -1
	cup_scored = false
	cup_page = TIMES
	quit_selected = false
	review_age = 0
	close_age = -1
	qualified = false
	if host.fx:
		host.fx.signal_player.stop()
	host.inspect_car = false
	if not host.choose(track,skill==3):
		state = MENU
		return
	host.spawn(3+Fleet.ORDER[slot])
	if host.car.handling:
		host.car.handling.select_class(skill)
	host.car.freeze = true
	field = Field.new()
	field.lap_limit = laps
	if mode==CUP:
		field.boxes = cup_boxes.duplicate()
		if host.seat==2:
			field.boxes[0] = cup_boxes[1]
	field.bump.connect(host.bump)
	field.knockout.connect(host.knockout)
	field.impact.connect(host.trails.explosions.impact)
	field.rail_sound.connect(host.rail_sound)
	field.hazard_sound.connect(host.hazard_sound)
	field.pressed.connect(host.pressed)
	if host.fx:
		field.impact.connect(host.fx.rival_impact)
		field.landing_sound.connect(host.fx.landing)
		field.restart_sound.connect(host.fx.restart_sound)
	field.setup(host.level,host.fleet,Fleet.ORDER[slot],mode==TRIAL or (duel and second_model<0),skill,second_model)
	if duel and second_model<0 and host.car.handling:
		# The second view has its own lap counter but uses the same engine table.
		host.car.handling.prepare(2 if mode==TRIAL else 6,2)
	if host.fx:
		host.fx.rivals(host.fleet,field)
	if field.line.length < 50:
		menu()
		return
	var side := 0.0 if mode==TRIAL and not duel else Field.SIDE
	if host.seat==2 and mode!=CUP:
		side = -side
	if field.boxes[0]%2:
		side = -side
	var grid := field.grid_pose(host.level,side,field.progress[0])
	finish_grid = field.grid_pose(host.level,0,0)
	var yaw := grid.basis.get_euler().y
	host.car.reset_at(grid.origin+Vector3.UP*(host.car.height+0.16),0,yaw)
	host.car.reset_physics_interpolation()
	host.camera.reset(yaw)
	host.camera.grid()
	host.camera.ground_y = grid.origin.y
	host.restored_at = grid.origin
	host.weather.enabled = obstacles or mode==CUP
	for actor in host.level.actors:
		if actor.kind in [300,302,303,304,305,357]:
			actor.visible = host.weather.enabled
	duration = maxf(0.5,host.fleet.rules.countdown_seconds) if host.fleet.rules else Fleet.Rules.START_SECONDS
	countdown = duration
	# The start clock resets before the last grid frame's POS update.
	grid_motion = (ceili(duration*Level.Moving.FPS-1e-5)-1)/Level.Moving.FPS
	light = -1
	time = 0
	lap_start = 0
	last_lap = 0
	lap_times.clear()
	lap_notice = -INF
	total_notice = -INF
	fastest_lap = records.best(config,track,true) if records else INF
	finish_age = 0
	focus_delay = 0
	ghost = null
	samples = PackedVector4Array()
	recording.clear()
	best = float(config.get_value(record_key(),"best",INF))
	if mode == TRIAL and not duel:
		var stored = config.get_value(record_key(),"ghost",PackedVector4Array())
		if stored is PackedVector4Array and stored.size()<=18000:
			samples = stored
		var id := clampi(int(config.get_value(record_key(),"model",Fleet.ORDER[slot])),0,10)
		ghost = Field.vehicle(host.fleet,id,true)
		host.level.add_child(ghost)
		ghost.hide()
	state = GRID
	if host.car.handling and mode!=TRIAL:
		host.car.handling.place_bonus = 1.0
	queue_redraw()

func ghost_step() -> void:
	var age := time-lap_start
	if recording.size()<18000 and recording.size()<=int(age*20):
		var p: Vector3 = host.car.position-Vector3.UP*host.car.height
		recording.append(Vector4(p.x,p.y,p.z,host.car.rotation.y))
	var i := int(age*20)
	ghost.visible = show_ghost and i+1<samples.size() and samples[i].is_finite() and samples[i+1].is_finite()
	if ghost.visible:
		var a := samples[i]
		var b := samples[i+1]
		var t := age*20-i
		var p := a.lerp(b,t)
		ghost.position = Vector3(p.x,p.y,p.z)
		ghost.rotation.y = lerp_angle(a.w,b.w,t)

func update_records() -> void:
	# The original tables cover completed three-lap races, not elimination
	# or custom distances. The ghost remains specific to the trial settings.
	if not records or mode==PURSUIT or laps!=3:
		return
	if last_lap<fastest_lap:
		fastest_lap = last_lap
		lap_notice = time
	if lap_times.size()!=3:
		return
	if time<records.best(config,track,false):
		total_notice = time
	var driver := 1 if duel and host.seat==2 else 0
	var changed := records.insert(config,track,false,driver,time)
	for seconds in lap_times:
		if records.insert(config,track,true,driver,seconds):
			changed = true
	if changed and config.save(save_path)!=OK:
		push_warning("Rekorde konnten nicht gespeichert werden")

# 0x441200. Advance on the race clock so pausing also freezes the blink.
func record_notice(start: float) -> bool:
	if not is_finite(start) or state not in [RUNNING,RESULTS,PAUSED]:
		return false
	var tick := floori((time+finish_age-start)*36+1e-6)
	return tick>=0 and tick<=80 and tick%16<8

func complete_lap() -> void:
	last_lap = time-lap_start
	lap_times.append(last_lap)
	update_records()
	if mode == TRIAL and not duel and last_lap < best and recording.size() < 18000:
		best = last_lap
		samples = recording.duplicate()
		config.set_value(record_key(),"best",best)
		config.set_value(record_key(),"ghost",samples)
		config.set_value(record_key(),"model",Fleet.ORDER[slot])
		config.save(save_path)
		for j in 5:
			var part: MeshInstance3D = ghost.get_child(j)
			var n: int = Fleet.ORDER[slot]*5+j
			part.mesh = host.fleet.meshes[n]
			part.position = host.fleet.offsets[n]+Vector3.UP*host.car.radius
			part.set_meta("mount",part.position)
	recording.clear()
	lap_start = time
	field.completed += 1
	if mode != PURSUIT and field.completed >= laps:
		finish()

func show_finish() -> bool:
	if state!=RESULTS or finish_age>=FINISH_SECONDS:
		return false
	var data = host.hud.panel.instruments
	return data!=null and data.laurels!=null

func rolling() -> bool:
	return show_finish() and mode in [SINGLE,CUP,TRIAL] and not host.car.freeze

func results_view() -> bool:
	if duel:
		return state==RESULTS and duel_overview
	return state==RESULTS and mode in [SINGLE,CUP,PURSUIT] and not show_finish()

func retry_menu() -> bool:
	return state==RESULTS and mode==CUP and cup_page==REVIEW and not qualified

func celebration() -> bool:
	return state==RESULTS and mode==CUP and cup_page==REVIEW and qualified

func standings() -> bool:
	return results_view() and (mode!=CUP or cup_page!=REVIEW)

func show_table() -> bool:
	if celebration():
		return host.hud.panel.paint!=null and host.hud.panel.board.ceremony.trophies!=null
	if retry_menu():
		return host.hud.panel.paint!=null and host.hud.panel.board.has_retry()
	if not standings() or not host.hud.panel.paint or not host.hud.panel.board.texture:
		return false
	return cup_page==TIMES or host.hud.panel.board.has_scores()

func moving_rivals() -> bool:
	if duel and second_model<0:
		return false
	if duel and mode==TRIAL:
		return field.finish_times[1]<0
	if mode==PURSUIT:
		return field.order.size()>1
	if mode not in [SINGLE,CUP] or field.racers.is_empty():
		return false
	var last_time := field.finish_times[field.order.back()]
	return not cup_scored if last_time<0 else field.race_clock-last_time<FINISH_SECONDS

func next_racer() -> int:
	if not field.racers.is_empty():
		for i in field.order:
			if field.finish_times[i]<0:
				return i
	return -1

# In pursuit the Windows camera watches the last remaining challenger
# (0x438100). Wait 21 ticks before following a change of position.
func _pursuit_focus(dt: float) -> void:
	if not results_view() or field.order.size()<=1:
		focus = -1
		focus_delay = 0
		return
	var target: int = field.order.back()
	if focus==target:
		focus_delay = 0
		return
	focus_delay += dt
	if not field.order.has(focus) or focus_delay>=21.0/36-1e-8:
		focus = target
		focus_delay = 0

func _update_focus() -> void:
	var target := next_racer()
	if mode==CUP and not duel and target<0:
		_score_cup()
	if not results_view() or cup_scored:
		focus = -1
		return
	# Stay with this driver through overtakes. The board independently
	# reveals every arrival, including several finishes in the same step.
	if focus<0 or field.finish_times[focus]>=0:
		focus = target

func awarded() -> bool:
	var place := duel_place if duel else field.order.find(0)+1
	return mode!=TRIAL and place>=1 and place<=(1 if mode==PURSUIT else 3)

func award_scale() -> float:
	if not show_finish() or not awarded():
		return 0.0
	return minf(1.0,floorf(finish_age*36+1e-6)*0.04)

func finish() -> void:
	if duel:
		var shared: Field = field.duel_field if field.duel_field else field
		duel_place = shared.pursuit_place(host.seat-1)
	state = RESULTS
	finish_age = 0
	if show_finish() and awarded() and host.fx and not host.fx.muted:
		host.fx.play_signal(2)
	if not rolling():
		host.car.freeze = true
	if mode!=PURSUIT:
		field.finish_times[0] = time
		if field.duel_field:
			field.duel_field.finish_times[1] = time
	var place := duel_place if duel else field.order.find(0)+1
	result = "Platz %d    ·    %.2f s" % [place,time]
	if duel:
		return
	if mode == PURSUIT:
		result = "Ausgeschieden   ·   Platz %d" % field.pursuit_place(0) if field.eliminated else "Überlebt!   ·   Platz 1"
	elif mode == TRIAL:
		result = "Bestzeit    %.2f s" % best
	elif mode == CUP and next_racer()<0:
		_score_cup()
	queue_redraw()

func _score_cup() -> void:
	if cup_scored:
		return
	cup_scored = true
	var rules: Fleet.Rules = host.fleet.rules
	var awards: PackedInt32Array = rules.places if rules and rules.places.size()==6 else host.fleet.places
	# 0x42139c checks the second driver's finish before offering a retry.
	qualified = field.order.find(0)<3 or (duel and field.order.find(1)<3)
	totals.clear()
	for i in field.order.size():
		var driver := field.order[i]
		heat[driver] = awards[i]
		if qualified:
			points[driver] += awards[i]
		totals.append(i)
	# 0x439b71 keeps equal scores in driver slot order.
	totals.sort_custom(func(a,b): return a<b if points[a]==points[b] else points[a]>points[b])

# Commit promotion only when the final total is accepted (0x439bae).
func _complete_series() -> void:
	if totals[0]!=0:
		result = "Gesamtplatz %d   ·   %d Punkte" % [totals.find(0)+1,points[0]]
		return
	result = "Meisterschaft gewonnen!"
	if skill==3:
		config.set_value("cup","mirror_complete",true)
		config.set_value("cup","selected",3)
	else:
		var next := skill+1
		if unlock<next:
			unlock = next
			result += "   ·   "+SKILL[unlock]+" frei"
		config.set_value("cup","class",unlock)
		config.set_value("cup","selected",next)
	config.save(save_path)

func _advance_cup() -> void:
	match cup_page:
		TIMES:
			# Enter accepts the running order for unplaced rivals (0x42142e).
			_score_cup()
			focus = -1
			finish_age = maxf(finish_age,FINISH_SECONDS)
			cup_page = HEAT
		HEAT:
			cup_page = TOTAL if qualified else REVIEW
		TOTAL:
			if not has_next_course():
				_complete_series()
				host.begin_parade()
				cup_page = REVIEW
				return
			# 0x422519. The winner starts in box five, the last car in zero.
			for i in field.order.size():
				cup_boxes[field.order[i]] = field.order.size()-1-i
			cup_round += 1
			start()
		REVIEW:
			# 0x420d83 delays a retry before closing the picture.
			quit_selected = qualified or quit_selected or retries==0
			host.car.freeze = true
			close_age = 0

func close_tick() -> int:
	if close_age<0:
		return -1
	return maxi(0,floori(close_age*36+1e-6)-(0 if quit_selected else RETRY_DELAY))

func _close_picture() -> void:
	var tick := close_tick()
	if tick<=0:
		return
	var radius := 16.0*(CLOSE_TICKS-tick)
	if radius<=0:
		draw_rect(Rect2(0,0,1280,720),Color.BLACK)
		return
	# Match the 4:3 mask in normalized screen coordinates. Two strips
	# cover the regions outside the aperture, including top and bottom.
	for side in [-1,1]:
		var edge := PackedVector2Array()
		for y in range(0,721,6):
			var dy := (y-360)/1.2
			var width := sqrt(maxf(0,radius*radius-dy*dy))*1.6
			edge.append(Vector2(640+side*width,y))
		edge.append(Vector2(640+side*1281,720))
		edge.append(Vector2(640+side*1281,0))
		draw_colored_polygon(edge,Color.BLACK)

# Windows 0x4177f6 compares the reset race clock with the previous
# sample. POS advances again only when the race catches up (0x420cf6).
func motion_time() -> float:
	if state==FREE:
		return host.level.clock
	if state==GRID:
		return minf(grid_motion,host.level.clock)
	return maxf(grid_motion,time+finish_age)

# 0x44296a samples the current position on the uninterrupted race
# clock, including the lights. A pause or respawn does not restart it.
func _sample_place(clock: float) -> void:
	if mode==TRIAL or not host.car.handling:
		return
	var place := duel_place if duel else field.order.find(0)+1
	host.car.handling.sample_place(clock*Turbo.RATE,place)

func step(dt: float) -> bool:
	if state == FREE:
		return true
	queue_redraw()
	if state==PAUSED:
		# Jolt may publish one pending step after the pause key arrived.
		if host.car.transform!=held_pose:
			host.car.transform = held_pose
			host.car.reset_physics_interpolation()
		return false
	if state == GRID:
		countdown -= dt
		_sample_place(duration-maxf(countdown,0))
		var stage := mini(3,floori(4*(1.0-countdown/duration)+1e-8)-1)
		if light!=stage:
			light = stage
			if light>0 and host.fx and host.seat!=2:
				host.fx.signal_light(light==3)
		if countdown<=1e-8:
			state = RUNNING
			host.car.freeze = false
			# The first motor command is sampled at green.
			if host.car.handling:
				host.car.handling.phase = maxf(0,1.0-dt*Turbo.RATE)
		return false
	if state == RESULTS:
		if close_age>=0:
			close_age += dt
			if close_tick()>CLOSE_TICKS:
				close_age = -1
				if quit_selected:
					menu()
				else:
					retries -= 1
					start()
			return false
		finish_age += dt
		if cup_page==REVIEW:
			review_age += dt
			if celebration():
				return true
		if not rolling():
			host.car.freeze = true
		# A rival can cross after the player's clock has stopped. Keep the
		# original finish order and record real times, including late arrivals.
		if moving_rivals():
			field.advance(dt,host.level,host.car,skill,mode==PURSUIT)
		if mode==PURSUIT and (not duel or duel_overview):
			_pursuit_focus(dt)
		elif mode in [SINGLE,CUP] and (not duel or duel_overview):
			_update_focus()
		return rolling()
	if state != RUNNING:
		return false
	time += dt
	_sample_place(duration+time)
	if time>=50.0/36:
		light = -1
	var before: Vector3 = host.car.position
	var velocity := field.advance(dt,host.level,host.car,skill,mode==PURSUIT,
		host.flight_velocity if host.jump>=0 else Vector3.INF,host.elapsed_time)
	if host.jump>=0:
		host.flight_path += host.car.position-before
		host.flight_velocity = velocity
	if mode == TRIAL and not duel:
		ghost_step()
	var standings: Field = field.duel_field if field.duel_field else field
	var driver := 1 if host.seat==2 else 0
	if mode == PURSUIT and (driver in standings.dropped or standings.order.size()==1):
		finish()
	elif (standings.racers[1].laps>field.completed if field.duel_field and not standings.racers.is_empty() else field.lap_complete()):
		complete_lap()
	return state==RUNNING

func label(x: int,y: int,s: String,size := 22,color := Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func box(x: int,y: int,w: int,h: int) -> void:
	draw_rect(Rect2(x,y,w,h),Color("0a1625ed"))
	draw_rect(Rect2(x,y,w,4),Color("43e8bb"))

func grid_tick() -> int:
	return floori(200*(1.0-countdown/duration)+1e-6) if state==GRID else -1

func show_arrow() -> bool:
	# 0x437a02, also applied separately to each half of a split screen.
	var tick := grid_tick()
	return tick>=60 and tick<130 and (tick&8)==0

func _cup_table() -> void:
	var mint := Color("43e8bb")
	var gold := Color("ffbe37")
	var rows := field.order if cup_page==HEAT else totals
	var values := heat if cup_page==HEAT else points
	var x := 358
	if not qualified and cup_page==REVIEW:
		box(x,220,564,248)
		label(x+26,271,"PLATZ %d    /    TOP 3 ERFORDERLICH" % (field.order.find(0)+1),23,gold)
		label(x+26,330,"Verbleibende Versuche    %d" % retries,22)
		label(x+26,404,"Enter   Neuer Versuch       Esc   Menü" if retries and not quit_selected else "Enter   Rennmenü",20,mint)
		return
	box(x,126,564,458)
	label(x+26,174,"MEISTERSCHAFT    /    %d VON %d" % [cup_round+1,cup_length()],23,mint)
	label(x+26,211,result if cup_page==REVIEW else ("Streckenergebnis" if cup_page==HEAT else "Punkte gesamt"),21,gold)
	for j in rows.size():
		var i: int = rows[j]
		var y := 260+j*42
		var ink := mint if i==0 else Color.WHITE
		if i==0:
			draw_rect(Rect2(x+16,y-27,532,38),Color("254052"))
		label(x+26,y,str(j+1),22,ink)
		label(x+74,y,host.fleet.names[field.models[i]]+("   ·   Du" if i==0 else ""),22,ink)
		draw_string(ThemeDB.fallback_font,Vector2(x+415,y),"%d Pkt." % values[i],HORIZONTAL_ALIGNMENT_RIGHT,118,22,ink)
	label(x+26,546,"Enter   Rennmenü" if cup_page==REVIEW else "Enter   Weiter       Esc   Menü",20,gold)

func _draw() -> void:
	if state == FREE:
		return
	var mint := Color("43e8bb")
	var gold := Color("ffbe37")
	if state == MENU:
		box(280,97,720,512)
		label(316,157,"VOLLQUER    /    RENNEN",33,mint)
		var values := [MODES[mode],"%d Strecken" % cup_length() if mode==CUP else host.hud.titles[track],host.fleet.names[Fleet.ORDER[slot]],
			"Ausscheidung" if mode==PURSUIT else str(laps),SKILL[skill] + ("   ·   Cup gewinnen" if not unlock else ""),
			"Immer an" if mode==CUP else ("An" if obstacles else "Aus")]
		for i in 6:
			var y := 219+i*49
			if i==cursor:
				draw_rect(Rect2(304,y-31,670,44),Color("254052"))
			label(323,y,LABELS[i],21,gold if i==cursor else Color.WHITE)
			label(552,y,("‹  "+values[i]+"  ›") if i==cursor else values[i],22,mint)
		label(316,544,"↑ ↓   Auswahl      ← →   Ändern      Enter   Start",20)
		label(316,581,"Esc   Freie Fahrt",18,gold)
		return
	if state == PAUSED:
		if duel:
			return
		if not host.hud.panel.paint or not host.hud.panel.board.has_pause():
			box(440,240,400,230)
			if confirming:
				label(488,361,("Neustart?" if pause_row==RESTART else "Beenden?")+"   J / N",24)
				return
			var restart := "Neustart (%d)" % retries if mode==CUP else "Neustart"
			var items := ["Weiter",restart,"Beenden","CD-Titel   "+("Zufällig" if random_cd else "Normal")]
			for i in items.size():
				var ink := Color.DIM_GRAY if i==RESTART and not can_restart() else (gold if pause_row==i else Color.WHITE)
				label(488,299+i*42,items[i],23,ink)
			return
	if state == RESULTS:
		if close_age>=0:
			_close_picture()
			return
		if show_finish() or show_table():
			return
		if mode==CUP and cup_page!=TIMES:
			_cup_table()
			return
		box(300,130,680,440)
		label(333,190,result,26,gold)
		if mode==TRIAL:
			label(333,262,"Gesamt   %.2f s       Letzte Runde   %.2f s" % [time,last_lap])
		else:
			for j in field.order.size():
				var i: int = field.order[j]
				if results_view() and not field.racers.is_empty() and field.finish_times[i]<0:
					break
				label(336,245+j*42,"%d    %s%s" % [j+1,host.fleet.names[field.models[i]],"   ·   Du" if i==0 else ""],22,mint if i==0 else Color.WHITE)
		var prompt := "Enter   Rennmenü"
		if mode==SINGLE:
			prompt = "Nochmal fahren?    J    Ja        N / Enter    Menü"
		elif mode==CUP:
			prompt = "Enter   Streckenpunkte       Esc   Menü"
		label(333,531,prompt,21,gold)
		return
	host.hud.panel.start_lights(self,light,Vector2(640,92),1.2)
	var detail := "Runde   %d / %d" % [mini(field.completed+1,laps),laps]
	if mode==PURSUIT:
		detail = "Sie sind Letzter!" if field.last_driver==0 else "%d übrig" % field.order.size()
	elif mode==TRIAL and best < INF:
		detail += "     Bestzeit   %.2f" % best
	if not host.hud.panel.paint or (mode==PURSUIT and not host.hud.panel.pursuit.texture) \
			or (mode!=PURSUIT and (laps!=3 or (mode==TRIAL and best<INF))):
		box(16,222,346,56)
		label(32,259,detail,20,gold)
	# Windows reveals eight pixels per tick across a 1000-pixel diagonal.
	var tick := grid_tick()
	if tick>=0 and tick<63:
		var center := Vector2(640,360)
		var radius := center.length()*tick/62.5
		draw_arc(center,radius+380,0,TAU,161,Color.BLACK,760)
