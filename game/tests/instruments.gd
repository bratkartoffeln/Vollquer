extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Dash = preload("../tracks/panel.gd")
var drive: Drive
var panel: Dash
var backdrop: ColorRect
var canvas: CanvasLayer

func sequence() -> void:
	var lamps := 0
	panel.blink = 0
	for i in 15:
		panel.advance(1.0/36,1,100,false)
		lamps += int(panel.charged)
	check(lamps==7 and panel.blink==0,"Sieben helle und acht dunkle Schritte")
	for i in 8:
		panel.advance(1.0/36,2,100-2.5*i,true)
		check(is_equal_approx(panel.lever,4.5+i*0.5),"Schaltweg")
		check(panel.charged==(i%2==0),"Blitz während des Schubs")
	check(panel.energy==83,"Angefangene Zeile bei 82,5 Prozent")
	panel.advance(1.0/36,1,19.6,false)
	check(panel.charged,"Warnung unter 20 Prozent")
	panel.advance(1.0/36,1,20,false)
	check(not panel.charged,"Keine Warnung ab 20 Prozent")
	for i in 120:
		panel.advance(1.0/120,0,55,false)
	check(panel.lever==0 and not panel.charged and panel.blink==1,"Rückwärtsgang und Aufladen")
	check(panel.fill_region()==Vector4i(169,137,198,192),"Gelber Balken mit 55 Zeilen")

func render(index: int, grey: int, charge: int) -> void:
	backdrop.color = Color8(grey,grey,grey)
	panel.advance(1.0/36,1,charge,false)
	panel.queue_redraw()
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	var img := root.get_texture().get_image()
	var data := panel.instruments
	var origin := img.get_size()-Vector2i(46,260)
	var cell := mini(63,(grey+2)>>2)
	var key := cell*4161
	var base := drive.level.layers.conversion.get_data()[key]
	var table := data.tables[index]
	var bad := 0
	var tested := 0
	for y in range(111):
		for x in range(45):
			var mask := data.masks.get_pixel(161+x,88+y).r8
			var filled := x>=8 and x<=36 and y>=104-charge and y<104
			var expected := backdrop.color
			if mask or filled:
				expected = table.get_pixel(data.fills[index] if filled else base,mask)
			var actual := img.get_pixelv(origin+Vector2i(x,y))
			if expected.to_html(false)!=actual.to_html(false):
				if not bad:
					print("Erste Abweichung ",x," ",y," Maske ",mask," ",expected.to_html(false)," ",actual.to_html(false))
				bad += 1
			tested += 1
	print(index," | Grau ",grey," | Abweichungen ",bad," von ",tested)
	check(not bad,"PAN inklusive Reflexe, Füllstand und Rand")
	if index==0:
		capture("instrumente-%d" % charge)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	drive.set_process(false)
	drive.set_physics_process(false)
	panel = drive.hud.panel
	var data := panel.instruments
	if not data:
		printerr("Instrumentenimport fehlt")
		quit(1)
		return
	check(data.rect(3)==Rect2(0,72,157,130) and data.rect(12)==Rect2(391,132,45,76),"Instrumentenausschnitte")
	check(data.anchor(9)==Vector2(-110,-72),"Zeigerachse")
	sequence()
	if not folder.is_empty():
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		drive.hud.hide()
		canvas = CanvasLayer.new()
		backdrop = ColorRect.new()
		canvas.layer = 100
		root.add_child(canvas)
		canvas.add_child(backdrop)
		backdrop.size = root.size
		backdrop.z_index = -1
		panel.reparent(canvas,false)
		panel.show()
		panel.z_index = 1
		panel.size = Vector2(1280,720)
		panel.scale = Vector2.ONE/Dash.SCALE
		panel.position = Vector2(root.size)-Vector2(1280,720)/Dash.SCALE
		panel.rpm = 154.159718328/270
		panel.speed = 153
	for i in 7:
		check(drive.choose(i),"Strecke")
		check(data.fills[i]==216 and data.tables[i].get_size()==Vector2i(256,256),"PAN und Füllfarbe")
		check(data.tables[i].get_pixel(0,2)!=data.tables[i].get_pixel(251,2),"Variable Durchsicht")
		check(data.tables[i].get_pixel(0,215)==data.tables[i].get_pixel(251,215),"Feste Farbe")
		if folder.is_empty():
			continue
		check(panel.paint!=null,"Material")
		await render(i,49,100)
		await render(i,195,55)
		await render(i,49,0)
	if canvas:
		canvas.queue_free()
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("Instrumente | Fehler ",failures)
	quit(1 if failures else 0)
