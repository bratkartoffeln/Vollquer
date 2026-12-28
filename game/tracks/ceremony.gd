extends RefCounted
## Championship ending, in 800 x 600 reference coordinates.
const Instruments = preload("instruments.gd")
const SCALE := 720.0/600
const ROWS := [Rect2i(0,0,61,103),Rect2i(0,103,61,94),
	Rect2i(0,197,69,136),Rect2i(0,333,61,93)]
var data: Instruments
var trophies: Texture2D
var hd_trophies: Texture2D
var captions: Texture2D
var final_prompt: Texture2D
var skill := -1
var place := 0
var points := 0

func setup(source: Instruments) -> void:
	if not source.ceremony or data==source:
		return
	data = source
	skill = -1
	trophies = ImageTexture.create_from_image(data.ceremony)
	var prompt := Image.create_empty(512,12,false,Image.FORMAT_R8)
	_line(prompt,data.ceremony_text[15],0,true)
	final_prompt = ImageTexture.create_from_image(prompt)

func _line(image: Image, text: String, y: int, centered := false) -> void:
	var x := 256 if centered else 188
	if centered:
		var width := 0
		for c in text:
			width += data.ceremony_widths[clampi(c.unicode_at(0)-32,0,95)]
		x -= width/2
	for c in text:
		var i := clampi(c.unicode_at(0)-32,0,95)
		var w := data.ceremony_widths[i]
		if i and w:
			image.blit_rect(data.ceremony,Rect2i((i%16)*16,426+(i/16)*12,w,12),Vector2i(x,y))
		x += w

func prepare(series: int, rank: int, score: int) -> void:
	if not trophies or (skill==series and place==rank and points==score):
		return
	skill = series
	place = rank
	points = score
	var lines := data.ceremony_text
	var title := lines[2] % lines[7+skill]
	# Compose the static lettering once. 0x43b404 reuses the class line
	# when the driver has qualified but has no overall podium place.
	var page := Image.create_empty(512,144,false,Image.FORMAT_R8)
	_line(page,lines[0],0)
	_line(page,lines[1],23)
	_line(page,title,40)
	_line(page,lines[2+place] if place<=3 else title,60)
	_line(page,lines[6] % points,80)
	if place!=1:
		_line(page,lines[12],110,true)
		_line(page,lines[13],125,true)
	elif skill<3:
		_line(page,lines[11] % lines[8+skill],120,true)
	captions = ImageTexture.create_from_image(page)

func trophy() -> Rect2i:
	if place<1 or place>3:
		return Rect2i()
	var src: Rect2i = ROWS[skill]
	src.position.x = src.size.x*(place-1)
	return src

func growth(age: float) -> float:
	return clampf(floorf(age*36+1e-6)*0.04,0,1)

func draw(canvas: CanvasItem, age: float) -> void:
	var src := trophy()
	var scale := growth(age)
	if src.has_area() and scale>0:
		var center := Vector2(640,0)+Vector2(-108,240)*SCALE
		var dest := Rect2(center-Vector2(src.size/2)*scale*SCALE,Vector2(src.size)*scale*SCALE)
		preload("hd.gd").draw(canvas,hd_trophies if hd_trophies else trophies,dest,Rect2(src))
	canvas.draw_texture_rect(captions,Rect2(Vector2(640,0)+Vector2(-256,195)*SCALE,
		Vector2(captions.get_size())*SCALE),false)

func draw_prompt(canvas: CanvasItem) -> void:
	canvas.draw_texture_rect(final_prompt,Rect2(Vector2(640,0)+Vector2(-256,584)*SCALE,
		Vector2(final_prompt.get_size())*SCALE),false)
