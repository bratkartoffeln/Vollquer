extends AudioStreamPlayer
## Play local CD tracks directly, without importing them into the PCK.
const DEFAULT_VOLUME := 5
var files := {}
var local_tracks := {}
var current := 0
var selection := 0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	volume_linear = DEFAULT_VOLUME*0.1
	finished.connect(play_next)
	rng.randomize()
	var local := "res://Music" if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("Music")
	find_tracks(shared_folder(),local)

static func shared_folder() -> String:
	if OS.get_name()=="Windows" and OS.has_environment("LOCALAPPDATA"):
		return OS.get_environment("LOCALAPPDATA").replace("\\","/").path_join("Programs/Vollquer Classic/Music")
	return OS.get_data_dir().path_join("Vollquer Classic/Music")

func find_tracks(shared: String, local: String) -> void:
	files.clear()
	local_tracks.clear()
	for number in range(2,8):
		var title := "Track%02d.mp3" % number
		var common := shared.path_join(title)
		var fallback := local.path_join(title)
		if FileAccess.file_exists(common):
			files[number] = common
			if fallback!=common and FileAccess.file_exists(fallback):
				local_tracks[number] = fallback
		elif FileAccess.file_exists(fallback):
			files[number] = fallback

func configure(enabled: bool, track: int) -> void:
	if not enabled or files.is_empty():
		stop()
		current = 0
		stream = null
		return
	if selection==track and current!=0:
		return
	selection = track
	if selection==0:
		current = 0
	play_next()

func play_next() -> void:
	while not files.is_empty():
		var tracks := files.keys()
		var index := (tracks.find(current)+1)%tracks.size()
		if selection<0:
			if tracks.size()>1:
				tracks.erase(current)
			index = rng.randi_range(0,tracks.size()-1)
		elif files.has(selection):
			index = tracks.find(selection)
		current = tracks[index]
		var audio := AudioStreamMP3.load_from_file(files[current])
		if (not audio or audio.get_length()<=0) and local_tracks.has(current):
			files[current] = local_tracks[current]
			local_tracks.erase(current)
			audio = AudioStreamMP3.load_from_file(files[current])
		if audio and audio.get_length()>0:
			audio.loop = false
			stream = audio
			play()
			return
		files.erase(current)
	current = 0
	stop()
	stream = null
