extends "res://tests/course.gd"
## Compare the Classic tyre-grid height with an independent Jolt ray at
## half-metre intervals. Only bridge shapes are loaded, so a missing bay
## cannot be hidden by a hit on the riverbed or a lower street.
const City = preload("../world/map_data.gd")
const Ground = preload("../world/ground.gd")
const Bridges = preload("../world/bridges.gd")
const Circuit = preload("../drive/circuit.gd")
var project := Node3D.new()
var city := City.new()
var grids := {}
var lines := {}
var samples := 0
var seams := 0
var largest := 0.0

func collect(id: Vector2i) -> void:
	var cell := city.read_cell(id)
	check(not cell.is_empty(),"Kartenabschnitt %s" % id)
	if cell.is_empty():
		return
	var bridges := Bridges.new()
	var offset := Vector2(id)*City.TILE
	for road: Dictionary in cell.roads:
		if not road.bridge:
			continue
		bridges.add(road,cell.roads,city.sample.bind(offset),City.TILE,Ground._surface(road),Ground.PAVING)
		# The same bridge can be referenced from several adjacent cells.
		var key := PackedVector2Array()
		for p: Vector2 in road.points:
			key.append((p+offset).snapped(Vector2.ONE*0.1))
		lines[key] = road.name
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

func run() -> void:
	root.add_child(project)
	if not city.load_data():
		printerr("Fehlender Erfurt-Index oder unvollständiges Archiv")
		quit(1)
		return
	for z in City.GRID.y:
		for x in City.GRID.x:
			collect(City.FIRST+Vector2i(x,z))
	await physics_frame
	await physics_frame
	var space := project.get_world_3d().direct_space_state
	for line: PackedVector2Array in lines:
		measure(space,line)
	check(lines.size()>=800 and seams>0,"Brücken auch außerhalb der Altstadt")
	print("ERFURT | Abschnitte ",lines.size()," | Kachelwechsel ",seams," | Messungen ",samples,
			" | größte Abweichung ",largest*1000," mm | Fehler ",failures)
	project.queue_free()
	await process_frame
	quit(1 if failures else 0)
