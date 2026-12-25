extends "res://tests/course.gd"
## Drive every directed T01 route using the playable scene, controls and wheel rays.
const Data = preload("../scripts/design_data.gd")
const Track = preload("../drive/kranbogen.gd")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
	scene = Start.new()
	scene.controls.path = "user://track-test.cfg"
	root.add_child(scene)
	await process_frame
	scene.controls.defaults()
	negative()
	for backwards: bool in [false,true]:
		for yard: bool in [false,true]:
			key(KEY_7 if backwards else KEY_6)
			for i in 12:
				await physics_frame
			await process_frame
			var track := scene.circuit.track
			check(track.reverse == backwards,"Richtungswahl")
			if not yard:
				graph(track)
				key(KEY_F9)
				await process_frame
				check(scene.circuit.debug.visible and scene.warning.text.contains("Asphalt"),"Debugmodus")
				key(KEY_F9)
				await process_frame
				if not backwards:
					capture("start")
			await drive(track,yard)
		await seam(scene.circuit.track)
	for code: Key in [KEY_F2,KEY_F3,KEY_TAB]:
		key(code)
		for i in 60:
			await physics_frame
		check(scene.car.contacts == 4 and scene.car.position.distance_to(scene.circuit.track.grid[0].origin) < 1,
			"Wagen-/Modellwechsel auf der Strecke")
	key(KEY_2)
	for i in 24:
		await physics_frame
	check(not scene.circuit and scene.car.wheels[0].get_collider().is_in_group("Gravel"),"Zurück auf das Prüfgelände")
	print("M03 | Fehler ",failures)
	quit(0 if failures == 0 else 1)

func negative() -> void:
	var data := scene.data
	var loader := Data.new()
	var cases := [
		{"cp_nodes":[2,6,10,12],"reset_nodes":[0,2,6,10,12]},
		{"merge_node":7},{"service_node":10},{"grid_lateral_m":[-1,1]},
		{"width_m":25},{"shortcut_width_m":8},{"grid_step_m":0},
		{"grid_x0":1},{"cp_nodes":[2,2,10,12]}]
	for changes: Dictionary in cases:
		var plan := data.track.duplicate(true)
		plan.merge(changes,true)
		check(not loader.load_documents(data.catalog,plan).is_empty() and loader.track.is_empty(),str(changes))
	var broken := data.track.duplicate(true)
	broken.shortcut[-1][0] += 1
	check(not Track.new().build(broken,false).is_empty(),"Ast ohne Rückkehr akzeptiert")
	broken = data.track.duplicate(true)
	broken.cp_nodes[1] = broken.split_node
	check(not Track.new().build(broken,false).is_empty(),"Tor in der Teilung akzeptiert")
	print("Negativfälle | ",cases.size()+2)

func length_of(line: PackedVector3Array) -> float:
	var length_m := 0.0
	for i in line.size()-1:
		length_m += line[i].distance_to(line[i+1])
	return length_m

func graph(track: Track) -> void:
	var service := length_of(track.route(false))
	var short_m := length_of(track.route(true))
	print("Linien | ",service," / ",short_m," m | Äste ",
		length_of(track.main.slice(track.split,track.merge+1))," / ",length_of(track.shortcut)," m")
	check(roundi(service) == 1064 and roundi(short_m) == 1003,"Rundenlängen")
	check(track.grid.size() == 8 and track.gates.size() == 4,"Startplätze und Tore")
	for i in track.grid.size():
		var slot := track.grid[i]
		var sign_x := -1 if track.reverse else 1
		check(slot.origin.is_equal_approx(Vector3(-12-8*floori(i/2.0),0,-3.1 if i%2 == 0 else 3.1)*sign_x)
			and -slot.basis.z.x*sign_x > 0.999,"Startplatz")
		for side: int in [-1,1]:
			for end: int in [-1,1]:
				var hit := scene.circuit.ground(slot*Vector3(side,0,2.4*end))
				check(not hit.is_empty() and hit.collider.is_in_group("Tarmac"),"Startfeld ohne Boden")
	for yard: bool in [false,true]:
		var line := track.route(yard)
		var prev := 0
		for gate in track.gates:
			var index := line.find(gate.origin)
			check(index > prev and (line[index+1]-line[index-1]).normalized().dot(-gate.basis.z)>0.99,"Torfolge oder Ausrichtung")
			prev = index
		check((line.find(track.frame(7).origin) >= 0) != yard,"Servicezuordnung")
		for p in line:
			check(not scene.circuit.ground(p).is_empty(),"Fehlender Boden "+str(p))
	# A ray through the centre of any triangle must never find the other material below it.
	for road: StaticBody3D in [scene.circuit.get_node("Tarmac"),scene.circuit.get_node("Gravel")]:
		var faces: PackedVector3Array = road.get_child(0).shape.get_faces()
		var space := root.world_3d.direct_space_state
		for i in range(0,faces.size(),3):
			var p := (faces[i]+faces[i+1]+faces[i+2])/3
			var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*5,p-Vector3.UP*5,1,[road.get_rid()])
			check(space.intersect_ray(ray).is_empty(),"Doppelte Fahrfläche")
	topology(track)

func topology(track: Track) -> void:
	# Internal edges must have one exact reversed partner. Only rail edges may be unpaired.
	var edges := {}
	var grade := 0.0
	for faces: PackedVector3Array in [track.asphalt,track.gravel]:
		for i in range(0,faces.size(),3):
			var normal := Plane(faces[i],faces[i+1],faces[i+2]).normal
			check(normal.y > 0.98,"Gedrehtes oder entartetes Dreieck")
			grade = maxf(grade,tan(normal.angle_to(Vector3.UP)))
			for j in 3:
				var a := faces[i+j]
				var b := faces[i+(j+1)%3]
				check(not edges.has([a,b]),"Doppelte gerichtete Kante")
				edges[[a,b]] = true
	check(grade <= 0.18,"Steigung")
	var boundary := {}
	for line in track.borders:
		for i in line.size()-1:
			var key := [line[i],line[i+1]]
			if not edges.has(key):
				key.reverse()
			check(edges.has(key) and not boundary.has(key),"Bande außerhalb des Randes")
			boundary[key] = true
	for pair: Array in edges:
		check(boundary.has(pair) != edges.has([pair[1],pair[0]]),"Offene Naht oder versperrte Ausfahrt")
	print("Netz | ",edges.size()/3," Dreiecke | ",boundary.size()," Randkanten | Steigung max ",grade*100," %")

func drive(track: Track, yard: bool) -> void:
	var line := track.route(yard)
	var car := scene.car
	var index := 0
	var worst := 0.0
	var gravel_ticks := 0
	var contacts := 4
	var gate_count := 0
	var ticks := 0
	var captured := false
	var debug_capture := false
	for tick in 13000:
		ticks = tick
		var speed := car.linear_velocity.length()
		var look := clampf(speed*0.68,6,13)
		var aim := index
		while aim < line.size()-1 and line[aim].distance_to(line[index]) < look:
			aim += 1
		var local := car.to_local(line[aim])
		var steer := clampf(atan2(local.x,-local.z)*1.3,-1,1)
		var desired := 15.0
		pedals(clampf((desired-speed)*0.45,0,1),clampf((speed-desired)*0.22,0,1),steer)
		await physics_frame
		for j in range(index+1,mini(index+8,line.size())):
			if car.position.distance_squared_to(line[j]) < car.position.distance_squared_to(line[index]):
				index = j
		if index > 0:
			worst = maxf(worst,car.position.distance_to(line[index]))
			contacts = mini(contacts,car.contacts)
		if car.wheels[0].is_colliding() and car.wheels[0].get_collider().is_in_group("Gravel"):
			gravel_ticks += 1
		if gate_count < 4:
			var gate := track.gates[gate_count]
			var relative := gate.inverse()*car.position
			if relative.z <= 0 and relative.z > -1 and absf(relative.x) < 6.5:
				gate_count += 1
			if not folder.is_empty() and not track.reverse and not yard and gate_count == 0 and relative.z < 12 and not debug_capture:
				debug_capture = true
				key(KEY_F9)
				await process_frame
				await process_frame
				check(scene.warning.text.contains("Tangente"),"Tangente im Bild")
				capture("tor")
				key(KEY_F9)
		if not folder.is_empty() and not track.reverse and not captured:
			var target := track.shortcut[47] if yard else track.frame(7).origin
			if car.position.distance_to(target) < (12 if yard else 15):
				captured = true
				await process_frame
				capture("weiche" if yard else "service")
		if index == line.size()-1 or worst > 6.5:
			break
	pedals(0,0,0)
	print("V01 | ", "zurück" if track.reverse else "vorwärts"," | ","Gießhof" if yard else "Service",
		" | Ticks ",ticks+1," | Index ",index," | Abstand max ",worst," m | Kontakt min ",contacts,
		" | Schotterticks VL ",gravel_ticks," | Tore ",gate_count)
	check(index == line.size()-1 and worst < 5 and contacts == 4 and gate_count == 4,"Streckenfahrt")
	check((gravel_ticks > 0) == yard,"Falscher Belag")

func seam(track: Track) -> void:
	# Flat join of the final and first Catmull-Rom segments. Offset every run.
	var car := scene.car
	var sign_x := -1 if track.reverse else 1
	var passes := 0
	var slowest := INF
	var fastest := 0.0
	for i in 50:
		var offset := lerpf(-4.5,4.5,i/49.0)
		var start := Vector3(-5*sign_x,car.height,offset)
		# Compensate for coasting loss over the 5 m approach, measure at crossing.
		car.reset_at(start,120.21/3.6,track.frame(0).basis.get_euler().y)
		var crossed := false
		var valid := true
		for j in 40:
			await physics_frame
			if absf(car.position.x) < 2:
				valid = valid and car.contacts == 4
				for wheel in car.wheels:
					valid = valid and wheel.is_colliding() and wheel.get_collider().is_in_group("Tarmac")
			if not crossed and car.position.x*sign_x >= 0:
				crossed = true
				var speed := car.linear_velocity.length()*3.6
				slowest = minf(speed,slowest)
				fastest = maxf(speed,fastest)
		if crossed and valid and car.position.x*sign_x > 3:
			passes += 1
	print("Naht | ",passes,"/50 | km/h ",slowest," bis ",fastest)
	check(passes == 50 and slowest > 119.95 and fastest < 120.05,"Naht bei 120 km/h")
