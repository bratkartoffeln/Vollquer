extends RefCounted
## High-resolution instruments use the original panel anchors and animation steps.
const Letters = preload("../classic/lettering.gd")
static var sheet: ImageTexture
static var awards: ImageTexture
static var pending: Array[Image] = []
static var task := -1
const SHEET := "res://assets/hd/dashboard.res"
const AWARDS := "res://assets/hd/awards.res"

# Older conversions have no instrument sheets. Rasterize only those on
# workers and upload on the render thread.
static func prepare() -> void:
	if sheet or task>=0:
		return
	if ResourceLoader.exists(SHEET) and ResourceLoader.exists(AWARDS):
		sheet = load(SHEET) as ImageTexture
		awards = load(AWARDS) as ImageTexture
		if sheet and awards:
			return
		sheet = null
	pending.resize(2)
	task = WorkerThreadPool.add_group_task(_raster,2)

static func _raster(i: int) -> void:
	pending[i] = build() if i==0 else build_awards()

static func bind(paint: ShaderMaterial) -> void:
	prepare()
	if not sheet:
		WorkerThreadPool.wait_for_group_task_completion(task)
		task = -1
		sheet = ImageTexture.create_from_image(pending[0])
		awards = ImageTexture.create_from_image(pending[1])
		pending.clear()
	if not paint:
		return
	paint.set_shader_parameter("awards",awards)
	paint.set_shader_parameter("dashboard",sheet)

static func build() -> Image:
	var svg := """
	<defs>
	<linearGradient id="chrome" x2="0.35" y2="1">
	<stop stop-color="#ffffff"/><stop offset=".14" stop-color="#b6cee1"/><stop offset=".29" stop-color="#384457"/>
	<stop offset=".46" stop-color="#fff"/><stop offset=".52" stop-color="#eefaff"/><stop offset=".55" stop-color="#30303a"/>
	<stop offset=".72" stop-color="#776755"/><stop offset=".91" stop-color="#fff9ef"/><stop offset="1" stop-color="#898b96"/>
	</linearGradient>
	<radialGradient id="hub" cx=".35" cy=".22" r=".76"><stop stop-color="#ffffff"/><stop offset=".4" stop-color="#acb6c8"/><stop offset=".65" stop-color="#656676"/><stop offset="1" stop-color="#232024"/></radialGradient>
	<linearGradient id="shine" x2=".22" y2="1"><stop stop-color="#fff" stop-opacity=".85"/><stop offset=".55" stop-color="#e4faff" stop-opacity=".24"/><stop offset="1" stop-color="#cdf" stop-opacity="0"/></linearGradient>
	<linearGradient id="tube"><stop stop-color="#070509"/><stop offset=".23" stop-color="#45505e"/><stop offset=".43" stop-color="#212330"/><stop offset="1" stop-color="#020203"/></linearGradient>
	<linearGradient id="gold"><stop stop-color="#895000"/><stop offset=".2" stop-color="#ffd70c"/><stop offset=".4" stop-color="#fff197"/><stop offset=".55" stop-color="#ffce05"/><stop offset="1" stop-color="#b27400"/></linearGradient>
	<radialGradient id="red" cx=".35" cy=".2" r=".75"><stop stop-color="#ff8f7a"/><stop offset=".4" stop-color="#f22713"/><stop offset="1" stop-color="#860500"/></radialGradient>
	</defs>
	<circle cx="66" cy="66" r="63" stroke="#120e0c" stroke-width="3" fill="url(#chrome)"/>
	<circle cx="66" cy="66" r="59" stroke="#08080a" stroke-width="2" fill="#12151c"/>
	<circle cx="66" cy="66" r="55" fill="#191f29"/>
	"""
	for i in 12:
		var color := "#ff2318" if i>=9 else "#148ccc"
		svg += '<g transform="rotate(%s 66 66)">' % (i*22.5)
		svg += '<path d="M66 122A56 56 0 0 1 45.6 118.1" stroke="%s" fill="none" stroke-width="6"/>' % color
		svg += '<path d="M66 124A58 58 0 0 1 45 120" stroke="#ffffff" stroke-opacity=".48" fill="none"/>'
		svg += '<path d="M63 117L63 107H69L69 117Z" fill="url(#chrome)" stroke="#050404" stroke-width="1.6"/>'
		svg += '<path d="M65 115V108" stroke="#fff" fill="none" stroke-width="1.6"/></g>'
	svg += """
	<path d="M64 86H151V127H64Z" fill="#09080b" stroke="#09080b" stroke-width="3"/>
	<rect x="66" y="85" width="85" height="41" rx="4" fill="url(#chrome)" stroke="#0a0703" stroke-width="2"/>
	<path d="M68 124L74 118H141L149 124Z" fill="#fffdf3"/>
	<path d="M68 87L74 93H141L149 87Z" fill="#79747b"/>
	<rect x="73" y="90" width="70" height="30" rx="3" fill="#110d08" stroke="#21180e" stroke-width="2"/>
	<path d="M75 92H141V96Q107 94 75 110Z" fill="url(#shine)" opacity=".42"/>
	<circle cx="16" cy="151" r="13" fill="url(#hub)" stroke="#131111" stroke-width="2"/>
	<ellipse cx="12" cy="145" rx="4.5" ry="3" fill="#fff"/>
	<path d="M7 155Q13 166 24 157" stroke="#fff" stroke-opacity=".5" fill="none"/>
	<rect x="168" y="2" width="40" height="107" rx="19" fill="url(#chrome)" stroke="#060407" stroke-width="3"/>
	<rect x="171" y="5" width="34" height="101" rx="16" stroke="#0074bc" stroke-width="2" fill="#040708"/>
	<rect x="173" y="6" width="30" height="99" rx="14" fill="url(#tube)" stroke="black" stroke-width="2"/>
	<circle cx="179" cy="27" r="3" fill="white" opacity=".8"/>
	<rect x="218" y="6" width="30" height="99" rx="14" fill="url(#gold)" stroke="#946800"/>
	"""
	for i in 9:
		svg += '<path d="M219 %dh28" stroke="#582f00" stroke-width="1.5"/>' % (16+i*10)
	for x in [173,218]:
		svg += '<g transform="translate(%d 6)"><rect x="4" y="10" width="3" height="77" rx="1.5" fill="#fff" opacity=".48"/><ellipse cx="11" cy="7" rx="5" ry="3" fill="#fff" opacity=".85"/><path d="M9 96Q24 99 27 82" stroke="#fff" stroke-opacity=".7" stroke-width="2" fill="none"/></g>' % x
	for i in 2:
		svg += '<g transform="translate(%d 134)">' % (60+i*48)
		svg += '<circle cx="22" cy="22" r="20" fill="%s" stroke="#150804" stroke-width="3"/>' % ("url(#red)" if i else "url(#hub)")
		svg += '<path d="M26 3L7 25H19L15 41L37 17H24Z" fill="%s" stroke="#241612" stroke-width="1.5"/>' % ("#ffec12" if i else "#dcc690")
		svg += '<path d="M5 22Q7 1 29 5L21 12Z" fill="url(#shine)"/><ellipse cx="11" cy="12" rx="4" ry="2.5" fill="white"/><circle cx="8" cy="19" r="1.6" fill="white"/></g>'
	svg += """
	<path d="M170 145H192V167" fill="none" stroke="url(#chrome)" stroke-width="14" stroke-linecap="round"/>
	<path d="M170 145H192V167" fill="none" stroke="#181319" stroke-width="9" stroke-linecap="round"/>
	<circle cx="222" cy="138" r="10" stroke="#1b0906" stroke-width="2" fill="url(#red)"/><ellipse cx="219" cy="133" rx="3.5" ry="2" fill="white"/><path d="M222 146Q228 145 229 140" stroke="#ffa66b" fill="none"/>
	"""
	svg += _signs()
	return Letters.raster_image(svg,256,432)

# H_signs uses the arrowhead angle to distinguish a bend, corner, sharp
# turn and hairpin. Each left-hand tile mirrors the preceding right turn.
static func _signs() -> String:
	var symbols := {
		0: "M19 44Q19 27 28 20L23 15H39V31L34 26Q27 31 27 44Z",
		2: "M14 44V39Q14 19 34 19H35V12L46 23L35 34V27H34Q22 27 22 39V44Z",
		4: "M13 42V25C13 13 24 9 32 17L36 21L42 15V32H25L30.5 26.5L26 22Q21 18 21 25V42Z",
		6: "M10 41V30C10 5 42 5 42 30V31H48L38 42L28 31H34V30C34 15 18 15 18 30V41Z",
		8: "M10 42V30Q10 26 14 24L22 19L25 24L16 30V36H40V30L31 24L34 19L42 24Q46 26 46 30V42Z",
		9: "M23 44Q23 31 16 26L11 31V15H27L22 20Q26 24 28 29Q30 24 34 20L29 15H45V31L40 26Q33 31 33 44Z",
		10: "M12 44V26Q12 18 20 21L31 30V22H25L35 11L46 22H39V34Q39 42 32 39L20 30V44Z",
		12: "M22 17Q22 11 28 11T34 17Q33 34 28 34T22 17ZM28 37A4.5 4.5 0 1 1 27.9 37Z",
		13: "M11 44V32H17C20 19 36 19 39 32H45V44Z"}
	var svg := ""
	for i in 16:
		var color := "#14943b" if i in [0,1,9] else ("#ffcf00" if i in [2,3,4,5,13] else "#e6260e")
		svg += '<g transform="translate(%d %d)">' % [(i%4)*60,192+(i/4)*60]
		svg += '<rect x="2" y="2" width="52" height="52" rx="13" fill="%s" stroke="#100e0d" stroke-width="3"/>' % color
		svg += '<path d="M6 22Q5 6 18 6H38" stroke="#fff9cd" stroke-width="3" fill="none"/>'
		svg += '<path d="M5 34V40Q5 51 18 51H39Q51 51 51 38V16" stroke="#230704" stroke-opacity=".44" stroke-width="5" fill="none"/>'
		svg += '<path d="M5 30V17Q5 5 17 5H39Q49 5 50 14Q21 14 5 30Z" fill="url(#shine)"/>'
		if i==14:
			# The original shows a car dropping nose first past a vertical
			# ledge. Keep the two wheels and cut the windows out of the roof.
			svg += """
			<g fill="#100c0b">
			<path d="M9 30H22V34L20 36V45H9Z"/>
			<g transform="translate(31 30) rotate(45)">
			<path fill-rule="evenodd" d="M-15 0V-5L-11-6L-7-11Q-6-12-4-12H3Q5-12 6-11L10-6L14-5Q16-5 16-2V0Z
				M-8-6L-5-10H-1V-6ZM1-10H4L7-6H1Z"/>
			<circle cx="-9.5" cy="0.5" r="3.6"/><circle cx="10" cy="0.5" r="3.6"/>
			</g></g>
			"""
		elif i!=15: # WRONG WAY is lettered separately by the panel.
			var mirror := not symbols.has(i)
			var flip := "translate(56 0) scale(-1 1)" if mirror else ""
			svg += '<path transform="%s" d="%s" fill="#100c0b"/>' % [flip,symbols[i-int(mirror)]]
		svg += '</g>'
	return svg

static func sprite(panel: CanvasItem, at: Vector2, src: Rect2, scale: float) -> void:
	panel.draw_texture_rect_region(sheet,Rect2(at,src.size*scale),Rect2(src.position*Letters.DIM,src.size*Letters.DIM),Color.RED)

static func controls(panel, origin: Vector2, scale: float) -> void:
	var data = panel.instruments
	var gear: Vector2 = origin+data.anchor(3)*scale
	sprite(panel,gear+Vector2(2,17)*scale,Rect2(161,136,40,40),scale)
	var lever: float = panel.lever
	var offset := Vector2(11+minf(4,lever)*5.5,26+maxf(0,4-absf(lever-4))*5.5)
	sprite(panel,gear+(offset-Vector2(12,12))*scale,Rect2(210,126,24,24),scale)
	for i in 3:
		var pos: Vector2 = [Vector2(2,0),Vector2(24,60),Vector2(24,0)][i]
		Letters.text(panel,["R","LO","HI"][i],Rect2(gear+pos*scale,Vector2(18,16)*scale),Letters.GOLD)
	var tank: Vector2 = origin+data.anchor(13)*scale
	sprite(panel,tank,Rect2(166,0,45,111),scale)
	if panel.energy>0:
		var top: int = 105-panel.energy
		sprite(panel,tank+Vector2(7,top)*scale,Rect2(218,top,30,panel.energy),scale)
	sprite(panel,origin+data.anchor(15)*scale,Rect2(60+48*int(panel.charged),134,44,44),scale)

# Separate plate for the podium, laurel wreaths and results. The three
# metallic finishes are shared by all four championship classes.
static func badge_origin(id: int) -> Vector2i:
	return Vector2i((id%6)*42,184+(id/6)*36)

static func build_awards() -> Image:
	var svg := ""
	for i in 3:
		var color: String = ["ffc418","ceddea","dd834d"][i]
		var dark := Color(color).darkened(0.65).to_html(false)
		svg += '<defs><linearGradient id="metal%d"><stop stop-color="#%s"/><stop offset=".18" stop-color="#%s"/><stop offset=".33" stop-color="#fffadf"/><stop offset=".6" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient></defs>' % [i,dark,color,color,dark]
		svg += '<g transform="translate(%d 0)" fill="url(#metal%d)" stroke="#19100a" stroke-width="1.5">' % [i*80,i]
		svg += """
		<path d="M24 13Q1 2 4 22Q7 38 32 41L30 35Q11 31 11 19Q11 14 24 20ZM56 13Q79 2 76 22Q73 38 48 41L50 35Q69 31 69 19Q69 14 56 20Z"/>
		<path d="M19 8H61Q60 37 45 45V54L55 60V64H25V60L35 54V45Q20 37 19 8Z"/>
		<rect x="17" y="5" width="46" height="6" rx="3"/>
		<path d="M28 17Q28 28 34 34" stroke="white" fill="none" stroke-width="2"/>
		<path d="M8 65H72L75 94H5Z" fill="#252127"/>
		<rect x="3" y="92" width="74" height="5" rx="2"/>
		<rect x="6" y="63" width="68" height="5" rx="2"/>
		<circle cx="40" cy="142" r="26"/>
		<circle cx="40" cy="142" r="20" fill="#221d1d"/>
		"""
		for side in [1,-1]:
			svg += '<g transform="translate(40 142) scale(%d 1)">' % side
			for j in 9:
				svg += '<path transform="rotate(%d)" d="M0 33Q4 24 14 30Q11 37 0 33Z" stroke-width=".8"/>' % (-j*18)
			svg += '</g>'
		svg += '</g>'
	for id in 12:
		var origin := badge_origin(id)
		var color: String = ["bf1710","ffce10","31811f","299cdb","cf2912","efa513","373239","1483c4","ffcb04","312b29","edeae5","49308b"][id]
		svg += '<g transform="translate(%d %d)" stroke="#120f13">' % [origin.x,origin.y]
		svg += '<ellipse cx="20" cy="17" rx="19" ry="16" fill="white"/><ellipse cx="20" cy="17" rx="17" ry="14" fill="#%s"/>' % color
		svg += '<g transform="translate(6 9)">'+(preload("../classic/menu_art.gd").EMBLEMS[id] if id<11 else '<path fill="white" d="M4 16V10Q4 -2 14 0Q24 0 24 10V16L19 13L14 16L9 13Z"/><path d="M10 6V9M18 6V9"/>')+'</g></g>'
	return Letters.raster_image(svg,256,256)

static func prize(canvas: CanvasItem, dest: Rect2, place: int, cup: bool) -> void:
	var src := Rect2((place-1)*80,0 if cup else 102,80,100 if cup else 80)
	canvas.draw_texture_rect_region(awards,dest,Rect2(src.position*Letters.DIM,src.size*Letters.DIM),Color.GREEN)
	var size := dest.size*Vector2(0.32,0.22) if cup else dest.size*0.42
	var center := dest.position+dest.size*Vector2(0.5,0.8 if cup else 0.5)
	Letters.text(canvas,str(place),Rect2(center-size/2,size),Letters.GOLD if place==1 else Letters.WHITE)
