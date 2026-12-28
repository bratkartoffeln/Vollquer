extends RefCounted
## Indexed result strips. The panel shader applies the current course palette.
const Letters = preload("../classic/lettering.gd")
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
var duel_rows := []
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

func _title(canvas: CanvasItem, label: String, x: float, y: float, width: float, style := Letters.GOLD, blue := false, height := 24.0) -> void:
	var start := Vector2(640,0)+Vector2(x-160,y)*SCALE
	Letters.bar(canvas,start,SCALE,width,blue,true,height)
	Letters.text(canvas,label,Rect2(start+Vector2(14,(height-16)*0.5)*SCALE,Vector2(width,16)*SCALE),style)

func _note(canvas: CanvasItem, label: String, y: int) -> void:
	var width := minf(480,label.length()*9)*SCALE
	Letters.text(canvas,label,Rect2(640-width/2,y*SCALE,width,13*SCALE),Letters.WHITE)

func draw_pause(canvas: CanvasItem) -> void:
	if hd_results:
		if confirming:
			_title(canvas,"NEUSTART? J/N" if pause_row==1 else "BEENDEN? J/N",58,293,176)
			return
		for row in 4:
			var style := Letters.LOCKED if row==1 and pause_retries==0 else int(row==pause_row)
			_title(canvas,["WEITER","NEUSTART","BEENDEN","CD-TITEL"][row],56,258+row*Letters.ROW_HEIGHT,[73,101,90,95][row],style,false,Letters.ROW_HEIGHT)
		_title(canvas,"ZUFbLLIG" if random_cd else "NORMAL",179,315,99,Letters.WHITE,true,Letters.ROW_HEIGHT)
		for i in maxi(0,pause_retries):
			part(canvas,207+26*i,277,Rect2(204,0,28,25))
		return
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
	var result := ImageTexture.create_from_image(Image.create_from_data(320,data.results.get_height(),false,Image.FORMAT_R8,pixels))
	result.set_meta("initials",name)
	return result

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
	if hd_results and src.size==Vector2(72,24) and src.position.y in [224,248,272,480,504,528] and limit>=x+72:
		var code := int(src.position.x)/72+4*((int(src.position.y)-224)%256/24)
		var driver: String = ["COO","BAN","VAC","ENF","RED","BUS","MON","BUG","SMO","VEG","IGN",initials][code]
		if name_strip and code==11:
			driver = name_strip.get_meta("initials","PL2")
		_title(canvas,driver,x,y,40)
		return
	src.size.x = minf(src.size.x,limit-x)
	var pos := Vector2(640,0)+Vector2(x-160,y)*SCALE
	if hd_results and src.size.y==44 and src.position.y<224 and src.position.x<204:
		var id := int(src.position.x)/51+int(src.position.y)/44*4
		if id<12:
			var area := Rect2(Vector2(preload("dashboard.gd").badge_origin(id)),Vector2(40*src.size.x/51,34))
			canvas.draw_texture_rect_region(preload("dashboard.gd").awards,Rect2(pos,src.size*SCALE),
					Rect2(area.position*Letters.DIM,area.size*Letters.DIM),Color.GREEN)
			return
	if hd_results and src.position.x in [227,228] and src.position.y>=80 and src.size.y==24 and src.size.x>=28:
		var place := int(src.position.y-80)/24+1
		Letters.text(canvas,str(place),Rect2(pos,src.size*SCALE),Letters.GOLD)
		return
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
	if hd_results:
		_note(canvas,"SIE MhSSEN MINDESTENS DEN DRITTEN",240)
		_note(canvas,"PLATZ ERREICHEN UM WEITERZUKOMMEN.",255)
		_title(canvas,"NOCHMAL",49,288,95,int(not quit_selected),false,Letters.ROW_HEIGHT)
		_title(canvas,"BEENDEN",49,307,90,int(quit_selected),false,Letters.ROW_HEIGHT)
	else:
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
	duel_rows.clear()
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
		duel_rows.append([rank,skill,names[id],value,art.width(value)])
		_bar(page,175,y,art.width(value))
		var pixels := page.get_data()
		art.caption(pixels,135-art.width(names[id])/2,y+4,names[id],art.fonts[1])
		art.caption(pixels,188,y+4,value,art.fonts[1])
		page.set_data(320,480,false,Image.FORMAT_R8,pixels)
	duel_final = ImageTexture.create_from_image(page)

func _duel_hd(canvas: CanvasItem) -> void:
	_title(canvas,"PUNKTE GESAMT",68,9,156)
	for row in duel_rows.size():
		var entry: Array = duel_rows[row]
		var rank: int = entry[0]
		var y := 210+180*row
		if rank in [0,1,2] and ceremony.hd_trophies:
			var src: Rect2i = ceremony.ROWS[entry[1]]
			src.position.x = rank*src.size.x
			var center := Vector2(640,0)+Vector2(-120,212+188*row)*SCALE
			var size := Vector2(src.size)*SCALE
			preload("dashboard.gd").prize(canvas,Rect2(center-size/2,size),rank+1,true)
		part(canvas,70,y,Rect2(227,80+rank*24,29,24))
		_title(canvas,entry[2],100,y,45)
		_title(canvas,entry[3],175,y,entry[4])
	_note(canvas,"ENTER DRhCKEN",584)

func draw(canvas: CanvasItem) -> void:
	if duel_final and hd_results and not duel_rows.is_empty():
		_duel_hd(canvas)
		return
	if duel_final:
		part(canvas,0,0,Rect2(0,0,320,480),320,duel_final)
		part(canvas,0,584,Rect2(0,432,320,12))
		return
	if celebration and ceremony.captions:
		ceremony.draw(canvas,review_age)
		if hd_results:
			_note(canvas,"ENTER DRhCKEN",580)
		else:
			part(canvas,0,580,Rect2(0,432,320,12))
		return
	if retries>=0 and has_retry():
		draw_retry(canvas)
		return
	var scored := not scores.is_empty()
	var title := 336 if not scored else (384 if ranking.is_empty() else 408)
	if hd_results:
		var label: String = {336:"STRECKENERGEBNISSE",384:"STRECKENERGEBNIS",408:"PUNKTE GESAMT"}[title]
		var w := label.length()*12
		_title(canvas,label,146-w/2,1,w)
	else:
		part(canvas,0,1,Rect2(0,title,320,24))
	if not ranking.is_empty() and not next_course and ceremony.final_prompt:
		ceremony.draw_prompt(canvas)
	elif replay or has_scores():
		var footer := 360 if replay else (372 if next_course else 432)
		if hd_results:
			_note(canvas,{360:"NOCHMAL FAHREN? (J/N)",372:"MIT ENTER GEHTS ZUR NbCHSTEN STRECKE",432:"ENTER DRhCKEN"}[footer],584)
		else:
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
			if hd_results and limit>=x+widths[j]:
				Letters.text(canvas,c,Rect2(Vector2(640,0)+Vector2(x-160,y+4)*SCALE,Vector2(widths[j],15)*SCALE),Letters.GOLD)
			else:
				part(canvas,x,y+4,Rect2(j*16,296,widths[j],15),limit)
			x += widths[j]

func set_hd(active: bool) -> void:
	hd_results = preload("hd.gd").fetch("results") if active else null
	ceremony.hd_trophies = preload("hd.gd").fetch("ceremony") if active else null
