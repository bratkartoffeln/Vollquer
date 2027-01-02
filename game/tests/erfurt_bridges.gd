extends "res://tests/course.gd"
## Compare the Classic tyre-grid height with an independent Jolt ray at
## half-metre intervals. Only bridge shapes are loaded, so a missing bay
## cannot be hidden by a hit on the riverbed or a lower street.
const City = preload("../world/map_data.gd")
const Ground = preload("../world/ground.gd")
const Bridges = preload("../world/bridges.gd")
const Circuit = preload("../drive/circuit.gd")
const KRAEMPFERTOR := 444419054
const MEMBERS := [104539872,589398630,95611963,589398626,104539871,589398625]
var project := Node3D.new()
var city := City.new()
var grids := {}
var lines := {}
var approaches := {}
var samples := 0
var seams := 0
var largest := 0.0

func clear_entrances(road: Dictionary, decks: Array) -> void:
	# A skew abutment (e.g. K 45) can look like a side of the bridge.
	# Leave both lanes open even when the centreline alone would clear it.
	if road.kind in ["footway","cycleway","path","steps","bridleway","pedestrian"]:
		return
	for deck: Dictionary in decks:
		if deck.id!=road.structure:
			continue
		var edges: PackedInt32Array = deck.edges
		var line: PackedVector2Array = road.points
		for i in range(0,edges.size(),3):
			if not edges[i+2]:
				continue
			var a: Vector3 = deck.points[edges[i]]
			var b: Vector3 = deck.points[edges[i+1]]
			for j in line.size()-1:
				var pair := Geometry2D.get_closest_points_between_segments(line[j],line[j+1],
						Vector2(a.x,a.z),Vector2(b.x,b.z))
				check(pair[0].distance_to(pair[1])>=road.width*0.5-0.02,"Geländer auf Fahrbahn %d" % road.id)

func collect(id: Vector2i) -> void:
	var cell := city.read_cell(id)
	check(not cell.is_empty(),"Kartenabschnitt %s" % id)
	if cell.is_empty():
		return
	var bridges := Bridges.new()
	var offset := Vector2(id)*City.TILE
	bridges.add_decks(cell,City.TILE)
	for road: Dictionary in cell.roads:
		if not road.bridge:
			continue
		if not road.structure:
			bridges.add(road,cell.roads,city.sample.bind(offset),City.TILE,Ground._surface(road),Ground.PAVING,cell)
		else:
			clear_entrances(road,cell.decks)
		# The same bridge can be referenced from several adjacent cells.
		var key := PackedVector2Array()
		for p: Vector2 in road.points:
			key.append((p+offset).snapped(Vector2.ONE*0.1))
		lines[key] = road.name
		if road.id in [957963080,89430974]:
			approaches[road.id] = key
		if road.levels.is_finite():
			check(absf(road.levels.y-road.levels.x)<=road.length*0.055+0.011,
					"Längsneigung zwischen Auflagern %d" % road.id)
	if not bridges.grid.is_empty():
		grids[id] = bridges.grid
	if not bridges.deck.is_empty():
		var tile := Node3D.new()
		tile.position = Vector3(offset.x,0,offset.y)
		project.add_child(tile)
		Circuit.collision(tile,"Tarmac",bridges.deck,1)
		if not bridges.barriers.is_empty():
			Circuit.collision(tile,"Geländer",bridges.barriers,4)

func measure(space: PhysicsDirectSpaceState3D, line: PackedVector2Array) -> void:
	var previous := City.FIRST-Vector2i.ONE
	for n in line.size()-1:
		var a := line[n]
		var b := line[n+1]
		var steps := maxi(1,ceili(a.distance_to(b)*2))
		for i in range(steps+1):
			var p := a.lerp(b,float(i)/steps)
			var id := Vector2i((p/City.TILE).floor())
			if not Rect2i(City.FIRST,City.GRID).has_point(id):
				continue
			if id!=previous and previous.x>=City.FIRST.x:
				seams += 1
			previous = id
			var local := p-Vector2(id)*City.TILE
			var deck := Bridges.sample(grids.get(id,{}),local,INF)
			var top := Vector3(p.x,city.sample(p)+75,p.y)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(top,top-Vector3.UP*150,1))
			var label := "%s %s" % [lines[line],p]
			check(not hit.is_empty() and is_finite(deck.y),"Fahrbahn fehlt "+label)
			if hit.is_empty() or not is_finite(deck.y):
				continue
			var error := absf(hit.position.y-deck.y)
			largest = maxf(largest,error)
			check(error<0.012,"Abweichende Fahrbahnhöhe "+label)
			samples += 1
			if i>0:
				var at := Vector3(p.x,deck.y+0.38,p.y)
				var before := at-Vector3(b.x-a.x,0,b.y-a.y).normalized()*0.5
				var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(before,at,4))
				check(wall.is_empty(),"Geländer auf der Mittellinie "+label)

# Cross the full width from the cycle path to the footway. The mapped
# parapets lie a further 1.8 to 2.7 metres outside these two centrelines.
func transect(space: PhysicsDirectSpaceState3D, a: Vector2, b: Vector2) -> void:
	var id := Vector2i((a/City.TILE).floor())
	var axis := a.direction_to(b)
	var previous := Vector3.ZERO
	for i in 65:
		var p := a.lerp(b,i/64.0)
		var deck := Bridges.sample(grids.get(id,{}),p-Vector2(id)*City.TILE,INF)
		check(is_finite(deck.y),"Lücke im Brückenquerschnitt bei "+str(p))
		if not is_finite(deck.y):
			return
		var at := Vector3(p.x,deck.y,p.y)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP,at-Vector3.UP,1))
		check(not hit.is_empty() and absf(hit.position.y-at.y)<0.012,"Befahrbares Deck bei "+str(p))
		at.y += 0.4
		if i>0:
			check(absf(previous.y-at.y)<0.1,"Stufe auf der Krämpfertorbrücke bei "+str(p))
			var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(previous,at,4))
			check(wall.is_empty(),"Inneres Geländer auf der Krämpfertorbrücke bei "+str(p))
		if i==0 or i==64:
			var end := at+Vector3(axis.x,0,axis.y)*(-4.0 if i==0 else 4.0)
			var edge := space.intersect_ray(PhysicsRayQueryParameters3D.create(at,end,4))
			check(not edge.is_empty() and at.distance_to(edge.position)>1.0,"Außengeländer bei "+str(p))
		previous = at

func shared_bridge(space: PhysicsDirectSpaceState3D) -> void:
	var id := Vector2i(8,2)
	var offset := Vector2(id)*City.TILE
	var cell := city.read_cell(id)
	var count := 0
	for deck: Dictionary in cell.decks:
		if deck.id==KRAEMPFERTOR:
			count += 1
			check(deck.ways.size()==MEMBERS.size() and MEMBERS.all(func(way): return way in deck.ways),
					"Sechs Wege im Brückenumriss")
	check(count==1,"Genau ein Bauwerk am Krämpfertor")
	var found := {}
	for way: Dictionary in cell.roads+cell.rails:
		if way.id in MEMBERS:
			found[way.id] = true
			check(way.structure==KRAEMPFERTOR,"Brückenzuordnung %d" % way.id)
	check(found.has_all(MEMBERS),"Beide Richtungen, Radweg, Fußweg und zwei Tramgleise")
	for rail: Dictionary in cell.rails:
		if rail.id in [104539871,589398625,24996289,291752172,589398623,589398624]:
			for height in rail.rise:
				check(height==0,"Keine eigene Tramrampe an der Brückenzufahrt %d" % rail.id)
	for p: Vector2 in [Vector2(2186,594.5),Vector2(2155,621)]:
		var paved: bool = cell.faces.any(func(face):
			return face.code==1 and Geometry2D.is_point_in_polygon(p-offset,face.points))
		check(paved,"Befestigtes Gleisbett bei "+str(p))
	for t: float in [0.2,0.5,0.8]:
		transect(space,Vector2(2155.3,612.8).lerp(Vector2(2178.2,592.5),t),
				Vector2(2164.9,625.2).lerp(Vector2(2188.8,604.7),t))
	# Check the actual rail mesh as well as the imported membership.
	var prepared := Ground.prepare(cell,city.sample.bind(offset),City.TILE)
	var rails: Ground.Rails = prepared.rails
	check(rails.deck.is_empty(),"Keine eigene Schienenbrücke am Krämpfertor")
	for center: Vector2 in [Vector2(2170.4,607.1),Vector2(2168.7,605.05)]:
		var heads := 0
		for i in rails.vertices.size():
			var v := rails.vertices[i]
			var p := Vector2(v.x,v.z)
			if rails.ink[i].r8!=Ground.Rails.STEEL or p.distance_to(center-offset)>1:
				continue
			var deck := Bridges.sample(grids.get(id,{}),p,INF)
			check(v.y>deck.y and v.y-deck.y<0.10,"Gleise bündig auf dem Brückendeck")
			heads += 1
		check(heads>0,"Sichtbare Schienenköpfe bei "+str(center))

func separate_bridges() -> void:
	# The two parallel A4 carriageways have distinct outlines and references.
	var gap := Vector2(7274.85,7314.65)
	var id := Vector2i((gap/City.TILE).floor())
	var structures := {}
	for road: Dictionary in city.read_cell(id).roads:
		if road.id in [153932123,153932126] and road.bridge:
			structures[road.id] = road.structure
	check(structures.size()==2 and (not structures[153932123] or
			structures[153932123]!=structures[153932126]),"Zwei selbständige A4-Brücken")
	check(not is_finite(Bridges.sample(grids.get(id,{}),gap-Vector2(id)*City.TILE,INF).y),
			"Freier Spalt zwischen den A4-Brücken")

# Reconstruct the same terrain triangles as the tyre probes.
func terrain_at(p: Vector2) -> float:
	var step := City.TILE/Ground.STEPS
	var corner := (p/step).floor()*step
	var vertices := PackedVector3Array()
	for offset: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.DOWN,Vector2.ONE]:
		var q := corner+offset*step
		vertices.append(Vector3(q.x,city.sample(q),q.y))
	return Ground.Roads.elevation(vertices,(p-corner)/step,1)

func footpath_clearance() -> void:
	# All three ways share the same slab over this footpath close to
	# the abutment on Straße der Nationen.
	var id := Vector2i(1,-12)
	for p: Vector2 in [Vector2(421.58,-2975.80),Vector2(427.32,-2969.70),Vector2(433.49,-2963.14)]:
		var deck := Bridges.sample(grids.get(id,{}),p-Vector2(id)*City.TILE,INF)
		check(is_finite(deck.y) and deck.y-0.55-terrain_at(p)>=2.6,
				"Freier Fußweg unter der Straße der Nationen bei "+str(p))

# On the short A 71 and B 4 overpasses most of the climb is on the approach.
func approach(line: PackedVector2Array) -> void:
	var axis := line[0].direction_to(line[-1])
	var previous := -INF
	var low := INF
	var high := -INF
	for i in range(-60,ceili(2*line[0].distance_to(line[-1]))+61):
		var p := line[0]+axis*i*0.5
		var ground := terrain_at(p)
		var id := Vector2i((p/City.TILE).floor())
		var deck := Bridges.sample(grids.get(id,{}),p-Vector2(id)*City.TILE,INF)
		var y := maxf(deck.y,ground)
		if is_finite(previous):
			check(absf(y-previous)<=0.05,"Stufe auf der Brückenzufahrt bei "+str(p))
		low = minf(low,y)
		high = maxf(high,y)
		previous = y
	check(high-low>0.8,"Rampe verläuft über die Brückenenden hinaus")

func pier_clearance() -> void:
	# Two pier pairs at x=34 and x=55. Only one leg of the first pair
	# touches the crossing. The second pair should still be generated.
	var deck := {"kind":"path","width":2.5,"bridge":true,"levels":Vector2(8,8),
			"points":PackedVector2Array([Vector2(10,50),Vector2(70,50)])}
	var street := {"kind":"residential","bridge":false,"width":5.4,
			"points":PackedVector2Array([Vector2(34,20),Vector2(34,47)])}
	var flat := func(_at: Vector2) -> float: return 0.0
	var spans := Bridges.new()
	spans.add(deck,[deck,street],flat,City.TILE,Ground.PAVING,Ground.PAVING)
	var kept := false
	for vertex in spans.fixtures.points:
		# Ignore the apron at each end of the deck.
		if vertex.y<1 and vertex.x>10 and vertex.x<70:
			check(vertex.x>50,"Keine Stütze auf der Einmündung")
			kept = true
	check(kept,"Freies Stützenpaar bleibt erhalten")
	var corner := PackedVector2Array([Vector2(36,48),Vector2(36,52),Vector2(33,50)])
	var data := {"faces":[{"points":corner}]}
	check(not Bridges._pier_clear(Vector3(32.3,8,50),0.38,[],data,deck),"Abstand zur Kreuzungsecke")
	check(not Bridges._pier_clear(Vector3(35,8,50),0.38,[],data,deck),"Kreuzungsfläche freihalten")
	var id := Vector2i(2,4)
	var cell := city.read_cell(id)
	var found := false
	for road: Dictionary in cell.roads:
		if road.id!=819340169:
			continue
		found = true
		var bridge := Bridges.new()
		bridge.add(road,cell.roads,city.elevation_for(id),City.TILE,Ground.PAVING,Ground.PAVING,cell)
		var crossing := Vector2(127.78,23.54)
		var level := Bridges.sample(bridge.grid,crossing,INF).y
		check(is_finite(level),"Mauerkronenbrücke über dem Lauentor")
		for vertex in bridge.fixtures.points:
			if vertex.y<level-4.0:
				check(Vector2(vertex.x,vertex.z).distance_to(crossing)>5,"Lauentor unter der Brücke frei")
	check(found,"Mauerkronenbrücke im Kartenpaket")

# Join a two-lane span to a reversed, wider span in a bend. A street
# underneath the first span must not punch holes in the guardrails.
func joined_spans() -> void:
	var p := Vector2(100,100)
	var a := {"kind":"motorway","surface":"asphalt","width":7.0,"bridge":true,
			"points":PackedVector2Array([Vector2(40,100),p]),"oneway":1,
			"forward":2,"backward":0,"both":0,"levels":Vector2(8,8)}
	var b := {"kind":"motorway","surface":"asphalt","width":11.5,"bridge":true,
			"points":PackedVector2Array([Vector2(160,118),p]),"oneway":-1,
			"forward":0,"backward":3,"both":0,"levels":Vector2(8,8)}
	var street := {"kind":"primary","bridge":false,"width":9.0,
			"points":PackedVector2Array([Vector2(70,50),Vector2(70,150)])}
	var spans := Bridges.new()
	var flat := func(_at: Vector2) -> float: return 0.0
	for road in [a,b]:
		spans.add(road,[a,b,street],flat,City.TILE,Ground.ASPHALT,Ground.PAVING)
	var tile := Node3D.new()
	root.add_child(tile)
	spans.attach(tile)
	await physics_frame
	var space := tile.get_world_3d().direct_space_state
	var tangent := (Vector2.RIGHT+p.direction_to(b.points[0])).normalized()
	for i in range(-28,29):
		for step: float in [-0.25,0.0,0.25]:
			var q := p+tangent.orthogonal()*i*0.25+tangent*step
			var contact := Bridges.sample(spans.grid,q,INF)
			var top := Vector3(q.x,10,q.y)
			var ray := PhysicsRayQueryParameters3D.create(top,top-Vector3.UP*4,1)
			var hit := space.intersect_ray(ray)
			check(is_finite(contact.y) and not hit.is_empty() and absf(hit.position.y-contact.y)<0.012,
					"Lücke am Brückenstoß "+str(q))
			if absi(i)<=21:
				check(contact.x==1,"Durchgehender Asphalt am Stoß "+str(q))
	for side in [-1,1]:
		for x in [68.5,70.0,71.5,99.5,100.5]:
			var start := Vector3(x,8.5,100)
			var ray := PhysicsRayQueryParameters3D.create(start,start+Vector3.BACK*side*10,4)
			check(not space.intersect_ray(ray).is_empty(),"Geländer über Unterführung und am Stoß "+str(x))
	check(not is_finite(Bridges.sample(spans.grid,Vector2(70,100),0).y),"Untere Straße bleibt frei")
	tile.queue_free()
	await process_frame

# Steinatalbrücke, A 71. Verify all three lanes at the fork including the
# one leaving the main carriageway. The opposite bridge has its own deck.
# Trace the entire curved A 71 slab across tile seams, including the
# on-ramp node inside a way. Both directions must share the same grade.
func viaduct() -> void:
	var local_grids := {}
	var last := INF
	var line := PackedVector2Array()
	for road in city.read_cell(Vector2i(-90,153)).roads:
		if road.id==4779372:
			line = Transform2D(0,Vector2(-90,153)*City.TILE)*road.points
	check(line.size()>2,"Gegenfahrbahn der Steinatalbrücke")
	for i in line.size()-1:
		var dir := line[i].direction_to(line[i+1])
		var length := line[i].distance_to(line[i+1])
		for j in ceili(length):
			var first := line[i].lerp(line[i+1],j/ceilf(length))
			var level := INF
			for offset in range(0,16,2):
				var point := first+dir.orthogonal()*offset
				var id := Vector2i((point/City.TILE).floor())
				if not local_grids.has(id):
					var spans := Bridges.new()
					spans.add_decks(city.read_cell(id),City.TILE,city.elevation_for(id))
					local_grids[id] = spans.grid
				var hit := Bridges.sample(local_grids[id],point-Vector2(id)*City.TILE,INF)
				check(is_finite(hit.y),"Lücke im Brückendeck "+str(point))
				if offset==0:
					level = hit.y
					if is_finite(last):
						check(absf(level-last)<0.035,"Höhensprung auf der A 71 "+str(point))
					last = level
				check(absf(level-hit.y)<0.05,"Getrennte Fahrbahnhöhen "+str(point))
	check(local_grids.size()>=4,"Brückenprüfung über Kachelgrenzen")

func steinatal() -> void:
	var id := Vector2i(-90,153)
	var cell := city.read_cell(id)
	var spans := Bridges.new()
	spans.add_decks(cell,City.TILE,city.elevation_for(id))
	var found := 0
	for road in cell.roads:
		if road.id not in [248882620,729876726,27600359]:
			continue
		if city.viaducts.is_empty():
			spans.add(road,cell.roads,city.elevation_for(id),City.TILE,Ground.ASPHALT,Ground.PAVING)
		else:
			check(road.structure==-4779372,"Gemeinsame Platte am Abzweig %d" % road.id)
		check(not spans.stripes.is_empty(),"Markierung am Brückenabzweig %d" % road.id)
		found += 1
	check(found==3,"Drei Abschnitte der Steinatalbrücke")
	var node := Vector2(91.1,27.0)
	var dir := Vector2(-19.9,27.9).normalized()
	var right := -dir.orthogonal()
	for n in range(-10,11):
		for lane: int in [-1,0,1]:
			var p := node+dir*n+right*(2.15+lane*3.83)
			var top := Bridges.sample(spans.grid,p,INF)
			check(top.x==1,"Asphalt am Brückenabzweig "+str(p))
			for j in range(0,spans.barriers.size(),6):
				var a: Vector3 = spans.barriers[j]
				var b: Vector3 = spans.barriers[j+1]
				var nearest := Geometry2D.get_closest_point_to_segment(p,Vector2(a.x,a.z),Vector2(b.x,b.z))
				check(nearest.distance_to(p)>0.9,"Geländer auf der Abfahrt "+str(p))

func run() -> void:
	await joined_spans()
	root.add_child(project)
	if not city.load_data():
		printerr("Fehlender Erfurt-Index oder unvollständiges Archiv")
		quit(1)
		return
	pier_clearance()
	if city.statewide:
		steinatal()
		if not city.viaducts.is_empty():
			viaduct()
	for z in City.GRID.y:
		for x in City.GRID.x:
			collect(City.FIRST+Vector2i(x,z))
	await physics_frame
	await physics_frame
	var space := project.get_world_3d().direct_space_state
	for line: PackedVector2Array in lines:
		measure(space,line)
	shared_bridge(space)
	separate_bridges()
	footpath_clearance()
	check(approaches.size()==2,"Zufahrten zur A 71 und B 4")
	for line: PackedVector2Array in approaches.values():
		approach(line)
	check(lines.size()>=850 and seams>0,"Brücken auch außerhalb der Altstadt")
	print("ERFURT | Abschnitte ",lines.size()," | Kachelwechsel ",seams," | Messungen ",samples,
			" | größte Abweichung ",largest*1000," mm | Fehler ",failures)
	project.queue_free()
	await process_frame
	quit(1 if failures else 0)
