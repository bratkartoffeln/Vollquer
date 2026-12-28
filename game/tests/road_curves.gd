extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Level = preload("../tracks/level.gd")
const Grid = preload("../tracks/surface_grid.gd")

func _collision(level: Level, label: String) -> void:
	var faces := PackedVector3Array()
	var sectors := PackedInt32Array()
	var rails := PackedVector3Array()
	for body in level.get_children():
		if not body is StaticBody3D:
			continue
		var shape := body.get_child(0) as CollisionShape3D
		var points: PackedVector3Array = body.transform*shape.transform*shape.shape.get_faces()
		if body.has_meta("sectors"):
			var material: int = body.get_meta("surface_code")
			for j in body.get_meta("sectors").size():
				if level.surfaces[sectors.size()+j]%10!=material:
					check(false,label+" Material "+str(material))
					break
			faces.append_array(points)
			sectors.append_array(body.get_meta("sectors"))
		elif body.collision_layer==4 and not shape.disabled:
			for i in range(0,points.size(),6):
				rails.append(points[i])
				rails.append(points[i+1])
	check(level.road==faces and level.sectors==sectors,label+" Jolt und Fahrbahn")
	check(level.road.size()==3*sectors.size() and level.surfaces.size()==sectors.size(),label+" Beläge")
	if OS.is_debug_build():
		check(rails==level.guardrails.debug_edges,label+" sichtbare Kollisionskanten")
	for actor in level.actors:
		if actor.kind in [150,152,153,154]:
			check(actor.grid==level.surface_grid,label+" bewegliche Hindernisse")

func _rendered(level: Level, label: String) -> void:
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = terrain.transform*arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var road := {}
	for i in range(0,level.road.size(),3):
		road[[level.road[i],level.road[i+1],level.road[i+2]]] = true
	var matched := 0
	for i in range(0,indices.size(),3):
		var a := indices[i]
		if uv[a].x<2.1 or uv[a].x>=2.6:
			continue
		if road.has([points[a],points[indices[i+1]],points[indices[i+2]]]):
			matched += 1
		else:
			check(false,label+" sichtbares Straßendreieck ohne Kollision")
			break
	check(matched>level.sectors.size()*0.8,label+" Straßenmaterial und Geometrie")

func run() -> void:
	var original := {}
	for mode: String in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://curves-start.cfg")
		var game := Drive.new()
		game.race.save_path = "user://curves.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		for i in Level.FILES.size():
			var grid: Grid
			for mirror in [false,true]:
				var label := "%s %s Spiegel %s" % [mode,Level.FILES[i],mirror]
				game.race.config.set_value("night",str(i),mirror)
				check(game.choose(i,mirror),label)
				var level := game.level
				var eigen := mode=="eigen"
				check(level.rounded_roads==eigen,label+" Variante")
				for path in ["CanadaForest","Terrain/CanadianDetails","Terrain/RiverAndBridges"]:
					check(level.has_node(path)==(eigen and i==0),label+" "+path)
				var id := 2*i+int(mirror)
				var g := level.surface_grid
				if not eigen:
					original[id] = [level.road.size(),level.start_center(),level.lips,level.landings,g,g.strips.duplicate()]
					continue
				var base: Array = original[id]
				check(level.road.size()>base[0]*2,label+" zusätzliche Kurvensegmente")
				check(level.start_center()==base[1] and level.lips==base[2] and level.landings==base[3],label+" Start und Sprünge")
				check(g!=base[4] and base[4].strips==base[5] and g.strips.size()>base[5].size(),label+" eigenes Kontaktraster")
				check(g.slots.size()*Grid.STRIDE==g.strips.size() and g.offsets[-1]==g.entries.size(),label+" Rastergröße")
				if mirror:
					check(g.strips==grid.strips and g.entries==grid.entries and g.slots==grid.slots and g.offsets==grid.offsets,label+" gespiegelte Kontakte")
				else:
					grid = g
				_collision(level,label)
				_rendered(level,label)
				await physics_frame
				var space := level.get_world_3d().direct_space_state
				for p in level.points:
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP,1))
					check(not hit.is_empty(),label+" Rücksetzpunkt "+str(p))
		game.queue_free()
		await process_frame
	print("Eigen-Kurven und Kollisionen | Fehler ",failures)
	quit(1 if failures else 0)
