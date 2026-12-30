extends Node2D
## Only the tint is screen-space. Both weather volumes use the Classic
## world-space particles, with a separate altitude envelope per viewport.
const Precipitation = preload("../../tracks/precipitation.gd")
const Y := 0.021/0.045
var snow := 0.0
var strength := 0.0
var drops := Precipitation.new()
var flakes := Precipitation.new()

func _init() -> void:
	z_index = -1
	add_child(drops)
	add_child(flakes)

func setup(level: Precipitation.Level, night: bool, eigen: bool) -> void:
	drops.setup_volume(0,level.reflected)
	flakes.setup_volume(4,level.reflected)
	if eigen:
		flakes.add_showers(level,night,false,true)

static func intensity(height: float) -> float:
	return smoothstep(53,76,height)*(1.0-smoothstep(98,111,height))

static func snowfall(y: float) -> float:
	return smoothstep(97,111,y/Y)

func update_weather(y: float,frame: int,enabled: bool,camera: Camera3D,exposure := 1.0) -> void:
	var rain := intensity(y/Y)*exposure if enabled else 0.0
	var frost := snowfall(y)*exposure if enabled else 0.0
	if strength!=rain or snow!=frost:
		strength = rain
		snow = frost
		queue_redraw()
	visible = strength+snow>.001
	_draw_volume(drops,strength,frame,camera)
	_draw_volume(flakes,snow,frame,camera)

func _draw_volume(volume: Precipitation,density: float,frame: int,camera: Camera3D) -> void:
	if density<=0.001:
		if volume.visible:
			volume.hide()
			volume.draw_weather(camera,false)
		return
	volume.show()
	volume.advance(frame,Precipitation.Grid.NO_SLOT)
	volume.amount = ceili(density*Precipitation.MAX_PAIRS)
	if volume.showers:
		volume.showers.material_override.set_shader_parameter("regional_density",density)
	volume.draw_weather(camera,true)

func _draw() -> void:
	var span := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO,span),Color(.095,.16,.22,.21*strength))
	draw_rect(Rect2(Vector2.ZERO,span),Color(.61,.72,.84,.105*snow))
