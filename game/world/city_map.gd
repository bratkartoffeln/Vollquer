extends Control
## North-up city map with a separate, streamed close-up for the HUD.
signal start_selected(index: int)
const Mini = preload("../tracks/minimap.gd")
const MapData = preload("map_data.gd")
const CITY := Rect2(MapData.ORIGIN,MapData.SIZE)
const TILE := MapData.TILE
const PIXELS := 150
const BASE := Color("192c39")
const SPACE := Rect2(24,22,688,576)
const LIST := Rect2(737,235.5,494,333)
const ROW := 37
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
	"C":"Kamera", "Q":"Rückblick", "R":"Zurücksetzen", "1–9":"Startort"
}

var overview := false:
	set(value):
		if overview==value:
			return
		overview = value
		mouse_filter = Control.MOUSE_FILTER_STOP if value else Control.MOUSE_FILTER_IGNORE
		mouse_default_cursor_shape = CURSOR_ARROW
		_view = CITY
		_drag = false
		_pressed = 0
		_hover = 0
		_labels.clear()
		queue_redraw()
var _starts: Dictionary
var _atlas: ImageTexture
var _frame: Rect2
var _view := CITY
var _drag := false
var _labels: Dictionary[int,Vector2] = {}
var _pressed := 0
var _hover := 0
var _tiles: Dictionary[Vector2i,Image] = {}
var _changed := true
var _cell := Vector2i.ZERO
var _detail: ImageTexture
var _local := Image.create_empty(3*PIXELS,3*PIXELS,false,Image.FORMAT_RGBA8)
var _bold := FontVariation.new()
var _key_positions := PackedVector2Array()
var _car := Vector2.ZERO
var _yaw := 0.0
var _border: Texture2D
var _face := PackedVector2Array()
var _uv := PackedVector2Array()
var _street := ""
var _street_px := 23

func setup(atlas: Image, starts: Dictionary, hd: bool) -> void:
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
	var extent := CITY.size*minf(SPACE.size.x/CITY.size.x,SPACE.size.y/CITY.size.y)
	_frame = Rect2(SPACE.get_center()-extent*0.5,extent)
	if not atlas.has_mipmaps():
		atlas.generate_mipmaps()
	_atlas = ImageTexture.create_from_image(atlas)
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
		var radius := Vector2(95,78) if hd or not sheet else Vector2(92,75)
		_face.append(CENTER+Vector2.from_angle(TAU*i/_uv.size())*radius)
	queue_redraw()

func update_drive(pos: Vector2, yaw: float, street: String) -> void:
	if pos==_car and yaw==_yaw and street==_street and (overview or not _changed):
		return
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

# Bake only the worker's own tile in its local metre coordinates.
# Leave SVG rendering and image decoding off the main thread.
static func bake_tile(data: Dictionary) -> Image:
	if data.roads.is_empty() and data.land.is_empty():
		return null # The blank tile already has the background colour.
	var svg := PackedStringArray(['<svg width="%d" height="%d" viewBox="0 0 %d %d">' % [PIXELS,PIXELS,TILE,TILE],
		'<rect width="100%%" height="100%%" fill="#%s"/>' % BASE.to_html(false)])
	for kind: String in LAND:
		for area: Dictionary in data.land:
			if area.kind==kind and area.points.size()>=3:
				svg.append('<path fill="#%s" d="%sZ"/>' % [LAND[kind],_path(area.points)])
	# Roads first, then bridge decks with a dark edge on each side so the
	# river and any lower road stay distinguishable at the crossing.
	var layers: Array[PackedStringArray] = []
	layers.resize(8)
	for road: Dictionary in data.roads:
		if road.points.size()<2:
			continue
		var layer := 2
		match road.kind.trim_suffix("_link"):
			"footway","path","cycleway": layer = 0
			"service","track","pedestrian": layer = 1
			"motorway","trunk","primary","secondary","tertiary": layer = 3
		layers[layer+(4 if road.bridge else 0)].append(_path(road.points))
	for i in layers.size():
		if layers[i].is_empty():
			continue
		var width: int = [2,4,7,10][i%4]
		var lines := " ".join(layers[i])
		if i>=4:
			svg.append('<path fill="none" stroke="#0d1926" stroke-width="%d" stroke-linejoin="round" d="%s"/>' %
				[width+4,lines])
		svg.append('<path fill="none" stroke="#%s" stroke-width="%d" stroke-linejoin="round" stroke-linecap="round" d="%s"/>' %
			[["526675","879ba7","e9f1ef","ffc765"][i%4],width,lines])
	svg.append("</svg>")
	var image := Image.new()
	if image.load_svg_from_string("".join(svg))!=OK:
		push_error("Die Erfurt-Straßenkarte konnte nicht gezeichnet werden.")
		return null
	return image

func attach(id: Vector2i, image: Image) -> void:
	if image:
		_tiles[id] = image
		_changed = _changed or (id-_cell).length_squared()<=2

func drop(id: Vector2i) -> void:
	if _tiles.erase(id):
		_changed = _changed or (id-_cell).length_squared()<=2

# The HUD shows less than 200 m in any direction. Stitch the current
# cell and its eight neighbours only when streaming changes this set.
func _stitch(cell: Vector2i) -> void:
	_cell = cell
	_changed = false
	_local.fill(BASE)
	for z in 3:
		for x in 3:
			var offset := Vector2i(x,z)
			var image: Image = _tiles.get(cell+offset-Vector2i.ONE)
			if image:
				_local.blit_rect(image,Rect2i(0,0,PIXELS,PIXELS),offset*PIXELS)
	if _detail:
		_detail.update(_local)
	else:
		_detail = ImageTexture.create_from_image(_local)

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

func _move(origin: Vector2) -> void:
	_view.position = origin.clamp(CITY.position,CITY.end-_view.size)
	_labels.clear()
	_hover = 0
	_pressed = 0
	mouse_default_cursor_shape = CURSOR_DRAG if _drag else CURSOR_ARROW
	queue_redraw()

func _zoom(factor: float, focus: Vector2) -> void:
	var size_m := (_view.size*factor).clamp(CITY.size/8,CITY.size)
	var origin := _view.position+(_view.size-size_m)*focus
	_view.size = size_m
	_move(origin)

# Pin numbers are one-based, with zero meaning no hit.
func _start_at(point: Vector2) -> int:
	if LIST.has_point(point):
		var number := floori((point.y-LIST.position.y)/ROW)+1
		return number if number<=_starts.size() else 0
	for number: int in _labels:
		if point.distance_to(_labels[number])<=19:
			return number
	return 0

func _input(event: InputEvent) -> void:
	if not overview:
		return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			var number := _start_at(event.position)
			_drag = event.pressed and not number and _frame.has_point(event.position)
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if number else CURSOR_ARROW
			if not event.pressed and number and number==_pressed:
				start_selected.emit(number-1)
			_pressed = number if event.pressed else 0
			return
		if not event.pressed or not _frame.has_point(event.position):
			return
		var focus: Vector2 = (event.position-_frame.position)/_frame.size
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:
			_zoom(0.5,focus)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(2.0,focus)
	elif event is InputEventMouseMotion:
		if _drag:
			_move(_view.position-event.relative*_view.size/_frame.size)
		else:
			var number := _start_at(event.position)
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if number else CURSOR_ARROW
			if _hover!=number:
				_hover = number
				queue_redraw()
	elif event is InputEventKey and event.pressed:
		var step := _view.size*0.1
		match event.keycode:
			KEY_PLUS,KEY_EQUAL,KEY_KP_ADD:
				# Zoom around the car when visible, otherwise the map centre.
				var focus := (_car-_view.position)/_view.size if _view.has_point(_car) else Vector2(0.5,0.5)
				_zoom(0.5,focus)
			KEY_MINUS,KEY_KP_SUBTRACT: _zoom(2.0,Vector2(0.5,0.5))
			KEY_UP: _move(_view.position-Vector2(0,step.y))
			KEY_DOWN: _move(_view.position+Vector2(0,step.y))
			KEY_LEFT: _move(_view.position-Vector2(step.x,0))
			KEY_RIGHT: _move(_view.position+Vector2(step.x,0))

# Several of the old-town starts fit under a single pin at city scale.
# Move each overlapping number outwards and keep the exact point visible.
func _place_pin(at: Vector2, points: PackedVector2Array, used: PackedVector2Array) -> Vector2:
	var bounds := _frame.grow(-20)
	var away := Vector2.ZERO
	for point in points:
		if at.distance_to(point)<39:
			away += at-point
	for radius: float in [0.0,42.0,72.0,108.0]:
		if radius==0 and away!=Vector2.ZERO:
			continue
		for turn: int in [0,1,-1,2,-2,3,-3,4]:
			var p := at+Vector2.from_angle(away.angle()+turn*PI/4)*radius
			if not bounds.has_point(p):
				continue
			var free := true
			for occupied in used:
				if p.distance_to(occupied)<39:
					free = false
					break
			if free:
				return p
	return at.clamp(bounds.position,bounds.end)

func _map() -> void:
	var scale_map := _frame.size/_view.size
	var player := _frame.position+(_car-_view.position)*scale_map
	draw_rect(_frame.grow(5),INK)
	var source := Rect2(_view.position-CITY.position,_view.size)
	var pixels := Vector2(_atlas.get_size())/CITY.size
	draw_texture_rect_region(_atlas,_frame,Rect2(source.position*pixels,source.size*pixels))
	draw_rect(_frame,Color("718895"),false,1)
	var north := _frame.position+Vector2(25,25)
	draw_circle(north,15,INK)
	_text(north.x-14,north.y+6,"N",16,Color.WHITE,28,HORIZONTAL_ALIGNMENT_CENTER)
	var p := _frame.position+Vector2(16,_frame.size.y-18)
	var metres := 2000*_view.size.x/CITY.size.x
	var bar := metres*scale_map.x
	var used := PackedVector2Array([north,player,p,p+Vector2(bar,0),p+Vector2(bar+48,0)])
	_labels.clear()
	var points := PackedVector2Array()
	for point: Vector2 in _starts.values():
		points.append(_frame.position+(point-_view.position)*scale_map)
	for i in points.size():
		var at := points[i]
		if not _frame.has_point(at):
			continue
		var label := _place_pin(at,points,used)
		used.append(label)
		_labels[i+1] = label
		if label!=at:
			draw_line(at,label,INK,5,true)
			draw_line(at,label,GOLD,2,true)
			draw_circle(at,3,GOLD)
	for index: int in _labels:
		_pin(_labels[index],index)
	draw_rect(Rect2(p-Vector2(8,21),Vector2(bar+76,30)),INK)
	draw_line(p,p+Vector2(bar,0),Color.WHITE,3)
	_text(p.x+bar+9,p.y+2,"%d km" % (metres/1000) if metres>=1000 else "%d m" % metres,15)
	if _view.has_point(_car):
		_arrow(player)

func _pin(at: Vector2, index: int) -> void:
	draw_circle(at,18,INK,true,-1,true)
	draw_circle(at,14,MINT if index==_hover else GOLD,true,-1,true)
	_text(at.x-14,at.y+7,str(index),19,INK,28,HORIZONTAL_ALIGNMENT_CENTER)

func _minimap() -> void:
	var frame := Mini.FRAME
	if _border is AtlasTexture:
		frame.position += Vector2(2.7,1.8)
	draw_texture_rect(_border,frame,false)
	var cell := Vector2i((_car/TILE).floor())
	if _changed or cell!=_cell:
		_stitch(cell)
	var center := _car-Vector2(cell-Vector2i.ONE)*TILE
	for i in _uv.size():
		_uv[i] = (center+(_face[i]-CENTER)*2.0)/(3*TILE)
	draw_polygon(_face,PackedColorArray([Color.WHITE]),_uv,_detail)

func _overview() -> void:
	draw_rect(Rect2(0,0,1280,720),INK)
	_map()
	_text(SPACE.position.x,626,"± / Mausrad   Zoom     ·     Pfeile / Ziehen   Verschieben",
			17,LIGHT,SPACE.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	_brand(746,48)
	_text(743,96,"STADTKARTE",39)
	_text(743,129,"%d × %d km   ·   Thüringen" % [CITY.size.x/1000,CITY.size.y/1000],20,LIGHT)
	draw_line(Vector2(743,146),Vector2(1230,146),Color("405563"),2)
	_arrow(Vector2(759,177))
	_text(790,184,_street,_street_px,Color.WHITE,440)
	_text(743,222,"STARTORT WÄHLEN",18,GOLD)
	_text(1040,222,"Ziffer oder Klick",16,LIGHT,190,HORIZONTAL_ALIGNMENT_RIGHT)
	var i := 0
	for place: String in _starts:
		var y := LIST.position.y+ROW*(i+0.5)
		_pin(Vector2(759,y),i+1)
		_text(790,y+7,place,21,MINT if i+1==_hover else Color.WHITE,440)
		i += 1
	draw_line(Vector2(743,581),Vector2(1230,581),Color("405563"),2)
	_text(743,622,"M   Weiterfahren",22,MINT)
	_text(1016,622,"Esc   Menü",22,LIGHT)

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
