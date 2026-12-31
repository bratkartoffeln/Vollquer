extends "res://tests/rival_inputs.gd"
## Run with --fixed-fps 120. Read the original samples
## from the tests so that the report contains no second set of targets.
## Pass -- varianten to compare the same starts in Classic and Eigen.
## Pass -- raster for the separate grid probe in Canada and Japan.

var baseline := {}
var pairs := 0
var identical := 0
var max_distance := 0.0
var largest := ""

func compare_tick(field: Field, track: int, mode: String, variant: String) -> void:
	var key := "%s/%d/%d" % [mode,track,field.physics_ticks]
	var state := [field.decision_slot,field.models.duplicate(),field.bodies[0].pose.origin]
	for i in range(1,6):
		var driver := field.effects[i].driver
		state.append([field.cars[i].position,field.speed[i],driver.steering,driver.throttle,
				driver.brake,driver.turbo.active,driver.stuck])
	if variant=="classic":
		baseline[key] = state
	else:
		check(baseline.has(key),"Vergleichspunkt "+key)
		if not baseline.has(key):
			return
		var reference: Array = baseline[key]
		check(reference[0]==state[0] and reference[1]==state[1],"Fahrer und Modelle "+key)
		pairs += 1
		if reference==state:
			identical += 1
		for i in range(1,6):
			var delta: Vector3 = reference[2+i][0]-state[2+i][0]
			var distance := Vector2(delta.x,delta.z).length()
			if distance>max_distance:
				max_distance = distance
				largest = "%s Platz %d" % [key,i]
		baseline.erase(key)

func rows(path: String, method: String) -> Array:
	var source := FileAccess.get_file_as_string("res://tests/"+path+".gd")
	var body := source.replace("\r\n","\n").get_slice("func "+method+"(",1)
	var start := body.find("[\n")
	var stop := body.find("]]",start)
	if start>=0 and stop>start:
		var data = JSON.parse_string(body.substr(start,stop-start+2))
		if data is Array:
			return data
	return []

func sample(field: Field, r: Array, mask := 0) -> Driver:
	var driver := super.sample(field,r,mask)
	if not field.course.reflected:
		print("Befehl ",driver.track," / Tor ",r[1]," / Modell ",driver.motor.slot,
				" / Gas ",roundi(driver.throttle*100)-r[11]," / Lenkung ",absf(driver.steering-r[12]))
	return driver

func starts(drive: Drive, mode: String, compare := false, grid_probe := false) -> void:
	var lights := rows("rival_clock","loaded_starts")
	var impacts := rows("impulses","grid_hits")
	var passes := {}
	for row: Array in rows("rival_clock","passing"):
		passes[int(row[0])] = row
	if lights.size()!=7 or impacts.size()!=7 or passes.size()!=3:
		check(false,"Unvollständige Messreihen für Start, Kontakt oder Ausweichen")
		return
	var race := drive.race
	race.mode = race.SINGLE
	race.slot = 0
	race.skill = 2
	for track in 7:
		if grid_probe and track not in [0,6]:
			continue
		var light: Array = lights[track]
		var hit: Array = impacts[track]
		var turn: Array = passes.get(track,[])
		check(hit[0]==track and hit.slice(1,5)==light.slice(0,4),"Startzeiten")
		race.track = track
		seed(2601+track)
		drive.set_physics_process(false)
		if mode=="recorded":
			recorded_start(race,light[0])
			for i in range(1,4):
				race.step((light[i]-light[i-1])*0.001)
		else:
			race.start()
			if grid_probe and drive.variants.active=="eigen":
				# Use the original tyre grid only. Retain the Eigen course,
				# collisions, driver code and all regular countdown steps.
				var grid = load("res://geometry/"+Field.Level.FILES[track]+"_surface.res")
				check(grid!=null and grid!=drive.level.surface_grid,"Originales Raster für die Gegenprobe")
				drive.car.flight.grid = grid
				for i in range(1,6):
					race.field.effects[i].flight.grid = grid
			if mode=="phase":
				# Offset both counters by whole decisions. The number of
				# physical grid movements and the countdown stay unchanged.
				var offset := 2*posmod(int(light[4])-3,6)
				race.field.grid_steps = offset
				race.field.grid_delay = -offset*Field.STEP
		drive.set_physics_process(true)
		for frame in 800:
			if race.state==race.RUNNING:
				break
			await physics_frame
		check(race.state==race.RUNNING,"Grün")
		var field := race.field
		if mode=="switch":
			# Only change the next command after release, never the pose.
			field.decision_slot = int(light[4])
		if mode!="recorded":
			var movements := field.grid_steps+roundi(field.grid_delay/Field.STEP)
			check(movements==400 and field.physics_ticks==0,"Volle Ampel")
		if mode!="full":
			check(field.decision_slot==light[4],"Erster Fahrer nach Grün")
		var clock_tick := field.physics_ticks+floori((field.time_left+light[6]*0.001)/Field.STEP+1e-8)
		var nitro := []
		for i in range(1,6):
			var driver := field.effects[i].driver
			if driver.turbo.active:
				nitro.append(i)
			if compare and ((track==0 and i==4) or (track==6 and i==5)):
				var preference := field.course.preferences[field.models[i]]
				print("  Platz ",i," / Lenkung ",driver.steering," / Nitrogrenze ±",3+5*preference,
						" / Sicht ",driver.sight," / Kurve ",driver.curve," / Grenze ",1.07+0.13*preference)
		if compare:
			max_distance = 0.0
			largest = ""
			print("  Gerundete Straße ",field.course.rounded_roads," / Schritt bei Grün ",field.physics_ticks)
		print("Start ",track," / ",mode," / Modelle ",field.models,
				" / nächster Fahrer ",field.decision_slot," / Schritt zur Messzeit ",clock_tick," / Nitro ",nitro)
		var prev := field.physics_ticks
		if compare:
			compare_tick(field,track,mode,drive.variants.active)
		var last := int(turn[5] if turn else hit[5])
		for frame in 240:
			await physics_frame
			var tick := field.physics_ticks
			if tick==prev:
				continue
			check(tick==prev+1,"Fortlaufender Bewegungsschritt")
			prev = tick
			if compare:
				compare_tick(field,track,mode,drive.variants.active)
			if tick==clock_tick or tick==light[7]:
				var pos := field.cars[2].position
				print("  Anfahrt ",tick," / mm ",1000*Vector2(pos.x,pos.z).distance_to(Vector2(light[8],light[9])))
			if tick==hit[5]:
				for i in 2:
					var pos := field.bodies[2*i].pose.origin
					var target := Vector2(hit[6+2*i],hit[7+2*i])
					print("  Kontakt ",tick," / Platz ",2*i," / mm ",1000*Vector2(pos.x,pos.z).distance_to(target))
			if turn and tick==turn[5]:
				var pos := field.cars[turn[6]].position
				var steering := field.effects[turn[6]].driver.steering
				print("  Ausweichen ",tick," / mm ",1000*Vector2(pos.x,pos.z).distance_to(Vector2(turn[7],turn[8])),
						" / Lenkung ",absf(steering-turn[9]))
			if tick>=last:
				break
		check(prev==last,"Letzter Messschritt")
		if compare and drive.variants.active=="eigen":
			print("  Größter XZ-Abstand zu Classic mm ",1000*max_distance," / ",largest)

func run() -> void:
	var grid_probe := OS.get_cmdline_user_args().has("raster")
	if grid_probe or OS.get_cmdline_user_args().has("varianten"):
		for variant in ["classic","eigen"]:
			var cfg := ConfigFile.new()
			cfg.set_value("start","variant",variant)
			check(cfg.save("user://abgleich336-start.cfg")==OK,"Testprofil")
			var game := Drive.new()
			game.race.save_path = "user://abgleich336.cfg"
			root.add_child(game)
			check(game.variants.active==variant and Engine.physics_ticks_per_second==120,"Variante bei 120 Hz")
			print("Variante ",game.variants.active," / Tempo ",game.fleet.rules.rival_speed)
			if grid_probe:
				await starts(game,"full",true,true)
			else:
				for mode in ["recorded","full"]:
					await starts(game,mode,true)
			print("Offene Vergleiche ",baseline.size())
			game.queue_free()
			await process_frame
		check(baseline.is_empty(),"Vollständiger Abgleich")
		print("Vergleiche ",pairs," / identische Stichproben ",identical)
		print("Varianten | Fehler ",failures)
		quit(int(failures!=0))
		return
	var drive := Drive.new()
	root.add_child(drive)
	check(drive.variants.active=="classic" and Engine.physics_ticks_per_second==120,"Classic bei 120 Hz")
	for mode in ["recorded","full","switch","phase"]:
		await starts(drive,mode)
	drive.queue_free()
	await process_frame
	super.run()
