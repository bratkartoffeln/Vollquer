extends "res://tests/erfurt.gd"

# Check both directions across all mesh owners, including the long
# stretches that are outside the streaming radius at either portal.
func check_profiles() -> void:
	var city := world.city
	var grids := {}
	var count := 0
	for tube: Dictionary in city.tubes:
		if tube.title in ["Lobdeburgtunnel","Jagdbergtunnel"]:
			count += 1
		var line: PackedVector2Array = tube.line
		var length := 0.0
		for i in line.size()-1:
			length += line[i].distance_to(line[i+1])
		var offset := 0.0
		var worst := 0.0
		var gaps := 0
		for i in line.size()-1:
			var a := line[i]
			var b := line[i+1]
			var run := a.distance_to(b)
			var steps := ceili(run/2)
			for j in steps:
				var t := (j+0.5)/steps
				var p := a.lerp(b,t)
				var id := Vector2i((p/250).floor())
				if not grids.has(id):
					var data := city.read_cell(id)
					var mesh := World.Ground.Tunnels.new()
					mesh.build(data.get("tubes",[]),250)
					grids[id] = mesh.floor_mesh.grid
				var expected := lerpf(tube.levels.x,tube.levels.y,(offset+t*run)/length)
				var hit := World.Ground.Bridges.sample(grids[id],p-Vector2(id)*250,expected)
				if hit.x!=1:
					gaps += 1
				else:
					worst = maxf(worst,absf(hit.y-expected))
			offset += run
		print(tube.title," | ",length," m | Lücken ",gaps," | Höhenfehler ",worst)
		check(gaps==0 and worst<0.03,tube.title+" durchgehende Fahrbahn")
	check(count==4,"Beide Richtungen beider A4-Tunnel")

func drive_section(tube: Dictionary, exit_test: bool) -> void:
	var line: PackedVector2Array = tube.line
	var i := line.size()-1 if exit_test else line.size()/2
	var end := line[i]
	var dir := line[i-1].direction_to(end)
	var p := end-dir*20 if exit_test else line[i-1].lerp(end,0.5)
	var car := world.car
	world.set_process(false)
	world.set_physics_process(false)
	car.freeze = true
	var deadline := Time.get_ticks_msec()+15000
	while not world._stream(p):
		if world.failed or Time.get_ticks_msec()>deadline:
			check(false,"Ausfahrt laden")
			return
		OS.delay_msec(4)
	var section := world._section(p)
	world.driving.spawn(Vector3(p.x,section.x,p.y),atan2(-dir.x,-dir.y))
	world.camera.reset(car.rotation.y)
	car.freeze = false
	world.set_process(true)
	world.set_physics_process(true)
	pedals(1,0,0)
	var passed := false
	for tick in 550:
		await physics_frame
		var point := Vector2(car.position.x,car.position.z)
		var target := end if exit_test else p
		if (point-target).dot(dir)>8 and point.distance_to(target)<15 and car.contacts>=2:
			if not exit_test:
				var sec := world._section(point)
				check(absf(car.position.y-car.height-sec.x)<0.4,"Tunnelhöhe unter dem Gelände")
				check(world.street==tube.title,"Tunnelname unter dem Gelände")
			passed = true
			break
	pedals(0,0,0)
	print("Ausfahrt " if exit_test else "Mitte ",tube.title," ",p," ",car.position," ",car.contacts)
	check(passed and not world.driving.returning,tube.title+" befahren")

func check_portal_lane() -> void:
	var mesh := World.Ground.Tunnels.new()
	var tube := {"line":PackedVector2Array([Vector2(10,60),Vector2(70,60),Vector2(220,60)]),
			"width":7.0,"lanes":2,"levels":Vector2(0,2),"oneway":1,"title":"Test",
			"taper":Vector4(60,4.5,0,0)}
	mesh.build([tube],250)
	for x in [15,30,50,70,100]:
		var expected := 4.2+4.5*(1-smoothstep(15,60,x-10))
		for z in [-4.6,-4.0,0.0,expected-0.1,expected+0.1]:
			var p := Vector2(x,60+z)
			var inside: bool = z>=-4.2 and z<=expected
			var floor_hit := World.Ground.Bridges.sample(mesh.floor_mesh.grid,p,INF)
			check((floor_hit.x==1)==inside,"Tunnelboden "+str(p))
			check((mesh.section(p).z<0)==inside,"Tunnelwand "+str(p))

func run() -> void:
	check_portal_lane()
	change_scene_to_file("res://scenes/start.tscn")
	await scene_changed
	scene = current_scene
	key(KEY_0)
	await scene_changed
	world = current_scene
	if not await wait_for_ground():
		return
	check_profiles()
	for code in [KEY_J,KEY_K]:
		press(code)
		if not await wait_for_ground():
			return
		var car := world.car
		check(world.street=="A 4" and car.contacts==4,"Start vor dem Portal")
		pedals(1,0,0)
		var entered := false
		for i in 900:
			await physics_frame
			var p := Vector2(car.position.x,car.position.z)
			var s := world._section(p)
			if s.y>30 and s.z<0:
				check(absf(car.position.y-car.height-s.x)<0.4 and car.contacts>=3,"Radkontakt im Tunnel")
				check(world.camera.position.y<s.x+6.3,"Kamera unter der Decke")
				check(world.surface=="Asphalt" and world.driving.returning==null,"Asphalt unter dem Berg")
				entered = true
				break
		pedals(0,0,0)
		check(entered,"Portal durchfahren")
	for tube: Dictionary in world.city.tubes:
		if tube.title in ["Jagdbergtunnel","Lobdeburgtunnel"]:
			await drive_section(tube,false)
			await drive_section(tube,true)
	world.queue_free()
	await process_frame
	OS.delay_msec(300)
	await process_frame
	print("Tunnel | Fehler ",failures)
	quit(1 if failures else 0)
