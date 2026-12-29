extends RefCounted
## Snake Island, Eigen. Model the seaside buildings in metres on the
## unbent atlas mesh. The road surface and night panes stay independent.
const Joinery = preload("canada_props.gd")
const Parts = preload("traffic_mesh.gd")
const Facades = preload("island_facades.gd")
const SHOPS := [28,29,67,80]
const GLASS := Facades.GLASS
const HIPS := [42,44,58,71,126]
const STONE := Color("e6cfa4")
const WOOD := Color("70412c")
const TEAL := Color("257573")
const BRONZE := Color("493c32")
const STEEL := Color("70838a")
var windows: Dictionary = preload("town_windows.gd").new(2).windows
var blocks: Dictionary[Vector2i,Parts] = {}
var trim := Joinery.new()

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or terrain.has_node("IslandTown"):
		return
	var town := new()
	Facades.bind(level.paint,town.windows)
	var baked: bool = level.reflected and terrain.basis.determinant()>0.0
	town._assemble(terrain.mesh.surface_get_arrays(0),baked)
	if town.blocks.is_empty():
		return
	var detail := Node3D.new()
	detail.name = "IslandTown"
	if baked:
		detail.scale.x = -1.0
	terrain.add_child(detail)
	# Batch by neighbourhood. A drive past the beach shops should not
	# submit the office towers on the other side of the island.
	for mesh: Parts in town.blocks.values():
		if mesh.points.is_empty():
			continue
		mesh.tags.fill(Joinery.TRIM)
		var block := MeshInstance3D.new()
		block.mesh = mesh.build()
		block.material_override = level.paint
		block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		# The lighthouse has its own walls (116) and shares roof tile 58.
		if id==116 or (not windows.has(id) and id not in HIPS and id not in [12,15,66,128,142,169]):
			continue
		# Seam repairs inherit a single UV edge. They are not new walls.
		var offset := Vector2(tile*64)
		var a := uv[i]*1024-offset
		var b := uv[i+1]*1024-offset
		var c := uv[i+2]*1024-offset
		if absf((b-a).cross(c-a))<1.0:
			continue
		var p := points[i]*scale
		var q := points[i+1]*scale
		var r := points[i+2]*scale
		var normal := (q-p).cross(r-p).normalized()
		var center := (p+q+r)/3
		if normal.is_zero_approx() or (id==58 and center.z> -100):
			continue
		if id in HIPS and normal.y<0.20:
			continue
		# Place cell boundaries in the gaps between blocks of buildings.
		var sector := Vector2i((Vector2(center.x,center.z+13)/Vector2(120,105)).floor())
		if not blocks.has(sector):
			blocks[sector] = Parts.new()
		trim.mesh = blocks[sector]
		var xyz := [p,q,r]
		if id in HIPS:
			_roof(id,xyz,normal)
			continue
		if id==15 or id==169:
			_skylight(xyz,[a,b,c])
			continue
		_wall(id,xyz,[a,b,c],normal)
		if windows.has(id):
			_windows(id,p,q,r,a,b,c,normal)

func _wall(id: int, xyz: Array, st: Array, normal: Vector3) -> void:
	var ink := STEEL if id in GLASS else (WOOD if id in SHOPS else STONE)
	for i in 3:
		var j := (i+1)%3
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[j]
		var delta: Vector2 = st[j]-st[i]
		if id in [12,66]:
			# Rooftop FISH and WATER SPORT are double-sided cutouts.
			# Anchor only their bases so the original silhouettes stay clear.
			if absf(delta.y)<1 and st[i].y>48 and normal.x<0:
				trim._beam(a,b,0.18,BRONZE)
				for fraction: float in [0.23,0.77]:
					var foot := a.lerp(b,fraction)
					for side: float in [-1,1]:
						trim._beam(foot,foot+normal*side*0.68+Vector3.DOWN*0.42,0.11,WOOD)
			continue
		if absf(delta.x)<1 and absf(a.y-b.y)>2:
			var inset := (b-a).normalized()*0.06
			trim._beam(a+inset,b-inset,0.28,ink.darkened(0.14))
		elif absf(delta.y)<1 and st[i].y<4 and absf(delta.x)>50:
			var lip := normal*0.11
			trim._beam(a+lip,b+lip,0.46,ink,0.20)
			if id in GLASS:
				var ledge := normal*0.33+Vector3.DOWN*0.28
				trim._beam(a+ledge,b+ledge,0.78,STEEL.lightened(0.3),0.11)
			elif id in [84,95,130,142]:
				var cap := normal*0.22+Vector3.UP*0.17
				trim._beam(a+cap,b+cap,0.56,STONE.lightened(0.20),0.17)
			elif id in SHOPS:
				_canopy(a,b,normal,TEAL if id in [28,29] else Color("c35638"))

# Open-sided canvas shades on weathered timber braces.
func _canopy(a: Vector3, b: Vector3, normal: Vector3, fabric: Color) -> void:
	var reach := normal*1.04+Vector3.DOWN*0.32
	var hem := Vector3.DOWN*0.16
	var start := a.lerp(b,0.05)+Vector3.DOWN*0.15
	var strip := (b-a)*(0.90/15)
	for i in 15:
		var p := start+strip*i
		var q := p+strip
		var ink := STONE if i%2 else fabric
		trim.mesh.face(p,q,q+reach,p+reach,ink)
		trim.mesh.face(p+reach,q+reach,q+reach+hem,p+reach+hem,ink.darkened(0.25))
	for end: Vector3 in [start,start+strip*15]:
		trim._beam(end,end+reach,0.12,WOOD)
		trim._beam(end+Vector3.DOWN*0.75,end+reach*0.85,0.10,WOOD)

# Reuse the emitting rectangles. Even the tilted and split walls keep
# their sills outside the light mask. Each pane belongs to one triangle.
func _windows(id: int, p: Vector3, q: Vector3, r: Vector3, a: Vector2, b: Vector2, c: Vector2, normal: Vector3) -> void:
	var u := b-a
	var v := c-a
	var det := u.cross(v)
	var right := ((q-p)*v.y-(r-p)*u.y)/det
	var down := ((r-p)*u.x-(q-p)*v.x)/det
	var axis := right.normalized()
	var up := -down.normalized()
	for rect: Rect2i in windows[id]:
		var delta := Rect2(rect).get_center()-a
		var s := delta.cross(v)/det
		var t := u.cross(delta)/det
		if s< -0.0001 or t< -0.0001 or s+t>1.0001:
			continue
		var center := p+(q-p)*s+(r-p)*t
		var key := Vector3i((center*5).round())
		if trim.panes.has(key):
			continue
		trim.panes[key] = true
		var x := right*rect.size.x*0.5+axis*0.10
		var y := -down*rect.size.y*0.5+up*0.10
		if id in GLASS:
			# One projecting fin for the gap between each pair of panes.
			if rect.position.x<32:
				var fin := center+right*(32-Rect2(rect).get_center().x)
				trim._beam(fin-y,fin+y,0.24,BRONZE)
				trim.mesh.face(fin-y,fin+y,fin+y+normal*0.44,fin-y+normal*0.44,STEEL)
			continue
		var ink := Color("eda442") if id in SHOPS else STONE
		var rise := -down*rect.size.x*Facades.ARCH_RISE if id in [84,95] else Vector3.ZERO
		for side: float in [-1,1]:
			var edge := center+x*side
			trim._beam(edge-y,edge+y-rise,0.16,ink)
			if id in [86,87,100,171,127,129,130]:
				_shutter(edge,axis*side*minf(0.72,x.length()*0.65),y,normal)
		if id in [84,95]:
			_arch(center+y-rise,x,rise,normal)
		x += axis*0.14
		var sill := center-y+normal*0.18
		trim._beam(sill-x,sill+x,0.44,ink.darkened(0.13),0.16)
		if id in [84,95]:
			_balcony(sill,x,normal)
		elif rect.position.y>3:
			var lintel := center+y+normal*0.07
			trim._beam(lintel-x,lintel+x,0.25,ink,0.16)

func _shutter(edge: Vector3, width: Vector3, height: Vector3, normal: Vector3) -> void:
	var hinge := edge+normal*0.07
	var tip := hinge+width+normal*0.10
	trim.mesh.face(hinge-height,tip-height,tip+height,hinge+height,TEAL.darkened(0.34))
	for i in 6:
		var row := height*((i-2.5)/3.2)
		var slat := height*0.12+normal*0.04
		var a := hinge+row+normal*0.06
		var b := tip+row+normal*0.06
		trim.mesh.face(a-slat,b-slat,b+slat,a+slat,TEAL)

func _arch(center: Vector3, x: Vector3, y: Vector3, normal: Vector3) -> void:
	var prev := x
	for i in range(1,10):
		var angle := i*PI/9
		var next := x*cos(angle)+y*sin(angle)
		var depth := normal*0.19
		var a := center+prev
		var b := center+next
		trim.mesh.face(a,b,b+depth,a+depth,WOOD)
		var outer_a := a+prev*0.13
		var outer_b := b+next*0.13
		trim.mesh.face(a+depth,b+depth,outer_b+depth,outer_a+depth,STONE)
		trim.mesh.face(outer_a,outer_b,outer_b+depth,outer_a+depth,STONE.lightened(0.10))
		prev = next

func _balcony(sill: Vector3, x: Vector3, normal: Vector3) -> void:
	var edge := sill+normal*0.92+Vector3.DOWN*0.14
	var rail := edge+Vector3.UP*0.86
	trim._beam(edge-x-normal*0.54,edge+x-normal*0.54,1.24,STONE,0.16)
	trim._beam(rail-x,rail+x,0.10,BRONZE)
	for end: Vector3 in [rail-x,rail+x]:
		trim._beam(end,end-normal*1.10,0.09,BRONZE)
	for i in 9:
		var step := x*((i-4)/4.0)
		trim._beam(edge+step,rail+step,0.068,BRONZE)

# The two office roof tiles have a small glazed pyramid printed in the
# middle. Raise it on a steel curb aligned with the actual roof edges.
func _skylight(xyz: Array, st: Array) -> void:
	for i in 3:
		var j := (i+1)%3
		var k := (i+2)%3
		var delta: Vector2 = st[j]-st[i]
		if absf(delta.x)<50 or absf(delta.y)<50 or delta.x<0:
			continue
		var base: Vector3 = (xyz[i]+xyz[j])*0.5
		var x: Vector3 = (xyz[i]-xyz[k])*0.18
		var z: Vector3 = (xyz[j]-xyz[k])*0.18
		var peak := base+Vector3.UP*1.25
		var corners := [x+z,z-x,-z-x,x-z]
		for side in 4:
			var a: Vector3 = base+corners[side]
			var b: Vector3 = base+corners[(side+1)%4]
			var top := Vector3.UP*0.32
			trim._beam(a+top*0.44,b+top*0.44,0.28,STEEL,0.36)
			trim._beam(a+top,peak,0.13,STEEL.lightened(0.16))
			var ink := Color("20697b").darkened((side%3)*0.18)
			trim.mesh.face(a+top,b+top,(b+top).lerp(peak,0.96),(a+top).lerp(peak,0.96),ink)

# Hipped tiled roofs and beach shack shingles. Interpolate each course
# between the high and low edges, including the trapezoidal long slopes.
func _roof(id: int, xyz: Array, normal: Vector3) -> void:
	# The flat veranda of the red colonial house uses the same clay tile.
	if normal.y>0.999:
		return
	var clay := id in [42,58]
	var ink := Color("aa5937") if clay else Color("885839")
	for i in 3:
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[(i+1)%3]
		var c: Vector3 = xyz[(i+2)%3]
		if absf(a.y-b.y)>0.42:
			if clay or id==44:
				trim._beam(a,b,0.23,ink.lightened(0.13))
			continue
		var ridge := a.y>c.y
		trim._beam(a,b,0.32,ink if ridge else WOOD,0.25)
		var rows := 10 if clay else 12
		for j in range(1,rows):
			var t := float(j)/rows
			var start := c.lerp(a,t)
			var end := c.lerp(b,t)
			var lip := normal*0.067
			var step := (a.lerp(b,0.5)-c).normalized()*0.11
			if ridge:
				step = -step
			trim.mesh.face(start-step,end-step,end+lip,start+lip,ink)
			trim.mesh.face(start+lip,end+lip,end,start,ink.darkened(0.37))
