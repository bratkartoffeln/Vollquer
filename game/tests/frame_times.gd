extends SceneTree
## Run with a graphics device, --disable-vsync and without --fixed-fps.
## Optional user arguments: zero-based course index, tag/nacht, seconds, classic/eigen, --cup.
const Drive = preload("../tracks/drive.gd")
const Frame = preload("../race/input_frame.gd")
var game: Drive
var tick := 0
var cup := false

func _initialize() -> void:
	call_deferred("run")

func steer() -> void:
	if game.race.state!=game.race.RUNNING:
		return
	if tick%4==0:
		var input := Frame.new(tick,0)
		game._follow_route(input)
		if tick<84:
			input.gas = 1
		game.preferences.remote = PackedByteArray([roundi(input.gas*255),roundi(input.brake*255),
				127+roundi(127*input.steer),2 if tick<10 else 0,1])
	tick += 1

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--cup" in args:
		cup = true
		args.remove_at(args.find("--cup"))
	var track := int(args[0]) if args.size()>0 else -1
	var duration := float(args[2]) if args.size()>2 else 0.0
	if args.size()>4 or (args.size()>3 and args[3] not in ["classic","eigen"]) or (args.size()>0 and (not args[0].is_valid_int() or track<0 or track>=Drive.Level.course_count())) \
			or (args.size()>1 and args[1] not in ["tag","nacht"]) or (args.size()>2 and (not is_finite(duration) or duration<=0)):
		printerr("Aufruf mit -- [Strecke 0–7] [tag|nacht] [Sekunden] [classic|eigen] [--cup]")
		quit(1)
		return
	if DisplayServer.get_name()=="headless" or not Drive.Level.native():
		printerr("Bildzeiten benötigen eine Grafikausgabe und die lokale Spielversion.")
		quit(1)
		return
	root.unfocusable = true
	var cfg := ConfigFile.new()
	var variant := args[3] if args.size()>3 else "eigen"
	if variant=="classic" and "nacht" in args:
		printerr("Nachtfahrten gibt es nur in Eigen.")
		quit(1)
		return
	cfg.set_value("start","variant",variant)
	cfg.save("user://frame-times-start.cfg")
	game = Drive.new()
	game.race.save_path = "user://frame-times.cfg"
	root.add_child(game)
	game.preferences.values.resolution = 3
	physics_frame.connect(steer)
	print(ProjectSettings.get_setting("application/config/version")," ",variant," ",root.size," ",RenderingServer.get_video_adapter_name())
	var success := true
	for i in Drive.Level.course_count():
		if not success or (track>=0 and track!=i):
			continue
		for mode in ["tag","nacht"]:
			if (variant=="classic" and mode=="nacht") or (args.size()>1 and args[1]!=mode):
				continue
			var seconds := duration if duration>0 else (16.0 if i==4 else 6.0)
			success = await measure(i,mode,seconds)
			if not success:
				printerr("Testfahrt abgebrochen auf Strecke ",i," (",mode,")")
				break
	physics_frame.disconnect(steer)
	game._release_course()
	game.queue_free()
	# Let pending audio and rendering work drain after the last sample.
	await create_timer(0.35).timeout
	quit(0 if success else 1)

func measure(course: int, mode: String, seconds: float) -> bool:
	tick = 0
	var race := game.race
	race.track = course
	race.skill = 2
	race.slot = 1
	race.mode = race.CUP if cup else race.SINGLE
	if cup:
		race.reset_series()
		race.cup_round = race.CUP_TRACKS[race.skill].find(course)
	race.config.set_value("night",str(course),mode=="nacht")
	var before := Time.get_ticks_usec()
	race.start()
	print("Rennstart %.1f ms | statischer Speicher %.1f MiB" % [(Time.get_ticks_usec()-before)*.001,OS.get_static_memory_usage()/1048576.0])
	if race.state!=race.GRID or race.field.cars.size()!=6:
		return false
	if game.variants.active=="eigen" and (not game.rear_lights or game.rear_lights.night!=(mode=="nacht")):
		return false
	game.parade_distance = race.field.progress[0]
	var times := PackedFloat64Array()
	var peak_calls := 0
	var worst_at := 0.0
	var worst := 0.0
	var avalanche_peak := 0.0
	var over_budget := 0
	var slow := 0
	var total := 0.0
	var last := Time.get_ticks_usec()
	while race.state==race.GRID or race.time<seconds:
		await process_frame
		var now := Time.get_ticks_usec()
		var ms := (now-last)*0.001
		last = now
		if race.state==race.GRID:
			continue
		if race.state!=race.RUNNING:
			return false
		if game.avalanche and game.avalanche.visible_clumps>0:
			avalanche_peak = maxf(avalanche_peak,ms)
		if ms>worst:
			worst = ms
			worst_at = race.time
		peak_calls = maxi(peak_calls,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		times.append(ms)
		total += ms
		over_budget += int(ms>1000.0/60)
		slow += int(ms>1000.0/30)
	times.sort()
	if avalanche_peak>0:
		print("Lawine im Bild | Max %.2f ms" % avalanche_peak)
	var n := times.size()
	print("%s %s %.1f s | %d Bilder | %.1f FPS | P95 %.2f ms | P99 %.2f ms | Max %.2f ms bei %.2f s | Draw Calls max %d | >16.7 ms %d | >33.3 ms %d" %
			[Drive.Level.FILES[course],mode,race.time,n,1000*n/total,times[ceili(n*0.95)-1],
			times[ceili(n*0.99)-1],worst,worst_at,peak_calls,over_budget,slow])
	return true
