extends Resource
## Variable-length menu columns assembled from the local LFT fonts and frame.
@export_storage var words := []
@export_storage var settings := {}
@export_storage var colors := PackedByteArray()
@export_storage var frames: Array[PackedByteArray] = []
@export_storage var fonts := []

func read_file(path: String) -> bool:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file:
		return false
	var info = JSON.parse_string(file.get_buffer(file.get_32()).get_string_from_ascii())
	if not info is Array or info.size()!=2 or info[0].size()!=17:
		return false
	words = info[0]
	settings = info[1]
	colors = file.get_buffer(1024)
	for i in 2:
		frames.append(file.get_buffer(0x9358))
	for i in 5:
		if i==4 and file.get_position()==file.get_length():
			break # Earlier conversions only embedded the four option fonts.
		var font := {}
		for code in range(33,127):
			var w := file.get_8()
			if w>16:
				return false
			if w:
				font[String.chr(code)] = file.get_buffer(15*w)
		fonts.append(font)
	return file.get_position()==file.get_length() and file.get_error()==OK

# The German menu font stores accented letters in lower-case slots.
static func name_label(text: String) -> String:
	return text.strip_edges().replace("ß","SS").to_upper().replace("Ä","b").replace("Ü","h").replace("Ö","c")

# At x=34 leave room for the end cap and the curved map edge at x=193.
const COURSE_LIMITS := [177,150,143,141,142,150,170]
const EXTENDED_LIMIT := 140

func course_width(text: String, row: int, extended := false) -> int:
	return clampi(width(text),1,EXTENDED_LIMIT if extended else COURSE_LIMITS[row])

func course_caption(text: String, row: int, extended := false) -> String:
	var limit := int((EXTENDED_LIMIT if extended else COURSE_LIMITS[row])*1.4)
	if width(text)<=limit:
		return text
	var short := ""
	for c in text:
		if width(short+c+"...")>limit:
			break
		short += c
	return short.strip_edges()+"..."

func width(text: String) -> int:
	var size := 0
	for c in text:
		size += fonts[1][c].size()/15 if fonts[1].has(c) else 5
	return size

func caption(sheet: PackedByteArray, x: int, y: int, title: String, font: Dictionary, end := 320) -> void:
	# Fit longer widescreen values inside the original end caps.
	var start_x := x
	var width_px := width(title)
	var fit := minf(1.0,float(end-x)/maxi(1,width_px))
	var advance := 0
	for c in title:
		if not font.has(c):
			advance += 5
			continue
		var glyph: PackedByteArray = font[c]
		var w := glyph.size()/15
		x = start_x+roundi(advance*fit)
		advance += w
		var drawn := start_x+roundi(advance*fit)-x
		for j in 15:
			var start := (j+y)*320+x
			for i in drawn:
				sheet[start+i] = glyph[j*w+int((i+0.5)*w/drawn)]

# The joints are stored upside down in menubkg.dat.
func corner(sheet: PackedByteArray, frame: PackedByteArray, x: int, y: int, offset: int, w := 16, lower: PackedByteArray = PackedByteArray()) -> void:
	for j in 19:
		# 0x4017bb switches palettes after scanline ten at a two-colour joint.
		if j==10 and not lower.is_empty():
			frame = lower
		var start := offset+(18-j)*w
		var dest := (j+y)*320+x
		for i in w:
			var pixel := frame[start+i]
			if pixel and x+i>=0 and x+i<320:
				sheet[dest+i] = pixel

func column(x: int, y: int, titles: Array, selected: int, blue: bool, blank := -1, unlocked := -1) -> PackedByteArray:
	var sheet := PackedByteArray()
	sheet.resize(320*205)
	var frame := frames[int(blue)]
	var left := PackedInt32Array()
	var right := PackedInt32Array()
	for row in titles.size():
		var w := course_width(titles[row],row,titles.size()>COURSE_LIMITS.size()) if unlocked>=0 else clampi(width(titles[row]),1,304-x)
		var start := x if x else 160-w/2
		left.append(start)
		right.append(start+w)
		for j in 24:
			var pos := (y+8+row*19+j)*320+start
			for p in w:
				sheet[pos+p] = frame[0x9340+j]
	corner(sheet,frame,left[0]-16,y,0)
	corner(sheet,frame,right[0],y,0x130)
	for i in range(1,titles.size()):
		var top := y+19*i
		var dl := left[i-1]-left[i]
		var dr := right[i-1]-right[i]
		if absi(dl)<=13:
			var joint := 0x4c0 if dl>=0 else 0x23a0
			corner(sheet,frame,maxi(left[i-1],left[i])-32,top,joint+absi(dl)*32*19,32)
		else:
			if dl<0:
				corner(sheet,frame,left[i-1]-16,top,0x260)
				corner(sheet,frame,left[i]-13,top,0x8e80)
			else:
				corner(sheet,frame,left[i-1]-13,top,0x90e0)
				corner(sheet,frame,left[i]-16,top,0)
		if absi(dr)<=15:
			var joint := 0x44e0 if dr>=0 else 0x6880
			corner(sheet,frame,mini(right[i-1],right[i]),top,joint+absi(dr)*32*19,32)
		else:
			corner(sheet,frame,right[i-1],top,0x390 if dr>0 else 0x9210)
			corner(sheet,frame,right[i],top,0x8fb0 if dr>0 else 0x130)
	corner(sheet,frame,left[-1]-16,y+19*titles.size(),0x260)
	corner(sheet,frame,right[-1],y+19*titles.size(),0x390)
	for i in titles.size():
		if i!=blank:
			var ink := 2*int(blue)+int(i==selected or selected<0)
			if unlocked>=0 and i>=unlocked:
				ink = 4 if fonts.size()>4 else 0
			caption(sheet,left[i],y+12+i*19,titles[i],fonts[ink],right[i])
	sheet.resize(64000)
	return sheet

func picture(indices: PackedByteArray) -> Image:
	var pixels := PackedByteArray()
	pixels.resize(64000*4)
	for i in indices.size():
		var value := indices[i]*4
		if value:
			for j in 4:
				pixels[4*i+j] = colors[value+j]
	return Image.create_from_data(320,200,false,Image.FORMAT_RGBA8,pixels)
