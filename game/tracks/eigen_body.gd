extends RefCounted
## Render-only subdivision of the imported shell. All coordinates, including
## the extra brightwork, stay in the local frame used by the lamp projectors.
const WiperMesh = preload("wiper_mesh.gd")
const Glass = preload("eigen_glass.gd")
const Wheels = preload("eigen_wheels.gd")
const Cars = preload("eigen_cars.gd")
const Utility = preload("eigen_utility.gd")
const Bug = preload("eigen_bug.gd")
const UNIT := 0.045
const STEPS := 5
# The steering tyres sweep a sphere of at most 1.12 radii. Rear tyres
# turn only about X, so allow separately for their shoulders when rolling.
const FRONT_ARCH := 1.24
const REAR_ARCH := 1.18
const LINER := -1.35
# Outside the front lip, and from the rear hub to the lip, in tyre radii.
const FRONT_OVERHANG := 0.32
const REAR_FLARE := 0.52
# Leave room for the chords between arc samples and a running gap.
const FRONT_STROKE := FRONT_ARCH-1.12-0.02
const REAR_STROKE := REAR_ARCH-1.0-0.03
var points := PackedVector3Array()
var normals := PackedVector3Array()
var uv := PackedVector2Array()
var finish := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var boundary := {}
var floor_faces := PackedInt32Array()

# Rotate the sprung body about axle height. For a unit quaternion (v,w),
# 2 |v x p| is the exact displacement of p. Bound each wheel independently,
# including the last pair on Smoke, and ease into the tightest stop.
static func suspension(tilt: Basis, hubs: PackedVector4Array) -> Transform3D:
	var pivot := Vector3.UP*hubs[0].y
	var q := tilt.get_rotation_quaternion()
	var v := Vector3(q.x,q.y,q.z)
	var lean := Vector2(v.y,v.z).length()
	var stroke := 0.0
	for i in hubs.size():
		var hub := hubs[i]
		var offset := Vector3(hub.x,hub.y,hub.z)-pivot
		var travel := 2.0*v.cross(offset).length()/hub.w
		if i>=2:
			# Rear half-width including the centre offset is at most 1.17 R.
			travel += 2.0*lean*1.17
		stroke = maxf(stroke,travel/(FRONT_STROKE if i<2 else REAR_STROKE))
	if stroke>0.8:
		v *= (1.0-0.2*exp((0.8-stroke)/0.2))/stroke
		tilt = Basis(Quaternion(v.x,v.y,v.z,sqrt(1.0-v.length_squared())))
	return Transform3D(tilt,pivot-tilt*pivot)

static func build(mesh: ArrayMesh, model: int, hubs: PackedVector4Array, front_edges: Vector2) -> ArrayMesh:
	if mesh.get_surface_count()!=1 or mesh.surface_get_array_index_len(0):
		return mesh
	var body := new()
	# Construct in the source artwork frame, then centre the rendered car.
	hubs = hubs.duplicate()
	for i in hubs.size():
		hubs[i].x += CENTRE[model]*UNIT
	if model==7:
		# The original Bug already has sculpted wings in its body panels.
		# Replace the entire skin, retaining only the axle mounts.
		body._axles(hubs)
		Bug.build(body,hubs)
		return body._symmetric(model)
	body._shell(mesh.surface_get_arrays(0),mesh.get_aabb(),model)
	var coachwork := Cars if model in [0,1,3,9,10] else Utility
	body._shape(coachwork,model)
	body._chassis(hubs,model,front_edges)
	body._axles(hubs)
	body._trim(model)
	body._floor(hubs,model)
	coachwork.details(body,model)
	return body._symmetric(model)

func _shape(coachwork: GDScript, model: int) -> void:
	# Transform each panel normal by the cofactor of the local deformation
	# gradient. Preserve smooth reflections across the original UV seams.
	const DX := Vector3.RIGHT*0.05
	const DY := Vector3.UP*0.05
	const DZ := Vector3.BACK*0.05
	for i in points.size():
		var p := points[i]/UNIT
		if coachwork==Utility and p.y<1.6:
			continue # Keep lower panels, lights and sills fixed.
		var dx: Vector3 = coachwork.form(p+DX,model)-coachwork.form(p-DX,model)
		var dy: Vector3 = coachwork.form(p+DY,model)-coachwork.form(p-DY,model)
		var dz: Vector3 = coachwork.form(p+DZ,model)-coachwork.form(p-DZ,model)
		var n: Vector3 = normals[i]
		var normal := dy.cross(dz)*n.x+dz.cross(dx)*n.y+dx.cross(dy)*n.z
		if not normal.is_zero_approx():
			normals[i] = normal.normalized()
			if coachwork==Utility and finish[i].y==1.0:
				normals[i] = Utility.glazing(p,n,normals[i],model)
		points[i] = coachwork.form(p,model)*UNIT

# One finished half defines the silhouette, arch seams and trim. Clip
# crossing triangles instead of folding them over the centre plane.
func _symmetric(model: int) -> ArrayMesh:
	var half := new()
	var centre: float = CENTRE[model]*UNIT
	var remap := PackedInt32Array()
	remap.resize(points.size())
	remap.fill(-1)
	for i in points.size():
		var p := points[i]
		p.x -= centre
		if absf(p.x)<0.000001:
			p.x = 0
		points[i] = p
		# Project the finished rear panel in one plane. The original
		# trapezoid's diagonal otherwise skews the windows and door.
		if model==5 and finish[i]==Vector2.ONE and Vector2i((uv[i]*Vector2(16,8)).floor())==Vector2i(5,3):
			uv[i] = Vector2(352+1.27*p.x/UNIT,232-1.36*p.y/UNIT)/Vector2(1024,512)
		if p.x>=0:
			remap[i] = half._copy_vertex(self,i,i,0)
	var cuts := {}
	for i in range(0,indices.size(),3):
		var a := indices[i]
		var b := indices[i+1]
		var c := indices[i+2]
		if remap[a]>=0 and remap[b]>=0 and remap[c]>=0:
			half.indices.append_array([remap[a],remap[b],remap[c]])
			continue
		if remap[a]<0 and remap[b]<0 and remap[c]<0:
			continue
		var polygon := PackedInt32Array()
		for j in 3:
			a = indices[i+j]
			b = indices[i+(j+1)%3]
			if remap[a]>=0:
				polygon.append(remap[a])
			if points[a].x*points[b].x<0:
				var edge := Vector2i(a,b) if points[a].x>0 else Vector2i(b,a)
				if not cuts.has(edge):
					var x := points[edge.x].x
					cuts[edge] = half._copy_vertex(self,edge.x,edge.y,x/(x-points[edge.y].x))
				polygon.append(cuts[edge])
		for j in range(2,polygon.size()):
			half.indices.append_array([polygon[0],polygon[j-1],polygon[j]])
	var count: int = half.points.size()
	var reflection := Vector3(-1,1,1)
	for i in count:
		half.points.append(half.points[i]*reflection)
		half.normals.append(half.normals[i]*reflection)
		half.colors.append(half.colors[i])
		var tag: Vector2 = half.finish[i]
		half.finish.append(tag)
		var st: Vector2 = half.uv[i]
		# Wiper paths need distinct UVs for both halves of a single pane.
		if tag==Vector2.ONE:
			var cell := Vector2i((st*Vector2(16,8)).floor())
			if cell.y*16+cell.x in WiperMesh.TILES[model]:
				st.x = (2*cell.x+1)/16.0-st.x
		elif tag.x==4 and tag.y!=1:
			st.x = 1-st.x
		half.uv.append(st)
	for i in range(0,half.indices.size(),3):
		half.indices.append_array([count+half.indices[i],count+half.indices[i+2],count+half.indices[i+1]])
	var mesh: ArrayMesh = half._mesh()
	mesh.set_meta(&"symmetric",true)
	return mesh

func _copy_vertex(source: RefCounted, a: int, b: int, t: float) -> int:
	var p: Vector3 = source.points[a].lerp(source.points[b],t)
	var n: Vector3 = source.normals[a].lerp(source.normals[b],t)
	if a!=b or p.x==0:
		p.x = 0
		if absf(n.x)<0.99:
			n.x = 0
	points.append(p)
	normals.append(n.normalized() if not n.is_zero_approx() else source.normals[a])
	colors.append(source.colors[a].lerp(source.colors[b],t))
	uv.append(source.uv[a].lerp(source.uv[b],t))
	finish.append(source.finish[a])
	return points.size()-1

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
		var frame := (model==6 or model==8) and tri<10
		var start := indices.size()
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
				# Recess the frame between Monster's tall tyres and the bed
				# between Smoke's two exposed rear axles.
				if frame:
					p.x *= 0.74 if model==6 else 0.84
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
		# Keep the same bevel samples on both sides of the sill. Defer
		# just the floor triangles until we know the final panel edges.
		if not frame and face.y< -0.75 and vertices[i].y<0:
			floor_faces.append_array(indices.slice(start))
			indices.resize(start)

# The small fittings share the same draw call and finish IDs as the body.
func _vertex(pos: Vector3, normal: Vector3, ink: Color, surface := 2.0) -> void:
	points.append(pos*UNIT)
	normals.append(normal)
	uv.append(Vector2.ZERO)
	finish.append(Vector2(surface,0))
	colors.append(ink)

func _quad(k: int, step: int) -> void:
	indices.append_array(PackedInt32Array([k-step-1,k-step,k,k-step-1,k,k-1]))

# A bevel catches the sky along the edges of mirrors, grilles and handles.
func _box(centre: Vector3, half: Vector3, ink: Color, rotation := Basis.IDENTITY) -> void:
	var bevel := minf(0.35,half[half.min_axis_index()]*0.55)
	var core := half-Vector3.ONE*bevel
	for axis in 3:
		for side in [-1,1]:
			for i in 4:
				for j in 4:
					var p := Vector3.ZERO
					p[axis] = half[axis]*side
					for dim in 2:
						var n := (axis+1+dim)%3
						var t := i if dim else j
						p[n] = (half[n] if t==0 or t==3 else core[n])*(-1 if t<2 else 1)
					var inner := p.clamp(-core,core)
					var normal := (p-inner).normalized()
					_vertex(centre+rotation*(inner+normal*bevel),rotation*normal,ink)
					if i and j:
						_quad(points.size()-1,4)

func _oval(centre: Vector3, radii: Vector3, ink: Color, rotation := Basis.IDENTITY, surface := 2.0) -> void:
	const SIDES := 16
	const ROWS := 10
	for i in ROWS+1:
		var lat := Vector2.from_angle(PI*i/ROWS)
		for j in SIDES+1:
			var ring := Vector2.from_angle(TAU*j/SIDES)
			var p := Vector3(ring.x*lat.y,lat.x,ring.y*lat.y)
			var k := points.size()
			_vertex(centre+rotation*(p*radii),rotation*(p/radii).normalized(),ink,surface)
			if i and j:
				if i>1:
					indices.append_array(PackedInt32Array([k-SIDES-2,k-SIDES-1,k]))
				if i<ROWS:
					indices.append_array(PackedInt32Array([k-SIDES-2,k,k-1]))

# A rolled bezel, a recessed gasket and a rounded glass lens. Surface 5
# receives the same night switch as the projected headlight beams.
func _lamp(at: Vector3, r: float, turn := Basis.IDENTITY) -> void:
	_oval(at,Vector3(1,1,0.57)*r,Wheels.CHROME,turn)
	_oval(at-turn.z*r*0.26,Vector3(0.87,0.87,0.45)*r,Wheels.RECESS,turn)
	_oval(at-turn.z*r*0.44,Vector3(0.76,0.76,0.35)*r,Color(0.78,0.83,0.90,0.75),turn,5.0)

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
	# Grille slats.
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

# Monster's high sills only need a shallow flare. Follow the actual panel
# seams and carry the flame graphics out to a rolled graphite edge.
func _monster_arch(rim: Array, hub: Vector3, r: float) -> void:
	if rim.is_empty():
		return
	const GRAPHITE := Color("292b32")
	const WIDTH := 7
	var side := Vector3.RIGHT*signf(hub.x)
	var a := points[rim[0]]/UNIT
	var b := points[rim[-1]]/UNIT
	var top_a: int = rim[STEPS]
	var top_b: int = rim[-STEPS-1]
	var rise := 0.42*r
	for i in rim.size():
		var t := float(i)/(rim.size()-1)
		var bow := 4*t*(1-t)
		var sill := a.lerp(b,t)
		var crown := sill+Vector3.UP*rise*bow
		crown.x = lerpf(sill.x,hub.x,0.25+0.75*bow)+side.x*0.8*bow
		var tangent := b-a+Vector3.UP*4*rise*(1-2*t)
		var radial := Vector3(0,-tangent.z,tangent.y).normalized()
		var start := points.size()
		# Round off the corners of the old cutout before rolling the panel
		# outwards. Keep the paint and the solid edge on separate UVs.
		var height := lerpf(points[top_a].y,points[top_b].y,t)/UNIT-sill.y
		var bottom_uv := uv[rim[0]].lerp(uv[rim[-1]],t)
		var top_uv := uv[top_a].lerp(uv[top_b],t)
		var shoulder := 0.6*r*bow
		_vertex(sill+Vector3.UP*shoulder+side*(0.5+0.35*bow),side,Color.WHITE,1)
		uv[start] = bottom_uv.lerp(top_uv,shoulder/height)
		_vertex(crown,(side+radial).normalized(),Color.WHITE,1)
		uv[start+1] = bottom_uv.lerp(top_uv,rise*bow/height)
		_vertex(crown,radial,GRAPHITE)
		_vertex(crown+side*0.65-radial*0.3,(side+radial).normalized(),GRAPHITE)
		_vertex(crown+side*0.75-radial*1.35,side,GRAPHITE)
		_vertex(crown+side*0.25-radial*1.75,-radial,Wheels.RECESS)
		# Return the liner inwards to the recessed chassis.
		_vertex(Vector3(hub.x/3,crown.y,crown.z)-radial*1.75,-radial,Wheels.RECESS)
		if i:
			indices.append_array(PackedInt32Array([rim[i-1],start-WIDTH,start,rim[i-1],start,rim[i]]))
			_quad(start+1,WIDTH)
			for j in range(3,WIDTH):
				_quad(start+j,WIDTH)
		if i==0 or i==rim.size()-1:
			for j in range(3,WIDTH-1):
				indices.append_array(PackedInt32Array([start+2,start+j,start+j+1]))

# The half shafts and dampers belong to the sprung shell, so they never
# rotate with the tread or steer through the fender.
func _axles(hubs: PackedVector4Array) -> void:
	const IRON := Color(0.18,0.19,0.22,0.25)
	for hub in hubs:
		var outer := Vector3(hub.x,hub.y,hub.z)/UNIT
		var r := hub.w/UNIT
		var inner := outer*Vector3(0.49,1,1)
		_rail(outer*Vector3(0,1,1),outer,r*0.22,IRON)
		_rail(inner,inner+Vector3.UP*r*0.84,r*0.21,Wheels.RECESS)

func _chassis(hubs: PackedVector4Array, model: int, front_edges: Vector2) -> void:
	var panels := {}
	for index in indices:
		panels[points[index]] = true
	var clearance := {}
	for i in hubs.size():
		var hub := hubs[i]
		var outer := Vector3(hub.x,hub.y,hub.z)/UNIT
		var r := hub.w/UNIT
		if model==8 and outer.z>0:
			continue # Smoke's exposed tandem sits outside the frame.
		var centre := Vector3(hub.x,hub.y,hub.z)
		var rim := _opening(centre,hub.w)
		if model==6:
			_monster_arch(rim,outer,r)
			var arm := outer*Vector3(0.57,1,1)
			var top := arm*Vector3(0.75,1,1)+Vector3.UP*r*1.65
			_rail(arm,top,0.83,Wheels.CHROME)
			_rail(arm.lerp(top,0.42),top,1.32,Color(0.88,0.22,0.035,0.75))
		else:
			var arch := FRONT_ARCH if outer.z<0 else REAR_ARCH
			# Leave the steering shoulder visible from above. The rear
			# tyres are already wider, so keep more of their painted flare.
			var lip := front_edges[i]/hub.w-FRONT_OVERHANG if i<2 else REAR_FLARE
			_fender(outer,r,model,rim,arch,lip)
			# Include the bevel samples beside the opening. The old polygonal
			# tyres could clear tighter corners than the new round shoulders.
			var limit := hub.w*(arch+0.055)
			for point: Vector3 in panels:
				if absf(point.x-centre.x)>-hub.w*LINER:
					continue
				var radial := (point-centre)*Vector3(0,1,1)
				if radial.length()<limit:
					clearance[point] = point+radial.normalized()*(limit-radial.length())
	# Move all copies, including those on the other side of a UV seam.
	if not clearance.is_empty():
		for i in points.size():
			if clearance.has(points[i]):
				points[i] = clearance[points[i]]

# Clip in plan view. Interpolate the original height and UV for every
# new corner, including the ramps at the front and back of the floor.
func _floor(hubs: PackedVector4Array, model: int) -> void:
	if floor_faces.is_empty():
		return
	var cuts := []
	for hub in hubs:
		if model==8 and hub.z>0:
			continue
		var side := signf(hub.x)
		var x := hub.x+side*LINER*hub.w
		var z := hub.w*(FRONT_ARCH if hub.z<0 else REAR_ARCH)
		cuts.append(PackedVector2Array([Vector2(x,hub.z-z),Vector2(x,hub.z+z),
				Vector2(2*hub.x,hub.z+z),Vector2(2*hub.x,hub.z-z)]))
	for i in range(0,floor_faces.size(),3):
		var ia := floor_faces[i]
		var ib := floor_faces[i+1]
		var ic := floor_faces[i+2]
		var a := points[ia]
		var b := points[ib]
		var c := points[ic]
		var n := (b-a).cross(c-a).normalized()
		if is_zero_approx(n.y):
			continue
		var pieces := [PackedVector2Array([Vector2(a.x,a.z),Vector2(b.x,b.z),Vector2(c.x,c.z)])]
		for cut in cuts:
			var rest := []
			for piece in pieces:
				rest.append_array(Geometry2D.clip_polygons(piece,cut))
			pieces = rest
		for polygon: PackedVector2Array in pieces:
			var first := points.size()
			for p in polygon:
				var pos := Vector3(p.x,0,p.y)
				pos.y = n.dot(a-pos)/n.y
				var t := Geometry3D.get_triangle_barycentric_coords(pos,a,b,c)
				points.append(pos)
				normals.append(n)
				uv.append(uv[ia]*t.x+uv[ib]*t.y+uv[ic]*t.z)
				finish.append(Vector2(1,0))
				colors.append(Color.WHITE)
			for j in Geometry2D.triangulate_polygon(polygon):
				indices.append(first+j)

# A rolled fender over each exposed wheel. The outside lip clears the
# turning tread, the dark inside return hides the old rectangular cutout.
const FENDERS := ["990f09","f9cb05","0c580f","12161f","941610","e89a05",
	"000000","086fac","8e0e08","12151b","c9290b"]

func _fender(hub: Vector3, r: float, model: int, rim: Array, arch: float, lip: float) -> void:
	var ink := Color(FENDERS[model])
	var side := Vector3.RIGHT*signf(hub.x)
	# Recess the inner splash shield beyond the swept width of the tyre.
	var backing := points.size()
	points.append((hub+side*r*LINER)*UNIT)
	normals.append(side)
	uv.append(Vector2.ZERO)
	finish.append(Vector2(2,0))
	colors.append(Wheels.RECESS)
	# Only narrow the outer skin. Preserve the radial clearance and the
	# liner, even where the side panel already projects beyond the hub.
	var radii: Array[float] = [1.69,1.47,arch+0.14,arch+0.09,arch+0.02,arch,arch]
	var width := radii.size()
	var count := 17 if rim.is_empty() else rim.size()
	for i in count:
		var arc := Vector2.from_angle(lerpf(0.15,PI-0.15,float(i)/(count-1)))
		var radial := Vector3(0,arc.y,arc.x)
		var taper := 0.44+0.56*arc.y
		var sill := (points[rim[i]].x/UNIT-hub.x)*side.x/r if not rim.is_empty() else -0.38
		var edge := maxf(lip*taper,sill+0.09)
		var bevel := edge-0.06
		var offsets: Array[float] = [sill,lerpf(sill,bevel,0.55),bevel,edge,edge,bevel,LINER]
		for j in width:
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
			var p := hub+(side*offsets[j]+radial*radii[j])*r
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
