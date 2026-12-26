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
const BLAST_TICKS := 224
var boom := -1
var center := Vector2.ZERO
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

func effects(camera: Chase, at: Vector3, elapsed: int, spray: PackedVector3Array) -> void:
	boom = elapsed if elapsed>=0 and elapsed<BLAST_TICKS and camera.is_position_in_frustum(at) else -1
	center = camera.unproject_position(at) if boom>=0 else Vector2.ZERO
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

func _tile(canvas: CanvasItem, at: Vector2, frame: int, smoke: bool, extent: float, color: Color) -> void:
	var y := 256 if smoke else 0
	canvas.draw_texture_rect_region(sheet,Rect2(at-Vector2.ONE*extent/2,Vector2.ONE*extent),
		Rect2(768+(frame%4)*64,y+(frame>>2)*64,64,64),color)

func blast(canvas: CanvasItem, at: Vector2, age: int, factor: float) -> void:
	if age<0 or age>=BLAST_TICKS:
		return
	# Stagger BOOM and EXSMOKE bursts around a fixed impact point.
	# Compute fragments from age so a pause freezes both duel views.
	for i in 5:
		var t := (age-i*10)/128.0
		if t<0 or t>=1:
			continue
		var dir := Vector2.from_angle(2.4*i)
		var drift := dir*(20+i*4+32*t) if i else Vector2.ZERO
		var p := at+(drift-Vector2(0,48*t))*factor
		var size := (148 if i else 220)*factor
		var fade := 1-smoothstep(0.55,1,t)
		_tile(canvas,p,mini(15,int(t*16)),true,size*(1+0.4*t),Color(1,1,1,fade))
		if t<0.82:
			_tile(canvas,p,mini(15,int(t*19)),false,size,Color(1,1,1,1-smoothstep(0.6,0.82,t)))
	for i in 32:
		var t := (age-(i*17)%47)/174.0
		if t<0 or t>=1:
			continue
		var dir := Vector2.from_angle(i*2.4)
		var p := at+(dir*(185+i*73%300)+Vector2(0,310*t-240))*t*factor
		var fade := 1-smoothstep(0.72,1,t)
		if i%3==0:
			var edge := dir.rotated(t*13)*factor*9
			canvas.draw_colored_polygon(PackedVector2Array([p+edge,p-edge,p+edge.orthogonal()*0.7]),
				Color(0.12,0.08,0.04,fade))
		else:
			var size := (12+(i*17)%36)*factor
			_tile(canvas,p,int(t*6),false,size,Color(1,1,0.7,fade))

func _draw() -> void:
	if not sheet:
		return
	for p in clouds:
		var frame := mini(7,int(p.z*8))
		var size := 92.0+205*p.z
		var fade := sin(p.z*PI)*0.54*smoothstep(30,170,Vector2(p.x,p.y).distance_to(Vector2(640,436)))
		draw_texture_rect_region(sheet,Rect2(p.x-size/2,p.y-size/2,size,size),
			Rect2(frame%4*64,256+(frame>>2)*64,64,64),Color(1,1,1,fade))
	if boom >= 0:
		blast(self,center,boom,1.0)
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
	region(1053,489,0,72,158,130,1.26)
	var axis := Vector2(1053,489)+Vector2(66,66)*1.26
	var dir := Vector2.DOWN.rotated(rpm*1.5*PI)
	var edge := dir.orthogonal()*6*1.26
	draw_colored_polygon(PackedVector2Array([axis+edge,axis-edge,axis+dir*52*1.26]),Color("ce1102"))
	region(axis.x-17,axis.y-17,0,202,29,29,1.18)
	for i in 3:
		var digit := ("%03d" % mini(speed,999))[i].to_int()
		region(1163+i*22,589,256+digit*18,320,18,29,1.22)
	# Original charge glass and flashing ready light.
	region(1214,347,161,88,45,111,1.2)
	var pixels := roundi(energy*0.96)
	if pixels:
		draw_rect(Rect2(1227,460-pixels,28,pixels),Color("ffcc00cb"))
		draw_rect(Rect2(1230,460-pixels,5,pixels),Color("fffbc487"))
		for i in 1+int(pixels/22.0):
			draw_line(Vector2(1227,460-i*22),Vector2(1255,460-i*22),Color("2d2000"),2)
	region(1215,294,161,44 if energy == 100 and tick%48 < 30 else 0,45,44,1.16)
	region(1208,486,256+45*(0 if reverse else (1 if high else 3)),56,45,76,1.16)
