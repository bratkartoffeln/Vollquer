extends RefCounted
## High-resolution plates in the menu's 320 x 200 coordinate space.
const Letters = preload("lettering.gd")
static var title: ImageTexture
static var carousel: ImageTexture
static var scores: Array[ImageTexture] = []
static var lights: Array[ImageTexture] = []

# The metal stamp has squared lettering and a forward lean, unlike the buttons.
static func logo() -> ImageTexture:
	if title:
		return title
	var svg := """
	<defs><linearGradient id="red" x2="0" y2="1"><stop stop-color="#f32919"/><stop offset="1" stop-color="#940500"/></linearGradient></defs>
	<path d="M4 2H159L151 38H2L5 30H2L7 17H4L8 7Z" stroke="#1b0c07" stroke-width="2.8" fill="url(#red)"/>
	<path d="M9 4H156L149 36H5" fill="none" stroke="#ff9e38" stroke-width=".85"/>
	<g transform="translate(16 6) skewX(-11) scale(.93 .88)" fill="#fffdf3" fill-rule="evenodd">
	<path d="M0 0H15L18 3V11L15 14L18 17V25L15 28H0ZM7 5V11H11V5ZM7 17V23H11V17Z"/>
	<path d="M20 0H27V22H36V28H20ZM38 0H55V6H45V11H53V16H45V22H55V28H38ZM57 0H64V28H57ZM66 0H83V6H73V11H81V17H73V28H66Z"/>
	<path d="M85 0H92V20H96V0H103V23L100 26H88L85 23Z"/>
	"""
	for x in [105,125]:
		svg += '<path transform="translate(%d)" d="M3 0H18V6H7V10L18 15V25L15 28H0V22H11V18L0 13V3Z"/>' % x
	svg += """</g>
	<path d="M4 9H36L7 10M5 18H52L5 19M11 27H30L9 28M119 13H158L124 14M136 22H152L132 23" fill="#ca160e"/>
	<rect x="80" y="29" width="72" height="27" rx="2" fill="#ffcc07" stroke="#120f12" stroke-width="2"/>
	<rect x="82" y="31" width="68" height="23" rx="1" fill="none" stroke="#fff491"/>
	<path fill="#123d92" d="M91 34H106V38H97V41H104V45H97V51H91ZM108 34H114V46Q117 48 120 46V34H126V47Q126 52 117 52Q108 52 108 47ZM128 34H134L140 43V34H145V51H139L133 42V51H128Z"/>
	"""
	for x in [85,147]:
		for y in [34,51]:
			svg += '<circle cx="%d" cy="%d" r=".9" fill="#694200"/>' % [x,y]
	title = Letters.raster(svg,170,58)
	return title

static func controls() -> ImageTexture:
	if carousel:
		return carousel
	var svg := ""
	for flip in ["","translate(255 0) scale(-1 1)"]:
		svg += '<g transform="%s">' % flip
		for i in 4:
			svg += '<path d="M9 35L18 26V31H29V39H18V44Z" fill="#ffd713" stroke="%s" stroke-width="%d"/>' % [["#16121a","white","#16121a","#ffd713"][i],[8,6,3,0][i]]
		svg += '</g>'
	for x in [46,127,209]:
		var radius := 40 if x==127 else 27
		var face := "#c70e06" if x==127 else "#128cca"
		for i in 4:
			svg += '<ellipse cx="%d" cy="35" rx="%d" ry="%d" fill="%s"/>' % [x,radius-i,radius-6-i,["#181315","white","#181315",face][i]]
		svg += '<path d="M%d 26q6 -10 19 -10" fill="none" stroke="white" opacity=".58" stroke-width="1.2"/>' % (x-20)
	carousel = Letters.raster(svg,255,74)
	return carousel

# Small vehicle insignia below the model name. Each emblem fits a 28 x 16 plate.
const EMBLEMS := [
	'<path fill="#f3a927" d="M1 4L9 7H23V10H9L1 14ZM12 3H14V12H12ZM17 3H19V12H17Z"/>',
	'<path fill="#ffe841" d="M1 8Q16 16 24 1H27Q22 22 1 11Z"/>',
	'<path fill="white" d="M4 13L2 3Q14 -1 26 3L24 13Z"/><path fill="#f52e18" stroke="none" d="M12 3H16V6H19V10H16V13H12V10H9V6H12Z"/>',
	'<path fill="#c4d5dc" d="M3 2L14 0L25 2L23 10L14 16L5 10Z"/><path fill="#41536d" d="M14 2L16 6L21 6L17 9L18 13L14 10L10 13L11 9L7 6L12 6Z"/>',
	'<path fill="#ffb310" d="M2 12Q8 10 5 5L12 7L13 1L19 6L27 3Q23 19 2 12Z"/>',
	'<path fill="#2881dd" d="M1 9L16 5L27 10L11 16Z"/><path fill="#dd3219" d="M1 6L16 1L27 6L11 12Z"/><path stroke="white" d="M5 6L10 4"/>',
	'<path fill="#333" d="M3 6L17 0L25 4L25 10L11 16L3 12Z"/><path stroke="#eee" fill="none" d="M7 5L13 8L12 14M12 3L18 6L17 12M17 1L23 4L22 10"/>',
	'<ellipse fill="#282422" cx="14" cy="8" rx="8" ry="7"/><path stroke="white" d="M10 6H12M16 6H18"/><path fill="none" d="M6 6L2 3M6 10L2 13M22 6L26 3M22 10L26 13"/>',
	'<path fill="#f7e4ba" d="M1 11L23 5L25 10L3 16Z"/><path fill="none" stroke="#fff" d="M3 10Q8 7 3 4T6 1"/>',
	'<rect x="7" y="1" width="14" height="14" rx="3" fill="white"/><path stroke-width="2.5" d="M10 4h1M14 8h1M17 12h1"/>',
	'<path fill="#ffe01e" d="M16 0L4 10H12L10 16L24 6H15Z"/>']

static func build_scores(image: Image) -> void:
	if not scores.is_empty():
		return
	if image.is_compressed():
		image.decompress()
	for id in 11:
		# Read lengths directly from the imported badge, including the bonus cars.
		var top := id*61
		var paint := image.get_pixel(57,26+top).to_html(false)
		var base := image.get_pixel(149,7+top).to_html(false)
		var svg := ""
		for j in 4:
			svg += '<rect x="%d" y="%d" width="%d" height="%d" rx="%d" fill="#%s"/>' % [j,j,184-2*j,57-2*j,28-j,["110d0b","ffffff","181412",paint][j]]
		for row in 4:
			var y := 12+11*row
			var width := 0
			for x in range(63,114):
				var color := image.get_pixel(x,top+y)
				if color.b>color.r+0.19 and color.b>0.38:
					width = x-63
			svg += '<rect x="62" y="%d" width="51" height="8" rx="4" fill="#161519" stroke="black"/>' % (y-4)
			svg += '<rect x="63" y="%d" width="%d" height="6" rx="3" fill="#128bcf"/>' % [y-3,width]
			svg += '<rect x="65" y="%d" width="%d" height="1" fill="#6ddfff"/>' % [y-2,maxi(0,width-4)]
		for j in 4:
			svg += '<ellipse cx="149" cy="28.5" rx="%d" ry="%d" fill="#%s"/>' % [33-j,28-j,["110d0b","ffffff","191314",base][j]]
		svg += '<g transform="translate(135 33)" stroke="#211300" stroke-width=".8" stroke-linejoin="round">'+EMBLEMS[id]+'</g>'
		scores.append(Letters.raster(svg,186,61))

static func showroom(menu, zoom: float) -> void:
	var scale: float = menu.preview.badge_scale()
	if scale>0.001:
		if scores.is_empty():
			build_scores(load("res://assets/menu/ratings.png").get_image())
		var id: int = menu.preview.badge()
		var unit := zoom*scale
		var origin: Vector2 = menu.SCREEN.position+Vector2(160,89.5)*zoom-Vector2(93,30.5)*unit
		menu.draw_texture_rect(scores[id],Rect2(origin,Vector2(186,61)*unit),false)
		var name := preload("option_art.gd").name_label(menu.host.fleet.names[id])
		var words := name.split(" ",false,1)
		for j in words.size():
			var w := minf(50,words[j].length()*9)
			var box := Rect2(origin+Vector2(149-w/2,12+j*11-(words.size()-1)*4)*unit,Vector2(w,12 if words.size()>1 else 16)*unit)
			Letters.text(menu,words[j],box,Letters.WHITE,menu.options.prefs.art)
		for row in 4:
			var label: String = ["ACC","TURBO","SPEED","GRIP"][row]
			var w := label.length()*8
			Letters.text(menu,label,Rect2(origin+Vector2(56-w,6+row*11)*unit,Vector2(w,12)*unit),Letters.GOLD,menu.options.prefs.art)
	menu.draw_texture_rect(controls(),Rect2(menu.SCREEN.position+Vector2(32,122)*zoom,Vector2(255,74)*zoom),false)

static func traffic_light(state: int) -> ImageTexture:
	if lights.is_empty():
		for phase in 4:
			var svg := '<rect x="6" y="5" width="92" height="23" rx="8" fill="#161314"/>'
			for i in 3:
				var active := phase==3 if i==2 else phase<3 and phase>i
				var color := Color(["ff1f05","ffcf06","26fa35"][i])
				if not active:
					color = color.darkened(0.69)
				var x := 18+34*i
				svg += '<circle cx="%d" cy="16.5" r="14.5" fill="#%s" stroke="#090607" stroke-width="3"/>' % [x,color.to_html(false)]
				svg += '<circle cx="%d" cy="16" r="11" fill="#%s"/>' % [x,color.lightened(0.28 if active else 0.06).to_html(false)]
				svg += '<ellipse cx="%d" cy="10" rx="3.6" ry="2.3" fill="#fff" opacity=".55"/>' % (x-4)
			lights.append(Letters.raster(svg,104,33))
	return lights[state]
