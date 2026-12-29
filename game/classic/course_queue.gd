extends Node
## One speculative course per game, shared by both seats. Only load immutable
## resources here. Instantiation, physics and drawing remain on the main thread.
const Level = preload("../tracks/level.gd")
const Roads = preload("../tracks/road_cache.gd")
const SETTLE := .35
const FRAME_LIMIT := .018
const BATCH := "res://geometry/germany_batch_%03d.res"
const HEADROOM := 512*1024*1024
var target := -1
var _mirrored := false
var _eigen := false
var _delay := SETTLE
var _pending := ""
var _files: Array[String] = []
var _held: Array[Resource] = []

static func following(race) -> int:
	if race.mode!=race.CUP or race.state!=race.RESULTS or race.network or not race.field or not race.has_next_course():
		return -1
	var order: Array = race.field.order
	if order.find(0) not in [0,1,2] and not (race.duel and order.find(1) in [0,1,2]):
		return -1
	return race.cup_track(race.cup_round+1)

func _exit_tree() -> void:
	# Godot requires one get per successful request, even on cancellation.
	if _pending:
		ResourceLoader.load_threaded_get(_pending)
		_pending = ""
	_held.clear()

func _select(index: int, mirror: bool, eigen: bool) -> void:
	target = index
	_mirrored = mirror
	_eigen = eigen
	_held.clear()
	_files.clear()
	_delay = SETTLE
	if index<0:
		return
	if index==Level.GERMANY:
		# The generated scene references hundreds of small meshes. Separate
		# the two large light maps from the geometry upload.
		_files.append("res://geometry/germany_sun.res")
		_files.append("res://geometry/germany_lamps.res")
		_files.append(BATCH % 0)
	_files.append(Level.path(index))
	if eigen and index!=Level.GERMANY:
		_files.append(Roads.path(index,mirror))
	_files.append("res://geometry/%s_surface.res" % Level.FILES[index])
	_files.append("res://geometry/%s_layers.res" % Level.FILES[Level.palette_course(index)])

func advance(index: int, mirror: bool, eigen: bool, dt: float) -> void:
	if index>=Level.FILES.size():
		index = -1
	if index!=target or _mirrored!=mirror or _eigen!=eigen:
		_select(index,mirror,eigen)
	if dt>FRAME_LIMIT:
		_delay = maxf(_delay,.2)
	if _pending:
		if ResourceLoader.load_threaded_get_status(_pending)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		var loaded := ResourceLoader.load_threaded_get(_pending)
		if _pending in _files:
			_files.erase(_pending)
			if loaded:
				_held.append(loaded)
				if loaded.has_meta("next_batch"):
					_files.push_front(BATCH % loaded.get_meta("next_batch"))
				else:
					_delay = maxf(_delay,.05)
		_pending = ""
	if _files.is_empty() or dt>FRAME_LIMIT:
		return
	_delay -= dt
	if _delay>0:
		return
	var available := int(OS.get_memory_info().get("available",-1))
	if available>0 and available<HEADROOM:
		_held.clear()
		_files.clear()
		return
	var file := _files[0]
	if not ResourceLoader.exists(file) or ResourceLoader.load_threaded_request(file)!=OK:
		_files.pop_front()
	else:
		_pending = file
