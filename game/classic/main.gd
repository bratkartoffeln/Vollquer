extends "../tracks/drive.gd"
## Playable scene in the converted project. The editor can start straight on a course.
const Menu = preload("menu.gd")
const Warmup = preload("../tracks/effect_warmup.gd")
@export var open_menu := true
@export var play_intro := true
@export_range(1,8) var starting_track := 1
@export_range(1,11) var starting_car := 1
@onready var front: Menu = $Interface/MenuCanvas/Menu

var upcoming := preload("course_queue.gd").new()
var skip_warmup := false

func _ready() -> void:
	add_child(upcoming)
	if not _setup_driver() or not fleet.rules or not imported or Level.first()<0:
		front.hide()
		hud.info = "Bitte das konvertierte Projekt öffnen"
		return
	var title := fleet.rules.game_title.strip_edges()
	get_window().title = title if title else str(ProjectSettings.get_setting("application/config/name"))
	race.track = clampi(starting_track-1,0,Level.course_count()-1)
	race.slot = starting_car-1
	if get_tree().has_meta("preview_scene"):
		var path: String = get_tree().get_meta("preview_scene")
		get_tree().remove_meta("preview_scene")
		for i in Level.course_count():
			if path==Level.path(i):
				race.track = i
		for i in Fleet.ORDER.size():
			if path==fleet.rules.car_scenes[Fleet.ORDER[i]].resource_path:
				race.slot = i
		open_menu = false
	front.setup(self)
	if open_menu:
		enter_menu()
		var args := OS.get_cmdline_user_args()
		var start_world := ("--erfurt" in args or "--thueringen" in args) and not get_tree().has_meta("classic_started")
		# Scaling changes the OpenGL tonemapping pass. Compile the same
		# variant here that preferences.graphics() will use on the grid.
		if preferences:
			preferences.scale_view(get_viewport())
		if not start_world and "--grafik-vorladen" in OS.get_cmdline_user_args() and variants.active=="eigen" \
				and not get_tree().has_meta("classic_started") and preferences and DisplayServer.get_name()!="headless":
			await _prepare_graphics()
		Warmup.startup(self)
		if get_tree().has_meta("world_return"):
			if get_tree().has_meta("world_car"):
				race.slot = maxi(0,Fleet.ORDER.find(get_tree().get_meta("world_car")))
			for key in ["world_return","world_car","world_eigen","world_hd","world_preferences"]:
				get_tree().remove_meta(key)
			front.page = Menu.MODES
			front.row = Menu.WORLD_ROW
		elif get_tree().has_meta("lan_failure"):
			front.page = Menu.NETWORK
			front.lobby.link = front.lobby.Link.new()
			front.lobby.link.failure = get_tree().get_meta("lan_failure")
			get_tree().remove_meta("lan_failure")
		elif start_world:
			front.open_setup(false,false,true)
		elif play_intro and variants.intro and get_tree().current_scene==self and not get_tree().has_meta("classic_started"):
			front.start_intro()
	else:
		go(true)
	get_tree().set_meta("classic_started",true)

func _prepare_graphics() -> void:
	# Linking blocks the Compatibility renderer. Only do this on request
	# before the menu or intro starts. No level is instantiated here.
	front.set_process(false)
	var count := Level.course_count()
	for i in count:
		loading.begin(self,i,front.hd,100*i/count)
		Warmup.course(self,i)
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		loading.finish(i==count-1)
		if skip_warmup:
			break
	front.set_process(true)

func enter_menu() -> void:
	race.state = Competition.MENU
	race.hide()
	hud.hide()
	# The menu film covers the window. Only the showroom viewport needs
	# a 3D car, and it has its own camera and world.
	_release_course()
	front.show()

func go(free: bool) -> void:
	front.hide()
	hud.show()
	race.show()
	inspect_car = false
	race.reset_series()
	if free:
		race.state = Competition.FREE
		race.field = null
		if not choose(race.track,race.track==Level.GERMANY and race.skill==3,3+Fleet.ORDER[race.slot]):
			enter_menu()
			return
		weather.enabled = race.obstacles
		for actor in level.actors:
			if actor.kind in [300,302,303,304,305,357]:
				actor.visible = weather.enabled
	else:
		race.start()
		if race.state==Competition.MENU:
			enter_menu()

func _unhandled_input(event: InputEvent) -> void:
	if loading.active:
		if event.is_action_pressed("ui_cancel"):
			skip_warmup = true
		return
	if not fleet.rules or event.is_echo():
		return
	if front.visible:
		front.handle(event)
		return
	var code := KEY_NONE
	if event is InputEventKey and event.pressed:
		code = event.keycode
	if race.state==Competition.FREE and code==KEY_8 and Level.course_count()>Level.GERMANY:
		race.track = Level.GERMANY
		race.slot = maxi(0,Fleet.ORDER.find(model-3))
		go(true)
		return
	if race.state==Competition.FREE and (code in [KEY_ENTER,KEY_8,KEY_ESCAPE] or event.is_action_pressed("pause")):
		race.track = index
		race.slot = maxi(0,Fleet.ORDER.find(model-3))
		front.duel = false
		front.free_mode = true
		front.page = Menu.COURSES
		front.row = race.track
		enter_menu()
		return
	if event is InputEventJoypadButton and event.pressed and race.state!=Competition.FREE:
		if event.is_action_pressed("pause") or event.button_index==JOY_BUTTON_B:
			race.input_key(KEY_ESCAPE)
		elif race.state==Competition.PAUSED and event.button_index in [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT]:
			race.input_key(KEY_LEFT if event.button_index==JOY_BUTTON_DPAD_LEFT else KEY_RIGHT)
		elif (race.state==Competition.PAUSED or race.retry_menu()) and event.button_index in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
			race.input_key(KEY_UP if event.button_index==JOY_BUTTON_DPAD_UP else KEY_DOWN)
		elif event.button_index==JOY_BUTTON_A and race.state in [Competition.PAUSED,Competition.RESULTS]:
			race.input_key(KEY_J if race.state==Competition.PAUSED and race.confirming else KEY_ENTER)
	else:
		super(event)
	if race.state == Competition.MENU:
		front.choose_car(0)
		enter_menu()

func _process(dt: float) -> void:
	super(dt)
	var target := upcoming.following(race)
	var eigen := variants.active=="eigen"
	if front.visible and not front.duel and not front.network:
		if front.page==Menu.COURSES:
			target = front.row
		elif front.page==Menu.CARS and not front.world_mode:
			# The course picker opens on this same row. Keep its request
			# alive while the player is choosing a car or returning to it.
			target = race.cup_track(0) if race.mode==Competition.CUP else race.track
		elif eigen and front.page==Menu.MODES and front.row==Menu.ORDER.find(Competition.CUP):
			target = race.cup_track(0)
		elif eigen and front.page==Menu.HOME and front.row==0 and (not front.hd or upcoming.menu_ready()):
			# The first single-player item opens on the championship.
			target = race.cup_track(0)
	var hd_active := front.hd if front.visible else hud.panel.hd
	upcoming.advance(target,race.skill==3,eigen,dt,hd_active,front.visible)
	if race.state==Competition.MENU and not front.visible:
		# The retry dialogue returns asynchronously after the iris closes.
		front.page = Menu.HOME
		front.row = 0
		enter_menu()
