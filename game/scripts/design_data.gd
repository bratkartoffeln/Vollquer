extends RefCounted
## Validated, packaged version-1 design data. Never reads outside res://data.
## Errors are returned to the caller; invalid loads expose no partial catalog.

const SLOTS: Array[String] = ["Reifen", "Bremsen", "Fahrwerk", "Antrieb", "Motor",
	"Differenzial", "Karosserie", "Speicher"]
const EFFECTS: Array[String] = ["mu_paved", "mu_loose", "brake_torque",
	"brake_rear_share_add", "spring_k", "ride_height_add_m", "travel", "final_drive",
	"mid_torque", "high_torque", "mass_add_kg", "lock_add", "mass", "impact_damage",
	"boost_capacity_add", "boost_regen", "none"]
const SCHEMAS: Dictionary = {
	"cars": {"id":"s", "name":"s", "drive":"s", "kg":"n", "kw":"n",
		"wheelbase_m":"n", "vmax_kmh":"n", "t100_s":"n", "pi":"i", "unlock":"i"},
	"tracks": {"id":"s", "length_m":"n", "rev":"i"},
	"parts": {"id":"s", "slot":"s", "cost":"i", "pi":"i", "key":"s",
		"side":"s", "factor":"n", "factor2":"n"},
	"items": {"id":"s", "seconds":"n"},
	"chapters": {"n":"i", "cap":"i", "car":"s", "rival":"s", "part":"s"},
	"events": {"id":"s", "track":"s", "kind":"s", "reverse":"b", "laps":"i",
		"items":"b", "cap":"i", "chapter":"i", "credits_first":"i", "goal":"s"},
	"cups": {"id":"s", "cap":"i", "tracks":"a"},
}
var catalog: Dictionary = {}
var track: Dictionary = {}
var errors: Array[String] = []

func load_files(catalog_path: String = "res://data/katalog.json",
		track_path: String = "res://data/kranbogen.json") -> String:
	catalog = {}
	track = {}
	errors.clear()
	var k: Variant = _read_json(catalog_path)
	var t: Variant = _read_json(track_path)
	if not errors.is_empty():
		return "\n".join(errors)
	return load_documents(k, t)

func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		errors.append("Datendatei fehlt: " + path + "; tools/import_design.py ausführen.")
		return null
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		errors.append("JSON-Fehler in %s, Zeile %d: %s" % [
			path, parser.get_error_line(), parser.get_error_message()])
		return null
	return parser.data

func load_documents(k: Variant, t: Variant) -> String:
	catalog = {}
	track = {}
	errors.clear()
	if not k is Dictionary or not t is Dictionary:
		return "Katalog und Strecke müssen JSON-Objekte sein."
	if not _shape(k, t):
		return "\n".join(errors)
	_validate_catalog(k)
	_validate_track(k, t)
	if not errors.is_empty():
		return "\n".join(errors)
	catalog = k.duplicate(true)
	track = t.duplicate(true)
	return ""

func _expect(condition: bool, message: String) -> void:
	if not condition:
		errors.append(message)

func _fields(row: Dictionary, schema: Dictionary, context: String) -> void:
	for key: String in schema:
		var value: Variant = row.get(key)
		var valid: bool = false
		match schema[key]:
			"s": valid = value is String and not value.is_empty()
			"b": valid = value is bool
			"a": valid = value is Array
			"n", "i":
				valid = (value is float or value is int) and is_finite(float(value))
				if valid and schema[key] == "i":
					valid = float(value) == floor(float(value))
		_expect(valid, "%s.%s: fehlt oder falscher Typ (%s)." % [context, key, schema[key]])

func _shape(k: Dictionary, t: Dictionary) -> bool:
	_fields(k, {"version":"i", "points":"a", "starter_credits":"i", "repeat_credits":"i"}, "Katalog")
	for group: String in SCHEMAS:
		if not k.get(group) is Array:
			errors.append("Katalog.%s: Liste fehlt." % group)
			continue
		for i in range(k[group].size()):
			if not k[group][i] is Dictionary:
				errors.append("%s[%d]: Objekt erforderlich." % [group, i])
			else:
				_fields(k[group][i], SCHEMAS[group], "%s[%d]" % [group, i])
	_fields(t, {"version":"i", "id":"s", "unit":"s", "spline":"s", "samples_per_segment":"i",
		"loop":"a", "shortcut":"a", "split_node":"i", "merge_node":"i", "service_node":"i",
		"cp_nodes":"a", "reset_nodes":"a", "pickups_nodes":"a", "grid_rows":"i",
		"grid_lateral_m":"a", "grid_x0":"n", "grid_step_m":"n",
		"width_m":"n", "shortcut_width_m":"n", "main_m":"i", "via_shortcut_m":"i"}, "Kranbogen")
	if not errors.is_empty():
		return false
	for line: String in ["loop", "shortcut"]:
		_expect(t[line].size() >= 4, line + ": mindestens vier Punkte erforderlich.")
		for point: Variant in t[line]:
			if not point is Array or point.size() != 3:
				errors.append(line + ": 3D-Punkt erforderlich.")
				continue
			for coord: Variant in point:
				_expect((coord is float or coord is int) and is_finite(float(coord)),
					line + ": nicht-endliche oder ungültige Koordinate.")
	for field: String in ["cp_nodes", "reset_nodes", "pickups_nodes", "grid_lateral_m"]:
		for value: Variant in t[field]:
			var valid: bool = (value is float or value is int) and is_finite(float(value))
			if valid and field != "grid_lateral_m":
				valid = float(value) == floor(float(value))
			_expect(valid, field + ": ungültige Zahl bzw. Knotenindex.")
	for event: Dictionary in k.events:
		if event.kind == "Zeitfahrt":
			_fields(event, {"flying":"b", "target_s":"n"}, event.id)
		if event.kind == "Duell":
			_fields(event, {"rival":"s", "rival_car":"s"}, event.id)
	for cup: Dictionary in k.cups:
		for id: Variant in cup.tracks:
			_expect(id is String, "Cup: Strecken-ID muss Text sein.")
	return errors.is_empty()

func _index(rows: Array) -> Dictionary:
	var result: Dictionary = {}
	for row: Dictionary in rows:
		result[row.id] = row
	return result

func _ids(rows: Array, prefix: String, count: int) -> void:
	var found: Array[String] = []
	for row: Dictionary in rows:
		found.append(row.id)
	var expected: Array[String] = []
	for i in range(1, count + 1):
		expected.append("%s%02d" % [prefix, i])
	found.sort()
	_expect(found == expected, "Ungültige oder doppelte IDs in %s: erwartet %s, erhalten %s." % [prefix, expected, found])

func _validate_catalog(k: Dictionary) -> void:
	_expect(k.version == 1, "Unbekannte Katalogversion: " + str(k.version))
	_ids(k.cars, "V", 12)
	_ids(k.tracks, "T", 12)
	_ids(k.parts, "B", 14)
	_ids(k.items, "P", 8)
	_ids(k.cups, "C", 4)
	var event_ids: Array[String] = []
	for event: Dictionary in k.events:
		event_ids.append(event.id)
	var expected_events: Array[String] = []
	for chapter in range(1, 7):
		for i in range(1, 6):
			expected_events.append("E%d%d" % [chapter, i])
	event_ids.sort()
	_expect(event_ids == expected_events, "Ungültige oder doppelte Event-IDs: " + str(event_ids))
	var cars: Dictionary = _index(k.cars)
	var tracks: Dictionary = _index(k.tracks)
	var parts: Dictionary = _index(k.parts)
	var starters: Array[String] = []
	for car: Dictionary in k.cars:
		_expect(car.unlock >= 0 and car.unlock <= 6, car.id + ": Freischaltung außerhalb 0–6.")
		_expect(car.drive in ["FWD", "RWD", "AWD"], car.id + ": unbekannter Antrieb.")
		for field: String in ["kg", "kw", "wheelbase_m", "vmax_kmh", "t100_s", "pi"]:
			_expect(car[field] > 0, car.id + "." + field + ": muss positiv sein.")
		if car.unlock == 0:
			starters.append(car.id)
	starters.sort()
	_expect(starters == ["V01", "V02", "V03"], "Starter müssen V01, V02 und V03 sein.")
	var slots: Array[String] = []
	for part: Dictionary in k.parts:
		if part.slot not in slots:
			slots.append(part.slot)
		_expect(part.slot in SLOTS and part.cost > 0 and part.pi > 0, part.id + ": ungültiger Slot, Preis oder PI.")
		_expect(part.key in EFFECTS and part.side in EFFECTS, part.id + ": unbekannter Wirkungsschlüssel.")
	_expect(slots.size() == 8, "Acht Teileplätze erforderlich.")
	_expect(k.starter_credits == 1200 and k.repeat_credits == 300, "Start-/Wiederholungscredits: erwartet 1200/300.")
	if parts.has("B01"):
		_expect(parts.B01.cost <= k.starter_credits, "B01 muss mit Startguthaben kaufbar sein.")
	if cars.has("V02") and parts.has("B01") and parts.has("B06"):
		_expect(cars.V02.pi + parts.B01.pi == 455, "V02 + B01 muss PI 455 ergeben.")
		_expect(cars.V02.pi + parts.B01.pi + parts.B06.pi == 467, "V02 + B01 + B06 muss PI 467 ergeben.")
	for item: Dictionary in k.items:
		_expect(item.seconds >= 0, item.id + ": negative Dauer.")
	var chapter_caps: Array[int] = [460, 490, 520, 555, 595, 640]
	_expect(k.chapters.size() == 6, "Sechs Kapitel erforderlich.")
	for i in range(k.chapters.size()):
		var chapter: Dictionary = k.chapters[i]
		_expect(chapter.n == i + 1, "Kapitelnummern müssen 1–6 in Reihenfolge sein.")
		if i >= 6:
			continue
		_expect(chapter.cap == chapter_caps[i], "Falscher PI-Deckel in Kapitel %d." % (i + 1))
		_expect(chapter.car in cars, "Unbekannte Fahrzeug-ID: " + chapter.car)
		_expect(chapter.part in SLOTS or chapter.part == "Lackierung", "Unbekannte Teilegruppe: " + chapter.part)
		_validate_chapter(k, chapter, cars, tracks, starters)
	var used_tracks: Array[String] = []
	for event: Dictionary in k.events:
		_expect(event.chapter >= 1 and event.chapter <= 6, event.id + ": ungültiges Kapitel.")
		if event.track not in used_tracks:
			used_tracks.append(event.track)
	used_tracks.sort()
	var track_ids: Array = tracks.keys()
	track_ids.sort()
	_expect(used_tracks == track_ids, "Events müssen alle Strecken referenzieren.")
	var cup_tracks: Array = []
	var caps: Array = []
	for cup: Dictionary in k.cups:
		caps.append(cup.cap)
		_expect(cup.tracks.size() == 3, cup.id + ": drei Strecken erforderlich.")
		for id: String in cup.tracks:
			_expect(id in tracks, cup.id + ": unbekannte Strecken-ID " + id)
			cup_tracks.append(id)
	cup_tracks.sort()
	_expect(cup_tracks == track_ids, "Cups müssen jede Strecke genau einmal verwenden.")
	_expect(_same_numbers(caps, [460, 520, 580, 640]), "Falsche Cup-PI-Deckel.")
	_expect(_same_numbers(k.points, [15, 12, 10, 8, 6, 4, 2, 1]), "Ungültige Punktewertung.")
	var total: int = int(k.starter_credits)
	for event: Dictionary in k.events:
		total += int(event.credits_first)
	_expect(total == 37200 and total + k.events.size() * k.repeat_credits == 46200, "Ungültige Gesamtprämien.")

func _validate_chapter(k: Dictionary, ch: Dictionary, cars: Dictionary,
		tracks: Dictionary, starters: Array[String]) -> void:
	var kinds: Array[String] = []
	var prelim: Array[Dictionary] = []
	var duel_credits: int = 0
	_check_no_fees(ch, "Kapitel " + str(ch.n))
	for e: Dictionary in k.events:
		if e.chapter != ch.n:
			continue
		kinds.append(e.kind)
		_check_no_fees(e, e.id)
		_expect(e.id.begins_with("E%d" % int(ch.n)), e.id + ": Kapitel stimmt nicht mit ID überein.")
		_expect(e.cap == ch.cap and e.laps > 0, e.id + ": ungültiger PI-Deckel/Rundenzahl.")
		_expect(e.reverse == (e.kind == "Rückspiel"), e.id + ": falsche Richtung.")
		_expect(e.track in tracks, e.id + ": unbekannte Strecken-ID " + e.track)
		if e.track in tracks and e.reverse:
			_expect(tracks[e.track].rev == 1, e.id + ": Gegenrichtung nicht zugelassen.")
		if e.kind == "Zeitfahrt":
			_expect(e.flying and not e.items and e.target_s > 0, e.id + ": ungültige Zeitfahrt.")
		if e.kind == "Duell":
			duel_credits = int(e.credits_first)
			_expect(e.rival == ch.rival and e.rival_car == ch.car, e.id + ": falscher Duellgegner.")
			_expect(e.rival_car in cars, e.id + ": unbekannte Fahrzeug-ID " + e.rival_car)
			if e.rival_car in cars:
				_expect(cars[e.rival_car].pi <= e.cap, e.id + ": Gegner über PI-Limit.")
			_expect(not e.items and e.goal == "Sieg", e.id + ": ungültiges Duell.")
		else:
			prelim.append(e)
		for id: String in starters:
			_expect(cars[id].pi <= e.cap, e.id + ": Starter über PI-Limit: " + id)
	kinds.sort()
	var expected: Array[String] = ["Lauf", "Lauf", "Zeitfahrt", "Rückspiel", "Duell"]
	expected.sort()
	_expect(kinds == expected, "Kapitel %d: erwartet zwei Läufe, Zeitfahrt, Rückspiel, Duell." % int(ch.n))
	if prelim.size() == 4:
		for omitted in range(4):
			var reward: int = duel_credits
			for i in range(4):
				if i != omitted:
					reward += int(prelim[i].credits_first)
			_expect(reward == 5000, "Kapitel %d: 3 Vorläufe + Duell müssen 5000 Credits zahlen." % int(ch.n))

func _check_no_fees(row: Dictionary, context: String) -> void:
	for key: String in ["min_pi", "pi_min", "entry_fee", "retry_cost"]:
		_expect(row.get(key, 0) == 0, context + ": unzulässige Einstiegshürde " + key)

func _validate_track(k: Dictionary, t: Dictionary) -> void:
	_expect(t.version == 1, "Unbekannte Streckenversion: " + str(t.version))
	_expect(t.id == "T01", "Unbekannte Strecken-ID: " + t.id)
	_expect(t.unit == "m" and t.spline == "uniform_catmull_rom" and t.samples_per_segment == 64,
		"Strecke benötigt Meter, uniforme Catmull-Rom-Kurve und 64 Proben.")
	var a: int = int(t.split_node)
	var b: int = int(t.merge_node)
	var valid_nodes: bool = 0 < a and a < t.service_node and t.service_node < b and b < t.loop.size()
	_expect(valid_nodes, "Ungültige Split-/Service-/Merge-Knoten.")
	if valid_nodes:
		_expect(t.shortcut.front() == t.loop[a] and t.shortcut.back() == t.loop[b], "Nebenlinie muss beide Weichen treffen.")
	var cp: Array = t.cp_nodes.duplicate()
	cp.sort()
	_expect(cp == t.cp_nodes and cp.size() == 4 and _unique(cp), "Vier geordnete, eindeutige Kontrolltore erforderlich.")
	_expect(_same_numbers(t.reset_nodes, [0] + t.cp_nodes), "Rücksetzpunkte müssen Start und Kontrolltore sein.")
	for node: Variant in t.cp_nodes + t.pickups_nodes:
		_expect(0 < node and node < t.loop.size() and not (a < node and node < b), "Tor/Extra-Knoten ungültig oder im optionalen Ast.")
	for width: float in [t.width_m, t.shortcut_width_m]:
		_expect(width >= 9 and width <= 24, "Fahrbahnbreite außerhalb 9–24 m.")
	_expect(t.grid_rows == 4 and t.grid_lateral_m.size() == 2 and t.grid_rows * t.grid_lateral_m.size() == k.points.size(),
		"Startfeld muss acht Plätze in vier Reihen haben.")
	_expect(t.grid_x0 <= -3 and t.grid_step_m >= 5, "Startreihen schneiden Ziel oder Nachbarreihe.")
	if t.grid_lateral_m.size() == 2:
		_expect(t.grid_lateral_m[1] - t.grid_lateral_m[0] >= 2.5, "Startspalten zu eng.")
	for offset: float in t.grid_lateral_m:
		_expect(absf(offset) + 1.2 < t.width_m / 2.0, "Startplatz am Fahrbahnrand.")
	for line: Array in [t.loop,t.shortcut]:
		for i in range(1,line.size()):
			_expect(line[i] != line[i-1], "Doppelter Streckenknoten.")
	_expect(t.loop.front() != t.loop.back(), "Doppelter Startknoten.")
	# Fixed 64 samples, independent of untrusted input. No expensive arbitrary subdivision.
	if valid_nodes and t.loop.size() >= 4 and t.shortcut.size() >= 4:
		var main: Array[float] = segment_lengths(t.loop, true)
		var short: Array[float] = segment_lengths(t.shortcut, false)
		var via: float = _sum(main.slice(0, a)) + _sum(short) + _sum(main.slice(b))
		_expect(roundi(_sum(main)) == t.main_m and roundi(via) == t.via_shortcut_m and via < _sum(main), "Berechnete Streckenlängen stimmen nicht: %.3f / %.3f m." % [_sum(main), via])
	var tracks: Dictionary = _index(k.tracks)
	_expect(t.id in tracks, "Unbekannte Strecken-ID im Katalog: " + t.id)
	if t.id in tracks:
		_expect(t.main_m == tracks[t.id].length_m, "Streckenlänge weicht vom Katalog ab.")

func _unique(values: Array) -> bool:
	var seen: Dictionary = {}
	for value: Variant in values:
		if seen.has(value):
			return false
		seen[value] = true
	return true

static func samples(points: Array, closed: bool) -> PackedVector3Array:
	# Include the final endpoint so both the mesh and the length sum use every interval.
	var line := PackedVector3Array()
	var pts: Array = ([points.back()] + points + points.slice(0, 2)) if closed \
		else ([points.front()] + points + [points.back()])
	for i in range(pts.size() - 3):
		var a := Vector3(pts[i][0], pts[i][1], pts[i][2])
		var b := Vector3(pts[i+1][0], pts[i+1][1], pts[i+1][2])
		var c := Vector3(pts[i+2][0], pts[i+2][1], pts[i+2][2])
		var d := Vector3(pts[i+3][0], pts[i+3][1], pts[i+3][2])
		if i == 0:
			line.append(b)
		for j in range(1, 65):
			var u: float = j / 64.0
			var point: Vector3 = 0.5 * (2*b + (-a+c)*u + (2*a-5*b+4*c-d)*u*u + (-a+3*b-3*c+d)*u*u*u)
			line.append(point)
	return line

func segment_lengths(points: Array, closed: bool) -> Array[float]:
	var line := samples(points,closed)
	var lengths: Array[float] = []
	for start in range(0,line.size()-1,64):
		var length_m := 0.0
		for j in range(start,start+64):
			length_m += line[j].distance_to(line[j+1])
		lengths.append(length_m)
	return lengths

func _sum(values: Array[float]) -> float:
	var total: float = 0.0
	for value: float in values:
		total += value
	return total

func lookup(group: String, id: String) -> Dictionary:
	if group in SCHEMAS and group != "chapters":
		for row: Dictionary in catalog.get(group, []):
			if row.id == id:
				return {"ok": true, "value": row.duplicate(true), "error": ""}
	return {"ok": false, "value": {}, "error": "Unbekannte ID '%s' in '%s'." % [id, group]}

func build_pi(car_id: String, part_ids: Array[String]) -> Dictionary:
	var car: Dictionary = lookup("cars", car_id)
	if not car.ok:
		return car
	var used: Array[String] = []
	var pi: int = int(car.value.pi)
	for id: String in part_ids:
		var part: Dictionary = lookup("parts", id)
		if not part.ok:
			return part
		if part.value.slot in used:
			return {"ok": false, "error": "Slot doppelt belegt: " + str(part.value.slot)}
		used.append(part.value.slot)
		pi += int(part.value.pi)
	return {"ok": true, "value": pi, "error": ""}

func _same_numbers(actual: Array, expected: Array) -> bool:
	# JSON numbers arrive as floats; Godot array equality distinguishes int/float.
	if actual.size() != expected.size():
		return false
	for i in range(actual.size()):
		if not (actual[i] is int or actual[i] is float) or actual[i] != expected[i]:
			return false
	return true
