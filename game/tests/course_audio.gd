extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Effects = preload("../race/arcade_fx.gd")
const Bank = preload("../tracks/course_audio.gd")
const Level = preload("../tracks/level.gd")
const Turbo = preload("../tracks/turbo.gd")
var signals := 0

func count() -> void:
	signals += 1

func police(fx: Effects) -> void:
	fx.play_nitro(0,3,1)
	var first := fx.specials[0]
	var second := fx.sirens[0]
	var clip := fx.siren_clip
	check(first.playing and second.playing and first.stream==fx.nitro[3],"Beide Polizeistimmen")
	check(not clip.loop and clip.stream_count==2 and absf(clip.get_length()-1.4278)<0.001,"Genau eine Wiederholung")
	check(is_equal_approx(second.volume_linear,first.volume_linear*0.875),"Sirenenpegel")
	# Check the rendered signal. Setting pitch_scale on a playlist alone
	# leaves the two voices identical in Godot 4.8.
	var a := first.stream.instantiate_playback()
	var b := clip.instantiate_playback()
	a.start()
	b.start()
	var frames := int(AudioServer.get_mix_rate()*0.1)
	var primary := a.mix_audio(1,frames)
	var siren := b.mix_audio(1,frames)
	check(primary!=siren and fx.nitro[3].mix_rate==22000,"Abweichende Tonhöhe")
	b.start(0.9)
	var peak := 0.0
	for point in b.mix_audio(1,frames):
		peak = maxf(peak,absf(point.x))
	check(peak>0.01,"Zweiter Durchlauf hörbar")
	fx._nitro_gain(0,0.5)
	check(is_equal_approx(first.volume_linear+second.volume_linear,0.325),"Abstand beider Stimmen")
	fx.play_nitro(2,3,1,0.9)
	check(fx.sirens[2].playing and (fx.specials.size()<=2 or not fx.specials[2].playing),"Später Kamerawechsel")
	fx._stop_nitro(2)
	check(not fx.sirens[2].playing and second.playing,"Getrennte Sirenen")
	fx.play_nitro(2,3,1,1.5)
	check(not fx.sirens[2].playing,"Keine Sirene nach Ablauf")
	fx.muted = true
	check(not first.playing and not second.playing,"Beide Polizeistimmen stumm")
	fx.muted = false
	fx.play_nitro(0,5,1)
	check(first.playing and not second.playing and is_equal_approx(first.volume_linear,0.65),"Schulbus ohne Sirene")
	fx._stop_nitro(0)

func gauge(drive: Drive) -> void:
	var fx := drive.fx
	if not fx:
		fx = Effects.new()
		root.add_child(fx)
		if not Level.native():
			fx.import_sounds(Level.path(0).get_base_dir())
	var counter := 0
	for model in 11:
		drive.spawn(3+model)
		var systems := drive.car.systems
		var turbo := systems.classic_turbo
		if not drive.fx:
			turbo.charged.connect(fx.turbo_signal.bind(true))
			turbo.premature.connect(fx.turbo_signal.bind(false))
		turbo.charged.connect(count)
		fx.gauge.stream = null
		for i in 12:
			systems.power(false,true,90)
		check(fx.gauge.stream==null,"Kein Bereitschaftston beim Start")
		systems.power(true,true,90)
		for i in 180:
			systems.power(false,true,90)
		systems.power(true,true,90)
		check(fx.gauge.stream==null,"Unter 20 Prozent bleibt die Taste leise")
		for i in 280:
			systems.power(false,true,90)
		systems.power(true,true,90)
		check(fx.gauge.stream!=null and fx.gauge.stream==fx.hits.get("click"),"Zu frühe Zündung")
		check(is_equal_approx(fx.gauge.volume_linear,0.3125),"Klickpegel")
		for i in 640:
			systems.power(false,true,90)
		counter += 1
		check(signals==counter and systems.energy==100,"Ein Signal je Ladung")
		check(fx.gauge.stream!=null and fx.gauge.stream==fx.hits.get("ready"),"Bereitschaftston")
		check(is_equal_approx(fx.gauge.pitch_scale*fx.gauge.stream.mix_rate,22000),"22 kHz")
		check(is_equal_approx(fx.gauge.volume_linear,1),"Bereitschaftspegel")
		fx.muted = true
		check(not fx.gauge.playing,"Stumm")
		fx.muted = false
	fx.scrape_rail(20)
	check(fx.scrape.playing,"Streifkontakt")
	for kind in [302,304]:
		fx.hazard_sound(Vector3.ZERO,kind)
		check(fx.impacts.back().stream==fx.hits.get("funnel" if kind==302 else "rumble"),"Hindernis")
		check(fx.impacts.back().stream.mix_rate==11025 and fx.impacts.back().pitch_scale==1,"Originaltempo")
	fx.landing(Vector3.ZERO,-3)
	check(fx.impacts.back().stream==fx.hits.get("landing"),"Landung")
	fx.restart_sound(Vector3.ZERO)
	check(fx.impacts.back().stream==fx.hits.get("restart"),"Rückkehr")
	fx.prop_sound(Vector3.ZERO,20)
	check(fx.impacts.back().stream==fx.hits.get("prop"),"Treffer am Hütchen")
	fx.tiny_sound(Vector3.ZERO)
	check(fx.impacts.back().stream==fx.hits.get("tiny"),"Kleine Explosion")
	fx.ghost_sound(Vector3.ZERO,true)
	check(fx.ghost_voice.playing and is_equal_approx(fx.ghost_voice.volume_linear,35000/65536.0),"Geist")
	fx.ghost_sound(Vector3.RIGHT*68,true)
	check(not fx.ghost_voice.playing,"Geist außer Reichweite")
	police(fx)
	if not drive.fx:
		fx.queue_free()

func run() -> void:
	var drive := Drive.new()
	root.add_child(drive)
	drive.set_physics_process(false)
	drive.set_process(false)
	gauge(drive)
	var first := Effects.new()
	var second := Effects.new()
	root.add_child(first)
	root.add_child(second)
	check(first.wind.stream==second.wind.stream and first.wind!=second.wind,"Geteiltes Windgeräusch mit eigenen Spielern")
	first.motor(drive.fleet,0)
	check(not first.engine.stream and not first.tyres.stream,"Kein synthetischer Ersatz bei importiertem Motor")
	second.motor(drive.fleet,-1)
	check(second.engine.stream and second.engine.playing,"Ersatzmotor für Fahrzeuge ohne Samples")
	first.queue_free()
	second.queue_free()
	var mixer := Bank.Mixer.new()
	check(is_equal_approx(Bank.Mixer.gain(Vector2(33.75,0)),0.5),"Halbe Lautstärke")
	for i in 7:
		var original := PackedVector2Array()
		for mirror in [false,true]:
			drive.choose(i,mirror)
			mixer.bind(drive,drive.level)
			check(mixer.voices.size()==[14,8,16,33,6,14,14][i],"Anzahl Tonquellen")
			check(mixer.accents.size()==[0,1,0,0,3,0,1][i],"Zusätzliche Tonquellen")
			for name in mixer.accents:
				var source := mixer.accents[name]
				var p := source.locations[0]
				var listeners := PackedVector3Array([Vector3(p.x,0,p.y)])
				source.mix(listeners,false,0)
				check(source.player.playing and source.player.volume_linear>0,"Zusatzton "+name)
				if not source.loop:
					source.player.stop()
					source.mix(listeners,false,1)
					check(not source.player.playing,"Kein Dauerton "+name)
				source.mix(listeners,true,2)
				check(not source.player.playing,"Stumm "+name)
			var moving := 0
			for j in mixer.voices.size():
				var player := mixer.voices[j]
				var pos := mixer.points[j]
				if mirror:
					check(pos==original[j]*Vector2(-1,1),"Spiegelung")
				var actor := mixer.actors[j]
				if actor:
					moving += 1
					actor.move(1,0)
					pos = Vector2(actor.position.x,actor.position.z)
				var near := Vector3(pos.x,50,pos.y)
				var far := near+Vector3.RIGHT*70
				var listeners := PackedVector3Array([far,near])
				mixer.mix(listeners,false,true,0.3)
				check(player.stream.mix_rate==11025 and player.playing,"Ton am zweiten Fahrer")
				mixer.mix(listeners,false,false,0.3)
				check(player.playing==(actor==null),"Bewegte Tonquelle ohne Hindernisse")
				mixer.mix(PackedVector3Array([far]),false,true,0.3)
				check(not player.playing,"Reichweite")
				mixer.mix(listeners,true,true,0.3)
				check(not player.playing,"Stumm")
			check(moving==[3,2,4,0,1,0,5][i],"Bewegliche Quellen")
			original = mixer.points.duplicate()
			print(Level.TITLES[i]," | ",mirror," | Quellen ",mixer.voices.size()," | bewegt ",moving)
			await process_frame
	drive.queue_free()
	await process_frame
	# Let the audio thread release stopped voices even with --fixed-fps.
	OS.delay_msec(300)
	await process_frame
	print("Tonprüfung | Bereitschaft ",signals," | Fehler ",failures)
	quit(1 if failures else 0)
