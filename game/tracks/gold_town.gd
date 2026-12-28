extends RefCounted
## Gold Rush, Eigen. Attach the joinery to each imported face, in metres.
## Keep the facade atlas and the actual window openings for night lighting.
const Joinery = preload("canada_props.gd")
const Parts = preload("traffic_mesh.gd")
const FACADES := [68,69,71,72,74,75,76,79,84,86,87,89,90,91,94,95,
		100,101,102,104,105,107,112,113,115,116,117,119,120,121,122,123]
const SIGNS := [111,124,125,126,131,132,133,134,146]
const ROOFS := [77,78,91,93,106,121]
const OAK := Color("754425")
const SHADE := Color("44271a")
const CREAM := Color("d8b381")
const IRON := Color("403f40")
const TIN := Color("797370")
const BRICK := Color("994e33")
var windows: Dictionary = preload("town_windows.gd").new(1).windows
var blocks: Dictionary[Vector2i,Parts] = {}
var trim := Joinery.new()

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or terrain.has_node("GoldTown"):
		return
	var town := new()
	var baked: bool = level.reflected and terrain.basis.determinant()>0.0
	town._assemble(terrain.mesh.surface_get_arrays(0),baked)
	if town.blocks.is_empty():
		return
	var detail := Node3D.new()
	detail.name = "GoldTown"
	if baked:
		detail.scale.x = -1.0
	terrain.add_child(detail)
	# Keep detached mine buildings out of the main street's draw calls.
	for mesh: Parts in town.blocks.values():
		if mesh.points.is_empty():
			continue
		mesh.tags.fill(Joinery.TRIM)
		var block := MeshInstance3D.new()
		block.mesh = mesh.build()
		block.material_override = level.paint
		block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Only the vertical coordinate is transformed by projected_height.
		var bounds := block.mesh.get_aabb()
		bounds.position.y -= 32
		bounds.size.y += 64
		block.custom_aabb = bounds
		detail.add_child(block)

func _assemble(arrays: Array, baked: bool) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var scale := Parts.SCALE
	if baked:
		scale.x = -1.0
	for i in range(0,points.size(),3):
		var tile := Vector2i(uv[i]*16)
		var id := tile.x+tile.y*16
		if id not in FACADES and id not in ROOFS and id not in SIGNS and id not in [147,160]:
			continue
		var p := points[i]*scale
		var q := points[i+1]*scale
		var r := points[i+2]*scale
		var normal := (q-p).cross(r-p).normalized()
		if normal.is_zero_approx():
			continue
		var center := (p+q+r)/3
		var sector := Vector2i(((Vector2(center.x,center.z)+Vector2(32,0))/80).floor())
		if not blocks.has(sector):
			blocks[sector] = Parts.new()
		trim.mesh = blocks[sector]
		var offset := Vector2(tile*64)
		var a := uv[i]*1024-offset
		var b := uv[i+1]*1024-offset
		var c := uv[i+2]*1024-offset
		var xyz := [p,q,r]
		var st := [a,b,c]
		if id in ROOFS and normal.y>0.6:
			_roof(id,xyz,st)
		elif id in FACADES and absf(normal.y)<0.3:
			_wall(id,xyz,st,normal)
			if windows.has(id):
				_frames(id,p,q,r,a,b,c,normal)
		elif id in SIGNS:
			_bracket(xyz,st)
		elif (id==147 and center.y>12) or (id==160 and center.x<90):
			_tower(id,xyz,st,normal)

func _wall(id: int, xyz: Array, st: Array, normal: Vector3) -> void:
	var pale := id in [68,74,75,79,84,94,95,112,113,115]
	var ink := Color("a18365") if pale else OAK
	for i in 3:
		var j := (i+1)%3
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[j]
		var delta: Vector2 = st[j]-st[i]
		if absf(delta.x)<1 and absf(a.y-b.y)>2:
			# End inside the lintel, below the next storey's matching post.
			var inset := (b-a).normalized()*0.06
			trim._beam(a+inset if a.y>b.y else a,b-inset if b.y>a.y else b,0.28,ink)
		elif absf(delta.y)<1 and st[i].y<4 and absf(delta.x)>50:
			var inset := (b-a).normalized()*0.05
			trim._beam(a+inset,b-inset,0.32,ink,0.22)
			if id==84:
				# Stepped cap and closely spaced corbels below the parapet.
				var cap := normal*0.12+Vector3.UP*0.09
				trim._beam(a+cap,b+cap,0.48,CREAM,0.15)
				var count := ceili(a.distance_to(b)/1.2)
				for k in count:
					var top := a.lerp(b,(k+0.5)/count)
					trim._beam(top+normal*0.20,top+Vector3.DOWN*0.48,0.20,ink)
			elif id in [71,100,101,116,119]:
				_awning(id,a,b,normal)

# Leave a gap in the middle for the hanging sign. Each fabric panel
# folds over the front rail, with a darker valance under the striped lip.
func _awning(id: int, a: Vector3, b: Vector3, normal: Vector3) -> void:
	var canvas := Color("904333") if id in [71,119] else Color("476560")
	var span := (b-a)*0.20
	var reach := normal*1.12+Vector3.DOWN*0.25
	var hem := Vector3.DOWN*0.19
	for side: float in [0.24,0.76]:
		var anchor := a.lerp(b,side)+Vector3.DOWN*0.24
		for k in 7:
			var left := anchor+span*(2.0*k/7-1)
			var right := left+span*(2.0/7)
			var color := canvas if k%2==0 else CREAM
			trim.mesh.face(left,right,right+reach,left+reach,color)
			trim.mesh.face(left+reach,right+reach,right+reach+hem,left+reach+hem,color.darkened(0.27))
		for end: Vector3 in [anchor-span,anchor+span]:
			trim._beam(end,end+reach,0.12,OAK)
			trim._beam(end+Vector3.DOWN*0.74,end+reach*0.82,0.10,SHADE)

# Extrude only the exposed faces. Only the horizontal rails extend
# beyond their neighbours, so the vertical posts need no end caps.
func _mould(a: Vector3, b: Vector3, edge: Vector3, depth: Vector3, ink: Color, caps := false) -> void:
	var lip := edge*0.65
	var front := a+depth
	var back := b+depth
	trim.mesh.face(a-edge,b-edge,back-lip,front-lip,ink.darkened(0.29))
	trim.mesh.face(front-lip,back-lip,back+lip,front+lip,ink)
	trim.mesh.face(front+lip,back+lip,b+edge,a+edge,ink.lightened(0.08))
	if caps:
		for end: Vector3 in [a,b]:
			trim.mesh.face(end-edge,end+edge,end+depth+lip,end+depth-lip,ink.darkened(0.22))

# Use the same triangle and atlas rectangle as the emitting night pane.
func _frames(id: int, p: Vector3, q: Vector3, r: Vector3, a: Vector2, b: Vector2, c: Vector2, normal: Vector3) -> void:
	var u := b-a
	var v := c-a
	var det := u.cross(v)
	if absf(det)<0.001:
		return
	var right := ((q-p)*v.y-(r-p)*u.y)/det
	var down := ((r-p)*u.x-(q-p)*v.x)/det
	var ink := SHADE if id in [112,113,119,74] else CREAM
	for rect: Rect2i in windows[id]:
		var delta := Rect2(rect).get_center()-a
		var s := delta.cross(v)/det
		var t := u.cross(delta)/det
		if s< -0.0001 or t< -0.0001 or s+t>1.0001:
			continue
		var center := p+(q-p)*s+(r-p)*t-normal*0.03
		var key := Vector3i((center*5).round())
		if trim.panes.has(key):
			continue
		trim.panes[key] = true
		var x := right*rect.size.x*0.5+right.normalized()*0.12
		var y := down*rect.size.y*0.5+down.normalized()*0.12
		for edge: Vector3 in [center-x,center+x]:
			_mould(edge-y,edge+y,right.normalized()*0.10,normal*0.20,ink)
		x += right.normalized()*0.18
		var border := -down.normalized()*0.12
		_mould(center-y-x,center-y+x,border,normal*0.24,ink,true)
		_mould(center+y-x,center+y+x,border,normal*0.34,ink.darkened(0.13),true)

func _roof(id: int, xyz: Array, st: Array) -> void:
	var flat := id==77 or id==78
	var ink := TIN if flat else SHADE
	for i in 3:
		var j := (i+1)%3
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[j]
		var delta: Vector2 = st[j]-st[i]
		if absf(delta.y)<1 or absf(delta.x)<1 or (id==93 and a.y>20):
			trim._beam(a,b,0.24,ink)
		if flat and absf(delta.x)<1 and st[i].x<3:
			var base := a.lerp(b,0.31).lerp(xyz[(i+2)%3],0.26)
			_chimney(base)
		# A raised standing seam follows the actual roof slope. End
		# each partial run at the mesh diagonal, even on a warped panel.
		if absf(delta.x)<50 or absf(delta.y)>1 or (id==93 and a.y>20):
			continue
		var k := (i+2)%3
		var via: Vector3 = xyz[k]
		var count := 8 if flat else 5
		var side := (b-a).normalized()*signf(delta.x)*0.078
		var lift := Vector3.UP*0.105
		for seam in range(1,count):
			var t := float(seam)/count
			var start := a.lerp(b,t)
			var end := a.lerp(via,t) if absf(st[k].x-st[j].x)<1 else via.lerp(b,t)
			trim.mesh.face(start-side,start+lift,end+lift,end-side,ink.darkened(0.28))
			trim.mesh.face(start+lift,start+side,end+side,end+lift,ink.lightened(0.17))

func _chimney(at: Vector3) -> void:
	var top := at+Vector3.UP*1.46
	trim._beam(at-Vector3.UP*0.08,top,0.86,BRICK)
	for h in [0.08,1.20,1.40]:
		var p := at+Vector3.UP*float(h)
		trim._beam(p-Vector3.UP*0.07,p+Vector3.UP*0.07,1.04,IRON if h<1 else BRICK.lightened(0.18))
	trim.mesh.box(top+Vector3.UP*0.025,Vector3(0.62,0.03,0.62),Color("231915"))

# Opposite faces refer to the same hanger. The joinery batches shared
# edges once. Leave the cutouts and the legible side of each sign intact.
func _bracket(xyz: Array, st: Array) -> void:
	for i in 3:
		var j := (i+1)%3
		if st[i].y>4 or st[j].y>4:
			continue
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[j]
		var top := Vector3.UP*0.28
		var lip := (b-a).normalized()*0.16
		trim._beam(a+top-lip,b+top+lip,0.16,IRON)
		for t in [0.27,0.73]:
			var end := a.lerp(b,t)
			trim._beam(end,end+top,0.09,IRON)

# The upper water tank uses a different texture orientation on each tower.
func _tower(id: int, xyz: Array, st: Array, normal: Vector3) -> void:
	for i in 3:
		var j := (i+1)%3
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[j]
		if id==160 and normal.y>0:
			if absf(st[i].x-st[j].x)<1:
				trim._beam(a,b,0.31,OAK)
			elif absf(st[i].y-st[j].y)<1:
				trim._beam(a,b,0.29,SHADE)
			else:
				trim._beam(a+normal*0.08,b+normal*0.08,0.24,OAK)
				var corner: Vector3 = xyz[(i+2)%3]
				trim._beam(corner,(a+b)*0.5,0.22,SHADE)
		elif id==147 and absf(a.y-b.y)<0.15 and a.y<xyz[(i+2)%3].y:
			var lift: Vector3 = Vector3.UP*(xyz[(i+2)%3].y-a.y)
			for t in [0.06,0.32,0.68,0.94]:
				var offset := lift*float(t)+normal*0.04
				trim._beam(a+offset,b+offset,0.15,IRON)
