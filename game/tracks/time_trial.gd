extends RefCounted
## Local GST exchange. The game never writes into an original installation.
const Grid = preload("surface_grid.gd")
const FILES := ["MOOSEJAW","GOLDRUSH","SNAKEISL","LOSTRUIN","YODELPEA","CAPETHOR","TOKYOBUL"]
const HZ := 72
const LIMIT := 21600
const HEADER := 10
const STRIDE := 14
const SIZE := HEADER+STRIDE*LIMIT+2
const LIFT := 5.0
const HIDDEN := 5000
const CUT_DISTANCE_SQUARED := 400.0
# Bound per-pixel cost if a mod replaces the low-poly vehicles.
const MAX_FACES := 256
var path := ""
var best := INF
var model := -1
var initials := ""
var saved := PackedByteArray()
var recording := PackedByteArray()
var count := 0
var rank := 0
var paint: ShaderMaterial
var reflected := false
var previous_time := -INF
var previous_point := Vector3.ZERO
var previous_angles := Vector3.ZERO
var previous_visible := true

static func filename(profile: String, track: int, laps: int) -> String:
	var folder := "user://Ghosts" if profile=="user://serie.cfg" else profile.get_basename()+"-Ghosts"
	if laps!=3:
		folder = folder.path_join(str(laps))
	return folder.path_join(FILES[track]+".GST")

# 0x42023e reads three signed words and a four-byte driver name. Two
# trailing bytes belong to the file size but not to a motion sample.
static func read_file(file_path: String, track: int) -> PackedByteArray:
	var file := FileAccess.open(file_path,FileAccess.READ)
	if not file or file.get_length()!=SIZE:
		return PackedByteArray()
	var data := file.get_buffer(SIZE)
	if data.size()!=SIZE or data.decode_u16(0)>10 or data.decode_s16(2)!=track \
			or data.decode_s16(4)<=0 or data.decode_s16(4)>30000 or data[9]!=0:
		return PackedByteArray()
	return data

static func clear(profile: String) -> void:
	for track in FILES.size():
		for laps in range(1,10):
			var file := filename(profile,track,laps)
			if FileAccess.file_exists(file) and not read_file(file,track).is_empty():
				if DirAccess.remove_absolute(file)!=OK:
					push_warning("Geisterwagen konnte nicht gelöscht werden: "+file)

func begin(profile: String, track: int, laps: int, mirror: bool) -> void:
	path = filename(profile,track,laps)
	reflected = mirror
	saved = read_file(path,track)
	if not saved.is_empty():
		best = saved.decode_s16(4)*0.01
		model = saved.decode_s16(0)
		initials = saved.slice(6,9).get_string_from_ascii()
	recording.resize(SIZE)
	recording.encode_s16(2,track)

# The Windows player faces (cos(a),sin(a)) in X/Z. Godot faces -Z.
# Keep one file in map coordinates, including when driving a mirrored course.
static func angle(value: float) -> int:
	return int(fposmod(value,TAU)*1024.0)

func cut() -> void:
	previous_time = -INF

func record(seconds: float, point: Vector3, angles: Vector3, visible: bool, progress: int) -> void:
	# Windows 0x423548 calls 0x445ca0 after each 72 Hz movement. Retain
	# even the Jolt frames that fall between successive GST samples.
	if count>=LIMIT or seconds<=previous_time:
		return
	var due := mini(LIMIT,floori(seconds*HZ+1e-6))
	var continuous := is_finite(previous_time) and previous_visible==visible \
			and point.distance_squared_to(previous_point)<=CUT_DISTANCE_SQUARED
	while count<due:
		var instant := (count+1)/float(HZ)
		var at := point
		var rotation := angles
		if continuous and instant<seconds-1e-8:
			var weight := clampf((instant-previous_time)/(seconds-previous_time),0,1)
			at = previous_point.lerp(point,weight)
			if previous_angles!=angles:
				var prior := Basis.from_euler(previous_angles)
				rotation = prior.slerp(Basis.from_euler(angles),weight).get_euler()
		_write_pose(at,rotation,visible,progress)
		count += 1
	previous_time = seconds
	previous_point = point
	previous_angles = angles
	previous_visible = visible

func _write_pose(point: Vector3, angles: Vector3, visible: bool, progress: int) -> void:
	if reflected:
		point.x = -point.x
		angles.y = -angles.y
		angles.z = -angles.z
	var pos := HEADER+count*STRIDE
	recording.encode_s16(pos,int(point.x/Grid.XZ))
	recording.encode_s16(pos+2,int(point.y/Grid.Y+LIFT+(0 if visible else HIDDEN)))
	recording.encode_s16(pos+4,int(point.z/Grid.XZ))
	recording.encode_s16(pos+6,angle(-angles.x))
	recording.encode_s16(pos+8,angle(-PI/2-angles.y))
	recording.encode_s16(pos+10,angle(-angles.z))
	recording.encode_s16(pos+12,progress)

func pose(tick: int) -> Transform3D:
	var i := HEADER+clampi(tick,0,LIMIT-1)*STRIDE
	var p := Vector3(saved.decode_s16(i)*Grid.XZ,(saved.decode_s16(i+2)-LIFT)*Grid.Y,saved.decode_s16(i+4)*Grid.XZ)
	var angles := Vector3(-saved.decode_s16(i+6)/1024.0,-PI/2-saved.decode_s16(i+8)/1024.0,-saved.decode_s16(i+10)/1024.0)
	if reflected:
		p.x = -p.x
		angles.y = -angles.y
		angles.z = -angles.z
	return Transform3D(Basis.from_euler(angles),p)

# 0x4410fe compares the stored section directly with the player's full
# score including section age. Only a strictly greater value takes first.
func place(tick: int, score: int) -> int:
	return 2 if saved.decode_s16(HEADER+clampi(tick,0,LIMIT-1)*STRIDE+12)>score else 1

# A screen texture only contains the opaque pass. Retain the five original
# meshes in vehicle coordinates so overlapping faces can tint each other.
func dress(node: Node3D, shade: ShaderMaterial, remap: Image) -> void:
	if not shade:
		return
	paint = ShaderMaterial.new()
	paint.shader = preload("ghost.gdshader")
	for key in ["cube","shades"]:
		paint.set_shader_parameter(key,shade.get_shader_parameter(key))
	var faces := PackedFloat32Array()
	for part: MeshInstance3D in node.get_children():
		part.transparency = 0
		part.material_override = paint
		part.set_instance_shader_parameter("mount",part.position)
		part.set_instance_shader_parameter("wheel",part.get_index()>0)
		var points := part.mesh.get_faces() if remap else PackedVector3Array()
		if faces.size()/12+points.size()/3>MAX_FACES:
			remap = null
			points.clear()
		for i in range(0,points.size(),3):
			var a := points[i]+part.position
			var ab := points[i+1]-points[i]
			var ac := points[i+2]-points[i]
			faces.append_array(PackedFloat32Array([a.x,a.y,a.z,float(part.get_index()>0),
					ab.x,ab.y,ab.z,0,ac.x,ac.y,ac.z,0]))
		for extra: MeshInstance3D in part.get_children():
			extra.material_override = paint
			extra.set_instance_shader_parameter("mount",part.position+extra.position)
	if remap and not faces.is_empty():
		var count_faces := faces.size()/12
		var image := Image.create_from_data(3,count_faces,false,Image.FORMAT_RGBAF,faces.to_byte_array())
		paint.set_shader_parameter("faces",ImageTexture.create_from_image(image))
		paint.set_shader_parameter("face_count",count_faces)
		paint.set_shader_parameter("remap",ImageTexture.create_from_image(remap))

func play(node: Node3D, seconds: float, score: int) -> void:
	rank = place(floori(seconds*HZ+1e-6),score)
	show_frame(node,seconds)

# Playback follows the race clock even after the player's timer stops.
# 0x417695 skips rendering once the recording buffer runs out.
func show_frame(node: Node3D, seconds: float) -> void:
	var tick := floori(seconds*HZ+1e-6)
	if tick>=LIMIT:
		node.hide()
		return
	var next := pose(tick)
	var jump := next.origin.distance_squared_to(node.position)>CUT_DISTANCE_SQUARED
	node.transform = next
	if jump:
		# Hidden samples are moved 5000 map units up. Never interpolate the return.
		node.reset_physics_interpolation()
	if paint:
		# 0x445a5f and 0x445ac8. The wheels pulse nine game ticks later in phase.
		var clock := 200.0+seconds*36
		paint.set_shader_parameter("body_mask",49+int(3*sin(clock/3)))
		paint.set_shader_parameter("wheel_mask",49+int(3*sin((clock+9)/3)))

func finish(seconds: float, car: int, name: String) -> Error:
	# 0x422220 saves only an improved total. Repeat the last pose to the
	# end of the buffer, so a slower challenger still sees it at the line.
	if count==0 or count>=LIMIT or seconds>=best or seconds<0.01 or seconds>=300:
		return OK
	recording.encode_s16(0,car)
	recording.encode_s16(4,int(seconds*100+1e-6))
	var label := name.left(3).to_ascii_buffer()
	for i in label.size():
		recording[6+i] = label[i]
	var end := HEADER+count*STRIDE
	var block := recording.slice(end-STRIDE,end)
	recording.resize(end)
	while recording.size()<SIZE-2:
		var remaining := SIZE-2-recording.size()
		recording.append_array(block if remaining>=block.size() else block.slice(0,remaining))
		if block.size()<STRIDE*1024:
			block = block+block
	recording.resize(SIZE)
	var dir := path.get_base_dir()
	var error := DirAccess.make_dir_recursive_absolute(dir)
	if error!=OK:
		return error
	var temp := path+".tmp"
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file:
		return FileAccess.get_open_error()
	if not file.store_buffer(recording):
		return ERR_FILE_CANT_WRITE
	file.close()
	error = DirAccess.rename_absolute(temp,path)
	if error==OK:
		best = recording.decode_s16(4)*0.01
	return error
