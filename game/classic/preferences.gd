extends RefCounted
## Imported options seed a local ConfigFile. None of the writes target the original game.
const Art = preload("option_art.gd")
const PATH := "res://assets/menu/options.res"
const CLASSIC_WIDTHS := [320,640,800]
const HD_WIDTHS := [1280,1600,1920,2560]
# Keep the original indices stable even when the window changes screens.
const MONITOR := 7
const SFX := &"SFX"
const DEFAULTS := {
	"music_volume":preload("music.gd").DEFAULT_VOLUME,
	"volume":10,"cd":1,"track":0,"size":3,"resolution":0,"mipmap":0,"perspective":0,
	"marks":1,"smoke":1,"debug_rails":0,"ghost":1,"hazards":1,"auto0":1,"auto1":1,
	"device0":0,"device1":0,"gas0":0,"gas1":0
}
const KEYS := [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_SLASH,KEY_PERIOD,KEY_SHIFT,KEY_APOSTROPHE,
	KEY_C,KEY_B,KEY_F,KEY_V,KEY_SHIFT,KEY_CTRL,KEY_Z,KEY_S]
# Solo and LAN share the first keyboard. In a local duel F is the second throttle.
const FPS_KEYS := [KEY_F,KEY_F10]
const SCANS := {203:KEY_LEFT,205:KEY_RIGHT,200:KEY_UP,208:KEY_DOWN,53:KEY_SLASH,52:KEY_PERIOD,
	54:KEY_SHIFT,42:KEY_SHIFT,29:KEY_CTRL,157:KEY_CTRL,40:KEY_APOSTROPHE,51:KEY_COMMA,
	57:KEY_SPACE,56:KEY_ALT,15:KEY_TAB,199:KEY_HOME,207:KEY_END,201:KEY_PAGEUP,209:KEY_PAGEDOWN}
const ROWS := {2:"1234567890-=",16:"QWERTYUIOP",30:"ASDFGHJKL",44:"ZXCVBNM"}
var art: Art
var values := {}
var keys := PackedInt32Array()
var fps_keys := PackedInt32Array(FPS_KEYS)
var names := PackedStringArray()
var seat := 0
var split := false
var shifting := 0
var shift_down := false
var remote := PackedByteArray()
var neutral := [Vector2.ZERO,Vector2.ZERO]

func decode(scan: int, fallback: int) -> int:
	for start in ROWS:
		var row: String = ROWS[start]
		if scan>=start and scan<start+row.length():
			return row.unicode_at(scan-start)
	return SCANS.get(scan,fallback)

func fps_available(code: int, duel: bool) -> bool:
	if code in [KEY_NONE,KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_BACKSPACE,KEY_SPACE,KEY_SHIFT,
			KEY_CTRL,KEY_ALT,KEY_META,KEY_P,KEY_R,KEY_K,KEY_8,KEY_J,KEY_N,KEY_TAB,KEY_QUOTELEFT,
			KEY_ASCIICIRCUM,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		return false
	if not duel and (code in [KEY_A,KEY_D,KEY_W,KEY_S,KEY_Q,KEY_C,KEY_V,KEY_G,KEY_M] or
			(code>=KEY_1 and code<=KEY_7) or (code>=KEY_F1 and code<=KEY_F3)):
		return false
	var other := keys.find(code)
	return other<0 or (not duel and other>=8)

func setup(race, index: int) -> void:
	art = load(PATH)
	seat = maxi(0,index-1)
	split = index>0
	for key in DEFAULTS:
		var value: int = int(race.config.get_value("options",key,art.settings.get(key,DEFAULTS[key])))
		var limit: int = {"volume":10,"music_volume":10,"track":7,"resolution":resolution_count()-1,"size":3,"device0":2,"device1":2}.get(key,1)
		values[key] = clampi(value,-1 if key=="track" else 0,limit)
	# Track 1 is the data portion of the CD.
	if values.track==1:
		values.track = 2
	keys = PackedInt32Array(KEYS)
	var scans: Array = art.settings.get("keys",[])
	if scans.size()==16:
		for i in 16:
			keys[i] = decode(int(scans[i]),KEYS[i])
	var saved = race.config.get_value("options","keys",keys)
	if saved is PackedInt32Array and saved.size()==16:
		keys = saved
	# Keep all sixteen driving bindings intact, including older custom profiles.
	for i in 2:
		var code := int(race.config.get_value("options","fps_key"+str(i),FPS_KEYS[i]))
		if not fps_available(code,i==1):
			code = KEY_F10
			while not fps_available(code,i==1):
				code += 1
		fps_keys[i] = code
	race.records = race.records.duplicate()
	for i in 2:
		var name := str(race.config.get_value("options","name"+str(i),race.records.initials[i])).left(3)
		names.append(name if name else "PL%d"%(i+1))
		neutral[i] = race.config.get_value("options","center"+str(i),Vector2.ZERO)
	race.laps = clampi(int(race.config.get_value("options","laps",race.laps)),1,9)
	apply(race)

# All effect voices, including those created during a race, share a
# separate bus. The CD player stays on Master, even with muted SFX.
static func route_sfx(node: Node) -> void:
	if node is AudioStreamPlayer or node is AudioStreamPlayer3D:
		node.bus = SFX

static func effects_bus() -> int:
	var index := AudioServer.get_bus_index(SFX)
	if index<0:
		index = AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(index,SFX)
	return index

func apply(race) -> void:
	race.obstacles = bool(values.hazards)
	race.show_ghost = bool(values.ghost)
	race.random_cd = values.track==-1
	if race.host.music:
		race.host.music.volume_linear = values.music_volume*0.1
		race.host.music.configure(bool(values.cd),values.track)
	race.records.initials = names.duplicate()
	race.host.hud.fps_key = fps_keys[0] as Key
	var panel = race.host.hud.panel
	panel.board.set_initials(panel.instruments,art,names[seat])
	AudioServer.set_bus_volume_linear(effects_bus(),values.volume*0.1)

func save(race) -> void:
	apply(race)
	race.config.set_value("cup","selected",race.skill)
	for key in values:
		race.config.set_value("options",key,values[key])
	race.config.set_value("options","keys",keys)
	race.config.set_value("options","laps",race.laps)
	for i in 2:
		race.config.set_value("options","name"+str(i),names[i])
		race.config.set_value("options","center"+str(i),neutral[i])
		race.config.set_value("options","fps_key"+str(i),fps_keys[i])
	if race.config.save(race.save_path)!=OK:
		push_warning("Optionen konnten nicht gespeichert werden")

func reset(race) -> void:
	values = DEFAULTS.duplicate()
	keys = PackedInt32Array(KEYS)
	fps_keys = PackedInt32Array(FPS_KEYS)
	names = PackedStringArray(["PL1","PL2"])
	neutral = [Vector2.ZERO,Vector2.ZERO]
	race.skill = 0
	race.laps = clampi(race.host.fleet.rules.default_laps,1,9)
	save(race)

func clear_ghosts(race) -> void:
	preload("../tracks/time_trial.gd").clear(race.save_path)
	# Remove legacy per-lap entries from earlier projects, too.
	for section in race.config.get_sections():
		if section.length()==5 and section[0] in "0123456" and section.substr(1) in ["-0-0","-0-1","-1-0","-1-1"]:
			race.config.erase_section(section)
	save(race)

static func resolution_count() -> int:
	return MONITOR+1

func pixels() -> Vector2i:
	var index: int = values.resolution
	if index==MONITOR:
		if DisplayServer.get_name()!="headless":
			var screen := DisplayServer.window_get_current_screen()
			var actual := DisplayServer.screen_get_size(screen)
			if actual.x>0 and actual.y>0:
				return actual
		return Vector2i(1280,720)
	if index<CLASSIC_WIDTHS.size():
		return Vector2i(CLASSIC_WIDTHS[index],[200,480,600][index])
	var width: int = HD_WIDTHS[index-CLASSIC_WIDTHS.size()]
	return Vector2i(width,width*9/16)

func resolution_label() -> String:
	var index: int = values.resolution
	if index<CLASSIC_WIDTHS.size():
		return art.words[10][index]
	var size := pixels()
	return "%dX%d" % [size.x,size.y]

func scale_view(view: Viewport) -> void:
	var index: int = values.resolution
	var factor: float = [0.625,0.75,0.875,1.0][values.size]
	if index<CLASSIC_WIDTHS.size():
		view.scaling_3d_scale = clampf(CLASSIC_WIDTHS[index]*factor/maxf(1,view.get_visible_rect().size.x),0.1,1.0)
		return
	# Canvas units stay at 1280x720. In split screen each player has half
	# the width but the full height. Godot supports up to 2x supersampling.
	var height := 720.0
	if view is Window and DisplayServer.get_name()!="headless":
		height = minf(view.size.y,view.size.x*9.0/16)
	elif view is SubViewport:
		height = view.size.y
	var target := pixels()
	var target_height := minf(target.y,target.x*9.0/16)
	view.scaling_3d_scale = clampf(target_height*factor/maxf(1,height),0.1,2.0)

func graphics(view: Viewport, terrain: ShaderMaterial, trails) -> void:
	trails.show_marks = bool(values.marks)
	trails.show_smoke = bool(values.smoke)
	terrain.set_shader_parameter("affine",not values.perspective)
	# Imported PNG atlases may only contain the base level. Generate the
	# pyramid for this course's material without changing the source asset.
	var enabled := bool(values.mipmap)
	if enabled:
		var atlas: Texture2D = terrain.get_shader_parameter("atlas")
		var image := atlas.get_image() if atlas else null
		enabled = image!=null and not image.is_empty()
		if enabled and not image.has_mipmaps():
			enabled = image.generate_mipmaps()==OK
			if enabled:
				terrain.set_shader_parameter("atlas",ImageTexture.create_from_image(image))
	terrain.set_shader_parameter("mipmaps",enabled)
	scale_view(view)

func controller() -> int:
	var pads := Input.get_connected_joypads()
	return pads[seat] if seat<pads.size() else -1

func held(action: int) -> bool:
	var key := keys[8*seat+action] as Key
	if key==KEY_SHIFT and split:
		return shift_down
	return Input.is_physical_key_pressed(key)

func rear(single: bool) -> bool:
	single = single or not split
	if values["device"+str(seat)] and controller()!=-1:
		return Input.is_joy_button_pressed(controller(),JOY_BUTTON_LEFT_SHOULDER)
	return held(7) or (single and keys[7]==KEYS[7] and Input.is_action_pressed("look_back"))

func braking(single: bool) -> float:
	single = single or not split
	if not remote.is_empty():
		return remote[1]/255.0
	if values["device"+str(seat)] and controller()!=-1:
		return maxf(0,Input.get_joy_axis(controller(),JOY_AXIS_TRIGGER_LEFT))
	return Input.get_action_strength("brake") if single and keys[3]==KEYS[3] else float(held(3))

func throttle(single: bool, brake: float) -> float:
	single = single or not split
	if not remote.is_empty():
		return remote[0]/255.0
	if values["gas"+str(seat)] and brake==0:
		return 1.0
	if values["device"+str(seat)] and controller()!=-1:
		return maxf(0,Input.get_joy_axis(controller(),JOY_AXIS_TRIGGER_RIGHT)-neutral[seat].y)
	if single and keys[2]==KEYS[2]:
		return Input.get_action_strength("accelerate")
	return float(held(2))

func sample(frame, single: bool) -> int:
	single = single or not split
	if not remote.is_empty():
		frame.gas = remote[0]/255.0
		frame.brake = remote[1]/255.0
		frame.steer = (remote[2]-127)/127.0
		frame.handbrake = bool(remote[3]&1)
		frame.boost = bool(remote[3]&2)
		return remote[4]-1
	var device: int = values["device"+str(seat)]
	var pad := controller() if device else -1
	var boost := false
	var shift := 0
	if pad>=0:
		var axis: float = Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)-neutral[seat].x
		frame.steer = clampf(axis,-1,1) if device==2 or absf(axis)>0.08 else 0.0
		frame.handbrake = Input.is_joy_button_pressed(pad,JOY_BUTTON_A)
		boost = Input.is_joy_button_pressed(pad,JOY_BUTTON_RIGHT_SHOULDER)
		shift = int(Input.is_joy_button_pressed(pad,JOY_BUTTON_Y))-int(Input.is_joy_button_pressed(pad,JOY_BUTTON_X))
	else:
		var left := Input.get_action_strength("steer_left") if single and keys[0]==KEYS[0] else float(held(0))
		var right := Input.get_action_strength("steer_right") if single and keys[1]==KEYS[1] else float(held(1))
		frame.steer = right-left
		frame.handbrake = Input.is_action_pressed("handbrake") if single else Input.is_physical_key_pressed(KEY_SPACE if seat==0 else KEY_ENTER)
		boost = Input.is_action_pressed("boost") if single and keys[6]==KEYS[6] else held(6)
		shift = int(held(4))-int(held(5))
	frame.brake = braking(single)
	frame.gas = throttle(single,frame.brake)
	frame.boost = boost
	return shift

func control(frame, car, single: bool) -> bool:
	var shift := sample(frame,single)
	if car.handling:
		car.handling.manual = not values["auto"+str(seat)]
		if car.handling.manual and shift and shift!=shifting:
			car.handling.shift(shift)
		shifting = shift
	return frame.boost
