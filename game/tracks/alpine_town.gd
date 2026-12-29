extends RefCounted
## Physical chalet trim, fitted to the original Austrian atlas in metres.
const Joinery = preload("canada_props.gd")
const Parts = preload("traffic_mesh.gd")
const WALLS := [14,28,30,71,75,89,101,119,126,198]
const ROOFS := [62,90,124,125,161,176]
const LANTERN := preload("austria_lights.gd").LANTERN
const BALCONIES := [44,97,98,162,163]
const DOORS := [71,75,89,101,119]
const WOOD := Color("693d28")
const TRIM := Color("ab7445")
const SNOW := Color("e6f4ff")
const ICE := Color("a8cee4")
const CORNICE := [SNOW,Color("d9eaf4"),ICE,Color("7e9eb9")]
const DRIFT_STEPS := 8
const UP := Vector3.UP
# Positions in the same unmirrored metre coordinates as the carpentry.
# December decorations reuse them without another atlas or terrain pass.
class Chalets extends Node3D:
	var sills: Array[Transform3D] = []
	var glazing: Array[Rect2] = []
	var eaves := PackedVector3Array()
	var rails := PackedVector3Array()

var trim := Joinery.new()
var chalets := Chalets.new()
var windows: Dictionary = preload("austria_lights.gd").AlpineWindows.new().windows
var blocks: Dictionary[Vector2i,Parts] = {}
var roof_edges := {}
var cornice_ends := {}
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
		town.chalets.free()
		return
	var group := town.chalets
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
		_block((p+q+r)/3)
		if id==LANTERN:
			_lantern(p,q,r)
		elif id in ROOFS:
			if n.y>0.4:
				_roof([p,q,r],n)
		elif absf(n.y)<0.42:
			_wall(id,[p,q,r],[a,b,c],n)
	for edge: Array in roof_edges.values():
		_block((edge[0]+edge[1])*0.5)
		_cornice(edge[0],edge[1],edge[2])

func _block(center: Vector3) -> void:
	var sector := Vector2i(((Vector2(center.x,center.z)+Vector2(36,0))/100).floor())
	if not blocks.has(sector):
		blocks[sector] = Parts.new()
	trim.mesh = blocks[sector]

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
				if id!=198 and a.distance_to(b)>2:
					# Only the outer half of the timber projects from the wall.
					_snow_cap(a.lerp(b,0.5)+UP*0.12+n*0.075,(b-a)*0.497,n,0.09,0.18)
				if id in DOORS:
					_door(a,b,xyz[(i+2)%3],n)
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
		# Keep the plane of the actual glass separate from the projecting
		# frame. The December light pass uses the exact atlas rectangle.
		var x := dx*pane.size.x*0.5
		var y := dy*pane.size.y*0.5
		chalets.sills.append(Transform3D(Basis(x,y,n),center-n*0.092))
		var tile := Vector2i(id%16,id>>4)*64
		chalets.glazing.append(Rect2(Vector2(tile+pane.position)/1024,Vector2(pane.size)/1024))
		x += right*0.09
		y += dy.normalized()*0.10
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
		_snow_cap(center-y+UP*0.075,x,n,0.11,0.19,4)
		var sill := center+y+n*0.15
		trim._beam(sill-x,sill+x,0.53,TRIM,0.14)
		_snow_cap(sill+UP*0.07,x,n,0.265,0.32)

# The arch in AlpineFacades spans columns 20–44 with its crown on row
# 18. Fit one projecting lintel just above it, including on oblique walls.
func _door(a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var center := a.lerp(b,0.5)
	var hood := center+UP*(c.y-center.y)*0.19+n*0.38
	var x := (b-a)*0.25
	trim._beam(hood-x,hood+x,0.85,WOOD,0.22)
	for side: float in [-0.86,0.86]:
		var bracket := hood+x*side
		trim._beam(bracket-n*0.37-UP*0.68,bracket+n*0.28,0.16,TRIM)
	_snow_cap(hood+UP*0.11,x,n,0.425,0.46)

# Roll the snow over each projecting edge and taper both ends. The
# profile starts and finishes just inside the supporting piece of wood.
func _snow_cap(center: Vector3, x: Vector3, n: Vector3, radius: float, height: float, steps := 6) -> void:
	const SHADES := [SNOW,SNOW,Color("d5e8f5"),ICE,Color("859ebc")]
	var mesh := trim.mesh
	for i in steps+1:
		var t := i*2.0/steps-1.0
		var p := center+x*t
		var wind := sin(p.x*3.1+p.z*1.7)
		var end := pow(t,6)
		var depth := height*(1.0+0.15*wind)*(1.0-0.64*end)
		var front := n*(radius*(1.08+0.09*wind-0.14*end)+0.05)
		var edge := n*(radius*0.91)
		var ring := [p-edge-UP*0.02,p-edge*0.8+UP*(depth*0.79),
			p+UP*depth,p+front*0.77+UP*(depth*0.82),
			p+front+UP*(depth*0.41),p+edge-UP*0.02]
		var start := mesh.points.size()
		for j in ring.size():
			var k := start+j
			mesh._point(ring[j],UP,SHADES[mini(j,4)],Vector2.ZERO,Joinery.TRIM)
			if i and j:
				mesh.indices.append_array(PackedInt32Array([k-7,k-6,k,k-7,k,k-1]))
			if (i==0 or i==steps) and j>1:
				mesh.indices.append_array(PackedInt32Array([start,k-1,k]))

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
	var center := left.lerp(right,0.5)
	var x := (right-left)*0.5
	trim._beam(left+outward*0.5,right+outward*0.5,1.08,WOOD,0.19)
	_snow_cap(center+outward*0.5+UP*0.095,x,n,0.54,0.32)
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
			var side := x.normalized() if i==count else -x.normalized()
			_snow_cap(foot+outward*0.5+top+UP*0.08,outward*0.5,side,0.08,0.18,4)
	var rail := outward+top
	trim._beam(left+rail,right+rail,0.22,WOOD,0.14)
	chalets.rails.append(left+rail+n*0.16)
	chalets.rails.append(right+rail+n*0.16)
	_snow_cap(center+rail+UP*0.07,x,n,0.11,0.24)

func _roof(xyz: Array, n: Vector3) -> void:
	_snowfield(xyz[0],xyz[1],xyz[2],n)
	for i in 3:
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[(i+1)%3]
		var c: Vector3 = xyz[(i+2)%3]
		# Interior seams, valleys and ridges have two neighbours. Only
		# exposed edges need a rolled snow lip and hanging ice.
		var key := Vector3i(((a+b)*10).round())
		if not roof_edges.erase(key):
			roof_edges[key] = [a,b,c]
		if absf(a.y-b.y)>0.40 or absf(a.y-c.y)<0.55 or a.distance_to(b)<2:
			continue
		if a.y>c.y:
			if n.y>0.6 and a.distance_to(b)>6:
				_chimney(a.lerp(b,0.32).lerp(c,0.24)+UP*0.44)
			continue
		var slope := n.cross((b-a).normalized())
		if slope.y>0:
			slope = -slope
		var fascia := slope*0.26-UP*0.10
		_joint(a+fascia,b+fascia,0.36,WOOD,0.36)
		var count := ceili(a.distance_to(b)/1.50)
		for j in count:
			var end := a.lerp(b,(j+0.5)/count)+fascia-UP*0.12
			trim._beam(end-slope*0.45,end+slope*0.34,0.22,TRIM)

# World-space drifts give both roof pitches the same height at the ridge.
static func _drift(p: Vector3) -> Vector3:
	var depth := 0.94+0.14*sin(p.x*0.73+p.z*0.31)+0.11*cos(p.z*0.95-p.x*0.39)
	return p+UP*depth

func _snowfield(a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
	var mesh := trim.mesh
	for row in DRIFT_STEPS+1:
		var span := DRIFT_STEPS-row
		for col in span+1:
			var p := a+((b-a)*row+(c-a)*col)/DRIFT_STEPS
			var top := _drift(p)
			var tint := SNOW.lerp(ICE,clampf(0.57-(top.y-p.y)*0.46,0.0,0.35))
			var k := mesh.points.size()
			mesh._point(top,n,tint,Vector2.ZERO,Joinery.TRIM)
			if row:
				var prev := k-span-2
				mesh.indices.append_array(PackedInt32Array([prev,k,prev+1]))
				if col:
					mesh.indices.append_array(PackedInt32Array([prev,k-1,k]))

func _cornice(a: Vector3, b: Vector3, c: Vector3) -> void:
	var width := a.distance_to(b)
	var out := (b-a).cross(UP).normalized()
	if width<0.5 or out.is_zero_approx():
		return
	var eave := absf(a.y-b.y)<0.4 and c.y>a.y+0.55
	var reach := 0.65 if eave else 0.31
	var previous: Array[Vector3] = []
	for i in DRIFT_STEPS+1:
		var p := a.lerp(b,float(i)/DRIFT_STEPS)
		var top := _drift(p)
		var edge := out*reach*(1.0+0.09*sin(p.x*1.4+p.z*1.8))
		var sag := 0.10+0.14*sin(p.x*2.7-p.z*1.2) if eave else 0.02
		var section: Array[Vector3] = [top,top+edge*0.74-UP*0.14,
			p+edge+UP*(0.39-sag),p+edge*0.81-UP*sag,p-UP*0.04]
		if i:
			for j in 4:
				trim.mesh.face(previous[j],section[j],section[j+1],previous[j+1],CORNICE[j])
		if i==0 or i==DRIFT_STEPS:
			# Consecutive edges of the same eave can share the entire cap.
			var key := Vector3i((section[2]*40).round())
			if not cornice_ends.has(key):
				cornice_ends[key] = true
				trim.mesh.face(section[0],section[1],section[2],section[4],SNOW)
				var k := trim.mesh.points.size()
				for j in [2,3,4]:
					trim.mesh._point(section[j],(b-a).normalized(),ICE,Vector2.ZERO,Joinery.TRIM)
				trim.mesh.indices.append_array(PackedInt32Array([k,k+1,k+2]))
		previous = section
	if not eave:
		return
	chalets.eaves.append(a+out*0.73-UP*0.22)
	chalets.eaves.append(b+out*0.73-UP*0.22)
	var count := ceili(width/0.43)
	var phase := rng.randf()*TAU
	for j in count:
		var t := (j+rng.randf_range(0.27,0.73))/count
		var cluster := 0.5+0.5*cos(phase+width*t*1.48)
		if rng.randf()>0.62+0.37*cluster:
			continue
		var base := a.lerp(b,t)+out*rng.randf_range(0.39,0.53)+UP*0.14
		var length := 0.46+rng.randf_range(0.16,0.66)+cluster*rng.randf_range(0.2,1.93)
		var radius := 0.066+length*0.036
		var neck := base-UP*length*0.32
		var tip := base-UP*length+out*rng.randf_range(-0.04,0.085)
		if length<1.38:
			trim.mesh.band(base,tip,-UP,radius,0,Color("c5e1ef"),5)
		else:
			trim.mesh.band(base,neck,-UP,radius,radius*0.62,ICE,5)
			trim.mesh.band(neck,tip,-UP,radius*0.62,0,Color("d4f1ff"),5)

func _chimney(p: Vector3) -> void:
	for old in chimneys:
		if p.distance_squared_to(old)<169:
			return
	chimneys.append(p)
	trim.mesh.box(p+UP*0.67,Vector3(0.83,2.4,0.83),Color("99543d"))
	trim.mesh.box(p+UP*1.82,Vector3(1.05,0.19,1.05),WOOD)
	trim.mesh.box(p+UP*1.97,Vector3(1.09,0.14,1.09),SNOW)
	trim.mesh.box(p+UP*2.045,Vector3(0.47,0.04,0.47),Color("291f1d"))
