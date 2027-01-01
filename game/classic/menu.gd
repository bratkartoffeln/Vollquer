extends Control
## Keyboard, gamepad and mouse share the same selection and activation paths.
const MenuArt = preload("menu_art.gd")
const Lettering = preload("lettering.gd")
const Race = preload("../tracks/competition.gd")
const Fleet = preload("../tracks/fleet.gd")
const Showroom = preload("showroom.gd")
const Art = preload("option_art.gd")
var course_labels := []
var course_widths := PackedInt32Array()
var custom_courses := false
var course_view := -1
var course_page: ImageTexture
var course_top := 51
var night_button := Rect2()
var button_captions := {}
var version_stamp: ImageTexture
enum {HOME, OPTIONS, RECORDS, MODES, MULTI, QUIT, CARS, COURSES, NETWORK}
var network := false
var lobby := preload("lan_menu.gd").new()
const Options = preload("options.gd")
const Film = preload("menu_film.gd")
const ORDER := [Race.CUP,Race.SINGLE,Race.TRIAL,Race.PURSUIT]
const SOLO_LABELS := ["MEISTERSCHAFT","EINZELRENNEN","ZEITRENNEN","VERFOLGERMODUS","WORLD ERFURT","FREIE FAHRT"]
var solo_labels := SOLO_LABELS.duplicate()
const WORLD_ROW := 4
const FREE_ROW := WORLD_ROW+1
const SCREEN := Rect2(64,0,1152,720)
const SOLO_PAGE := 11
const PAGES := {HOME:0, MODES:5, MULTI:9}
const WIDTHS := {HOME:[151,133,101,91,90], MODES:[160,149,123,186], MULTI:[146,160]}
const LEFT := {HOME:70, MODES:73, MULTI:71}
const Minimap = preload("../tracks/minimap.gd")
const GOLD := Color("ffce32")
var page := HOME:
	set(value):
		page = value
		update_preview()
		boxes.clear()
		record_view = -1
		queue_redraw()
var row := 0
var host
var race: Race
var rules: Fleet.Rules
var images := {}
var hd := false
var clicks := AudioStreamPlayer.new()
var sfx := {}
var options := Options.new()
var solo_view := -1
var solo_page: ImageTexture
var free_mode := false
var world_mode := false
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

# Windows menu clock (0x402d96, 0x40339d). The CDP sequences occupy
# 866.16 ticks at 36 Hz between the opening and closing transitions.
const INTRO_START := 28.8
const INTRO_END := 894.96
const MENU_FADE := 923.76
const MENU_START := 952.56
var intro: Film
var intro_tick := 0.0
var intro_frame := -1
var intro_image: ImageTexture
var intro_voice: AudioStreamPlayer
var resume_cd := false

func setup(game) -> void:
	host = game
	if preload("../world/map_data.gd").region_available():
		# The original German LFT glyph for Ü is stored under h.
		solo_labels[WORLD_ROW] = "WORLD THhRINGEN"
	race = host.race
	rules = host.fleet.rules
	texture_filter = TEXTURE_FILTER_LINEAR
	# Keep the interiors of the original menu pixels sharp. Only filter
	# the part of an output pixel that straddles a source texel edge.
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = """
shader_type canvas_item;
uniform bool hd = false;
varying vec4 tint;
void vertex() {
	tint = COLOR;
}
void fragment() {
	vec2 texel = UV / TEXTURE_PIXEL_SIZE;
	vec2 footprint = clamp(fwidth(texel), vec2(0.001), vec2(1.0));
	vec2 boundary = floor(texel + 0.5);
	vec2 edge = clamp((texel - boundary) / footprint, vec2(-0.5), vec2(0.5));
	vec2 sample_at = (boundary + edge) * TEXTURE_PIXEL_SIZE;
	if (hd) {
		// Filter the original moving background separately from the lettering.
		vec4 center = texture(TEXTURE,UV);
		if (textureSize(TEXTURE,0)==ivec2(320,200)) {
			vec2 d = TEXTURE_PIXEL_SIZE * 0.85;
			vec4 near = texture(TEXTURE,UV+d.xy)+texture(TEXTURE,UV-d.xy)
				+texture(TEXTURE,UV+vec2(d.x,-d.y))+texture(TEXTURE,UV+vec2(-d.x,d.y));
			center.rgb += 0.24*(center.rgb-0.25*near.rgb);
		}
		COLOR = tint * center;
	} else {
		COLOR = tint * texture(TEXTURE, sample_at);
	}
}
"""
	material = paint
	for title in ["front","Car_sel","players","courses","course_maps","ratings"]:
		images[title] = load("res://assets/menu/"+title+".png")
	images.boards = load("res://assets/menu/boards.png")
	boards = images.boards.get_image()
	for title in ["0_sel","1_flip","2_no"]:
		sfx[title] = load("res://assets/menu/"+title+".wav")
	Options.Preferences.route_sfx(clicks)
	add_child(clicks)
	visibility_changed.connect(update_preview)
	clicks.volume_db = -8
	options.setup(self)
	var version := "V"+String(ProjectSettings.get_setting("application/config/version"))
	if game.hud.panel.instruments:
		version_stamp = game.hud.panel.instruments.version_label(version)
	if not version_stamp:
		# Older local conversions may only include the larger menu bitmap font.
		var art := options.prefs.art
		var pixels := PackedByteArray()
		pixels.resize(320*200)
		art.caption(pixels,0,0,version,art.fonts[1])
		version_stamp = ImageTexture.create_from_image(art.picture(pixels).get_region(Rect2i(0,0,art.width(version),15)))
	setup_courses()
	var output: TextureRect = $"../../Output"
	output.texture = get_viewport().get_texture()
	visibility_changed.connect(func(): output.visible = visible)
	update_resolution()

func separate_buttons() -> bool:
	return host.variants.active=="eigen"

# Compose at the selected resolution while keeping all menu hit boxes
# in the same logical coordinates as the root window.
func update_resolution() -> void:
	var target := options.prefs.pixels()
	var active := preload("../tracks/hd.gd").enabled(host.variants.active,target)
	if hd!=active:
		hd = active
		if hd:
			Lettering.prepare()
		texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if hd else TEXTURE_FILTER_LINEAR
		material.set_shader_parameter("hd",hd)
		options.dirty = true
		record_view = -1
		course_view = -1
		# HD draws the course list, scores and showroom controls from vector
		# art. Keep the original sheets for switching back to low resolution.
		var source := load("res://assets/menu/front.png") as Texture2D
		images.front = preload("../tracks/hd.gd").fetch("menu/front",source) if hd else source
		queue_redraw()
	var canvas := get_viewport() as SubViewport
	if canvas.size!=target:
		canvas.size = target
		options.dirty = true
		queue_redraw()
	if preview:
		var width := maxi(320,roundi(minf(target.x*0.9,target.y*1.6)))
		preview.size = Vector2i(width,roundi(width*110.0/320))
		preview.set_hd(hd)

func update_preview() -> void:
	if preview:
		preview.render_target_update_mode = SubViewport.UPDATE_ALWAYS if page==CARS and is_visible_in_tree() else SubViewport.UPDATE_DISABLED

func start_intro() -> void:
	if intro or not ResourceLoader.exists("res://assets/menu/intro.res"):
		return
	intro = load("res://assets/menu/intro.res")
	if not intro or intro.frames.is_empty():
		intro = null
		return
	boxes.clear()
	intro_tick = 0.0
	intro_frame = -1
	resume_cd = host.music!=null and host.music.playing and not host.music.stream_paused
	if resume_cd:
		host.music.stream_paused = true
	if not intro_voice:
		intro_voice = AudioStreamPlayer.new()
		Options.Preferences.route_sfx(intro_voice)
		intro_voice.stream = load("res://assets/menu/3_intro.wav")
		add_child(intro_voice)
	queue_redraw()

func end_intro() -> void:
	intro_voice.stop()
	intro_image = null
	intro = null
	if resume_cd and host.music:
		host.music.stream_paused = false
	resume_cd = false
	queue_redraw()

func advance_intro(delta: float) -> void:
	var previous := intro_tick
	intro_tick += delta*36
	if intro_tick>=MENU_START:
		end_intro()
		return
	if intro_tick>=INTRO_START and intro_tick<INTRO_END:
		if previous<INTRO_START:
			var offset := (intro_tick-INTRO_START)/36
			if DisplayServer.get_name()!="headless" and offset<intro_voice.stream.get_length():
				intro_voice.play(offset)
		var progress := (intro_tick-INTRO_START)/(INTRO_END-INTRO_START)
		var index := floori(progress*intro.frames.size())
		if index!=intro_frame:
			var image := intro.picture(index)
			if not image:
				end_intro()
				return
			if intro_image:
				intro_image.update(image)
			else:
				intro_image = ImageTexture.create_from_image(image)
			intro_frame = index
	queue_redraw()

func _process(delta: float) -> void:
	if not rules or not is_visible_in_tree():
		return
	if options.prefs.values.resolution==Options.Preferences.MONITOR:
		update_resolution()
	if intro:
		advance_intro(delta)
		if intro and intro_tick<MENU_FADE:
			return
	if page==NETWORK:
		lobby.advance(self)
		if not is_inside_tree():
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
	if page==MODES and not duel:
		return SOLO_LABELS.size()
	if page in WIDTHS:
		return WIDTHS[page].size()
	if page==COURSES:
		return course_widths.size() if free_mode else mini(course_widths.size(),Race.CUP_TRACKS[race.unlock].size())
	return 2

func handle(event: InputEvent) -> void:
	if intro:
		if (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton) and event.pressed:
			end_intro()
		return
	if page==HOME and event is InputEventKey and event.pressed and event.keycode==KEY_I:
		start_intro()
		return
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
		if page==COURSES and host.rear_lights and night_button.has_point(event.position) and code==KEY_NONE:
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				select(1)
				queue_redraw()
			return
		for i in (boxes.size() if code==KEY_NONE else 0):
			if boxes[i].has_point(event.position):
				if page==CARS:
					if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
						code = [KEY_LEFT,KEY_ENTER,KEY_RIGHT][i]
					break
				if page==OPTIONS and options.editing:
					break
				if row!=i:
					if page==NETWORK:
						if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
							lobby.handle(self,KEY_DOWN,event)
						return
					options.dirty = true
					row = i
					queue_redraw()
				if event is InputEventMouseButton and event.pressed:
					if event.button_index!=MOUSE_BUTTON_LEFT:
						return
					if page==RECORDS or (page==OPTIONS and
							(options.section in [Options.GAME,Options.GRAPHICS,Options.SOUND] or
							(options.section==Options.PLAYER and row in [1,2,3]))):
						code = KEY_LEFT if event.position.x<boxes[i].get_center().x else KEY_RIGHT
					else:
						code = KEY_ENTER
				break
	if code == KEY_NONE:
		return
	if page==NETWORK:
		lobby.handle(self,code,event)
		return
	if page==OPTIONS:
		options.handle(code,event)
		return
	if code in [KEY_ESCAPE,KEY_BACKSPACE]:
		sound("2_no")
		back()
	elif code==KEY_F and page==MODES and not duel:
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
		if not host.rear_lights:
			return
		race.config.set_value("night",str(row),not host.night_course(row))
		if race.config.save(race.save_path)!=OK:
			push_warning("Nachtmodus konnte nicht gespeichert werden")
	elif page==RECORDS:
		if row==0:
			record_track = posmod(record_track+delta,course_labels.size())
		else:
			record_lap = not record_lap
	sound("1_flip")

func back() -> void:
	if page==HOME:
		page = QUIT
		row = 1
	elif page==COURSES or (page==CARS and player==1):
		choose_car(1 if page==COURSES and duel else 0)
	elif page==CARS and network:
		page = NETWORK
		row = int(not lobby.hosting)
		network = false
	elif page==CARS:
		page = MODES
		row = FREE_ROW if free_mode else ORDER.find(race.mode)
		if world_mode:
			row = WORLD_ROW
			world_mode = false
		free_mode = false
	elif page==MODES and duel:
		page = MULTI
		row = 0
		duel = false
	else:
		row = {MULTI:1, OPTIONS:2, RECORDS:3, QUIT:4}.get(page,0)
		page = HOME

func open_setup(free: bool, split: bool, world := false) -> void:
	world_mode = world
	free_mode = free or world
	duel = split
	race.mode = ORDER[row] if page==MODES and not free_mode else Race.SINGLE
	choose_car(0)

func choose_car(index: int) -> void:
	if not preview:
		preview = Showroom.new()
		add_child(preview)
		preview.setup(host.fleet if host.variants.active=="eigen" else null)
		update_resolution()
	player = index
	var model: int = Fleet.ORDER[race.slot if player==0 else second]
	set_car(preview.choose(model,race.unlock,race.config.get_value("cup","mirror_complete",false),free_mode))
	page = CARS
	row = 0

func set_car(model: int) -> void:
	if player==0:
		race.slot = Fleet.ORDER.find(model)
	else:
		second = Fleet.ORDER.find(model)

func activate() -> void:
	if page==HOME:
		duel = false
		page = [MODES,MULTI,OPTIONS,RECORDS,QUIT][row]
		row = 1 if page==QUIT else 0
		if page==OPTIONS:
			options.open(Options.LIST)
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
		open_setup(not duel and row==FREE_ROW,duel,not duel and row==WORLD_ROW)
	elif page==MULTI:
		if row==0:
			duel = true
			page = MODES
			row = 0
		else:
			lobby.open(self)
	elif page==CARS:
		if world_mode:
			get_tree().set_meta("world_car",Fleet.ORDER[race.slot])
			get_tree().set_meta("world_eigen",host.variants.active=="eigen")
			get_tree().set_meta("world_hd",hd)
			get_tree().set_meta("world_preferences",host.preferences)
			get_tree().change_scene_to_file("res://world/erfurt.tscn")
		elif network and not lobby.hosting:
			lobby.wait_for_player(self)
		elif duel and player==0:
			choose_car(1)
		elif race.mode==Race.CUP:
			race.track = race.cup_track(0)
			start_race()
		else:
			page = COURSES
			row = race.track if race.track<count() else 0
	elif page==COURSES:
		race.track = row
		start_race()
	else:
		back()

func start_race() -> void:
	if network:
		lobby.wait_for_player(self)
	elif duel:
		get_tree().set_meta("duel",[race.track,race.slot,second,race.laps,race.obstacles,race.skill,race.mode])
		get_tree().change_scene_to_file("res://classic/duel.tscn")
	else:
		host.go(free_mode)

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
	if hd and pic==images.front and src.size==Vector2(320,60):
		var size := Vector2(170,58)*zoom*scale_by
		draw_texture_rect(MenuArt.logo(),Rect2(SCREEN.position+(pos+Vector2(162,31))*zoom-size*0.5,size),false)
		return
	var rect := Rect2(SCREEN.position+pos*zoom,src.size*zoom)
	if scale_by!=1:
		rect = Rect2(rect.get_center()-rect.size*scale_by/2,rect.size*scale_by)
	preload("../tracks/hd.gd").draw(self,pic,rect,src)

func setup_courses() -> void:
	var extended := rules.track_names.size()>Race.Level.GERMANY
	course_top = 31 if extended else 51
	custom_courses = extended or rules.track_names!=PackedStringArray(Fleet.Rules.TRACK_NAMES.slice(0,rules.track_names.size()))
	course_labels.clear()
	course_widths.clear()
	course_view = -1
	course_page = null
	for i in rules.track_names.size():
		var title := Art.name_label(rules.track_names[i])
		if title.is_empty():
			title = Fleet.Rules.TRACK_NAMES[i].to_upper()
		title = options.prefs.art.course_caption(title,i,extended)
		course_labels.append(title)
		course_widths.append(options.prefs.art.course_width(title,i,extended))

func draw_night_button(zoom: float) -> void:
	var enabled: bool = host.night_course(row)
	var left := maxf(207,course_widths[-1]+51)
	var center := SCREEN.position+Vector2((left+301)*0.5,184)*zoom
	var button_size := Vector2(301-left-16,20)*zoom
	night_button = Rect2(SCREEN.position+Vector2(left,174)*zoom,Vector2(301-left,20)*zoom)
	var w := maxf(24,button_size.x/zoom-23)
	Lettering.button(self,(left+301-w)*0.5,174.5,w,"NACHT" if enabled else "TAG",Lettering.WHITE,true)
	for side in [-1,1]:
		var edge := center+Vector2(side*(button_size.x*0.5+2*zoom),0)
		draw_colored_polygon(PackedVector2Array([edge+Vector2(side*6,0)*zoom,
				edge+Vector2(0,-5)*zoom,edge+Vector2(0,5)*zoom]),GOLD)

func selection_skill() -> String:
	# A joining player only receives the host's settings after choosing a car.
	if page!=CARS or free_mode or (network and not lobby.hosting):
		return ""
	return options.skill_label()

func draw_selection() -> void:
	var skill := selection_skill()
	if not skill.is_empty() or (page==COURSES and course_top<51):
		plate(images.front,Vector2(0,-11),Rect2(0,0,320,60),0.60)
	else:
		plate(images.front,Vector2.ZERO,Rect2(0,0,320,60))
	var zoom := SCREEN.size.x/320
	if page==COURSES:
		var map_rect := Rect2(SCREEN.position+Vector2(193,78)*zoom,Minimap.SIZE*zoom)
		if hd or row==Race.Level.GERMANY:
			draw_texture_rect(Minimap.artwork(row) if hd else Minimap.classic_germany_map(images.course_maps),map_rect,false)
		else:
			draw_texture_rect_region(images.course_maps,map_rect,Minimap.region(row))
		if separate_buttons():
			Lettering.column(self,34,course_top,course_labels,row,false,-1,count())
		elif not custom_courses:
			var index: int = [0,5,11][count()-5]+row
			plate(images.courses,Vector2.ZERO,Rect2(0,index*200,320,200))
		else:
			var index := count()*course_labels.size()+row
			if index!=course_view:
				var art := options.prefs.art
				var sheet := art.column(34,course_top,course_labels,row,false,-1,count())
				course_page = ImageTexture.create_from_image(art.picture(sheet))
				course_view = index
			draw_texture_rect(course_page,SCREEN,false)
		if host.rear_lights:
			draw_night_button(zoom)
		for i in count():
			boxes.append(Rect2(SCREEN.position+Vector2(21,course_top+8+i*19)*zoom,Vector2(course_widths[i]+29,19)*zoom))
		return
	if not skill.is_empty():
		var art := options.prefs.art
		var title: String = art.words[Options.GAME][0]
		var line := title+"  "+skill
		var width := art.width(line)
		var start := SCREEN.position+Vector2(160-width*0.5,40)*zoom
		if hd:
			Lettering.text(self,title,Rect2(start,Vector2(art.width(title),15)*zoom),Lettering.WHITE,art)
			start.x += (width-art.width(skill))*zoom
			Lettering.text(self,skill,Rect2(start,Vector2(art.width(skill),15)*zoom),Lettering.GOLD,art)
		else:
			Lettering.bitmap_text_on(get_canvas_item(),line,Rect2(start,Vector2(width,15)*zoom),art)
	if hd:
		MenuArt.showroom(self,zoom)
	else:
		plate(images.ratings,Vector2(67,59),Rect2(0,61*preview.badge(),186,61),preview.badge_scale())
		plate(images.Car_sel,Vector2(32,122),Rect2(0,0,255,74))
	draw_texture_rect(preview.get_texture(),Rect2(SCREEN.position+Vector2(0,103)*zoom,Vector2(320,110)*zoom),false)
	if duel:
		if hd:
			Lettering.text(self,"SPIELER %d, WAGEN WbHLEN" % (player+1),Rect2(SCREEN.position+Vector2(88,190)*zoom,Vector2(144,10)*zoom),Lettering.WHITE,options.prefs.art)
		else:
			plate(images.players,Vector2(0,192),Rect2(0,8*player,320,8))
	for i in 3:
		boxes.append(Rect2(SCREEN.position+Vector2(36+81*i,122)*zoom,Vector2(81,74)*zoom))

func draw_record_buttons() -> void:
	Lettering.column(self,26,21,["STRECKE","ZEIT"],row,false,-1,-1,142,2)
	Lettering.column(self,142,21,[course_labels[record_track],"RUNDE" if record_lap else "GESAMT"],row,true)
	var rows := race.records.table(race.config,record_track,record_lap)
	for i in 5:
		var y := 73+19*i
		Lettering.button(self,52,y,14,str(i+1),Lettering.BLUE,true)
		Lettering.button(self,94,y,44,rows[i][0] if i<rows.size() else "",Lettering.WHITE,true)
		Lettering.button(self,166,y,102,Race.Records.Results.clock(rows[i][1]) if i<rows.size() else "",Lettering.WHITE,true)

func draw_front() -> void:
	draw_rect(Rect2(0,0,1280,720),Color.BLACK)
	if movie:
		draw_texture_rect(movie,SCREEN,false)
	draw_corners()
	var zoom := SCREEN.size.x/320
	if page==NETWORK:
		lobby.draw(self,zoom)
		return
	if page==OPTIONS:
		options.paint(zoom)
		return
	if page in [CARS,COURSES]:
		draw_selection()
		return
	if page==RECORDS:
		var view := 4*record_track+2*int(record_lap)+row
		if separate_buttons():
			draw_record_buttons()
		elif record_view!=view:
			var image := race.records.page(boards,rules.widths,race.config,record_track,record_lap,row,
					options.prefs.art,course_labels[record_track])
			if not record_page:
				record_page = ImageTexture.create_from_image(image)
			else:
				record_page.update(image)
			record_view = view
		if not separate_buttons():
			draw_texture_rect(record_page,SCREEN,false)
		for i in 2:
			boxes.append(Rect2(SCREEN.position+Vector2(13,29+19*i)*zoom,Vector2(294 if i==0 else 222,19)*zoom))
		return
	if page==QUIT:
		var src := Rect2(0,Race.Records.QUIT_Y+row*100,320,100)
		var dest := Rect2(SCREEN.position+Vector2(0,60)*zoom,src.size*zoom)
		if separate_buttons():
			Lettering.column(self,109,58,["BEENDEN?"],-1,true)
			Lettering.column(self,140,103,["JA","NEIN"],row)
		else:
			preload("../tracks/hd.gd").draw(self,images.boards,dest,src)
		for i in 2:
			boxes.append(Rect2(SCREEN.position+Vector2(127,111+19*i)*zoom,Vector2(55+20*i,19)*zoom))
		return
	var solo := page==MODES and not duel
	var first: int = SOLO_PAGE if solo else PAGES[page]
	if separate_buttons() or solo:
		plate(images.front,Vector2.ZERO,Rect2(0,first*200,320,60))
		var labels := ["EINZELSPIELER","MEHRSPIELER","OPTIONEN","REKORDE","BEENDEN"]
		if page==MODES:
			labels = solo_labels if solo else SOLO_LABELS.slice(0,ORDER.size())
		elif page==MULTI:
			labels = ["SPLIT-SCREEN","NETZWERKSPIEL"]
		if separate_buttons():
			Lettering.column(self,LEFT[page]+13,60,labels,row)
		else:
			# Existing Classic imports only contain the five original rows.
			if solo_view!=row:
				var art := options.prefs.art
				var sheet := art.column(LEFT[page]+13,60,labels,row,false)
				solo_page = ImageTexture.create_from_image(art.picture(sheet))
				solo_view = row
			draw_texture_rect(solo_page,SCREEN,false)
	else:
		preload("../tracks/hd.gd").draw(self,images.front,SCREEN,Rect2(0,(first+row)*200,320,200))
	if page==HOME:
		var size := version_stamp.get_size()*24.0/version_stamp.get_height()
		draw_texture_rect(version_stamp,Rect2(SCREEN.end-Vector2(44,18)-size,size),false)
	for i in count():
		var origin := SCREEN.position+Vector2(LEFT[page],68+i*19)*zoom
		var width: int = options.prefs.art.width(solo_labels[i]) if solo else WIDTHS[page][i]
		boxes.append(Rect2(origin,Vector2(width+29,19)*zoom))

func _draw() -> void:
	if not rules:
		return
	boxes.clear()
	if intro and intro_tick<MENU_FADE:
		draw_rect(Rect2(0,0,1280,720),Color.BLACK)
		if intro_image and intro_tick<INTRO_END:
			var fade := clampf(minf(intro_tick-INTRO_START,INTRO_END-intro_tick)/INTRO_START,0,1)
			draw_texture_rect(intro_image,SCREEN,false,Color(1,1,1,fade))
		return
	draw_front()
	if intro:
		boxes.clear()
		draw_rect(Rect2(0,0,1280,720),Color(0,0,0,(MENU_START-intro_tick)/(MENU_START-MENU_FADE)))
