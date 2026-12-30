extends RefCounted
## Sample the finished car in shell coordinates once per model. The same
## surface can carry different depths for the player, rivals and split view.
const STEP := 0.075
const MAX_RISE := STEP*1.12
const DEPTH := 0.31
const TAG := Vector2(8,0)

var origin: Vector3
var stride: int
var height := PackedFloat32Array()
var task := -1
var arrays: Array

# Rasterise just the upward painted panels. Gaps along the glazing and
# between the cab and the rear axles stay open even at full accumulation.
func _sample(a: Vector3, b: Vector3, c: Vector3) -> void:
	var ab := b-a
	var ac := c-a
	var n := ab.cross(ac)
	if n.y*n.y<0.44*n.length_squared() or absf(n.y)<0.000001:
		return
	var lo := (a.min(b).min(c)-origin)/STEP
	var hi := (a.max(b).max(c)-origin)/STEP
	for z in range(ceili(lo.z),floori(hi.z)+1):
		for x in range(ceili(lo.x),floori(hi.x)+1):
			var dx := origin.x+STEP*x-a.x
			var dz := origin.z+STEP*z-a.z
			var u := (ac.x*dz-ac.z*dx)/n.y
			var v := (ab.z*dx-ab.x*dz)/n.y
			if u>=-0.0001 and v>=-0.0001 and u+v<=1.0001:
				var k := z*stride+x
				height[k] = maxf(height[k],a.y+ab.y*u+ac.y*v)

func prepare(shell: Mesh, background: bool) -> void:
	if not shell or shell.get_surface_count()!=1:
		return
	var data := shell.surface_get_arrays(0)
	if data[Mesh.ARRAY_TEX_UV2]==null or data[Mesh.ARRAY_INDEX]==null:
		return
	# Snapshot the source on the main thread. The worker owns just its
	# raster and surface arrays, never a scene node or a rendering RID.
	if background:
		task = WorkerThreadPool.add_task(_raster.bind(data,shell.get_aabb()))
	else:
		_raster(data,shell.get_aabb())

func join() -> void:
	if task>=0:
		WorkerThreadPool.wait_for_task_completion(task)
		task = -1

func _raster(data: Array, box: AABB) -> void:
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var ink: PackedColorArray = data[Mesh.ARRAY_COLOR]
	origin = box.position-Vector3(STEP,0,STEP)
	stride = ceili(box.size.x/STEP)+3
	height.resize(stride*(ceili(box.size.z/STEP)+3))
	height.fill(-INF)
	for i in range(0,indices.size(),3):
		var a := indices[i]
		var tag := tags[a]
		# Atlas paint, Bug coachwork and coloured fenders only.
		if not ((tag.x==1 and tag.y!=1) or tag.x==3 or (tag.x==2 and ink[a].a>0.875)):
			continue
		var b := indices[i+1]
		var c := indices[i+2]
		if maxf(points[a].y,maxf(points[b].y,points[c].y))>0.0:
			_sample(points[a],points[b],points[c])
	arrays = _surface()

func _surface() -> Array:
	var ids := PackedInt32Array()
	ids.resize(height.size())
	ids.fill(-1)
	var faces := PackedInt32Array()
	var samples := PackedInt32Array()
	var valence := PackedInt32Array()
	valence.resize(height.size())
	for i in range(stride+1,height.size()-stride-1):
		if not is_finite(height[i]):
			continue
		var low := minf(height[i],height[i+1])
		var high := maxf(height[i],height[i+1])
		low = minf(low,minf(height[i+stride],height[i+stride+1]))
		high = maxf(high,maxf(height[i+stride],height[i+stride+1]))
		if high-low>MAX_RISE:
			continue
		for k: int in [i,i+1,i+stride,i+stride+1]:
			if ids[k]<0:
				ids[k] = samples.size()
				samples.append(k)
			valence[k] += 1
		faces.append_array(PackedInt32Array([ids[i],ids[i+1],ids[i+stride],
				ids[i+1],ids[i+stride+1],ids[i+stride]]))
	if faces.is_empty():
		return []
	# Roll the edge down into the paint. Four short passes measure the
	# distance from each point to the nearest rim, including interior holes.
	var depth := PackedFloat32Array()
	depth.resize(height.size())
	for i in samples:
		if valence[i]==4:
			depth[i] = 4.0
	for step in 3:
		for i in samples:
			var near := minf(minf(depth[i-1],depth[i+1]),minf(depth[i-stride],depth[i+stride]))
			depth[i] = minf(depth[i],near+1.0)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_uv2(TAG)
	for i in samples:
		var p := origin+Vector3(i%stride,0,floori(float(i)/stride))*STEP
		# Relax the square corners of the rim, staying slightly inside
		# the panel underneath. The snow never bridges separate panels.
		var edge := depth[i]
		if valence[i]<4:
			var dx := int(ids[i+1]>=0)-int(ids[i-1]>=0)
			var dz := int(ids[i+stride]>=0)-int(ids[i-stride]>=0)
			p += Vector3(dx,0,dz)*STEP*0.32
		else:
			var around := depth[i-1]+depth[i+1]+depth[i-stride]+depth[i+stride]
			edge = lerpf(edge,around*0.25,0.64)
		var ripple := 0.88+0.07*sin(8*p.x+3*p.z)+0.05*cos(11*p.z-5*p.x)
		var rise := DEPTH*sqrt(edge*0.25)*ripple
		p.y = height[i]+rise-0.036
		surface.set_uv(Vector2(rise,edge*0.25))
		surface.add_vertex(p)
	for i in faces:
		surface.add_index(i)
	surface.generate_normals()
	return surface.commit_to_arrays()
