extends "res://tests/course.gd"
## Check the generated triangles and collisions independently of the tag parser.
const Scenery = preload("../world/scenery.gd")
const City = preload("../world/map_data.gd")

func mesh(building: Dictionary) -> Dictionary:
	var data := {"roads":[],"trees":[],"land":[],"buildings":[building]}
	return Scenery.prepare(data,func(_p): return -2.0,250)

func geometry() -> void:
	var corners := PackedVector2Array([Vector2.ZERO,Vector2(12,0),Vector2(12,6),Vector2(0,6)])
	var house := {"points":corners,"kind":"house","name":"","height":9.0,
			"roof":"flat","rise":3.0,"deck":5.0}
	for shape: String in ["flat","gabled","pyramidal","hipped","skillion","mansard","gambrel"]:
		house.roof = shape
		house.bearing = 90.0 if shape=="skillion" else 0.0
		var built := mesh(house)
		var model: Scenery.Model = built.model
		var area := 0.0
		var highest := -INF
		for p: Vector3 in built.walls:
			check(p.y>=5.0,"Kein Hauswandkontakt unter dem Brückendeck")
		for i in range(0,model.indices.size(),3):
			var j := model.indices[i]
			if model.tags[j].y!=Scenery.Model.ROOF:
				continue
			var a := model.points[j]
			var b := model.points[model.indices[i+1]]
			var c := model.points[model.indices[i+2]]
			area += absf((b-a).cross(c-a).y)*.5
			for p: Vector3 in [a,b,c]:
				highest = maxf(highest,p.y)
				if shape=="skillion":
					check(is_equal_approx(p.y,14.0-p.x*.25),"Gefälle des Pultdachs nach Osten")
				if shape=="pyramidal" and p.y>13.99:
					check(p.is_equal_approx(Vector3(6,14,3)),"Gemeinsame Dachspitze")
		check(absf(area-72.0)<.01 and is_equal_approx(highest,14),"Grundfläche und Dachhöhe "+shape)
	house.roof = "hipped"
	house.points = PackedVector2Array([Vector2.ZERO,Vector2(12,0),Vector2(12,2),
			Vector2(4,2),Vector2(4,6),Vector2(0,6)])
	var hip: Scenery.Model = mesh(house).model
	for p in hip.points:
		check(p.x<=4.001 or p.z<=2.001,"Dach folgt der Aussparung im L-Grundriss")
	house.points = corners
	house.kind = "shelter"
	house.roof = "flat"
	house.height = 2.6
	var shelter := mesh(house)
	check(shelter.walls.size()==6,"Nur die Rückwand des Wartehäuschens ist geschlossen")
	for tag: Vector2 in shelter.model.tags:
		check(tag.y!=Scenery.PLASTER and tag.y!=Scenery.TIMBER,"Unterstand ohne Wohnfassade")

func _hit(walls: PackedVector3Array,a: Vector3,b: Vector3) -> bool:
	for i in range(0,walls.size(),3):
		if Geometry3D.segment_intersects_triangle(a,b,walls[i],walls[i+1],walls[i+2])!=null:
			return true
	return false

func passages() -> void:
	var house := {"points":PackedVector2Array([Vector2(0,0),Vector2(20,0),Vector2(20,20),Vector2(0,20)]),
			"kind":"apartments","name":"","height":12.0,"roof":"flat"}
	var road := {"kind":"service","width":3.6,"points":PackedVector2Array([Vector2(-4,4),Vector2(24,4)])}
	var data := {"roads":[road],"trees":[],"land":[],"buildings":[house]}
	var ground := func(_p: Vector2) -> float: return 0.0
	var built := Scenery.prepare(data,ground,250)
	check(built.views.size()==1,"Durchfahrt ohne Tunnel-Tag")
	for y in [0.5,2.0,4.2]:
		check(not _hit(built.walls,Vector3(-1,y,4),Vector3(21,y,4)),"Öffnung auf beiden Seiten")
	check(_hit(built.walls,Vector3(-1,6,4),Vector3(21,6,4)),"Fassade über der Durchfahrt")
	check(_hit(built.walls,Vector3(9,1,4),Vector3(9,8,4)),"Decke im Gebäude")
	check(_hit(built.walls,Vector3(9,1,4),Vector3(9,1,7)),"Innenwand")
	check(_hit(built.walls,Vector3(-1,1,9),Vector3(21,1,9)),"Pfeiler neben der Durchfahrt")
	check(Scenery.Passages.view_gap(built.views,Vector2(22,4),Vector2(12,4),1)==0,"Kamera noch im Haus")
	check(Scenery.Passages.view_gap(built.views,Vector2(22,10),Vector2(12,10),1)>20,"Parallelstraße")
	var second := {"kind":"living_street","width":3.2,"tunnel":true,
			"points":PackedVector2Array([Vector2(0,11),Vector2(10,13)])}
	var third := second.duplicate()
	third.points = PackedVector2Array([Vector2(20,11),Vector2(10,13)])
	data.roads = [road,second,third]
	built = Scenery.prepare(data,ground,250)
	check(not _hit(built.walls,Vector3(-1,1,10.8),Vector3(10,1,13)),"Schräge Einfahrt")
	check(not _hit(built.walls,Vector3(10,1,13),Vector3(21,1,10.8)),"Umgekehrt erfasste Fortsetzung")
	check(_hit(built.walls,Vector3(-1,1,8),Vector3(21,1,8)),"Mauer zwischen Durchfahrten")
	data.roads = [road]
	for key in ["bridge","buried"]:
		road[key] = true
		check(Scenery.prepare(data,ground,250).views.is_empty(),"Getrennte Ebene "+key)
		road.erase(key)
	for end in [Vector2(10,4),Vector2(24,0.2)]:
		road.points = PackedVector2Array([Vector2(-4,end.y),end])
		check(Scenery.prepare(data,ground,250).views.is_empty(),"Sackgasse oder Randberührung")

func tree_sites(city: City) -> void:
	var dom := city.read_cell(Vector2i(4,3))
	var sites := Scenery.TreeSites.new(dom,250,{})
	var found := false
	for p: Vector2 in dom.trees:
		if p.distance_to(Vector2(26.4,115.3))<0.05:
			found = true
			check(not sites.clear(p,false),"Domplatz am Abbiegestreifen")
		if sites.clear(p,false):
			for face: Dictionary in dom.faces:
				if face.code!=7:
					check(not Geometry2D.is_point_in_polygon(p,face.points),"Fahrbahn am Domplatz freihalten")
	check(found,"OSM-Baum am Domplatz in den Quelldaten")
	check(sites.clear(Vector2(45.7,135.1),false),"Baumreihe am Straßenrand")

	var strip := PackedVector2Array([Vector2(0,20),Vector2(80,20),Vector2(80,28),Vector2(0,28)])
	var data := {"roads":[],"trees":[Vector2(10,24)],"land":[],"buildings":[],"rails":[],
			"faces":[{"code":1,"points":strip}]}
	var flat := func(_p: Vector2) -> float: return 0.0
	check(Scenery.prepare(data,flat,100).model.points.is_empty(),"Kein eingetragener Baum auf der Kreuzung")
	data.trees = []
	data.land = [{"kind":"wood","points":strip}]
	data.faces[0].code = 7
	check(not Scenery.prepare(data,flat,100).model.points.is_empty(),"Kontrolle auf freier Fläche")
	data.faces[0].code = 5
	check(Scenery.prepare(data,flat,100).model.points.is_empty(),"Kein Wald auf der Schotterstraße")
	var grid := Scenery.Bridges.new()
	grid.index_face(Vector3(0,5,0),Vector3(10,5,0),Vector3(0,5,10),1)
	data.roads = [{"kind":"primary","width":8.0,"clearance":6.0,
			"points":PackedVector2Array([Vector2(-20,60),Vector2(20,60)]),
			"profile":[[-600,200],[-600,200]]}]
	sites = Scenery.TreeSites.new(data,100,grid.grid)
	check(not sites.clear(Vector2(2,2),false),"Brückenplatte freihalten")
	check(not sites.clear(Vector2(0,65),false),"Breite Abbiegespur am Kachelrand")
	check(sites.clear(Vector2(0,55),false),"Schmale Gegenseite am Kachelrand")
	check(not sites.clear(Vector2(12,19.7),false),"Abstand zur Fahrbahnkante")

	data.faces = []
	data.roads = []
	data.rails = [{"kind":"rail","gauge":1.435,"points":PackedVector2Array([Vector2(-5,24),Vector2(90,24)])},
			{"kind":"tram","gauge":1.0,"points":PackedVector2Array([Vector2(10,24),Vector2(50,64)])}]
	data.trees = [Vector2(0,24),Vector2(30,44)]
	check(Scenery.prepare(data,flat,100).model.points.is_empty(),"Gleise frei von OSM-Bäumen und Wald")
	sites = Scenery.TreeSites.new(data,100,{})
	check(not sites.clear(Vector2(50,27.8),false),"Abstand zum Schotterbett")
	check(sites.clear(Vector2(50,30),true),"Wald neben der Bahnlinie")
	data.rails[0].tunnel = true
	check(sites.clear(Vector2(60,24),false),"Baum über einem Bahntunnel")

func run() -> void:
	passages()
	geometry()
	var city := City.new()
	if not city.load_data():
		quit(1)
		return
	tree_sites(city)
	var shelters := 0
	for cell in [Vector2i(4,3),Vector2i(7,4)]:
		for building: Dictionary in city.read_cell(cell).buildings:
			if building.kind=="shelter":
				check(building.height<=4.5 and building.levels==1,"Eingeschossiges Wartehäuschen")
				shelters += 1
	check(shelters>=5,"Wartehäuschen im Erfurter Zentrum")
	var houses := 0
	for cell in [Vector2i(5,3),Vector2i(6,3)]:
		var data := city.read_cell(cell)
		var deck: int = data.decks.find_custom(func(d): return d.id==222005931)
		check(deck>=0 and 122237921 in data.decks[deck].ways,"Krämerbrücke mit durchgehendem Deck")
		for building: Dictionary in data.buildings:
			if not building.has("deck"):
				continue
			houses += 1
			for point: Vector3 in mesh(building).walls:
				check(point.y>=building.deck-0.01,"Hauswand endet auf der Krämerbrücke")
	check(houses>=30,"Beide Häuserreihen der Krämerbrücke")
	print("ERFURT | Wartehäuschen ",shelters," | Brückenhäuser ",houses," | Fehler ",failures)
	quit(1 if failures else 0)
