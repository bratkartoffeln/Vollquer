extends Control
## Keyboard, gamepad and mouse share the same selection and activation paths.
const Race = preload("../tracks/competition.gd")
const Fleet = preload("../tracks/fleet.gd")
const Showroom = preload("showroom.gd")
const COURSE_WIDTHS := [177,112,143,117,136,111,149]
enum {HOME, SETUP, OPTIONS, RECORDS, MODES, MULTI, QUIT, CARS, COURSES}
const FILM_PAGES := [HOME,MODES,MULTI,RECORDS,QUIT,CARS,COURSES]
const Film = preload("menu_film.gd")
const ORDER := [Race.CUP,Race.SINGLE,Race.TRIAL,Race.PURSUIT]
const SCREEN := Rect2(64,0,1152,720)
const FREE_BUTTON := Rect2(519,647,242,48)
const PAGES := {HOME:0, MODES:5, MULTI:9}
const WIDTHS := {HOME:[151,133,101,91,90], MODES:[160,149,123,186], MULTI:[146,160]}
const LEFT := {HOME:70, MODES:73, MULTI:71}
const Minimap = preload("../tracks/minimap.gd")
const GOLD := Color("ffce32")
var page := HOME:
	set(value):
		page = value
		update_preview()
		texture_filter = TEXTURE_FILTER_LINEAR if page in FILM_PAGES else TEXTURE_FILTER_NEAREST
		boxes.clear()
		record_view = -1
		queue_redraw()
var row := 0
var host
var race: Race
var rules: Fleet.Rules
var images := {}
var clicks := AudioStreamPlayer.new()
var sfx := {}
var volume := 8
var free_mode := false
var duel := false
var second := Fleet.ORDER.find(0)
var player := 0
var preview: Showroom
var boxes: Array[Rect2] = []
var record_track := 0
var record_lap := false
var record_view := -1
var record_page: ImageTexture
var boards: Image
var film: Film
var movie: ImageTexture
var age := 0.0
var frame := -1

func setup(game) -> void:
	host = game
	race = host.race
	rules = host.fleet.rules
	texture_filter = TEXTURE_FILTER_LINEAR
	for title in ["front","red_lite","bluelite","Conspr","bilar","Trk_spr","Car_sel","players","courses","course_maps","ratings"]:
		images[title] = load("res://assets/menu/"+title+".png")
	images.boards = load("res://assets/menu/boards.png")
	boards = images.boards.get_image()
	for title in ["0_sel","1_flip","2_no"]:
		sfx[title] = load("res://assets/menu/"+title+".wav")
	add_child(clicks)
	visibility_changed.connect(update_preview)
	clicks.volume_db = -8
	volume = clampi(int(race.config.get_value("options","volume",8)),0,10)
	race.obstacles = race.config.get_value("options","hazards",true)
	race.show_ghost = race.config.get_value("options","ghost",true)
	AudioServer.set_bus_volume_linear(0,volume/10.0)

func update_preview() -> void:
	if preview:
		preview.render_target_update_mode = SubViewport.UPDATE_ALWAYS if page==CARS and is_visible_in_tree() else SubViewport.UPDATE_DISABLED

func _process(delta: float) -> void:
	if not rules or not is_visible_in_tree() or not page in FILM_PAGES:
		return
	if page==CARS:
		preview.advance(delta)
		if preview.progress<1:
			queue_redraw()
	if not film:
		film = load("res://assets/menu/film.res")
	age = fmod(age+delta*17.0,film.frames.size())
	if int(age)==frame:
		return
	frame = int(age)
	var image := film.picture(frame)
	if image:
		if movie:
			movie.update(image)
		else:
			movie = ImageTexture.create_from_image(image)
	queue_redraw()

func sound(key: String) -> void:
	clicks.stream = sfx[key]
	clicks.play()

func count() -> int:
	if page in WIDTHS:
		return WIDTHS[page].size()
	if page==SETUP:
		return 3
	if page==COURSES:
		return mini(7,5+race.unlock)
	return 6 if page==OPTIONS else 2

func options() -> void:
	race.config.set_value("cup","selected",race.skill)
	race.config.set_value("options","volume",volume)
	race.config.set_value("options","hazards",race.obstacles)
	race.config.set_value("options","ghost",race.show_ghost)
	race.config.save(race.save_path)
	AudioServer.set_bus_volume_linear(0,volume/10.0)

func handle(event: InputEvent) -> void:
	var code := KEY_NONE
	if event is InputEventKey and event.pressed:
		code = event.keycode
	elif event is InputEventJoypadButton and event.pressed:
		code = {JOY_BUTTON_Y:KEY_F,JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_DPAD_UP:KEY_UP,
			JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT}.get(event.button_index,KEY_NONE)
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_RIGHT:
				code = KEY_ESCAPE
			elif event.button_index==MOUSE_BUTTON_LEFT and page==HOME and FREE_BUTTON.has_point(event.position):
				code = KEY_F
		for i in (boxes.size() if code==KEY_NONE else 0):
			if boxes[i].has_point(event.position):
				if page==CARS:
					if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
						code = [KEY_LEFT,KEY_ENTER,KEY_RIGHT][i]
					break
				if row!=i:
					row = i
					queue_redraw()
				if event is InputEventMouseButton and event.pressed:
					if event.button_index!=MOUSE_BUTTON_LEFT:
						return
					if page==RECORDS or ((page==SETUP or page==OPTIONS) and row<count()-1):
						code = KEY_LEFT if event.position.x<boxes[i].get_center().x else KEY_RIGHT
					else:
						code = KEY_ENTER
				break
	if code == KEY_NONE:
		return
	if code in [KEY_ESCAPE,KEY_BACKSPACE]:
		sound("2_no")
		back()
	elif code==KEY_F and page==HOME:
		sound("0_sel")
		open_setup(true,false)
	elif code in [KEY_UP,KEY_DOWN]:
		if page==CARS:
			return
		row = posmod(row+(1 if code==KEY_DOWN else -1),count())
		sound("1_flip")
	elif code in [KEY_LEFT,KEY_RIGHT]:
		select(1 if code==KEY_RIGHT else -1)
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		sound("0_sel")
		activate()
	queue_redraw()

func select(delta: int) -> void:
	if page==CARS:
		set_car(preview.step(delta))
	elif page==COURSES:
		return
	elif page==RECORDS:
		if row==0:
			record_track = posmod(record_track+delta,7)
		else:
			record_lap = not record_lap
	elif page==SETUP and row<count()-1:
		race.cursor = row+1
		race.select(delta)
		host.preview()
	elif page==OPTIONS:
		match row:
			0: volume = clampi(volume+delta,0,10)
			1: race.obstacles = not race.obstacles
			2: race.show_ghost = not race.show_ghost
			3,4:
				race.cursor = row
				race.select(delta)
		options()
	sound("1_flip")

func back() -> void:
	if page==HOME:
		page = QUIT
		row = 1
	elif page==COURSES or (page==CARS and player==1):
		choose_car(1 if page==COURSES and duel else 0)
	elif page==CARS:
		page = MULTI if duel else MODES
		row = 0 if duel else ORDER.find(race.mode)
	else:
		row = {MULTI:1, OPTIONS:2, RECORDS:3, QUIT:4}.get(page,0)
		page = HOME

func open_setup(free: bool, split: bool) -> void:
	free_mode = free
	duel = split
	race.mode = Race.SINGLE if free or split else ORDER[row]
	if free:
		page = SETUP
		row = 0
		host.preview()
	else:
		choose_car(0)

func choose_car(index: int) -> void:
	if not preview:
		preview = Showroom.new()
		add_child(preview)
		preview.setup()
	player = index
	var model: int = Fleet.ORDER[race.slot if player==0 else second]
	set_car(preview.choose(model,race.unlock,race.config.get_value("cup","mirror_complete",false)))
	page = CARS
	row = 0

func set_car(model: int) -> void:
	if player==0:
		race.slot = Fleet.ORDER.find(model)
	else:
		second = Fleet.ORDER.find(model)

func activate() -> void:
	if page==HOME:
		page = [MODES,MULTI,OPTIONS,RECORDS,QUIT][row]
		row = 1 if page==QUIT else 0
		if page==RECORDS:
			record_track = 0
			record_lap = false
	elif page==QUIT:
		if row==0:
			get_tree().quit()
		else:
			back()
	elif page==RECORDS:
		row = 1-row
	elif page==MODES:
		open_setup(false,false)
	elif page==MULTI:
		if row==0:
			open_setup(false,true)
		else:
			sound("2_no")
	elif page==SETUP:
		host.go(true)
	elif page==CARS:
		if duel and player==0:
			choose_car(1)
		elif race.mode==Race.CUP:
			host.go(false)
		else:
			page = COURSES
			row = race.track if race.track<count() else 0
	elif page==COURSES:
		race.track = row
		if duel:
			get_tree().set_meta("duel",[race.track,race.slot,second,race.laps,race.obstacles])
			get_tree().change_scene_to_file("res://classic/duel.tscn")
		else:
			host.go(false)
	elif page==OPTIONS and row<count()-1:
		select(1)
	else:
		back()

func text_at(pos: Vector2, value: String, size: int, color := Color.WHITE) -> void:
	draw_string(ThemeDB.fallback_font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func letters(value: String, center: Vector2, zoom: float, limit: float, blue := false) -> void:
	var s := value.to_upper().replace("Ä","AE").replace("Ü","UE").replace("Ö","OE")
	var width := 0
	var glyphs := PackedInt32Array()
	for ch in s:
		var j := clampi(ch.unicode_at(0)-32,0,223)
		glyphs.append(j)
		width += rules.widths[j] if rules.widths[j] else 7
	zoom = minf(zoom,limit/maxf(1,width))
	var pos := center-Vector2(width,15)*zoom/2
	for j in glyphs:
		var w := rules.widths[j]
		if w:
			var src := Rect2((j%32)*16,(j/32)*15,w,15)
			draw_texture_rect_region(images["bluelite" if blue else "red_lite"],Rect2(pos.round(),Vector2(w,15)*zoom),src)
		pos.x += (w if w else 7)*zoom

func bar(rect: Rect2, blue := false) -> void:
	var src := 69 if blue else 0
	var end := 124 if blue else 69
	var r := rect.size.y*0.52
	var pic: Texture2D = images.Conspr
	draw_texture_rect_region(pic,Rect2(rect.position,Vector2(r,rect.size.y)),Rect2(src,0,12,23))
	draw_texture_rect_region(pic,Rect2(rect.position+Vector2(r,0),Vector2(rect.size.x-r*2,rect.size.y)),Rect2(src+16,0,18,23))
	draw_texture_rect_region(pic,Rect2(rect.end.x-r,rect.position.y,r,rect.size.y),Rect2(end-12,0,12,23))

func line(i: int, title: String, value := "") -> void:
	var active := i==row
	var y := 210+i*66
	var rect := Rect2(51,y,556,56)
	boxes.append(rect)
	if active:
		draw_rect(rect.grow(4),Color("ffcc2830"))
		draw_colored_polygon(PackedVector2Array([Vector2(18,y+13),Vector2(42,y+28),Vector2(18,y+43)]),GOLD)
	var left := rect
	if value:
		left.size.x = 205
	bar(left)
	letters(title,left.get_center(),1.96,left.size.x-32)
	if value:
		var right := Rect2(258,y,349,56)
		bar(right,true)
		letters(value,right.get_center(),1.75,315,true)
	if not active:
		draw_rect(rect,Color(0,0,0,0.19))

func draw_corners() -> void:
	# Round the corners of the 320 x 200 picture like the Windows display.
	var radius := 16.0*SCREEN.size.x/320
	for sign_x in [-1,1]:
		for sign_y in [-1,1]:
			var direction := Vector2(sign_x,sign_y)
			var corner := SCREEN.get_center()+SCREEN.size*direction*0.5
			var arc := PackedVector2Array([corner])
			for step in 17:
				var inward := Vector2.ONE-Vector2.from_angle(PI*step/32)
				arc.append(corner-radius*inward*direction)
			draw_colored_polygon(arc,Color.BLACK)

func plate(pic: Texture2D, pos: Vector2, src: Rect2, scale_by := 1.0) -> void:
	var zoom := SCREEN.size.x/320
	var rect := Rect2(SCREEN.position+pos*zoom,src.size*zoom)
	if scale_by!=1:
		rect = Rect2(rect.get_center()-rect.size*scale_by/2,rect.size*scale_by)
	draw_texture_rect_region(pic,rect,src)

func draw_selection() -> void:
	plate(images.front,Vector2.ZERO,Rect2(0,0,320,60))
	var zoom := SCREEN.size.x/320
	if page==COURSES:
		plate(images.course_maps,Vector2(193,78),Minimap.region(row))
		var index: int = [0,5,11][count()-5]+row
		plate(images.courses,Vector2.ZERO,Rect2(0,index*200,320,200))
		for i in count():
			boxes.append(Rect2(SCREEN.position+Vector2(21,59+i*19)*zoom,Vector2(COURSE_WIDTHS[i]+29,19)*zoom))
		return
	plate(images.ratings,Vector2(67,59),Rect2(0,61*preview.badge(),186,61),preview.badge_scale())
	plate(images.Car_sel,Vector2(32,122),Rect2(0,0,255,74))
	draw_texture_rect(preview.get_texture(),Rect2(SCREEN.position+Vector2(0,103)*zoom,Vector2(320,110)*zoom),false)
	if duel:
		plate(images.players,Vector2(0,192),Rect2(0,8*player,320,8))
	for i in 3:
		boxes.append(Rect2(SCREEN.position+Vector2(36+81*i,122)*zoom,Vector2(81,74)*zoom))

func draw_front() -> void:
	draw_rect(Rect2(0,0,1280,720),Color.BLACK)
	if movie:
		draw_texture_rect(movie,SCREEN,false)
	draw_corners()
	var zoom := SCREEN.size.x/320
	if page in [CARS,COURSES]:
		draw_selection()
		return
	if page==RECORDS:
		var view := 4*record_track+2*int(record_lap)+row
		if record_view!=view:
			var image := race.records.page(boards,rules.widths,race.config,record_track,record_lap,row)
			if not record_page:
				record_page = ImageTexture.create_from_image(image)
			else:
				record_page.update(image)
			record_view = view
		draw_texture_rect(record_page,SCREEN,false)
		for i in 2:
			boxes.append(Rect2(SCREEN.position+Vector2(13,29+19*i)*zoom,Vector2(294 if i==0 else 222,19)*zoom))
		return
	if page==QUIT:
		var src := Rect2(0,Race.Records.QUIT_Y+row*100,320,100)
		var dest := Rect2(SCREEN.position+Vector2(0,60)*zoom,src.size*zoom)
		draw_texture_rect_region(images.boards,dest,src)
		for i in 2:
			boxes.append(Rect2(SCREEN.position+Vector2(127,111+19*i)*zoom,Vector2(55+20*i,19)*zoom))
		return
	draw_texture_rect_region(images.front,SCREEN,Rect2(0,(PAGES[page]+row)*200,320,200))
	for i in count():
		var origin := SCREEN.position+Vector2(LEFT[page],68+i*19)*zoom
		boxes.append(Rect2(origin,Vector2(WIDTHS[page][i]+29,19)*zoom))
	var hint := ""
	if page==HOME:
		hint = "F  ·  Freie Fahrt"
	elif page==MULTI:
		hint = "Lokales Duell" if row==0 else "Netzwerkspiel noch nicht verfügbar"
	if hint:
		var box := FREE_BUTTON.grow_individual(100,0,100,0) if page==MULTI else FREE_BUTTON
		draw_rect(box,Color("08080aca"))
		draw_string(ThemeDB.fallback_font,box.position+Vector2(0,32),hint,HORIZONTAL_ALIGNMENT_CENTER,box.size.x,21,GOLD)

func _draw() -> void:
	if not rules:
		return
	boxes.clear()
	if page in FILM_PAGES:
		draw_front()
		return
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(716,0),Vector2(617,720),Vector2(0,720)]),Color("101621ed"))
	draw_line(Vector2(716,0),Vector2(617,720),GOLD,5)
	for i in 28:
		for j in 2:
			draw_rect(Rect2(i*25,j*13,25,13),Color("eae8cf") if (i+j)%2==0 else Color("222226"))
	bar(Rect2(54,48,552,82))
	letters(rules.game_title,Vector2(330,89),4.0,467)
	var subtitle := "OPTIONEN" if page==OPTIONS else "FREIE FAHRT"
	var font := ThemeDB.fallback_font
	draw_string(font,Vector2(47,165),subtitle,HORIZONTAL_ALIGNMENT_CENTER,565,22,GOLD)
	if page==SETUP:
		line(0,"Strecke",rules.track_names[race.track])
		line(1,"Wagen",host.fleet.names[Fleet.ORDER[race.slot]])
		line(2,"Los!")
	elif page==OPTIONS:
		line(0,"Ton",str(volume*10)+" / 100")
		line(1,"Fallen","An" if race.obstacles else "Aus")
		line(2,"Geist","An" if race.show_ghost else "Aus")
		line(3,"Runden",str(race.laps))
		line(4,"Klasse",Race.SKILL[race.skill])
		line(5,"Zurück")
		text_at(Vector2(65,632),"In der Meisterschaft sind Fallen immer aktiv.",19)
	var track := 0 if race.mode==Race.CUP else race.track
	draw_texture_rect_region(images.Trk_spr,Minimap.FRAME,Minimap.region(track))
	draw_texture_rect_region(images.bilar,Rect2(842,513,391,128),Rect2(0,61*Fleet.ORDER[race.slot],186,61))
	draw_rect(Rect2(0,658,1280,62),Color("09131fed"))
	text_at(Vector2(48,696),"↑ ↓    Auswahl       ← →    Ändern       Enter    Bestätigen       Esc    Zurück",20)
	text_at(Vector2(888,696),rules.track_names[track].to_upper(),20,GOLD)
