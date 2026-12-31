extends RefCounted
## Hand-drawn stroke alphabet. Rasterise once at eight samples per design
## unit, then lay out the glyphs with the original German LFT advances.
const OptionArt = preload("option_art.gd")
const DIM := 8
const CELL := 16
const ROWS := 5
const AMBER := 0
const GOLD := 1
const BLUE := 2
const WHITE := 3
const LOCKED := 4
const INK := ["c78b32","ffdf13","86caff","ffffff","828590"]
const KEYS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789bch.:,!?-+/_()[]='*#%&<>@;|\\\"$^~`{}"
# German menu data codes b, c and h carry Ä, Ö and Ü.
const PATHS := {
"A":"M4 13L7.5 3H8.5L12 13M5.5 9.5H10.5",
"B":"M4.5 13V3H9Q12 3 12 5.5T9 8H5M9 8Q12.4 8 12.4 10.5T9 13H4.5",
"C":"M12 4Q11 3 8 3Q4 3 4 8T8 13Q11 13 12 12",
"D":"M4 3H7Q12 3 12 8T7 13H4Z",
"E":"M12 3H4.5V13H12M5 8H10.5",
"F":"M12 3H4.5V13M5 8H10.5",
"G":"M12 4Q11 3 8 3Q4 3 4 8T8 13Q11 13 12 12V8.5H9",
"H":"M4 3V13M12 3V13M4 8H12",
"I":"M8 3V13","J":"M11.5 3V10Q11.5 13 8 13T4 10",
"K":"M4 3V13M12 3L4 9.5M7.5 7L12 13","L":"M4 3V13H12",
"M":"M3 13V3L8 9L13 3V13","N":"M4 13V3L12 13V3",
"O":"M8 3Q12 3 12 8T8 13T4 8T8 3Z",
"P":"M4.5 13V3H9Q12 3 12 6T9 9H5",
"Q":"M8 3Q12 3 12 8T8 13T4 8T8 3ZM9 10L13 13.5",
"R":"M4 13V3H9Q12 3 12 6T9 9H4M8 9L12 13",
"S":"M11.5 4Q10 3 8 3Q4 3 4 5.4Q4 7.3 8 8T12 10.6Q12 13 8 13Q6 13 4 12",
"T":"M3.5 3H12.5M8 3V13","U":"M4 3V9.5Q4 13 8 13T12 9.5V3",
"V":"M3.5 3L7.5 13H8.5L12.5 3","W":"M2.8 3L5 13L8 6.5L11 13L13.2 3",
"X":"M4 3L12 13M4 13L12 3","Y":"M3.5 3L8 8.5L12.5 3M8 8.5V13",
"Z":"M4 3H12L4 13H12",
"0":"M8 3Q11.5 3 11.5 6V10Q11.5 13 8 13T4.5 10V6Q4.5 3 8 3Z",
"1":"M5 5L8.5 3V13M5 13H12","2":"M4 5Q5 3 8 3Q12 3 12 5.5Q12 7 9 8.5L4 12V13H12",
"3":"M4 4Q6 3 8 3Q12 3 12 5.5T8 8H7M8 8Q12 8 12 10.5T8 13Q6 13 4 12",
"4":"M10 13V3H9L3.5 10H12.5","5":"M12 3H5L4.5 7.6Q12 6 12 10T4 12",
"6":"M11 3Q4 2.5 4 9Q4 13 8 13T12 10Q12 6 4 8.5",
"7":"M4 3H12L6 13","8":"M8 8Q4.5 8 4.5 5.5T8 3T11.5 5.5T8 8Q4 8 4 10.5T8 13T12 10.5T8 8Z",
"9":"M5 13Q12 13 12 7Q12 3 8 3T4 6Q4 10 12 7.5",
"b":"M4 13L8 5.5L12 13M6 10H10M5 2.5h.2M11 2.5h.2",
"c":"M8 5.5Q12 5.5 12 9.25T8 13T4 9.25T8 5.5ZM5 2.5h.2M11 2.5h.2",
"h":"M4 5.5V10Q4 13 8 13T12 10V5.5M5 2.5h.2M11 2.5h.2",
".":"M8 12.5h.1",":":"M8 5h.1M8 11h.1",",":"M8 12l-1 2","!":"M8 3V9M8 13h.1",
"?":"M4 5Q5 3 8 3Q12 3 12 5.5Q12 7 8 9M8 13h.1","-":"M4 8H12",
"+":"M4 8H12M8 4V12","/":"M4 13L12 3","_":"M4 13H12","(":"M10 3Q4 8 10 13",
")":"M6 3Q12 8 6 13","[":"M10 3H6V13H10","]":"M6 3H10V13H6","=":"M4 6H12M4 10H12",
"'":"M8 3V5","*":"M4 5L12 11M4 11L12 5M8 3V13","#":"M6 3L5 13M11 3L10 13M3 6H13M3 10H13",
"%":"M4 13L12 3M4 4h.3M12 12h.3","&":"M12 13L5 6Q4 3 8 3Q12 3 9 6L5 9Q2 13 7 13Q10 13 12 8",
"<":"M11 3L5 8L11 13",">":"M5 3L11 8L5 13","@":"M12 12Q3 15 3 8T13 6V9H8V6H10",
";":"M8 5h.1M8 11l-1 2","|":"M8 3V13","\\":"M4 3L12 13",'"':"M6 3V5M10 3V5",
"$":"M8 2V14M11 4Q4 2 4 6L12 10Q12 14 5 12","^":"M4 7L8 3L12 7","~":"M4 9Q6 6 8 8T12 7",
"`":"M7 3L9 5","{":"M10 3H7V7L5 8L7 9V13H10","}":"M6 3H9V7L11 8L9 9V13H6"
}

static var _classic: ImageTexture
static var atlas: ImageTexture
static var rims: ImageTexture
const ROW_HEIGHT := 19.0
const CAPS := 28

static func raster(svg: String, width: int, height: int) -> ImageTexture:
	var image := raster_image(svg,width,height,true)
	return ImageTexture.create_from_image(image) if image else null

static func raster_image(svg: String, width: int, height: int, parallel := false) -> Image:
	var image := Image.new()
	var source := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">%s</svg>' % [width,height,svg]
	if image.load_svg_from_string(source,DIM)!=OK:
		return null
	if parallel:
		_fix_edges(image)
	else:
		image.fix_alpha_edges()
	image.generate_mipmaps()
	return image

static func _fix_edges(image: Image) -> void:
	# Edge colour dilation dominates rasterization of the large transparent
	# atlases. Give workers independent strips with a shared border so the
	# result at each seam is the same as for the whole image.
	const ROWS_PER_STRIP := 256
	const BORDER := 8
	var size := image.get_size()
	if size.x*size.y<2000000 or OS.get_processor_count()<=2:
		image.fix_alpha_edges()
		return
	var strips: Array[Image] = []
	for y in range(0,size.y,ROWS_PER_STRIP):
		strips.append(image.get_region(Rect2i(0,y-BORDER,size.x,ROWS_PER_STRIP+2*BORDER)))
	var task := WorkerThreadPool.add_group_task(func(i: int): strips[i].fix_alpha_edges(),strips.size(),-1,true)
	WorkerThreadPool.wait_for_group_task_completion(task)
	for i in strips.size():
		image.blit_rect(strips[i],Rect2i(0,BORDER,size.x,ROWS_PER_STRIP),Vector2i(0,i*ROWS_PER_STRIP))

static func prepare() -> void:
	if atlas:
		return
	var svg := ""
	for style in INK.size():
		var ink: String = INK[style]
		var highlight := Color(ink).lightened(0.38).to_html(false)
		svg += '<defs><linearGradient id="g%d" gradientUnits="userSpaceOnUse" x2="0" y1="2" y2="14"><stop stop-color="#%s"/><stop offset="0.48" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient></defs>' % [style,highlight,ink,Color(ink).darkened(0.14).to_html(false)]
		for i in KEYS.length():
			var c := KEYS[i]
			var offset := Vector2i(i%16,style*ROWS+i/16)*CELL
			var path: String = PATHS[c]
			svg += '<g transform="translate(%d %d)" fill="none" stroke-linecap="round" stroke-linejoin="round">' % [offset.x,offset.y]
			svg += '<path d="%s" stroke="#120905" stroke-width="4.65"/>' % path
			svg += '<path d="%s" stroke="url(#g%d)" stroke-width="2.25"/></g>' % [path,style]
	atlas = raster(svg,16*CELL,INK.size()*ROWS*CELL)
	prepare_rims()

static func prepare_rims() -> void:
	if rims:
		return
	var svg := ""
	for i in 2:
		var red := ["680505","e22616","b90909","800100"]
		var blue := ["061a57","246ce6","104091","041944"]
		var colors := blue if i else red
		svg += '<defs><linearGradient id="r%d" x2="0" y2="1">' % i
		for j in 4:
			svg += '<stop offset="%s" stop-color="#%s"/>' % [[0,0.2,0.58,1][j],colors[j]]
		svg += '</linearGradient></defs><g transform="translate(0 %d)">' % (i*26)
		for j in 3:
			var d: float = [0.0,1.35,2.45][j]
			svg += '<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="%s"/>' % [d,d,40-2*d,24-2*d,12-d,["#fff9ed","#292126","url(#r%d)"%i][j]]
		svg += '</g>'
	rims = raster(svg,40,52)

# The Classic lettering includes the solid red button behind each glyph.
# Convert its red-to-black edge into a transparent outline for captions over artwork.
static func _bitmap_font(art: OptionArt) -> ImageTexture:
	var palette := Image.create_from_data(256,1,false,Image.FORMAT_RGBA8,art.colors)
	for i in 256:
		var ink := palette.get_pixel(i,0)
		if ink.r>ink.g*3:
			palette.set_pixel(i,0,Color(0,0,0,clampf(1.0-ink.r/Color("b50000").r,0,1)))
	var sheet := Image.create(512,45,false,Image.FORMAT_RGBA8)
	for c in art.fonts[1]:
		var index: int = c.unicode_at(0)-32
		var glyph: PackedByteArray = art.fonts[1][c]
		var width := glyph.size()/15
		for p in glyph.size():
			sheet.set_pixel(index%32*16+p%width,index/32*15+p/width,palette.get_pixel(glyph[p],0))
	return ImageTexture.create_from_image(sheet)

static func bitmap_text_on(item: RID, label: String, box: Rect2, art: OptionArt) -> void:
	if not _classic:
		_classic = _bitmap_font(art)
	var scale_by := box.size.x/maxi(1,art.width(label))
	for c in label:
		var index := c.unicode_at(0)-32
		var width := art.width(c)
		box.size.x = width*scale_by
		if art.fonts[1].has(c):
			_classic.draw_rect_region(item,box,Rect2(index%32*16,index/32*15,width,15))
		box.position.x += box.size.x

static func text(canvas: CanvasItem, label: String, box: Rect2, style: int, art = null, tint := Color.MAGENTA) -> void:
	text_on(canvas.get_canvas_item(),label,box,style,art,tint)

# The loading screen draws directly into its canvas between synchronous
# build steps. Use the same glyph spacing as the regular menu draw pass.
static func text_on(item: RID, label: String, box: Rect2, style: int, art = null, tint := Color.MAGENTA) -> void:
	var total: float = art.width(label) if art else label.length()
	if total<=0:
		return
	var x := box.position.x
	for c in label:
		var w: float = box.size.x*(art.width(c) if art else 1.0)/total
		var index := KEYS.find(c)
		if index<0 and c!=" ":
			index = KEYS.find(c.to_upper())
			if index<0:
				index = KEYS.find("?")
		if index>=0:
			var src := Rect2(Vector2(index%16,style*ROWS+index/16)*CELL*DIM,Vector2.ONE*CELL*DIM)
			var width := w*1.14
			if c in "I.:!,'":
				width = minf(box.size.y,w*2.15)
			var dest := Rect2(x+(w-width)*0.5,box.position.y,width,box.size.y)
			# Magenta selects true-colour lettering in the indexed HUD shader.
			atlas.draw_rect_region(item,dest,src,tint if not art else Color.WHITE)
		x += w

static func button(menu, x: float, y: float, width: float, label: String, style: int, blue: bool) -> void:
	var zoom: float = menu.SCREEN.size.x/320
	var start: Vector2 = menu.SCREEN.position+Vector2(x-14,y)*zoom
	prepare_rims()
	bar(menu,start,zoom,width,blue,false,ROW_HEIGHT)
	var art = menu.options.prefs.art
	var w := minf(width,art.width(label))
	if w<=0:
		return
	var box := Rect2(start+Vector2(14+(width-w)*0.5,2)*zoom,Vector2(w,15)*zoom)
	if menu.hd:
		text(menu,label,box,style,art)
	else:
		# Retain the imported pixel font at low resolutions.
		var key := str(style,":",label)
		if not menu.button_captions.has(key):
			var pixels := PackedByteArray()
			pixels.resize(320*200)
			art.caption(pixels,0,0,label,art.fonts[style if style<art.fonts.size() else AMBER])
			var image: Image = art.picture(pixels).get_region(Rect2i(0,0,mini(320,art.width(label)),15))
			if menu.button_captions.size()>=128:
				menu.button_captions.clear()
			menu.button_captions[key] = ImageTexture.create_from_image(image)
		menu.draw_texture_rect(menu.button_captions[key],box,false)

static func bar(canvas: CanvasItem, start: Vector2, zoom: float, width: float, blue: bool, indexed := true, height := 24.0) -> void:
	bar_on(canvas.get_canvas_item(),start,zoom,width,blue,indexed,height)

static func bar_on(item: RID, start: Vector2, zoom: float, width: float, blue: bool, indexed := true, height := 24.0) -> void:
	for segment in [Vector3(0,0,14),Vector3(14,14,width),Vector3(26,14+width,14)]:
		var source := Rect2(segment.x,26*int(blue),12 if segment.x==14 else 14,24)
		var dest := Rect2(start+Vector2(segment.y*zoom,0),Vector2(segment.z,height)*zoom)
		rims.draw_rect_region(item,dest,Rect2(source.position*DIM,source.size*DIM),Color.BLUE if indexed else Color.WHITE)

static func bind(paint: ShaderMaterial) -> void:
	prepare()
	if paint:
		paint.set_shader_parameter("lettering",atlas)
		paint.set_shader_parameter("rims",rims)

static func column(menu, x: int, y: int, labels: Array, selected: int, blue := false, blank := -1, unlocked := -1, next_x := 0, paired_rows := 0) -> void:
	var art = menu.options.prefs.art
	for i in labels.size():
		var w: int = art.course_width(labels[i],i,labels.size()>art.COURSE_LIMITS.size()) if unlocked>=0 else clampi(art.width(labels[i]),1,304-x)
		if i<paired_rows:
			w = next_x-x-CAPS
		var style := 2*int(blue)+int(selected==i or selected<0)
		if unlocked>=0 and i>=unlocked:
			style = LOCKED
		button(menu,x if x else 160-w*0.5,y+8+ROW_HEIGHT*i,w,"" if i==blank else labels[i],style,blue)

# Preserve the measured width and colour of freely positioned hints.
# Unknown Unicode (including custom track names) keeps Godot's font fallback.
static func hint(canvas: CanvasItem, at: Vector2, value: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, limit := -1.0) -> void:
	var label := value.to_upper().replace("Ä","b").replace("Ö","c").replace("Ü","h").replace("–","-").replace("·",".")
	for c in label:
		if c!=" " and KEYS.find(c)<0:
			canvas.draw_string(ThemeDB.fallback_font,at,value,align,limit,size,color)
			return
	var w := ThemeDB.fallback_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if limit>0:
		w = minf(w,limit)
		if align==HORIZONTAL_ALIGNMENT_CENTER:
			at.x += (limit-w)/2
		elif align==HORIZONTAL_ALIGNMENT_RIGHT:
			at.x += limit-w
	text(canvas,label,Rect2(at-Vector2(0,size*0.9),Vector2(w,size*1.1)),WHITE,null,color)
