extends SceneTree
## Adjacent terrain patches may independently switch LOD. Every outer edge
## must match the original grid, every inner edge must have a counterpart.
const M = preload("../classic/germany/model.gd")
const Land = preload("../classic/germany/land.gd")

func _initialize() -> void:
	for size in [Vector2i(36,36),Vector2i(13,10),Vector2i(8,9)]:
		if not check_patch(size.x,size.y):
			printerr("Fehler in der Gelände-Fernstufe ",size)
			quit(1)
			return
	print("Gelände-Fernstufen geschlossen, Materialgrenzen und Erhebung erhalten")
	quit()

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
	var edges := {}
	var peak := false
	var area := 0.0
	for i in range(0,ids.size(),3):
		var a := m.points[ids[i]]
		var b := m.points[ids[i+1]]
		var c := m.points[ids[i+2]]
		var twice := (c-a).cross(b-a).y
		var center := (a.x+b.x+c.x)/3.0
		if twice<=0 or (m.tags[ids[i]].y==M.ROCK)!=(center>=3 and center<4):
			return false
		area += twice*.5
		for j in 3:
			var p := m.points[ids[i+j]]
			var q := m.points[ids[i+(j+1)%3]]
			peak = peak or p.y==1
			var edge := Vector2i(int(p.x+p.z*(w+1)),int(q.x+q.z*(w+1)))
			if not edges.erase(Vector2i(edge.y,edge.x)):
				edges[edge] = true
	for x in w:
		if not edges.erase(Vector2i(x,x+1)) or not edges.erase(Vector2i(x+1,x)+Vector2i.ONE*h*(w+1)):
			return false
	for z in h:
		var left := Vector2i(z+1,z)*(w+1)
		if not edges.erase(left) or not edges.erase(Vector2i(left.y,left.x)+Vector2i.ONE*w):
			return false
	return peak and edges.is_empty() and area==w*h
