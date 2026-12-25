extends CanvasLayer
## Race presentation and menu input. The director owns all timing.
const Level = preload("../tracks/level.gd")
const Director = preload("director.gd")
const Track = preload("../drive/kranbogen.gd")
const INK := Color("0d1926")
const CARD := Color("182b3c")
const MUTED := Color("a4bfd0")
const GOLD := Color("ffbe37")
const MINT := Color("43e8bb")
const RED := Color("ff6352")
signal start_requested
signal leave_requested
signal menu_requested

var menu := Control.new()
var hud := Control.new()
var result := Control.new()
var values: Array[Button] = []
const ARCADE := 4
var choices := [ARCADE,0,0,2]
var rows := [["Zeitfahrt","Einzelrennen","Club pur","Freies Rennen","Arcade"],["Kiesel 73","Kranich S","Wildling"],["Normalrichtung","Gegenrichtung"],[]]
var selected := 0
var info: Label
var clock: Label
var status: Label
var timing := Control.new()
var podium := Control.new()
var position_text: Label
var lap_text: Label
var timer: Label
var notice: Label
var player_tag: Label
var lights := HBoxContainer.new()
var best: Label
var result_title: Label
var details: Label
var lap_times: Label
var marker: Label
var standings := GridContainer.new()
const NAMES := ["Du","Mira","Cem","Jule","Enno","Bo","Rika","Kai"]
var gate_marks: Array[Label] = []

func _ready() -> void:
	layer = 2
	for node: Control in [menu,hud,result]:
		add_child(node)
		node.hide()
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(1,10):
		rows[3].append("1 Runde" if i == 1 else "%d Runden" % i)
	_build_hud()
	_build_result()

func _rect(parent: Control, x: int, y: int, w: int, h: int, color: Color) -> ColorRect:
	var rect := ColorRect.new()
	rect.position = Vector2(x,y)
	rect.size = Vector2(w,h)
	rect.color = color
	parent.add_child(rect)
	return rect

func _label(parent: Control, x: int, y: int, size: int, text: String, color := Color.WHITE) -> Label:
	var field := Label.new()
	field.position = Vector2(x,y)
	field.text = text
	field.add_theme_font_size_override("font_size",size)
	field.add_theme_color_override("font_color",color)
	parent.add_child(field)
	return field

func _button(parent: Control, x: int, y: int, w: int, title: String, action: Callable) -> Button:
	var button := Button.new()
	button.position = Vector2(x,y)
	button.size = Vector2(w,54)
	button.text = title
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size",19)
	for state: String in ["normal","hover","pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = GOLD if state == "normal" else Color("ffdc83")
		button.add_theme_stylebox_override(state,style)
		button.add_theme_color_override("font_"+("color" if state == "normal" else state+"_color"),INK)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func build_menu(track: Track) -> void:
	if menu.get_child_count() > 0:
		return
	_rect(menu,0,0,1280,720,Color("071220d9"))
	_rect(menu,82,62,1116,596,INK)
	_rect(menu,82,62,8,596,GOLD)
	_label(menu,126,97,19,"VOLLQUER     /     FUNKENAU                                      T01",GOLD)
	_label(menu,124,132,46,"Kranbogen")
	_rect(menu,126,218,554,287,CARD)
	for line: PackedVector3Array in [track.main,track.shortcut]:
		var strip := Line2D.new()
		strip.width = 9
		strip.default_color = MINT if line == track.main else GOLD
		strip.antialiased = true
		for point in line:
			strip.add_point(_map(point))
		menu.add_child(strip)
	for gate in track.gates:
		var at := _map(gate.origin)
		_rect(menu,at.x-6,at.y-6,12,12,Color.WHITE)
		gate_marks.append(_label(menu,at.x-12,at.y+8,15,""))
	marker = _label(menu,418,425,20,"",Color.WHITE)
	_label(menu,126,530,18,"Werkhalle    ·    Asphalt    ·    1.064 m",MINT)
	_label(menu,126,562,18,"Gießhof       ·    Schotter   ·    1.003 m",GOLD)
	if Level.first() >= 0:
		_label(menu,126,604,18,"9    /    Freie Fahrt auf importierten Strecken",GOLD)
	else:
		_label(menu,126,604,15,"Serienwagen     /     30 s Nachlauf im Fahrerfeld",MUTED)
	_label(menu,731,98,19,"RENNEN EINRICHTEN",GOLD)
	for i in 4:
		var y := 149+i*72
		_label(menu,731,y+15,17,["Modus","Wagen","Richtung","Distanz"][i],MUTED)
		var button := _button(menu,856,y,294,"",_change.bind(i,1))
		values.append(button)
	info = _label(menu,731,448,16,"",MINT)
	_button(menu,731,510,419,"ENTER     /     Starten",start_requested.emit)
	_button(menu,731,578,419,"ESC     /     Freie Fahrt",leave_requested.emit)

func _map(p: Vector3) -> Vector2:
	return Vector2(424+p.x*1.12,459+p.z*1.03)

func open_menu(car: int, reverse: bool) -> void:
	choices[1] = car
	choices[2] = int(reverse)
	selected = 0
	result.hide()
	hud.hide()
	menu.show()
	_refresh()

func _change(row: int, delta: int) -> void:
	selected = row
	choices[row] = posmod(choices[row]+delta,rows[row].size())
	_refresh()

func _refresh() -> void:
	for i in values.size():
		var button := values[i]
		button.text = "‹   %s   ›" % rows[i][choices[i]]
		var style := button.get_theme_stylebox("normal") as StyleBoxFlat
		style.bg_color = MINT if selected == i else CARD
		button.add_theme_color_override("font_color",INK if selected == i else Color.WHITE)
	for i in gate_marks.size():
		gate_marks[i].text = "K%d" % (i+1 if choices[2] == 0 else 4-i)
	marker.text = "START   →" if choices[2] == 0 else "←   START"
	info.text = ["Persönlicher Geist   ·   Reset macht Runde ungültig",
		"Solo   ·   Die Uhr läuft beim Reset weiter",
		"7 Gegner   ·   Ohne Extras und Schaden",
		"7 Gegner   ·   Schub, Schaden und Extras",
		"7 Gegner   ·   Grüne Pfeile zum Springen   ·   Turbo"][choices[0]] + "\n↑ ↓   Auswahl      ← →   Ändern"

func handle(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept"):
		start_requested.emit()
	elif event.is_action_pressed("ui_cancel"):
		leave_requested.emit()
	elif result.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_8:
			menu_requested.emit()
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("ui_up"):
		selected = posmod(selected+(1 if event.is_action_pressed("ui_down") else -1),4)
		_refresh()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		_change(selected,1 if event.is_action_pressed("ui_right") else -1)

func _build_hud() -> void:
	hud.add_child(timing)
	hud.add_child(podium)
	podium.hide()
	_rect(podium,24,24,292,96,INK)
	_rect(podium,24,24,6,96,GOLD)
	position_text = _label(podium,44,32,49,"",GOLD)
	lap_text = _label(podium,136,40,17,"",MINT)
	timer = _label(podium,135,68,24,"")
	_rect(timing,24,24,346,146,INK)
	_rect(timing,24,24,6,146,GOLD)
	status = _label(timing,45,36,19,"",GOLD)
	clock = _label(timing,44,60,40,"")
	best = _label(timing,46,124,16,"",MINT)
	notice = _label(hud,0,185,24,"",GOLD)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.size.x = 1280
	notice.add_theme_constant_override("outline_size",7)
	player_tag = _label(hud,0,0,16,"DU  ▼",MINT)
	player_tag.add_theme_constant_override("outline_size",6)
	player_tag.hide()
	lights.position = Vector2(515,80)
	lights.add_theme_constant_override("separation",12)
	hud.add_child(lights)
	for i in 3:
		var lamp := Panel.new()
		lamp.custom_minimum_size = Vector2(76,76)
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(38)
		style.set_border_width_all(7)
		style.border_color = INK
		lamp.add_theme_stylebox_override("panel",style)
		lights.add_child(lamp)

func mark_player(screen: Vector2) -> void:
	player_tag.position = (screen-Vector2(player_tag.size.x/2,69)).round()

func update_race(race: Director, record: float, message: String) -> void:
	var d := race.drivers[0]
	podium.visible = d.systems != null and d.systems.arcade
	timing.visible = not podium.visible
	var gate := "ZIEL" if d.sector == 4 else "K%d" % (d.sector+1)
	status.text = "RUNDE   %d / %d      ›      %s" % [mini(d.laps.size()+1,race.target),race.target,gate]
	if race.drivers.size() > 1:
		var place := 1
		for rival in race.drivers:
			if race.ahead(rival,d):
				place += 1
		if podium.visible:
			position_text.text = "P%d" % place
			lap_text.text = "RUNDE  %d / %d    ·    %s" % [mini(d.laps.size()+1,race.target),race.target,gate]
		status.text = "P%d / 8     ·     RUNDE  %d / %d     ·     %s" % [
			place,mini(d.laps.size()+1,race.target),race.target,gate]
	clock.text = Director.clock(d.finish if is_finite(d.finish) else maxf(race.tick-d.lap_start,0))
	best.text = "Bestzeit    "+Director.clock(record)+"     ·     "+("Zeitfahrt" if race.trial else "Rennen")
	if race.drivers.size() > 1:
		best.text = "Bestzeit    "+Director.clock(record)+"     ·     "+("Freies Rennen" if d.systems else "Club")
	if podium.visible:
		timer.text = clock.text
	lights.visible = race.tick < 90
	if lights.visible:
		for i in 3:
			var style := lights.get_child(i).get_theme_stylebox("panel") as StyleBoxFlat
			style.bg_color = MINT if race.tick >= 0 else (RED if race.tick >= (i-3)*120 else CARD)
	player_tag.visible = race.drivers.size() > 1 and race.tick < 0
	notice.text = message
	if race.tick < 0:
		notice.text = "" if player_tag.visible else "BEREIT"
	elif d.hold_until > race.tick:
		notice.text = "%s   ·   Noch %.1f s" % [d.reason,(d.hold_until-race.tick)/120.0]
	elif d.off > 120:
		notice.text = "Zurück auf die Strecke!"
	elif not d.valid:
		notice.text = "Runde ungültig   ·   Zurückgesetzt"
	elif race.tick < 90:
		notice.text = "LOS!"
	elif race.phase == Director.Phase.AFTER:
		var title := "Im Ziel" if is_finite(d.finish) else "Nachlauf"
		notice.text = "%s    ·    Noch %.1f s" % [title,(race.deadline-race.tick)/Director.HZ]

func _build_result() -> void:
	_rect(result,0,0,1280,720,Color("071220de"))
	_rect(result,248,67,784,586,INK)
	_rect(result,248,67,784,6,GOLD)
	result_title = _label(result,290,105,34,"",GOLD)
	details = _label(result,292,190,20,"")
	lap_times = _label(result,720,190,18,"",MINT)
	_button(result,290,491,700,"ENTER     /     Noch einmal",start_requested.emit)
	_button(result,290,562,340,"8     /     Auswahl",menu_requested.emit)
	_button(result,650,562,340,"ESC     /     Freie Fahrt",leave_requested.emit)

	standings.columns = 5
	standings.position = Vector2(292,166)
	standings.add_theme_constant_override("h_separation",12)
	standings.add_theme_constant_override("v_separation",6)
	result.add_child(standings)

func _table(race: Director) -> void:
	for cell in standings.get_children():
		cell.free()
	var player := race.drivers[0]
	var place := race.results.find(player)+1
	result_title.text = ("FREIES RENNEN    /    " if player.systems else "CLUB    /    ")+("DNF" if player.dnf else "Platz %d von 8" % place)
	if player.systems and player.systems.arcade:
		result_title.text = result_title.text.replace("FREIES RENNEN","ARCADE")
	standings.columns = 7 if player.systems else 5
	if player.systems:
		_row(["PL.","FAHRER","GESAMT","RÜCKST.","BESTE","SCHADEN","RESET"],MUTED)
	else:
		_row(["PL.","FAHRER","GESAMT","BESTE RUNDE","RESETS"],MUTED)
	for i in race.results.size():
		var d := race.results[i]
		var name: String = NAMES[d.slot]
		if d.slot:
			name = "#%d   %s" % [10+d.slot,name]
		var data := [str(i+1),name,"DNF" if d.dnf else Director.clock(d.finish)]
		if player.systems:
			data.append("–" if d.dnf or i == 0 else "+%.3f" % ((d.finish-race.results[0].finish)/Director.HZ))
			data.append(Director.clock(d.best))
			data.append("%.1f" % d.systems.damage.reduce(func(a,b): return a+b))
		else:
			data.append(Director.clock(d.best))
		data.append(str(d.resets))
		_row(data,MINT if d.slot == 0 else Color.WHITE)
	if player.systems:
		details.visible = true
		details.position = Vector2(292,436)
		details.text = "Extras genutzt   %d     ·     Service   %d     ·     %s" % [
			player.systems.used,player.systems.services,player.reason if player.reason else "Keine Rücksetzung"]

func _row(columns: Array, color: Color) -> void:
	for i in columns.size():
		var label := _label(standings,0,0,16 if columns.size() == 7 else 18,columns[i],color)
		label.custom_minimum_size.x = [36,116,96,88,98,90,58][i] if columns.size() == 7 else [46,166,154,166,75][i]

func show_result(race: Director, previous: float, message: String) -> void:
	hud.hide()
	result.show()
	standings.visible = race.drivers.size() > 1
	details.visible = not standings.visible
	lap_times.visible = not standings.visible
	if standings.visible:
		_table(race)
		return
	details.position = Vector2(292,190)
	var d := race.drivers[0]
	result_title.text = "KRANBOGEN    /    "+("ZEITFAHRT" if race.trial else "ZIEL")
	var delta := "Erste Bestzeit" if previous == INF else "%+.3f s zum Geist" % ((d.best-previous)/120.0)
	if d.best == INF:
		delta = "Keine gültige Runde"
	elif not race.trial:
		delta = "Platz 1   ·   Solo"
	details.text = "Gesamtzeit    %s\nBeste Runde    %s\n%s\n\nRücksetzungen    %d\n%s\nSchaden aus\n%s" % [
		Director.clock(d.finish),Director.clock(d.best),delta,d.resets,d.reason,message]
	lap_times.text = "RUNDEN\n"
	for i in d.laps.size():
		lap_times.text += "%02d      %s\n" % [i+1,Director.clock(d.laps[i]) if d.laps[i] >= 0 else "ungültig"]
