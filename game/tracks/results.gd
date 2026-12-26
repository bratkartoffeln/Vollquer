extends RefCounted
## Indexed result strips. The panel shader applies the current course palette.
const SCALE := 720.0/600
const DIGITS := "0123456789:-"
var texture: Texture2D
var widths := PackedByteArray()
const Field = preload("field.gd")
const Instruments = preload("instruments.gd")
var field: Field
var age := 0.0
var start_time := 0.0
var replay := true

func setup(data: Instruments) -> void:
	if data.results and not texture:
		texture = ImageTexture.create_from_image(data.results)
		widths = data.digit_widths

static func clock(seconds: float) -> String:
	if seconds<0:
		return "--:--:--"
	return "%02d:%02d:%02d" % [int(seconds/60)%100,int(seconds)%60,int((seconds-int(seconds))*100)]

func reveal(row: int) -> int:
	# The Windows renderer uncovers a 320-pixel strip from the left.
	var tick := floori(age*36+1e-6)
	var start := 0
	for j in row+1:
		var arrival := field.finish_times[field.order[j]]
		if arrival<0 and not field.racers.is_empty():
			return 0
		start = maxi(start,ceili((arrival-start_time)*36-1e-6))
		if j<row:
			start += 33
	return clampi((tick-start)*10,0,320)

func part(canvas: CanvasItem, x: int, y: int, src: Rect2, limit := 320) -> void:
	if x>=limit:
		return
	src.size.x = minf(src.size.x,limit-x)
	var pos := Vector2(640,0)+Vector2(x-160,y)*SCALE
	canvas.draw_texture_rect_region(texture,Rect2(pos,src.size*SCALE),src)

func draw(canvas: CanvasItem) -> void:
	part(canvas,0,1,Rect2(0,336,320,24))
	if replay:
		part(canvas,0,584,Rect2(0,360,320,12))
	for row in field.order.size():
		var limit := reveal(row)
		if not limit:
			break
		var i := field.order[row]
		var car := field.models[i]
		var code := car if i else 11
		var y := 69+40*row
		part(canvas,1 if row%2==0 else 269,y-11,Rect2(car%4*51,car/4*44,51,44),limit)
		part(canvas,53,y,Rect2(228,80+row*24,28,24),limit)
		part(canvas,76,y,Rect2(code%4*72,224+code/4*24,72,24),limit)
		part(canvas,143,y,Rect2(0,312,127,24),limit)
		var value := clock(field.finish_times[i])
		var width := 0
		for c in value:
			width += widths[DIGITS.find(c)]
		var x := 206-width/2
		for c in value:
			var j := DIGITS.find(c)
			part(canvas,x,y+4,Rect2(j*16,296,widths[j],15),limit)
			x += widths[j]
