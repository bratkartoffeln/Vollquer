extends RefCounted
## One render surface per model, in physical units. Moving.setup_model
## expands local Y, while the level shader expands terrain at draw time.
const Grid = preload("surface_grid.gd")
const SCALE := Vector3(1,Grid.XZ/Grid.Y,1)
const CHROME := Color(0.85,0.89,0.94,0.5)
const STEEL := Color(0.47,0.52,0.58,0.75)
const BLACK := Color(0.066,0.076,0.091,0.25)
const RUBBER := Color(0.14,0.15,0.17,0.25)
# UV2.x distinguishes mesh parts. UV2.y selects the panel treatment
# in terrain.gdshader or stores the direction of a rotating wheel.
enum Finish {
	REPLACED = -1, PAINT = 1, WINDOWS, METAL, RUBBER, GLASS, GONDOLA,
	PASSENGER, GOLD, SIDE_GLASS, TRAILER, CRANE_GLASS, TRAWLER_GLASS, TRACTOR
}
const PANEL := 4
const METAL := 5
const ROTOR := 6
const SPOKE := 7

var points := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uv := PackedVector2Array()
var tags := PackedVector2Array()
var indices := PackedInt32Array()
var units := Vector3.ONE
var tile := Vector2.ZERO
var rolling := false

func _init(terrain := false) -> void:
	if terrain:
		units = SCALE

func _point(p: Vector3, n: Vector3, ink: Color, st: Vector2, tag: Vector2) -> void:
	points.append(p/SCALE)
	normals.append((n*SCALE).normalized())
	uv.append(st)
	colors.append(ink)
	tags.append(tag)

func _quad(i: int) -> void:
	indices.append_array(PackedInt32Array([i,i+1,i+2,i,i+2,i+3]))

func blade(center: Vector3, along: Vector3, ray: Vector2) -> void:
	var width := ray.orthogonal()
	_quad(points.size())
	for p: Vector2 in [ray*0.27-width*0.09,ray*1.86-width*0.11,ray*1.85+width*0.32,ray*0.27+width*0.12]:
		_point(center+along*p.x+Vector3.UP*p.y,along.cross(Vector3.UP),STEEL,p,Vector2(ROTOR,0))

func face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, ink: Color) -> void:
	var n := (c-a).cross(b-a).normalized()
	_quad(points.size())
	for p: Vector3 in [a,b,c,d]:
		_point(p,n,ink,tile,Vector2(METAL,0))

func box(center: Vector3, size: Vector3, ink: Color) -> void:
	var half := size*units*0.5
	for i in 3:
		var u := Vector3.ZERO
		var v := Vector3.ZERO
		var w := Vector3.ZERO
		u[i] = half[i]
		v[(i+1)%3] = half[(i+1)%3]
		w[(i+2)%3] = half[(i+2)%3]
		for sign_x in [-1,1]:
			var p := center*units+u*float(sign_x)
			face(p-v-w,p-v+w,p+v+w,p+v-w,ink)

# Revolve a cross section around any axle. The two radii may differ,
# making the same strip useful for bevels, rims and recessed engine intakes.
func band(a: Vector3, b: Vector3, axis: Vector3, r0: float, r1: float,
		ink: Color, sides := 24) -> void:
	var u := axis.cross(Vector3.UP if absf(axis.y)<0.9 else Vector3.RIGHT).normalized()
	var v := axis.cross(u)
	var length := (b-a).dot(axis)
	for i in sides:
		var angle := TAU*i/sides
		var radial := u*cos(angle)+v*sin(angle)
		var n := (radial*length+axis*(r0-r1)).normalized()
		var k := points.size()
		var j := k+2 if i+1<sides else k-2*i
		_point(a+radial*r0,n,ink,tile,Vector2(METAL,0))
		_point(b+radial*r1,n,ink,tile,Vector2(METAL,0))
		if r0>0:
			indices.append_array(PackedInt32Array([k,k+1,j]))
		if r1>0:
			indices.append_array(PackedInt32Array([k+1,j+1,j]))

func rod(a: Vector3, b: Vector3, radius: float, ink: Color, sides := 10) -> void:
	a *= units
	b *= units
	if a.is_equal_approx(b):
		return
	var axis := (b-a).normalized()
	band(a,b,axis,radius,radius,ink,sides)
	band(a,a,axis,0,radius,ink,sides)
	band(b,b,axis,radius,0,ink,sides)

# Keep the lowest point on the contact plane. Rail wheels have a wider
# steel rim, road wheels a rounded rubber shoulder.
func wheel(center: Vector3, axis: Vector3, radius: float, width: float, rail := false) -> void:
	center *= units
	axis = axis.normalized()
	var offset := axis*width*0.5
	var tread := STEEL if rail else RUBBER
	var rim := radius*(0.78 if rail else 0.60)
	band(center-offset*0.73,center+offset*0.73,axis,radius,radius,tread)
	for sign_x: float in [-1.0,1.0]:
		var dir := axis*sign_x
		var p := center+offset*sign_x
		var shoulder := center+offset*sign_x*0.73
		var barrel := center+offset*sign_x*0.86
		band(shoulder,p,dir,radius,radius*0.91,tread)
		band(p,p,dir,radius*0.91,rim,tread)
		band(p,barrel,dir,rim,rim*0.78,CHROME)
		band(barrel,barrel,dir,rim*0.78,rim*0.36,BLACK)
		band(barrel,p+dir*width*0.05,dir,rim*0.36,rim*0.29,STEEL,12)
		var cap := p+dir*width*0.05
		band(cap,cap,dir,rim*0.29,0,CHROME,12)
		var start := points.size()
		var spoke := Vector3.UP*rim
		for i in 6:
			var edge := dir.cross(spoke)*0.084
			face(cap+spoke*0.26-edge,cap+spoke*0.26+edge,barrel+spoke*0.81+edge,barrel+spoke*0.81-edge,STEEL)
			spoke = spoke.rotated(dir,TAU/6)
		# Only the spokes break the rotational symmetry of the wheel.
		if rolling:
			var forward := dir.cross(Vector3.UP)
			for k in range(start,points.size()):
				var local := points[k]*SCALE-center
				uv[k] = Vector2(local.y,local.dot(forward))
				tags[k] = Vector2(SPOKE+radius,atan2(forward.z,forward.x))
				normals[k] = dir

# Stagger two tiers of bevelled ingots inside the four measured rim
# corners. The load tile also drives the lamp and cable animation.
func gold(a: Vector3, b: Vector3, c: Vector3, d: Vector3, cell: Vector2) -> void:
	var save := tile
	tile = cell
	a *= SCALE
	b *= SCALE
	c *= SCALE
	d *= SCALE
	var u := (b-a)*0.14
	var v := (d-a)*0.11
	var center := (a+b+c+d)*0.25
	for layer in 2:
		for i in 3-layer:
			for j in 4-layer:
				var p := center+u*((i-1)*2.21+layer)+v*((j-1.5)*2.18+layer)
				p.y += layer*0.115
				var tint := Color(0.94,0.55+0.052*((i+j)%3),0.065,0.5)
				var top := p+Vector3.UP*0.125
				var edges := [-u-v,u-v,u+v,-u+v]
				for k in 4:
					face(p+edges[k],p+edges[k-1],top+edges[k-1]*0.79,top+edges[k]*0.79,tint)
				face(top+edges[0]*0.79,top+edges[1]*0.79,top+edges[2]*0.79,top+edges[3]*0.79,tint)
	tile = save

# Retain the original UVs. Average normals only across gentle bends, so
# sheet-metal seams, window frames and the edges of roofs remain crisp.
func panels(raw: PackedVector3Array, coords: PackedVector2Array, faces: PackedInt32Array,
		finishes: Dictionary, opaque := false) -> void:
	var adjacent := {}
	var start := points.size()
	for j in range(0,faces.size(),3):
		var a := raw[faces[j]]*SCALE
		var b := raw[faces[j+1]]*SCALE
		var c := raw[faces[j+2]]*SCALE
		var n := (c-a).cross(b-a).normalized()
		if n.is_zero_approx():
			continue
		var finish: int = finishes.get(faces[j]/3,Finish.PAINT)
		for k in 3:
			var index := faces[j+k]
			indices.append(points.size())
			_point(raw[index]*SCALE,n,Color.WHITE,coords[index],Vector2(PANEL,finish+int(opaque)*16))
			var key := points[-1]
			if not adjacent.has(key):
				adjacent[key] = []
			if not adjacent[key].has(n):
				adjacent[key].append(n)
	for i in range(start,points.size()):
		var n := (normals[i]/SCALE).normalized()
		var sum := Vector3.ZERO
		for other: Vector3 in adjacent[points[i]]:
			if absf(n.dot(other))>0.63:
				sum += other*signf(n.dot(other))
		normals[i] = (sum*SCALE).normalized()

func build() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = normals
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = tags
	a[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return mesh
