extends "../tracks/hud.gd"
## Classic and Eigen instruments for free driving without a lap or opponents.
const Car = preload("../drive/kiesel.gd")
const CityMap = preload("city_map.gd")
var _hd := preload("../tracks/hd.gd").new()
var _street := ""
var _street_size := 21

func setup_world(vehicle: String, hd := false) -> void:
	# The city map scrolls under the original HUD's fixed player arrow.
	map.hide()
	marker = CityMap.CENTER
	title = "ERFURT    /    "+vehicle
	panel.free_drive = true
	panel.show_times = false
	if panel.instruments:
		# Use the same daytime PAN and colour cube as the Germany course.
		panel.bind(Level.GERMANY,_daylight())
		panel.hd = hd and panel.paint!=null
		panel.sheet = _hd.select("panel",panel.sheet,panel.hd)
		panel.masks = _hd.select("masks",panel.masks,panel.hd)
		if panel.hd:
			preload("../classic/lettering.gd").bind(panel.paint)
			preload("../tracks/dashboard.gd").bind(panel.paint)
	queue_redraw()

static func _daylight() -> ShaderMaterial:
	var index := Level.palette_course(Level.GERMANY)
	var layers: Level.Layers
	if Level.native():
		var path := "res://geometry/%s_layers.res" % Level.FILES[index]
		if ResourceLoader.exists(path):
			layers = load(path) as Level.Layers
	else:
		layers = Level.Layers.new()
		if not layers.read(Level.path(index).get_basename()+".vqs"):
			return null
	return layers.palette() if layers else null

func update_drive(car: Car, dt: float, street: String, status: String) -> void:
	if street!=_street:
		_street = street
		_street_size = 21
		while _street_size>14 and ThemeDB.fallback_font.get_string_size(street,HORIZONTAL_ALIGNMENT_LEFT,-1,_street_size).x>384:
			_street_size -= 1
	info = status
	yaw = car.rotation.y
	speed = int(absf(car.classic_speed())*3.6) if car.handling else roundi(car.linear_velocity.length()*3.6)
	charge = roundi(car.systems.energy)
	if panel.sheet:
		panel.speed = speed
		panel.tick = car.systems.tick
		panel.reverse = car.reversing
		panel.high = car.gear==2 if car.handling else speed>=100
		panel.rpm = car.handling.dial/270 if car.handling else clampf(car.rpm/7500.0,0,1)
		var gear := car.selected_gear() if car.handling else (0 if car.reversing else (2 if panel.high else 1))
		panel.advance(dt,gear,car.systems.energy,car.systems.boosting)
		if not panel.paint or not car.handling:
			panel.energy = maxi(charge,roundi(99.0*car.systems.burst/Car.Systems.BURST))
		panel.queue_redraw()
	queue_redraw()

func _controls_hint() -> String:
	return "1–4  Startort    C  Kamera    Q  Rückblick    R  Reset    Shift  Turbo    M  Karte    Esc  Menü"

func _draw() -> void:
	super._draw()
	if panel.sheet:
		draw_rect(Rect2(20,20,420,82),INK)
		_text(Vector2(38,49),title,19,MINT)
		_text(Vector2(38,85),_street,_street_size)
	else:
		# The original unconverted HUD already shows the car and speed above.
		draw_rect(Rect2(20,102,420,42),INK)
		_text(Vector2(38,130),_street,_street_size)
