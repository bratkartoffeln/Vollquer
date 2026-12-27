extends RefCounted
## Per-variant data only. Do not load scripts, scenes or resources from user://.
const DAYLIGHT := {
	"original": Color.TRANSPARENT,
	"day": Color.TRANSPARENT,
	"dawn": Color("ffaf7626"),
	"dusk": Color("953b5638"),
	"night": Color("09173780"),
}
var tracks := {}
var vehicles := {}
var weather := "original"
var time_of_day := "original"
var tint := Color.TRANSPARENT
var filter := Color.TRANSPARENT

func _init(folder: String, data: Dictionary) -> void:
	tracks = _catalog(folder.path_join("Strecken"))
	vehicles = _catalog(folder.path_join("Fahrzeuge"))
	if data.get("weather") in ["original","clear","rain","snow"]:
		weather = data.weather
	var light = data.get("time_of_day")
	if light is String and DAYLIGHT.has(light):
		time_of_day = light
	tint = DAYLIGHT[time_of_day]
	var effects = data.get("effects")
	if effects is Dictionary:
		var color = effects.get("tint")
		if color is String and color.length()==9 and color.begins_with("#") and Color.html_is_valid(color):
			var overlay := Color.html(color)
			overlay.a = minf(overlay.a,0.6)
			filter = overlay
			tint = tint.blend(overlay)

# New entries have their own IDs. Classic's numbered slots remain reserved.
static func _catalog(folder: String) -> Dictionary:
	var entries := {}
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		push_warning("Inhaltsordner nicht verfügbar: "+folder)
		return entries
	var files := DirAccess.get_files_at(folder)
	files.sort()
	for file in files:
		var id := file.get_basename()
		if file.get_extension()!="json" or not id.is_valid_ascii_identifier() or id!=id.to_lower():
			continue
		var path := folder.path_join(file)
		if FileAccess.get_size(path)>65536:
			continue
		var entry = JSON.parse_string(FileAccess.get_file_as_string(path))
		if entry is Dictionary and entry.get("name") is String:
			var title: String = entry.name.strip_edges()
			if not title.is_empty():
				entries[id] = title
	return entries
