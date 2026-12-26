extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Race = preload("../tracks/competition.gd")
const Voice = preload("../tracks/engine_voice.gd")
const Fleet = preload("../tracks/fleet.gd")
const Level = preload("../tracks/level.gd")
const STEP := 1.0/36
var drive: Drive

func instruments(fleet: Fleet) -> void:
	for i in 11:
		check(Fleet.valid_curve(fleet.engine_curves[i]),"Profil %d" % i)
		for j in 2:
			var sample := fleet.sounds[2*i+j]
			check(sample.mix_rate==22050 and sample.format==AudioStreamWAV.FORMAT_8_BITS,"PCM %d" % i)
			check(sample.loop_mode==AudioStreamWAV.LOOP_FORWARD and sample.loop_begin==0,"Schleife %d" % i)
			var end := sample.data.size()-(1 if i in [2,3,5,6,8] else 0)
			check(sample.loop_end==end,"Ende %d" % i)
	if not Level.native():
		var raw := FileAccess.get_file_as_bytes(Level.path(0).get_base_dir().path_join("motors.vqa"))
		check(not fleet.decode_motors(raw.slice(0,-1)),"Fehlendes Sampleende")
		raw[205] = 128
		check(not fleet.decode_motors(raw),"Fehlerhaftes Profil")

func compare(fleet: Fleet) -> void:
	var motor := fleet.handling
	motor.slot = 6
	motor.select_class(2)
	motor.reset()
	for tick in 4:
		motor.rev(STEP,0,1,true,false)
		if tick==1:
			check(absf(motor.dial-29.0625)<0.0001,"Zeiger nach zwei Schritten")
	check(absf(motor.engine_load-51.774691)<0.0001,"Gas vor Grün")
	var profile := fleet.engine_curves[6]
	check(Voice.mix(profile,motor.engine_load,1)==Vector4i(66800,42250,32600,45500),"Startton")
	# Timestamped Windows measurements with Monster on Tokyo Bullet.
	for data in [[73.133,1,36.96,Vector4i(56000,65000,22400,14950)],
			[136.1001,1,68.64,Vector4i(78800,8450,44000,65000)],
			[150.7779,2,55.808824,Vector4i(69800,34450,35000,53300)],
			[-45.6598,0,37.4,Vector4i(56600,65000,23000,16900)]]:
		motor.gear = maxi(1,data[1])
		motor.rev(STEP,data[0]/3.6,0,false,false,data[1]==0)
		check(absf(motor.engine_load-data[2])<0.00001,"Drehzahl bei %s" % data[0])
		check(Voice.mix(profile,motor.engine_load,1)==data[3],"Kanäle bei %s" % data[0])
	motor.rev(STEP,0,1,false,true)
	check(is_equal_approx(motor.engine_load,100.0/6),"Durchdrehende Räder")
	motor.rev(STEP,20,1,true,false)
	check(is_equal_approx(motor.engine_load,30.55555556),"Motor in der Luft")
	var distance := Voice.distance_gain(Vector3(5.4,2,0))
	check(absi(Voice.mix(fleet.engine_curves[9],0,distance).y-60840)<=1,"Startabstand")
	check(Voice.distance_gain(Vector3(0,0,85))==0,"Hörweite")

func sound_check(paused := false) -> void:
	var index := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index,"MotorTest")
	var pcm := AudioEffectCapture.new()
	AudioServer.add_bus_effect(index,pcm)
	AudioServer.set_bus_mute(index,true)
	for i in 6:
		var pair := drive.fx.motors[i]
		check(pair.channels.size()==2,"Kanäle %d" % i)
		for voice in pair.channels:
			check(voice.stream_paused==paused,"Pausenzustand %d" % i)
			if not paused:
				check(voice.playing,"Motor läuft %d" % i)
			voice.bus = "MotorTest"
		OS.delay_msec(60)
		pcm.clear_buffer()
		OS.delay_msec(110)
		var frames := pcm.get_buffer(pcm.get_frames_available())
		var peak := 0.0
		for point in frames:
			peak = maxf(peak,point.length())
		print("Motor ",i," | Spitze ",peak)
		if paused:
			check(peak<0.0001,"Motor in Pause stumm %d" % i)
		else:
			check(peak>0.0001,"Motor hörbar %d" % i)
		for voice in pair.channels:
			voice.bus = "Master"
	AudioServer.remove_bus(index)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	if drive.fleet.engine_curves.size()!=11 or drive.fleet.sounds.size()!=22:
		printerr("Motorimporte fehlen")
		quit(1)
		return
	instruments(drive.fleet)
	compare(drive.fleet)
	var race := drive.race
	race.track = 0
	race.slot = 0
	race.skill = 2
	race.mode = Race.SINGLE
	race.start()
	pedals(1,0,0)
	for i in 135:
		await physics_frame
	await process_frame
	await process_frame
	check(race.state==Race.GRID and drive.car.freeze and drive.car.handling.dial>266,"Hochdrehen am Start")
	check(drive.hud.panel.rpm>0.98,"Zeiger")
	if drive.fx:
		check(drive.fx.motors.size()==6,"Sechs Motoren")
		sound_check()
		capture("motor-grid")
	race.input_key(KEY_ESCAPE)
	await process_frame
	await process_frame
	if drive.fx:
		sound_check(true)
	race.input_key(KEY_ENTER)
	for i in 630:
		await physics_frame
	await process_frame
	await process_frame
	check(race.state==Race.RUNNING and drive.car.handling.engine_load>10,"Rennen")
	for i in range(1,6):
		check(race.field.effects[i].driver.motor.engine_load>10,"Gegner %d" % i)
	if drive.fx:
		sound_check()
		capture("motor-race")
		drive.fx.mix_motors(drive.car,race.field,true)
		var player := drive.fx.motors[0]
		check(player.settings.y==0 and player.settings.w==0,"Rückkehr")
	pedals(0,0,0)
	race.mode = Race.TRIAL
	race.start()
	await process_frame
	await process_frame
	if drive.fx:
		check(drive.fx.motors.size()==1,"Nur Spieler im Zeitrennen")
	drive.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("Motoren | Fehler ",failures)
	quit(1 if failures else 0)
