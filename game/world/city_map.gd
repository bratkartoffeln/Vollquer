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
const ROWS := 11
const ROW := 32
const LIST := Rect2(737,236.5,494,ROWS*ROW)
const BUS_BUTTON := Rect2(1060,23,170,35)
const BUS_PREV := Rect2(1056,69,42,37)
const BUS_NEXT := Rect2(1188,69,42,37)
const BUS := Color("58dcff")
enum { TOGGLE_BUS = -3, PREV_ROUTE, NEXT_ROUTE }
const FIRST_TAB := -4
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
# Paths, service roads, streets, main roads, railway and tramway.
const RAIL := 4
const TRAM := 5
const LINE_COLORS := ["526675","879ba7","e9f1ef","ffc765","ada2e5","ff8395"]
const LINE_WIDTHS := [2.0,4.0,7.0,10.0,2.6,2.0]
const CREDIT := "© OpenStreetMap-Mitwirkende · ODbL  |  Höhe © GDI-Th · dl-de/by-2-0 · bearbeitet via Mapterhorn"
const LINKS := "www.openstreetmap.org/copyright     ·     www.govdata.de/dl-de/by-2-0     ·     mapterhorn.com/attribution"
const ELEVATION := "produced using Copernicus WorldDEM-30 © DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by the European Union and ESA; all rights reserved."
const KEYS := {
	"WASD / Pfeile":"Fahren", "Shift":"Turbo", "Leertaste":"Handbremse",
	"C":"Kamera", "Q":"Rückblick", "R":"Zurücksetzen", "0–9 / L":"Startort"
}

var overview := false:
	set(value):
		if overview==value:
			return
		overview = value
		mouse_filter = Control.MOUSE_FILTER_STOP if value else Control.MOUSE_FILTER_IGNORE
		mouse_default_cursor_shape = CURSOR_ARROW
		_bus = false
		_drag = false
		_pressed = 0
		_hover = 0
		_labels.clear()
		if value:
			_show_page(_page)
		queue_redraw()
var _starts: Dictionary
var _bounds := CITY
var _statewide := false
var tunnel_keys := false
var _pages: Array[PackedInt32Array] = []
var _page := 0
var _city_atlas: ImageTexture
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
var _routes: Array = []
var _bus := false
var _route := -1
var _before_bus := CITY
var _selected := -1
var _scroll := 0

func start_at(slot: int) -> int:
	# Driving retains the eleven familiar Erfurt keys. In the atlas keys
	# select the active page, whose pin numbers are independent of OSM IDs.
	var page := _page if overview and not _bus else 0
	return _pages[page][slot] if slot>=0 and slot<_pages[page].size() else -1

func focus_start(index: int) -> void:
	for page in range(_pages.size()-1,-1,-1):
		if index in _pages[page]:
			_page = page
			return

func _show_page(index: int) -> void:
	_page = posmod(index,_pages.size())
	_drag = false
	_view = _bounds
	if _statewide and _page==0:
		# Preserve the atlas frame's aspect ratio when fitting the city.
		_view.size /= minf(_bounds.size.x/CITY.size.x,_bounds.size.y/CITY.size.y)
		_move(CITY.get_center()-_view.size*0.5)
	else:
		_move(_bounds.position)

func _tab(index: int) -> Rect2:
	var width := 488.0/_pages.size()
	return Rect2(742+width*index,198,width-4,32)

func setup(city: MapData, starts: Dictionary, hd: bool) -> void:
	var atlas := city.overview
	var buses := city.buses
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
	_bounds = city.bounds
	_statewide = city.statewide
	_pages.append(PackedInt32Array(range(mini(ROWS,starts.size()))))
	if _statewide:
		# The Domplatz doubles as the Erfurt pin on the first state page.
		var state := PackedInt32Array([0])
		state.append_array(PackedInt32Array(range(ROWS,starts.size())))
		for i in range(0,state.size(),ROWS):
			_pages.append(state.slice(i,i+ROWS))
		if city.erfurt_overview:
			if not city.erfurt_overview.has_mipmaps():
				city.erfurt_overview.generate_mipmaps()
			_city_atlas = ImageTexture.create_from_image(city.erfurt_overview)
	if buses:
		_routes = buses.routes
	var extent := _bounds.size*minf(SPACE.size.x/_bounds.size.x,SPACE.size.y/_bounds.size.y)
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
	var title := street if street else ("Thüringen" if _statewide else "Erfurt")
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
	var rails: Array = data.get("rails",[])
	if data.roads.is_empty() and data.land.is_empty() and rails.is_empty():
		return null # The blank tile already has the background colour.
	var svg := PackedStringArray(['<svg width="%d" height="%d" viewBox="0 0 %d %d">' % [PIXELS,PIXELS,TILE,TILE],
		'<rect width="100%%" height="100%%" fill="#%s"/>' % BASE.to_html(false)])
	for kind: String in LAND:
		for area: Dictionary in data.land:
			if area.kind==kind and area.points.size()>=3:
				svg.append('<path fill="#%s" d="%sZ"/>' % [LAND[kind],_path(area.points)])
	# Thin rails remain visible within the wider streets. Repeat the same
	# paint order on decks so a road bridge also covers the track below.
	var deck := LINE_COLORS.size()
	var layers: Array[PackedStringArray] = []
	layers.resize(deck*2)
	for road: Dictionary in data.roads:
		if road.points.size()<2:
			continue
		var layer := 2
		match road.kind.trim_suffix("_link"):
			"footway","path","cycleway": layer = 0
			"service","track","pedestrian": layer = 1
			"motorway","trunk","primary","secondary","tertiary": layer = 3
		layers[layer+(deck if road.bridge else 0)].append(_path(road.points))
	for rail: Dictionary in rails:
		if rail.tunnel or rail.points.size()<2:
			continue
		var layer := TRAM if rail.kind=="tram" else RAIL
		layers[layer+(deck if rail.bridge else 0)].append(_path(rail.points))
	for i in layers.size():
		if layers[i].is_empty():
			continue
		var layer := i%deck
		var width: float = LINE_WIDTHS[layer]
		var lines := " ".join(layers[i])
		if i>=deck:
			svg.append('<path fill="none" stroke="#0d1926" stroke-width="%.1f" stroke-linejoin="round" d="%s"/>' %
				[width+(1.5 if layer==TRAM else 4.0),lines])
		svg.append('<path fill="none" stroke="#%s" stroke-width="%.1f" stroke-linejoin="round" stroke-linecap="round" d="%s"/>' %
			[LINE_COLORS[layer],width,lines])
	svg.append("</svg>")
	var image := Image.new()
	if image.load_svg_from_string("".join(svg))!=OK:
		push_error("Die World-Straßenkarte konnte nicht gezeichnet werden.")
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
	_text(x+42,y,"WORLD  /  THÜRINGEN" if _statewide else "WORLD  /  ERFURT",19,MINT)

func _arrow(at: Vector2) -> void:
	var ahead := Vector2.UP.rotated(-_yaw)
	var right := ahead.orthogonal()
	for k: float in [1.35,1.0]:
		var base := at-ahead*9*k
		draw_colored_polygon(PackedVector2Array([at+ahead*14*k,base+right*10*k,
			at-ahead*5*k,base-right*10*k]),INK if k>1 else MINT)

func _move(origin: Vector2) -> void:
	_view.position = origin.clamp(_bounds.position,_bounds.end-_view.size)
	_labels.clear()
	_hover = 0
	_pressed = 0
	mouse_default_cursor_shape = CURSOR_DRAG if _drag else CURSOR_ARROW
	queue_redraw()

func _zoom(factor: float, focus: Vector2) -> void:
	var size_m := (_view.size*factor).clamp(_bounds.size/(64 if _statewide else 8),_bounds.size)
	var origin := _view.position+(_view.size-size_m)*focus
	_view.size = size_m
	_move(origin)

func _initial_route() -> int:
	for i in _routes.size():
		for stop: Dictionary in _routes[i].stops:
			if "Hauptbahnhof" in stop.name or "Busbahnhof" in stop.name or "Anger" in stop.name:
				return i
	return 0

func _toggle_bus() -> void:
	if _routes.is_empty():
		return
	_bus = not _bus
	_drag = false
	if _bus:
		_before_bus = _view
		_show_route(_initial_route() if _route<0 else _route)
	else:
		_view = _before_bus
		_move(_view.position)

func _show_route(index: int) -> void:
	_route = posmod(index,_routes.size())
	_selected = -1
	_scroll = 0
	var route: Dictionary = _routes[_route]
	# Routes may leave the playable area. Keep their visible stops in view.
	var points := PackedVector2Array()
	for path: PackedVector2Array in route.paths:
		points.append_array(path)
	for stop: Dictionary in route.stops:
		points.append(stop.point)
	var bounds := Rect2(points[0],Vector2.ZERO) if points.size() else _bounds
	for p in points:
		bounds = bounds.expand(p)
	bounds = bounds.intersection(_bounds)
	_view = _bounds
	for i in (6 if _statewide else 3):
		if bounds.size.x*1.14>_view.size.x*0.5 or bounds.size.y*1.14>_view.size.y*0.5:
			break
		_view.size *= 0.5
	_move(bounds.get_center()-_view.size*0.5)

func _select_stop(index: int) -> void:
	var stops: Array = _routes[_route].stops
	if stops.is_empty():
		return
	_selected = posmod(index,stops.size())
	_scroll = clampi(_selected-4,0,maxi(0,stops.size()-ROWS))
	_move(stops[_selected].point-_view.size*0.5)

# Positive IDs select a pin or stop, negative IDs select an action.
# The tenth pin displays key 0. ID 0 means no hit.
func _hit(point: Vector2) -> int:
	if not _routes.is_empty() and BUS_BUTTON.has_point(point):
		return TOGGLE_BUS
	if _statewide and not _bus:
		for page in _pages.size():
			if _tab(page).has_point(point):
				return FIRST_TAB-page
	if _bus:
		if BUS_PREV.has_point(point):
			return PREV_ROUTE
		if BUS_NEXT.has_point(point):
			return NEXT_ROUTE
	if LIST.has_point(point):
		var number := floori((point.y-LIST.position.y)/ROW)+1
		if _bus:
			return number+_scroll if number+_scroll<=_routes[_route].stops.size() else 0
		return start_at(number-1)+1
	var distance := 10.0 if _bus else 19.0
	var nearest := 0
	for number: int in _labels:
		var d := point.distance_to(_labels[number])
		if d<=distance:
			nearest = number
			distance = d
	return nearest

func _activate(id: int) -> void:
	if id<=FIRST_TAB:
		_show_page(FIRST_TAB-id)
		return
	match id:
		TOGGLE_BUS: _toggle_bus()
		PREV_ROUTE: _show_route(_route-1)
		NEXT_ROUTE: _show_route(_route+1)
		_:
			if _bus:
				_select_stop(id-1)
			else:
				start_selected.emit(id-1)

func _input(event: InputEvent) -> void:
	if not overview:
		return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			var number := _hit(event.position)
			_drag = event.pressed and not number and _frame.has_point(event.position)
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if number else CURSOR_ARROW
			if not event.pressed and number and number==_pressed:
				_activate(number)
			_pressed = number if event.pressed else 0
			return
		if not event.pressed:
			return
		if _bus and LIST.has_point(event.position):
			var delta := int(event.button_index==MOUSE_BUTTON_WHEEL_DOWN)-int(event.button_index==MOUSE_BUTTON_WHEEL_UP)
			_scroll = clampi(_scroll+delta*3,0,maxi(0,_routes[_route].stops.size()-ROWS))
			_hover = _hit(event.position)
			queue_redraw()
			return
		if not _frame.has_point(event.position):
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
			var number := _hit(event.position)
			mouse_default_cursor_shape = CURSOR_POINTING_HAND if number else CURSOR_ARROW
			if _hover!=number:
				_hover = number
				queue_redraw()
	elif event is InputEventKey and event.pressed:
		var step := _view.size*0.1
		match event.keycode:
			KEY_B:
				if not event.echo:
					_toggle_bus()
			KEY_PAGEUP,KEY_PAGEDOWN:
				var step_page := -1 if event.keycode==KEY_PAGEUP else 1
				if _bus:
					_show_route(_route+step_page)
				elif _statewide:
					_show_page(_page+step_page)
			KEY_TAB:
				if _bus:
					_select_stop(maxi(0,_selected)-1 if event.shift_pressed else _selected+1)
			KEY_PLUS,KEY_EQUAL,KEY_KP_ADD:
				var focus := Vector2(0.5,0.5)
				if not _bus and _view.has_point(_car):
					focus = (_car-_view.position)/_view.size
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
	var source := Rect2(_view.position-_bounds.position,_view.size)
	var pixels := Vector2(_atlas.get_size())/_bounds.size
	draw_texture_rect_region(_atlas,_frame,Rect2(source.position*pixels,source.size*pixels))
	if _city_atlas and _view.size.x<CITY.size.x*2 and _view.intersects(CITY):
		var visible_city := _view.intersection(CITY)
		var at := (_frame.position+(visible_city.position-_view.position)*scale_map)
		var density := Vector2(_city_atlas.get_size())/CITY.size
		draw_texture_rect_region(_city_atlas,Rect2(at,visible_city.size*scale_map),
				Rect2((visible_city.position-CITY.position)*density,visible_city.size*density))
	_labels.clear()
	if _bus:
		_bus_map(scale_map)
	draw_rect(_frame,Color("718895"),false,1)
	var north := _frame.position+Vector2(25,25)
	draw_circle(north,15,INK)
	_text(north.x-14,north.y+6,"N",16,Color.WHITE,28,HORIZONTAL_ALIGNMENT_CENTER)
	var p := _frame.position+Vector2(16,_frame.size.y-18)
	var metres := 250.0
	for mark: float in [20000,10000,5000,2000,1000,500]:
		if mark*scale_map.x<=90:
			metres = mark
			break
	var bar := metres*scale_map.x
	if not _bus:
		_pins(scale_map,PackedVector2Array([north,player,p,p+Vector2(bar,0),p+Vector2(bar+48,0)]))
	draw_rect(Rect2(p-Vector2(8,21),Vector2(bar+76,30)),INK)
	draw_line(p,p+Vector2(bar,0),Color.WHITE,3)
	_text(p.x+bar+9,p.y+2,"%d km" % (metres/1000) if metres>=1000 else "%d m" % metres,15)
	if _view.has_point(_car):
		_arrow(player)

func _bus_map(scale_map: Vector2) -> void:
	var route: Dictionary = _routes[_route]
	var transform_map := Transform2D.IDENTITY.scaled(scale_map)
	transform_map.origin = _frame.position-_view.position*scale_map
	var frame := PackedVector2Array([_frame.position,Vector2(_frame.end.x,_frame.position.y),
		_frame.end,Vector2(_frame.position.x,_frame.end.y)])
	for path: PackedVector2Array in route.paths:
		if path.size()<2:
			continue
		for part in Geometry2D.intersect_polyline_with_polygon(transform_map*path,frame):
			draw_polyline(part,INK,9,true)
			draw_polyline(part,BUS,4,true)
	for i in route.stops.size():
		var at: Vector2 = transform_map*route.stops[i].point
		if not _frame.has_point(at):
			continue
		_labels[i+1] = at
		draw_circle(at,5,INK,true,-1,true)
		draw_circle(at,3,Color.WHITE,true,-1,true)
	for id in [_selected+1,_hover]:
		if _labels.has(id):
			draw_circle(_labels[id],10,INK,true,-1,true)
			draw_circle(_labels[id],7,GOLD if id==_selected+1 else MINT,true,-1,true)

func _pins(scale_map: Vector2, used: PackedVector2Array) -> void:
	var points := PackedVector2Array()
	var active := _pages[_page]
	var places := _starts.values()
	for i in active:
		var point: Vector2 = places[i]
		points.append(_frame.position+(point-_view.position)*scale_map)
	# Other state destinations remain available by click. Represent the
	# eleven close Erfurt starts with just one pin outside the city page.
	for i in places.size():
		if i in active or (i>0 and i<ROWS):
			continue
		var at: Vector2 = _frame.position+(places[i]-_view.position)*scale_map
		if not _frame.has_point(at):
			continue
		used.append(at)
		_labels[i+1] = at
		draw_circle(at,10,INK,true,-1,true)
		draw_circle(at,7,MINT if i+1==_hover else LIGHT,true,-1,true)
	for i in points.size():
		var at := points[i]
		if not _frame.has_point(at):
			continue
		var label := _place_pin(at,points,used)
		used.append(label)
		_labels[active[i]+1] = label
		if label!=at:
			draw_line(at,label,INK,5,true)
			draw_line(at,label,GOLD,2,true)
			draw_circle(at,3,GOLD)
	for index in active:
		if _labels.has(index+1):
			_pin(_labels[index+1],index)
	if _statewide and _labels.has(_hover):
		var title := _place_name(_hover-1)
		var width := _bold.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+24
		var p := _labels[_hover]+Vector2(-width*0.5,-57)
		if p.y<_frame.position.y:
			p.y += 84
		p.x = clampf(p.x,_frame.position.x,_frame.end.x-width)
		draw_rect(Rect2(p,Vector2(width,30)),INK)
		_text(p.x,p.y+21,title,17,MINT,width,HORIZONTAL_ALIGNMENT_CENTER)

func _place_name(index: int) -> String:
	return "Erfurt · Domplatz" if index==0 and _page>0 else _starts.keys()[index]

func _pin(at: Vector2, index: int) -> void:
	var number := _pages[_page].find(index)+1
	draw_circle(at,18,INK,true,-1,true)
	draw_circle(at,14,MINT if index+1==_hover else GOLD,true,-1,true)
	_text(at.x-14,at.y+7,"L" if number==11 else str(number%10),19,INK,28,HORIZONTAL_ALIGNMENT_CENTER)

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

func _start_panel() -> void:
	_text(743,96,"LANDESKARTE" if _page>0 else "STADTKARTE",36)
	if _statewide:
		_text(743,129,"Bild ↑ / ↓    Startorte wechseln",17,LIGHT)
	else:
		_text(743,129,"%d × %d km   ·   Thüringen" % [CITY.size.x/1000,CITY.size.y/1000],20,LIGHT)
	draw_line(Vector2(1072,87),Vector2(1100,87),Color(LINE_COLORS[TRAM]),3)
	_text(1110,93,"Straßenbahn",17,LIGHT)
	draw_line(Vector2(1072,117),Vector2(1100,117),Color(LINE_COLORS[RAIL]),3)
	_text(1110,123,"Eisenbahn",17,LIGHT)
	draw_line(Vector2(743,146),Vector2(1230,146),Color("405563"),2)
	_arrow(Vector2(759,177))
	_text(790,184,_street,_street_px,Color.WHITE,440)
	if _statewide:
		for i in _pages.size():
			var rect := _tab(i)
			var label := "Erfurt" if i==0 else "Thüringen %d" % i
			if i==_page:
				draw_rect(rect,MINT)
				_text(rect.position.x,220,label,17,INK,rect.size.x,HORIZONTAL_ALIGNMENT_CENTER)
			else:
				_button(rect,label,FIRST_TAB-i)
	else:
		_text(743,222,"STARTORT WÄHLEN",18,GOLD)
		_text(1040,222,"Taste oder Klick",16,LIGHT,190,HORIZONTAL_ALIGNMENT_RIGHT)
	var active := _pages[_page]
	for row in active.size():
		var i := active[row]
		var y := LIST.position.y+ROW*(row+0.5)
		_pin(Vector2(759,y),i)
		_text(790,y+7,_place_name(i),21,MINT if i+1==_hover else Color.WHITE,440)

func _button(bounds: Rect2, label: String, action: int) -> void:
	var active := _hover==action
	draw_rect(bounds,BUS if active else Color("20394a"))
	_text(bounds.position.x,bounds.get_center().y+6,label,17,INK if active else BUS,
			bounds.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func _bus_panel() -> void:
	var route: Dictionary = _routes[_route]
	var stops: Array = route.stops
	_text(743,96,"BUS  "+route.ref,36,BUS,300)
	_button(BUS_PREV,"◀",PREV_ROUTE)
	_button(BUS_NEXT,"▶",NEXT_ROUTE)
	_text(BUS_PREV.end.x,94,"%d / %d" % [_route+1,_routes.size()],16,Color.WHITE,
			BUS_NEXT.position.x-BUS_PREV.end.x,HORIZONTAL_ALIGNMENT_CENTER)
	if route.origin.is_empty() and route.destination.is_empty():
		_text(743,145,route.name,17,Color.WHITE,486)
	else:
		_text(743,130,"Von",16,LIGHT)
		_text(810,130,route.origin,19,Color.WHITE,420)
		_text(743,162,"Nach",16,LIGHT)
		_text(810,162,route.destination,19,Color.WHITE,420)
	draw_line(Vector2(743,185),Vector2(1230,185),Color("405563"),2)
	if stops.is_empty():
		_text(743,222,"Keine Haltestellen im Kartenausschnitt",18,LIGHT)
		return
	var heading := "1 HALTESTELLE" if stops.size()==1 else "%d HALTESTELLEN" % stops.size()
	if route.get("partial",false):
		heading += "  ·  TEILSTRECKE"
	_text(743,222,heading,17,GOLD)
	_text(1040,222,"Mausrad  ·  Tab",16,LIGHT,190,HORIZONTAL_ALIGNMENT_RIGHT)
	var count := mini(stops.size(),ROWS)
	if count>1:
		var first := Vector2(759,LIST.position.y+ROW*0.5)
		draw_line(first,first+Vector2.DOWN*ROW*(count-1),BUS,3)
	for row in count:
		var i := _scroll+row
		var y := LIST.position.y+ROW*(row+0.5)
		var color := GOLD if i==_selected else (MINT if i+1==_hover else Color.WHITE)
		draw_circle(Vector2(759,y),8,INK,true,-1,true)
		draw_circle(Vector2(759,y),5,color,true,-1,true)
		_text(780,y+6,stops[i].name,18,color,432)
	if stops.size()>count:
		var step := LIST.size.y/stops.size()
		draw_rect(Rect2(1226,LIST.position.y,4,LIST.size.y),Color("405563"))
		draw_rect(Rect2(1226,LIST.position.y+_scroll*step,4,count*step),BUS)

func _overview() -> void:
	draw_rect(Rect2(0,0,1280,720),INK)
	_map()
	_text(SPACE.position.x,626,"± / Mausrad   Zoom     ·     Pfeile / Ziehen   Verschieben",
			17,LIGHT,SPACE.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	_brand(746,48)
	if not _routes.is_empty():
		_button(BUS_BUTTON,"B    Karte" if _bus else "B    Buslinien",TOGGLE_BUS)
	if _bus:
		_bus_panel()
	else:
		_start_panel()
	draw_line(Vector2(743,592),Vector2(1230,592),Color("405563"),2)
	if tunnel_keys and not _bus:
		_text(743,622,"J  Jagdbergtunnel     K  Lobdeburgtunnel",16,MINT)
		_text(1080,622,"M  Weiter   Esc  Menü",15,LIGHT)
	else:
		_text(743,622,"M   Weiterfahren",22,MINT)
		_text(1016,622,"Esc   Menü",22,LIGHT)

func _draw() -> void:
	if _key_positions.is_empty():
		return
	if overview:
		_overview()
		if _bus:
			_text(0,661,"Bild ↑ / ↓   Linie und Richtung wechseln     ·     Klick / Tab   Haltestelle zeigen     ·     B   Karte",
					17,BUS,1280,HORIZONTAL_ALIGNMENT_CENTER)
		else:
			var i := 0
			for key: String in KEYS:
				_text(_key_positions[i].x,661,key,16,MINT)
				_text(_key_positions[i].y,661,KEYS[key],16)
				i += 1
		_text(0,681 if _statewide else 687,CREDIT,14,LIGHT,1280,HORIZONTAL_ALIGNMENT_CENTER)
		_text(0,697 if _statewide else 708,LINKS,14,LIGHT,1280,HORIZONTAL_ALIGNMENT_CENTER)
		if _statewide:
			_text(0,714,ELEVATION,12,LIGHT,1280,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		_minimap()
		draw_rect(Rect2(258,700,764,20),INK)
		_text(0,715,CREDIT,14,LIGHT,1280,HORIZONTAL_ALIGNMENT_CENTER)
