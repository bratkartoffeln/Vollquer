extends RefCounted
## Snake Island. Draw in the same 64-unit coordinates as the window reveals
## and light sources. The compact colour sheet needs no copy of the map atlas.
const GLASS := [68,76,77,78,79,110,111,112,115,118,122,123,124,125]
const EXTRA := [15,42,44,58,71,93,96,109,126,128,142,169]
const ARCH_RISE := 0.46
const SIDE := 256
const COLUMNS := 8
static var colours: ImageTexture
static var light: ImageTexture
static var slots := PackedInt32Array()

const DEFS := """<defs>
<linearGradient id="glass" x2="0%" y2="100%">
<stop stop-color="#132c3b"/><stop offset=".42" stop-color="#396778"/>
<stop offset=".8" stop-color="#12323c"/><stop offset="1" stop-color="#081b27"/>
</linearGradient>
<linearGradient id="wash" x2="0%" y2="100%">
<stop stop-color="#21130d" stop-opacity=".48"/><stop offset=".25" stop-color="#fff3c9" stop-opacity=".08"/>
<stop offset=".74" stop-color="#fff8de" stop-opacity=".04"/><stop offset="1" stop-color="#291812" stop-opacity=".4"/>
</linearGradient>
<linearGradient id="stone" x2="0%" y2="100%">
<stop stop-color="#fff1d1"/><stop offset=".46" stop-color="#e7cda5"/><stop offset="1" stop-color="#987754"/>
</linearGradient>
<linearGradient id="beam" x2="0%" y2="100%">
<stop stop-color="#803600"/><stop offset=".64" stop-color="#ff8200"/><stop offset="1" stop-color="#bc4200"/>
</linearGradient>
<radialGradient id="halo">
<stop stop-color="#00ff00"/><stop offset=".58" stop-color="#006000"/><stop offset="1" stop-color="#000000" stop-opacity="0"/>
</radialGradient>
</defs>"""
const GLASS_PAINT := "url(#glass)"
const STONE := "url(#stone)"
var art := ""
var mask := ""

static func bind(paint: ShaderMaterial, windows: Dictionary) -> void:
	if not colours and not new()._draw(windows):
		return
	paint.set_shader_parameter("island_slots",slots)
	paint.set_shader_parameter("island_walls",colours)
	paint.set_shader_parameter("window_mask",light)

func _draw(windows: Dictionary) -> bool:
	var ids := windows.keys()+EXTRA
	var rows := ceili(float(ids.size())/COLUMNS)
	var walls := Image.create_empty(COLUMNS*SIDE,rows*SIDE,false,Image.FORMAT_RGBA8)
	var glass := Image.create_empty(2048,2048,false,Image.FORMAT_RG8)
	slots.resize(176)
	var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64">'+DEFS
	var tile := Image.new()
	for i in ids.size():
		var id: int = ids[i]
		art = ""
		mask = ""
		_surface(id)
		for pane: Rect2i in windows.get(id,[]):
			_window(id,pane)
		if tile.load_svg_from_string(svg+art+'</svg>',SIDE/64.0)!=OK:
			return false
		var cell := Vector2i(i%COLUMNS,floori(i/float(COLUMNS)))
		walls.blit_rect(tile,Rect2i(0,0,SIDE,SIDE),cell*SIDE)
		slots[id] = i+1
		if not mask.is_empty():
			if tile.load_svg_from_string(svg+mask+'</svg>',2.0)!=OK:
				return false
			tile.convert(Image.FORMAT_RG8)
			glass.blit_rect(tile,Rect2i(0,0,128,128),Vector2i(id%16,id>>4)*128)
	walls.generate_mipmaps()
	glass.generate_mipmaps()
	colours = ImageTexture.create_from_image(walls)
	light = ImageTexture.create_from_image(glass)
	return true

static func _rect(x: float, y: float, w: float, h: float, colour: String) -> String:
	return '<rect x="%s" y="%s" width="%s" height="%s" fill="%s"/>' % [x,y,w,h,colour]

static func _path(d: String, colour: String, width: float) -> String:
	return '<path d="%s" fill="none" stroke="%s" stroke-width="%s"/>' % [d,colour,width]

func _boards(top: int, bottom: int, paint: String) -> void:
	art += _rect(0,top,64,bottom-top,paint)
	for y in range(top,bottom,4):
		art += _rect(0,y,64,0.42,"#38291f")
		art += '<g opacity=".24">'+_rect(0,y+0.48,64,0.48,"#ffdda0")
		art += _path("M0 %s q14 -1 24 0 t40 0" % (y+2),"#342115",0.26)+'</g>'

func _roof(clay: bool) -> void:
	art += _rect(0,0,64,64,"#552b24" if clay else "#3d281e")
	for row in 12:
		var y := 5.5*row
		for col in range(-1,11):
			var x := col*6.4+(row%2)*3.2
			var tone := (row*17+col*13+row*col+19)%5
			var colour: String = ["#c96541","#dc8452","#bd5436","#ca673f","#b05230"][tone] if clay else \
					["#9a6540","#a8744c","#7e4c2b","#b27e55","#855839"][tone]
			art += _rect(x,y,6.1,5,colour)
			art += _rect(x,y,6.1,0.5,"#f1a572" if clay else "#c19570")
			if clay:
				art += _rect(x+0.6,y,0.82,5,"#f59861")
				art += _rect(x+4.8,y,1.1,5,"#8c3928")
			else:
				art += _path("M%s %s l0.25 3.4" % [x+2.6,y+0.6],"#704329",0.32)

func _surface(id: int) -> void:
	if id in [42,44,58,126]:
		_roof(id in [42,58])
	elif id in [28,29,67,80]:
		_boards(0,36,"#925335")
		_boards(36,64,"#107c81")
		art += _rect(0,10,64,1.4,"#f4b655")+_rect(0,11.4,64,0.7,"#502d22")
		art += _rect(0,57,64,3,"#144342")
		if id==28:
			_door(19,14,11,45)
		elif id==67:
			art += '<path d="M22 13 Q13 32 19 61 H25 Q31 32 22 13" fill="#ffca37" stroke="#573020" stroke-width=".7"/>'
			art += _path("M18 37 L22 41 L26 37 M18 42 L22 46 L26 42","#df5137",1.3)
	elif id in GLASS or id in [93,96,15,169,109,142]:
		var metal := "#9fb6bf" if id in [93,142] else ("#98745a" if id in [110,111,124,125] else "#455462")
		art += _rect(0,0,64,64,metal)
		for i in range(0,64,16):
			art += _path("M%d 0v64 M0 %dh64" % [i,i],"#2a343a",0.48)
			art += _path("M%d 0v64 M0 %dh64" % [i+1,i+1],"#b8c0bd",0.36)
		if id in GLASS:
			art += _rect(0,4,64,52,"#192e39")
			art += _rect(0,54,64,1,"#a2b9bc")
		if id==142:
			art += _rect(3,19,58,26,"#143143")+_rect(5,42,54,0.8,"#f7bc53")
			art += _path("M8 25v13 M15 25v13 M8 31h7 M20 25h7v13h-7z M30 25h9 M34.5 25v13 M50 25h-7v13h7 M43 31h6 M54 25v13h6", "#ffe29a",1.65)
	elif id in [84,85,94,95,108,127,128,129,130]:
		var lower := id in [85,94,108]
		art += _rect(0,0,64,64,"#ae4333" if id not in [127,128,129] else "#af7754")
		for side in [0,57]:
			for y in range(0,64,8):
				art += _rect(side,y,7 if y%16 else 5.6,7.3,STONE)
		if lower:
			art += _rect(0,22,64,42,"#684236")
			for y in range(24,64,8):
				for x in range(-8 if y%16 else 0,64,16):
					art += _rect(x,y,15.4,7.35,"#986443" if (x+y)%3 else "#b78b63")
		var cornice := 21 if lower else 3
		art += _rect(0,cornice,64,4,STONE)+_rect(0,cornice+4,64,1.1,"#663523")
		art += _rect(0,59,64,4,STONE)
		if id==94 or id==128:
			_door(19,30 if lower else 15,26,34 if lower else 49)
		if id in [127,129,130]:
			art += '<path d="M11 25l9 -7 9 7z M34 25l9 -7 9 7z" fill="#e1c49c" stroke="#613b2b" stroke-width=".85"/>'
	elif id==116:
		art += _rect(0,0,64,64,"#f4e3c4")
		art += _path("M-12 64L52 0 M22 74L86 10","#24282c",14)
	else:
		_boards(0,64,"#946344" if id!=171 else "#c49b4d")
		art += _rect(0,2,64,3,STONE)+_rect(0,56,64,5,STONE)
		for side in [1,59]:
			art += _rect(side,0,4,64,"#5a3624")
	art += _rect(0,0,64,64,"url(#wash)")

func _door(x: int, y: int, w: int, h: int) -> void:
	art += _rect(x-1,y-1,w+2,h+1,STONE)+_rect(x,y,w,h,"#422820")
	for side in [x+1,x+w*0.52]:
		art += _rect(side,y+2,w*0.41,h-4,"#82402b")
		art += _rect(side+0.7,y+h*0.62,w*0.41-1.4,h*0.30,"#5f2f25")
	art += _rect(x+w*0.39,y+h*0.58,1.15,1.9,"#fbd575")

# The glass and its transmission share a path, including the arched
# fanlights. Curtains soften the room light but the meeting rails block it.
func _window(id: int, rect: Rect2i) -> void:
	var w := float(rect.size.x)
	var h := float(rect.size.y)
	var shop := id in [28,29,67,80]
	var tower := id in GLASS
	var arch := id in [84,95,87,116]
	var frame := "#b8d0d5" if tower else ("#ffb835" if shop else "#ffebc1")
	var origin := '<g transform="translate(%d %d)">' % [rect.position.x,rect.position.y]
	var shape := "M0 0H%sV%sH0Z" % [w,h]
	var bar := h*0.47
	if arch:
		bar = w*ARCH_RISE
		shape = "M0 %sA%s %s 0 0 1 %s %sV%sH0Z" % [bar,w*0.5,bar,w,bar,h]
	art += origin+'<path d="%s" fill="#261b15" stroke="#352920" stroke-width="4"/>' % shape
	art += '<path d="%s" stroke="%s" stroke-width="2.6" fill="none"/>' % [shape,frame]
	art += '<path d="%s" fill="%s" stroke="#142534" stroke-width=".7"/>' % [shape,GLASS_PAINT]
	var glow := '<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="url(#halo)"/>' % [w*0.5,h*0.5,w*0.5+5,h*0.5+5]
	var strength := 0.69+0.09*((rect.position.x+id)%4)
	mask += origin+glow+'<path d="%s" fill="url(#beam)" fill-opacity="%s" stroke="#000000" stroke-width=".7"/>' % [shape,strength]
	if tower:
		# Each office has a different length of venetian blind. Slats cut
		# the light from the upper panes and cast the same stripes outside.
		var rows := (id*3+rect.position.x)%7
		for i in rows:
			art += _rect(0,0.5+2*i,w,1.3,"#769595")
			mask += _rect(0,0.5+2*i,w,1.3,"#351900")
	if not tower and not shop and id!=116:
		var curtain := "M0 %sH%sQ%s %s 0 %sZ M%s %sH%sQ%s %s %s %sZ" % [
				bar,w*0.29,w*0.24,h*0.75,h,w,bar,w*0.71,w*0.76,h*0.75,w,h]
		art += '<path d="%s" fill="#e5c597" opacity=".58"/>' % curtain
		mask += '<path d="%s" fill="#301300" opacity=".58"/>' % curtain
	var bars := "M0 %sH%s M%s 0V%s" % [bar,w,w*0.5,h]
	if arch:
		bars += " M1 %sL%s %sL%s %s" % [bar*0.36,w*0.5,bar,w-1,bar*0.36]
	if tower or shop or arch:
		bars += " M0 %sH%s" % [h*0.72,w]
	var line := 1.1 if tower else (0.65 if shop else 0.92)
	art += _path(bars,"#263941" if tower else frame,line)
	art += _rect(-1.6,h+1,w+3.2,0.9,frame)+'</g>'
	mask += _path(bars,"#000000",line)+'</g>'
