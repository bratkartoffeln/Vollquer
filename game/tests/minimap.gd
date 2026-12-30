extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Minimap = preload("../tracks/minimap.gd")
const STARTS := [Vector2(78,47),Vector2(77,78),Vector2(36,71),Vector2(77,50),
	Vector2(46,29),Vector2(68,64),Vector2(63,69)]

func distance_to_road(img: Image, p: Vector2, start: Vector2) -> float:
	var best := INF
	for y in range(maxi(0,int(p.y)-5),mini(99,int(p.y)+6)):
		for x in range(maxi(0,int(p.x)-5),mini(115,int(p.x)+6)):
			var color := img.get_pixel(x,y)
			var yellow := color.r8>210 and color.g8>160 and color.b8<50
			var symbol := yellow and start.distance_to(Vector2(x+0.5,y+0.5))<6
			if symbol or (color.r8>115 and color.g8<36 and color.b8<32):
				best = minf(best,p.distance_to(Vector2(x+0.5,y+0.5)))
	return best

func reference(map: Minimap, point: Vector3) -> Vector2:
	var p := map.origin+Vector2(-point.x if map.mirror else point.x,point.z)*map.scale_by
	var sum := Vector2.ZERO
	var weight := 0.0
	for i in map.samples.size():
		var d := p.distance_squared_to(map.samples[i])
		if d<64:
			var w := (64.0-d)/(0.25+d)
			weight += w
			sum += map.corrections[i]*w
	p += sum/(1.0+weight)
	if map.mirror:
		p.x = Minimap.SIZE.x-p.x
	return p

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	var drive := Drive.new()
	root.add_child(drive)
	drive.set_physics_process(false)
	var frame := Rect2(Vector2.ZERO,Minimap.SIZE)
	for i in Drive.Level.course_count():
		var plate := Minimap.artwork(i)
		check(plate==Minimap.artwork(i) and plate.get_size()==Minimap.SIZE*8,"HD-Karte aus Cache")
		var hd_image := plate.get_image()
		check(hd_image.get_pixel(0,0).a==0,"Transparenter Kartenrand")
		hd_image.resize(115,99,Image.INTERPOLATE_LANCZOS)
		var positions := PackedVector2Array()
		for mirrored in [false,true]:
			check(drive.choose(i,mirrored),"Strecke")
			var hud := drive.hud
			var map := hud.minimap
			check(map.track==i and map.mirror==mirrored,"Streckenzuordnung")
			if map.track<0:
				continue
			var img := hd_image if i==Drive.Level.GERMANY else map.sheet.get_image().get_region(Rect2i(Minimap.region(i)))
			var start: Vector2 = plate.get_meta("start") if i==Drive.Level.GERMANY else STARTS[i]
			var route := drive.level.route.duplicate()
			route.append_array(drive.level.side_route)
			var largest := 0.0
			var hd_distance := 0.0
			for j in route.size():
				var p := map.project(route[j],frame)
				check(p.distance_to(reference(map,route[j]))<.0001,"Alle lokalen Korrekturen berücksichtigt")
				check(frame.has_point(p) and hud.project(route[j])==map.project(route[j]),"HUD-Projektion")
				if mirrored:
					p.x = 115-p.x
					check(p.distance_to(positions[j])<0.01,"Gespiegelter Punkt")
				else:
					positions.append(p)
				hd_distance = maxf(hd_distance,distance_to_road(hd_image,p,start))
				largest = maxf(largest,distance_to_road(img,p,start))
			check(hd_distance<=3,"HD-Streckenverlauf "+str(i))
			print(i," HD ",hd_distance," | Spiegel ",mirrored," Punkte ",route.size()," Abstand ",largest," Start ",positions[0])
			check(positions[0].distance_to(start)<1.0,"Start an der gelben Markierung")
			check(largest<=3,"Fahrzeugmarkierung berührt den Kurs oder das Startsymbol")
			if not folder.is_empty():
				await process_frame
				await process_frame
				capture("karte-%d-%d" % [i,int(mirrored)])
	drive.queue_free()
	await process_frame
	if not folder.is_empty():
		OS.delay_msec(300)
	print("Minikarten | Fehler ",failures)
	quit(1 if failures else 0)
