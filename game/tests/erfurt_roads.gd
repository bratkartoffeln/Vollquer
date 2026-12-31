extends "res://tests/course.gd"
## Sample each actual road crossing on both sides of each tile seam.
## A curve that only touches an edge need not extend into the next tile.
const City = preload("../world/map_data.gd")
const Roads = preload("../world/roads.gd")
const SIDE := int(City.TILE*100)
var edges := {}
var crossings := {}
var faces := 0
var markings := 0

func edge(id: Vector2i, axis: int, lo: int, hi: int, side: int) -> void:
	var spans: Array = edges.get_or_add(Vector3i(id.x,id.y,axis),[[],[]])
	spans[side].append(Vector2i(mini(lo,hi),maxi(lo,hi)))

func collect(id: Vector2i, road: Dictionary) -> void:
	if road.bridge or road.kind in ["footway","path","cycleway","bridleway","steps"]:
		return
	var line: PackedVector2Array = road.points
	var profile: Array = road.profile
	if not profile.is_empty():
		# The OSM way can follow a through lane, even the boundary between
		# two lanes. Cross the seam at the actual centre of the asphalt.
		line = line.duplicate()
		var before := line[0].direction_to(line[1]).orthogonal()
		for i in line.size():
			var after := line[i].direction_to(line[i+1]).orthogonal() if i+1<line.size() else before
			var normal := (before+after)/maxf(1.0,1.0+before.dot(after))
			line[i] += normal*(profile[i][0]+profile[i][-1])*0.005
			before = after
	for axis in 2:
		if id[axis]==0:
			continue
		for i in line.size()-1:
			var a := line[i]
			var b := line[i+1]
			if a[axis]==b[axis] or a[axis]*b[axis]>0:
				continue
			var t := -a[axis]/(b[axis]-a[axis])
			var at := roundi(100*lerpf(a[1-axis],b[1-axis],t))
			if at>=0 and at<SIDE:
				var key := Vector3i(id.x,id.y,axis)
				var width: float = road.width
				if not profile.is_empty():
					var start: Array = profile[i]
					var end: Array = profile[i+1]
					width = lerpf(start[-1]-start[0],end[-1]-end[0],t)*0.01
				crossings.get_or_add(key,[]).append(Vector2i(at,roundi(width*45)))

func covers(spans: Array, at: int) -> bool:
	for span: Vector2i in spans:
		if span.x<=at and at<=span.y:
			return true
	return false

func inspect(id: Vector2i, data: Dictionary) -> void:
	for face: Dictionary in data.faces:
		var poly: PackedVector2Array = face.points
		var order := Roads.triangles(poly)
		check(not order.is_empty(),"Fahrbahn ohne Dreiecke bei "+str(id))
		faces += 1
		if face.code==7:
			continue
		var a := Vector2i((poly[-1]*100).round())
		for p in poly:
			var b := Vector2i((p*100).round())
			if a.x==b.x:
				if a.x==0:
					edge(id,0,a.y,b.y,0)
				if a.x==SIDE:
					edge(id+Vector2i.RIGHT,0,a.y,b.y,1)
			if a.y==b.y:
				if a.y==0:
					edge(id,1,a.x,b.x,0)
				if a.y==SIDE:
					edge(id+Vector2i.DOWN,1,a.x,b.x,1)
			a = b
	for road: Dictionary in data.roads:
		collect(id,road)
	for patch in Roads.Markings.paint(data.roads,City.TILE):
		check(patch.size()==4 and patch[0].is_finite() and patch[2].is_finite(),"Fahrbahnmarkierung "+str(id))
		markings += 1

func run() -> void:
	var city := City.new()
	if not city.load_data():
		printerr("Fehlende Erfurter Kartendaten")
		quit(1)
		return
	for z in City.GRID.y:
		for x in City.GRID.x:
			var id := Vector2i(x,z)
			var data := city.read_cell(City.FIRST+id)
			check(not data.is_empty(),"Kartenabschnitt "+str(id))
			if not data.is_empty():
				inspect(id,data)
	# Check five points across 90% of the width, independent of how each
	# neighbouring tile subdivides a junction into materials.
	var tests := 0
	for key: Vector3i in crossings:
		var sides: Array = edges.get(key,[[],[]])
		for cross_section: Vector2i in crossings[key]:
			for offset in [-1.0,-0.5,0.0,0.5,1.0]:
				var at := clampi(cross_section.x+roundi(cross_section.y*offset),0,SIDE)
				check(covers(sides[0],at) and covers(sides[1],at),"Lücke bei %s, %d cm" % [key,at])
				tests += 1
	check(faces>40000 and crossings.size()>9000 and markings>100000,"Straßennetz außerhalb der Altstadt")
	print("ERFURT | Flächen ",faces," | Markierungen ",markings," | Grenzen ",crossings.size(),
			" | Querschnittsproben ",tests," | Fehler ",failures)
	quit(1 if failures else 0)
