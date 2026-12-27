extends "res://tests/course.gd"
## Fixed map samples, plus optional comparisons with local Windows telemetry.
const Drive = preload("../tracks/drive.gd")
const Flight = preload("../tracks/flight.gd")
const SAMPLES := [
	[[27668,24764,-182,1,-182.332]],
	[[21545,27449,654,0,654.309],[21545,27449,273,1,272.835]],
	[[29773,24322,-1128,0,-1128],[29773,24322,-1769,0,-1768.894]],
	[[25064,22108,-345,1,-345.005],[25064,22108,-946,2,-945.690]],
	[[26594,18700,-770,4,-770.381]],
	[[25309,28565,-349,1,-348.665]],
	[[25017,26049,-331,0,-330.668],[25017,26049,-574,0,-574]]
]

func prop_deck() -> void:
	var grid := preload("../tracks/surface_grid.gd").new()
	for k in range(-1024,1024):
		var height := k/4.0
		var point := Vector3(0,height*grid.Y,0)
		check(grid.prop_probe_y(point.y)==int(height)+150,"Abfragehöhe %s" % height)
	# Two competing faces in the first cell. Truncating -123.25 before
	# the offset selects height 27, truncating afterwards selects 26.
	grid.offsets = PackedInt32Array([0,2])
	grid.entries = PackedInt32Array([0,1])
	grid.strips = PackedInt32Array([
		0,0,0,65536,100,1,26,0,26,0,0,0,-1,
		0,0,0,65536,100,1,27,0,27,0,0,0,-1])
	for mirror in [false,true]:
		var p := Vector3((10-grid.ORIGIN)*grid.XZ,-123.25*grid.Y,(40-grid.ORIGIN)*grid.XZ)
		if mirror:
			p.x *= -1
		var face := grid.prop_face(p,mirror)
		check(face==grid.STRIDE,"Wurfhöhe vor dem Versatz abschneiden")
		check(is_equal_approx(grid.face_height(p,mirror,face),27*grid.Y),"Obere Fläche")

func run() -> void:
	prop_deck()
	var args := OS.get_cmdline_user_args()
	var traces: Array = []
	if args.size():
		traces = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
		check(traces.size()==7,"Sieben Messreihen")
	var drive := Drive.new()
	root.add_child(drive)
	for mirror in [false,true]:
		for i in 7:
			check(drive.choose(i,mirror),"Strecke %d" % i)
			var grid := drive.level.surface_grid
			check(grid!=null and drive.level.reflected==mirror,"Raster %d" % i)
			if not grid:
				continue
			check(grid.select(-1,0,0)==-1 and grid.select(0,0,101*512)==-1,"Rasterrand")
			for s: Array in SAMPLES[i]:
				var p := Vector3((s[0]-25599.75)*0.045,s[2]*0.021,(s[1]-25599.75)*0.045)
				if mirror:
					p.x *= -1
				var hit := grid.probe(p,mirror)
				check(hit.x==s[3] and absf(hit.y-s[4]*0.021)<0.001,"Ebene %d %s %s" % [i,p,hit])
			if mirror:
				continue
			if i==2:
				caribbean(drive)
			if traces.size()==7:
				replay(drive,traces[i])
	print("Fahrbahnraster | Fehler ",failures)
	quit(0 if failures==0 else 1)

func bounds(a: float,b: float,c: float,d: float) -> AABB:
	return AABB(Vector3(c,0,-b)*0.045/1.1,Vector3(d-c,1,b-a)*0.045/1.1)

func caribbean(drive: Drive) -> void:
	var grid := drive.level.surface_grid
	# The rear wheel of the bus passes two zero-width faces above the water.
	for mirror in [false,true]:
		var lip := Vector3(207.2125 if mirror else -207.2125,-32.7708,88.68425)
		check(grid.contact(lip,mirror).x==10,"Senkrechte Deckkante")
		check(grid.contact(lip,mirror,true).x==131,"Wasser unter der Deckkante")
	# Second car, 21.975 s. Front wheels entering the upper path.
	var flight := Flight.new()
	flight.configure(bounds(-41.8,44,-20.9,19.8),drive.level)
	var p := Vector3(4508.172895*0.045,-1578.883193*0.021,-3798.492543*0.045)
	check(not flight.measure(p,1.5*PI-6.04496945,1.40786112),"Volle Fahrzeuggröße")
	check(flight.upper and flight.codes==PackedInt32Array([0,0,10,10]),"Auffahrt Karibik")
	var height := 0.0
	for y in flight.elevations:
		height += y/4
	check(absf(height+1581.558016*0.021)<0.001,"Höhe der Auffahrt")
	flight.configure(AABB(),drive.level)
	p = Vector3(4173.25*0.045,-1100*0.021,-1277.75*0.045)
	flight.measure(p,0,1)
	check(flight.upper,"Im Flug Ebene halten")
	p.y = -1123*0.021
	flight.measure(p,0,1)
	check(not flight.upper,"Ebene nach Landung freigeben")

func replay(drive: Drive, rows: Array) -> void:
	var flight := Flight.new()
	var matches := 0
	for r: Array in rows:
		flight.configure(bounds(r[5],r[6],r[7],r[8]),drive.level)
		flight.measure(Vector3(r[0],r[1],r[2]),r[3],r[4])
		if flight.codes==PackedInt32Array(r.slice(9,13)):
			matches += 1
	print(drive.level.TITLES[drive.index]," | vier gleiche Kennungen ",matches," / ",rows.size())
