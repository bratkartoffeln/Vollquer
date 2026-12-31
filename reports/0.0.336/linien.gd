extends SceneTree
const COURSES := ["canada","usa","carib","brazil","austria","iceland","japan"]

func digest(chunks: Array) -> String:
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	for bytes in chunks:
		hash.update(bytes)
	return hash.finish().hex_encode()

func check_sight(level, course, mirror) -> void:
	var line = load("res://tracks/racing_line.gd").new(level.route,level)
	var steps := 0
	var entries := PackedFloat64Array()
	for slot in level.route.size():
		for mask in 1 << (line.roads.size()-1):
			var origin = line.sight_gate(slot,0,mask)
			for ahead in level.lookahead:
				var gate = line.sight_gate(slot,ahead,mask)
				entries.append_array(PackedFloat64Array([gate.bit,gate.mid.x,gate.mid.y,
					gate.left.x,gate.left.y,gate.right.x,gate.right.y,
					gate.side_a.x,gate.side_a.y,gate.side_b.x,gate.side_b.y,
					gate.height,gate.surface,gate.heading,line.grade_height(slot,ahead,origin)]))
				steps += 1
	print("SIGHT ",course," ",int(mirror)," ",steps," ",digest([entries.to_byte_array()]))

func check_lines(level, course, mirror) -> void:
	var main := digest([level.route.to_byte_array()])
	var forks := digest([level.forks.to_byte_array(),level.side_route.to_byte_array()])
	var gates := digest([level.decisions.to_byte_array(),level.speed_zones.to_byte_array(),
		level.preferences.to_byte_array(),level.lookahead.to_byte_array(),
		level.driving_profiles.to_byte_array(),level.gate_edges.to_byte_array(),
		level.gate_heights.to_byte_array(),level.gate_mid_heights.to_byte_array(),level.gate_splits])
	print("LINES ",course," ",int(mirror)," ",main," ",forks," ",gates)

func eigen_game():
	# Die Python-Probe legt für jeden Projektstand ein leeres Profil an.
	var config := ConfigFile.new()
	config.set_value("start","variant","eigen")
	if FileAccess.file_exists("user://linien-start.cfg") or FileAccess.file_exists("user://Varianten/eigen.json") \
			or config.save("user://linien-start.cfg")!=OK:
		printerr("Ein frisches Profil ist erforderlich.")
		return null
	var game = load("res://tracks/drive.gd").new()
	game.race.save_path = "user://linien.cfg"
	root.add_child(game)
	game.set_physics_process(false)
	game.set_process(false)
	var rules = game.fleet.rules
	if not rules or game.variants.active!="eigen":
		return null
	var base = load("res://classic/rules.tres")
	var values := []
	for key in ["countdown_seconds","rival_speed","rival_steering","rival_engine","rival_grip",
			"rival_pull","rival_order","surface_grip","drivers","return_curve"]:
		values.append(rules.get(key))
		if rules.get(key)!=base.get(key):
			printerr("Abweichende KI-Regel ",key)
			return null
	for key in ["original_obstacle_centres","original_return_heading"]:
		if rules.get(key)!=base.get(key):
			printerr("Abweichende Kontakt- oder Rückkehrregel ",key)
			return null
	print("RULES ",rules.original_obstacle_centres," ",rules.get("original_return_heading"),
			" ",digest([var_to_bytes(values)]))
	return game

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var game
	if "--eigen" in OS.get_cmdline_user_args():
		game = eigen_game()
		if not game:
			quit(1)
			return
	for course in COURSES:
		var scene := load("res://levels/"+course+".tscn") as PackedScene
		for mirror in [false,true]:
			var level = scene.instantiate()
			if not level.prepare(mirror):
				printerr("Fehler beim Laden von ", course)
				quit(1)
				return
			var sight := game!=null or "--sight" in OS.get_cmdline_user_args()
			if sight:
				level.course_index = level.FILES.find(course)
				level.setup_surfaces(level.course_index)
			if game:
				if not game.choose(level.course_index,mirror):
					printerr("Fehler beim Laden von ",course," in Eigen")
					quit(1)
					return
				var eigen = game.level
				print("ROAD ",course," ",int(mirror)," ",level.road.size()/3," ",eigen.road.size()/3,
						" ",level.surface_grid.strips==eigen.surface_grid.strips,
						" ",digest([eigen.road.to_byte_array(),eigen.surface_grid.strips.to_byte_array()]))
			# Eigen erst nach der gesamten Streckenaufbereitung prüfen.
			var target = game.level if game else level
			check_lines(target,course,mirror)
			if sight:
				check_sight(target,course,mirror)
			level.free()
	if game:
		game.free()
	quit()
