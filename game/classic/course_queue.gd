extends Node
## One speculative course per game, shared by both seats. Only load immutable
## resources here. Instantiation, physics and drawing remain on the main thread.
const Level = preload("../tracks/level.gd")
const Roads = preload("../tracks/road_cache.gd")
const HD = preload("../tracks/hd.gd")
const ClassicScenery = preload("germany/classic_scenery.gd")
const SETTLE := .35
const FRAME_LIMIT := .018
const BATCH := "res://geometry/germany_batch_%03d.res"
const HEADROOM := 512*1024*1024
# All 13 shared HD sheets together occupy about 110 MiB after decoding.
const SHARED_HEADROOM := HEADROOM+128*1024*1024
var target := -1
var _mirrored := false
var _eigen := false
var _hd := false
var _delay := SETTLE
var _pending := ""
var _files: Array[String] = []
var _held: Array[Resource] = []
var _menu_hd := false
var _shared_files: Array[String] = []
var _shared: Array[Texture2D] = []
var _startup := .8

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
	_shared.clear()

func menu_ready() -> bool:
	# Don't guess the opening course at the expense of the common sheets.
	return _menu_hd and _shared_files.is_empty() and not _shared.is_empty()

func _select(index: int, mirror: bool, eigen: bool, hd: bool) -> void:
	target = index
	_mirrored = mirror
	_eigen = eigen
	_hd = hd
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
	if index==Level.GERMANY and not eigen:
		_files.append(ClassicScenery.PACK)
	if eigen and index!=Level.GERMANY:
		_files.append(Roads.path(index,mirror))
	_files.append("res://geometry/%s_surface.res" % Level.FILES[index])
	_files.append("res://geometry/%s_layers.res" % Level.FILES[Level.palette_course(index)])
	# Only the small index map. The larger terrain atlas is requested
	# during construction, when the final selection is known.
	if hd and index!=Level.GERMANY:
		_files.append(HD.PATH+Level.FILES[index]+"_layers.res")

func advance(index: int, mirror: bool, eigen: bool, dt: float, hd := false, menu := true) -> void:
	if index>=Level.FILES.size():
		index = -1
	hd = hd and eigen
	var menu_hd := menu and hd
	# The intro opens on a still frame. Use that time for the largest
	# uploads, still one request at a time and only within budget.
	var early := _startup>0 and index<0 and menu_hd
	_startup = maxf(0,_startup-dt)
	if index!=target or _mirrored!=mirror or _eigen!=eigen or _hd!=hd:
		_select(index,mirror,eigen,hd)
	# Stage immutable sheets in the intro and menu. They survive a change
	# of selection. The first race takes its own references when it binds
	# the instruments and effects, before the next call to advance().
	if _menu_hd!=menu_hd:
		_menu_hd = menu_hd
		_shared.clear()
		_shared_files.clear()
		if _menu_hd:
			_shared_files = HD.shared_files()
			if target<0:
				_delay = 0 if early else SETTLE
	if dt>FRAME_LIMIT:
		_delay = maxf(_delay,.05 if early else .2)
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
		elif _pending in _shared_files:
			_shared_files.erase(_pending)
			if loaded is Texture2D:
				_shared.append(loaded)
			_delay = maxf(_delay,.03 if early and _shared.size()<4 else .08)
		_pending = ""
	if (_files.is_empty() and _shared_files.is_empty()) or dt>FRAME_LIMIT:
		return
	_delay -= dt
	if _delay>0:
		return
	var available := int(OS.get_memory_info().get("available",-1))
	if available>0 and available<SHARED_HEADROOM:
		_shared_files.clear()
		_shared.clear()
		if not _files.is_empty() and _files[-1].begins_with(HD.PATH):
			_files.pop_back()
	if available>0 and available<HEADROOM:
		_held.clear()
		_files.clear()
		return
	# One in-flight request across both queues. Give a selected course
	# priority, even if some HD sheets are still outstanding.
	var queue := _shared_files if _files.is_empty() else _files
	if queue.is_empty():
		return
	var file := queue[0]
	if _files.is_empty() and ResourceLoader.has_cached(file):
		queue.pop_front()
		return
	if not ResourceLoader.exists(file) or ResourceLoader.load_threaded_request(file)!=OK:
		queue.pop_front()
	else:
		_pending = file
