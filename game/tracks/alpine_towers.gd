extends RefCounted
## Yodel Peaks. Replace the four flat, masked trestles only in Eigen.
## All positions are local to Terrain, which also handles reflection.
const Parts = preload("traffic_mesh.gd")
const Frame = preload("canada_props.gd")
const Snow = preload("traffic_harbour.gd")
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
const STEEL := Color("637681")
const IRON := Color("303f50")
const RIM := Color("bdcbd3")
const RED := Color("cf3525")
const AMBER := Color("ffac2b")
# Start triangles of the two three-span cable pairs. Each follows two
# 48-triangle support masks. The cable triangles themselves stay intact.
const LINES := [7932,8052]
# Ground samples at the four new shoes, clockwise from (-X,-Z).
# Heights in map units, in order of increasing X along each line.
const GROUND := [Vector4(0.95,1.39,1.56,0.98),Vector4(3.80,4.48,4.74,4.10),
		Vector4(-16.17,-15.70,-15.43,-15.95),Vector4(-13.58,-13.09,-12.67,-13.16)]
var frame := Frame.new()
var mesh := frame.mesh

static func _matches(line: int, uv: PackedVector2Array) -> bool:
	if uv.size()<(line+24)*3:
		return false
	for i in range(line-96,line,48):
		var st := uv[i*3]
		if st.x>=0.0 or Vector2i(Vector2(fposmod(st.x,1.0),st.y)*16)!=Vector2i(11,0):
			return false
	for i in range(line,line+24,4):
		if Vector2i(uv[3*i]*16)!=Vector2i(2,4):
			return false
	return true

# The northern contact rope only clears the gondola by 0.27 m and would
# intersect the hanger. Match the southern separation of 1.26 m. Append
# three draw-only spans, preserving every imported vertex and UV in place.
const OFFSET := Vector3(0,0,0.99)

static func align(arrays: Array, solid: PackedInt32Array) -> PackedInt32Array:
	var line: int = LINES[0]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var first := solid.find(3*line)
	if first<0 or first+3*24>solid.size() or not _matches(line,uv):
		return solid
	for i in 3*24:
		if solid[first+i]!=3*line+i:
			return solid
	var xyz: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	for span in range(0,3*24,3*8):
		for corner in 3*4:
			var id := first+span+corner
			var original := solid[id]
			solid[id] = xyz.size()
			xyz.append(xyz[original]+OFFSET)
			uv.append(uv[original])
			tags.append(tags[original])
	arrays[Mesh.ARRAY_VERTEX] = xyz
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = tags
	return solid

static func replaces(face: int, uv: PackedVector2Array) -> bool:
	for line: int in LINES:
		if face>=line-96 and face<line:
			return _matches(line,uv)
	return false

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or not level.shade or terrain.has_node("AlpineTowers"):
		return
	# The mask pass retains the small source vertex buffer after road rounding.
	if terrain.mesh.get_surface_count()<2:
		return
	var arrays := terrain.mesh.surface_get_arrays(1)
	var xyz: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var group := Node3D.new()
	group.name = "AlpineTowers"
	for i in LINES.size():
		var line: int = LINES[i]
		if not _matches(line,arrays[Mesh.ARRAY_TEX_UV]):
			continue
		var loaded := _spans(xyz,line)
		var empty := _spans(xyz,line+4)
		for j in 2:
			var tower := new()
			tower._build(loaded,empty,j+1,GROUND[2*i+j])
			tower.mesh.tags.fill(Frame.TRIM)
			var part := MeshInstance3D.new()
			part.name = "Trestle%d"%(2*i+j+1)
			part.mesh = tower.mesh.build()
			part.material_override = level.paint
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.extra_cull_margin = 36.0
			group.add_child(part)
	if group.get_child_count():
		terrain.add_child(group)
	else:
		group.free()

# Each imported suspension cable has a triangular cross section. Use its
# ridge to fit each bank of rollers to the two different approach slopes.
static func _spans(xyz: PackedVector3Array, line: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	for id: int in [(line+16)*3+2,line*3+2,line*3,(line+8)*3]:
		points.append((xyz[id]+(OFFSET if line==LINES[0] else Vector3.ZERO))*Parts.SCALE)
	return points

func _build(loaded: PackedVector3Array, empty: PackedVector3Array, j: int, ground: Vector4) -> void:
	var centre := empty[j]-Z*3.39
	# Keep all four legs out of the swept cabin and ski rack envelope.
	var head := centre+Z*0.8+UP*2.00
	var feet := PackedVector3Array()
	var tops := PackedVector3Array()
	for k in 4:
		var corner := Vector3(-1 if k==0 or k==3 else 1,0,-1 if k<2 else 1)
		var toe := head+corner*Vector3(2.12,0,1.85)
		toe.y = ground[k]*Parts.SCALE.y+0.66
		var top := head+corner*0.78
		mesh.box(toe-UP*0.73,Vector3(1.05,1.46,1.05),Color("818994"))
		_cap(toe,0.52,0.52,0.15)
		mesh.box(toe+UP*0.13,Vector3(0.67,0.22,0.67),IRON)
		frame._beam(toe,top,0.32,STEEL)
		feet.append(toe)
		tops.append(top)
	for k in 4:
		for step in 4:
			var low := feet[k].lerp(tops[k],step*0.25)
			var far := feet[k-1].lerp(tops[k-1],step*0.25)
			var high := feet[k-1].lerp(tops[k-1],(step+1)*0.25)
			frame._beam(low,far,0.17,IRON)
			frame._beam(low,high,0.15,STEEL)
			mesh.box(low+UP*0.16,Vector3(0.38,0.39,0.38),RED if step==3 else IRON)
	_ladder(feet[3].lerp(feet[2],0.5),tops[3].lerp(tops[2],0.5))
	_bridge(head,centre+UP*2.00)
	_bank(loaded,j,true)
	_bank(empty,j,false)

func _cap(p: Vector3, dx: float, dz: float, depth: float) -> void:
	Snow.snow_cap(mesh,p-X*dx-Z*dz,p+X*dx-Z*dz,p+X*dx+Z*dz,p-X*dx+Z*dz,depth)

func _ladder(foot: Vector3, top: Vector3) -> void:
	foot += Z*0.18
	top += Z*0.18
	for s: float in [-1,1]:
		var edge := X*s*0.41
		frame._beam(foot+edge,top+edge,0.093,RIM)
	var steps := ceili(foot.distance_to(top)/0.48)
	for k in steps:
		var rung := foot.lerp(top,(k+0.5)/steps)
		mesh.box(rung,Vector3(0.87,0.068,0.078),AMBER if k%5==0 else STEEL)

func _bridge(head: Vector3, deck: Vector3) -> void:
	for s: float in [-1,1]:
		var side := deck+X*s*0.77
		mesh.box(side,Vector3(0.35,0.64,9.42),RED)
		mesh.box(side+UP*0.26,Vector3(0.43,0.16,9.53),IRON)
		# Maintenance walkway, railings and high-visibility end plates.
		var edge := side+X*s*0.22
		for k in range(-2,3):
			mesh.box(edge+Z*k*2.21+UP*1.0,Vector3(0.09,1.22,0.09),STEEL)
		for y: float in [1.01,1.57]:
			mesh.box(edge+UP*y,Vector3(0.10,0.10,8.94),AMBER)
		var end := deck+Z*s*4.74
		mesh.box(end,Vector3(1.92,0.62,0.16),RED)
		mesh.box(end+Z*s*0.09,Vector3(1.17,0.19,0.05),Color("fff3dc"))
		frame._beam(head-UP*2.54+X*s*0.84,side-Z*2.0,0.20,IRON)
	mesh.box(deck+UP*0.35,Vector3(2.18,0.21,9.73),STEEL)
	_cap(deck+UP*0.455,1.08,4.83,0.26)

func _bank(points: PackedVector3Array, j: int, moving: bool) -> void:
	# The gondola roller runs *above* its haul rope. Use lateral guides
	# on that side, and under-running sheaves on the return strand.
	var axis := UP if moving else Z
	var axle := Z*0.65-UP*0.13 if moving else -UP*0.68
	for s: int in [-1,1]:
		var along := (points[j+s]-points[j]).normalized()
		var pivot := points[j]+along*1.26+axle
		var offset := axis*0.32
		frame._beam(pivot+offset-along*0.77,pivot+offset+along*0.77,0.18,RED)
		var support := points[j]+X*s*0.77+UP*2.0
		frame._beam(pivot+offset,support+offset,0.23,STEEL)
		for t: float in [0.64,1.88]:
			var p := points[j]+along*t+axle
			mesh.rod(p-axis*0.18,p+axis*0.18,0.48,IRON,14)
			mesh.rod(p-axis*0.20,p+axis*0.20,0.35,RIM,14)
			mesh.rod(p-axis*0.24,p+axis*0.37,0.135,AMBER,10)
