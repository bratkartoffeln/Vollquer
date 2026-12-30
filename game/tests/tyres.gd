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
	check(not fx.rolling[0].playing and not fx.rolling[1].playing,"Keine Rollschleifen im Stand")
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
	check(not fx.rolling[0].playing and fx.rolling[1].playing,"Nur Schotter nach Belagwechsel")
	check(fx.squeal.stream==fx.bank.samples[3] and is_equal_approx(fx.squeal.volume_linear,0.5),"Schotter")
	check(fx.rolling[0].volume_linear<0.001 and is_equal_approx(fx.rolling[1].volume_linear,0.375),"Rollkanal")
	var unique := {}
	for code in [2,3,4,5,6,9]:
		fx.road_contact(code,100,false)
		check(fx.terrain.playing and fx.terrain.volume_linear>0,"Rollgeräusch %d" % code)
		check(fx.rolling[1].volume_linear<0.001,"Kein Schotter auf %d" % code)
		var clip := fx.terrain.stream as AudioStreamWAV
		if clip:
			unique[hash(clip.data)] = true
			check(clip.loop_end==66150 and clip.loop_mode==AudioStreamWAV.LOOP_FORWARD,"Nahtlose Schleife")
		fx.road_contact(code,120,true)
		check(fx.squeal.playing==(code!=6),"Rutschgeräusch %d" % code)
	check(unique.size()==6,"Sechs verschiedene Rollgeräusche")
	fx.road_contact(7,100,true)
	check(fx.squeal.stream==fx.bank.samples[2] and fx.rolling[0].volume_linear>0,"Fester Untergrund")
	for code in [6,8]:
		fx.road_contact(code,120,true)
		check(not fx.squeal.playing,"Stummer Belag %d" % code)
	fx.road_contact(9,80,true)
	check(fx.squeal.playing and fx.squeal.stream==fx.textures[9],"Eis")
	fx.muted = true
	fx.road_contact(1,100,true)
	check(not fx.squeal.playing and fx.rolling[1].volume_linear<0.001,"Pause")
	fx.muted = false
	fx.road_contact(0,100,true)
	fx.road_contact(-1,100,true)
	check(not fx.rolling[0].playing and not fx.rolling[1].playing,"Kein Rollkanal im Flug")
	check(not fx.squeal.playing and fx.rolling[0].volume_linear<0.001,"Flug")

func rivals(fx: Effects) -> void:
	var field := Effects.Field.new()
	field.setup(drive.level,drive.fleet,0,false,2)
	fx.motor(drive.fleet,0)
	fx.rivals(drive.fleet,field)
	for i in range(1,6):
		field.cars[i].position = drive.car.position+Vector3.RIGHT*[0,0,42.1875,85,5,10][i]
		field.bodies[i].velocity = Vector3.FORWARD*20
		field.effects[i].flight.codes[0] = 12
		field.effects[i].slip_time = 0.1
	field.effects[4].airtime = 1
	field.effects[5].flat = 1
	fx.mix_motors(drive.car,field,false)
	var far := fx.motors[3]
	check(far.channels.all(func(channel): return not channel.playing),"Ferne Motoren belegen keinen Kanal")
	check(fx.skids[1].playing and fx.skids[2].playing,"Zwei rutschende Gegner")
	check(is_equal_approx(fx.skids[1].volume_linear*0.5,fx.skids[2].volume_linear),"Entfernung")
	check(not fx.skids[3].playing and not fx.skids[4].playing and not fx.skids[5].playing,"Ferne, Flug und platt")
	fx.mix_motors(drive.car,field,false,1.0/36,3)
	check(far.channels.all(func(channel): return channel.playing) and far.settings==
			Effects.Voice.mix(far.curve,field.effects[3].driver.motor.engine_load,1),"Sofort hörbar mit aktueller Drehzahl")
	check(fx.motors[1].channels.all(func(channel): return not channel.playing),"Bisherige Motoren außer Reichweite")
	check(fx.skids[3].playing and not fx.skids[1].playing and fx.terrain.stream==fx.textures[2],"Zielkamera")
	var sensor := field.effects[3].flight
	sensor.touchdown(0,20)
	for step in range(1,40):
		sensor.bounce(0.001,Drive.STEP)
		fx.mix_motors(drive.car,field,false,Drive.STEP,3)
		var grounded := step>=39
		check(fx.terrain.playing==grounded and fx.skids[3].playing==grounded,
				"Reifenton beim Rückprall in der Zielkamera, Schritt %d" % step)
	fx.muted = true
	check(not fx.skids[3].playing and not fx.terrain.playing,"Alle Reifen stumm")
	fx.muted = false
	# Only the shared mix projects rivals relative to the second human.
	field.first_cpu = 2
	field.duel_car = Drive.Car.new()
	field.duel_car.position = field.cars[3].position
	fx.mix_motors(drive.car,field,false)
	check(far.channels.all(func(channel): return channel.playing),"Motor am zweiten Hörer")
	field.duel_car.position = drive.car.position
	fx.mix_motors(drive.car,field,false)
	check(far.channels.all(func(channel): return not channel.playing),"Motor außerhalb beider Hörbereiche")
	field.duel_car.free()
	fx.motor(drive.fleet,0)
	check(fx.skids.size()==1,"Zeitrennen")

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
	for id in [0,1,2,3,4,5,6,9]:
		var code := maxi(id,1)
		var voice := fx.terrain if id>1 else (fx.squeal if id else fx.rolling[1])
		voice.bus = "TyreTest"
		fx.road_contact(code,100,true)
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

# Replay the same moving car before, during and after a short hop.
# Its extended suspension rays still hit the road throughout.
func short_hop(fx: Effects, code: int) -> void:
	var car := drive.car
	var sensor := car.flight
	var start := sensor.lift_from
	var y := sensor.hill_y
	check(car.contacts==4 and is_finite(sensor.hill_from),"Vier Messpunkte vor der Bodenwelle")
	for lift in [0.0,0.12,0.0]:
		sensor.lift_from = lift
		sensor.hill_y = sensor.hill_ground+lift
		fx.update(car,Drive.STEP)
		check((fx.rolling[code].volume_linear>0.01)==(lift==0),"Rollton bei Bodenabstand")
		check(fx.squeal.playing==(lift==0),"Reifenquietschen bei Bodenabstand")
	sensor.lift_from = start
	sensor.hill_y = y
	car.flight = Drive.Flight.new()
	car.flight.touchdown(0,20)
	for step in range(1,40):
		car.flight.bounce(0.001,Drive.STEP)
		fx.update(car,Drive.STEP)
		var grounded := step>=39
		check((fx.rolling[code].volume_linear>0.01)==grounded and fx.squeal.playing==grounded,
				"Reifenton beim Rückprall des Spielerwagens, Schritt %d" % step)
	car.flight = sensor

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
	rivals(fx)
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
		short_hop(fx,code)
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
