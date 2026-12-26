extends Resource
## H_pan1, H_pan2 and H_signs share the same 8-bit panel renderer.
@export var windows: PackedInt32Array
@export var positions: PackedInt32Array
@export var labels: PackedInt32Array
@export var masks: Image
@export var laurels: Image
@export var tables: Array[Image] = []
@export var fills: PackedByteArray

func read_file(path: String) -> bool:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file:
		return false
	var version := file.get_buffer(4).get_string_from_ascii()
	var size := 4+560+112+32+1024*512+7*(1+256*256*3)
	if version=="VQP2":
		size += 267*84
	if version not in ["VQP1","VQP2"] or file.get_length()!=size:
		return false
	windows = file.get_buffer(560).to_int32_array()
	positions = file.get_buffer(112).to_int32_array()
	labels = file.get_buffer(32).to_int32_array()
	masks = Image.create_from_data(1024,512,false,Image.FORMAT_R8,file.get_buffer(1024*512))
	tables.clear()
	fills.clear()
	for i in 7:
		fills.append(file.get_8())
		tables.append(Image.create_from_data(256,256,false,Image.FORMAT_RGB8,file.get_buffer(256*256*3)))
	laurels = null
	if version=="VQP2":
		laurels = Image.create_from_data(267,84,false,Image.FORMAT_R8,file.get_buffer(267*84))
	return true

func rect(slot: int) -> Rect2:
	var offset := 256 if slot>=4 and slot<=12 else 0
	var j := slot*4
	return Rect2(offset+windows[j],windows[j+1],windows[j+2],windows[j+3])

func anchor(i: int) -> Vector2:
	return Vector2(positions[i],positions[i+1])
