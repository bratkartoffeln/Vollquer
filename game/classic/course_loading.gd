extends CanvasLayer
## One window-wide loading screen, including both seats in a duel. Course
## changes also run inside physics ticks, so keep the caller synchronous.
const Level = preload("../tracks/level.gd")
const Minimap = preload("../tracks/minimap.gd")
const Letters = preload("lettering.gd")
const Art = preload("option_art.gd")
const SCREEN := Rect2(0,0,320,180)
const BAR := Rect2(93,138,142,12)
const GRAPHICS := 75
const EFFECTS := 92
const MENU := "res://assets/menu/"
static var _classic: ImageTexture
var active := false
var waiting_for_grid := false
var course := -1
var percent := 0
var seat := 0
var _picture: RID
var _meter: RID
var _textures: Array[Texture2D] = []
var _art: Art
var _hd := false
var _last_draw := 0
var _was_disabled := false

func _init() -> void:
	name = "CourseLoading"
	layer = 120
	hide()

func begin(driver, index: int, hd: bool, graphics_progress := -1) -> void:
	# A restart can replace a grid before its first regular frame.
	waiting_for_grid = false
	if get_tree().process_frame.is_connected(_release_grid):
		get_tree().process_frame.disconnect(_release_grid)
	seat = driver.seat
	if seat==2:
		step(0)
		return
	if DisplayServer.get_name()=="headless" or not driver.preferences or not Level.native():
		return
	show()
	course = index
	_art = driver.preferences.art
	_hd = hd
	_was_disabled = get_viewport().disable_3d
	get_viewport().disable_3d = true
	_picture = _item()
	_meter = _item()
	_background(driver.hud.titles[index],driver.variants.active=="classic")
	active = true
	percent = -1
	if graphics_progress>=0:
		# Optional startup pass. Report completed programs across the whole
		# set before submitting the next one to the graphics driver.
		_present(graphics_progress,"GRAFIK")
		get_viewport().disable_3d = _was_disabled
	else:
		step(0)

# The first part measures the outstanding scene request. The rest is
# weighted by completed work, including CPU preparation of cached scenes.
func collect(path: String) -> PackedScene:
	if active:
		var progress := []
		while ResourceLoader.load_threaded_get_status(path,progress)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if not progress.is_empty():
				step(floori(36*progress[0]))
			OS.delay_msec(2)
	return ResourceLoader.load_threaded_get(path) as PackedScene

func step(value: int) -> void:
	if not active:
		return
	var completed := value if seat==0 else ((seat-1)*100+value)/2
	var next := completed*GRAPHICS/100
	if next<=percent:
		return
	# Driving the render server also swaps buffers. Limit that cost, but
	# show a real intermediate step even when everything was preloaded.
	var now := Time.get_ticks_msec()
	if percent>=0 and now-_last_draw<45 and not (percent<30 and next>=30):
		return
	_present(next,"LADEN")

func _present(next: int, caption: String) -> void:
	percent = next
	RenderingServer.canvas_item_clear(_meter)
	_text(_meter,caption,Rect2(38,136,49,15))
	_fill()
	RenderingServer.force_draw()
	_last_draw = Time.get_ticks_msec()

func graphics() -> void:
	if not active:
		return
	# Submit the label before entering the synchronous OpenGL driver.
	# There is no percentage callback while a program is being linked.
	_present(GRAPHICS,"GRAFIK")
	get_viewport().disable_3d = _was_disabled

func effects() -> void:
	# Draw the track first, then attach the pending effect meshes. Cached
	# effects skip this extra swap entirely.
	if active:
		_present(EFFECTS,"EFFEKTE")

func finish(success := true, grid := false) -> void:
	if not active:
		return
	get_viewport().disable_3d = _was_disabled
	if success:
		_present(100,"FERTIG")
	active = false
	hide()
	waiting_for_grid = grid and success
	RenderingServer.free_rid(_meter)
	RenderingServer.free_rid(_picture)
	_textures.clear()
	_art = null

# The loading screen forces several draws of its own. Only the visible
# signal panel (shared by both seats in a duel) can release the grid.
func grid_drawn() -> void:
	if waiting_for_grid and not RenderingServer.frame_post_draw.is_connected(_grid_presented):
		RenderingServer.frame_post_draw.connect(_grid_presented,CONNECT_ONE_SHOT)

func _grid_presented() -> void:
	# Skip physics ticks catching up with the synchronous load and first draw.
	if waiting_for_grid and is_inside_tree() and not get_tree().process_frame.is_connected(_release_grid):
		get_tree().process_frame.connect(_release_grid,CONNECT_ONE_SHOT)

func _release_grid() -> void:
	waiting_for_grid = false

func _exit_tree() -> void:
	finish(false)

# A queued Control redraw would only be processed after the load returns.
func _item() -> RID:
	var item := RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_interpolated(item,false)
	RenderingServer.canvas_item_set_parent(item,get_canvas())
	RenderingServer.canvas_item_set_transform(item,Transform2D.IDENTITY.scaled(get_viewport().get_visible_rect().size/SCREEN.size))
	RenderingServer.canvas_item_set_default_texture_filter(item,RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if _hd else RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
	return item

func _texture(path: String) -> Texture2D:
	var texture := load(path) as Texture2D
	_textures.append(texture)
	return texture

func _classic_background(label: String) -> void:
	# A quiet chequered band behind the menu map. No course photograph
	# or HD enamel strips are needed while Classic is loading.
	RenderingServer.canvas_item_add_rect(_picture,SCREEN,Color("090d19"))
	for row in 2:
		for x in 16:
			var start := 20*x+10*row
			RenderingServer.canvas_item_add_rect(_picture,Rect2(start,45+10*row,10,10),Color("202e45"))
	var frame := Rect2(Vector2(103,6),Minimap.SIZE)
	var sheet := _texture(MENU+"course_maps.png")
	if course==Level.GERMANY:
		Minimap.classic_germany_map(sheet).draw_rect(_picture,frame,false)
	else:
		sheet.draw_rect_region(_picture,frame,Minimap.region(course))
	var caption := _art.course_caption(label,course,true)
	var button := ImageTexture.create_from_image(_art.picture(_art.column(0,96,[caption],0,false)))
	_textures.append(button)
	button.draw(_picture,Vector2.ZERO)
	RenderingServer.canvas_item_add_rect(_picture,BAR.grow(1),Color("babac3"))
	RenderingServer.canvas_item_add_rect(_picture,BAR,Color("251e25"))

func _background(title: String, classic: bool) -> void:
	if not _hd and not _classic:
		_classic = _bitmap_font()
	if classic:
		_classic_background(Art.name_label(title))
		return
	var file: String = "res://classic/germany/preview.png" if course==Level.GERMANY else MENU+Level.FILES[course]+".png"
	RenderingServer.canvas_item_add_rect(_picture,SCREEN,Color("112745"))
	if ResourceLoader.exists(file):
		var photo := _texture(file)
		var crop := SCREEN.size*minf(photo.get_width()/SCREEN.size.x,photo.get_height()/SCREEN.size.y)
		photo.draw_rect_region(_picture,SCREEN,Rect2((photo.get_size()-crop)*.5,crop),Color(.55,.59,.65))
	var frame := Rect2(102.5,5,115,99)
	if course==Level.GERMANY or _hd:
		Minimap.artwork(course).draw_rect(_picture,frame,false)
	else:
		_texture(MENU+"course_maps.png").draw_rect_region(_picture,frame,Minimap.region(course))
	if _hd:
		Letters.prepare()
	else:
		Letters.prepare_rims()
	var label := Art.name_label(title)
	var width := clampf(_art.width(label)*1.15,105,205)
	# Chequered wings tucked behind the enamel course plate.
	for side: int in [-1,1]:
		for row in 4:
			for col in 8:
				var x := 160+side*(width*.5+col*4-row)-2
				var ink := Color("fff7db") if (row+col)%2==0 else Color("171421")
				RenderingServer.canvas_item_add_rect(_picture,Rect2(x,102+row*4,4,4),ink)
	Letters.bar_on(_picture,Vector2(146-width*.5,98),1,width,false,false)
	_text(_picture,label,Rect2(160-width*.5,101,width,17))
	Letters.bar_on(_picture,Vector2(27,131),1,238,true,false,26)
	RenderingServer.canvas_item_add_rect(_picture,BAR.grow(1),Color("85b6df"))
	RenderingServer.canvas_item_add_rect(_picture,BAR.grow(.5),Color("100e1a"))

# The Classic lettering includes the solid red button behind each glyph.
# Convert its red-to-black edge into a transparent outline for both plates.
func _bitmap_font() -> ImageTexture:
	var palette := Image.create_from_data(256,1,false,Image.FORMAT_RGBA8,_art.colors)
	for i in 256:
		var ink := palette.get_pixel(i,0)
		if ink.r>ink.g*3:
			palette.set_pixel(i,0,Color(0,0,0,clampf(1.0-ink.r/Color("b50000").r,0,1)))
	var sheet := Image.create(512,45,false,Image.FORMAT_RGBA8)
	for c in _art.fonts[1]:
		var index: int = c.unicode_at(0)-32
		var glyph: PackedByteArray = _art.fonts[1][c]
		var width := glyph.size()/15
		for p in glyph.size():
			sheet.set_pixel(index%32*16+p%width,index/32*15+p/width,palette.get_pixel(glyph[p],0))
	return ImageTexture.create_from_image(sheet)

func _text(item: RID, label: String, box: Rect2) -> void:
	if _hd:
		Letters.text_on(item,label,box,Letters.GOLD,_art)
		return
	var scale_by := box.size.x/maxi(1,_art.width(label))
	for c in label:
		var index := c.unicode_at(0)-32
		var width := _art.width(c)
		box.size.x = width*scale_by
		if _art.fonts[1].has(c):
			_classic.draw_rect_region(item,box,Rect2(index%32*16,index/32*15,width,15))
		box.position.x += box.size.x

func _fill() -> void:
	var fill := BAR
	fill.size.x *= percent*.01
	if percent>0:
		RenderingServer.canvas_item_add_rect(_meter,fill,Color("e67b00"))
		fill.size.y -= 2
		RenderingServer.canvas_item_add_rect(_meter,fill,Color("ffcd06"))
		fill.size.y = 2
		RenderingServer.canvas_item_add_rect(_meter,fill,Color("fffba9"))
	for i in range(1,20):
		RenderingServer.canvas_item_add_rect(_meter,Rect2(BAR.position.x+i*BAR.size.x/20,138,.65,12),Color("22130796"))
	var number := str(percent)
	var w := number.length()*10.0
	_text(_meter,number,Rect2(269-w,136,w,15))
	if _hd:
		_text(_meter,"%",Rect2(269,136,13,15))
		return
	# The original bitmap sheet has no percent glyph.
	for ink: Color in [Color("150d08"),Color("ffdf16")]:
		var edge := 1.0 if ink.r<.5 else 0.0
		RenderingServer.canvas_item_add_line(_meter,Vector2(272,149),Vector2(280,139),ink,2+edge*2,true)
		for point in [Vector2(273,140),Vector2(279,148)]:
			RenderingServer.canvas_item_add_circle(_meter,point,1.65+edge,ink)
