extends RefCounted
## Startup choices are shared, results and ghosts belong to one ruleset.
const Rules = preload("rules.gd")
const ExtraContent = preload("extra_content.gd")
const FOLDER := "user://Varianten"
var extras: ExtraContent
var choices := PackedStringArray(["classic","eigen"])
var active := "classic"
var selected := "classic"
var intro := true
var path: String
var settings := {}

func setup(profile: String) -> String:
	extras = null
	settings.clear()
	choices = PackedStringArray(["classic","eigen"])
	intro = true
	selected = "classic"
	path = profile.get_basename()+"-start.cfg"
	var config := ConfigFile.new()
	if config.load(path)==OK:
		intro = bool(config.get_value("start","intro",true))
		selected = str(config.get_value("start","variant","classic"))
	if DirAccess.dir_exists_absolute(FOLDER):
		var files := DirAccess.get_files_at(FOLDER)
		files.sort()
		for file in files:
			var id := file.get_basename()
			if file.get_extension()!="json" or id=="classic" or id.length()>12 or not id.is_valid_ascii_identifier() or id!=id.to_lower():
				continue
			var data = JSON.parse_string(FileAccess.get_file_as_string(FOLDER.path_join(file)))
			if data is Dictionary:
				settings[id] = data
				if not choices.has(id):
					choices.append(id)
	if not choices.has(selected):
		selected = "classic"
	active = selected
	return profile if active=="classic" else profile.get_basename()+"-var-"+active+".cfg"

func save() -> bool:
	var config := ConfigFile.new()
	config.set_value("start","intro",intro)
	config.set_value("start","variant",selected)
	if config.save(path)==OK:
		return true
	push_warning("Startoptionen konnten nicht gespeichert werden")
	return false

func apply(base: Rules) -> Rules:
	extras = null
	if active=="classic":
		return base
	if active=="eigen" and not FileAccess.file_exists(FOLDER.path_join("eigen.json")):
		_write_example(base)
	var rules := base.duplicate() as Rules
	# Keep the original numbered slots intact even if a variant extends its list.
	rules.car_scenes = base.car_scenes.duplicate()
	rules.track_names = base.track_names.duplicate()
	var data: Dictionary = settings.get(active,{})
	extras = ExtraContent.new(FOLDER.path_join(active),data)
	for key in ["countdown_seconds","rival_speed","default_laps"]:
		var value = data.get(key)
		if (value is float or value is int) and is_finite(value):
			match key:
				"countdown_seconds": rules.countdown_seconds = clampf(value,0.5,8)
				"rival_speed": rules.rival_speed = clampf(value,0.4,1.8)
				"default_laps": rules.default_laps = clampi(int(value),1,9)
	if data.get("original_obstacle_centres") is bool:
		rules.original_obstacle_centres = data.original_obstacle_centres
	if data.get("original_return_heading") is bool:
		rules.original_return_heading = data.original_return_heading
	rules.game_title += " · "+active.capitalize()
	return rules

func _write_example(base: Rules) -> void:
	if DirAccess.make_dir_recursive_absolute(FOLDER)!=OK:
		push_warning("Variantenordner konnte nicht angelegt werden")
		return
	var file := FileAccess.open(FOLDER.path_join("eigen.json"),FileAccess.WRITE)
	if not file:
		push_warning("Vorlage für die eigene Variante konnte nicht gespeichert werden")
		return
	file.store_line(JSON.stringify({
		"default_laps":base.default_laps,
		"countdown_seconds":base.countdown_seconds,
		"rival_speed":base.rival_speed,
		"original_obstacle_centres":base.original_obstacle_centres,
		"original_return_heading":base.original_return_heading,
		"weather":"original",
		"time_of_day":"original",
		"effects":{"tint":"#00000000"}
	},"\t",true,true))
