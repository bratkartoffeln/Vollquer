extends Control
## Free-race instrumentation and local view of the shared pickup rows.
const Kit = preload("equipment.gd")
const Track = preload("../drive/kranbogen.gd")
const Art = preload("../drive/visuals.gd")
const Systems = preload("systems.gd")
const INK := Color("0d1926f5")
const CARD := Color("23394a")
const GOLD := Color("ffbe37")
const MINT := Color("43e8bb")
const RED := Color("ff6352")
const MUTED := Color("b9ced9")
const BLUE := Color("69cfff")
const COLORS := [MUTED,GOLD,MINT,BLUE,RED,RED,RED,MINT,BLUE]
const TITLES := ["","SCHUB","+ FIX","SCHILD","PAD","STOSS","FUNK","GRIP","WIND"]
const ArcadeFX = preload("arcade_fx.gd")
const Works = preload("works.gd")
var works: Works
var feedback: ArcadeFX
var driving_sound := true
var kit: Kit
var track: Track
var scenery := Node3D.new()
var tokens: Array[Node3D] = []
var traps: Dictionary = {}
var road := PackedVector2Array()
var yard := PackedVector2Array()
var lap := -1
var s: Systems
const Line = preload("line.gd")
var lines: Array[Line]
var turn := ""
var preview := Vector3.ZERO
var next_turn := 0
var bindings: Dictionary
var sound := AudioStreamPlayer.new()
var last_message := 0
var warning := false
var show_map := true
var visual: Array[Node3D] = []

func setup(equipment: Kit, course: Track, routes: Array[Line], keys: Dictionary) -> void:
	kit = equipment
	track = course
	s = kit.race.drivers[0].systems
	lines = routes
	bindings = keys
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for p in track.main:
		road.append(_map(p))
	for p in track.shortcut:
		yard.append(_map(p))
	if s.arcade:
		works = Works.new()
		scenery.add_child(works)
		works.setup(kit,lines[0])
		feedback = ArcadeFX.new()
		scenery.add_child(feedback)
		_bend_signs()
	add_child(sound)
	sound.volume_db = -14
	var art := Art.new()
	for car in kit.cars:
		var fx := Node3D.new()
		car.add_child(fx)
		visual.append(fx)
		art.box(fx,Vector3(1.0,0.12,0.25),Vector3(0,0.47,-1.25),Color("3b3336"))
		art.box(fx,Vector3(0.23,0.25,1.3),Vector3(-0.74,0,2.4),GOLD)
		art.box(fx,Vector3(0.15,0.16,1.6),Vector3(0.45,0,2.6),MINT)
		art.box(fx,Vector3(0.15,0.16,1.6),Vector3(-0.45,0,2.6),MINT)
		art.box(fx,Vector3(2.1,0.13,0.14),Vector3(0,0.42,-1.92),BLUE)
		fx.hide()

func _bend_signs() -> void:
	var art := Art.new()
	for route in lines:
		for i in range(0,route.size,4):
			if route.shortcut and (i < route.entry or i > route.exit_index):
				continue
			var turn_angle := route.right[i-4].signed_angle_to(route.right[(i+4)%route.size],Vector3.UP)
			if absf(turn_angle) < 0.26 or route.junction(i) > 0.3:
				continue
			if Array(route.anchors).any(func(gate: int) -> bool: return absi(gate-i) < 3):
				continue
			var outside := signf(turn_angle)
			var signpost := Node3D.new()
			scenery.add_child(signpost)
			signpost.position = route.points[i]+route.right[i]*outside*(route.widths[i]+1.65)+Vector3.UP*1.65
			signpost.basis = Basis.looking_at(Vector3.UP.cross(route.right[i]))
			art.box(signpost,Vector3(2.5,0.28,4.6),Vector3.ZERO,Color("102032"))
			for z: int in [-1,1]:
				for half: int in [-1,1]:
					var stripe := art.box(signpost,Vector3(1.38,0.12,0.45),Vector3(0,0.19,z+half*0.39),GOLD)
					stripe.rotation.y = -half*outside*0.72

func _exit_tree() -> void:
	if is_instance_valid(scenery):
		scenery.free()
	for fx in visual:
		if is_instance_valid(fx):
			fx.free()

func _row_markers() -> void:
	for token in tokens:
		token.free()
	tokens.clear()
	var art := Art.new()
	for row in 2:
		for lane in 3:
			var id: int = kit.rows[lap][row][lane]
			var token := Node3D.new()
			scenery.add_child(token)
			tokens.append(token)
			token.transform = kit.gates[row].translated_local(Vector3((lane-1)*Kit.SPACING,0.32,0))
			var color: Color = COLORS[id]
			art.box(token,Vector3(3.12,0.12,2.12),Vector3.ZERO,color)
			art.box(token,Vector3(2.83,0.12,1.83),Vector3.UP*0.04,INK)
			var label := Label3D.new()
			label.text = TITLES[id]
			label.rotation.x = -PI/2
			label.position.y = 0.13
			label.font_size = 84
			label.pixel_size = 0.0085
			label.modulate = color
			label.outline_size = 0
			token.add_child(label)

func _traps() -> bool:
	var nearby := false
	for id in traps.keys():
		if kit.race.tick >= id.y or not kit.pads.any(func(p: Dictionary) -> bool:
				return p.owner == id.x and p.end == id.y):
			traps[id].free()
			traps.erase(id)
	for pad in kit.pads:
		var id := Vector2i(pad.owner,pad.end)
		if not traps.has(id):
			var node := Node3D.new()
			scenery.add_child(node)
			node.position = pad.at
			var art := Art.new()
			art.box(node,Vector3(2.7,0.10,2.7),Vector3.ZERO,RED)
			for angle in [-PI/4,PI/4]:
				art.box(node,Vector3(2.8,0.1,0.46),Vector3.UP*0.06,INK).rotation.y = angle
			traps[id] = node
		traps[id].visible = kit.race.tick >= pad.armed or kit.race.tick%18 < 12
		if pad.owner != 0 and kit.cars[0].position.distance_to(pad.at) < 38:
			nearby = true
	return nearby

func _process(dt: float) -> void:
	if feedback:
		feedback.muted = not driving_sound or not is_visible_in_tree()
		feedback.update(kit.cars[0],dt)
		works.update()
	if not is_visible_in_tree():
		return
	var d := kit.race.drivers[0]
	var current := mini(d.laps.size(),kit.race.target-1)
	if lap != current:
		lap = current
		_row_markers()
	for i in tokens.size():
		tokens[i].visible = not d.systems.taken.has(kit.key(d,i/3)) and d.finish == INF
		tokens[i].position.y = kit.gates[i/3].origin.y+0.35+0.08*sin(s.tick*0.05)
	for i in visual.size():
		var state := kit.cars[i].systems
		var fx := visual[i]
		var worst: float = state.damage.max()
		fx.show()
		fx.get_child(0).visible = worst >= 30
		fx.get_child(1).visible = worst >= 60 and s.tick%11 < 6
		fx.get_child(2).visible = state.boosting
		fx.get_child(3).visible = state.boosting
		fx.get_child(4).visible = state.shield_until > state.tick
	if s.tick >= next_turn:
		_next_corner()
		next_turn = s.tick+12
	var danger := _traps()
	if danger and not warning:
		_click(false)
	warning = danger
	if s.message_until != last_message:
		last_message = s.message_until
		if s.message_until > s.tick and s.flattened_until <= s.tick:
			_click(s.message.begins_with("Service"))
	queue_redraw()

func _next_corner() -> void:
	turn = ""
	preview = Vector3.ZERO
	var car := kit.cars[0]
	if car.linear_velocity.length() < 8:
		return
	var route := lines[0]
	var index := 0
	var best := INF
	for path in lines:
		var near := path.nearest(car.position,0,path.size/2)
		var distance := path.points[near].distance_squared_to(car.position)
		if distance < best:
			best = distance
			route = path
			index = near
	var look := clampi(roundi(car.linear_velocity.length()*0.43),5,19)
	preview = (route.points[(index+look)%route.size]-route.points[index]).normalized()
	for step in range(3,36):
		var pos := (index+step)%route.size
		var angle := route.right[pos].signed_angle_to(route.right[(pos+8)%route.size],Vector3.UP)
		if absf(angle) > 0.33:
			turn = "%s     %d m" % ["↰" if angle > 0 else "↱",roundi(step*route.spacing)]
			break

func _click(double: bool) -> void:
	# Two short decaying clicks confirm service. No audio assets required.
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = 22050
	var bytes := PackedByteArray()
	bytes.resize(2*(3300 if double else 1100))
	for i in bytes.size()/2:
		var n := i%2200
		bytes.encode_s16(i*2,int(22000*exp(-n/240.0)*sin(n*(0.39 if double else 0.21))))
	stream.data = bytes
	sound.stream = stream
	sound.play()

func _map(p: Vector3) -> Vector2:
	return Vector2(1145+p.x*0.46,151+p.z*0.46)

func _text(x: float, y: float, text: String, color: Color, size := 16) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _radar() -> void:
	draw_rect(Rect2(1012,24,244,154),INK)
	draw_polyline(road,MUTED,3,true)
	draw_polyline(yard,GOLD,3,true)
	var point := _map(kit.gates[2].origin)
	draw_line(point+Vector2(-6,6),point+Vector2(4,-4),MINT,4,true)
	draw_arc(point+Vector2(5,-5),5,-0.1,4.85,16,MINT,3,true)
	for i in range(1,kit.cars.size()):
		var car := kit.cars[i]
		if not car.visible:
			continue
		var p := _map(car.position)
		var heading := Vector2(-car.basis.z.x,-car.basis.z.z)
		draw_colored_polygon(PackedVector2Array([p+heading*6,p+heading.rotated(2.45)*5,p+heading.rotated(-2.45)*5]),RED)
	draw_arc(_map(kit.cars[0].position),7,0,TAU,24,MINT,3,true)

func _condition() -> void:
	draw_rect(Rect2(24,544,329,152),INK)
	_text(45,572,"SCHADEN",GOLD,16)
	if s.damage.max() >= 85:
		_text(161,572,"SERVICE NÖTIG",RED)
	for i in 4:
		var y := 594+i*26
		var amount: float = s.damage[i]
		var color := RED if amount >= 85 else (Color("ff863d") if amount >= 60 else (GOLD if amount >= 30 else MINT))
		_text(45,y+4,["⚙","↔","◉","ϟ"][i],color,19)
		_text(74,y+4,Systems.SYSTEMS[i],MUTED,15)
		draw_rect(Rect2(170,y-8,108,11),CARD)
		for j in ceili(amount/5):
			var p := Vector2(171+j*5.3,y+3)
			draw_line(p,p+Vector2(3,-11),color,3)
		_text(292,y+4,"%d" % roundi(amount),color)

func _arcade_hud() -> void:
	var car := kit.cars[0]
	var boost_key: String = bindings.boost[0].text
	var item_key: String = bindings.use_item[0].text
	var color := MINT
	var state := "BEREIT"
	var fill := s.energy/100.0
	if s.tick < s.jam_until:
		state = "BLOCKIERT"
		color = RED
	elif s.boosting or s.burst:
		color = GOLD
		fill = float(s.burst)/Systems.BURST
		state = "TURBO!"
	elif s.energy < 100:
		color = BLUE
		state = "%.1f s" % ((100-s.energy)/(Systems.REFILL*s.factor(3)))
	draw_rect(Rect2(965,570,291,126),INK)
	draw_rect(Rect2(965,570,6,126),color)
	_text(989,620,"%03d" % roundi(car.linear_velocity.length()*3.6),Color.WHITE,44)
	_text(1088,620,"km/h",MUTED,17)
	_text(1180,620,"R" if car.reversing else "G %d" % car.gear,GOLD,21)
	_text(989,650,"%s   ·   Turbo" % boost_key,color,16)
	_text(1138,650,state,color,17)
	for i in 25:
		var at := Vector2(991+i*10,679)
		draw_line(at,at+Vector2(5,-16),color if i < 25*fill else CARD,7,true)
	draw_rect(Rect2(24,594,270,102),INK)
	draw_rect(Rect2(24,594,6,102),COLORS[s.item])
	_text(46,627,item_key+"   /   "+(kit.names[s.item] if s.item else "Kein Extra"),COLORS[s.item],19)
	for i in 4:
		var x := 46+i*60
		var amount: float = s.damage[i]
		color = RED if amount >= 60 else (GOLD if amount > 0 else MUTED)
		_text(x,658,["Motor","Lenkung","Bremse","Turbo"][i],color,13)
		draw_rect(Rect2(x,668,49,7),CARD)
		draw_rect(Rect2(x,668,49*amount/100,7),color)
	if kit.race.tick < 300:
		draw_rect(Rect2(354,646,572,50),INK)
		_text(375,678,"%s   Turbo antippen      %s   Driften      %s   Extra      Esc   Pause" % [
			boost_key,bindings.handbrake[0].text,item_key],MUTED,16)

func _classic_hud() -> void:
	_condition()
	draw_rect(Rect2(914,470,342,100),INK)
	var boost_key: String = bindings.boost[0].text
	var item_key: String = bindings.use_item[0].text
	var lock := maxf(0,(s.jam_until-s.tick)/120.0)
	var color := RED if lock > 0 else MINT
	_text(934,497,("%s   ·   SCHUB" % boost_key) if not lock else "GESPERRT   %.1f s" % lock,color)
	_text(1188,497,"%03d" % roundi(s.energy),color,19)
	for i in 30:
		draw_rect(Rect2(934+i*10,507,8,11),color if i*100 < roundi(s.energy)*30 else CARD)
	var key_width := maxf(29,ThemeDB.fallback_font.get_string_size(item_key,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+14)
	draw_rect(Rect2(934,531,key_width,27),COLORS[s.item])
	_text(940,551,item_key,INK,16)
	_text(948+key_width,551,"Extra frei" if not s.item else kit.names[s.item],COLORS[s.item],17)
	var reset_key: String = bindings.reset_vehicle[0].text
	draw_rect(Rect2(385,646,504,50),INK)
	_text(405,677,"8   Auswahl      Enter   Neustart      Esc   Pause      %s   Reset" % reset_key,MUTED,15)

func _draw() -> void:
	if not kit:
		return
	if show_map:
		_radar()
	if s.arcade:
		_arcade_hud()
	else:
		_classic_hud()
	var effects := PackedStringArray()
	for effect in [["Schild",s.shield_until],["Profil",s.grip_until],["Wind",s.wind_until],
			["Klebepad",s.glue_until],["Immun",s.immune_until]]:
		if effect[1] > s.tick:
			effects.append("%s %.1f s" % [effect[0],(effect[1]-s.tick)/120.0])
	for i in effects.size():
		draw_rect(Rect2(1096,438-i*31,160,29),INK)
		_text(1110,459-i*31,effects[i],BLUE)
	if works and works.warning and not warning:
		draw_rect(Rect2(491,26,298,38),INK)
		_text(510,52,works.warning,GOLD,18)
	elif turn and not warning:
		draw_rect(Rect2(575,26,130,38),INK)
		_text(592,52,turn,GOLD,19)
	if warning:
		draw_rect(Rect2(525,26,230,38),INK)
		_text(550,52,"!    Klebepad voraus",RED,18)
	if s.flattened_until > s.tick:
		draw_rect(Rect2(444,572,392,44),INK)
		_text(465,601,"↔   Lenkung vertauscht     %.1f s" % ((s.flattened_until-s.tick)/120.0),GOLD,21)
	elif s.message_until > s.tick:
		draw_rect(Rect2(458,572,364,42),INK)
		_text(478,599,s.message,GOLD,18)
