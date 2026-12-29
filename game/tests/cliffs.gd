extends "res://tests/edges.gd"
## One formerly blocked exit on each course, in both directions of mirroring.
## The two elevated crossings have a lower road. The others have no floor.
var eigen := false
const EXITS := [
	[Vector3(-8.235,8.064,20.97),Vector3(5.265,8.064,25.335),"fall"],
	[Vector3(-156.51,22.26,-63.36),Vector3(-144.18,22.344,-60.975),"land"],
	[Vector3(211.05,-32.277,-184.95),Vector3(223.65,-31.437,-179.82),"fall"],
	[Vector3(123.615,-23.142,160.56),Vector3(123.705,-24.612,174.555),"fall"],
	[Vector3(-45.585,-2.289,-282.78),Vector3(-37.485,-2.289,-281.79),"jump"],
	[Vector3(85.185,14.952,-70.2),Vector3(90.45,14.931,-74.43),"fall"],
	[Vector3(-120.15,-12.075,-270.855),Vector3(-102.465,-12.054,-270.54),"fall"]
]

func marked(active: PackedVector3Array, a: Vector3, b: Vector3) -> bool:
	for k in range(0,active.size(),2):
		var start := active[k]
		var end := active[k+1]
		if (a.is_equal_approx(start) and b.is_equal_approx(end)) or (
				a.is_equal_approx(end) and b.is_equal_approx(start)):
			return true
	return false

# Alternate open drops and solid rails beside the Brazilian waterfall.
# Compare the debug geometry to an actual drive on each side.
func waterfall(active: PackedVector3Array) -> void:
	var walls := 0
	var falls := 0
	for edge: Array in boundaries():
		var p: Vector3 = (edge[0]+edge[1])*0.5
		if absf(p.x-(-117 if drive.level.reflected else 117))>8 or p.z<139 or p.z>212 or absf(edge[2].x)<0.8:
			continue
		var row := await trial(edge[0],edge[1],edge[2],0,20)
		if eigen and absf(p.x)>120 and p.z>160:
			check(row.result=="fall" and row.get("recovered",false),"Offene Talseite "+str(p))
		if row.result=="rail":
			walls += 1
		elif row.result=="fall":
			falls += 1
		check(marked(active,edge[0],edge[1])==(row.result=="rail"),"Debug am Wasserfall "+str(p))
	# The rounded road has additional short edges at the two bends.
	# Count every tested span, including the open ends of the curves.
	var total := 36 if eigen else 12
	var expected := 8 if eigen else 2
	check(walls==total-expected and falls==expected,"Wasserfall mit %d Absturzkanten" % expected)

# At the second waterfall only the strip of wet road has a rail on
# the valley side. The cliff before and after it must stay open.
func cascade(active: PackedVector3Array) -> void:
	var tested := 0
	for edge: Array in boundaries():
		var p: Vector3 = (edge[0]+edge[1])*0.5
		var x := -p.x if drive.level.reflected else p.x
		if x<0 or x>90 or p.z<245 or p.z>262 or absf(edge[2].z)<0.8:
			continue
		var solid := p.z<253 or (not eigen and x>22 and x<36)
		var row := await trial(edge[0],edge[1],edge[2],0,20)
		if eigen and not solid:
			check(row.get("recovered",false),"Rückkehr am zweiten Wasserfall "+str(p))
		check(row.result==("rail" if solid else "fall"),"Zweiter Wasserfall "+str(p))
		check(marked(active,edge[0],edge[1])==solid,"Debug am zweiten Wasserfall "+str(p))
		tested += 1
	check(tested==(59 if eigen else 14),"Beide Seiten des zweiten Wasserfalls")

# Four consecutive short edges below the elevated road in Gold Rush.
func gold_rush(axis: Vector3) -> void:
	var chain := [Vector3(-141.3,9.891,-74.475),Vector3(-137.7,9.954,-71.73),
		Vector3(-135.18,9.954,-69.795),Vector3(-131.805,9.933,-67.32),Vector3(-128.79,9.996,-64.665)]
	for i in chain.size()-1:
		var a: Vector3 = chain[i]*axis
		var b: Vector3 = chain[i+1]*axis
		var outward := (b-a).cross(Vector3.UP).normalized()*axis.x
		check(marked(drive.level.guardrails.repairs,a,b),"Gold Rush am Fels "+str(a))
		for angle in [-15,0,15]:
			var row := await trial(a,b,outward,angle,20)
			check(row.result=="rail","Gold Rush %s bei %s Grad" % [a,angle])

# These two existing rails have scenery outside, not an obstacle code.
# The separate downhill exit above faces back into the crater.
func crater_side(axis: Vector3) -> void:
	var chain := [Vector3(105.795,14.175,-82.35),Vector3(113.085,13.608,-78.975),Vector3(121.68,12.138,-74.7)]
	for i in chain.size()-1:
		var a: Vector3 = chain[i]*axis
		var b: Vector3 = chain[i+1]*axis
		var outward := (b-a).cross(Vector3.UP).normalized()*-axis.x
		check(marked(drive.level.guardrails.repairs,a,b),"Seitenwand am Krater "+str(a))
		for angle in [-15,0,15]:
			var row := await trial(a,b,outward,angle,20)
			check(row.result=="rail","Krater %s bei %s Grad" % [a,angle])
	# Aim at the shared vertex as well as both midpoints.
	var joint: Vector3 = chain[1]*axis
	var span: Vector3 = (chain[2]-chain[0])*axis
	var normal := span.cross(Vector3.UP).normalized()*-axis.x
	for speed in [20,40,55]:
		for angle in [-15,0,15]:
			var row := await trial(joint-span*0.2,joint+span*0.2,normal,angle,speed)
			check(row.result=="rail","Übergang am Krater bei %s m/s und %s Grad" % [speed,angle])

func rock_wall() -> void:
	drive.spawn(8) # Entry 3 + School Bus (slot 5).
	for step in 10:
		await physics_frame
	var tested := 0
	for edge: Array in boundaries():
		var p: Vector3 = (edge[0]+edge[1])*0.5
		var x := -p.x if drive.level.reflected else p.x
		if x<123 or x>165 or absf(p.y+5.754)>0.01 or edge[2].z> -0.95:
			continue
		check(marked(drive.level.guardrails.repairs,edge[0],edge[1]),"Felswand sichtbar "+str(p))
		for angle in [-15,0,15]:
			var row := await trial(edge[0],edge[1],edge[2],angle,20)
			check(row.result=="rail","Bus vor der Felswand %s bei %s Grad" % [p,angle])
			tested += 1
	check(tested==9,"Drei Abschnitte der Felswand")

func waterfall_landing(axis: Vector3) -> void:
	var a := Vector3(-53.865,-5.271,173.475)*axis
	var b := Vector3(-44.055,-5.271,176.67)*axis
	var side := Vector3(0.309677,0,-0.950842)*axis
	check(marked(drive.level.guardrails.repairs,a,b),"Kante vor dem kanadischen Wasserfall")
	drive.spawn(8)
	for step in 10:
		await physics_frame
	for angle in [-15,0,15]:
		var row := await trial(a,b,side,angle,20)
		check(row.result=="rail","Bus vor dem kanadischen Wasserfall "+str(angle)+" "+row.result)

# A short run-up used to drop straight onto the lower road. In the
# Windows runs the bus crashed at 60.95 km/h and bounced at 71.64.
func ski_exit(a: Vector3, b: Vector3, direction: Vector3) -> void:
	for speed in [22.7,25.6]:
		var row := await trial(a,b,direction,0,speed)
		var short_jump: bool = speed<24
		var kmh := drive.flight_velocity.length()*3.6
		check(row.result=="jump" and drive.upper_deck,"Absprung auf der oberen Fahrbahn")
		check(absf(kmh-(60.95 if short_jump else 71.64))<1,"Vergleichbares Absprungtempo")
		for tick in 240:
			if drive.jump<0:
				break
			await physics_frame
		var car := drive.car
		check(drive.jump<0 and car.systems.wrecked==short_jump,"Aufprall bei %.2f km/h" % kmh)
		if short_jump:
			check(absf(car.position.z+297.62)<2,"Zu kurz am Gegenhang")
			for tick in 400:
				await physics_frame
			check(car.visible and not car.systems.wrecked,"Zurück nach zu kurzem Sprung")
		else:
			check(absf(car.position.z+303)<2 and car.flight.bounce_rate< -2,"Rücksprung auf dem Schnee")

func run() -> void:
	eigen = OS.get_cmdline_user_args().has("--eigen")
	drive = Drive.new()
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant","eigen" if eigen else "classic")
	cfg.save("user://cliffs-start.cfg")
	drive.race.save_path = "user://cliffs.cfg"
	root.add_child(drive)
	check((drive.variants.active=="eigen")==eigen,"Gewählte Variante")
	for i in EXITS.size():
		if eigen and i!=3:
			continue
		for mirror in [false,true]:
			check(drive.choose(i,mirror),"Strecke")
			drive.spawn(8)
			drive.weather.enabled = false
			for step in 10:
				await physics_frame
			var axis := Vector3(-1,1,1) if mirror else Vector3.ONE
			var a: Vector3 = EXITS[i][0]*axis
			var b: Vector3 = EXITS[i][1]*axis
			if OS.is_debug_build():
				var level := drive.level
				var active := level.guardrails._active_edges(level.surface_grid,mirror)
				check(not marked(active,a,b),"Keine Debugwand an offener Kante "+str(i))
				if i==3:
					await waterfall(active)
					await cascade(active)
			var found := false
			for edge: Array in boundaries():
				if not ((a.is_equal_approx(edge[0]) and b.is_equal_approx(edge[1])) or
						(a.is_equal_approx(edge[1]) and b.is_equal_approx(edge[0]))):
					continue
				found = true
				var row := await trial(a,b,edge[2],0,20)
				var label := "%s Spiegel %s | %s" % [Level.FILES[i],mirror,row.result]
				print(label)
				check(row.result==EXITS[i][2],label)
				if i==4:
					await ski_exit(a,b,edge[2])
				if row.result=="fall":
					check(row.recovered,"Rückkehr "+label)
				break
			check(found,"Kante "+str(i))
			if i==0:
				await waterfall_landing(axis)
			if i==1:
				await gold_rush(axis)
			if i==3:
				await rock_wall()
			if i==5:
				await crater_side(axis)
	drive.queue_free()
	await process_frame
	print("Klippen | Fehler ",failures)
	quit(1 if failures else 0)
