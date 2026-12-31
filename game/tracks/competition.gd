extends Control
## Single-player rules for VQT3 imports. Physics remains in drive.gd.
const Field = preload("field.gd")
const Turbo = preload("turbo.gd")
const Level = preload("level.gd")
const Fleet = preload("fleet.gd")
const MODES := ["Einzelrennen","Meisterschaft","Zeitrennen","Verfolgermodus"]
const SKILL := ["Einsteiger","Amateur","Profi","Spiegel"]
enum {TIMES, HEAT, TOTAL, REVIEW, DUEL_FINAL}
# 0x419286 looks up the course by class and round in the table at
# 0x498438. Omit the unused padding at the ends of the first two rows.
const CUP_TRACKS := [
	[0,1,2,3,4],
	[3,2,0,4,1,5],
	[4,3,5,1,0,2,6,Level.GERMANY],
	[5,0,4,6,2,1,3,Level.GERMANY],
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
const Trial = preload("time_trial.gd")
var trial: Trial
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
var network := false
var duel_place := 1
var duel_overview := false
var second_model := -1
var show_ghost := true
var ghost: Node3D
var last_lap := 0.0
var lap_times := PackedFloat64Array()
const FINISH_SECONDS := 2.0
var finish_age := 0.0
var table_delay := FINISH_SECONDS
# Keep tracking the next finisher while a fixed camera is selected.
# LAN transmits the automatic target, independent of each screen.
const FOLLOW := 3
var result_camera := FOLLOW
var table_hidden := false
var auto_focus := -1
var focus: int:
	get: return auto_focus if result_camera==FOLLOW else -1
	set(value): auto_focus = value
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
				track = posmod(track+delta,Level.course_count())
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
		random_cd = code==KEY_LEFT
		if host and host.preferences:
			var choice := -1 if random_cd else 0
			host.preferences.values.track = choice
			if host.music:
				host.music.configure(bool(host.preferences.values.cd),choice)
			config.set_value("options","track",choice)
			if config.save(save_path)!=OK:
				push_warning("Titelwahl konnte nicht gespeichert werden")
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

# Scan code 0x29 is the physical key left of 1 (German dead key ^).
static func result_code(event: InputEventKey) -> Key:
	return KEY_ASCIICIRCUM if event.physical_keycode==KEY_QUOTELEFT else event.keycode

func fixed_camera() -> int:
	return 0 if result_camera==FOLLOW else result_camera

func next_camera() -> void:
	# 0x4214e1 cycles 0..3. 0x437306 falls back to the first fixed
	# view when the follow camera no longer has a driver.
	if result_camera==FOLLOW and auto_focus<=0:
		result_camera = 0
	result_camera = (result_camera+1) % 4
	if result_camera==FOLLOW and auto_focus<=0:
		result_camera = 0

func result_key(code: Key) -> bool:
	if not standings() or cup_page==DUEL_FINAL or close_age>=0:
		return false
	if code==KEY_TAB:
		next_camera()
	elif code in [KEY_ASCIICIRCUM,KEY_QUOTELEFT]:
		table_hidden = not table_hidden
	else:
		return false
	queue_redraw()
	return true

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
		if result_key(code):
			return true
		if retry_menu() and retries>0 and code in [KEY_UP,KEY_DOWN]:
			quit_selected = not quit_selected
		elif mode==CUP and code==KEY_ENTER:
			_advance_cup()
		elif mode in [SINGLE,TRIAL,PURSUIT] and code==KEY_J:
			start()
		elif mode in [SINGLE,TRIAL,PURSUIT] and code==KEY_N:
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

func cup_length() -> int:
	return mini(CUP_TRACKS[skill].size(),Level.course_count())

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
	result_camera = FOLLOW
	table_hidden = false
	cup_scored = false
	cup_page = TIMES
	quit_selected = false
	review_age = 0
	close_age = -1
	qualified = false
	if host.fx:
		host.fx.signal_player.stop()
	host.inspect_car = false
	if not host.choose(track,skill==3,3+Fleet.ORDER[slot],true):
		state = MENU
		return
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
		field.landing_sound.connect(host.landing_sound)
		field.restart_sound.connect(host.restart_sound)
	field.setup(host.level,host.fleet,Fleet.ORDER[slot],mode==TRIAL or (duel and second_model<0),
			skill,second_model,host.free_line)
	if duel and second_model<0 and host.car.handling:
		# The second view has its own lap counter but uses the same engine table.
		host.car.handling.prepare(2 if mode==TRIAL else 6,2)
	if host.fx:
		host.fx.rivals(host.fleet,field)
	if field.line.length < 50:
		host.loading.finish(false)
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
	var seed_value: int = host.weather.Random.grid_seed(grid.origin.x)
	field.route_random.seed = seed_value
	field.collision_random = host.trails.explosions.collision_random
	field.collision_random.seed = seed_value
	if not duel:
		host.weather.random.seed = seed_value
	for actor in host.level.actors:
		if actor.kind in [300,302,303,304,305,357]:
			actor.visible = host.weather.enabled
	duration = maxf(0.5,host.fleet.rules.countdown_seconds) if host.fleet.rules else Fleet.Rules.START_SECONDS
	countdown = duration
	# The start clock resets before the last grid frame's POS update.
	grid_motion = (ceili(duration*Level.Moving.FPS-1e-5)-1)/Level.Moving.FPS
	light = 0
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
	trial = null
	host.hud.panel.board.clear_trial()
	if mode==TRIAL and not duel:
		trial = Trial.new()
		trial.begin(save_path,track,laps,skill==3)
		if show_ghost and trial.model>=0:
			ghost = Field.vehicle(host.fleet,trial.model,true)
			host.level.add_child(ghost)
			trial.dress(ghost,host.level.shade,host.level.layers.remap if host.level.layers else null)
			trial.play(ghost,0,0)
	field.begin_grid(host.car,mode==TRIAL and not duel)
	state = GRID
	if host.car.handling and mode!=TRIAL:
		host.car.handling.place_bonus = 1.0
	if not duel:
		host.finish_loading(true)
	queue_redraw()

func ghost_step() -> void:
	var progress := 0
	var score := 0
	if not field.racers.is_empty():
		progress = field.racers[0].section_progress()
		# VQG stores sections for both drivers. Preserve the Windows
		# comparison against the full score for legacy GST files.
		score = progress if track==Level.GERMANY else field.racers[0].score()
	var point: Vector3 = host.car.position-Vector3.UP*host.car.height
	trial.record(time,point,host.car.rotation,host.car.visible,progress)
	if ghost:
		trial.play(ghost,time,score)

func update_records() -> void:
	# The original tables cover completed three-lap races, not elimination
	# or custom distances. The ghost remains specific to the trial settings.
	if network or not records or mode==PURSUIT or laps!=3:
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
	lap_start = time
	field.completed += 1
	if mode != PURSUIT and field.completed >= laps:
		finish()

func show_finish() -> bool:
	if state!=RESULTS or finish_age>=FINISH_SECONDS-1e-8:
		return false
	var data = host.hud.panel.instruments
	return data!=null and data.laurels!=null

func rolling() -> bool:
	return state==RESULTS and mode in [SINGLE,CUP,TRIAL] and not celebration() \
			and (host.jump>=0 or not host.car.freeze)

func finish_view() -> bool:
	return state==RESULTS and mode in [SINGLE,CUP] and cup_page==TIMES and not results_view()

func results_view() -> bool:
	if duel:
		return state==RESULTS and duel_overview
	# Keep the award on its own timer. The brakes wait for it to end.
	if state!=RESULTS or show_finish():
		return false
	return mode not in [SINGLE,CUP] or cup_page!=TIMES or not rolling()

func stopped() -> void:
	host.car.freeze = true
	if not duel and mode in [SINGLE,CUP]:
		# Start the row animation and select a live driver on the same tick.
		table_delay = maxf(FINISH_SECONDS,finish_age)
		_update_focus()

func retry_menu() -> bool:
	return state==RESULTS and mode==CUP and cup_page==REVIEW and not qualified

func celebration() -> bool:
	return state==RESULTS and mode==CUP and cup_page==REVIEW and qualified

func standings() -> bool:
	return results_view() and (mode!=CUP or cup_page!=REVIEW)

func show_table() -> bool:
	if standings() and table_hidden:
		return false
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
	if last_time<0:
		return not cup_scored
	if field.race_clock-last_time<FINISH_SECONDS:
		return true
	for i in range(field.first_cpu,field.cars.size()):
		if field.effects[i].flight.jump>=0 or absf(field.speed[i])+absf(field.lateral[i])>0.01:
			return true
	return false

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
	if auto_focus==target:
		focus_delay = 0
		return
	focus_delay += dt
	if not field.order.has(auto_focus) or focus_delay>=21.0/36-1e-8:
		focus = target
		focus_delay = 0

func _update_focus() -> void:
	var target := next_racer()
	if mode==CUP and not duel and target<0:
		_score_cup()
	if not results_view() or cup_page!=TIMES:
		focus = -1
		return
	# The board and points update immediately. Hold the watched driver
	# for two seconds even if another car crosses during that interval.
	if auto_focus>0:
		var crossed := field.finish_times[auto_focus]
		if crossed<0 or field.race_clock-crossed<FINISH_SECONDS-1e-8:
			return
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
	table_delay = FINISH_SECONDS
	if show_finish() and awarded() and host.fx and not host.fx.muted:
		host.fx.play_signal(2)
	if not rolling():
		host.car.freeze = true
	else:
		host.parade_distance = field.progress[0]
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
		if ghost:
			# Capture the old time before a personal best replaces the file.
			var panel = host.hud.panel
			panel.board.compare_trial(panel.instruments,host.preferences.art if host.preferences else null,
					trial.initials,trial.best,time)
		var name: String = host.preferences.names[0] if host.preferences else "PL1"
		if trial.finish(time,Fleet.ORDER[slot],name)!=OK:
			push_warning("Geisterwagen konnte nicht gespeichert werden")
		result = "Bestzeit    %.2f s" % trial.best if trial.best<INF else "Zeitrennen"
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

func advance_results() -> void:
	table_hidden = false
	if cup_page in [TIMES,HEAT]:
		next_camera()

func _advance_cup() -> void:
	advance_results()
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
		var elapsed := duration-countdown
		field.settle_grid(host.car,elapsed,duration,skill,dt)
		_sample_place(minf(duration,elapsed))
		var stage := clampi(floori(4*(1.0-countdown/duration)+1e-8)-1,0,3)
		if light!=stage:
			light = stage
			if light>0 and host.fx and host.seat!=2:
				host.fx.signal_light(light==3)
		if countdown<=1e-8:
			state = RUNNING
			host.car.freeze = false
			field.release_grid(host.car,skill)
			if field.time_left>=Field.STEP-1e-9:
				field.advance(0,host.level,host.car,skill,mode==PURSUIT)
			if trial:
				ghost_step() # Seed the interval before the first GST sample.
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
		if mode==TRIAL and ghost and ghost.visible:
			trial.show_frame(ghost,time+finish_age)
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
	if host and host.hud.panel.hd:
		preload("../classic/lettering.gd").hint(self,Vector2(x,y),s,size,color)
		return
	draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func box(x: int,y: int,w: int,h: int) -> void:
	draw_rect(Rect2(x,y,w,h),Color("0a1625ed"))
	draw_rect(Rect2(x,y,w,4),Color("43e8bb"))

func grid_tick() -> int:
	return floori(200*(1.0-countdown/duration)+1e-6) if state==GRID else -1

func draw_opening(canvas: CanvasItem, frame := Rect2(0,0,1280,720)) -> void:
	if state!=GRID:
		return
	# The countdown is held until the first presented frame. Use its
	# fractional ticks for a smooth opening over the original 62.5 ticks.
	var tick := 200.0*(1.0-countdown/duration)
	if tick>=62.5:
		return
	var half := frame.size*0.5
	var radius := lerpf(16.0,half.length(),smoothstep(0.0,62.5,tick))
	if radius>=half.length()-0.5:
		return
	# Clip one corner to the viewport and mirror it. A thick circular
	# stroke would spill into the other player's view in split screen.
	var start := acos(minf(1.0,half.x/radius))
	var end := asin(minf(1.0,half.y/radius))
	var segments := ceili((end-start)*80.0/PI)
	var corner := PackedVector2Array([half])
	if radius<half.x:
		corner.append(Vector2(half.x,0))
	for i in segments+1:
		corner.append(Vector2.from_angle(lerpf(start,end,float(i)/segments))*radius)
	if radius<half.y:
		corner.append(Vector2(0,half.y))
	for scale_by in [Vector2.ONE,Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]:
		var pose := Transform2D(0.0,scale_by,0.0,frame.get_center())
		canvas.draw_colored_polygon(pose*corner,Color.BLACK)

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
		if finish_view() or show_finish() or show_table() or (standings() and table_hidden):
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
		if mode in [SINGLE,TRIAL,PURSUIT]:
			prompt = "Nochmal fahren?    J    Ja        N / Enter    Menü"
		elif mode==CUP:
			prompt = "Enter   Streckenpunkte       Esc   Menü"
		label(333,531,prompt,21,gold)
		return
	var detail := "Runde   %d / %d" % [mini(field.completed+1,laps),laps]
	if mode==PURSUIT:
		detail = "Sie sind Letzter!" if field.last_driver==0 else "%d übrig" % field.order.size()
	elif mode==TRIAL and ghost:
		detail += "     Bestzeit   %.2f" % trial.best
	if not host.hud.panel.paint or (mode==PURSUIT and not host.hud.panel.pursuit.texture) \
			or (mode!=PURSUIT and laps!=3):
		box(16,222,346,56)
		label(32,259,detail,20,gold)
	draw_opening(self)
	host.hud.panel.start_lights(self,light,Vector2(640,92),1.2)
	if state==GRID:
		host.loading.grid_drawn()
