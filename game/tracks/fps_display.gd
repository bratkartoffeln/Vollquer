extends Node2D
## One counter per screen. Only rebuild the bitmap when the reported rate changes.
const Instruments = preload("instruments.gd")
var instruments: Instruments
var rate := -1
var stamp: ImageTexture

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hide()
	set_process(false)

func toggle(event: InputEvent, binding: int) -> bool:
	if not event is InputEventKey or not event.pressed or event.echo:
		return false
	var code: Key = event.physical_keycode if event.physical_keycode else event.keycode
	if code!=binding:
		return false
	visible = not visible
	set_process(visible)
	if visible:
		_refresh()
	return true

func _process(_dt: float) -> void:
	if is_visible_in_tree():
		_refresh()

func _refresh() -> void:
	var current := int(Engine.get_frames_per_second())
	if current==rate:
		return
	rate = current
	if instruments:
		stamp = instruments.version_label("%d FPS" % rate)
	queue_redraw()

func _draw() -> void:
	if stamp:
		draw_texture(stamp,Vector2(-stamp.get_width(),0))
	else:
		var text := "%d FPS" % rate
		var at := Vector2(-140,19)
		draw_string_outline(ThemeDB.fallback_font,at,text,HORIZONTAL_ALIGNMENT_RIGHT,140,19,4,Color.BLACK)
		draw_string(ThemeDB.fallback_font,at,text,HORIZONTAL_ALIGNMENT_RIGHT,140,19,Color("ffcf29"))
