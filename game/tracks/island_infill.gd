extends RefCounted
## Close the parts of Snake Island that had no surface in the original
## overhead view. Keep the outline tied to the actual imported triangles.
var edge_count := {}
var crest := {}
var water := {}
var rim := PackedVector3Array()
var mesh: SurfaceTool
var first := 0
var transform: Transform3D
var sign_x: float
var relief: FastNoiseLite

# Adjacent strips of the west slope have the same x and height, but
# disagree along z by up to four source units, from summit to beach.
func join_crest(p: Vector3, side: float) -> Vector3:
	if p.y< -39.35 or p.y> -30 or not Rect2(-166,12,16,6).has_point(Vector2(side*p.x,p.z)):
		return p
	var key := Vector2(p.x,p.y)
	if not crest.has(key):
		crest[key] = p
	var q: Vector3 = crest[key]
	return q if absf(p.z-q.z)<0.2 else p

func inspect(tile: int, a: Vector3, b: Vector3, c: Vector3, side: float) -> void:
	if tile not in [206,207,220,221,222,223,238,239]:
		return
	var tri := [a,b,c]
	for i in 3:
		var p: Vector3 = tri[i]
		var q: Vector3 = tri[i-1]
		if maxf(p.y,q.y)<-39.35 or maxf(p.y,q.y)>-28:
			continue
		if not Rect2(-151.5,-25,55.7,101).has_point(Vector2(side*p.x,p.z)) \
				or not Rect2(-151.5,-25,55.7,101).has_point(Vector2(side*q.x,q.z)):
			continue
		var seam := [p,q] if p<q else [q,p]
		edge_count[seam] = edge_count.get(seam,0)+1

# The ridgeline runs between two shore tips.
func outline(side: float) -> void:
	var spans := []
	var start := Vector3.ZERO
	for pair: Array in edge_count:
		if edge_count[pair]==1:
			spans.append(pair)
			for p: Vector3 in pair:
				if p.y< -39.35 and p.x*side<start.x*side:
					start = p
	rim.append(start)
	while not spans.is_empty():
		if rim.size()>1 and rim[-1].y< -39.35:
			break
		var found := false
		for pair: Array in spans:
			for i in 2:
				if pair[i]==rim[-1]:
					rim.append(pair[1-i])
					spans.erase(pair)
					found = true
					break
			if found:
				break
		if not found:
			rim.clear()
			return
	if rim.size()<3 or rim[-1].y> -39.35:
		rim.clear()
		return
	rim.append(Vector3(-122.895*side,-39.396,-3.96))

# The old wave layer also covered two large holes in open water. Rebuild
# closed rings at sea level, leaving all open-ended horizon edges alone.
func water_edge(a: Vector3, b: Vector3, ocean: bool) -> void:
	if a==b or maxf(a.y,b.y)> -39.35:
		return
	var edge := [a,b] if a<b else [b,a]
	if water.has(edge):
		water[edge] = false
	else:
		water[edge] = ocean or maxf(a.y,b.y)< -45.6

func _sea() -> void:
	var spans := []
	for edge: Array in water:
		if water[edge]:
			spans.append(edge)
	while not spans.is_empty():
		var loop := PackedVector3Array(spans.pop_back())
		while loop[0]!=loop[-1]:
			var next := spans.find_custom(func(edge: Array): return loop[-1] in edge)
			if next<0:
				break
			var edge: Array = spans.pop_at(next)
			loop.append(edge[1] if edge[0]==loop[-1] else edge[0])
		if loop[0]!=loop[-1]:
			continue
		var uv := PackedVector2Array()
		for i in loop.size()-1:
			uv.append(Vector2(loop[i].x*sign_x,loop[i].z))
		for index in Geometry2D.triangulate_polygon(uv):
			_point(loop[index],90,Vector2.ONE*0.5,Color(0,0,1,0.96))

func _point(p: Vector3, tile: int, st: Vector2, color: Color) -> void:
	mesh.set_color(color)
	mesh.set_uv((Vector2(tile%16,floori(tile/16.0))+Vector2.ONE*0.02+st*0.96)/16.0)
	mesh.set_uv2(Vector2.ZERO)
	mesh.add_vertex(transform*p)
	mesh.add_index(first)
	first += 1

# Leave a clear disc across each boundary segment. Its endpoints then
# share a Delaunay edge and the new patch meets the old rim exactly.
func _rock(points: PackedVector3Array) -> void:
	var polygon := PackedVector2Array()
	for p in points:
		polygon.append(Vector2(p.x*sign_x,p.z))
	var grid := polygon.duplicate()
	for j in 35:
		for i in 19:
			var p := Vector2(-150+i*3.0+1.5*(j%2),-23+j*2.7)
			if not Geometry2D.is_point_in_polygon(p,polygon):
				continue
			var outside := false
			var nearest := INF
			var height := 0.0
			for k in polygon.size():
				var a := polygon[k-1]
				var b := polygon[k]
				if (p-a).dot(p-b)<=0.01:
					outside = true
					break
				var q := Geometry2D.get_closest_point_to_segment(p,a,b)
				if p.distance_to(q)<nearest:
					nearest = p.distance_to(q)
					height = lerpf(points[k-1].y,points[k].y,a.distance_to(q)/a.distance_to(b))
			if outside or nearest<0.7:
				continue
			var shore := (p.x+122.895)*-0.607+(p.y+3.96)*0.795
			var peak := lerpf(-39.396,-28.8+relief.get_noise_2d(p.x,p.y)*1.6,smoothstep(0.0,12.0,shore))
			var h := lerpf(height,peak,smoothstep(0.0,6.0,nearest))
			grid.append(p)
			points.append(Vector3(p.x*sign_x,h,p.y))
	var triangles := Geometry2D.triangulate_delaunay(grid)
	for i in range(0,triangles.size(),3):
		var a := points[triangles[i]]
		var b := points[triangles[i+1]]
		var c := points[triangles[i+2]]
		var middle := (a+b+c)/3.0
		if not Geometry2D.is_point_in_polygon(Vector2(middle.x*sign_x,middle.z),polygon):
			continue
		var n := (c-a).cross(b-a).normalized()
		if n.y<0.0:
			n = -n
		n = n*0.5+Vector3.ONE*0.5
		for point: Vector3 in [a,b,c]:
			var st := Vector2(pingpong(point.x*sign_x/17.0,1.0),pingpong((point.z+point.y)/15.0,1.0))
			_point(point,221,st,Color(n.x,n.y,n.z,0.84))

func build(surface: SurfaceTool, offset: int, inverse: Transform3D, side: float, noise: FastNoiseLite, curves) -> void:
	mesh = surface
	first = offset
	transform = inverse
	sign_x = side
	relief = noise
	_sea()
	var points := PackedVector3Array()
	for i in rim.size():
		var a := rim[i-1]
		var b := rim[i]
		var bend = curves.bends.get(curves._key(a,b))
		for j in (curves.STEPS if bend else 1):
			points.append(bend.at(a,j) if bend else a)
	if not points.is_empty():
		_rock(points)
	# Extend the existing promenade paving under the sides of the open
	# block. Its walls still meet the water at their original positions.
	for row in 6:
		for col in 11:
			for st: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
				var p := (Vector2(col,row)+st)/Vector2(11,6)
				_point(Vector3(lerpf(68.18,109.22,p.x)*side,-37.254,lerpf(-247.73,-225.08,p.y)),
						188,st,Color.WHITE)
