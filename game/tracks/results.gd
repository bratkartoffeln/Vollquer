extends RefCounted
## Indexed result strips. The panel shader applies the current course palette.
const SCALE := 720.0/600
const DIGITS := "0123456789:-"
var texture: Texture2D
var hd_results: Texture2D

var atlas: Image
var second_name: Texture2D
# The ghost has a dedicated badge in N_sysgfx.pic, not a second physics body.
const GHOST_BADGE := 11
var ghost_time := INF
var trial_order: Array[int] = []
var initials := "PL1"
var widths := PackedByteArray()
const Field = preload("field.gd")
const Instruments = preload("instruments.gd")
var field: Field
var age := 0.0
var start_time := 0.0
var replay := true
var pursuit := false
var next_course := false
var celebration := false
var ceremony := preload("ceremony.gd").new()
var duel_final: Texture2D
var retries := -1
var quit_selected := false
var review_age := 0.0
var scores: Array = []
var ranking: Array = []

var pause_row := -1
var pause_retries := -1
var confirming := false
var random_cd := false

func has_pause() -> bool:
	return texture!=null and texture.get_height()>=1098

func draw_pause(canvas: CanvasItem) -> void:
	if confirming:
		part(canvas,0,293,Rect2(0,1050 if pause_row==1 else 1074,320,24))
		return
	# 0x43883f centres a 320 x 100 strip over the frozen race.
	for row in 4:
		var style := 2 if row==1 and pause_retries==0 else int(row==pause_row)
		var y := 8+row*19
		part(canvas,0,250+y,Rect2(0,750+100*style+y,180 if row==3 else 200,24 if row==3 else 19))
	part(canvas,180,315,Rect2(180,915 if random_cd else 815,140,24))
	for i in maxi(0,pause_retries):
		part(canvas,207+26*i,277,Rect2(204,0,28,25))

func has_scores() -> bool:
	return texture!=null and texture.get_height()>=552

func has_retry() -> bool:
	return texture!=null and texture.get_height()>=750

func setup(data: Instruments) -> void:
	ceremony.setup(data)
	atlas = data.results
	# Saved initials can create the personalised texture before the first track binds.
	widths = data.digit_widths
	if data.results and not texture:
		texture = ImageTexture.create_from_image(data.results)

func set_initials(data: Instruments, art, name: String) -> void:
	if name==initials or not data or not data.results or data.results.get_height()<552:
		return
	texture = name_texture(data,art,name)
	initials = name

func name_texture(data: Instruments, art, name: String) -> Texture2D:
	# Keep the resource shared by other views unchanged. Only the two
	# player strips in this board's local copy use the new initials.
	var pixels := data.results.get_data()
	for y in [272,528]:
		for j in 24:
			var start: int = (y+j)*320+232
			for i in 40:
				pixels[start+i] = art.frames[0][0x9340+j]
		var center := 253 if y==272 else 251
		art.caption(pixels,center-art.width(name)/2,y+4,name,art.fonts[1])
	return ImageTexture.create_from_image(Image.create_from_data(320,data.results.get_height(),false,Image.FORMAT_R8,pixels))

func clear_trial() -> void:
	trial_order.clear()
	ghost_time = INF
	second_name = null

func compare_trial(data: Instruments, art, name: String, previous: float, current: float) -> void:
	# 0x439f10. A tie keeps the saved run in front.
	ghost_time = previous
	trial_order.assign([0,1] if current<previous else [1,0])
	if data and data.results and data.results.get_height()>=552 and art:
		second_name = name_texture(data,art,name)

func result_time(i: int) -> float:
	return ghost_time if i==1 and not trial_order.is_empty() else field.finish_times[i]

static func clock(seconds: float) -> String:
	if seconds<0:
		return "--:--:--"
	return "%02d:%02d:%02d" % [int(seconds/60)%100,int(seconds)%60,int((seconds-int(seconds))*100)]

func reveal(row: int) -> int:
	# The Windows renderer uncovers a 320-pixel strip from the left.
	var tick := floori(age*36+1e-6)
	if not scores.is_empty():
		return 320
	var start := 0
	for j in row+1:
		# 0x43c079 gates the second strip on whole ghost seconds.
		var arrival: float
		if trial_order.is_empty():
			arrival = field.finish_times[field.order[j]]
		else:
			arrival = floorf(ghost_time) if j==1 else result_time(trial_order[0])
		if arrival<0 and not field.racers.is_empty():
			return 0
		start = maxi(start,ceili((arrival-start_time)*36-1e-6))
		if j<row:
			start += 33
	return clampi((tick-start)*10,0,320)

func part(canvas: CanvasItem, x: int, y: int, src: Rect2, limit := 320, name_strip: Texture2D = null) -> void:
	if x>=limit:
		return
	src.size.x = minf(src.size.x,limit-x)
	var pos := Vector2(640,0)+Vector2(x-160,y)*SCALE
	var page := name_strip if name_strip else texture
	# Personalised name strips retain the user’s initials.
	if hd_results and not name_strip and not src.intersects(Rect2(232,272,40,24)) and not src.intersects(Rect2(232,528,40,24)):
		page = hd_results
	preload("hd.gd").draw(canvas,page,Rect2(pos,src.size*SCALE),src)

# 0x435609 increases the angle by 0.1 for each of the first 16 ticks.
func game_over_y() -> int:
	var tick := mini(16,floori(review_age*36+1e-6))
	return roundi(sin(0.1*tick)*360-51)

func draw_retry(canvas: CanvasItem) -> void:
	if not retries:
		part(canvas,84,game_over_y(),Rect2(0,700,153,50))
		return
	part(canvas,0,240,Rect2(0,552,320,27))
	part(canvas,0,280,Rect2(0,642 if quit_selected else 584,320,58))
	for i in retries:
		part(canvas,186+25*i,288,Rect2(204,0,28,25))

# Use the end caps and fill from the points window in the result atlas.
func _bar(page: Image, x: int, y: int, width: int) -> void:
	page.blit_rect(atlas,Rect2i(3,448,13,24),Vector2i(x,y))
	for j in 24:
		page.fill_rect(Rect2i(x+13,y+j,width,1),atlas.get_pixel(16,448+j))
	page.blit_rect(atlas,Rect2i(38,448,16,24),Vector2i(x+13+width,y))

# 0x43b820 builds a separate 320 x 480 indexed page for the two humans.
# Rank and trophy refer to the full field, including the four AI drivers.
func prepare_duel_final(skill: int, art, names: PackedStringArray) -> void:
	var page := Image.create_empty(320,480,false,Image.FORMAT_R8)
	page.blit_rect(atlas,Rect2i(0,408,320,24),Vector2i(0,9))
	for row in 2:
		var id := row if scores[0]>=scores[1] else 1-row
		var rank := ranking.find(id)
		var y := 210+180*row
		if rank<3 and ceremony.trophies:
			var src: Rect2i = ceremony.ROWS[skill]
			src.position.x = rank*src.size.x
			var center := Vector2i(40,212+188*row)
			var corner := center-src.size/2
			# The original blit skips the top scanline and the right edge.
			src.position.y += 1
			src.size -= Vector2i.ONE
			page.blit_rect(ceremony.data.ceremony,src,corner)
		page.blit_rect(atlas,Rect2i(227,80+rank*24,29,24),Vector2i(70,y))
		_bar(page,100,y,45)
		var value := "%d PUNKT." % scores[id]
		_bar(page,175,y,art.width(value))
		var pixels := page.get_data()
		art.caption(pixels,135-art.width(names[id])/2,y+4,names[id],art.fonts[1])
		art.caption(pixels,188,y+4,value,art.fonts[1])
		page.set_data(320,480,false,Image.FORMAT_R8,pixels)
	duel_final = ImageTexture.create_from_image(page)

func draw(canvas: CanvasItem) -> void:
	if duel_final:
		part(canvas,0,0,Rect2(0,0,320,480),320,duel_final)
		part(canvas,0,584,Rect2(0,432,320,12))
		return
	if celebration and ceremony.captions:
		ceremony.draw(canvas,review_age)
		part(canvas,0,580,Rect2(0,432,320,12))
		return
	if retries>=0 and has_retry():
		draw_retry(canvas)
		return
	var scored := not scores.is_empty()
	var title := 336 if not scored else (384 if ranking.is_empty() else 408)
	part(canvas,0,1,Rect2(0,title,320,24))
	if not ranking.is_empty() and not next_course and ceremony.final_prompt:
		ceremony.draw_prompt(canvas)
	elif replay or has_scores():
		var footer := 360 if replay else (372 if next_course else 432)
		part(canvas,0,584,Rect2(0,footer,320,12))
	if pursuit:
		# In pursuit, places fill from the bottom. No time window.
		for row in field.models.size():
			var i := field.pursuit_result(row+1)
			if i<0:
				continue
			var car := field.models[i]
			var code := 11 if i==0 or (i==1 and second_name) else car
			var y := 69+40*row
			part(canvas,59 if row%2==0 else 211,y-11,Rect2(car%4*51,car/4*44,51,44))
			part(canvas,113,y,Rect2(228,80+row*24,28,24))
			part(canvas,136,y,Rect2(code%4*72,224+code/4*24,72,24),320,second_name if i==1 else null)
		return
	var rows := field.order if ranking.is_empty() else ranking
	if not trial_order.is_empty():
		rows = trial_order
	var shift := 34 if scored else 0
	for row in rows.size():
		var limit := reveal(row)
		if not limit:
			break
		var i: int = rows[row]
		var car := GHOST_BADGE if i==1 and not trial_order.is_empty() else field.models[i]
		var code := 11 if i==0 or (i==1 and second_name) else car
		var y := 69+40*row
		var badge := (34 if row%2==0 else 235) if scored else (1 if row%2==0 else 269)
		part(canvas,badge,y-11,Rect2(car%4*51,car/4*44,51,44),limit)
		part(canvas,53+shift,y,Rect2(228,80+row*24,28,24),limit)
		var name_y := 480 if scored else 224
		part(canvas,112 if scored else 76,y,Rect2(code%4*72,name_y+code/4*24,72,24),limit,second_name if i==1 else null)
		if scored:
			part(canvas,180,y,Rect2(0,448,54,24),limit)
		else:
			part(canvas,143,y,Rect2(0,312,127,24),limit)
		var value := str(scores[i]) if scored else clock(result_time(i))
		var width := 0
		for c in value:
			width += widths[DIGITS.find(c)]
		var x := (207 if scored else 206)-width/2
		for c in value:
			var j := DIGITS.find(c)
			part(canvas,x,y+4,Rect2(j*16,296,widths[j],15),limit)
			x += widths[j]

func set_hd(active: bool) -> void:
	hd_results = preload("hd.gd").fetch("results") if active else null
	ceremony.hd_trophies = preload("hd.gd").fetch("ceremony") if active else null
