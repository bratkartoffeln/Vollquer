extends RefCounted
## Bake a small moving linkage once per Eigen shell. Use the actual bowed
## pane triangles, not a flat plane through the four corners of the glass.
const STEPS := 16
const RUBBER := Color(0.028,0.032,0.038,0.25)
const ARM := Color(0.16,0.18,0.22,0.75)
const CAP := Color(0.48,0.51,0.56,0.5)
const ATLAS := Vector2(1024,512)
const TILES := [[2,4],[33,19],[23,-1],[45,31],[66,64],[8,53],[83,82],
		[100,102],[70,-1],[13,59],[42,40]]
# Lower left to upper right in shell space. Several source cells are
# flipped on one or both axes. Bug's two panels have their own 0..1 UVs.
const PANES := {
	2:Vector4(61,29,3,5), 4:Vector4(59,22,5,2),
	33:Vector4(3,29,61,7), 19:Vector4(7,26,57,4),
	23:Vector4(2,25,62,4),
	45:Vector4(3,3,61,29), 31:Vector4(3,29,61,5),
	66:Vector4(3,3,61,29), 64:Vector4(7,22,57,3),
	8:Vector4(60.5,31,33.3,11.5), 53:Vector4(10.5,28.5,20.5,11),
	83:Vector4(60,22,4,4), 82:Vector4(50,21,37,5),
	100:Vector4(1.0/26,3.65/12,25.0/26,11.25/12),
	102:Vector4(0.1,6.1/16,0.9,14.4/16),
	70:Vector4(60.5,31,33.3,4.5),
	13:Vector4(3,3,61,29), 59:Vector4(3,29,61,3),
	42:Vector4(60,3,4,34), 40:Vector4(54,42,10,9)
}

class Pane:
	var pivot: Vector2
	var radius: Vector2
	var stride := 0.0
	var start := 0.08
	var end := 1.76
	var normal: Vector3
	var triangles := PackedVector2Array()
	var points := PackedVector3Array()

	func _init(arrays: Array, tile: int, rear: bool) -> void:
		var rect: Vector4 = PANES[tile]
		var base := Vector2(rect.x,rect.y)
		var size := Vector2(rect.z,rect.w)-base
		var narrow := tile in [53,82]
		if not rear and tile not in [8,70]:
			size.x *= 0.5
		if tile<100:
			base = (base+Vector2(tile%16,floori(tile/16.0))*64)/ATLAS
			size /= ATLAS
		pivot = base+size*Vector2(0.5 if rear else 0.79,0.045)
		radius = size*Vector2(-0.74,0.84)
		if narrow:
			# Bus and Monster have tall, separate rear panes. Keep the
			# arms nearly upright, away from the door and centre pillar.
			radius.x = -1.17*size.x
			stride = (33.0 if tile==53 else -23.0)/ATLAS.x
			start = 1.24
			end = PI-start
		elif rear:
			radius.x = -0.46*size.x
			end = PI-start
		elif tile in [8,70]:
			stride = -29.8/ATLAS.x
		else:
			# Use more of the windscreen where there is no centre pillar.
			pivot.x = base.x+0.74*size.x
			radius.x = -0.69*size.x
			stride = 0.96*size.x
			end = 1.965
		var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var tag := Vector2(4,tile-100) if tile>=100 else Vector2.ONE
		for i in range(0,indices.size(),3):
			var a := indices[i]
			if tags[a]!=tag:
				continue
			if tile<100:
				var center := (uv[a]+uv[indices[i+1]]+uv[indices[i+2]])*ATLAS/3
				if floori(center.x/64)+16*floori(center.y/64)!=tile:
					continue
			for j in 3:
				triangles.append(uv[indices[i+j]])
				points.append(vertices[indices[i+j]])
		var x := at(pivot+Vector2(radius.x*0.4,0))-at(pivot)
		var y := at(pivot+Vector2(0,radius.y*0.65))-at(pivot)
		normal = x.cross(y).normalized()
		if (normal.z>0)!=rear:
			normal = -normal

	func at(st: Vector2) -> Vector3:
		for i in range(0,triangles.size(),3):
			var p := st-triangles[i]
			var a := triangles[i+1]-triangles[i]
			var b := triangles[i+2]-triangles[i]
			var det := a.cross(b)
			if absf(det)<1e-10:
				continue
			var u := p.cross(b)/det
			var v := a.cross(p)/det
			if u>=-0.0001 and v>=-0.0001 and u+v<=1.0001:
				return points[i]*(1-u-v)+points[i+1]*u+points[i+2]*v
		# The two UV islands of Monster's back window have a subpixel
		# seam along a diagonal. Follow the closest triangle edge there.
		var closest := Vector3.ZERO
		var distance := INF
		for i in triangles.size():
			var j := i+1 if i%3!=2 else i-2
			if triangles[i]==triangles[j]:
				continue
			var p := Geometry2D.get_closest_point_to_segment(st,triangles[i],triangles[j])
			if p.distance_squared_to(st)<distance:
				distance = p.distance_squared_to(st)
				closest = points[i].lerp(points[j],p.distance_to(triangles[i])/triangles[i].distance_to(triangles[j]))
		return closest

	func frame() -> Vector4:
		return Vector4(pivot.x,pivot.y,1.0/radius.x,1.0/radius.y)

var mesh := ArrayMesh.new()
var front: Pane
var rear: Pane
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var indices := PackedInt32Array()
var colors := PackedColorArray()

func _init(body: Mesh, model: int) -> void:
	var arrays := body.surface_get_arrays(0)
	front = Pane.new(arrays,TILES[model][0],false)
	if TILES[model][1]>=0:
		rear = Pane.new(arrays,TILES[model][1],true)
	_pose(0.0)
	var base := _geometry()
	var tags := PackedVector2Array()
	tags.resize(vertices.size())
	tags.fill(Vector2(2,0))
	base[Mesh.ARRAY_TEX_UV2] = tags
	base[Mesh.ARRAY_COLOR] = colors
	base[Mesh.ARRAY_INDEX] = indices
	var shapes: Array[Array] = []
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for step in range(1,STEPS+1):
		_pose(float(step)/STEPS)
		mesh.add_blend_shape("Sweep%d" % step)
		shapes.append(_geometry())
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,base,shapes)
	mesh.custom_aabb = body.get_aabb().grow(0.1)
	vertices.clear()
	normals.clear()
	colors.clear()
	indices.clear()
	for pane: Pane in [front,rear]:
		if pane:
			pane.points.clear()
			pane.triangles.clear()

func _geometry() -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	return arrays

func _pose(phase: float) -> void:
	vertices = PackedVector3Array()
	normals = PackedVector3Array()
	for pane: Pane in [front,rear]:
		if pane:
			var reach := pane.radius*Vector2.from_angle(lerpf(pane.start,pane.end,phase))
			_arm(pane,pane.pivot,reach)
			if pane.stride!=0:
				var second: Vector2 = reach
				if pane==rear:
					second.x = -second.x
				_arm(pane,pane.pivot+Vector2(pane.stride,0),second)

func _arm(pane: Pane, origin: Vector2, reach: Vector2) -> void:
	var up := pane.normal
	var pin := pane.at(origin)
	var blade := PackedVector3Array()
	for fraction in [0.18,0.38,0.59,0.8,1.0]:
		blade.append(pane.at(origin+reach*float(fraction))+up*0.012)
	for i in 4:
		_rail(blade[i],blade[i+1],up,0.014,RUBBER)
	var hinge := blade[2]+up*0.018
	_rail(pin+up*0.033,hinge,up,0.012,ARM)
	_rail(blade[1],hinge,up,0.008,ARM)
	_rail(hinge,blade[3],up,0.008,ARM)
	_rail(pin,pin+up*0.035,Vector3.RIGHT,0.023,RUBBER)
	_rail(pin+up*0.035,pin+up*0.041,Vector3.RIGHT,0.016,CAP)

func _rail(a: Vector3, b: Vector3, up: Vector3, width: float, ink: Color) -> void:
	var index := vertices.size()
	var side := (b-a).cross(up).normalized()
	var high := side.cross(b-a).normalized()
	for j in 6:
		var angle := TAU*j/6.0
		var normal := side*cos(angle)+high*sin(angle)
		vertices.append(a+normal*width)
		vertices.append(b+normal*width)
		normals.append(normal)
		normals.append(normal)
		if index+2*j>=colors.size():
			colors.append(ink)
			colors.append(ink)
			var x := index+2*j
			var y := index+2*((j+1)%6)
			indices.append_array(PackedInt32Array([x,y,x+1,y,y+1,x+1]))
			if j>=2:
				indices.append_array(PackedInt32Array([index,x,x-2,index+1,x-1,x+1]))
