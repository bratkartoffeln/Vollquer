extends RefCounted
## Each column is rebuilt only on input. The movie continues independently.
const Preferences = preload("preferences.gd")
const Variants = preload("variants.gd")
enum {LIST, GAME, GRAPHICS, SOUND, PLAYER, KEYS, CONFIRM, CALIBRATE}
const COUNTS := [7,6,6,4,7,9,2,1]
const LEFT := [37,24,21,16,33,22,140]
const RIGHT := [0,180,196,201,180,188,0]
const TOP := [52,48,60,60,52,5,103]
var menu
var prefs: Preferences
var variants: Variants
var race
var section := LIST
var owner := 0
var selection := 0
var editing := false
var conflict := false
var draft := ""
var texture: ImageTexture
var dirty := true
var hardware := -1

func setup(front) -> void:
	menu = front
	prefs = front.host.preferences
	variants = front.host.variants
	race = front.race

func row_count() -> int:
	return COUNTS[section]+int(section==GAME and OS.is_debug_build())

func open(target: int, index := -1) -> void:
	section = target
	var key := cursor_key()
	var initial: int = prefs.art.settings.get(key,1 if target==SOUND else 0)
	menu.row = clampi(int(race.config.get_value("options",key,initial)) if index<0 else index,0,row_count()-1)
	menu.boxes.clear()
	editing = false
	conflict = false
	dirty = true

func cursor_key() -> String:
	return "row"+str(section)+("_"+str(owner) if section in [PLAYER,KEYS] else "")

func remember() -> void:
	if section<CONFIRM:
		race.config.set_value("options",cursor_key(),menu.row)

func back() -> void:
	remember()
	if section==LIST:
		prefs.save(race)
		menu.back()
		if variants.selected!=variants.active:
			menu.get_tree().call_deferred("reload_current_scene")
	elif section in [KEYS,CALIBRATE]:
		open(PLAYER,4 if section==KEYS else 5+hardware)
	else:
		open(LIST,selection)

func key_name(key: int) -> String:
	if key==KEY_SHIFT:
		return "R SHIFT" if owner==0 else "L SHIFT"
	if key==KEY_CTRL:
		return "L CTRL"
	if key>=33 and key<127:
		return String.chr(key)
	return OS.get_keycode_string(key as Key).to_upper().left(8)

func titles() -> Array:
	var names: Array = prefs.art.words[section]
	if section==GRAPHICS and prefs.values.resolution==Preferences.MONITOR:
		# Distinguish the dynamic choice even on a 1920x1080 monitor.
		return ["MONITOR"]+names.slice(1)
	if section==GAME:
		return names+["RUNDEN","INTRO","VARIANTE"]+(["DEBUG"] if OS.is_debug_build() else [])
	if section==SOUND:
		return names+["MUSIK-LAUTST."]
	if section==KEYS:
		return names+["FPS DUELL" if owner else "FPS-ANZEIGE"]
	return names

func skill_label() -> String:
	return prefs.art.words[8][race.skill]

func labels() -> Array:
	var words := prefs.art.words
	var v := prefs.values
	var on: Array = words[9]
	match section:
		GAME:
			var rows := [skill_label(),on[int(race.show_ghost)],on[int(race.obstacles)],str(race.laps),
					on[int(variants.intro)],variants.selected.to_upper()]
			if OS.is_debug_build():
				rows.append(on[v.debug_rails])
			return rows
		GRAPHICS: return [prefs.resolution_label(),words[11][v.size],on[v.mipmap],on[v.perspective],on[v.marks],on[v.smoke]]
		SOUND: return [on[v.cd],str(v.volume),str(v.track) if v.track>0 else words[12][-v.track],str(v.music_volume)]
		PLAYER:
			var id := str(owner)
			return [draft if editing else prefs.names[owner],words[13][v["auto"+id]],
				words[14][v["device"+id]],on[v["gas"+id]]]
		KEYS:
			var result := []
			for i in 8:
				result.append(key_name(prefs.keys[8*owner+i]))
			result.append(key_name(prefs.fps_keys[owner]))
			return result
	return []

func _column(vector: bool, x: int, y: int, rows: Array, selected: int, blue: bool, blank := -1) -> PackedByteArray:
	if vector:
		var paired := not blue and not conflict and section in [GAME,GRAPHICS,SOUND,PLAYER,KEYS]
		preload("lettering.gd").column(menu,x,y,rows,selected,blue,blank,-1,
				RIGHT[section] if paired else 0,labels().size() if paired else 0)
		return PackedByteArray()
	return prefs.art.column(x,y,rows,selected,blue,blank)

func layer(vector := false) -> PackedByteArray:
	var art := prefs.art
	if section==CALIBRATE:
		return _column(vector,0,58,art.words[15+hardware],-1,true)
	if conflict:
		return _column(vector,83,78,[art.words[7][2]],0,false)
	var left := _column(vector,LEFT[section],TOP[section],titles(),menu.row,false)
	var right := PackedByteArray()
	if section==CONFIRM:
		var question: String = art.words[7][selection-5]
		right = _column(vector,160-art.width(question)/2,58,[question],0,true)
	elif section!=LIST:
		var values := labels()
		var blank := -1
		if section==KEYS and editing:
			blank = menu.row
		if section==PLAYER and editing and not draft:
			values[0] = prefs.names[owner]
			blank = 0
		right = _column(vector,RIGHT[section],TOP[section],values,menu.row,true,blank)
	if vector:
		return left
	# At the first full-width player row the red frame covers the
	# shadow below the shorter column on the right.
	var seam := (TOP[PLAYER]+8+4*19)*320
	for i in right.size():
		if right[i] and (section!=PLAYER or i<seam or left[i]<=5):
			left[i] = right[i]
	if section==PLAYER:
		# The keyboard row spans both columns. The corners above it
		# connect to its red frame before the captions are printed.
		var top := TOP[PLAYER]+4*19
		var text: String = labels()[3]
		art.corner(left,art.frames[1],RIGHT[PLAYER]-13,top,0x90e0,16,art.frames[0])
		art.corner(left,art.frames[1],RIGHT[PLAYER]+art.width(text),top,0x9210,16,art.frames[0])
		art.caption(left,RIGHT[PLAYER],top-7,text,art.fonts[2+int(menu.row==3)])
		art.caption(left,LEFT[PLAYER],top+12,art.words[PLAYER][4],art.fonts[int(menu.row==4)])
	return left

func paint(zoom: float) -> void:
	if dirty and not menu.separate_buttons():
		var image := prefs.art.picture(layer())
		if texture:
			texture.update(image)
		else:
			texture = ImageTexture.create_from_image(image)
		dirty = false
	if section!=KEYS:
		var compact: bool = section==GAME and menu.separate_buttons()
		menu.plate(menu.images.front,Vector2.ZERO,Rect2(0,0,320,60),0.84 if compact else 1.0)
	if menu.separate_buttons():
		layer(true)
	else:
		menu.draw_texture_rect(texture,menu.SCREEN,false)
	if section==GAME and menu.row in [4,5]:
		var note := "Intro beim Spielstart · Im Hauptmenü mit I abspielen"
		if menu.row==5:
			note = "Eigener Spielstand je Variante · Wechsel beim Verlassen der Optionen"
		menu.draw_rect(Rect2(264,690,752,30),Color("08080aca"))
		if menu.hd:
			preload("lettering.gd").hint(menu,Vector2(264,712),note,19,menu.GOLD,HORIZONTAL_ALIGNMENT_CENTER,752)
		else:
			menu.draw_string(ThemeDB.fallback_font,Vector2(264,712),note,HORIZONTAL_ALIGNMENT_CENTER,752,19,menu.GOLD)
	if section==CALIBRATE or section==SOUND:
		var hint := "Keine lokalen MP3-Titel gefunden"
		var music = menu.host.music
		if music and not music.files.is_empty():
			hint = "CD-Musik aus" if not prefs.values.cd else "CD-Titel %02d" % music.current
		if section==CALIBRATE:
			hint = "Gerät zentrieren und Enter drücken" if Input.get_connected_joypads().size()>owner else "Kein Gerät erkannt · Esc zurück"
		var area := Rect2(305,605,670,52)
		menu.draw_rect(area,Color("08080aca"))
		if menu.hd:
			preload("lettering.gd").hint(menu,area.position+Vector2(0,34),hint,21,menu.GOLD,HORIZONTAL_ALIGNMENT_CENTER,area.size.x)
		else:
			menu.draw_string(ThemeDB.fallback_font,area.position+Vector2(0,34),hint,HORIZONTAL_ALIGNMENT_CENTER,area.size.x,21,menu.GOLD)
	if section==CALIBRATE or editing:
		return
	var values := labels()
	var names := titles()
	for i in row_count():
		var x: int = LEFT[section]
		var w := prefs.art.width(names[i])
		if i<values.size():
			w = RIGHT[section]-x+mini(304-RIGHT[section],prefs.art.width(values[i]))
		menu.boxes.append(Rect2(menu.SCREEN.position+Vector2(x-13,TOP[section]+8+19*i)*zoom,Vector2(w+29,19)*zoom))

func adjust(step: int) -> void:
	var v := prefs.values
	var row: int = menu.row
	match section:
		GAME:
			match row:
				0: race.skill = posmod(race.skill+step,race.unlock+1)
				1: v.ghost = 1-v.ghost
				2: v.hazards = 1-v.hazards
				3: race.laps = 1+posmod(race.laps-1+step,9)
				4:
					variants.intro = not variants.intro
					if not variants.save():
						variants.intro = not variants.intro
				5:
					var previous := variants.selected
					var choices := variants.choices
					variants.selected = choices[posmod(choices.find(previous)+step,choices.size())]
					if not variants.save():
						variants.selected = previous
				6:
					if OS.is_debug_build():
						v.debug_rails = 1-v.debug_rails
		GRAPHICS:
			var key: String = ["resolution","size","mipmap","perspective","marks","smoke"][row]
			v[key] = posmod(v[key]+step,[Preferences.resolution_count(),4,2,2,2,2][row])
			if row==0:
				menu.update_resolution()
		SOUND:
			match row:
				0: v.cd = 1-v.cd
				1: v.volume = posmod(v.volume+step,11)
				2:
					var tracks := [-1,0,2,3,4,5,6,7]
					if menu.host.music and not menu.host.music.files.is_empty():
						tracks = [-1,0]+menu.host.music.files.keys()
					v.track = tracks[posmod(tracks.find(v.track)+step,tracks.size())]
				3: v.music_volume = posmod(v.music_volume+step,11)
		PLAYER:
			if row<1 or row>3:
				return
			var key: String = ["","auto","device","gas"][row]+str(owner)
			v[key] = posmod(v[key]+step,3 if row==2 else 2)
		_: return
	remember()
	prefs.save(race)

func activate() -> void:
	var row: int = menu.row
	remember()
	match section:
		LIST:
			prefs.save(race)
			selection = row
			if row<3:
				open(row+1)
			elif row<=4:
				owner = row-3
				open(PLAYER)
			else:
				open(CONFIRM,1)
		PLAYER:
			if row==0:
				draft = prefs.names[owner]
				editing = true
			elif row==4:
				open(KEYS)
			elif row>=5:
				hardware = row-5
				open(CALIBRATE,0)
			else:
				adjust(1)
		KEYS: editing = true
		CONFIRM:
			if row==0:
				if selection==5:
					prefs.reset(race)
					variants.intro = true
					variants.save()
					menu.update_resolution()
				else:
					prefs.clear_ghosts(race)
			back()
		CALIBRATE:
			var devices := Input.get_connected_joypads()
			if devices.size()>owner:
				var pad := devices[owner]
				prefs.neutral[owner] = Vector2(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT))
				prefs.save(race)
			back()
		_: adjust(1)

func edit(code: Key, event: InputEvent) -> void:
	conflict = false
	if code==KEY_ESCAPE:
		editing = false
	elif section==PLAYER:
		if code in [KEY_ENTER,KEY_KP_ENTER]:
			if draft:
				prefs.names[owner] = draft
				prefs.save(race)
			editing = false
		elif code==KEY_BACKSPACE:
			draft = draft.left(-1)
		elif (code>=KEY_A and code<=KEY_Z) or (code>=KEY_0 and code<=KEY_9):
			draft = draft.left(2)+String.chr(code)
	elif event is InputEventKey:
		var candidate: int = event.physical_keycode if event.physical_keycode else code
		if menu.row==8:
			if not prefs.fps_available(candidate,owner==1):
				conflict = true
				menu.sound("2_no")
				return
			prefs.fps_keys[owner] = candidate
			prefs.save(race)
			editing = false
			return
		var idx: int = 8*owner+menu.row
		var other := prefs.keys.find(candidate,8*owner if candidate==KEY_SHIFT else 0)
		if candidate==KEY_SHIFT and other>8*owner+7:
			other = -1
		var fps_conflict := candidate==prefs.fps_keys[1] or (owner==0 and candidate==prefs.fps_keys[0])
		if fps_conflict or candidate in [KEY_P,KEY_R,KEY_K,KEY_8,KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_BACKSPACE] or (other>=0 and other!=idx):
			conflict = true
			menu.sound("2_no")
			return
		prefs.keys[idx] = candidate
		prefs.save(race)
		editing = false

func handle(code: Key, event: InputEvent) -> void:
	dirty = true
	if editing:
		edit(code,event)
	elif code in [KEY_ESCAPE,KEY_BACKSPACE]:
		menu.sound("2_no")
		back()
	elif code in [KEY_UP,KEY_DOWN]:
		menu.row = posmod(menu.row+(1 if code==KEY_DOWN else -1),row_count())
		menu.sound("1_flip")
	elif code in [KEY_LEFT,KEY_RIGHT]:
		adjust(1 if code==KEY_RIGHT else -1)
		menu.sound("1_flip")
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		menu.sound("0_sel")
		activate()
	menu.queue_redraw()
