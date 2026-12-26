extends Control
## Keyboard, gamepad and mouse share the same selection and activation paths.
const Race = preload("../tracks/competition.gd")
const Fleet = preload("../tracks/fleet.gd")
const Level = preload("../tracks/level.gd")
enum {HOME, SETUP, OPTIONS, RECORDS}
const Minimap = preload("../tracks/minimap.gd")
const HOME_ROWS := ["Einzelspieler","Duell","Freie Fahrt","Optionen","Rekorde","Beenden"]
const GOLD := Color("ffce32")
var page := HOME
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
var second := 1
var boxes: Array[Rect2] = []
var quit_armed := false

func setup(game) -> void:
	host = game
	race = host.race
	rules = host.fleet.rules
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for title in ["red_lite","bluelite","Conspr","bilar","Trk_spr"]:
		images[title] = load("res://assets/menu/"+title+".png")
	for title in ["0_sel","1_flip","2_no"]:
		sfx[title] = load("res://assets/menu/"+title+".wav")
	add_child(clicks)
	clicks.volume_db = -8
	volume = clampi(int(race.config.get_value("options","volume",8)),0,10)
	race.obstacles = race.config.get_value("options","hazards",true)
	race.show_ghost = race.config.get_value("options","ghost",true)
	AudioServer.set_bus_volume_linear(0,volume/10.0)

func sound(key: String) -> void:
	clicks.stream = sfx[key]
	clicks.play()

func count() -> int:
	return [6,3 if free_mode else (5 if duel else 6),4,7][page]

func options() -> void:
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
		code = {JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_DPAD_UP:KEY_UP,
			JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT}.get(event.button_index,KEY_NONE)
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		for i in boxes.size():
			if boxes[i].has_point(event.position):
				if row!=i:
					row = i
					quit_armed = false
					queue_redraw()
				if event is InputEventMouseButton and event.pressed:
					if event.button_index==MOUSE_BUTTON_RIGHT:
						code = KEY_ESCAPE
					elif (page==SETUP or page==OPTIONS) and row<count()-1:
						code = KEY_LEFT if event.position.x<boxes[i].get_center().x else KEY_RIGHT
					else:
						code = KEY_ENTER
				break
	if code == KEY_NONE:
		return
	if code in [KEY_ESCAPE,KEY_BACKSPACE]:
		sound("2_no")
		if page == HOME:
			row = 5
			quit_armed = not quit_armed
		else:
			page = HOME
			row = 0
			quit_armed = false
	elif code in [KEY_UP,KEY_DOWN]:
		row = posmod(row+(1 if code==KEY_DOWN else -1),count())
		sound("1_flip")
		quit_armed = false
	elif code in [KEY_LEFT,KEY_RIGHT]:
		select(1 if code==KEY_RIGHT else -1)
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		sound("0_sel")
		activate()
	queue_redraw()

func select(delta: int) -> void:
	if page==SETUP and row<count()-1:
		if duel and row==2:
			second = posmod(second+delta,Fleet.ORDER.size())
			sound("1_flip")
			return
		race.cursor = [1,2,2,3][row] if duel else (row+1 if free_mode else row)
		race.select(delta)
		if race.cursor<=2:
			host.preview()
	elif page==OPTIONS:
		match row:
			0: volume = clampi(volume+delta,0,10)
			1: race.obstacles = not race.obstacles
			2: race.show_ghost = not race.show_ghost
		options()
	sound("1_flip")

func activate() -> void:
	if page==HOME:
		match row:
			0,1,2:
				free_mode = row==2
				duel = row==1
				if free_mode or duel:
					race.mode = Race.SINGLE
				page = SETUP
				host.preview()
			3: page = OPTIONS
			4: page = RECORDS
			5:
				if quit_armed:
					get_tree().quit()
				quit_armed = true
				return
		row = 0
	elif page==SETUP:
		if duel:
			get_tree().set_meta("duel",[race.track,race.slot,second,race.laps,race.obstacles])
			get_tree().change_scene_to_file("res://classic/duel.tscn")
		else:
			host.go(free_mode)
	elif page==OPTIONS and row<3:
		select(1)
	else:
		page = HOME
		row = 0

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
	var y := (197 if count()==6 else 210)+i*66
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

func _draw() -> void:
	if not rules:
		return
	boxes.clear()
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO,Vector2(716,0),Vector2(617,720),Vector2(0,720)]),Color("101621ed"))
	draw_line(Vector2(716,0),Vector2(617,720),GOLD,5)
	for i in 28:
		for j in 2:
			draw_rect(Rect2(i*25,j*13,25,13),Color("eae8cf") if (i+j)%2==0 else Color("222226"))
	bar(Rect2(54,48,552,82))
	letters(rules.game_title,Vector2(330,89),4.0,467)
	var subtitle: String = ["KLASSIK","DUELL" if duel else ("FREIE FAHRT" if free_mode else "EINZELSPIELER"),"OPTIONEN","REKORDE"][page]
	var font := ThemeDB.fallback_font
	draw_string(font,Vector2(47,165),subtitle,HORIZONTAL_ALIGNMENT_CENTER,565,22,GOLD)
	if page==HOME:
		for i in 6:
			line(i,"Wirklich beenden?" if i==5 and quit_armed else HOME_ROWS[i])
	elif page==SETUP:
		if duel:
			line(0,"Strecke",rules.track_names[race.track])
			line(1,"Wagen 1",host.fleet.names[Fleet.ORDER[race.slot]])
			line(2,"Wagen 2",host.fleet.names[Fleet.ORDER[second]])
			line(3,"Runden",str(race.laps))
			line(4,"Start!")
			text_at(Vector2(62,576),"1    WASD  ·  E Turbo  ·  Leertaste Drift  ·  R Reset",18)
			text_at(Vector2(62,610),"2    Pfeile  ·  Shift Turbo  ·  Punkt Drift  ·  K Reset",18)
		elif free_mode:
			line(0,"Strecke",rules.track_names[race.track])
			line(1,"Wagen",host.fleet.names[Fleet.ORDER[race.slot]])
			line(2,"Los!")
		else:
			line(0,"Modus",Race.MODES[race.mode])
			line(1,"Strecke","%d Strecken" % race.cup_length() if race.mode==Race.CUP else rules.track_names[race.track])
			line(2,"Wagen",host.fleet.names[Fleet.ORDER[race.slot]])
			line(3,"Runden","Letzter raus" if race.mode==Race.PURSUIT else str(race.laps))
			line(4,"Klasse",Race.SKILL[race.skill])
			line(5,"Start!")
			if row==4 and race.unlock==0:
				text_at(Vector2(64,626),"Meisterschaft gewinnen und Amateur freischalten",18,GOLD)
	elif page==OPTIONS:
		line(0,"Ton",str(volume*10)+" / 100")
		line(1,"Fallen","An" if race.obstacles else "Aus")
		line(2,"Geist","An" if race.show_ghost else "Aus")
		line(3,"Zurück")
		text_at(Vector2(65,527),"In der Meisterschaft sind Fallen immer aktiv.",19)
	else:
		for i in 7:
			var key := "%d-%d-%d" % [i,int(race.skill==3),int(race.obstacles)]
			var best := float(race.config.get_value(key,"best",INF))
			var rect := Rect2(58,192+i*56,539,50)
			boxes.append(rect)
			if i==row:
				draw_rect(rect,Color("3a4958"))
			text_at(rect.position+Vector2(10,34),rules.track_names[i],23)
			text_at(rect.position+Vector2(357,34),"%.2f s" % best if best<INF else "–",23,GOLD)
	var track := 0 if race.mode==Race.CUP else race.track
	if page==RECORDS:
		track = row
	draw_texture_rect_region(images.Trk_spr,Minimap.FRAME,Minimap.region(track))
	draw_texture_rect_region(images.bilar,Rect2(842,513,391,128),Rect2(0,61*Fleet.ORDER[second if duel and page==SETUP and row==2 else race.slot],186,61))
	draw_rect(Rect2(0,658,1280,62),Color("09131fed"))
	text_at(Vector2(48,696),"↑ ↓    Auswahl       ← →    Ändern       Enter    Bestätigen       Esc    Zurück",20)
	text_at(Vector2(888,696),rules.track_names[track].to_upper(),20,GOLD)
