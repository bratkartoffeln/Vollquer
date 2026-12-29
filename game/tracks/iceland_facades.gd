extends "town_facades.gd"
## Cape Thor. Painted timber on turf houses, galvanised sheds at the pier
## and the glazed lantern room on the headland.
const Windows = preload("town_windows.gd")
const VESSELS := [73,74,91,149]
const EXTRA := [87,100,101,102,103,116,173]
static var village := Sheet.new()
var original: Texture2D

static func bind(paint: ShaderMaterial) -> void:
	var artist := new()
	artist.original = paint.get_shader_parameter("atlas")
	var walls := Windows.new(5).windows
	for id in VESSELS:
		walls.erase(id)
	artist.apply(paint,village,walls,EXTRA)

func _light_sheet() -> Image:
	# The crane, trawlers and freighter keep their own glass geometry
	# and the street lamps keep their original, fully lit lower caps.
	var harbour := Windows.new(5)
	for id in harbour.windows.keys():
		if id not in VESSELS:
			harbour.windows.erase(id)
	var atlas := original.get_image()
	if atlas.is_compressed():
		atlas.decompress()
	var lights := harbour._mask(atlas)
	lights.clear_mipmaps()
	lights.resize(atlas.get_width()*2,atlas.get_height()*2,Image.INTERPOLATE_NEAREST)
	return lights

func _boards(id: int) -> void:
	var tone := "#634330"
	var edge := "#b18358"
	if id in [175,188]:
		tone = "#ddd9c3"
		edge = "#fffbe9"
	elif id==172:
		tone = "#944533"
		edge = "#cf7453"
	elif id in [190,191,192]:
		tone = "#47342a"
		edge = "#976a43"
	art = _rect(0,0,64,64,"#34251f")
	for i in 16:
		var x := i*4
		art += _rect(x,0,3.7,64,tone)+_rect(x,0,0.44,64,edge)
		var dy := (19*i+id)%41
		art += '<g opacity=".24">'+_path("M%s %d q-1 6 0 11t0 12" % [x+2.2,dy],"#1f1913",0.48)+'</g>'
		if i%4==0:
			art += '<ellipse cx="%s" cy="%d" rx=".62" ry="1.46" fill="#382620"/>' % [x+1.6,dy+9]
	if id==173:
		return
	art += _rect(0,0,64,4,"#352a21")+_rect(0,3,64,1,"#e1ddc2")
	art += _rect(0,57,64,7,"#34302b")+_rect(0,56,64,1.3,edge)
	if id in [172,188]:
		var x := 24 if id==172 else 10
		art += _rect(x-2,16,23,48,"#dac7a1")+_rect(x,18,19,46,"#291e16")
		for i in 5:
			art += _rect(x+1.5+i*3.3,19,3.02,44,"#5e3620" if id==172 else "#914224")
		art += _path("M%d 27h17l-17 27h17" % (x+1),"#b5804e",2.4)
		art += _rect(x+14,39,2,2,"#f5c055")

func _shed(id: int) -> void:
	art = _rect(0,0,64,64,"#975121")
	for i in 24:
		var x := i*64.0/24
		art += _rect(x,0,2.38,64,"#e0a335")+_rect(x,0,0.53,64,"#ffd26f")
	for y in [5,51]:
		art += _rect(0,y,64,2.6,"#8a3920")+_rect(0,y,64,0.5,"#f1954c")
	art += _rect(0,58,64,6,"#646159")
	if id==116:
		art += _rect(18,9,28,55,"#514933")+_rect(20,11,24,53,"#181b1e")
		for i in 4:
			art += _rect(20,11+i*3,24,2.55,"#808485")
	elif id==117:
		art += _rect(23,28,17,36,"#453527")+_rect(25,30,13,34,"#35484c")
		art += _rect(26,31,11,9,GLASS_PAINT)+_rect(35,47,2,1.2,"#e5bf7c")

func _metal(id: int) -> void:
	var colour := "#c34a22" if id==87 else "#d89d31" if id==102 else "#b1bdbe"
	art = _rect(0,0,64,64,"#493c32")
	for x in range(0,64,4):
		art += _rect(x,0,3.55,64,colour)
		art += '<g opacity=".32">'+_rect(x,0,0.65,64,"#ffffff")+'</g>'
	for y in [0,60]:
		art += _rect(0,y,64,4,colour)+_rect(0,y,64,0.65,"#efe3c6")
		for x in [1,60]:
			art += _rect(x,y+1,3,2,"#413e34")

func _surface(id: int) -> void:
	if id in [166,187]:
		art = _rect(0,0,64,64,"#263644")+_rect(0,48,64,16,"#ad4322")
		art += _rect(0,4,64,2,"#cad1c9")+_rect(0,49,64,2,"#f39c47")
	elif id in [87,100,101,102]:
		_metal(id)
	elif id in [103,116,117]:
		_shed(id)
	elif id in [158,159]:
		art = _rect(0,0,64,64,"#ead8b5" if id==158 else "#a4947f")
		art += _rect(0,1,64,5,"#65402c")+_rect(0,6,64,1,"#fff4d3")
		art += _rect(0,52,64,12,"#564d42")
		for row in 3:
			for col in 7:
				art += _rect(11*col-5*(row%2),52.3+4*row,10.48,3.4,"#817762" if (col+row)%3 else "#6c614e")
	else:
		_boards(id)
	art += _rect(0,0,64,64,"url(#wash)")

func _window(id: int, r: Rect2i) -> void:
	var w := r.size.x
	var h := r.size.y
	var origin := '<g transform="translate(%d %d)">' % [r.position.x,r.position.y]
	var outer := "#234c4c" if id in [158,159,175,188] else "#ebe4cd"
	art += origin+_rect(-2,-2,w+4,h+5,outer)+_rect(-0.9,-1,w+1.8,h+2,"#211e1a")
	art += _rect(0,0,w,h,GLASS_PAINT)
	var bars := "M%s 0v%d M0 %sh%d" % [w*0.5,h,h*0.5,w]
	if h>18:
		bars = "M%s 0v%d M0 %sh%d M0 %sh%d" % [w*0.5,h,h/3.0,w,h*2.0/3.0,w]
	art += _path(bars,"#282722",1.24)+_path(bars,"#e3ceaf",0.54)
	art += _rect(-2.6,h+1,w+5.2,1.35,"#f2e7cb")+'</g>'
	mask += origin+'<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="url(#halo)"/>' % [w*0.5,h*0.5,w*0.85,h*0.79]
	mask += _rect(0,0,w,h,"url(#beam)")+_path(bars,"#000000",1.24)+'</g>'
