extends SceneTree
## Adjacent terrain patches may independently switch LOD. Every outer edge
## must match the original grid, every inner edge must have a counterpart.
const M = preload("../classic/germany/model.gd")
const Land = preload("../classic/germany/land.gd")
const Scenery = preload("../classic/germany/classic_scenery.gd")
const Village = preload("../classic/germany/village.gd")
const Road = preload("../classic/germany/road.gd")
const Farms = preload("../classic/germany/farms.gd")

func _initialize() -> void:
	if not check_delineators():
		printerr("Leitpfosten nur in Eigen erwartet")
		quit(1)
		return
	if not check_roadworks():
		printerr("Baustellenschild in Classic unvollständig")
		quit(1)
		return
	for size in [Vector2i(36,36),Vector2i(13,10),Vector2i(8,9)]:
		if not check_patch(size.x,size.y):
			printerr("Fehler in der Gelände-Fernstufe ",size)
			quit(1)
			return
	print("Gelände-Fernstufen geschlossen, Materialgrenzen und Erhebung erhalten")
	if ResourceLoader.exists(Scenery.PACK):
		var pack := load(Scenery.PACK)
		# Older conversions only have replacement buildings.
		if pack.has_meta("terrain") and not check_classic(pack.get_meta("terrain")):
			printerr("Fehler im vereinfachten Classic-Gelände")
			quit(1)
			return
	quit()

# In addition to the continuous verges, three crests have separate posts
# in the farm scenery. Classic must replace those batches too.
func check_delineators() -> bool:
	var course := preload("../classic/germany/course.gd").new()
	for classic in [false,true]:
		var road := Road.new()
		road.is_classic = classic
		for side in [-1,1]:
			road._post(Vector3.ZERO,Basis.IDENTITY,side)
		var farms := Farms.new(null,{"course":course},classic)
		farms._crest(2376)
		if road.m.points.is_empty()!=classic or farms.m.points.is_empty()!=classic:
			return false
		if classic and not farms.traffic_signs:
			return false
	return true

# Force the same removal of small fittings as on the motorway. Probe the
# figure itself, since the black heap alone used to survive this pass.
func check_roadworks() -> bool:
	var sign := Village.new(null,{"course":null},true)
	sign.roadworks()
	var m := sign.m
	for i in 20:
		m.box(Vector3.DOWN*i,Vector3.ONE,Color.GRAY)
	m.simplify(.24)
	if m.lods.is_empty():
		return false
	var indices: PackedInt32Array = m.lods.values()[0]
	var probes := [Vector2(-.04,.42),Vector2(.20,.13),Vector2(.50,-.35),Vector2(.13,-.35),Vector2(-.41,-.25)]
	for i in range(0,indices.size(),3):
		if m.ink[indices[i]]!=Village.INK:
			continue
		var tri := PackedVector2Array()
		for j in 3:
			var p := m.points[indices[i+j]]
			tri.append(Vector2(p.x,p.y-3.54))
		for k in range(probes.size()-1,-1,-1):
			if Geometry2D.point_is_inside_triangle(probes[k],tri[0],tri[1],tri[2]):
				probes.remove_at(k)
	return probes.is_empty()

func check_classic(terrain: Dictionary) -> bool:
	var points := PackedVector3Array()
	var ids := PackedInt32Array()
	for z in range(0,Land.H-1,Land.PATCH):
		for x in range(0,Land.W-1,Land.PATCH):
			var mesh := terrain.get("Contour_%d_%d" % [x,z]) as Mesh
			if not mesh:
				return false
			var data := mesh.surface_get_arrays(0)
			var offset := points.size()
			for i: int in data[Mesh.ARRAY_INDEX]:
				ids.append(offset+i)
			for p: Vector3 in data[Mesh.ARRAY_VERTEX]:
				var cell := (Vector2(p.x,p.z)-Land.ORIGIN)/Land.STEP
				points.append(Vector3(cell.x,p.y,cell.y))
	var cells := (Land.W-1)*(Land.H-1)
	print("Classic-Gelände ",ids.size()/3," von ",cells*2," Dreiecken")
	return ids.size()/3<cells and closed(points,ids,Land.W-1,Land.H-1)

func check_patch(w: int,h: int) -> bool:
	var m := M.new()
	for z in h:
		for x in w:
			var p := Vector3(x,0,z)
			var tile := M.ROCK if x==3 else M.PASTURE
			m.panel(p,p+Vector3.RIGHT,p+Vector3.RIGHT+Vector3.BACK,p+Vector3.BACK,Color.WHITE,tile,Vector2.ONE)
	for i in m.points.size():
		if m.points[i]==Vector3(5,0,5):
			m.points[i].y = 1
	Land._relief(m,w,h)
	if m.lods.is_empty():
		return false
	var ids: PackedInt32Array = m.lods.values()[0]
	var peak := false
	for i in range(0,ids.size(),3):
		var a := m.points[ids[i]]
		var b := m.points[ids[i+1]]
		var c := m.points[ids[i+2]]
		peak = peak or a.y==1 or b.y==1 or c.y==1
		var center := (a.x+b.x+c.x)/3.0
		if (m.tags[ids[i]].y==M.ROCK)!=(center>=3 and center<4):
			return false
	return peak and closed(m.points,ids,w,h)

func closed(points: PackedVector3Array,ids: PackedInt32Array,w: int,h: int) -> bool:
	var edges := {}
	var heights := {}
	var area := 0.0
	for i in range(0,ids.size(),3):
		var a := points[ids[i]]
		var b := points[ids[i+1]]
		var c := points[ids[i+2]]
		var twice := (c-a).cross(b-a).y
		if twice<=0:
			return false
		area += twice*.5
		for j in 3:
			var p := points[ids[i+j]]
			var q := points[ids[i+(j+1)%3]]
			var edge := Vector2i(int(p.x+p.z*(w+1)),int(q.x+q.z*(w+1)))
			if heights.get(edge.x,p.y)!=p.y or edges.has(edge):
				return false
			heights[edge.x] = p.y
			if not edges.erase(Vector2i(edge.y,edge.x)):
				edges[edge] = true
	for x in w:
		if not edges.erase(Vector2i(x,x+1)) or not edges.erase(Vector2i(x+1,x)+Vector2i.ONE*h*(w+1)):
			return false
	for z in h:
		var left := Vector2i(z+1,z)*(w+1)
		if not edges.erase(left) or not edges.erase(Vector2i(left.y,left.x)+Vector2i.ONE*w):
			return false
	return edges.is_empty() and area==w*h
