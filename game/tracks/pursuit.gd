extends RefCounted
## High-resolution pursuit instruments. All positions are in 800 x 600 units.
const Field = preload("field.gd")
const Instruments = preload("instruments.gd")
const SCALE := 720.0/600
const Letters = preload("../classic/lettering.gd")
var hd := false
var texture: Texture2D
var field: Field
var age := 0.0
var seat := 0
var names: Array = []
var data: Instruments

func setup(source: Instruments) -> void:
	if not source.pursuit or source==data:
		return
	data = source
	texture = ImageTexture.create_from_image(data.pursuit)

func part(canvas: CanvasItem, x: int, y: int, src: Rect2) -> void:
	preload("hd.gd").draw(canvas,texture,Rect2(Vector2(x,y)*SCALE,src.size*SCALE),src)

func label(canvas: CanvasItem, message: String, y: int) -> void:
	var w := 0
	for c in message:
		w += data.pursuit_widths[clampi(c.unicode_at(0)-32,0,95)]
	var x := (480 if seat else 640)-floori(w*0.5)*SCALE
	if hd:
		Letters.text(canvas,message,Rect2(x,y*SCALE,w*SCALE,12*SCALE),Letters.GOLD)
		return
	for c in message:
		var i := clampi(c.unicode_at(0)-32,0,95)
		var width := data.pursuit_widths[i]
		if i and width:
			var src := Rect2(48+(i%12)*16,40+(i/12)*12,width,12)
			preload("hd.gd").draw(canvas,texture,Rect2(x,y*SCALE,width*SCALE,12*SCALE),src)
		x += width*SCALE

func distance(i: int) -> int:
	# 0x43ff53. The strip shows the current section within a lap.
	if field.physics_ticks<Field.Standing.GRID_TICKS:
		return 0
	if not field.racers.is_empty():
		var racer := field.racers[i]
		return int(300.0*absi(racer.section)/racer.count) if absi(racer.section)<racer.count else 0
	return int(300.0*fposmod(field.progress[i],field.line.length)/field.line.length)

func notice(initials: String) -> String:
	if field.dropped.is_empty():
		return ""
	var tick := floori((age-field.dropped_at.back())*36+1e-6)
	if tick<0 or tick>80 or tick%16>=8:
		return ""
	var i: int = field.dropped.back()
	var code := initials if i==0 else data.pursuit_text[2+field.models[i]]
	if i<names.size():
		code = names[i]
	return data.pursuit_text[1].replace("%s",code)

func _rank(canvas: CanvasItem, masks: Texture2D, x: int, y: int, src: Rect2, place: int) -> void:
	var box := Rect2(Vector2(x,y)*SCALE,src.size*SCALE)
	if hd:
		Letters.text(canvas,str(place),box,Letters.GOLD)
	else:
		preload("hd.gd").draw(canvas,masks,box,src)

func draw(canvas: CanvasItem, masks: Texture2D, initials: String) -> void:
	var player := maxi(0,seat-1)
	var rank := field.pursuit_place(player)
	var bottom := 820 if seat else 520
	var number := Rect2(256+46*(rank-1),384,46,66)
	_rank(canvas,masks,16,bottom,number,rank)
	if player in field.order and field.order.size()>1:
		part(canvas,68,bottom,Rect2(0,40,36,66))
		number.position.x = 256+46*(field.order.size()-1)
		_rank(canvas,masks,110,bottom,number,field.order.size())
	# Draw the local model on top of overlapping markers.
	preload("hd.gd").draw(canvas,masks,Rect2(Vector2(8,8)*SCALE,Vector2(7,300)*SCALE),Rect2(481,0,7,300))
	for n in range(field.models.size()-1,-1,-1):
		var i := player if n==0 else (0 if n==player else n)
		if not field.order.has(i):
			continue
		var y := 300-distance(i)
		part(canvas,5,y+5,Rect2(field.models[i]*12,0,12,17))
		if field.order.front()==i:
			part(canvas,19,y+8,Rect2(132,0,17,12))
	for j in field.dropped.size():
		var frame := 1+floori((age-field.dropped_at[j])*10.8+1e-6)
		if frame>=1 and frame<10:
			part(canvas,0,300-distance(field.dropped[j]),Rect2(frame*24,17,24,23))
	var message := notice(initials)
	if not message.is_empty():
		label(canvas,message,bottom+48)
	if field.last_driver==player:
		label(canvas,data.pursuit_text[0],bottom+64)
