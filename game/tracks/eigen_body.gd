extends RefCounted
## Render-only subdivision of the imported shell. All coordinates, including
## the extra brightwork, stay in the local frame used by the lamp projectors.
const Glass = preload("eigen_glass.gd")
const Wheels = preload("eigen_wheels.gd")
const UNIT := 0.045
const STEPS := 5
var points := PackedVector3Array()
var normals := PackedVector3Array()
var uv := PackedVector2Array()
var finish := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var boundary := {}

static func build(mesh: ArrayMesh, model: int, hubs: PackedVector4Array) -> ArrayMesh:
	if mesh.get_surface_count()!=1 or mesh.surface_get_array_index_len(0):
		return mesh
	var body := new()
	body._shell(mesh.surface_get_arrays(0),mesh.get_aabb(),model)
	body._trim(model)
	body._chassis(hubs,model)
	return body._mesh()

func _mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = finish
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

# Weld positions for shading only. Creases shared across UV islands get
# identical border samples. Keep glass and printed panels on their own UVs.
func _shell(arrays: Array, bounds: AABB, model: int) -> void:
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var joined := {}
	var edges := {}
	var faces := PackedVector3Array()
	for i in range(0,vertices.size(),3):
		var face := (vertices[i+1]-vertices[i]).cross(vertices[i+2]-vertices[i]).normalized()
		faces.append(face)
		if face.is_zero_approx():
			continue # A collapsed source triangle must not hide a boundary.
		for j in 3:
			var p := vertices[i+j]
			var a := vertices[i+(j+1)%3]
			var b := vertices[i+(j+2)%3]
			joined[p] = joined.get(p,Vector3.ZERO)+face*(a-p).angle_to(b-p)
			var key := [a,b] if a<b else [b,a]
			if edges.has(key):
				boundary.erase(key)
			else:
				boundary[key] = []
			edges[key] = edges.get(key,Vector3.ZERO)+face
	for p: Vector3 in joined:
		joined[p] = joined[p].normalized()
	for tri in faces.size():
		var face := faces[tri]
		if face.is_zero_approx():
			continue
		var i := 3*tri
		var surface := Vector2(1,0)
		if Glass.is_glass(model,tri):
			surface.y = 1
		elif face.z< -0.12 and vertices[i].z<0:
			surface.y = 2 # Candidate for a headlight on the front fascia.
		# Do not interpolate a corner normal along a flat panel's diagonal.
		var border := PackedVector3Array()
		var seams := []
		for j in 3:
			var a := vertices[i+(j+1)%3]
			var b := vertices[i+(j+2)%3]
			var key := [a,b] if a<b else [b,a]
			border.append(edges[key].normalized())
			seams.append(boundary.get(key))
		var prev := 0
		for row in STEPS+1:
			var first := points.size()
			for col in STEPS+1-row:
				# Concentrate samples at edges, leaving flat panel centres planar.
				var b := Vector3(STEPS-row-col,col,row)
				b = b*b/b.length_squared()
				var p := Vector3.ZERO
				var tex := Vector2.ZERO
				var n := face
				for j in 3:
					p += vertices[i+j]*b[j]
					tex += coords[i+j]*b[j]
					if b[j]==0.0:
						n = border[j]
						if seams[j]!=null:
							seams[j].append(points.size())
				var corner := b.max_axis_index()
				if b[corner]==1.0:
					n = joined[vertices[i+corner]]
				if n.is_zero_approx():
					n = face
				# Bevel only the crease or the shared corner. The two
				# sides agree on position even across a texture seam.
				if b[corner]==1.0 or n.dot(face)<0.98:
					p -= n*0.025
				# Bow the pressed panels and glass in shell space. UV seams
				# never change the curvature or the direction of a reflection.
				var local := (p-bounds.get_center())*2.0/bounds.size
				var curve := 0.21 if model in [0,1,7] else 0.135
				var outward := local.slide(n)
				var crown := 1.0-minf(1.0,outward.length_squared())
				if model!=5:
					p += n*curve*0.17*crown
				var k := points.size()
				points.append(p)
				normals.append((n.lerp(face,0.42)+outward*curve).normalized())
				uv.append(tex)
				finish.append(surface)
				colors.append(Color.WHITE)
				if row:
					indices.append_array(PackedInt32Array([prev+col,prev+col+1,k]))
					if col:
						indices.append_array(PackedInt32Array([prev+col,k,k-1]))
			prev = first

# Rolled strips with an elliptical cross section. Model dimensions below
# are in the same 45 mm units as the source body and bumper mounts.
func _rail(a: Vector3, b: Vector3, radius: float, ink: Color, depth := 1.0) -> void:
	var axis := (b-a).normalized()
	var up := Vector3.UP if absf(axis.y)<0.9 else Vector3.RIGHT
	var side := axis.cross(up).normalized()
	up = side.cross(axis)
	const SIDES := 10
	for step in 4:
		var centre := a if step<2 else b
		var cap := step==0 or step==3
		if cap:
			centre += axis*radius*(-0.55 if step==0 else 0.55)
		for j in SIDES:
			var r := Vector2.from_angle(TAU*j/SIDES)
			var k := points.size()
			points.append((centre+(up*r.x+side*r.y*depth)*radius*(0.0 if cap else 1.0))*UNIT)
			normals.append(axis*(-1 if step==0 else 1) if cap else (up*r.x+side*r.y/depth).normalized())
			uv.append(Vector2.ZERO)
			finish.append(Vector2(2,0))
			colors.append(ink)
			if step:
				var next := k+1 if j<SIDES-1 else k+1-SIDES
				if step>1:
					indices.append_array(PackedInt32Array([k-SIDES,next-SIDES,k]))
				if step<3:
					indices.append_array(PackedInt32Array([k,next-SIDES,next]))

# Front and rear bumper centre lines: half span, height, longitudinal offset.
const FRONT := [Vector3(17,-9,-36),Vector3(18,-7,-39),Vector3(15,-8,-25),
	Vector3(17,-8,-40),Vector3(17,-6,-45),Vector3(23,-12,-48),
	Vector3(20,-6,-43),Vector3(16,-6,-34),Vector3(24,-12,-38),
	Vector3(18,-6,-40),Vector3(17,-8,-45)]
const BACK := [Vector3(17,-9,30),Vector3(18,-7,43),Vector3(16,-8,42),
	Vector3(17,-5,37),Vector3(17,-6,35),Vector3(22,-12,85),
	Vector3(19,-10,46),Vector3(16,-6,37),Vector3(18,-12,86),
	Vector3(17,-4,36),Vector3(17,-5,36)]
const CENTRE := [-0.5,0.0,-1.0,-0.8,0.0,0.5,-0.5,0.0,0.5,-0.5,0.0]

func _trim(model: int) -> void:
	var x: float = CENTRE[model]
	var radius := 1.55 if model in [5,6,8] else 0.94
	for end: Vector3 in [FRONT[model],BACK[model]]:
		var depth := end.z+signf(end.z)*0.45
		var a := Vector3(x-end.x,end.y,depth)
		var b := Vector3(x+end.x,end.y,depth)
		_rail(a,b,radius,Wheels.CHROME,1.16)
		var strip := Vector3.BACK*signf(depth)*radius*1.12
		_rail(a+strip,b+strip,radius*0.28,Wheels.RECESS)
	# Grilles and the ribbed sheet-metal roof on the school bus.
	if model in [0,4,5,6,8]:
		var nose: Vector3 = FRONT[model]
		var y: float = [-2,0,0,0,-1,-2,1,0,0,0,0][model]
		var half := 6.5 if model!=8 else 12.0
		var z := nose.z-0.42 if model!=5 else -48.0
		for j in range(-2,3):
			if model==8:
				_rail(Vector3(x+j*4,-9,z),Vector3(x+j*4,9,z),0.56,Wheels.CHROME)
			else:
				var h := y+j*(1.55 if model==5 else 0.95)
				_rail(Vector3(x-half,h,z),Vector3(x+half,h,z),0.25,Wheels.STEEL)
	if model==5:
		for j in range(-2,3):
			_rail(Vector3(x+j*7,27,-15),Vector3(x+j*7,27,78),0.46,Color(0.93,0.59,0.08,0.75),1.6)
		for j in [-1,1]:
			var edge: float = x+j*21
			_rail(Vector3(edge,26.8,-19),Vector3(edge,26.8,82),0.52,Wheels.STEEL)

# Trace the open edges of the original arch in the subdivided body. Use the
# actual bevel samples so the new wing meets the panel even on sloped sides.
func _opening(hub: Vector3, r: float) -> Array:
	var front := []
	var rear := []
	var top := []
	for edge: Array in boundary.values():
		var a := points[edge[0]]-hub
		var b := points[edge[-1]]-hub
		if maxf(absf(a.x),absf(b.x))>1.25*r:
			continue
		if a.z*b.z<0 and minf(a.y,b.y)>0.9*r and absf(a.z-b.z)<3.5*r:
			if top.is_empty() or minf(a.y,b.y)<points[top[0]].y-hub.y:
				top = edge if a.z>b.z else _reverse(edge)
		elif absf(a.y-b.y)>0.45*r and maxf(a.y,b.y)>0.9*r and minf(a.y,b.y)<1.6*r:
			var z := a.z if a.y>b.y else b.z
			if absf(z)>1.5*r:
				continue
			if z>0 and (rear.is_empty() or z<points[rear[-1]].z-hub.z):
				rear = edge if a.y<b.y else _reverse(edge)
			if z<0 and (front.is_empty() or z>points[front[0]].z-hub.z):
				front = edge if a.y>b.y else _reverse(edge)
	if front.is_empty() or rear.is_empty() or top.is_empty():
		return []
	# The top panel can extend past a jamb (Bug and Smoke). Snap its
	# adjoining subdivision point onto the jamb to close the T-junction.
	if points[top[1]].z>points[rear[-1]].z:
		points[top[1]] = points[rear[-1]]
	if points[top[-2]].z<points[front[0]].z:
		points[top[-2]] = points[front[0]]
	var rim := rear.duplicate()
	for k: int in top:
		if points[k].z<points[rear[-1]].z and points[k].z>points[front[0]].z:
			rim.append(k)
	rim.append_array(front)
	return rim

func _reverse(edge: Array) -> Array:
	var copy := edge.duplicate()
	copy.reverse()
	return copy

# Monster's raised body ends above the tread. Continue the painted panel
# to the sill, interpolating the original flame graphics and chrome strip.
func _close_panel(rim: Array, side: float) -> void:
	if rim.is_empty():
		return
	var k := points.size()
	var a: int = rim[STEPS]
	var b: int = rim[-STEPS-1]
	points.append((points[rim[0]]+points[a]+points[b]+points[rim[-1]])*0.25)
	normals.append(Vector3.RIGHT*side)
	uv.append((uv[rim[0]]+uv[a]+uv[b]+uv[rim[-1]])*0.25)
	finish.append(Vector2(1,0))
	colors.append(Color.WHITE)
	for i in rim.size():
		indices.append_array(PackedInt32Array([k,rim[i-1],rim[i]]))

# The half shafts and dampers belong to the sprung shell, so they never
# rotate with the tread or steer through the fender.
func _chassis(hubs: PackedVector4Array, model: int) -> void:
	const IRON := Color(0.18,0.19,0.22,0.25)
	var clearance := {}
	for hub in hubs:
		var outer := Vector3(hub.x,hub.y,hub.z)/UNIT
		var r := hub.w/UNIT
		var inner := outer*Vector3(0.49,1,1)
		_rail(outer*Vector3(0,1,1),outer,r*0.22,IRON)
		_rail(inner,inner+Vector3.UP*r*0.84,r*0.21,Wheels.RECESS)
		if model==8 and outer.z>0:
			continue # Smoke's exposed tandem sits outside the frame.
		var centre := Vector3(hub.x,hub.y,hub.z)
		var rim := _opening(centre,hub.w)
		if model==6:
			_close_panel(rim,signf(hub.x))
			var arm := outer*Vector3(0.57,1,1)
			var top := arm*Vector3(0.75,1,1)+Vector3.UP*r*1.65
			_rail(arm,top,0.83,Wheels.CHROME)
			_rail(arm.lerp(top,0.42),top,1.32,Color(0.88,0.22,0.035,0.75))
		else:
			_fender(outer,r,model,rim)
			# The original polygonal tyres fit tighter corners than round ones.
			for k: int in rim:
				var radial := (points[k]-centre)*Vector3(0,1,1)
				if radial.length()<hub.w*1.12:
					clearance[points[k]] = points[k]+radial.normalized()*(hub.w*1.12-radial.length())
	# Move all copies, including those on the other side of a UV seam.
	if not clearance.is_empty():
		for i in points.size():
			if clearance.has(points[i]):
				points[i] = clearance[points[i]]

# A rolled fender over each exposed wheel. The outside lip clears the
# turning tread, the dark inside return hides the old rectangular cutout.
const FENDERS := ["990f09","f9cb05","0c580f","12161f","941610","e89a05",
	"000000","086fac","8e0e08","12151b","c9290b"]

func _fender(hub: Vector3, r: float, model: int, rim: Array) -> void:
	var ink := Color(FENDERS[model])
	var side := Vector3.RIGHT*signf(hub.x)
	# Recess the inner splash shield beyond the swept width of the tyre.
	const LINER := -1.35
	var backing := points.size()
	points.append((hub+side*r*LINER)*UNIT)
	normals.append(side)
	uv.append(Vector2.ZERO)
	finish.append(Vector2(2,0))
	colors.append(Wheels.RECESS)
	# Lateral offset and distance from the axle, in tyre radii. The first
	# profile point is only a fallback for shells without an open edge.
	var profile := [Vector2(-0.38,1.69),Vector2(0.19,1.47),Vector2(0.54,1.31),
			Vector2(0.61,1.25),Vector2(0.61,1.16),Vector2(0.54,1.14),Vector2(LINER,1.14)]
	var width := profile.size()
	var count := 17 if rim.is_empty() else rim.size()
	for i in count:
		var arc := Vector2.from_angle(lerpf(0.15,PI-0.15,float(i)/(count-1)))
		var radial := Vector3(0,arc.y,arc.x)
		var taper := 0.44+0.56*arc.y
		for j in width:
			var sample: Vector2 = profile[j]
			var k := points.size()
			var normal := radial
			if j==0:
				normal = side
			elif j>=5:
				normal = -radial
			elif j>=3:
				normal = side
			elif j==2:
				normal = (radial+side).normalized()
			var lateral := sample.x*taper if j!=width-1 else LINER
			var p := hub+(side*lateral+radial*sample.y)*r
			p.z = clampf(p.z,FRONT[model].z+0.8,BACK[model].z-0.8)
			points.append(points[rim[i]] if j==0 and not rim.is_empty() else p*UNIT)
			normals.append(normal)
			uv.append(Vector2.ZERO)
			finish.append(Vector2(2,0))
			colors.append(Wheels.RECESS if j>=5 else ink)
			if i and j:
				indices.append_array(PackedInt32Array([k-width-1,k-width,k,k-width-1,k,k-1]))
		var inside := points.size()-1
		if i:
			indices.append_array(PackedInt32Array([backing,inside-width,inside]))
		if i==0 or i==count-1:
			# Cap both ends of the rolled lip down to the inside return.
			for j in range(inside-width+1,inside-1):
				indices.append_array(PackedInt32Array([inside,j,j+1]))
