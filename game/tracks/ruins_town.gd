extends RefCounted
## Lost Ruins village and temples. Derive the joinery and stonework from
## the atlas mesh before the road is subdivided. All sizes are in metres.
const Joinery = preload("canada_props.gd")
const Parts = preload("traffic_mesh.gd")
const WALLS := [152,164,166,167,180,182,183]
const THATCH := [107,151,153]
const TEMPLE := [110,124,132,133,134,135,150,179,204,205,234,251]
const REED := Color("bd8e4d")
const RATTAN := Color("8c5c32")
const WOOD := Color("553422")
const SANDSTONE := Color("938164")
const MOSS := Color("54662e")
var trim := Joinery.new()
var windows: Dictionary = preload("town_windows.gd").new(3).windows
var blocks: Dictionary[Vector2i,Parts] = {}
var rng := RandomNumberGenerator.new()
var finials := {}

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or terrain.has_node("RuinsTown"):
		return
	var town := new()
	var baked: bool = level.reflected and terrain.basis.determinant()>0.0
	town._assemble(terrain.mesh.surface_get_arrays(0),baked)
	if town.blocks.is_empty():
		return
	var group := Node3D.new()
	group.name = "RuinsTown"
	if baked:
		group.scale.x = -1.0
	terrain.add_child(group)
	for batch: Parts in town.blocks.values():
		if batch.points.is_empty():
			continue
		for i in batch.tags.size():
			if batch.tags[i].x!=Joinery.TRIM.x:
				batch.tags[i] = Joinery.TRIM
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
	rng.seed = 280
	for first in range(0,points.size(),3):
		var tile := Vector2i(uv[first]*16)
		var id := tile.x+tile.y*16
		if id not in WALLS and id not in THATCH and id not in TEMPLE and id!=154:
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
		# A sloping river bank reuses the carved pillar texture.
		if id==234 and center.y< -25.0*Parts.SCALE.y:
			continue
		var sector := Vector2i(((Vector2(center.x,center.z)+Vector2(36,64))/130).floor())
		if not blocks.has(sector):
			blocks[sector] = Parts.new()
		trim.mesh = blocks[sector]
		if id in THATCH and n.y>0.3:
			_roof(id,[p,q,r],n)
		elif id in WALLS or id==154:
			_village(id,[p,q,r],[a,b,c],n)
		elif absf(n.y)<0.38:
			if id in [179,234]:
				_idol(p,q,r,a,b,c,n)
			_masonry(id,[p,q,r],[a,b,c],n)

# The ridge and eave triangles of a longhouse have opposite orientations.
# Run each course parallel to the level edge and continue it across the
# diagonal. The conical roofs taper to the same tied cap on all six sides.
func _roof(id: int, xyz: Array, n: Vector3) -> void:
	for i in 3:
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[(i+1)%3]
		var c: Vector3 = xyz[(i+2)%3]
		if absf(a.y-b.y)>0.55:
			continue
		var ridge := a.y>c.y
		var along := (b-a).normalized()
		var slope := n.cross(along)
		if slope.y>0:
			slope = -slope
		var color := REED if id!=153 else REED.darkened(0.14)
		var rows := 7 if id==107 else 5
		for j in range(1,rows):
			var t := float(j)/rows
			var start := c.lerp(a,t)
			var end := c.lerp(b,t)
			var lip := n*0.085
			_reeds(start-slope*0.20,end-slope*0.20,end+lip,start+lip,color.darkened(0.13))
			trim.mesh.face(start+lip,end+lip,end,start,WOOD)
		if ridge:
			# The two slopes share the same ridge, in opposite order.
			if a<b:
				trim._beam(a,b,0.34,RATTAN)
				for k in 6:
					var tie := a.lerp(b,(k+0.5)/6)
					trim.mesh.rod(tie-along*0.054,tie+along*0.054,0.225,WOOD,8)
			var near := a if a.distance_squared_to(c)<b.distance_squared_to(c) else b
			trim._beam(near,c,0.18,RATTAN)
		else:
			trim._beam(a,b,0.28,WOOD)
			_fringe(a,b,slope,n,color)
			if id!=107 and a.distance_to(b)<8.0:
				trim._beam(a,c,0.16,RATTAN)
				var key := Vector3i(c.round())
				if not finials.has(key):
					finials[key] = true
					trim.mesh.band(c,c+Vector3.UP*0.54,Vector3.UP,0.56,0.12,REED,10)
					trim.mesh.rod(c+Vector3.UP*0.30,c+Vector3.UP*0.42,0.32,WOOD,10)
		break

func _reeds(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var start := trim.mesh.points.size()
	trim.mesh.face(a,b,c,d,color)
	var axis := (b-a).normalized()
	var along := (d-a).normalized()
	var points := [a,b,c,d]
	for i in 4:
		var point: Vector3 = points[i]
		trim.mesh.tags[start+i] = Joinery.BUNDLE
		trim.mesh.uv[start+i] = Vector2(point.dot(along),point.dot(axis))

func _fringe(a: Vector3, b: Vector3, slope: Vector3, n: Vector3, color: Color) -> void:
	var count := ceili(a.distance_to(b)/0.31)
	var step := (b-a)/count
	for i in count:
		var p := a+step*i+n*0.095
		var fringe := slope*rng.randf_range(0.17,0.39)+Vector3.DOWN*rng.randf_range(0.04,0.16)
		var q := p+step
		var ink := color.darkened(rng.randf_range(0,0.26))
		_reeds(p-slope*0.34,q-slope*0.34,q+fringe-step*0.08,p+fringe+step*0.08,ink)

func _village(id: int, xyz: Array, st: Array, n: Vector3) -> void:
	if windows.has(id):
		_frames(id,xyz,st,n)
	for i in 3:
		var j := (i+1)%3
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[j]
		var delta: Vector2 = st[j]-st[i]
		if absf(delta.x)<1 and absf(delta.y)>51 and absf(a.y-b.y)>1.2:
			trim._beam(a,b,0.25,WOOD)
		elif absf(delta.y)<1 and absf(delta.x)>50:
			var top: bool = st[i].y<5
			if id in [167,180,154]:
				trim._beam(a,b,0.18 if top else 0.11,RATTAN)
				continue
			trim._beam(a,b,0.28 if top else 0.18,WOOD)
			if not top:
				continue
			if id==182:
				# The crossbar sits above the red entry, not over the door.
				var bar := n*0.13+Vector3.DOWN*0.89
				trim._beam(a+bar,b+bar,0.26,RATTAN)
				for t: float in [0.26,0.74]:
					var post := a.lerp(b,t)+bar
					trim._beam(post,post+Vector3.DOWN*2.9,0.21,WOOD)
			elif id==183:
				var band := n*0.09+Vector3.DOWN*0.88
				trim._beam(a+band,b+band,0.18,RATTAN)

# Use the same pane coordinates as the night projection. The projecting
# sills, woven wooden shutters and uprights all stay outside the glass.
func _frames(id: int, xyz: Array, st: Array, n: Vector3) -> void:
	var u: Vector2 = st[1]-st[0]
	var v: Vector2 = st[2]-st[0]
	var det := u.cross(v)
	var dx: Vector3 = ((xyz[1]-xyz[0])*v.y-(xyz[2]-xyz[0])*u.y)/det
	var dy: Vector3 = ((xyz[2]-xyz[0])*u.x-(xyz[1]-xyz[0])*v.x)/det
	var right := dx.normalized()
	for pane: Rect2i in windows[id]:
		var d: Vector2 = Rect2(pane).get_center()-st[0]
		var s := d.cross(v)/det
		var t := u.cross(d)/det
		if s< -0.0001 or t< -0.0001 or s+t>1.0001:
			continue
		var center: Vector3 = xyz[0]+dx*d.x+dy*d.y+n*0.092
		var key := Vector3i((center*5).round())
		if trim.panes.has(key):
			continue
		trim.panes[key] = true
		var x := dx*pane.size.x*0.5+right*0.11
		var y := dy*pane.size.y*0.5+dy.normalized()*0.10
		for side: float in [-1,1]:
			var edge := center+x*side
			trim._beam(edge-y,edge+y,0.155,RATTAN)
			var hinge := edge+right*side*0.13
			var tip := hinge+right*side*minf(0.60,x.length()*0.67)+n*0.12
			trim.mesh.face(hinge-y,tip-y,tip+y,hinge+y,WOOD)
			for j in 5:
				var row := y*((j-2.0)*0.41)
				var lip := y*0.15+n*0.075
				trim.mesh.face(hinge+row,tip+row,tip+row+lip,hinge+row+lip,RATTAN)
		x += right*0.13
		trim._beam(center-y-x,center-y+x,0.22,WOOD,0.16)
		var sill := center+y+n*0.08
		trim._beam(sill-x,sill+x,0.37,REED,0.16)

# Add coping only to the upper perimeter of a wall. The stone terraces
# themselves stay level beneath the stairs, rolling boulders and fire bowls.
func _masonry(id: int, xyz: Array, st: Array, n: Vector3) -> void:
	for i in 3:
		# Both corners of a leaning lintel can stand above the opposite
		# corner. Reject the diagonal shared by its two triangles.
		var delta: Vector2 = st[(i+1)%3]-st[i]
		if absf(delta.x)>2 and absf(delta.y)>2:
			continue
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[(i+1)%3]
		var c: Vector3 = xyz[(i+2)%3]
		if minf(a.y,b.y)<c.y+0.65 or absf((a-b).normalized().y)>0.32:
			continue
		var axis := (b-a).normalized()
		var up := n.cross(axis).normalized()
		if up.y<0:
			up = -up
		var height := (a-c).dot(up)
		if height<0.7:
			continue
		if id==205:
			_mouth((a+b)*0.5-up*height*0.5,(b-a)*0.5,up*height*0.5,n)
			continue
		# The gate passes directly under the camera. Recess its coping
		# into the lintel to keep the original clearance above the car.
		var lintel := id==150
		var ledge := n*0.03-up*0.38
		trim._beam(a+ledge,b+ledge,0.16 if lintel else 0.38,SANDSTONE.darkened(0.42),0.17)
		var count := maxi(2,roundi(a.distance_to(b)/1.62))
		var step := (b-a)/count
		for j in count:
			var start := a+step*j
			var lift := up*rng.randf_range(-0.15,-0.05)
			var lip := n*rng.randf_range(0.11,0.21)
			if lintel:
				lip *= 0.2
				lift -= up*0.08
			var tone := SANDSTONE.darkened(rng.randf_range(0.02,0.24))
			if rng.randf()<0.20:
				tone = tone.lerp(MOSS,0.63)
			var width := 0.27 if lintel else 0.74
			trim._beam(start+step*0.018+lift+lip,start+step*0.982+lift+lip,width,tone,0.45)
			if rng.randf()<0.19 and id!=204:
				var root := start+step*0.5+lift+lip+n*(width*0.5)
				_creeper(root,axis,up,n,minf(2.6,height*0.68))
		if id==204:
			_guardian((a+b)*0.5-up*height*0.5,(b-a)*0.5,up*height*0.5,n)
		break

# The gate pillars taper. Position each of their two inset stone eyes on
# its own triangle so the raised socket stays over the painted pupil.
func _idol(p: Vector3, q: Vector3, r: Vector3, a: Vector2, b: Vector2, c: Vector2, n: Vector3) -> void:
	var u := b-a
	var v := c-a
	var det := u.cross(v)
	var dx := ((q-p)*v.y-(r-p)*u.y)/det
	var dy := ((r-p)*u.x-(q-p)*v.x)/det
	var stone := Color("958363")
	for x: float in [19.0,43.0]:
		var d := Vector2(x,19.5)-a
		var s := d.cross(v)/det
		var t := u.cross(d)/det
		if s<0 or t<0 or s+t>1.0:
			continue
		var eye := p+dx*d.x+dy*d.y
		var lift := n*minf(dx.length()*1.7,0.25)
		var prev := dx*5.7
		for i in range(1,11):
			var angle := TAU*i/10
			var next := 5.7*(dx*cos(angle)+dy*sin(angle))
			var l := eye+prev+lift
			var h := eye+next+lift
			trim.mesh.face(eye+prev*1.35,eye+next*1.35,h,l,stone.darkened(0.20))
			trim.mesh.face(l,h,eye+next*0.66,eye+prev*0.66,stone)
			prev = next

# Raised brows and stepped ear ornaments frame the carved eyes of the two
# guardians. The opening underneath stays clear for the boulder throwers.
func _guardian(center: Vector3, x: Vector3, y: Vector3, n: Vector3) -> void:
	var ochre := Color("a48756")
	var jade := Color("317561")
	for side: float in [-1,1]:
		var inner := center+x*(side*0.08)+y*0.37+n*0.11
		var outer := center+x*(side*0.68)+y*0.62+n*0.11
		trim._beam(inner,outer,0.52,ochre)
		trim._beam(outer,outer-y*0.20,0.52,ochre)
		var ear := center+x*(side*0.85)+n*0.19
		trim._beam(ear-y*0.70,ear+y*0.70,0.86,SANDSTONE)
		for j in 3:
			var p := ear+y*((j-1)*0.46)+n*0.49
			trim.mesh.band(p,p+n*0.10,n,0.44,0.34,ochre,6)
			trim.mesh.band(p+n*0.10,p+n*0.10,n,0.34,0.0,jade,6)

func _mouth(center: Vector3, x: Vector3, y: Vector3, n: Vector3) -> void:
	for i in 18:
		var a := PI*(i+0.018)/18.0
		var b := PI*(i+0.982)/18.0
		var left := center+0.92*(cos(a)*x+sin(a)*y)
		var right := center+0.92*(cos(b)*x+sin(b)*y)
		var lift := n*rng.randf_range(0.16,0.32)
		trim._beam(left+lift,right+lift,0.83,SANDSTONE.darkened(rng.randf_range(0.05,0.26)))

# Short, irregular trails of heart-shaped leaves hang from damp joints.
func _creeper(p: Vector3, axis: Vector3, up: Vector3, n: Vector3, length: float) -> void:
	var count := rng.randi_range(3,7)
	var step := length/count
	for i in count:
		var next := p-up*step+axis*rng.randf_range(-0.13,0.13)
		var branch := axis*(0.05 if i%2 else -0.05)
		trim.mesh.face(p-branch,p+branch,next+branch,next-branch,MOSS.darkened(0.4))
		var leaf := branch*rng.randf_range(6,11)-up*0.31+n*0.17
		var ridge := p+leaf*0.45+n*0.09
		var width := n.cross(leaf)*0.40
		var green := MOSS.darkened(rng.randf_range(0,0.32))
		_leaf(p,ridge,p+leaf,width,green)
		p = next

# Give both halves the same phase and pin the stem. The ivy uses the same
# passing gust as the canopy but a much smaller weight at its free end.
func _leaf(p: Vector3, ridge: Vector3, tip: Vector3, width: Vector3, ink: Color) -> void:
	var tag := Vector2(3.0,-1.0-fposmod(p.x+p.z*0.67,TAU))
	const FLEX := [0.0,0.036,0.096,0.18]
	for side: float in [-1,1]:
		var start := trim.mesh.points.size()
		var shade := ink if side>0 else ink.darkened(0.25)
		trim.mesh.face(p,p+width*side*0.83,ridge+width*side,tip,shade)
		var uv := [Vector2(1,0),Vector2(1.13,side*0.78),Vector2(1.48,side),Vector2(2,0)]
		for i in 4:
			trim.mesh.tags[start+i] = tag
			trim.mesh.colors[start+i] = Color(shade,FLEX[i])
			trim.mesh.uv[start+i] = uv[i]
