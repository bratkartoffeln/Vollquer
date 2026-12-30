extends SceneTree
## Offline conversion inside a new project. Never invoked by the playable game.
const Level = preload("level_scene.gd")
const Moving = preload("../tracks/moving.gd")
const Fleet = preload("../tracks/fleet.gd")
const Vehicle = preload("car_scene.gd")
const Rules = preload("rules.gd")
const PARTS := ["Body","FrontLeft","FrontRight","RearLeft","RearRight"]
var rules := Rules.new()
var failed := false

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1 or not FileAccess.file_exists("res://assets/menu/widths.txt") or Level.native():
		printerr("Nur in einem neuen Konvertierungsprojekt ausführbar")
		quit(1)
		return
	Level.source_folder = args[0]
	for width in FileAccess.get_file_as_string("res://assets/menu/widths.txt").split(","):
		rules.widths.append(width.to_int())
	rules.drivers = FileAccess.get_file_as_bytes(args[0].path_join("drivers.vqa")).to_float32_array()
	var records := preload("records.gd").new()
	if not records.read_file(args[0].path_join("records.bin")):
		printerr("Ungültige Rekorddaten")
		quit(1)
		return
	save(records,"res://assets/menu/records.res")
	var art := preload("option_art.gd").new()
	if not art.read_file(args[0].path_join("options.bin")):
		printerr("Ungültige Optionen")
		quit(1)
		return
	save(art,"res://assets/menu/options.res")
	var cars := preload("menu_cars.gd").new()
	if not cars.read_file(args[0].path_join("showroom.bin")):
		printerr("Ungültige Menüfahrzeuge")
		quit(1)
		return
	save(cars,"res://assets/menu/showroom.res")
	for title in ["film","intro"]:
		var film := preload("menu_film.gd").new()
		if not film.read_file(args[0].path_join(title+".bin")) or not film.picture(0):
			printerr("Ungültige Animation ",title)
			quit(1)
			return
		save(film,"res://assets/menu/"+title+".res")
	var bolt := preload("../tracks/weather.gd").bolt_model()
	if not bolt:
		quit(1)
		return
	save(bolt,"res://geometry/bolt.res")
	var instruments := preload("../tracks/instruments.gd").new()
	if not instruments.read_file(args[0].path_join("instruments.vqa")):
		printerr("Instrumententabellen fehlen")
		quit(1)
		return
	save(instruments,"res://assets/instruments.res")
	var masks := preload("../tracks/trails.gd").particle_masks()
	if not masks:
		printerr("Effekttexturen fehlen oder sind ungültig")
		quit(1)
		return
	save(masks,"res://assets/particles.res")
	var sparks := preload("../tracks/trails.gd").spark_masks()
	if not sparks:
		printerr("Sterntextur fehlt")
		quit(1)
		return
	save(sparks,"res://assets/sparks.res")
	var warnings := preload("../tracks/trails.gd").cone_masks()
	if not warnings:
		printerr("Warnlampen fehlen")
		quit(1)
		return
	save(warnings,"res://assets/cones.res")
	var tyres := preload("../tracks/tyre_bank.gd").new()
	if not tyres.read_file(args[0].path_join("tyres.vqa")):
		printerr("Reifengeräusche fehlen oder sind ungültig")
		quit(1)
		return
	save(tyres,"res://assets/tyres.res")
	var fleet := Fleet.new()
	if not fleet.load_file() or not fleet.physical or rules.drivers.size()!=42 or fleet.sounds.size()!=22:
		quit(1)
		return
	rules.bus_reference = fleet.handling.rows[5].duplicate()
	rules.surface_grip = fleet.handling.surfaces
	rules.selected_class = fleet.selected_class
	rules.unlocked_class = fleet.unlocked_class
	rules.rival_steering = fleet.handling.rival_steering
	rules.rival_grip = fleet.handling.rival_grip
	rules.rival_pull = fleet.handling.rival_pull
	rules.places = fleet.places
	rules.rival_order = fleet.rival_order
	rules.rival_engine = fleet.handling.rival_engine
	rules.return_curve = fleet.return_curve
	fleet.material.albedo_texture = load("res://assets/cars.png")
	save(fleet.material,"res://cars/paint.tres")
	for i in 11:
		vehicle(fleet,i)
	for i in Level.GERMANY:
		var level := Level.new()
		if not level.build(i):
			level.free()
			quit(1)
			return
		course(level,Level.FILES[i])
		level.free()
	germany()
	save(rules,"res://classic/rules.tres")
	Level.source_folder = ""
	if not failed and not preload("bake_roads.gd").build_all():
		failed = true
	print("8 Strecken und 11 Fahrzeuge konvertiert")
	quit(1 if failed else 0)

func germany() -> void:
	var level := Level.new()
	var layout := preload("germany/course.gd").new()
	layout.build(level)
	var world := preload("germany/world.gd").new()
	var landscape := world.build(level,layout)
	save(world.classic_scenery(landscape),preload("germany/classic_scenery.gd").PACK)
	save(level.surface_grid,"res://geometry/germany_surface.res")
	if preload("../tracks/minimap.gd").save_route(level,"res://geometry/germany_map.res")!=OK:
		failed = true
	course(level,"germany")
	level.free()

func save(res: Resource, path: String) -> void:
	var flags := ResourceSaver.FLAG_CHANGE_PATH
	if path.ends_with(".res"):
		flags |= ResourceSaver.FLAG_COMPRESS
	if ResourceSaver.save(res,path,flags)!=OK:
		push_error("Speichern fehlgeschlagen "+path)
		failed = true
	else:
		res.take_over_path(path)

func pack(node: Node, path: String) -> PackedScene:
	for child in node.find_children("*","",true,false):
		child.owner = node
	var scene := PackedScene.new()
	if scene.pack(node)!=OK:
		push_error("Packen fehlgeschlagen "+path)
		failed = true
	else:
		save(scene,path)
	return scene

func vehicle(fleet: Fleet, i: int) -> void:
	var car := Vehicle.new()
	car.display_name = Fleet.NAMES[i]
	car.name = car.display_name.replace(" ","")
	var row := fleet.handling.rows[i]
	car.engine_curve = fleet.engine_curves[i]
	car.idle = fleet.sounds[i*2]
	car.revs = fleet.sounds[i*2+1]
	save(car.idle,"res://assets/engine_%02d_0.res" % i)
	save(car.revs,"res://assets/engine_%02d_1.res" % i)
	car.grip = row[0]
	if not fleet.handling.steering_rows.is_empty():
		var steering := fleet.handling.steering_rows[i]
		car.steering_knee_kmh = steering.x
		car.steering_span_kmh = steering.y
		car.steering_delay = int(steering.z)
	car.mass_kg = roundi(row[1])
	car.turbo = roundi(row[2])
	if row.size() == 28:
		car.turbo_charge = row[27]
		for j in range(19,27,2):
			car.reverse_gear.append(Vector2(row[j],row[j+1]))
	for j in range(3,11,2):
		car.low_gear.append(Vector2(row[j],row[j+1]))
		car.high_gear.append(Vector2(row[j+8],row[j+9]))
	for j in 5:
		var n := i*5+j
		var part := fleet.part(n)
		part.name = PARTS[j]
		part.position = fleet.offsets[n]
		save(part.mesh,"res://geometry/car_%02d_%d.res" % [i,j])
		car.add_child(part)
	rules.car_scenes.append(pack(car,"res://cars/%s.tscn" % car.name))
	car.free()

func marker(parent: Node3D, title: String, point: Vector3, yaw := 0.0) -> Marker3D:
	var node := Marker3D.new()
	node.name = title
	node.position = point
	node.rotation.y = yaw
	parent.add_child(node)
	return node

func curve(parent: Node3D, title: String, points: PackedVector3Array, offset := Vector3.ZERO) -> void:
	var node := Path3D.new()
	node.name = title
	node.curve = Curve3D.new()
	for p in points:
		node.curve.add_point(p-offset)
	parent.add_child(node)

# Queue small groups of external dependencies. These files contain references,
# not copies of the meshes. The level remains directly editable in the editor.
func mesh_batches(meshes: Array[Resource]) -> void:
	var batch := 0
	var first := 0
	var bytes := 0
	for i in meshes.size():
		var file := FileAccess.open(meshes[i].resource_path,FileAccess.READ)
		if not file:
			failed = true
			return
		bytes += file.get_length()
		if bytes<256*1024 and i+1<meshes.size() and i-first<23:
			continue
		var group := Resource.new()
		group.set_meta("meshes",meshes.slice(first,i+1))
		if i+1<meshes.size():
			group.set_meta("next_batch",batch+1)
		save(group,preload("course_queue.gd").BATCH % batch)
		batch += 1
		first = i+1
		bytes = 0

func course(level: Level, title: String) -> void:
	level.name = title.capitalize()
	level.reset_angles = level.angles
	level.surface_ids = level.surfaces
	var base := "res://geometry/"+title
	if title!="germany":
		save(level.paint,base+".tres")
	var audio := preload("../tracks/course_audio.gd").new()
	if title=="germany":
		save(level.paint.get_shader_parameter("atlas"),base+"_atlas.res")
		save(level.paint.get_shader_parameter("blitz_sun"),base+"_sun.res")
		save(level.paint.get_shader_parameter("blitz_lamps"),base+"_lamps.res")
		save(level.paint,base+".tres")
		var meshes: Array[Resource] = []
		for model in level.find_children("*","GeometryInstance3D",true,false):
			model.material_override = level.paint
			var data: Resource = model.multimesh if model is MultiMeshInstance3D else model.mesh
			# A tree species is shared across many independently culled
			# stands. Store the geometry once, before the placements.
			if data is MultiMesh and data.mesh.resource_path.is_empty():
				save(data.mesh,base+"_mesh_%03d.res" % meshes.size())
				meshes.append(data.mesh)
			if data.resource_path.is_empty():
				save(data,base+"_mesh_%03d.res" % meshes.size())
				meshes.append(data)
		mesh_batches(meshes)
	elif not audio.read_file(Level.source_folder.path_join(title+".vqa")):
		push_error("Ungültige Streckengeräusche "+title)
		failed = true
	else:
		save(audio,base+"_audio.res")
	var grid_path := Level.source_folder.path_join(title+".vqh")
	if FileAccess.file_exists(grid_path):
		var grid := Level.SurfaceGrid.new()
		if not grid.read(grid_path):
			push_error("Ungültiges Fahrbahnraster "+title)
			failed = true
		else:
			save(grid,base+"_surface.res")
	var layer_path := Level.source_folder.path_join(title+".vqs")
	if FileAccess.file_exists(layer_path):
		var layers := Level.Layers.new()
		if not layers.read(layer_path):
			push_error("Ungültige Schattierung "+title)
			failed = true
		else:
			save(layers,base+"_layers.res")
	var i := 0
	for child in level.get_children():
		i += 1
		var file := base+"_%03d.res" % i
		if child is Moving and child.kind>=400:
			# Autobahnland's named Attractions rig also has kind 400.
			if title!="germany":
				child.name = "Marker_%03d" % i
			continue
		if child is Moving:
			var kind: String = {150:"Cone",151:"Cone",152:"Prop",153:"Prop",154:"Cone",300:"Traffic",
				302:"Tornado",303:"Rock",304:"Snow",357:"Snow",305:"Lava"}.get(child.kind,"Object")
			child.name = "%s_%03d" % [kind,i]
			var model := child.get_child(0) as MeshInstance3D
			model.name = "Model"
			save(model.mesh,file)
			if not child.route.is_empty():
				curve(child,"Motion",child.route,child.position)
		elif child is StaticBody3D:
			child.name = "Guardrail" if child.collision_layer==4 else "Surface_%02d" % child.get_meta("surface_code")
			var collider := child.get_child(0) as CollisionShape3D
			collider.name = "Collision"
			save(collider.shape,file)
		elif child is MeshInstance3D and title!="germany":
			child.name = "Terrain"
			save(child.mesh,file)
	marker(level,"Start",level.points[0],level.angles[0])
	curve(level,"ResetPoints",level.points)
	curve(level,"RacingLine",level.route)
	if not level.centers.is_empty():
		curve(level,"Recovery",level.centers.slice(0,level.route.size()))
		if level.centers.size()>level.route.size():
			curve(level,"SideRecovery",level.centers.slice(level.route.size()))
	var jumps := Node3D.new()
	jumps.name = "Jumps"
	level.add_child(jumps)
	for j in level.lips.size():
		var id := "Ramp_%02d" % j
		if title=="germany":
			id = ["StoneBridge","FestivalRamp","Hill01","Hill02","Hill03","Drawbridge","ValleyJump"][j]
		var ramp := marker(jumps,id,level.lips[j])
		marker(ramp,"Landing",level.landings[j]-level.lips[j],level.directions[j])
	var mist := Node3D.new()
	mist.name = "Mist"
	level.add_child(mist)
	var flares: Node3D
	var storm := PackedVector3Array()
	for j in level.sources.size():
		if level.source_types[j] == 301:
			storm.append(level.sources[j])
			continue
		if level.source_types[j] == 354:
			if not flares:
				flares = Node3D.new()
				flares.name = "Flares"
				level.add_child(flares)
			marker(flares,"Lamp_%02d" % flares.get_child_count(),level.sources[j])
			continue
		var source := marker(mist,"Source_%02d" % j,level.sources[j])
		source.set_meta("kind",level.source_types[j])
	if not storm.is_empty():
		curve(level,"Storm",storm)
	pack(level,"res://levels/"+title+".tscn")
