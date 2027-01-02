extends "res://tests/course.gd"
## Check direction along the way and the lateral position of opposing traffic.
const City = preload("../world/map_data.gd")
const Markings = preload("../world/markings.gd")

func road(kind: String, width: float, forward: int, backward: int, both := 0) -> Dictionary:
	return {"kind":kind,"surface":"asphalt","width":width,"forward":forward,"backward":backward,
			"both":both,"oneway":0 if both or (forward and backward) else signi(forward-backward),
			"bridge":false,"points":PackedVector2Array([Vector2(0,20),Vector2(80,20)])}

func painted(arrows: Array[PackedVector2Array], x: float, y: float) -> bool:
	for arrow in arrows:
		if Geometry2D.is_point_in_polygon(Vector2(x,y),arrow):
			return true
	return false

func examples() -> void:
	# The slip road already follows the outside lane. Keep one broken
	# divider in the common section and both edges before it.
	var through := road("motorway",7.0,2,0)
	var link := road("motorway_link",3.2,1,0)
	link.profile = [[-730,-350],[-730,-350]]
	var wide := road("motorway",10.8,3,0)
	wide.points = PackedVector2Array([Vector2(80,20),Vector2(140,20)])
	wide.profile = [[-730,-350,0,350],[-730,-350,0,350]]
	var paint := Markings.paint([through,link,wide],City.TILE)
	check(painted(paint,62,23.24) and painted(paint,62,23.76),"Randlinien vor dem Anschluss")
	check(painted(paint,74,23.24) and not painted(paint,74,23.76),"Nur eine Trennlinie am Anschluss")
	check(not painted(paint,78,23.24) and not painted(paint,78,23.76)
			and painted(paint,78,27.04),"Einfädellücke, durchgehender Außenrand")
	var country := Markings.layout(road("secondary",7,1,1))
	check(country.size()==3 and country[2].dashed and is_zero_approx(country[2].side),
			"Landstraße mit unterbrochener Mittellinie")
	var highway := Markings.layout(road("motorway",11.5,3,0))
	check(highway.size()==4 and highway[2].dashed and highway[3].dashed,
			"Drei Autobahnspuren ohne Gegenverkehr")
	var narrow := Markings.layout(road("residential",4.2,0,0,1))
	check(narrow.is_empty(),"Geteilte Einzelspur ohne künstliche Mittellinie")
	for direction in [-1,1]:
		var split := road("primary",9.6,2 if direction>0 else 1,1 if direction>0 else 2)
		var stripes := Markings.layout(split)
		var divider := 3 if direction>0 else 2
		check(stripes.size()==4 and not stripes[divider].dashed and stripes[5-divider].dashed
				and is_equal_approx(stripes[divider].side,direction*1.6),"Versetzte Trennlinie bei 2+1")
		var street := road("residential",3.5,maxi(0,direction),maxi(0,-direction))
		var arrow := Markings.paint([street],City.TILE)
		check(arrow.size()==3 and (arrow[0][1].x-arrow[0][0].x)*direction>0,
				"Einbahnstraße in oder entgegen der OSM-Richtung")
	var approach := road("primary",9.6,2,1)
	approach.turns = ["left|through;right","right",""]
	var arrows: Array[PackedVector2Array] = []
	Markings._arrows(arrows,approach,{},Rect2(0,0,80,40))
	check(painted(arrows,67.28,19.2) and not painted(arrows,68.4,20),
			"Linke Spur biegt links ab")
	check(painted(arrows,67.28,24.0) and painted(arrows,68.4,23.2),
			"Rechte Spur erlaubt geradeaus und rechts")
	check(painted(arrows,12.72,16.0) and not painted(arrows,12.72,17.6),
			"Rechtsabbieger in Gegenrichtung")
	approach.turns = ["none|","none",""]
	arrows.clear()
	Markings._arrows(arrows,approach,{},Rect2(0,0,80,40))
	check(arrows.is_empty(),"Keine erfundenen Abbiegehinweise")
	# Clip the beginning of the source way. The turn arrow must not move.
	approach.points[0] = Vector2(48,20)
	approach.offset = 48.0
	approach.length = 80.0
	approach.turns = ["left|through;right","right",""]
	Markings._arrows(arrows,approach,{},Rect2(0,0,80,40))
	check(painted(arrows,67.28,19.2),"Abbiegepfeil über die Kachelgrenze")
	var turn := road("secondary",6.4,2,0)
	turn.turns = ["through|right","",""]
	turn.points.insert(1,Vector2(32,20))
	turn.profile = [[-160,-160,160],[-480,-160,160],[-480,-160,160]]
	arrows.clear()
	Markings._arrows(arrows,turn,{},Rect2(0,0,80,40))
	check(painted(arrows,68.4,20) and painted(arrows,67.28,24) and not painted(arrows,68.4,18.4),
			"Geradeauspfeil bleibt beim Öffnen der Rechtsabbiegespur auf der bisherigen Spur")
	# The cross street must clear the full width of the right turn, while
	# its markings can continue up to the narrow edge on the opposite side.
	approach.points[0] = Vector2(0,20)
	approach.profile = [[-320,-320,0,320],[-640,-320,0,320]]
	var nodes := Markings.junctions([approach])
	var end: Array = nodes[approach.points[-1]]
	check(is_equal_approx(Markings._opening(end,Vector2.DOWN,0,true),6.75)
			and is_equal_approx(Markings._opening(end,Vector2.UP,0,true),3.55),
			"Querstraße hält die einseitige Aufweitung frei")
	var fork := road("tertiary",9.6,2,1)
	fork.points = PackedVector2Array([Vector2(0,20),Vector2(32,20),Vector2(60,20)])
	fork.profile = [[-320,-320,0,320],[-640,-320,0,320],[-640,-320,0,320]]
	fork.turns = ["left|right","",""]
	arrows.clear()
	Markings._arrows(arrows,fork,{},Rect2(0,0,80,40))
	check(not painted(arrows,8.5,21.6) and painted(arrows,46.5,21.6) and painted(arrows,46.5,24.8),
			"Beide Abbiegepfeile erst auf ausreichend breiten Spuren")

func asphalt(data: Dictionary, p: Vector2) -> bool:
	for face: Dictionary in data.faces:
		if face.code==1 and Geometry2D.is_point_in_polygon(p,face.points):
			return true
	return false

func taper(data: Dictionary, id: int, pocket: int, backward := false) -> void:
	var index: int = data.roads.find_custom(func(r): return r.id==id)
	if index<0 or data.roads[index].profile.is_empty():
		check(false,"Fehlende Abbiegespur %d" % id)
		return
	var way: Dictionary = data.roads[index]
	var line: PackedVector2Array = way.points
	var profile: Array = way.profile
	var origin := line[-1] if backward else line[0]
	var entry: Array = profile[-1] if backward else profile[0]
	var connected := false
	for approach: Dictionary in data.roads:
		if approach.id==id or approach.name!=way.name:
			continue
		if approach.points[0]==origin or approach.points[-1]==origin:
			var start: bool = approach.points[0]==origin
			var left := roundi(approach.width*50)
			var right := -left
			if not approach.profile.is_empty():
				var edges: Array = approach.profile[0 if start else -1]
				right = edges[0] if start==backward else -edges[-1]
				left = edges[-1] if start==backward else -edges[0]
			if entry[0]==right and entry[-1]==left and entry[pocket]==entry[pocket+1]:
				connected = true
				break
	check(connected,"Anschluss an die Hauptfahrbahn "+way.name)
	var paint := Markings.paint(data.roads,City.TILE)
	var previous := 0
	var probes := 0
	for step in profile.size():
		var i := profile.size()-1-step if backward else step
		var row: Array = profile[i]
		var width := int(row[pocket+1]-row[pocket])
		check(width>=previous and width-previous<=50,"Stetige Aufweitung "+way.name)
		previous = width
		for slot in row.size()-1:
			if slot!=pocket:
				check(row[slot+1]-row[slot]==320,"Durchgehende Spurbreite "+way.name)
		# L 1052 already has a lateral shift in the mapped centreline.
		if backward:
			check(absf(row[-1]-entry[-1])<70,"Versatz entlang der OSM-Kurve "+way.name)
		else:
			var fixed := 0 if pocket==1 else 1
			check(row[fixed]==entry[fixed],"Unveränderte Lage der Geradeausspur "+way.name)
		if width==0 or width==320:
			continue
		var normal := line[i].direction_to(line[i+1]).orthogonal()
		for edge in [0,-1]:
			var border := line[i]+normal*(float(row[edge])*0.01)
			var inward := normal if edge==0 else -normal
			if not Rect2(1,1,City.TILE-2,City.TILE-2).has_point(border):
				continue
			check(asphalt(data,border+inward*0.15) and not asphalt(data,border-inward*0.15),
					"Asphaltrand "+way.name)
			var stripe := border+inward*0.26
			check(painted(paint,stripe.x,stripe.y),"Randlinie "+way.name)
			probes += 1
	check(previous==320 and probes>=6,"Volle Abbiegespur und geprüfte Straßenränder "+way.name)

func greifswalder(city: City) -> void:
	# Both lanes turn at Leipziger Straße. The left-turn lane takes over
	# the incoming lane and only the right edge moves, up to the junction.
	var data := city.read_cell(Vector2i(10,-1))
	taper(data,368470789,0)
	var approach := {}
	var tail := {}
	for way: Dictionary in data.roads:
		if way.id==368470789:
			approach = way
		elif way.id==1229860728:
			tail = way
	if approach.is_empty() or tail.is_empty() or approach.profile.is_empty() or tail.profile.is_empty():
		check(false,"Greifswalder Straße mit Spurprofil bis zur Leipziger Straße")
		return
	check(approach.turns[0]=="left|right" and tail.turns[0]=="left|right",
			"Links und rechts abbiegen ohne erfundenen Geradeauspfeil")
	check(approach.points[-1]==tail.points[0] and approach.profile[-1]==tail.profile[0],
			"Kein seitlicher Sprung am nächsten OSM-Abschnitt")
	var paint := Markings.paint(data.roads,City.TILE)
	for i in approach.points.size()-1:
		var row: Array = approach.profile[i]
		check(row[1]==-320 and row[2]==0 and row[3]==320,"Durchgehende Gegenspur Greifswalder Straße")
		var middle: Vector2 = approach.points[i].lerp(approach.points[i+1],0.5)
		check(painted(paint,middle.x,middle.y),"Durchgezogene Trennlinie an der Greifswalder Straße")
	for row: Array in tail.profile:
		check(row[0]==-640 and row[1]==-320 and row[2]==0 and row[3]==320,
				"Rechtsabbieger behält seine Lage bis zur Leipziger Straße")

func widths(city: City) -> void:
	var found := {}
	for cell in [Vector2i(39,32),Vector2i(2,0),Vector2i(-7,24),Vector2i(13,5)]:
		for way: Dictionary in city.read_cell(cell).roads:
			found[way.id] = way
	for id in [84132191,463108849,463108850]:
		check(found.has(id) and is_equal_approx(found[id].width,4.0),
				"Straße der Einheit durchgehend vier Meter breit")
	for id in [300208885,301896155]:
		check(found.has(id) and is_equal_approx(found[id].width,3.2),
				"Nordhäuser Straße ohne zwanzig Meter breite Einzelspur")
	if found.has(255488075) and found.has(298559564):
		var before: Array = found[255488075].profile
		var after: Array = found[298559564].profile
		check(before.size()>3 and after.size()>3 and before[-1]==after[0],
				"Gemeinsame Breite am Übergang auf der Geratalstraße")
		var half := 225
		for row: Array in before+after:
			check(row[1]==0 and row[0]==-row[-1] and row[-1]>=half and row[-1]-half<=6,
					"Geratalstraße ohne Sprung oder seitliche Verschiebung")
			half = row[-1]
		check(half>250,"Geratalstraße verbreitert sich")
	else:
		check(false,"Geratalstraße fehlt")
	check(found.has(173463576) and not found[173463576].profile.is_empty()
			and found[173463576].profile[0]==[-300.0,0.0,300.0,750.0],"Einzelbreiten auf der Jenaer Straße")

func motorway_ramps(city: City) -> void:
	# Both ramps connect to a full outside lane. The original two through
	# lanes keep the same boundaries on each side of the three-way node.
	for entrance in [true,false]:
		var data := city.read_cell(Vector2i(-20,13) if entrance else Vector2i(-19,14))
		var main := {}
		var ramp := {}
		for way: Dictionary in data.roads:
			if way.id==(4048451 if entrance else 258610018):
				main = way
			elif way.id==(242805668 if entrance else 4057819):
				ramp = way
		if main.is_empty() or ramp.is_empty() or main.profile.is_empty() or ramp.profile.is_empty():
			check(false,"Fehlender Rampenanschluss an der A 71")
			continue
		var end := 0 if entrance else -1
		var node: Vector2 = main.points[end]
		var row: Array = main.profile[end]
		check(node==ramp.points[-1-end] and row==[-733.0,-350.0,0.0,350.0]
				and ramp.profile[-1-end]==row.slice(0,2),"Volle Zusatzspur an der Rampe der A 71")
		var axis: Vector2 = main.points[0].direction_to(main.points[1]) if entrance else \
				main.points[-2].direction_to(main.points[-1])
		var tangent: Vector2 = ramp.points[-2].direction_to(node) if entrance else \
				node.direction_to(ramp.points[1])
		check(axis.dot(tangent)>0.995,"Paralleler Anschluss der Rampe an die A 71")
		check(asphalt(data,node+axis.orthogonal()*(row[0]+row[1])*0.005),
				"Asphalt am Übergang von der A 71 zur Rampe")
	# The acceleration lane closes in the next tile, well past the merge.
	for way: Dictionary in city.read_cell(Vector2i(-19,13)).roads:
		if way.id!=360547004 or way.profile.is_empty():
			continue
		var previous := 384
		for row: Array in way.profile:
			var width := int(row[1]-row[0])
			check(width<=previous and previous-width<=32 and row[2]==0,
					"Stetiges Ende des Beschleunigungsstreifens der A 71")
			previous = width
		check(way.profile[-1]==[-350.0,-350.0,0.0,350.0],"Zwei durchgehende Fahrspuren der A 71")
		return
	check(false,"Fehlender Beschleunigungsstreifen der A 71")

func divided_highway(city: City) -> void:
	var cell := city.read_cell(Vector2i(42,10))
	var node := Vector2(77.9,141.8)
	var axis := node.direction_to(Vector2(106.5,123.2))
	var paint := Markings.paint(cell.roads,City.TILE)
	var branches := 0
	for arm: Dictionary in cell.roads:
		if arm.id in [4626807,257267937]:
			branches += 1
			var end := 0 if arm.id==4626807 else -1
			check(not arm.profile.is_empty() and arm.profile[end]==[-320.0,0.0],
					"Je eine Fahrbahnhälfte am Übergang B 7 / L 1056")
			# Beyond the common tangent sample the actual curved lane,
			# including halfway between each pair of imported sections.
			if arm.profile.is_empty():
				continue
			var prev := Vector2.ZERO
			for i in arm.points.size()-1:
				var a: Vector2 = arm.points[i]
				var b: Vector2 = arm.points[i+1]
				var normal := a.direction_to(b).orthogonal()
				var offset: float = (arm.profile[i][0]+arm.profile[i][-1]+
						arm.profile[i+1][0]+arm.profile[i+1][-1])*0.0025
				var mid := (a+b)*0.5+normal*offset
				for dx: float in [-0.9,0.0,0.9]:
					var sample := mid+normal*dx
					check(asphalt(cell,sample) and not painted(paint,sample.x,sample.y),
							"Freie Spur im Bogen der B 7 "+str(sample))
				if prev!=Vector2.ZERO:
					check(absf(prev.direction_to(mid).dot(axis))>0.85,"B 7 ohne seitlichen Sprung")
				prev = mid
	check(branches==2,"Beide Richtungen der B 7")
	for along in range(-3,6):
		for side in [-1,1]:
			var center: Vector2 = node+axis*along+axis.orthogonal()*side*1.6
			for dx in [-0.8,0.0,0.8]:
				var p: Vector2 = center+axis.orthogonal()*dx
				check(asphalt(cell,p) and not painted(paint,p.x,p.y),"Durchgehende Spur der B 7 "+str(p))

func run() -> void:
	examples()
	var city := City.new()
	if not city.load_data():
		printerr("Fehlende Erfurter Kartendaten")
		quit(1)
		return
	# Right turns from one or two through lanes, then left turns on
	# undivided roads in both OSM directions.
	taper(city.read_cell(Vector2i(11,-1)),296672437,0)
	taper(city.read_cell(Vector2i(-5,10)),316051323,0)
	taper(city.read_cell(Vector2i(8,-24)),241764544,1)
	taper(city.read_cell(Vector2i(36,27)),39248107,1,true)
	divided_highway(city)
	greifswalder(city)
	widths(city)
	motorway_ramps(city)
	var motorway := {}
	var asymmetric := 0
	var one_way := 0
	for z in City.GRID.y:
		for x in City.GRID.x:
			var data := city.read_cell(City.FIRST+Vector2i(x,z))
			for way: Dictionary in data.roads:
				if not way.profile.is_empty():
					check(way.profile.size()==way.points.size(),"Profil an jedem Stützpunkt")
					for row: Array in way.profile:
						check(row.size()==way.forward+way.backward+way.both+1,"Anzahl Spurgrenzen")
						for i in row.size()-1:
							check(row[i]<=row[i+1],"Spurgrenzen bleiben in ihrer Reihenfolge")
				if way.oneway:
					check(way.both==0 and (way.backward==0 if way.oneway>0 else way.forward==0),
							"Keine Gegenspur auf Einbahnstraße")
					one_way += 1
				elif way.forward!=way.backward:
					asymmetric += 1
				if way.kind=="motorway":
					var count: int = way.forward+way.backward
					motorway[count] = true
					check(way.oneway!=0 and Markings.layout(way).size()==count+1,
							"Getrennte Autobahn mit Randlinien und Spurteilern")
	check(motorway.has_all([2,3,4]) and asymmetric>0 and one_way>0,"Fahrstreifen im Kartenausschnitt")
	print("ERFURT | Autobahnspuren ",motorway.keys()," | Einbahnabschnitte ",one_way,
			" | Asymmetrische Abschnitte ",asymmetric," | Fehler ",failures)
	quit(1 if failures else 0)
