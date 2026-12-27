extends "res://tests/course.gd"
const Music = preload("../classic/music.gd")

func run() -> void:
	var player := Music.new()
	root.add_child(player)
	var numbers := player.files.keys()
	var args := OS.get_cmdline_user_args()
	if "--shared" in args or "--mixed" in args:
		check(numbers==[2,3,4,5,6,7],"Alle Titel aus gemeinsamen und lokalen Dateien")
		for number in numbers:
			var shared: bool = "--shared" in args or number%2==0
			check((player.files[number].get_base_dir()==Music.shared_folder())==shared,
					"Ordner für Titel "+str(number))
	if "--mp3" in args:
		check(numbers==[2,3,4,5,6,7],"Alle sechs lokalen Titel vorhanden")
	if not numbers.is_empty():
		var bus := AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(bus,"MP3-Test")
		var pcm := AudioEffectCapture.new()
		AudioServer.add_bus_effect(bus,pcm)
		AudioServer.set_bus_mute(bus,true)
		player.bus = "MP3-Test"
		player.configure(true,0)
		for number in numbers:
			check(player.playing and player.current==number,"Reihenfolge der CD")
			check(player.stream is AudioStreamMP3 and player.stream.get_length()>0,"MP3 geladen")
			player.seek(player.stream.get_length()*0.5)
			OS.delay_msec(100)
			pcm.clear_buffer()
			OS.delay_msec(120)
			var peak := 0.0
			for sample in pcm.get_buffer(pcm.get_frames_available()):
				peak = maxf(peak,sample.length())
			print("CD ",number," | Sekunden ",player.stream.get_length()," | Spitze ",peak)
			check(peak>0.0001,"Musiksignal "+str(number))
			player.stop()
			player.finished.emit()
		check(player.current==numbers.front(),"Neustart nach letztem Titel")
		player.configure(true,numbers.back())
		player.stop()
		player.finished.emit()
		check(player.current==numbers.back(),"Einzeltitel wiederholt")
		player.configure(true,-1)
		check(numbers.size()==1 or player.current!=numbers.back(),"Zufall ohne direkte Wiederholung")
		player.configure(false,0)
		check(not player.playing and player.stream==null,"CD aus")
		player.bus = "Master"
		AudioServer.remove_bus(bus)
	player.files.clear()
	player.configure(true,0)
	check(not player.playing,"Ohne lokale Dateien bleibt die Musik aus")
	player.queue_free()
	for tick in 5:
		await process_frame
		OS.delay_msec(15)
	print("CD-Musik | Fehler ",failures)
	quit(1 if failures else 0)
