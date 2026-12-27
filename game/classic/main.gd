extends "../tracks/drive.gd"
## Playable scene in the converted project. The editor can start straight on a course.
const Menu = preload("menu.gd")
@export var open_menu := true
@export var play_intro := true
@export_range(1,7) var starting_track := 1
@export_range(1,11) var starting_car := 1
@onready var front: Menu = $Interface/MenuCanvas/Menu

func _ready() -> void:
	super()
	if not fleet.rules or not imported or not level:
		front.hide()
		hud.info = "Bitte das konvertierte Projekt öffnen"
		return
	var title := fleet.rules.game_title.strip_edges()
	get_window().title = title if title else str(ProjectSettings.get_setting("application/config/name"))
	race.track = starting_track-1
	race.slot = starting_car-1
	race.include_loading = true
	if get_tree().has_meta("preview_scene"):
		var path: String = get_tree().get_meta("preview_scene")
		get_tree().remove_meta("preview_scene")
		for i in Level.FILES.size():
			if path==Level.path(i):
				race.track = i
		for i in Fleet.ORDER.size():
			if path==fleet.rules.car_scenes[Fleet.ORDER[i]].resource_path:
				race.slot = i
		open_menu = false
	front.setup(self)
	if open_menu:
		enter_menu()
		if get_tree().has_meta("lan_failure"):
			front.page = Menu.NETWORK
			front.lobby.link = front.lobby.Link.new()
			front.lobby.link.failure = get_tree().get_meta("lan_failure")
			get_tree().remove_meta("lan_failure")
		elif play_intro and variants.intro and get_tree().current_scene==self and not get_tree().has_meta("classic_started"):
			front.start_intro()
	else:
		go(true)
	get_tree().set_meta("classic_started",true)

func enter_menu() -> void:
	race.state = Competition.MENU
	race.hide()
	hud.hide()
	front.show()
	preview()

func preview() -> void:
	inspect_car = false
	if not choose(race.cup_track(0) if race.mode==Competition.CUP else race.track):
		return
	spawn(3+Fleet.ORDER[race.slot])
	_inspect()
	orbit = -0.75
	if fx:
		fx.muted = true

func go(free: bool) -> void:
	front.hide()
	hud.show()
	race.show()
	camera.h_offset = 0
	inspect_car = false
	race.reset_series()
	if free:
		race.state = Competition.FREE
		race.field = null
		choose(race.track)
		spawn(3+Fleet.ORDER[race.slot])
		weather.enabled = race.obstacles
		for actor in level.actors:
			if actor.kind in [300,302,303,304,305,357]:
				actor.visible = weather.enabled
	else:
		race.start()

func _unhandled_input(event: InputEvent) -> void:
	if not fleet.rules or event.is_echo():
		return
	if front.visible:
		front.handle(event)
		return
	var code := KEY_NONE
	if event is InputEventKey and event.pressed:
		code = event.keycode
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
	if race.state==Competition.MENU and not front.visible:
		# The retry dialogue returns asynchronously after the iris closes.
		front.page = Menu.HOME
		front.row = 0
		enter_menu()
	if front.visible and car:
		var size: Vector3 = car.shell.mesh.get_aabb().size
		var distance := maxf(10.3,1.96*size.z+size.y*0.7)
		var target := car.position+Vector3.UP*0.54
		camera.position = target+Vector3(0,0.50,-1).rotated(Vector3.UP,car.rotation.y+orbit)*distance
		camera.look_at(target)
		camera.h_offset = -distance*0.405
		camera.fov = 43
