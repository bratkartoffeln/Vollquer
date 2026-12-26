extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Effects = preload("../race/arcade_fx.gd")
const Bank = preload("../tracks/tyre_bank.gd")
const Level = preload("../tracks/level.gd")
var drive: Drive

func loops(bank: Bank) -> void:
	var starts := [21680,11587,7175,9471,3728,5561,5561]
	var ends := [57373,29171,13374,16894,10752,37787,37787]
	for i in 7:
		var s := bank.samples[i]
		check(s.loop_begin==starts[i] and s.loop_end==ends[i],"Schleife %d" % i)
		check(s.loop_mode==(AudioStreamWAV.LOOP_PINGPONG if i>=4 else AudioStreamWAV.LOOP_FORWARD),"Richtung %d" % i)
		check(s.data.size()>=ends[i] and s.format==AudioStreamWAV.FORMAT_8_BITS,"PCM %d" % i)
	if not Level.native():
		var raw := FileAccess.get_file_as_bytes(Level.path(0).get_base_dir().path_join("tyres.vqa"))
		check(not bank.decode(raw.slice(0,-1)),"Verkürzte Bank")
		raw.encode_u32(132,65537)
		check(not bank.decode(raw),"Ungültiges Schleifenende")

func voices(fx: Effects) -> void:
	# Observed in the Windows version, Tokyo Bullet, Monster, time trial.
	fx.road_contact(0,15.128261,true)
	check(roundi(fx.rolling[0].pitch_scale*22050)==17896 and roundi(fx.rolling[0].volume_linear*65536)==2478,"Anfahren")
	check(fx.squeal.playing and roundi(fx.squeal.pitch_scale*22050)==11512,"Erster Ton")
	fx.road_contact(0,16,true,1.0/120)
	check(roundi(fx.squeal.pitch_scale*22050)==11512,"Erster Ton bei hoher Bildrate")
	fx.road_contact(0,113.253156,true)
	check(roundi(fx.squeal.pitch_scale*22050)==12831,"Fortsetzung")
	fx.road_contact(0,136.11,false)
	check(not fx.squeal.playing,"Haftung")
	fx.road_contact(0,176.80447,true)
	check(roundi(fx.squeal.pitch_scale*22050)==27680,"Vollbremsung")
	fx.road_contact(0,130.199846,true)
	check(roundi(fx.squeal.pitch_scale*22050)==13254,"Bremsverlauf")
	fx.road_contact(1,100,true)
	check(fx.squeal.stream==fx.bank.samples[3] and is_equal_approx(fx.squeal.volume_linear,0.5),"Schotter")
	check(fx.rolling[0].volume_linear<0.001 and is_equal_approx(fx.rolling[1].volume_linear,0.375),"Rollkanal")
	for code in [2,3,6,7,8]:
		fx.road_contact(code,120,true)
		check(not fx.squeal.playing,"Stummer Belag %d" % code)
	fx.road_contact(9,80,true)
	check(fx.squeal.playing and fx.squeal.stream==fx.bank.samples[6],"Schnee")
	fx.muted = true
	fx.road_contact(1,100,true)
	check(not fx.squeal.playing and fx.rolling[1].volume_linear<0.001,"Pause")
	fx.muted = false
	fx.road_contact(0,100,true)
	fx.road_contact(-1,100,true)
	check(not fx.squeal.playing and fx.rolling[0].volume_linear<0.001,"Flug")

func slip() -> void:
	var car := drive.car
	car.rear_surface = 0
	car.update_skid(0,12,4.96,false,false)
	check(not car.skidding,"Unter 22,5 Grad")
	car.update_skid(0,12,4.98,false,false)
	check(car.skidding,"Über 22,5 Grad")
	car.update_skid(0,-12,0,false,false)
	check(not car.skidding,"Rückwärtsrollen")
	for spinning in [false,true]:
		car.update_skid(0,10,0,spinning,not spinning)
		for n in (30 if spinning else 10):
			check(car.skidding,"Schlupftakt %d" % n)
			car.update_skid(1.0/72,10,0,false,false)
		check(not car.skidding,"Ende der Spur")

func mixer(fx: Effects) -> void:
	var index := AudioServer.bus_count
	AudioServer.add_bus()
	AudioServer.set_bus_name(index,"TyreTest")
	var capture_pcm := AudioEffectCapture.new()
	AudioServer.add_bus_effect(index,capture_pcm)
	AudioServer.set_bus_mute(index,true)
	for voice in [fx.rolling[1],fx.squeal]:
		voice.bus = "TyreTest"
		fx.road_contact(1,100,true)
		OS.delay_msec(150)
		var frames := capture_pcm.get_buffer(capture_pcm.get_frames_available())
		var peak := 0.0
		for point in frames:
			peak = maxf(peak,point.length())
		print("Reifenton | ",frames.size()," Samples, Spitze ",peak)
		check(peak>0.001,"Hörbares Signal")
		voice.bus = "Master"
		fx.road_contact(-1,0,false)
		OS.delay_msec(60)
		capture_pcm.clear_buffer()
	AudioServer.remove_bus(index)

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	var fx := drive.fx
	if not fx:
		fx = Effects.new()
		root.add_child(fx)
		fx.road_sounds(Level.path(0).get_base_dir())
	if not fx.bank or fx.bank.samples.size()!=7:
		printerr("Reifeninstrumente fehlen")
		quit(1)
		return
	loops(fx.bank)
	voices(fx)
	if drive.fx:
		mixer(fx)
	slip()
	for track in [0,6]:
		drive.choose(track)
		drive.spawn(3+6)
		for i in 30:
			await physics_frame
		pedals(1,0,0)
		for i in 60:
			await physics_frame
		await process_frame
		var code := 1 if track==0 else 0
		check(drive.car.rear_surface==code and drive.car.skidding,"Anfahren auf Strecke %d" % track)
		if drive.fx:
			check(fx.rolling[code].playing and fx.rolling[code].volume_linear>0.01 and fx.squeal.playing,"Fahrgeräusch")
		pedals(0,0,0)
		for i in 65:
			await physics_frame
		check(not drive.car.skidding,"Rollen")
		pedals(0,1,0)
		for i in 12:
			await physics_frame
		check(drive.car.skidding,"Bremsen")
		pedals(0,0,0)
	if not drive.fx:
		fx.queue_free()
	drive.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("Reifen | Fehler ",failures)
	quit(1 if failures else 0)
