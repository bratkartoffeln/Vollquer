extends SceneTree
# Cape Thor, the same six decision slots and solo field as feld.gd.
var game
var hits := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	game = load("res://classic/main.tscn").instantiate()
	game.race.save_path = "user://ki-insel.cfg"
	if "play_intro" in game:
		game.play_intro = false
	root.add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	var clock := "clock" in OS.get_cmdline_user_args()
	if ("variants" in game and game.variants.active!="classic") or not game.fleet.rules:
		printerr("Ein konvertiertes Classic-Projekt ist erforderlich.")
		quit(1)
		return
	for pair in [[2,1],[0,2]]:
		if not test(pair[0],pair[1],clock):
			failures += 1
	game.queue_free()
	await process_frame
	await process_frame
	quit(int(failures!=0))

func corners(box: AABB, scale: float) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(box.position.x,0,box.end.z)*scale,Vector3(box.end.x,0,box.end.z)*scale,
		Vector3(box.end.x,0,box.position.z)*scale,Vector3(box.position.x,0,box.position.z)*scale])

func test(skill: int, slot: int, clock: bool) -> bool:
	seed(2606)
	var race = game.race
	if "include_loading" in race:
		race.include_loading = false
	race.track = 5
	race.skill = skill
	race.mode = race.SINGLE
	race.slot = game.Fleet.ORDER.find(10)
	race.laps = 1
	race.obstacles = false
	game.go(false)
	var field = race.field
	if race.state!=race.GRID or field.models[slot]!=(9 if skill==2 else 3):
		printerr("Abweichende Startaufstellung auf Cape Thor")
		return false
	var effect = field.effects[slot]
	var flight = effect.flight
	var options := OS.get_cmdline_user_args()
	# Only swap the four sample points of the active car. The operation
	# order changed in 0.0.160 when the contact hull became shared.
	var box: AABB = game.fleet.meshes[field.models[slot]*5].get_aabb()
	var hull := AABB(box.position*1.1,box.size*1.1)
	var old := corners(box,1.1)
	var current := corners(hull,1.0)
	var shift := 0.0
	for j in 4:
		shift = maxf(shift,old[j].distance_to(current[j]))
	print("Ecken vor Tausch wie 159 ",flight.corners==old," | wie 160 ",flight.corners==current,
			" | maximaler Abstand in m ",shift)
	if "--ecken159" in options:
		flight.corners = old
	elif "--ecken160" in options:
		flight.corners = current
	for j in range(1,6):
		if j!=slot:
			field.order.erase(j)
			field.cars[j].hide()
	game.car.hide()
	hits = 0
	field.rail_sound.connect(func(_at,_speed): hits+=1)
	while race.state==race.GRID:
		race.step(1.0/120)
	game.car.freeze = true
	var car = field.cars[slot]
	var last_jump := -1
	var events := {}
	var was_returning := false
	var recoveries := 0
	var forward_landing := false
	var fall := -1
	var top := 0.0
	var descending := true
	var impact := -1
	var low := INF
	var high := -INF
	var samples := PackedFloat64Array()
	print("Klasse ",skill," | Platz ",slot," | Feld ",field.models," | Uhr ",clock)
	for i in 180*72:
		if clock:
			game.level.clock += field.STEP
		var prior: float = car.position.y
		field.advance(field.STEP,game.level,game.car,skill,false)
		var tick: int = field.physics_ticks
		var distance: float = field.progress[slot]
		var branch: int = field.line.section(distance,effect.mask)
		var p: Vector3 = car.position
		samples.append_array(PackedFloat64Array([p.x,p.y,p.z,distance,effect.section,branch,hits]))
		if "--spur" in options:
			print("Spur ",skill," ",tick," ",var_to_str([p.x,p.y,p.z,distance,effect.section,branch,hits]))
		if tick>=3000:
			low = minf(low,distance)
			high = maxf(high,distance)
		var event := ""
		var reach: float = flight.height_range(absf(effect.measured_speed)*3.6)
		var ground: float = flight.hill_mean()
		var lower: bool = flight.codes.count(21)==4 and is_finite(ground)
		var returning: bool = effect.returning!=null
		# The successful forward crossing and the later backward fall use
		# the same ramp. A respawn during the first jump must fail this test.
		if last_jump==0 and flight.jump<0 and not returning:
			forward_landing = true
		if forward_landing and last_jump<0 and flight.jump==0 and branch<0 \
				and effect.measured_speed<0 and lower and prior-ground>reach:
			fall = tick
			top = prior
			descending = absf(prior-p.y)<0.05
		elif fall>=0 and impact<0:
			descending = descending and last_jump==0 and p.y<=prior+0.001
		if returning and not was_returning:
			recoveries += 1
			if fall>=0 and tick>fall+2 and descending and lower and absf(p.y-ground)<0.05 \
					and top-p.y>3.0 and not effect.returning.water:
				impact = tick
		was_returning = returning
		if flight.jump!=last_jump:
			event = "Absprung" if flight.jump>=0 else "Flugende"
			last_jump = flight.jump
		elif effect.section>=85 and branch<0 and flight.jump<0 and flight.road_slots.size()==4:
			if not events.has("Wechsel"):
				event = "Wechsel"
			elif flight.codes.count(21)==4 and not events.has("Unterführung"):
				event = "Unterführung"
		if returning and not events.has("Rücksetzung"):
			event = "Rücksetzung"
		if event or tick in [2145,2180,2326,2336,2339,2343,2345,2349,3000]:
			events[event] = tick
			print(tick," ",event," | Abschnitt ",effect.section," | Projektion ",branch,
					" | Position ",p," | vorher Y ",prior," | Mittel ",ground," | Reichweite ",reach,
					" | Längstempo ",effect.measured_speed,
					" | Radabschnitte ",flight.road_slots," | Codes ",flight.codes,
					" | Höhen ",flight.elevations," | Banden ",hits)
		if field.finish_times[slot]>=0:
			break
	print("Schritte ",field.physics_ticks," | Ziel ",field.finish_times[slot],
			" | Weg ab 3000 ",low," bis ",high," | Banden ",hits,
			" | Fall ",fall," | Aufprall ",impact," | Rücksetzungen ",recoveries," | Prüfsumme ",hash(samples))
	if "--ziel" in options and (impact<0 or recoveries!=1 \
			or was_returning or field.finish_times[slot]<=0 or field.physics_ticks<=impact):
		printerr("Unerwarteter Ablauf an der Vulkanschanze für Modell ",field.models[slot])
		return false
	return true
