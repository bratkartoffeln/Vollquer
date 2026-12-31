extends "res://tests/course.gd"
## Exercise the same course setup used by the race, including mirrored POS
## routes. Keep a Classic reference for contacts and terrain vertex order.
const Drive = preload("../tracks/drive.gd")
const Parts = preload("../tracks/traffic_mesh.gd")
const VEHICLES := [[0,1,2,3],[3,21,24],[24,25,26,27],[],[0,1],[],[0,1,2,3,4,5,6]]
var reference := {}

func validate(mesh: Mesh, label: String, craft := false) -> void:
	var a := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var tags: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var blades := 0
	var panels := 0
	var metal := 0
	for i in points.size():
		if not points[i].is_finite() or not is_equal_approx(normals[i].length(),1.0):
			check(false,label+" Position oder Normale "+str(i))
			return
		match roundi(tags[i].x):
			Parts.PANEL: panels += 1
			Parts.METAL: metal += 1
			Parts.ROTOR: blades += 1
	check(panels>0 and metal>200,label+" Originalflächen und neue Bauteile")
	check(blades==(24 if craft else 0),label+" Sechs Lüfterblätter nur am Hovercraft")
	for j in range(0,indices.size(),3):
		var p := points[indices[j]]
		var q := points[indices[j+1]]
		var r := points[indices[j+2]]
		if (q-p).cross(r-p).length_squared()<1e-14:
			check(false,label+" leeres Dreieck "+str(j/3))
			break

func hover_run(a: Drive.Level.Moving, label: String, eigen: bool) -> void:
	var wraps := 0
	var prior := a.route_position(a.route.size()-1)
	for j in a.route.size():
		var at := a.route_position(j)
		if not eigen or (a.route[j].z>=20 and a.route[j].z<=230):
			check(at==a.route[j],label+" Originalzeiten an Furt und Brücke")
		if at.z>prior.z+100:
			wraps += 1
			if eigen:
				check(prior.z<= -50 and at.z>=316,label+" Wechsel hinter dem Horizont")
				var time := (j if j>0 else a.route.size())/a.frames_per_second
				var between := time-0.5/a.frames_per_second
				a.move(between,0,between)
				check(a.position==prior and a.obstacle_position()==prior,label+" Kein Sprung durch die Furt")
				a.move(time,0,time)
				check(a.position==at and a.obstacle_position()==at,label+" Neue Anfahrt auf See")
		else:
			check(at.z<=prior.z and at.distance_to(prior)<2.1,label+" Durchgehende Fahrt")
		prior = at
	check(wraps==1,label+" Eine Durchfahrt pro Zyklus")
	a.move(0.0,0.0)

func inspect_ships(terrain: Array, detail: MeshInstance3D) -> void:
	var rendered: PackedInt32Array = terrain[Mesh.ARRAY_INDEX]
	var original: PackedVector3Array = terrain[Mesh.ARRAY_VERTEX]
	var parts := detail.mesh.surface_get_arrays(0)
	var tags: PackedVector2Array = parts[Mesh.ARRAY_TEX_UV2]
	var vertices: PackedVector3Array = parts[Mesh.ARRAY_VERTEX]
	# One point on each of the three cut-outs in the water mesh.
	var anchors := [821*3,947*3,307*3]
	var joined := [false,false,false]
	for a in anchors:
		check(not rendered.has(a),"Ursprünglicher Rumpf vollständig ersetzt")
	for i in vertices.size():
		var id := roundi(fposmod(tags[i].x,1.0)*8)-1
		if id>=0 and id<3 and not joined[id]:
			var anchor: Vector3 = original[anchors[id]]
			joined[id] = (detail.transform*vertices[i]).distance_to(anchor)<0.001
	check(not joined.has(false),"Alle drei Rümpfe schließen an die Wasserlinie an")

func inspect(game: Drive, course: int, mirror: bool, eigen: bool) -> void:
	var level := game.level
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var raw := terrain.mesh.surface_get_arrays(0)
	var key := str(course)+" / "+str(mirror)
	# The island wind adds cloth vertices after the original faces and seams.
	var end := 3*(level.layers.faces+int(terrain.get_meta("seams",0)))
	var physics := [raw[Mesh.ARRAY_VERTEX].slice(0,end),raw[Mesh.ARRAY_TEX_UV].slice(0,end)]
	var detail := terrain.get_node_or_null("ParkedVehicles") as MeshInstance3D
	check((detail!=null)==(eigen and course in [1,4,5,6]),key+" Fahrzeuge im Gelände")
	if detail:
		check(detail.material_override==level.paint,key+" Streckenlicht")
		validate(detail.mesh,key+" Gelände")
		if course==5:
			inspect_ships(raw,detail)
			# RoadCurves remaps the two turf triangles on the yellow container.
			# Check that correction explicitly before comparing all other UVs.
			var classic: PackedVector2Array = reference[key][1]
			var coords: PackedVector2Array = physics[1]
			for j in range(375,381):
				var corrected := classic[j]+Vector2(6.0/16.0,-7.0/20.0)
				check(coords[j].is_equal_approx(corrected),key+" Container-Rückseite")
				coords[j] = classic[j]
			physics[1] = coords
	for i in level.actors.size():
		var a := level.actors[i]
		if a.kind not in [200,300] or a.get_child_count()==0:
			continue
		var m := a.get_child(0) as MeshInstance3D
		var label := key+" Modell "+str(i)
		physics.append([a.triangles,a.marked,a.body_faces,a.bounds,a.route,m.transform])
		if course==2 and a.kind==300:
			hover_run(a,label,eigen)
		var updated := m.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]!=null
		check(updated==(eigen and i in VEHICLES[course]),label+" Auswahl")
		var rolling: bool = updated and (course in [0,1] or (course==6 and i!=0))
		check((not a.wheel_path.is_empty())==rolling,label+" Raddrehung nur am fahrenden Modell")
		if rolling:
			var last := 0
			for j in range(1,a.route.size()):
				if a.wheel_path[j].length()>0.1:
					last = j
					break
			check(last>0,label+" Lokale Wegstrecke")
			a.move(last/a.frames_per_second,0.0)
			check(m.get_instance_shader_parameter("wheel_travel")==a.wheel_path[last],label+" Raddrehung nach Weg")
			a.move(0.0,0.0)
			check(m.get_instance_shader_parameter("wheel_travel")==Vector2.ZERO,label+" Raddrehung nach Neustart")
		if updated:
			validate(m.mesh,label,course==2)
			check(m.get_active_material(0)==level.paint,label+" Streckenlicht")
	if not reference.has(key):
		reference[key] = physics
	else:
		check(physics==reference[key],key+" Originalgeometrie, Kontakte und Fahrwege")

# A stationary craft viewed from behind. Only wind_time drives its
# propeller, and returning to the same simulation time restores it.
func rotor(game: Drive) -> void:
	game.choose(2)
	game.level.hide()
	game.hud.hide()
	game.trails.hide()
	game.car.hide()
	var craft := game.level.actors[25].get_child(0).duplicate() as MeshInstance3D
	game.add_child(craft)
	craft.reset_physics_interpolation()
	game.camera.position = Vector3(1,3,7)
	game.camera.look_at(Vector3(0,1.8,0))
	game.camera.reset_physics_interpolation()
	var paint := game.level.paint
	paint.set_shader_parameter("elevation",Vector2(1,0))
	paint.set_shader_parameter("cutaway",false)
	paint.set_shader_parameter("night",false)
	var images := []
	for tick: float in [0.0,0.04,0.0]:
		paint.set_shader_parameter("wind_time",tick)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		images.append(root.get_texture().get_image().get_data())
	check(images[0]!=images[1] and images[0]==images[2],"Lüfter folgt der Simulationszeit")
	craft.free()

func run() -> void:
	for mode: String in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://traffic-models-start.cfg")
		var game := Drive.new()
		game.race.save_path = "user://traffic-models.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		for mirror: bool in [false,true]:
			for i in 7:
				game.race.config.set_value("night",str(i),mirror)
				check(game.choose(i,mirror),"Strecke "+str(i))
				inspect(game,i,mirror,mode=="eigen")
		if mode=="eigen" and DisplayServer.get_name()!="headless":
			await rotor(game)
		game.queue_free()
		await process_frame
	if DisplayServer.get_name()!="headless":
		await create_timer(0.55).timeout
	print("Streckenfahrzeuge | Fehler ",failures)
	quit(1 if failures else 0)
