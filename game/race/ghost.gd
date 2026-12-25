extends RefCounted
## Local pose samples only. No scene objects or executable resources in the file.
const VERSION := 1
const STRIDE := 4
const MAX_SAMPLES := 27001
var path := ""
var key := ""
var best := INF
var message := ""
var poses: Array[Transform3D] = []
var recording: Array[Transform3D] = []

func open_file(folder: String, setup: String) -> void:
	key = setup
	path = folder.path_join("ghost-"+setup+".bin")
	poses.clear()
	best = INF
	message = ""
	if not FileAccess.file_exists(path):
		return
	message = "Geistdatei ungültig"
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length() > 3000000:
		return
	var record: Variant = file.get_var(false)
	if not record is Dictionary or record.get("version") != VERSION or record.get("setup") != key:
		return
	if not record.get("poses") is Array or not record.get("time") is float:
		return
	var duration: float = record.time
	if not is_finite(duration) or duration <= 0 or duration > STRIDE*(MAX_SAMPLES-1):
		return
	if record.poses.size() != ceili(duration/STRIDE)+1:
		return
	for p: Variant in record.poses:
		if not p is Transform3D or not p.is_finite() or absf(p.basis.determinant()-1.0) > 0.001 or not (p.basis.transposed()*p.basis).is_equal_approx(Basis.IDENTITY):
			return
	poses.assign(record.poses)
	best = duration
	message = ""

func begin(pose: Transform3D) -> void:
	recording = [pose]

func sample(tick: int, pose: Transform3D) -> void:
	if tick % STRIDE == 0 and recording.size() < MAX_SAMPLES:
		recording.append(pose)

func finish(duration: float, pose: Transform3D) -> bool:
	if duration <= 0 or duration >= best:
		return false
	if recording.size() != ceili(duration/STRIDE) or recording.size() >= MAX_SAMPLES:
		message = "Geist zu lang oder unvollständig"
		return false
	recording.append(pose)
	poses = recording.duplicate()
	best = duration
	if message != "":
		return true
	var temp := path+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file:
		message = "Geist nur im Speicher"
		return true
	file.store_var({"version":VERSION,"setup":key,"time":best,"poses":poses})
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok or DirAccess.rename_absolute(temp,path) != OK:
		message = "Geist nur im Speicher"
	return true

func playback(elapsed: float) -> Transform3D:
	var i := clampi(floori(elapsed/STRIDE),0,poses.size()-2)
	var dt := minf(STRIDE,best-i*STRIDE)
	return poses[i].interpolate_with(poses[i+1],clampf((elapsed-i*STRIDE)/dt,0,1))
