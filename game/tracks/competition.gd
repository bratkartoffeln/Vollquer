extends Control
## Single-player rules for VQT3 imports. Physics remains in drive.gd.
const Field = preload("field.gd")
const Level = preload("level.gd")
const Fleet = preload("fleet.gd")
const MODES := ["Einzelrennen","Meisterschaft","Zeitrennen","Verfolgermodus"]
const SKILL := ["Einsteiger","Amateur","Profi","Spiegel"]
const SCORE := [10,6,4,3,2,1]
const LABELS := ["Modus","Strecke","Wagen","Runden","Klasse","Hindernisse"]
enum {FREE, MENU, GRID, RUNNING, PAUSED, RESULTS}
enum {SINGLE, CUP, TRIAL, PURSUIT}
var state := FREE
var mode := SINGLE
var previous := FREE
var cursor := 0
var track := 0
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
var countdown := 0.0
var duration := Fleet.Rules.START_SECONDS
var grid_motion := 0.0
var light := -1
var unlock := 0
var config := ConfigFile.new()
var save_path := "user://serie.cfg"
var duel := false
var show_ghost := true
var ghost: Node3D
var samples := PackedVector4Array()
var recording := PackedVector4Array()
var last_lap := 0.0
var result := ""
var held_velocity := Vector3.ZERO
var held_spin := Vector3.ZERO
var frozen := false
var eliminated_time := -1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if config.load(save_path) == OK:
		unlock = clampi(int(config.get_value("cup","class",0)),0,3)

func available() -> bool:
	return host.imported and host.level and host.level.route.size()>3

func menu() -> void:
	if not available():
		return
	if host.overview or host.inspect_car:
		host.restore()
	slot = maxi(0,Fleet.ORDER.find(host.model-3))
	track = host.index
	cursor = 0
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

func input_key(code: Key) -> bool:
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
			points.fill(0)
			if mode == CUP:
				track = 0
			start()
		elif code in [KEY_UP,KEY_DOWN]:
			cursor = posmod(cursor+(1 if code == KEY_DOWN else -1),6)
		elif code in [KEY_LEFT,KEY_RIGHT]:
			select(1 if code == KEY_RIGHT else -1)
	elif state == RESULTS:
		if code == KEY_ENTER and mode == CUP and track<6:
			track += 1
			start()
		elif back or code == KEY_ENTER:
			menu()
	elif state == PAUSED:
		if code == KEY_8:
			menu()
		elif code == KEY_R:
			start()
		elif back or code == KEY_ENTER:
			state = previous
			host.car.freeze = frozen
			host.car.linear_velocity = held_velocity
			host.car.angular_velocity = held_spin
	elif back:
		previous = state
		state = PAUSED
		frozen = host.car.freeze
		held_velocity = host.car.linear_velocity
		held_spin = host.car.angular_velocity
		host.car.freeze = true
	queue_redraw()
	return true

func record_key() -> String:
	return "%d-%d-%d" % [track,int(skill==3),int(obstacles)]

func start() -> void:
	host.inspect_car = false
	if not host.choose(track,skill==3):
		state = MENU
		return
	host.spawn(3+Fleet.ORDER[slot])
	if host.car.handling:
		host.car.handling.select_class(skill)
	host.car.freeze = true
	field = Field.new()
	field.bump.connect(host.bump)
	field.rail_sound.connect(host.rail_sound)
	field.pressed.connect(host.pressed)
	if host.fx:
		field.impact.connect(host.fx.rival_impact)
	field.setup(host.level,host.fleet,Fleet.ORDER[slot],mode==TRIAL or duel,skill)
	if host.fx:
		host.fx.rivals(host.fleet,field)
	if field.line.length < 50:
		menu()
		return
	var side := 0.0 if mode==TRIAL else (-Field.SIDE if host.seat==2 else Field.SIDE)
	var grid := field.grid_pose(host.level,side)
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
	eliminated_time = -1
	ghost = null
	samples = PackedVector4Array()
	recording.clear()
	best = float(config.get_value(record_key(),"best",INF))
	if mode == TRIAL:
		var stored = config.get_value(record_key(),"ghost",PackedVector4Array())
		if stored is PackedVector4Array and stored.size()<=18000:
			samples = stored
		var id := clampi(int(config.get_value(record_key(),"model",Fleet.ORDER[slot])),0,10)
		ghost = Field.vehicle(host.fleet,id,true)
		host.level.add_child(ghost)
		ghost.hide()
	state = GRID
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

func complete_lap() -> void:
	last_lap = time-lap_start
	if mode == TRIAL and last_lap < best and recording.size() < 18000:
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

func finish() -> void:
	state = RESULTS
	host.car.freeze = true
	var place := field.order.find(0)+1
	result = "Platz %d    ·    %.2f s" % [place,time]
	if mode == PURSUIT:
		result = "Ausgeschieden   ·   Platz %d" % (field.order.size()+1) if field.eliminated else "Überlebt!   ·   Platz 1"
	elif mode == TRIAL:
		result = "Bestzeit    %.2f s" % best
	elif mode == CUP:
		var rules: Fleet.Rules = host.fleet.rules
		for i in field.order.size():
			points[field.order[i]] += rules.places[i] if rules and rules.places.size()==6 else SCORE[i]
		if track == 6 and points[0] == points.max():
			result = "Meisterschaft gewonnen!"
			if unlock == skill and skill<3:
				unlock += 1
				config.set_value("cup","class",unlock)
				config.save(save_path)
				result += "   ·   "+SKILL[unlock]+" frei"
	queue_redraw()

# Windows 0x4177f6 compares the reset race clock with the previous
# sample. POS advances again only when the race catches up (0x420cf6).
func motion_time() -> float:
	if state==FREE:
		return host.level.clock
	if state==GRID:
		return minf(grid_motion,host.level.clock)
	return maxf(grid_motion,time)

func step(dt: float) -> bool:
	if state == FREE:
		return true
	queue_redraw()
	if state == GRID:
		countdown -= dt
		var stage := mini(3,floori(4*(1.0-countdown/duration)+1e-8)-1)
		if light!=stage:
			light = stage
			if light>0 and host.fx and host.seat!=2:
				host.fx.signal_light(light==3)
		if countdown<=1e-8:
			state = RUNNING
			host.car.freeze = false
		return false
	if state != RUNNING:
		return false
	time += dt
	if time>=50.0/36:
		light = -1
	if eliminated_time >= 0:
		if time-eliminated_time > 0.75:
			finish()
			return false
		return true
	var before: Vector3 = host.car.position
	var velocity := field.advance(dt,host.level,host.car,skill,mode==PURSUIT,
		host.flight_velocity if host.jump>=0 else Vector3.INF,host.elapsed_time)
	if host.jump>=0:
		host.flight_path += host.car.position-before
		host.flight_velocity = velocity
	if mode == TRIAL:
		ghost_step()
	if field.eliminated:
		eliminated_time = time
		host.flipping = false
		host.snow = null
		host.jump = -1
		host.car.systems.wreck("Ausgeschieden")
	elif mode == PURSUIT and field.order.size()==1:
		finish()
	elif field.progress[0] >= field.line.length*(field.completed+1):
		complete_lap()
	return state==RUNNING

func label(x: int,y: int,s: String,size := 22,color := Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func box(x: int,y: int,w: int,h: int) -> void:
	draw_rect(Rect2(x,y,w,h),Color("0a1625ed"))
	draw_rect(Rect2(x,y,w,4),Color("43e8bb"))

func _draw() -> void:
	if state == FREE:
		return
	var mint := Color("43e8bb")
	var gold := Color("ffbe37")
	if state == MENU:
		box(280,97,720,512)
		label(316,157,"VOLLQUER    /    RENNEN",33,mint)
		var values := [MODES[mode],"Alle sieben" if mode==CUP else host.hud.titles[track],host.fleet.names[Fleet.ORDER[slot]],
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
		box(320,270,640,164)
		label(362,339,"PAUSE",32,mint)
		label(362,394,"Enter   Weiter      R   Neustart      8   Auswahl",21)
		return
	if state == RESULTS:
		box(300,130,680,440)
		label(333,190,result,26,gold)
		if mode==TRIAL:
			label(333,262,"Gesamt   %.2f s       Letzte Runde   %.2f s" % [time,last_lap])
		else:
			var rows := field.order.duplicate()
			if mode==CUP:
				rows.sort_custom(func(a,b): return points[a]>points[b])
			for j in rows.size():
				var i: int = rows[j]
				var suffix := "    %d Pkt." % points[i] if mode==CUP else ""
				label(336,245+j*42,"%d    %s%s%s" % [j+1,host.fleet.names[field.models[i]],"   ·   Du" if i==0 else "",suffix],22,mint if i==0 else Color.WHITE)
		label(333,531,"Enter   Nächste Strecke       Esc   Menü" if mode==CUP and track<6 else "Enter   Rennmenü",21,gold)
		return
	for i in field.order:
		if i:
			var point := field.cars[i].position
			var path := field.effects[i].returning
			if path and not path.water and host.hud.panel.sheet:
				var age := roundi(path.elapsed*120)
				var impact: Vector3 = host.camera.terrain*path.origin.origin
				if age<host.hud.panel.BLAST_TICKS and host.camera.is_position_in_frustum(impact):
					var size := clampf(22.0/host.camera.position.distance_to(impact),0.25,1.0)
					host.hud.panel.blast(self,host.camera.unproject_position(impact),age,size)
			var pos: Vector2 = host.hud.project(point)
			draw_circle(pos,4,Color("ff5137") if field.bomb==i else mint)
	host.hud.panel.start_lights(self,light,Vector2(640,92),1.2)
	var detail := "Runde   %d / %d" % [mini(field.completed+1,laps),laps]
	if mode==PURSUIT:
		detail = "Bombe!   Überholen!" if field.bomb==0 else "%d übrig" % field.order.size()
	elif mode==TRIAL and best < INF:
		detail += "     Bestzeit   %.2f" % best
	box(16,171,346,56)
	label(32,208,detail,20,gold)
	if field.bomb>=0 and host.hud.panel.sheet:
		var node: Node3D = host.car if not field.bomb else field.cars[field.bomb]
		var at: Vector3 = host.camera.terrain*node.position if field.bomb else node.position
		if node.visible and not host.camera.is_position_behind(at):
			var fire: Vector2 = host.camera.unproject_position(at+node.basis.z*2.0)
			var frame := 4+int(time*20)%4
			draw_texture_rect_region(host.hud.panel.sheet,Rect2(fire-Vector2(35,35),Vector2(70,70)),
				Rect2(768+64*(frame%4),64,64,64))
