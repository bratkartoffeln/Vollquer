extends RefCounted
## Compact, cached wall textures with a matching transmission mask. All art
## uses the 64-unit coordinates of the original panes, including the trim.
const SIDE := 256
const COLUMNS := 8

class Sheet:
	var colours: ImageTexture
	var light: ImageTexture
	var slots := PackedInt32Array()

const DEFS := """<defs>
<linearGradient id="glass" x2="0%" y2="100%">
<stop stop-color="#132c3b"/><stop offset=".42" stop-color="#396778"/>
<stop offset=".8" stop-color="#12323c"/><stop offset="1" stop-color="#081b27"/>
</linearGradient>
<linearGradient id="wash" x2="0%" y2="100%">
<stop stop-color="#21130d" stop-opacity=".48"/><stop offset=".25" stop-color="#fff3c9" stop-opacity=".08"/>
<stop offset=".74" stop-color="#fff8de" stop-opacity=".04"/><stop offset="1" stop-color="#291812" stop-opacity=".4"/>
</linearGradient>
<linearGradient id="stone" x2="0%" y2="100%">
<stop stop-color="#fff1d1"/><stop offset=".46" stop-color="#e7cda5"/><stop offset="1" stop-color="#987754"/>
</linearGradient>
<linearGradient id="beam" x2="0%" y2="100%">
<stop stop-color="#803600"/><stop offset=".64" stop-color="#ff8200"/><stop offset="1" stop-color="#bc4200"/>
</linearGradient>
<radialGradient id="halo">
<stop stop-color="#00ff00"/><stop offset=".58" stop-color="#006000"/><stop offset="1" stop-color="#000000" stop-opacity="0"/>
</radialGradient>
</defs>"""
const GLASS_PAINT := "url(#glass)"
const STONE := "url(#stone)"
var art := ""
var mask := ""

func apply(paint: ShaderMaterial, sheet: Sheet, windows: Dictionary, extra: Array) -> void:
	if not sheet.colours and not _draw(sheet,windows,extra):
		return
	paint.set_shader_parameter("facade_slots",sheet.slots)
	paint.set_shader_parameter("facade_atlas",sheet.colours)
	paint.set_shader_parameter("window_mask",sheet.light)

func _surface(_id: int) -> void:
	pass

func _window(_id: int, _rect: Rect2i) -> void:
	pass

func _extra_lights(_glass: Image) -> void:
	pass

func _light_sheet() -> Image:
	return Image.create_empty(2048,2048,false,Image.FORMAT_RG8)

func _draw(sheet: Sheet, windows: Dictionary, extra: Array) -> bool:
	var ids := windows.keys()+extra
	var rows := ceili(float(ids.size())/COLUMNS)
	var walls := Image.create_empty(COLUMNS*SIDE,rows*SIDE,false,Image.FORMAT_RGBA8)
	var glass := _light_sheet()
	sheet.slots.resize(208)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64">'+DEFS
	var tile := Image.new()
	for i in ids.size():
		var id: int = ids[i]
		art = ""
		mask = ""
		_surface(id)
		for pane: Rect2i in windows.get(id,[]):
			_window(id,pane)
		if tile.load_svg_from_string(svg+art+'</svg>',SIDE/64.0)!=OK:
			return false
		var cell := Vector2i(i%COLUMNS,floori(i/float(COLUMNS)))
		walls.blit_rect(tile,Rect2i(0,0,SIDE,SIDE),cell*SIDE)
		sheet.slots[id] = i+1
		if not mask.is_empty():
			if tile.load_svg_from_string(svg+mask+'</svg>',2.0)!=OK:
				return false
			tile.convert(Image.FORMAT_RG8)
			glass.blit_rect(tile,Rect2i(0,0,128,128),Vector2i(id%16,id>>4)*128)
	_extra_lights(glass)
	walls.generate_mipmaps()
	glass.generate_mipmaps()
	sheet.colours = ImageTexture.create_from_image(walls)
	sheet.light = ImageTexture.create_from_image(glass)
	return true

static func _rect(x: float, y: float, w: float, h: float, colour: String) -> String:
	return '<rect x="%s" y="%s" width="%s" height="%s" fill="%s"/>' % [x,y,w,h,colour]

static func _path(d: String, colour: String, width: float) -> String:
	return '<path d="%s" fill="none" stroke="%s" stroke-width="%s"/>' % [d,colour,width]
