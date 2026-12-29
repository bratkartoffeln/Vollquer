extends RefCounted
## Physical chalet trim, fitted to the original Austrian atlas in metres.
const Joinery = preload("canada_props.gd")
const Parts = preload("traffic_mesh.gd")
const WALLS := [14,28,30,71,75,89,101,119,126,198]
const ROOFS := [62,90,124,125,161,176]
const LANTERN := preload("austria_lights.gd").LANTERN
const BALCONIES := [44,97,98,162,163]
const WOOD := Color("693d28")
const TRIM := Color("ab7445")
const SNOW := Color("e6f4ff")
const UP := Vector3.UP
var trim := Joinery.new()
var windows: Dictionary = preload("austria_lights.gd").AlpineWindows.new().windows
var blocks: Dictionary[Vector2i,Parts] = {}
var rng := RandomNumberGenerator.new()
var chimneys: Array[Vector3] = []
var lanterns := {}

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or terrain.has_node("AlpineTown"):
		return
	var town := new()
	var baked: bool = level.reflected and terrain.basis.determinant()>0.0
	town._assemble(terrain.mesh.surface_get_arrays(0),baked)
	if town.blocks.is_empty():
		return
	var group := Node3D.new()
	group.name = "AlpineTown"
	if baked:
		group.scale.x = -1.0
	terrain.add_child(group)
	for batch: Parts in town.blocks.values():
		if batch.points.is_empty():
			continue
		batch.tags.fill(Joinery.TRIM)
		var part := MeshInstance3D.new()
		part.mesh = batch.build()
		part.material_override = level.paint
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.extra_cull_margin = 30.0
		group.add_child(part)

func _assemble(arrays: Array, baked: bool) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var scale := Parts.SCALE
	if baked:
		scale.x = -1
	rng.seed = 281
	for first in range(0,points.size(),3):
		var tile := Vector2i(uv[first]*16)
		var id := tile.x+tile.y*16
		if id!=LANTERN and id not in WALLS and id not in ROOFS and not windows.has(id):
			continue
		var corner := Vector2(tile*64)
		var a := uv[first]*1024-corner
		var b := uv[first+1]*1024-corner
		var c := uv[first+2]*1024-corner
		# Narrow seam patches have no area within the atlas.
		if absf((b-a).cross(c-a))<1.0:
			continue
		var p := points[first]*scale
		var q := points[first+1]*scale
		var r := points[first+2]*scale
		var n := (q-p).cross(r-p).normalized()
		if n.is_zero_approx():
			continue
		var center := (p+q+r)/3
		var sector := Vector2i(((Vector2(center.x,center.z)+Vector2(36,0))/100).floor())
		if not blocks.has(sector):
			blocks[sector] = Parts.new()
		trim.mesh = blocks[sector]
		if id==LANTERN:
			_lantern(p,q,r)
		elif id in ROOFS:
			if n.y>0.4:
				_roof([p,q,r],n)
		elif absf(n.y)<0.42:
			_wall(id,[p,q,r],[a,b,c],n)

# Three triangular panes meet at one post. Frame each edge just once,
# keeping the lit glass and the position used by AustriaLights.
func _lantern(a: Vector3, b: Vector3, foot: Vector3) -> void:
	const IRON := Color("30383d")
	const BRASS := Color("ae7d41")
	trim.mesh.rod(foot,a,0.049,IRON,6)
	trim.mesh.rod(a,b,0.067,IRON,6)
	if lanterns.has(foot):
		return
	lanterns[foot] = true
	var top := Vector3(foot.x,a.y,foot.z)
	trim.mesh.band(foot-UP*0.20,foot+UP*0.19,UP,0.14,0.21,IRON,8)
	trim.mesh.band(foot+UP*0.19,foot+UP*0.25,UP,0.21,0.21,BRASS,8)
	trim.mesh.band(top,top+UP*0.10,UP,0.85,0.84,IRON,8)
	trim.mesh.band(top,top,UP,0.0,0.85,IRON,8)
	trim.mesh.band(top+UP*0.10,top+UP*0.46,UP,0.84,0.09,SNOW,8)
	trim.mesh.rod(top+UP*0.44,top+UP*0.62,0.095,BRASS,8)

# Leave a narrow joint between pieces of timber meeting at a floor or
# corner. Otherwise their two end caps occupy exactly the same plane.
func _joint(a: Vector3, b: Vector3, width: float, color: Color, depth := 0.0) -> void:
	var inset := (b-a).normalized()*0.012
	trim._beam(a+inset,b-inset,width,color,depth)

func _wall(id: int, xyz: Array, st: Array, n: Vector3) -> void:
	for i in 3:
		var j := (i+1)%3
		var delta: Vector2 = st[j]-st[i]
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[j]
		if id==126 and absf(a.y-b.y)>1.0:
			trim._beam(a+n*0.12,b+n*0.12,0.23,WOOD)
		elif absf(delta.x)<1 and absf(delta.y)>51 and absf((a-b).normalized().y)>0.94:
			_joint(a,b,0.23,WOOD)
		elif absf(delta.y)<1 and absf(delta.x)>50 and absf(a.y-b.y)<0.45:
			if st[i].y<5:
				_joint(a,b,0.31,WOOD,0.24)
			elif id in BALCONIES and a.distance_to(b)>5:
				_balcony(a,b,n)
		elif id in [109,110] and absf(delta.x)>14 and absf(delta.y)>25:
			trim._beam(a+n*0.12,b+n*0.12,0.23,WOOD)
	if not windows.has(id) and id!=28:
		return
	var u: Vector2 = st[1]-st[0]
	var v: Vector2 = st[2]-st[0]
	var det := u.cross(v)
	var dx: Vector3 = ((xyz[1]-xyz[0])*v.y-(xyz[2]-xyz[0])*u.y)/det
	var dy: Vector3 = ((xyz[2]-xyz[0])*u.x-(xyz[1]-xyz[0])*v.x)/det
	var right := dx.normalized()
	for pane: Rect2i in windows.get(id,[Rect2i(12,12,40,40)]):
		var d: Vector2 = Rect2(pane).get_center()-st[0]
		var s := d.cross(v)/det
		var t := u.cross(d)/det
		if s< -0.0001 or t< -0.0001 or s+t>1.0001:
			continue
		var center: Vector3 = xyz[0]+dx*d.x+dy*d.y+n*0.092
		# Clock centres lie on the shared diagonal. The two triangles
		# use slightly different UV insets, so snap more generously.
		var key := Vector3i((center*(1 if id==28 else 5)).round())
		if trim.panes.has(key):
			continue
		trim.panes[key] = true
		if id==28:
			_clock(center,dx*20,dy*20,n)
			continue
		var x := dx*pane.size.x*0.5+right*0.09
		var y := dy*pane.size.y*0.5+dy.normalized()*0.10
		var ink := Color("2e574b") if id%3 else Color("903b31")
		for side: float in [-1,1]:
			var edge := center+x*side
			trim._beam(edge-y,edge+y,0.13,WOOD)
			if id in [73,74,109,110]:
				continue
			var hinge := edge+right*side*0.08
			var tip := hinge+right*side*minf(0.52,x.length()*0.82)+n*0.10
			trim.mesh.face(hinge-y,tip-y,tip+y,hinge+y,ink)
			for k: float in [-0.62,0.62]:
				var row := y*k+n*0.02
				trim.mesh.face(hinge+row,tip+row,tip+row+UP*0.10,hinge+row+UP*0.10,ink.darkened(0.32))
		x += right*0.13
		trim._beam(center-y-x,center-y+x,0.22,WOOD,0.15)
		var sill := center+y+n*0.08
		trim._beam(sill-x,sill+x,0.37,TRIM,0.14)
		sill += UP*0.10+n*0.07
		trim._beam(sill-x,sill+x,0.26,SNOW,0.07)

# Use the UV basis for the dial too. Its aspect ratio varies with the wall.
func _clock(center: Vector3, x: Vector3, y: Vector3, n: Vector3) -> void:
	var a := center+x
	for k in range(1,25):
		var angle := k*TAU/24
		var b := center+x*cos(angle)+y*sin(angle)
		trim._beam(a,b,0.14,TRIM)
		a = b
	for side: float in [-1,1]:
		var hand := (x*side*0.866-y*0.5)*(0.58 if side<0 else 0.84)
		trim._beam(center-hand*0.17,center+hand,0.11,Color("2a1e17"))
	trim.mesh.rod(center,center+n*0.16,0.14,TRIM)

func _balcony(a: Vector3, b: Vector3, n: Vector3) -> void:
	var left := a.lerp(b,0.11)+UP*0.08
	var right := a.lerp(b,0.89)+UP*0.08
	var outward := n*0.92
	trim._beam(left+outward*0.5,right+outward*0.5,1.08,WOOD,0.19)
	var top := UP*0.91
	var count := ceili(left.distance_to(right)/0.42)
	for i in count+1:
		var foot := left.lerp(right,float(i)/count)
		var post := foot+outward
		trim._beam(post,post+top,0.17,TRIM if i%2 else WOOD)
		if i%4==0 or i==count:
			trim._beam(foot-UP*0.55,post,0.15,WOOD)
		if i==0 or i==count:
			trim._beam(foot+top,post+top,0.16,WOOD)
	var rail := outward+top
	trim._beam(left+rail,right+rail,0.22,WOOD,0.14)
	rail += UP*0.12
	trim._beam(left+rail,right+rail,0.24,SNOW,0.11)

func _roof(xyz: Array, n: Vector3) -> void:
	for i in 3:
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[(i+1)%3]
		var c: Vector3 = xyz[(i+2)%3]
		if absf(a.y-b.y)>0.40 or absf(a.y-c.y)<0.55 or a.distance_to(b)<2:
			continue
		if a.y>c.y:
			_joint(a,b,0.40,SNOW,0.28)
			if n.y>0.6 and a.distance_to(b)>6:
				_chimney(a.lerp(b,0.32).lerp(c,0.24))
			continue
		var slope := n.cross((b-a).normalized())
		if slope.y>0:
			slope = -slope
		var fascia := slope*0.26-UP*0.10
		_joint(a+fascia,b+fascia,0.36,WOOD,0.36)
		var lip := slope*0.19+UP*0.16
		_joint(a+lip,b+lip,0.68,SNOW,0.24)
		var count := ceili(a.distance_to(b)/1.50)
		for j in count:
			var end := a.lerp(b,(j+0.5)/count)+fascia-UP*0.12
			trim._beam(end-slope*0.45,end+slope*0.34,0.22,TRIM)
			if rng.randf()<0.45:
				var base := end+slope*0.27-UP*0.06
				trim.mesh.band(base,base-UP*rng.randf_range(0.24,0.68),-UP,0.09,0,Color("aed7ea"),5)

func _chimney(p: Vector3) -> void:
	for old in chimneys:
		if p.distance_squared_to(old)<169:
			return
	chimneys.append(p)
	trim.mesh.box(p+UP*0.67,Vector3(0.83,2.4,0.83),Color("99543d"))
	trim.mesh.box(p+UP*1.82,Vector3(1.05,0.19,1.05),WOOD)
	trim.mesh.box(p+UP*1.97,Vector3(1.09,0.14,1.09),SNOW)
	trim.mesh.box(p+UP*2.045,Vector3(0.47,0.04,0.47),Color("291f1d"))
