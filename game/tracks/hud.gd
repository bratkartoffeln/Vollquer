extends Control
const Level = preload("level.gd")
const INK := Color("0d1926ed")
const GOLD := Color("ffbe37")
const MINT := Color("43e8bb")
var panel := preload("panel.gd").new()
var fps := preload("fps_display.gd").new()
var fps_key := KEY_F
var racing := false
var has_races := false
var expanded := false
var inspect_car := false
var fleet := false
var ratings := Vector4.ZERO
var title := ""
var titles := PackedStringArray(Level.TITLES.slice(0,Level.course_count()))
var info := ""
var hazard := ""
var speed := 0
var charge := 0
var map := Node2D.new()
var minimap := preload("minimap.gd").new()
var roads := PackedVector2Array()
var center := Vector2.ZERO
var zoom := 1.0
var rivals := PackedVector2Array()
var last_rival := -1
var player_out := false
var focused := -1
var marker := Vector2.ZERO
var yaw := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	fps.instruments = panel.instruments
	fps.position = Vector2(1252,6)
	add_child(fps)
	add_child(map)
	map.show_behind_parent = true
	map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	map.draw.connect(_route)

func project(point: Vector3) -> Vector2:
	if minimap.track>=0:
		return minimap.project(point)
	return (Vector2(point.x,point.z)-center)*zoom+Vector2(1164,116)

func setup(level: Level, index: int, vehicle: String) -> void:
	title = "%02d   /   %s     ·     %s" % [index+1,titles[index].to_upper(),vehicle]
	minimap.setup(level,index)
	roads.clear()
	if minimap.track<0:
		var bounds := Rect2(Vector2(level.points[0].x,level.points[0].z),Vector2.ZERO)
		for v in level.road:
			bounds = bounds.expand(Vector2(v.x,v.z))
		center = bounds.get_center()
		zoom = 158/maxf(1,maxf(bounds.size.x,bounds.size.y))
		for v in level.road:
			roads.append(project(v))
	map.queue_redraw()

func _route() -> void:
	if minimap.track>=0:
		minimap.draw(map)
		return
	map.draw_rect(Rect2(1068,20,192,192),INK)
	for i in range(0,roads.size(),3):
		var a := roads[i]
		var b := roads[i+1]
		var c := roads[i+2]
		if absf((b-a).cross(c-a)) > 0.001:
			map.draw_primitive(PackedVector2Array([a,b,c]),PackedColorArray([Color("b1d3d9")]),PackedVector2Array())

func _text(at: Vector2, value: String, size: int, color := Color.WHITE) -> void:
	if panel.hd:
		preload("../classic/lettering.gd").hint(self,at,value,size,color)
		return
	draw_string(ThemeDB.fallback_font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _controls_hint() -> String:
	var cars := "C/V  Importwagen    F1–F3  Vollquer" if fleet else "F1–F3  Wagen"
	var view := "G  Fahren" if inspect_car else "G  Ansicht"
	return "1–%d  Strecke    "%titles.size()+cars+"    "+view+"    R  Reset    Shift  Turbo    M  Karte    Esc  Menü"

func _draw() -> void:
	panel.visible = not expanded and not inspect_car
	if not panel.sheet or not panel.visible:
		draw_rect(Rect2(20,20,420,82),INK)
		_text(Vector2(38,49),title,19,MINT)
		_text(Vector2(38,85),"%03d km/h" % speed,24)
		_text(Vector2(200,82),"TURBO",15,GOLD)
		draw_rect(Rect2(268,68,150,13),Color("354753"))
		draw_rect(Rect2(268,68,1.5*charge,13),GOLD)
	for i in rivals.size():
		if i==focused:
			draw_circle(rivals[i],7.5,GOLD)
		draw_circle(rivals[i],5.5,INK)
		draw_circle(rivals[i],4,Color("ff5137") if last_rival==i else MINT)
	if not player_out:
		var heading := Vector2.UP.rotated(-yaw)
		var side := heading.orthogonal()
		for size: float in [1.0,0.68]:
			var tip := marker+heading*13*size
			var base := marker-heading*7*size
			draw_colored_polygon(PackedVector2Array([tip,base+side*8*size,marker-heading*4*size,
				base-side*8*size]),Color.BLACK if size==1.0 else Color.WHITE)
		draw_circle(marker,2.5,GOLD)
	if not racing and panel.sheet and panel.visible:
		draw_rect(Rect2(20,656,362,44),INK)
		_text(Vector2(38,684),"M   Karte und Tasten       Esc   Menü",17)
		draw_rect(Rect2(1060,656,200,44),INK)
		_text(Vector2(1078,684),"ENTER   Rennen" if has_races else "FREIE FAHRT",17,MINT)
	elif not racing:
		draw_rect(Rect2(20,656,1240,44),INK)
		_text(Vector2(38,684),_controls_hint(),17)
		_text(Vector2(1068,684),"ENTER   Rennen" if has_races else "FREIE FAHRT",17,MINT)
	if expanded:
		draw_rect(Rect2(20,124,206,278),INK)
		_text(Vector2(38,157),"STRECKEN",17,MINT)
		for i in titles.size():
			var spacing := 28 if titles.size()>7 else 31
			_text(Vector2(38,192+spacing*i),"%d    %s" % [i+1,titles[i]],18)
		draw_rect(Rect2(20,562,269,44),INK)
		_text(Vector2(38,590),OS.get_keycode_string(fps_key)+"   FPS ein/aus",17,MINT)
	if ratings != Vector4.ZERO and (expanded or inspect_car or (speed < 4 and not panel.sheet)):
		var top := 416 if expanded else 114
		draw_rect(Rect2(20,top,269,132),INK)
		for i in 4:
			var y := top+14+i*29
			_text(Vector2(34,y+15),["Anzug","Turbo","Tempo","Grip"][i],15)
			draw_rect(Rect2(114,y+4,156,10),Color("354753"))
			draw_rect(Rect2(114,y+4,clampf(ratings[i],0,12)*13,10),MINT)
	if info or hazard:
		draw_rect(Rect2(440,118,400,44),INK)
		if panel.hd:
			preload("../classic/lettering.gd").hint(self,Vector2(440,148),info if info else hazard,21,GOLD,HORIZONTAL_ALIGNMENT_CENTER,400)
		else:
			draw_string(ThemeDB.fallback_font,Vector2(440,148),info if info else hazard,HORIZONTAL_ALIGNMENT_CENTER,400,21,GOLD)
