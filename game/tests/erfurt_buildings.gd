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

func run() -> void:
	geometry()
	var city := City.new()
	if not city.load_data():
		quit(1)
		return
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
