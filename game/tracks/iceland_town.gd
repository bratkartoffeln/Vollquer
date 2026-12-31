extends RefCounted
## Cape Thor. Follow the original 20-row atlas for the turf houses,
## boathouses, harbour lights and cliff-top lookout.
const Joinery = preload("canada_props.gd")
const Parts = preload("traffic_mesh.gd")
const WALLS := [102,103,116,117,158,159,166,172,173,175,187,188,190,191,192]
const ROOFS := [156,157,174,193,194]
const LANTERN := 108
const WOOD := Color("59382b")
const BOARD := Color("b64c36")
const TRIM := Color("e6e1ce")
const IRON := Color("30383d")
const STEEL := Color("627785")
const BRASS := Color("b88a49")
const UP := Vector3.UP
var trim := Joinery.new()
var houses := preload("town_windows.gd").new(5)
var blocks: Dictionary[Vector2i,Parts] = {}
var rng := RandomNumberGenerator.new()
var chimneys: Array[Vector3] = []
var lanterns := {}
var posts := {}

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or terrain.has_node("IcelandTown"):
		return
	var town := new()
	var baked: bool = level.reflected and terrain.basis.determinant()>0.0
	town._assemble(terrain.mesh.surface_get_arrays(0),baked)
	if town.blocks.is_empty():
		return
	var group := Node3D.new()
	group.name = "IcelandTown"
	if baked:
		group.scale.x = -1.0
	terrain.add_child(group)
	var batches := town.blocks.values()
	for batch: Parts in batches:
		batch.tags.fill(Joinery.TRIM)
	if terrain.has_node("ParkedVehicles"):
		batches.append_array(preload("iceland_ships.gd").pack_ice())
	for batch: Parts in batches:
		if batch.points.is_empty():
			continue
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
	rng.seed = 282
	for first in range(0,points.size(),3):
		var tile := Vector2i(uv[first]*houses.atlas_size/64)
		var id := tile.x+tile.y*16
		if id not in WALLS and id not in ROOFS and id not in [LANTERN,109,180]:
			continue
		var corner := Vector2(tile*64)
		var a := uv[first]*houses.atlas_size-corner
		var b := uv[first+1]*houses.atlas_size-corner
		var c := uv[first+2]*houses.atlas_size-corner
		# Narrow seam patches have no area within the atlas.
		if absf((b-a).cross(c-a))<1.0:
			continue
		var p := points[first]*scale
		var q := points[first+1]*scale
		var r := points[first+2]*scale
		# Yellow corrugated metal also covers the short container sides.
		# Only the taller shed gables have structural braces.
		if id==102 and maxf(p.y,maxf(q.y,r.y))< -10.0*Parts.SCALE.y:
			continue
		var n := (q-p).cross(r-p).normalized()
		if n.is_zero_approx():
			continue
		var center := (p+q+r)/3
		var sector := Vector2i(((Vector2(center.x,center.z)+Vector2(30,52))/100).floor())
		if not blocks.has(sector):
			blocks[sector] = Parts.new()
		trim.mesh = blocks[sector]
		if id==LANTERN:
			_lantern([p,q,r])
		elif id==109:
			_post([p,q,r])
		elif id==180:
			_spire([p,q,r])
		elif id in ROOFS:
			if n.y>0.4:
				_roof(id,[p,q,r],n)
		elif absf(n.y)<0.42:
			_wall(id,[p,q,r],[a,b,c],n)

# The four glass triangles meet at a common lower tip. Add only a cage,
# leaving the original glass and the night light at that point uncovered.
func _lantern(xyz: Array) -> void:
	var i := 0
	for j in [1,2]:
		if xyz[j].y<xyz[i].y:
			i = j
	var tip: Vector3 = xyz[i]
	var a: Vector3 = xyz[(i+1)%3]
	var b: Vector3 = xyz[(i+2)%3]
	trim._beam(tip,a,0.058,IRON)
	trim._beam(a,b,0.085,IRON)
	if lanterns.has(tip):
		return
	lanterns[tip] = true
	var top := Vector3(tip.x,minf(a.y,b.y),tip.z)
	trim.mesh.band(tip-UP*0.14,tip+UP*0.13,UP,0.13,0.18,IRON,8)
	trim.mesh.band(tip+UP*0.13,tip+UP*0.18,UP,0.18,0.18,BRASS,8)
	trim.mesh.band(top,top+UP*0.08,UP,0.67,0.67,IRON,8)
	trim.mesh.band(top,top,UP,0,0.67,IRON,8)
	trim.mesh.band(top+UP*0.08,top+UP*0.67,UP,0.67,0.08,STEEL,8)
	trim.mesh.rod(top+UP*0.65,top+UP*0.80,0.08,BRASS,8)

func _post(xyz: Array) -> void:
	var top: Vector3 = xyz[0]
	var bottom := top.y
	for p: Vector3 in xyz:
		if p.y>top.y:
			top = p
		bottom = minf(bottom,p.y)
	# The freighter's rigging also uses the post material.
	if top.y-bottom>5 or posts.has(top):
		return
	posts[top] = true
	var foot := Vector3(top.x,bottom,top.z)
	trim.mesh.rod(foot,top,0.123,IRON,8)
	trim.mesh.rod(foot-UP*0.06,foot+UP*0.28,0.42,IRON,8)
	trim.mesh.band(foot+UP*0.28,foot+UP*0.68,UP,0.37,0.27,STEEL,8)
	trim.mesh.rod(foot+UP*0.68,foot+UP*0.77,0.29,BRASS,8)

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
		var edge := b-a
		var steel := id in [102,103,116,117,166,187]
		var ink := STEEL if steel else TRIM
		if absf(delta.x)<1 and absf(delta.y)>50 and absf(edge.normalized().y)>0.92:
			_joint(a,b,0.22,ink)
		elif absf(delta.y)<1 and absf(delta.x)>50:
			if st[i].y<5:
				_joint(a,b,0.28,ink,0.22)
			elif id in [166,187]:
				_gallery(a,b,n)
		elif id in [173,102,103] and absf(edge.y)>1.5 and absf(edge.normalized().y)<0.68:
			trim._beam(a+n*0.11,b+n*0.11,0.25,ink)
	if not houses.windows.has(id) and id!=116:
		return
	var u: Vector2 = st[1]-st[0]
	var v: Vector2 = st[2]-st[0]
	var det := u.cross(v)
	var dx: Vector3 = ((xyz[1]-xyz[0])*v.y-(xyz[2]-xyz[0])*u.y)/det
	var dy: Vector3 = ((xyz[2]-xyz[0])*u.x-(xyz[1]-xyz[0])*v.x)/det
	var right := dx.normalized()
	for pane: Rect2i in houses.windows.get(id,[Rect2i(18,9,28,53)]):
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
		var x := dx*pane.size.x*0.5+right*0.095
		var y := dy*pane.size.y*0.5+dy.normalized()*0.10
		var ink := IRON if id in [116,117] else TRIM
		for side: float in [-1,1]:
			var edge := center+x*side
			trim._beam(edge-y,edge+y,0.14,ink)
			if id==116:
				var guard := edge+y+n*0.37
				trim.mesh.rod(guard,guard+UP*1.1,0.14,IRON,8)
				trim.mesh.band(guard+UP*1.1,guard+UP*1.26,UP,0.14,0.14,BRASS,8)
				trim.mesh.band(guard+UP*1.26,guard+UP*1.26,UP,0.14,0,BRASS,8)
			if id in [159,175,190,191,192]:
				var hinge := edge+right*side*0.10
				var tip := hinge+right*side*minf(0.59,x.length()*0.82)+n*0.09
				var slat := BOARD if id in [190,192] else Color("285967")
				trim.mesh.face(hinge-y,tip-y,tip+y,hinge+y,slat)
				for k: float in [-0.62,0.62]:
					var row := y*k+n*0.035
					trim._beam(hinge+row,tip+row,0.072,slat.darkened(0.27))
		x += right*0.13
		var lintel := center-y
		if id in [116,117]:
			lintel += n*0.24
		trim._beam(lintel-x,lintel+x,0.74 if id in [116,117] else 0.22,ink,0.15)
		if id!=116:
			var sill := center+y+n*0.065
			trim._beam(sill-x,sill+x,0.32,ink,0.13)

func _gallery(a: Vector3, b: Vector3, n: Vector3) -> void:
	var axis := (b-a).normalized()
	var left := a-axis*0.64+n*0.88
	var right := b+axis*0.64+n*0.88
	var deck := n*0.44+UP*0.12
	trim._beam(left-deck,right-deck,1.08,WOOD,0.25)
	for k in 5:
		var p := left.lerp(right,k/5.0)
		trim._beam(p,p+UP*1.13,0.11,STEEL)
		if k%2:
			trim._beam(p-UP*0.17,p-n*0.97-UP*0.95,0.16,IRON)
	trim._beam(left+UP*0.59,right+UP*0.59,0.07,STEEL)
	trim._beam(left+UP*1.12,right+UP*1.12,0.13,TRIM)

func _spire(xyz: Array) -> void:
	for i in 3:
		var tip: Vector3 = xyz[i]
		var a: Vector3 = xyz[(i+1)%3]
		var b: Vector3 = xyz[(i+2)%3]
		if tip.y<=maxf(a.y,b.y):
			continue
		trim._beam(a,b,0.31,BOARD,0.24)
		trim._beam(a,tip,0.17,STEEL)
		trim._beam(tip,tip+UP*1.36,0.13,BRASS)

# A roof panel is split along its diagonal. The near-flat edge is
# either the ridge or the gutter, the far vertex lies on the other one.
func _roof(id: int, xyz: Array, n: Vector3) -> void:
	var grass := id in [156,157,174]
	for i in 3:
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[(i+1)%3]
		var c: Vector3 = xyz[(i+2)%3]
		if absf(a.y-b.y)>0.9 or absf(a.y-c.y)<1.5:
			continue
		var slope := n.cross((b-a).normalized())
		if slope.y>0:
			slope = -slope
		if a.y>c.y:
			_joint(a,b,0.42,Color("748339") if grass else STEEL,0.29)
			_chimney(a.lerp(b,0.30).lerp(c,0.18),grass)
		else:
			var fascia := slope*0.23-UP*0.09
			_joint(a+fascia,b+fascia,0.47,WOOD if grass else IRON,0.31)
			if grass:
				_turf(a,b,slope,n)
			else:
				var gutter := slope*0.48
				_joint(a+gutter,b+gutter,0.24,STEEL,0.21)
		if not grass:
			# The two half-seams meet at matching fractions on the diagonal.
			var far := a if a.distance_squared_to(c)>b.distance_squared_to(c) else b
			var near := b if far==a else a
			for j in range(1,12):
				var t := j/12.0
				trim._beam(far.lerp(near,t)+n*0.035,far.lerp(c,t)+n*0.035,0.072,STEEL)
		break

func _turf(a: Vector3, b: Vector3, slope: Vector3, n: Vector3) -> void:
	var lip := slope*0.19+n*0.13
	_joint(a+lip,b+lip,0.57,Color("657037"),0.22)
	var axis := (b-a).normalized()
	var count := ceili(a.distance_to(b)/1.50)
	for j in count:
		var end := a.lerp(b,(j+0.5)/count)-UP*0.26
		trim._beam(end-slope*0.24,end+slope*0.58,0.22,WOOD)
	# A broken silhouette at the sod edge. No additional alpha texture.
	for j in count*6:
		var root := a.lerp(b,rng.randf())+lip+slope*0.21
		var tip := root+UP*rng.randf_range(0.16,0.38)+slope*rng.randf_range(0.07,0.26)
		var leaf := axis*rng.randf_range(0.045,0.11)
		var ink := Color("9b9f4e").darkened(rng.randf()*0.40)
		trim.mesh.face(root-leaf,root+leaf,tip+leaf*0.1,tip-leaf*0.1,ink)

func _chimney(p: Vector3, grass: bool) -> void:
	for old in chimneys:
		if p.distance_squared_to(old)<169:
			return
	chimneys.append(p)
	if grass:
		trim.mesh.box(p+UP*0.45,Vector3(0.86,1.92,0.86),Color("765049"))
		trim.mesh.box(p+UP*1.38,Vector3(1.05,0.23,1.05),WOOD)
	trim.mesh.rod(p-UP*0.30,p+UP*1.84,0.32,STEEL)
	trim.mesh.rod(p+UP*1.84,p+UP*2.08,0.28,IRON)
	trim.mesh.band(p+UP*2.08,p+UP*2.33,UP,0.49,0.0,STEEL,10)
