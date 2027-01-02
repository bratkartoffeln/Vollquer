extends "res://tests/course.gd"
## Verify the complete rail and sign index, then probe real driving surfaces.
const City = preload("../world/map_data.gd")
const Ground = preload("../world/ground.gd")
const BOUNDS := Rect2(-0.01,-0.01,City.TILE+0.02,City.TILE+0.02)
var city := City.new()
var ways := {}
var signs := {}
var totals := {}
var tunnels := []
var station := false

func collect(data: Dictionary) -> void:
	for rail: Dictionary in data.rails:
		var n: int = rail.points.size()
		check(n>=2 and rail.inset.size()==n-1 and rail.rise.size()==n,"Gleisprofil %d" % rail.id)
		check(is_equal_approx(rail.gauge,1.0 if rail.kind=="tram" else 1.435),"Spurweite %d" % rail.id)
		if rail.tunnel and not rail.shared:
			tunnels.append(rail)
		if not ways.has(rail.id):
			ways[rail.id] = rail.kind
			totals[rail.kind] = totals.get(rail.kind,0)+1
		check(ways[rail.id]==rail.kind,"Gleisart über Kachelgrenzen")
	for sign_data: Dictionary in data.signs:
		var key: String = sign_data.kind+"_signs"
		var id: String = key+sign_data.id
		check(not signs.has(id) and BOUNDS.has_point(sign_data.point),"Schildposition "+id)
		check(sign_data.direction.is_normalized(),"Schildausrichtung "+id)
		signs[id] = true
		totals[key] = totals.get(key,0)+1
		if sign_data.kind=="station" and "Hauptbahnhof" in sign_data.name:
			var model := Ground.TransportSigns.prepare(data,city.sample)
			station = model.labels.has(sign_data.name) and not model.model.points.is_empty()

func crossing(at: Vector2, kind: String, elevated := false) -> void:
	var id := Vector2i((at/City.TILE).floor())
	var origin := Vector2(id)*City.TILE
	var p := at-origin
	var data := city.read_cell(id)
	var tracks := {}
	for rail: Dictionary in data.rails:
		if rail.kind!=kind or rail.bridge!=elevated:
			continue
		var path: PackedVector2Array = rail.points
		for i in path.size()-1:
			var near := Geometry2D.get_closest_point_to_segment(p,path[i],path[i+1])
			if p.distance_to(near)<2.5:
				check(bool(rail.inset[i])!=elevated,"Eingelassene Schienen nur im Straßenbelag")
				tracks[rail.id] = true
	check(tracks.size()>=(2 if kind=="tram" else 1),"Gleis an der Messstelle "+str(at))
	var tile := Node3D.new()
	tile.position = Vector3(origin.x,0,origin.y)
	root.add_child(tile)
	var prepared := Ground.prepare(data,city.sample.bind(origin),City.TILE)
	Ground.attach(tile,prepared)
	check(tile.has_node("Gleise"),"Schienenmodell "+str(at))
	var lower := Ground.surface_at(tile,p,city.sample(at))
	var upper := Ground.surface_at(tile,p)
	check(lower.x==1,"Asphalt unter dem Fahrzeug "+str(at))
	if elevated:
		check(upper.x==5 and upper.y>lower.y+3.5,"Bahnbrücke über der Löberstraße")
	else:
		check(upper==lower,"Keine erhöhte Kollision am Bahnübergang")
	await physics_frame
	var space := tile.get_world_3d().direct_space_state
	for contact in [lower,upper]:
		var expected := Vector3(at.x,contact.y,at.y)
		var ray := PhysicsRayQueryParameters3D.create(expected+Vector3.UP,expected-Vector3.UP,1)
		var hit := space.intersect_ray(ray)
		check(not hit.is_empty() and absf(hit.position.y-expected.y)<0.02,"Radkontakt und Jolt "+str(expected))
	tile.queue_free()
	await process_frame

func traffic_lights() -> void:
	var id := Vector2i(9,4)
	var cell := city.read_cell(id)
	var built := Ground.prepare(cell,city.elevation_for(id),City.TILE)
	var lights := Ground.TransportSigns.placements(cell,built.surface,built.bridges.grid,City.TILE)
	var sides := []
	var approach := Vector2(0.990,-0.139).normalized()
	for light: Dictionary in lights:
		if light.id!="n8780625121":
			continue
		var point := Vector2(light.base.x,light.base.z)
		var deck := Ground.Bridges.sample(built.bridges.grid,point,INF)
		check(light.bridge and deck.x==3 and absf(light.base.y-deck.y)<0.001,"Ampelfuß auf dem Brückengehweg")
		check(light.direction.dot(approach)>0.93,"Signal zur ankommenden Fahrtrichtung")
		var lateral := approach.cross(point-Vector2(42.1,167.6))
		check(absf(lateral)>8.2,"Freie fünf Fahrspuren der Trommsdorffstraße")
		sides.append(signf(lateral))
	check(sides.has(1.0) and sides.has(-1.0),"Wiederholung am Mittelstreifen")

	var junction := city.read_cell(Vector2i(3,4))
	var found := false
	for light: Dictionary in Ground.TransportSigns.placements(junction,city.elevation_for(Vector2i(3,4)),{},City.TILE):
		if light.id=="n1121923699":
			found = true
			var p := Vector2(light.base.x,light.base.z)
			var near := Geometry2D.get_closest_point_to_segment(p,Vector2(122.1,-1.4),Vector2(125.7,6.6))
			check(near.distance_to(p)>=4.8+0.65,"Ampel Lauentor außerhalb der Maximilian-Welsch-Straße")
	check(found,"Ampel am Lauentor bleibt erhalten")

	# Reversed one-way under a separate deck. The cross street occupies
	# the nominal mast site, forcing the pole back along the approach.
	var road := {"kind":"primary","points":PackedVector2Array([Vector2(80,40),Vector2(10,40)]),
			"width":6.0,"profile":[[-200,400],[-200,400]],"oneway":-1,"forward":0,"backward":2,
			"bridge":false,"tunnel":false}
	var marker := {"id":"test","kind":"light","point":Vector2(40,44.55),"direction":Vector2.RIGHT}
	var cross := PackedVector2Array([Vector2(36,5),Vector2(44,5),Vector2(44,75),Vector2(36,75)])
	var data := {"roads":[road],"signs":[marker],"faces":[{"code":1,"points":cross}],
			"buildings":[],"land":[],"rails":[]}
	var flat := func(_p: Vector2) -> float: return 1.0
	var bridge := Ground.Bridges.new()
	bridge.index_face(Vector3(0,8,0),Vector3(120,8,0),Vector3(0,8,120),3)
	lights = Ground.TransportSigns.placements(data,flat,bridge.grid,100)
	check(lights.size()==1,"Straßenampel unter der Brücke")
	if not lights.is_empty():
		var base: Vector3 = lights[0].base
		check(base.x<35.55 and base.z>44.45 and base.y==1,"Querstraße und asymmetrisches Profil freihalten")
		check(lights[0].direction.x>0.95,"Rückwärts erfasste Einbahnstraße")
	data.faces[0].points = PackedVector2Array([Vector2.ZERO,Vector2(100,0),Vector2(100,100),Vector2(0,100)])
	check(Ground.TransportSigns.placements(data,flat,bridge.grid,100).is_empty(),"Kein Mast bei vollständig belegter Fläche")

func station_bridge() -> void:
	var id := Vector2i(9,5)
	var data := city.read_cell(id)
	var built := Ground.prepare(data,city.elevation_for(id),City.TILE)
	var rails: Ground.Rails = built.rails
	check(rails.spans.size()==1,"Gemeinsame Brücke über der Stauffenbergallee")
	if rails.spans.size()!=1:
		return
	var level := rails.spans[0].level
	var span := rails.spans[0]
	check(span.view_gap(Vector2(112,72),Vector2(112,106))<=0,"Kamera noch unter der Bahnbrücke")
	check(span.view_gap(Vector2(112,30),Vector2(112,52))>28,"Freie Sicht nach der Durchfahrt")
	# Both carriageways, median, and gaps between the track beds.
	for x in [96,104,112]:
		for z in range(101,149,2):
			var p := Vector2(x,z)
			var upper := Ground.Bridges.sample(built.bridges.grid,p,INF)
			var lower: float = built.surface.call(p)
			check(upper.x==5 and absf(upper.y-level)<0.001,"Lückenlose Platte "+str(p))
			check(level-0.85-lower>4.5,"Lichte Höhe "+str(p))
			check(Ground.Bridges.sample(built.bridges.grid,p,lower).x==0,"Durchfahrt "+str(p))
	var rail_heads := 0
	for i in rails.vertices.size():
		var v := rails.vertices[i]
		if roundi(rails.ink[i].r*255)==Ground.Rails.STEEL and Rect2(85,104,32,40).has_point(Vector2(v.x,v.z)):
			rail_heads += 1
			check(absf(v.y-level-0.125)<0.001,"Waagerechter Schienenkopf "+str(v))
	check(rail_heads>500,"Gleisfächer am Hauptbahnhof")

func split_bridge() -> void:
	# Two opposing ways on opposite sides of a tile boundary. A perpendicular
	# bridge and a second tier must not change the first deck's footprint.
	var flat := func(_p: Vector2) -> float: return 1.0
	for offset in [0,250]:
		var rails := Ground.Rails.new()
		rails.bounds = Rect2(0,0,250,250)
		rails.bridges = Ground.Bridges.new()
		rails.height = flat
		rails.step = 1
		rails.divisions = 250
		rails.land.resize(251*251)
		var paths := []
		for pair in [[Vector2(238,80),Vector2(248,80)],[Vector2(262,88),Vector2(252,88)],
				[Vector2(245,84),Vector2(245,96)],[Vector2(241,93),Vector2(257,93)]]:
			var high := paths.size()==3
			paths.append({"kind":"rail","tunnel":false,"shared":false,"layer":2 if high else 1,
					"points":PackedVector2Array(pair),"rise":[1050,1050] if high else [550,550]})
		var context := func(visit: Callable) -> void: visit.call(paths,Vector2(-offset,0))
		rails._group([],context,flat)
		check(rails.spans.size()==3,"Getrennte Ebenen und Kreuzungsrichtungen")
		var edge := Ground.Bridges.sample(rails.bridges.grid,Vector2(250-offset,84),6.5)
		check(edge.x==5 and is_equal_approx(edge.y,6.5),"Deckanschluss an der Kachelgrenze")

func track_clearance() -> void:
	var tracks := []
	for x in [31,36,41,46]:
		tracks.append({"kind":"rail","gauge":1.435,"tunnel":false,"bridge":false,
				"points":PackedVector2Array([Vector2(x,-4),Vector2(x,90)]),"rise":[0,0]})
	tracks.append({"kind":"tram","gauge":1.0,"points":PackedVector2Array([Vector2(46,20),Vector2(66,60)]),
			"rise":[0,550]})
	var data := {"rails":tracks,"roads":[],"faces":[],"buildings":[],"land":[],"signs":[]}
	for p: Vector3 in [Vector3(33.5,8,50),Vector3(46,8,20),Vector3(56,8,40)]:
		check(not Ground.Bridges._pier_clear(p,0.38,[],data,{}),"Stütze im Gleisfächer "+str(p))
	check(Ground.Bridges._pier_clear(Vector3(26,8,50),0.38,[],data,{}),"Stütze neben dem Gleisfächer")
	check(not Ground.Bridges.clear_tracks(Vector2(56,40),tracks,1.15,0,5.5),"Untere Gleisrampe frei")
	check(Ground.Bridges.clear_tracks(Vector2(66,60),tracks,1.15,0,5.5),"Eigene Brückenstütze möglich")
	var bounds := Rect2(0,0,100,100)
	check(not Ground.Bridges._pier_clear(Vector3(-3,8,50),0.38,[],data,{},0,bounds),
			"Keine ungeprüfte Außenstütze in der Nachbarkachel")
	var flat := func(_p: Vector2) -> float: return 0.0
	var deck := {"kind":"path","width":2.5,"bridge":true,"levels":Vector2(8,8),
			"points":PackedVector2Array([Vector2(10,50),Vector2(70,50)])}
	var spans := Ground.Bridges.new()
	spans.add(deck,[deck],flat,100,Ground.PAVING,Ground.PAVING,data)
	for v in spans.fixtures.points:
		if v.y<1 and v.x>10 and v.x<70:
			check(Ground.Bridges.clear_tracks(Vector2(v.x,v.z),tracks,0.0),"Freie Schienen unter der Brücke")
	data.signs = [{"kind":"halt","point":Vector2(31,40),"direction":Vector2.DOWN,"name":"Test"}]
	var signs := Ground.TransportSigns.prepare(data,flat,{},100)
	check(signs.labels.has("Test"),"Haltestelle neben die Gleise versetzt")
	for v in signs.model.points:
		check(v.x<29,"Haltestellenmast außerhalb der Gleise")

func run() -> void:
	if not city.load_data():
		printerr("Fehlende Erfurter Kartendaten")
		quit(1)
		return
	track_clearance()
	station_bridge()
	split_bridge()
	traffic_lights()
	# The manifest below describes the bundled city blocks. The regional
	# pack can select a platform outside the city instead of a stop inside.
	# Keep the driving and signal probes on the active pack.
	var archive := City.new()
	archive.index = city.index
	for z in City.GRID.y:
		for x in City.GRID.x:
			var data := archive.read_cell(City.FIRST+Vector2i(x,z))
			check(not data.is_empty(),"Kartenabschnitt")
			if not data.is_empty():
				collect(data)
	var packed := FileAccess.get_file_as_bytes(City.OSM)
	var manifest: Dictionary = JSON.parse_string(packed.decompress_dynamic(8388608,FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	for key in ["tram","rail","light_signs","station_signs","halt_signs","tram_signs","bus_signs"]:
		check(totals.get(key,0)>0 and totals[key]==manifest.counts[key],"Vollständiger Import "+key)
	check(station,"Stationsschild am Hauptbahnhof")
	var hidden := Ground.Rails.new()
	hidden.build({"rails":tunnels},PackedVector3Array(),Ground.STEPS,City.TILE,city.sample,Ground.Bridges.new())
	check(not tunnels.is_empty() and hidden.vertices.is_empty() and hidden.deck.is_empty(),"Tunnel ohne Gleise an der Oberfläche")
	await crossing(Vector2(1901.5,1321.5),"tram")
	await crossing(Vector2(2372.3,-2129.0),"rail")
	await crossing(Vector2(1560.6,1755.2),"rail",true)
	print("ERFURT | Gleiswege ",ways.size()," | Schilder ",signs.size()," | ",totals," | Fehler ",failures)
	quit(1 if failures else 0)
