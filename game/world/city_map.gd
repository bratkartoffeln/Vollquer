extends Control
## North-up city map. Both views sample the same texture in world metres.
const Mini = preload("../tracks/minimap.gd")
const CITY := preload("map_data.gd").SIZE
const CENTER := Vector2(1148.5,122.4)
const INK := Color("0d1926f2")
const MINT := Color("43e8bb")
const GOLD := Color("ffbe37")
const LIGHT := Color("c2d7de")
const LAND := {
	"residential":"263846", "commercial":"2c3c4b", "industrial":"33404c",
	"farmland":"304c40", "grass":"275646", "park":"216350", "wood":"23503f",
	"square":"586777", "water":"2887b9"
}
const CREDIT := "© OpenStreetMap-Mitwirkende · ODbL  |  Höhe © GDI-Th · dl-de/by-2-0 · bearbeitet via Mapterhorn"
const LINKS := "www.openstreetmap.org/copyright     ·     www.govdata.de/dl-de/by-2-0     ·     mapterhorn.com/attribution"
const KEYS := {
	"WASD / Pfeile":"Fahren", "Shift":"Turbo", "Leertaste":"Handbremse",
	"C":"Kamera", "Q":"Rückblick", "R":"Zurücksetzen", "1–4":"Startort"
}

var overview := false:
	set(value):
		if overview==value:
			return
		overview = value
		queue_redraw()
var _starts: Dictionary
var _atlas: ImageTexture
var _bold := FontVariation.new()
var _key_positions := PackedVector2Array()
var _car := Vector2.ZERO
var _yaw := 0.0
var _border: Texture2D
var _face := PackedVector2Array()
var _uv := PackedVector2Array()
var _street := ""
var _street_px := 23

func setup(roads: Array, land: Array, starts: Dictionary, hd: bool) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_bold.base_font = ThemeDB.fallback_font
	_bold.variation_embolden = 0.75
	_key_positions.clear()
	var x := 0.0
	for key: String in KEYS:
		var label_x := x+_bold.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+9
		_key_positions.append(Vector2(x,label_x))
		x = label_x+_bold.get_string_size(KEYS[key],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	for i in KEYS.size():
		_key_positions[i] += Vector2.ONE*(i+1)*(1280-x)/(KEYS.size()+1)
	_starts = starts
	_atlas = _bake(roads,land)
	# Keep the rim and pointer of the active variant. The inner ellipse
	# scrolls in world metres instead of showing an unrelated race route.
	var sheet := Mini.load_sheet()
	if hd or not sheet:
		_border = Mini.artwork(0)
	else:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Mini.region(0)
		_border = frame
	_uv.resize(64)
	for i in _uv.size():
		var extent := Vector2(95,78) if hd or not sheet else Vector2(92,75)
		_face.append(CENTER+Vector2.from_angle(TAU*i/_uv.size())*extent)
	queue_redraw()

func update_drive(pos: Vector2, yaw: float, street: String) -> void:
	_car = pos
	_yaw = yaw
	var title := street if street else "Erfurt"
	if _street!=title:
		_street = title
		_street_px = 23
		while _street_px>16 and _bold.get_string_size(_street,HORIZONTAL_ALIGNMENT_LEFT,-1,_street_px).x>384:
			_street_px -= 1
	queue_redraw()

static func _path(points: PackedVector2Array) -> String:
	var coords := PackedStringArray()
	for p in points:
		coords.append("%.0f,%.0f" % [p.x,p.y])
	return "M"+" ".join(coords)

# Only geometry and fixed colours enter the SVG. Batch ways of the same
# class and draw arterial roads last so they stay legible at city scale.
static func _bake(roads: Array, land: Array) -> ImageTexture:
	var svg := PackedStringArray(['<svg width="1800" height="1500" viewBox="0 0 3000 2500">',
		'<rect width="3000" height="2500" fill="#192c39"/>'])
	for kind: String in LAND:
		for area: Dictionary in land:
			if area.kind==kind and area.points.size()>=3:
				svg.append('<path fill="#%s" d="%sZ"/>' % [LAND[kind],_path(area.points)])
	var layers := [PackedStringArray(),PackedStringArray(),PackedStringArray(),PackedStringArray()]
	for road: Dictionary in roads:
		if road.points.size()<2:
			continue
		var layer := 2
		match road.kind.trim_suffix("_link"):
			"footway","path","cycleway": layer = 0
			"service","track","pedestrian": layer = 1
			"trunk","primary","secondary","tertiary": layer = 3
		layers[layer].append(_path(road.points))
	for i in layers.size():
		if not layers[i].is_empty():
			svg.append('<path fill="none" stroke="#%s" stroke-width="%d" stroke-linejoin="round" stroke-linecap="round" d="%s"/>' %
				[["526675","879ba7","e9f1ef","ffc765"][i],[2,4,7,10][i]," ".join(layers[i])])
	# Keep the texture clamp dark when the minimap straddles the city edge.
	svg.append('<rect width="3000" height="2500" stroke="#142330" stroke-width="8" fill="none"/></svg>')
	var image := Image.new()
	if image.load_svg_from_string("".join(svg))!=OK:
		push_error("Die Erfurt-Straßenkarte konnte nicht gezeichnet werden.")
		return null
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func _text(x: float, y: float, value: String, px: int, color := Color.WHITE, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var font: Font = _bold if px>=16 else ThemeDB.fallback_font
	draw_string(font,Vector2(x,y),value,align,width,px,color)

func _brand(x: float, y: float) -> void:
	for i in 3:
		var p := Vector2(x+i*10,y)
		draw_line(p,p+Vector2(7,-16),GOLD if i==2 else MINT,6,true)
	_text(x+42,y,"WORLD  /  ERFURT",19,MINT)

func _arrow(at: Vector2) -> void:
	var ahead := Vector2.UP.rotated(-_yaw)
	var right := ahead.orthogonal()
	for k: float in [1.35,1.0]:
		var base := at-ahead*9*k
		draw_colored_polygon(PackedVector2Array([at+ahead*14*k,base+right*10*k,
			at-ahead*5*k,base-right*10*k]),INK if k>1 else MINT)

func _map(frame: Rect2) -> void:
	var scale_map := frame.size/CITY
	var player := frame.position+_car*scale_map
	draw_rect(frame.grow(5),INK)
	if _atlas:
		draw_texture_rect(_atlas,frame,false)
	draw_rect(frame,Color("718895"),false,1)
	var north := frame.position+Vector2(21,21)
	draw_circle(north,14,INK)
	_text(north.x-14,north.y+6,"N",16,Color.WHITE,28,HORIZONTAL_ALIGNMENT_CENTER)
	var i := 1
	for place: String in _starts:
		var at := frame.position+Vector2(_starts[place])*scale_map
		# Keep the start number readable when parked on the marker.
		if player.distance_to(at)<40:
			var offset := Vector2(0,-42 if player.y>=at.y else 42)
			draw_line(at,at+offset,INK,5)
			draw_line(at,at+offset,GOLD,2)
			at += offset
		_pin(at,i)
		i += 1
	var p := frame.position+Vector2(16,frame.size.y-18)
	var bar := 500*scale_map.x
	draw_rect(Rect2(p-Vector2(8,21),Vector2(bar+76,30)),INK)
	draw_line(p,p+Vector2(bar,0),Color.WHITE,3)
	_text(p.x+bar+9,p.y+2,"500 m",15)
	_arrow(player)

func _pin(at: Vector2, index: int) -> void:
	draw_circle(at,18,INK,true,-1,true)
	draw_circle(at,14,GOLD,true,-1,true)
	_text(at.x-14,at.y+7,str(index),19,INK,28,HORIZONTAL_ALIGNMENT_CENTER)

func _minimap() -> void:
	var frame := Mini.FRAME
	if _border is AtlasTexture:
		frame.position += Vector2(2.7,1.8)
	draw_texture_rect(_border,frame,false)
	if _atlas:
		for i in _uv.size():
			_uv[i] = (_car+(_face[i]-CENTER)*2.0)/CITY
		draw_polygon(_face,PackedColorArray([Color.WHITE]),_uv,_atlas)

func _overview() -> void:
	draw_rect(Rect2(0,0,1280,720),INK)
	_map(Rect2(25,25,732,610))
	_brand(798,60)
	_text(795,113,"STADTKARTE",39)
	_text(795,149,"3 × 2,5 km   ·   Thüringen",20,LIGHT)
	draw_line(Vector2(795,180),Vector2(1252,180),Color("405563"),2)
	_arrow(Vector2(811,220))
	_text(842,227,_street,_street_px,Color.WHITE,410)
	_text(795,302,"STARTORT WÄHLEN",18,GOLD)
	var i := 1
	for place: String in _starts:
		var y := 297+60*i
		_pin(Vector2(811,y),i)
		_text(842,y+8,place,23,Color.WHITE,410)
		i += 1
	draw_line(Vector2(795,568),Vector2(1252,568),Color("405563"),2)
	_text(795,615,"M   Weiterfahren",22,MINT)
	_text(1042,615,"Esc   Menü",22,LIGHT)

func _draw() -> void:
	if _key_positions.is_empty():
		return
	if overview:
		_overview()
		var i := 0
		for key: String in KEYS:
			_text(_key_positions[i].x,661,key,16,MINT)
			_text(_key_positions[i].y,661,KEYS[key],16)
			i += 1
		_text(0,687,CREDIT,14,LIGHT,1280,HORIZONTAL_ALIGNMENT_CENTER)
		_text(0,708,LINKS,14,LIGHT,1280,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_minimap()
		draw_rect(Rect2(258,700,764,20),INK)
		_text(0,715,CREDIT,14,LIGHT,1280,HORIZONTAL_ALIGNMENT_CENTER)
