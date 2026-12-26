extends Control
## Locally converted indexed panels and frame strips.
const Level = preload("level.gd")
var sheet: Texture2D
var lights := false
var timer := 0.0
var lap_time := 0.0
var rank := 0
var speed := 0
var energy := 100
var tick := 0
var warning := -1
var clouds: Array[Vector3] = []
var rpm := 0.0
var reverse := false
var high := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if Level.native():
		sheet = load("res://assets/panel.png")
		lights = ResourceLoader.exists("res://assets/00_redye.wav")
		return
	var path := Level.path(0).get_base_dir().path_join("panel.vqf")
	if not FileAccess.file_exists(path):
		return
	var file := FileAccess.open(path,FileAccess.READ)
	if file and file.get_length() == 2097156 and file.get_buffer(4).get_string_from_ascii() == "VQF1":
		var rgba := file.get_buffer(2097152)
		lights = rgba[4*(416*1024+560)+3]>0
		sheet = ImageTexture.create_from_image(Image.create_from_data(1024,512,false,
			Image.FORMAT_RGBA8,rgba))

const Chase = preload("classic_camera.gd")

func effects(camera: Chase, spray: PackedVector3Array) -> void:
	clouds.clear()
	for i in spray.size():
		var p := camera.terrain*spray[i]
		if camera.position.distance_squared_to(p) > 3600 or camera.is_position_behind(p):
			continue
		for j in 3:
			var t := fmod(tick/260.0+j/3.0+i*0.17,1.0)
			var pos := camera.unproject_position(p+Vector3(sin(i+j)*3+t*4,1+6*t,cos(i+j)*3))
			clouds.append(Vector3(pos.x,pos.y,t))
	queue_redraw()

func start_lights(canvas: CanvasItem, state: int, center: Vector2, factor: float) -> void:
	if state<0:
		return
	if lights:
		var extent := Vector2(104,33)*factor
		canvas.draw_texture_rect_region(sheet,Rect2(center-extent*0.5,extent),
			Rect2(544+104*(state%2),400+33*(state>>1),104,33))
	else:
		for i in 3:
			var lit := state==3 if i==2 else state<3 and state>i
			var point := center+Vector2((i-1)*34*factor,0)
			canvas.draw_circle(point,16*factor,Color.BLACK)
			canvas.draw_circle(point,13*factor,[Color.RED,Color.YELLOW,Color.GREEN][i] if lit else Color.DIM_GRAY)

func region(x: float, y: float, u: float, v: float, w: float, h: float, scale_by := 1.0) -> void:
	draw_texture_rect_region(sheet,Rect2(x,y,w*scale_by,h*scale_by),Rect2(u,v,w,h))

func clock_at(y: int, seconds: float) -> void:
	var hundredths := int(seconds*100)
	var value := "%02d:%02d:%02d" % [int(seconds/60)%100,int(seconds)%60,hundredths%100]
	for i in value.length():
		var n := 10 if value[i] == ":" else value[i].to_int()
		region(16+24*i,y,256+n*20,352,20,24,1.35)

func _draw() -> void:
	if not sheet:
		return
	for p in clouds:
		var frame := mini(7,int(p.z*8))
		var size := 92.0+205*p.z
		var fade := sin(p.z*PI)*0.54*smoothstep(30,170,Vector2(p.x,p.y).distance_to(Vector2(640,436)))
		draw_texture_rect_region(sheet,Rect2(p.x-size/2,p.y-size/2,size,size),
			Rect2(frame%4*64,256+(frame>>2)*64,64,64),Color(1,1,1,fade))
	region(16,12,0,0,161,24,1.35)
	clock_at(47,timer)
	region(16,85,0,24,130,24,1.35)
	clock_at(120,lap_time)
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
