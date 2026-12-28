extends Resource
## H_pan1, H_pan2 and H_signs share the same 8-bit panel renderer.
@export var windows: PackedInt32Array
@export var positions: PackedInt32Array
@export var labels: PackedInt32Array
@export var masks: Image
@export var laurels: Image
@export var results: Image
@export var pursuit: Image
@export var pursuit_text: PackedStringArray
@export var pursuit_widths: PackedByteArray
@export var ceremony: Image
@export var ceremony_text: PackedStringArray
@export var ceremony_widths: PackedByteArray
@export var cameras := PackedFloat32Array()
@export var digit_widths: PackedByteArray
@export var tables: Array[Image] = []
@export var fills: PackedByteArray

func read_file(path: String) -> bool:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file:
		return false
	var version := ["","VQP1","VQP2","VQP3","VQP4","VQP5","VQP6","VQP7","VQP8","VQP9"].find(file.get_buffer(4).get_string_from_ascii())
	if version<1:
		return false
	var height := [0,0,0,384,384,552,750,750,1098,1098][version] as int
	var size := 4+560+112+32+1024*512+7*(1+256*256*3)
	if version>=2:
		size += 267*84
	if version>=3:
		size += 12+320*height
	if version>=4:
		size += 420 if version>=5 else 140
	if version>=7:
		size += 256*512+96+16*100
	if version>=9:
		size += 256*160+96+13*32
	if file.get_length()!=size:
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
	if version>=2:
		laurels = Image.create_from_data(267,84,false,Image.FORMAT_R8,file.get_buffer(267*84))
	results = null
	digit_widths.clear()
	if version>=3:
		digit_widths = file.get_buffer(12)
		for w in digit_widths:
			if w<1 or w>16:
				return false
		results = Image.create_from_data(320,height,false,Image.FORMAT_R8,file.get_buffer(320*height))
	cameras.clear()
	if version>=4:
		cameras = file.get_buffer(420 if version>=5 else 140).to_float32_array()
		for value in cameras:
			if not is_finite(value):
				return false
	ceremony = null
	ceremony_widths.clear()
	ceremony_text.clear()
	if version>=7:
		ceremony = Image.create_from_data(256,512,false,Image.FORMAT_R8,file.get_buffer(256*512))
		ceremony_widths = file.get_buffer(96)
		for w in ceremony_widths:
			if w>16:
				return false
		for i in 16:
			var line := file.get_buffer(100).get_string_from_ascii()
			if line.is_empty():
				return false
			ceremony_text.append(line)
	pursuit = null
	pursuit_text.clear()
	pursuit_widths.clear()
	if version>=9:
		pursuit = Image.create_from_data(256,160,false,Image.FORMAT_R8,file.get_buffer(256*160))
		pursuit_widths = file.get_buffer(96)
		for w in pursuit_widths:
			if w>16:
				return false
		for i in 13:
			var line := file.get_buffer(32).get_string_from_ascii()
			if line.is_empty() or (i==1 and not line.begins_with("%s ")):
				return false
			pursuit_text.append(line)
	return true

# The six rows below the trophies contain the original small.LFT glyphs.
func small_caption(image: Image, text: String, x: int, y: int) -> void:
	for c in text:
		var i := clampi(c.unicode_at(0)-32,0,95)
		var w := ceremony_widths[i]
		if i and w:
			image.blit_rect(ceremony,Rect2i((i%16)*16,426+(i/16)*12,w,12),Vector2i(x,y))
		x += w

func version_label(version: String) -> ImageTexture:
	if not ceremony or tables.is_empty():
		return null
	var width := 0
	for c in version:
		var advance := ceremony_widths[clampi(c.unicode_at(0)-32,0,95)]
		if not advance:
			return null
		width += advance
	var indices := Image.create_empty(width,12,false,Image.FORMAT_R8)
	small_caption(indices,version,0,0)
	var label := Image.create_empty(width,12,false,Image.FORMAT_RGBA8)
	for y in 12:
		for x in width:
			var ink := indices.get_pixel(x,y).r8
			if ink:
				# PAN indices 1–5 darken the moving background along glyph edges.
				var color := Color(0,0,0,ink/6.0) if ink<=5 else tables[0].get_pixel(0,ink)
				label.set_pixel(x,y,color)
	label.resize(width*2,24,Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(label)

func rect(slot: int) -> Rect2:
	var offset := 256 if slot>=4 and slot<=12 else 0
	var j := slot*4
	return Rect2(offset+windows[j],windows[j+1],windows[j+2],windows[j+3])

func anchor(i: int) -> Vector2:
	return Vector2(positions[i],positions[i+1])
