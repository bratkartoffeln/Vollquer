extends Control
## Locally converted indexed panels and frame strips.
const Level = preload("level.gd")
const Dashboard = preload("dashboard.gd")
const Letters = preload("../classic/lettering.gd")
var hd := false
var sheet: Texture2D
var lights := false
var timer := 0.0
var lap_time := 0.0
var completed_times := PackedFloat64Array()
var finished := false
var laurels: Texture2D
var award_scale := 0.0
const Results = preload("results.gd")
var board := Results.new()
var pursuit := preload("pursuit.gd").new()
var rank := 0
var speed := 0
var energy := 100
var tick := 0
var warning := -1
var waiting := false
var arrow_tip := Vector2.INF
var rpm := 0.0
var reverse := false
var high := false
const Instruments = preload("instruments.gd")
const SCALE := 720.0/600
var instruments: Instruments
var notices: Texture2D
var lap_notice := false
var total_notice := false
var masks: Texture2D
var paint: ShaderMaterial
var lever := 4.0
var blink := 0
var phase := 0.0
var charged := true
var free_drive := false
var show_times := true
var show_points := false
var split := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if Level.native():
		if ResourceLoader.exists("res://assets/instruments.res"):
			instruments = load("res://assets/instruments.res")
		sheet = load("res://assets/panel.png")
		lights = ResourceLoader.exists("res://assets/00_redye.wav")
		return
	var folder := Level.path(0).get_base_dir()
	if FileAccess.file_exists(folder.path_join("instruments.vqa")):
		var data := Instruments.new()
		if data.read_file(folder.path_join("instruments.vqa")):
			instruments = data
	var path := folder.path_join("panel.vqf")
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path,FileAccess.READ)
	if file and file.get_length() == 2097156 and file.get_buffer(4).get_string_from_ascii() == "VQF1":
		var rgba := file.get_buffer(2097152)
		lights = rgba[4*(416*1024+560)+3]>0
		sheet = ImageTexture.create_from_image(Image.create_from_data(1024,512,false,
			Image.FORMAT_RGBA8,rgba))

func bind(index: int, shade: ShaderMaterial) -> void:
	material = null
	paint = null
	lever = 4
	blink = 0
	phase = 0
	charged = true
	if instruments:
		pursuit.setup(instruments)
	if not instruments or not shade:
		return
	if not masks:
		masks = ImageTexture.create_from_image(instruments.masks)
	if instruments.laurels and not laurels:
		laurels = ImageTexture.create_from_image(instruments.laurels)
	board.setup(instruments)
	index = Level.palette_course(index)
	paint = ShaderMaterial.new()
	paint.shader = preload("panel.gdshader")
	paint.set_shader_parameter("pan",ImageTexture.create_from_image(instruments.tables[index]))
	paint.set_shader_parameter("cube",shade.get_shader_parameter("cube"))
	paint.set_shader_parameter("fill_index",int(instruments.fills[index]))
	material = paint

# 0x43f5b4 moves the gear lever half a frame per 36 Hz step. At full
# charge 0x43fa61 shows the lightning icon for seven of fifteen steps.
func advance(dt: float, gear: int, charge: float, active: bool) -> void:
	lever = move_toward(lever,clampi(gear,0,2)*4.0,dt*18)
	phase += dt*36
	while phase>=1-1e-8:
		phase -= 1
		if active or charge<20:
			blink = 0 if blink>=1 else 1
			charged = blink==1
		elif charge>=100:
			blink = (blink+1)%15
			charged = blink<7
		else:
			charged = false
	energy = clampi(ceili(charge-1e-6),0,100)

func start_lights(canvas: CanvasItem, state: int, center: Vector2, factor: float) -> void:
	if state<0:
		return
	if hd and state<=3:
		var size_hd := Vector2(104,33)*factor
		canvas.draw_texture_rect(preload("../classic/menu_art.gd").traffic_light(state),Rect2(center-size_hd*0.5,size_hd),false)
	elif lights:
		var extent := Vector2(104,33)*factor
		preload("hd.gd").draw(canvas,sheet,Rect2(center-extent*0.5,extent),
			Rect2(544+104*(state%2),400+33*(state>>1),104,33))
	else:
		for i in 3:
			var lit := state==3 if i==2 else state<3 and state>i
			var point := center+Vector2((i-1)*34*factor,0)
			canvas.draw_circle(point,16*factor,Color.BLACK)
			canvas.draw_circle(point,13*factor,[Color.RED,Color.YELLOW,Color.GREEN][i] if lit else Color.DIM_GRAY)

func region(x: float, y: float, u: float, v: float, w: float, h: float, scale_by := 1.0) -> void:
	preload("hd.gd").draw(self,sheet,Rect2(x,y,w*scale_by,h*scale_by),Rect2(u,v,w,h))

func clock_at(y: int, seconds: float) -> void:
	var value := Results.clock(seconds)
	for i in value.length():
		var n := 10 if value[i] == ":" else value[i].to_int()
		region(16+24*i,y,256+n*20,352,20,24,1.35)

func _part(at: Vector2, rect: Rect2) -> void:
	preload("hd.gd").draw(self,masks,Rect2(at,rect.size*SCALE),rect)

func _label(at: Vector2, slot: int, value: String) -> void:
	if hd:
		Letters.text(self,value,Rect2(at,instruments.rect(slot).size*SCALE),Letters.GOLD)
	else:
		_part(at,instruments.rect(slot))

func _time_at(y: int, seconds: float) -> void:
	if hd:
		Letters.text(self,"--:--:--" if waiting else Results.clock(seconds),Rect2(Vector2(6,y)*SCALE,Vector2(160,24)*SCALE),Letters.WHITE)
		return
	var value := Results.clock(seconds)
	for i in value.length():
		var n := 10 if value[i]==":" else (11 if waiting else value[i].to_int())
		_part(Vector2(6+i*20,y)*SCALE,Rect2(256+n*20,352,20,24))

func fill_region() -> Vector4i:
	var p := instruments.positions
	var rect := instruments.rect(27)
	var start := Vector2i(rect.position)-Vector2i(instruments.anchor(13))
	var bottom := start.y+p[18]
	return Vector4i(start.x+p[17],bottom-energy,start.x+p[19]+1,bottom)

# The three original slots follow the current lap for races longer than three.
func lap_count() -> int:
	return mini(3,completed_times.size()+int(not finished))

func lap_seconds(row: int) -> float:
	var i := completed_times.size()+int(not finished)-lap_count()+row
	return completed_times[i] if i<completed_times.size() else lap_time

func _indexed() -> void:
	if board.field and board.texture:
		board.draw(self)
		return
	var data := instruments
	var center := 480 if split else 640
	if arrow_tip.is_finite():
		var extent := Vector2(72,66)*SCALE
		preload("hd.gd").draw(self,masks,Rect2(arrow_tip/scale-extent*Vector2(0.5,1),extent),Rect2(416,208,44,38))
	var origin := Vector2(960,1080) if split else Vector2(1280,664 if free_drive else 720)
	if pursuit.field and pursuit.texture:
		pursuit.draw(self,masks,board.initials)
	else:
		if show_times:
			_label(Vector2(7,7)*SCALE,0,"TOTAL TIME")
			_time_at(data.labels[0],timer)
			_label(Vector2(7,66)*SCALE,1,"LAP TIME")
			for row in lap_count():
				_time_at(data.labels[1+row],lap_seconds(row))
		if rank>0 and rank<=6:
			_label(Vector2(12,790 if split else 490)*SCALE,2,"POS")
			var place := Vector2(16,820 if split else 520)*SCALE
			if hd:
				Letters.text(self,str(rank),Rect2(place,Vector2(46,66)*SCALE),Letters.GOLD)
			else:
				_part(place,Rect2(256+(rank-1)*46,384,46,66))
	if warning>=0:
		var sign := data.rect(34)
		sign.position += Vector2(512+warning%4*sign.size.x,(warning>>2)*sign.size.y)
		var sign_at := Vector2(center-sign.size.x*SCALE*0.5,data.positions[27]*SCALE)
		if hd and warning<16:
			Dashboard.sprite(self,sign_at,Rect2((warning%4)*60,192+(warning/4)*60,56,56),SCALE)
			if warning==15:
				Letters.text(self,"WRONG",Rect2(sign_at+Vector2(2,10)*SCALE,Vector2(52,17)*SCALE),Letters.GOLD)
				Letters.text(self,"WAY",Rect2(sign_at+Vector2(8,28)*SCALE,Vector2(40,17)*SCALE),Letters.GOLD)
		else:
			_part(sign_at,sign)
	if hd:
		Dashboard.sprite(self,origin+data.anchor(5)*SCALE,Rect2(0,0,157,130),SCALE)
	else:
		_part(origin+data.anchor(5)*SCALE,data.rect(3))
	var axis := origin+data.anchor(9)*SCALE
	var dir := Vector2.DOWN.rotated(clampf(rpm,0,1)*1.5*PI)
	var edge := dir.orthogonal()*data.positions[11]*SCALE
	draw_colored_polygon(PackedVector2Array([axis+edge,axis-edge,axis+dir*data.positions[12]*SCALE]),Color.BLACK)
	if hd:
		Dashboard.sprite(self,origin+data.anchor(7)*SCALE,Rect2(1,136,30,30),SCALE)
	else:
		_part(origin+data.anchor(7)*SCALE,data.rect(26))
	var digits := "%03d" % clampi(speed,0,999)
	for i in 3:
		var at := origin+Vector2(data.labels[6]+19*i,data.labels[7])*SCALE
		if hd:
			Letters.text(self,digits[i],Rect2(at+Vector2(-7,6)*SCALE,Vector2(18,27)*SCALE),Letters.GOLD)
		else:
			_part(at,Rect2(256+int(digits[i])*18,320,18,29))
	if hd:
		Dashboard.controls(self,origin,SCALE)
	else:
		_part(origin+data.anchor(3)*SCALE,data.rect(4+int(lever)))
		paint.set_shader_parameter("fill_rect",fill_region())
		_part(origin+data.anchor(13)*SCALE,data.rect(27))
		_part(origin+data.anchor(15)*SCALE,data.rect(29 if charged else 28))
	if notices:
		var line := 0
		for i in 2:
			if lap_notice if i==0 else total_notice:
				var box := Rect2(center-80*SCALE,origin.y-(36+line*24)*SCALE,160*SCALE,12*SCALE)
				if hd:
					Letters.text(self,"STRECKENREKORD" if i else "RUNDENREKORD",box,Letters.GOLD)
				else:
					preload("hd.gd").draw(self,notices,box,Rect2(0,i*12,160,12))
				line += 1
	if laurels and rank in [1,2,3] and award_scale>0:
		var factor := award_scale*SCALE
		# Keep the banner and the car passing under it clear.
		var anchor := Vector2(65*SCALE if finished else center,origin.y/2)
		var dest := Rect2(anchor-Vector2(44,42)*factor,Vector2(89,84)*factor)
		if hd:
			Dashboard.prize(self,dest,rank,false)
		else:
			preload("hd.gd").draw(self,laurels,dest,Rect2((rank-1)*89,0,89,84))

func _draw() -> void:
	if not sheet or show_points:
		return
	if paint:
		_indexed()
		if board.pause_row>=0 and board.has_pause():
			board.draw_pause(self)
		return
	# Compatibility with local projects converted before the PAN import.
	if show_times:
		region(16,12,0,0,161,24,1.35)
		clock_at(47,timer)
		region(16,85,0,24,130,24,1.35)
		for row in lap_count():
			clock_at(120+36*row,lap_seconds(row))
	if rank > 0 and rank <= 6:
		region(20,532,0,48,54,24,1.35)
		region(24,566,256+(rank-1)*46,384,46,66,1.25)
	if warning >= 0:
		region(598,16,512+(warning%4)*56,(warning>>2)*56,56,56,1.5)
	# Dial, pointer, spindle and seven-segment speed.
	var glass := Color(0.035,0.038,0.05,0.36)
	var axis := Vector2(1053,489)+Vector2(66,66)*1.26
	draw_circle(axis,77,glass)
	region(1053,489,0,72,158,130,1.26)
	var dir := Vector2.DOWN.rotated(rpm*1.5*PI)
	var edge := dir.orthogonal()*6*1.26
	draw_colored_polygon(PackedVector2Array([axis+edge,axis-edge,axis+dir*52*1.26]),Color("ce1102"))
	region(axis.x-17,axis.y-17,0,202,29,29,1.18)
	for i in 3:
		var digit := ("%03d" % mini(speed,999))[i].to_int()
		region(1163+i*22,589,256+digit*18,320,18,29,1.22)
	# Draw the charge behind the original glass and its reflections.
	draw_circle(Vector2(1241,320),22,glass)
	draw_line(Vector2(1241,371),Vector2(1241,457),glass,39)
	draw_circle(Vector2(1241,371),19.5,glass)
	draw_circle(Vector2(1241,457),19.5,glass)
	var pixels := roundi(energy*0.96)
	if pixels:
		draw_rect(Rect2(1227,460-pixels,28,pixels),Color("ffcc00cb"))
		draw_rect(Rect2(1230,460-pixels,5,pixels),Color("fffbc487"))
		for i in 1+int(pixels/22.0):
			draw_line(Vector2(1227,460-i*22),Vector2(1255,460-i*22),Color("2d2000"),2)
	region(1214,347,161,88,45,111,1.2)
	region(1215,294,161,44 if energy == 100 and tick%48 < 30 else 0,45,44,1.16)
	draw_rect(Rect2(1209,487,50,86),Color(0.035,0.038,0.05,0.24))
	region(1208,486,256+45*(0 if reverse else (1 if high else 3)),56,45,76,1.16)
