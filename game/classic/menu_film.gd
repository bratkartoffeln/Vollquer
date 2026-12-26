extends Resource
## Indexed PNGs in PSQ order. Only the displayed image is expanded to RGB.
@export_storage var frames: Array[PackedByteArray] = []

func read_file(path: String) -> bool:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file:
		return false
	var count := file.get_32()
	if count==0 or count>4096:
		return false
	frames.clear()
	for i in count:
		var length := file.get_32()
		if length<32 or length>100000 or length>file.get_length()-file.get_position():
			return false
		frames.append(file.get_buffer(length))
	return file.get_position()==file.get_length()

func picture(index: int) -> Image:
	var image := Image.new()
	if image.load_png_from_buffer(frames[index])!=OK or image.get_size()!=Vector2i(320,200):
		return null
	return image
