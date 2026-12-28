extends RefCounted
## Model the Canadian farm scenery on the existing atlas faces. Distances
## below are metres. The new mesh inherits the original terrain projection,
## lighting and reflection and never participates in road contact queries.
const Parts = preload("traffic_mesh.gd")
const WINDOWS = preload("house_lights.gd").WINDOWS
const DRY_WOOD := Color(0.48,0.30,0.16)
const DARK_WOOD := Color(0.26,0.14,0.08)
const IVORY := Color(0.88,0.78,0.59)
const STEEL := Color(0.38,0.40,0.40)
const IRON := Color(0.15,0.14,0.14)
const BUNDLE := Vector2(3.0,2.0)
const TRIM := Vector2(3.0,1.0)
const ROOFS := [133,134,135,148,149,163]
const FACADES := [93,94,95,108,109,110,111,125,126,128,130,131,147,150,151,153,154,155,160,161,162,168,169,177,178,179]
var mesh := Parts.new()
var beams := {}
var panes := {}

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if terrain == null or terrain.mesh == null or terrain.has_node("CanadianDetails"):
		return
	var arrays := terrain.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var baked: bool = level.reflected and terrain.basis.determinant()>0.0
	var builder := new()
	builder._assemble(points,uv,baked)
	var batch: Parts = builder.mesh
	if batch.points.is_empty():
		return
	for i in batch.tags.size():
		if batch.tags[i] != BUNDLE:
			batch.tags[i] = TRIM
	var detail := MeshInstance3D.new()
	detail.name = "CanadianDetails"
	detail.mesh = batch.build()
	detail.material_override = level.paint
	detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	detail.extra_cull_margin = 28.0
	if baked:
		detail.scale.x = -1.0
	terrain.add_child(detail)

func _assemble(points: PackedVector3Array, uv: PackedVector2Array, baked: bool) -> void:
	var scale := Parts.SCALE
	if baked:
		scale.x = -1.0
	for i in range(0,points.size(),3):
		var tile := Vector2i(uv[i]*16.0)
		var id := tile.x+tile.y*16
		var p := points[i]*scale
		var q := points[i+1]*scale
		var r := points[i+2]*scale
		var normal := (q-p).cross(r-p).normalized()
		if normal.length_squared()<0.5:
			continue
		var a := uv[i]*1024.0-Vector2(tile*64)
		var b := uv[i+1]*1024.0-Vector2(tile*64)
		var c := uv[i+2]*1024.0-Vector2(tile*64)
		if id in FACADES and absf(normal.y)<0.3:
			_facade(id,p,q,r,a,b,c,normal)
		elif id in ROOFS and absf(normal.y)>0.55:
			_roof(id,p,q,r,a,b,c)
		elif id == 101 and a.x<c.x and b.y>a.y+45 and absf(normal.y)<0.3:
			_crossing(p,q,r,normal)
		elif id in [105,106,186]:
			_sign(id,p,q,r,a,b,c)
		elif id == 88 and a.y<3 and b.y<20 and c.y>10 and absf(p.y-q.y)<0.02:
			# Chevron sign posts are one sided. The wider legs beneath
			# the moose billboard have a second face with reversed winding.
			var width := p.distance_to(q)
			if width>0.7 or (width>0.5 and p.z<q.z):
				continue
			var top := (p+q)*0.5
			mesh.rod(top,top+Vector3.DOWN*(top.y-r.y),width*0.52,DRY_WOOD,8)
		elif id == 229 and absf(normal.y)<0.65:
			# Only the exposed top edge of each straw wall occurs once.
			if a.y>8 and b.y>8:
				_hay(p,q,normal,r.y)
			elif b.y>8 and c.y>8:
				_hay(q,r,normal,p.y)
			elif c.y>8 and a.y>8:
				_hay(r,p,normal,q.y)

# A single piece for each shared ridge or corner post, even where
# neighbouring facade textures meet on different triangles.
func _beam(a: Vector3, b: Vector3, width: float, ink: Color, depth := 0.0) -> void:
	var key := Vector3i(((a+b)*10.0).round())
	if beams.has(key) or a.distance_squared_to(b)<0.001:
		return
	beams[key] = true
	var tangent := (b-a).normalized()
	var u := tangent.cross(Vector3.UP if absf(tangent.y)<0.95 else Vector3.RIGHT).normalized()*width*0.5
	var v := tangent.cross(u.normalized())*(depth if depth>0.0 else width)*0.5
	mesh.face(a-u-v,b-u-v,b+u-v,a+u-v,ink.darkened(0.27))
	mesh.face(a+u-v,b+u-v,b+u+v,a+u+v,ink.darkened(0.08))
	mesh.face(a+u+v,b+u+v,b-u+v,a-u+v,ink.lightened(0.09))
	mesh.face(a-u+v,b-u+v,b-u-v,a-u-v,ink)
	for end: Vector3 in [a,b]:
		mesh.face(end-u-v,end+u-v,end+u+v,end-u+v,ink.darkened(0.18))

func _facade(id: int, p: Vector3, q: Vector3, r: Vector3, a: Vector2, b: Vector2, c: Vector2, normal: Vector3) -> void:
	var white := id in [128,130,147,150,151,160]
	var ink := DARK_WOOD if white else DRY_WOOD
	var xyz := [p,q,r]
	var st := [a,b,c]
	for i in 3:
		var j := (i+1)%3
		var delta: Vector2 = st[j]-st[i]
		var edge: Vector3 = xyz[j]-xyz[i]
		if absf(delta.x)<0.5 and absf(delta.y)>51 and absf(edge.normalized().y)>0.94:
			_beam(xyz[i],xyz[j],0.25,ink)
		elif absf(delta.y)<0.5 and absf(delta.x)>52 and absf(edge.y)<0.35 and st[i].y<4:
			_beam(xyz[i],xyz[j],0.30,ink,0.20)
	if not WINDOWS.has(id):
		return
	# Match the same glass rectangles as house_lights. Keep frame rails
	# completely outside the panes so the original night masks still work.
	var du := b-a
	var dv := c-a
	var det := du.cross(dv)
	if absf(det)<0.001:
		return
	var right := ((q-p)*dv.y-(r-p)*du.y)/det
	var down := ((r-p)*du.x-(q-p)*dv.x)/det
	for rect: Rect2i in WINDOWS[id]:
		var delta := Rect2(rect).get_center()-a
		var u := delta.cross(dv)/det
		var v := du.cross(delta)/det
		if u< -0.0001 or v< -0.0001 or u+v>1.0001:
			continue
		var center := p+right*delta.x+down*delta.y+normal*0.105
		var key := Vector3i((center*5.0).round())
		if panes.has(key):
			continue
		panes[key] = true
		var x := right*(rect.size.x*0.5+0.55)+right.normalized()*0.06
		var y := down*(rect.size.y*0.5+0.55)+down.normalized()*0.06
		var trim := Color(0.49,0.19,0.10) if white else IVORY
		for side: float in [-1.0,1.0]:
			_beam(center+x*side-y,center+x*side+y,0.13,trim)
		x += x.normalized()*0.14
		_beam(center-y-x,center-y+x,0.22,trim,0.15)
		var sill := center+y+normal*0.06
		_beam(sill-x,sill+x,0.37,trim,0.16)

func _roof(id: int, p: Vector3, q: Vector3, r: Vector3, a: Vector2, b: Vector2, c: Vector2) -> void:
	var xyz := [p,q,r]
	var st := [a,b,c]
	var tin := id == 148 or id == 149
	var ink := Color(0.35,0.27,0.21) if tin else DARK_WOOD
	for i in 3:
		var j := (i+1)%3
		var delta: Vector2 = st[j]-st[i]
		var start: Vector3 = xyz[i]
		var end: Vector3 = xyz[j]
		if absf(delta.y)<0.5 and absf(delta.x)>50:
			if st[i].y<4:
				_beam(start,end,0.44,ink.lightened(0.10),0.29)
			else:
				_beam(start,end,0.33,ink,0.30)
				mesh.rod(start+Vector3.UP*0.15,end+Vector3.UP*0.15,0.065,STEEL,6)
		elif absf(delta.x)<0.5 and absf(delta.y)>50:
			_beam(start,end,0.23,ink,0.27)
	# Follow the pitch across the diagonal of each roof half.
	var raised := Vector3.UP*0.035
	var n := 8 if tin else 4
	for k in range(1,n):
		var u := lerpf(2.0,62.0,float(k)/n)
		var cut := PackedVector3Array()
		for i in 3:
			var j := (i+1)%3
			if (st[i].x<u)!=(st[j].x<u):
				cut.append(xyz[i].lerp(xyz[j],inverse_lerp(st[i].x,st[j].x,u))+raised)
		if cut.size()==2:
			_beam(cut[0],cut[1],0.075 if tin else 0.115,ink.lightened(0.08))

func _sign(id: int, p: Vector3, q: Vector3, r: Vector3, a: Vector2, b: Vector2, c: Vector2) -> void:
	var xyz := [p,q,r]
	var st := [a,b,c]
	for i in 3:
		var j := (i+1)%3
		var delta: Vector2 = st[j]-st[i]
		var start: Vector3 = xyz[i]
		var end: Vector3 = xyz[j]
		if id == 105:
			# The two halves of the chequered cloth have their outside
			# edge at x=62. Secure only the uprights, keeping its sag.
			if st[i].x>60 and st[j].x>60:
				for t: float in [0.07,0.90]:
					var clamp_center := start.lerp(end,t)
					mesh.rod(clamp_center+Vector3.DOWN*0.075,clamp_center+Vector3.UP*0.075,0.33,IRON)
		elif absf(delta.y)<1.0:
			if id == 186:
				_beam(start,end,0.36,DARK_WOOD,0.18)
			else:
				_beam(start,end,0.18,STEEL,0.11)
		elif absf(delta.x)<1.0:
			if id == 186:
				_beam(start,end,0.36,DARK_WOOD)
				continue
			_beam(start,end,0.18,STEEL,0.10)
			for t: float in [0.07,0.93]:
				var bolt := start.lerp(end,t)
				mesh.box(bolt,Vector3(0.21,0.12,0.21),IRON)

func _crossing(a: Vector3, tip: Vector3, b: Vector3, normal: Vector3) -> void:
	for end: Vector3 in [a,b]:
		mesh.rod(end,tip,0.067,STEEL,8)
	mesh.rod(a,b,0.067,STEEL,8)
	for t: float in [0.33,0.67]:
		var lamp := tip.lerp(a.lerp(b,t),0.78)
		for side: float in [-1.0,1.0]:
			var axis := normal*side
			var rim := lamp+axis*0.19
			mesh.band(lamp,rim,axis,0.34,0.325,IRON,12)
			mesh.band(rim,rim,axis,0.325,0.29,STEEL,12)

func _hay(a: Vector3, b: Vector3, normal: Vector3, bottom: float) -> void:
	var outward := Vector3(normal.x,0,normal.z).normalized()
	# The bank on the far side of the road slopes back into the field.
	# Move the lower courses forward to match that face at every height.
	var slope := normal.y/normal.dot(outward)
	var length := a.distance_to(b)
	var count := maxi(1,roundi(length/2.95))
	var height := clampf((a.y+b.y)*0.5-bottom,1.45,2.45)
	for tier in 2:
		var offset := 0.5*tier
		for i in count+tier:
			var start := a.lerp(b,maxf(i-offset,0.0)/count)
			var end := a.lerp(b,minf(i+1-offset,count)/count)
			var shade := sin(start.x*9.7+start.z*6.7+tier*2.0)
			var color := Color(0.85,0.62,0.21).lerp(Color(1.0,0.81,0.34),0.48+shade*0.35)
			var rise := 0.15+0.055*shade
			var h := height*0.5
			var shift := Vector3.UP*(rise-(1-tier)*h)
			shift -= outward*shift.y*slope
			_bale(start+shift,end+shift,outward,h,tier,color,slope)

# Bevelled bundles follow each individual verge. Their backs disappear
# into the field. Narrow bindings wrap continuously over the shoulders.
func _bale(a: Vector3, b: Vector3, front: Vector3, h: float, tier: int, ink: Color, slope: float) -> void:
	var across := (b-a).normalized()
	var width := a.distance_to(b)
	var profile := [Vector2(0.04,-h),Vector2(0.14,0.11-h),Vector2(0.13,-0.13),
			Vector2(0.02,-0.03),Vector2(-0.15,0),Vector2(-1.38,0),Vector2(-1.54,-0.18)]
	var shades := [0.52,0.81,0.95,1.03,1.0,0.76]
	var edges := [0.012,0.125,width-0.125,width-0.012]
	var end_tint := [0.48,1.0,1.0,0.48]
	var last := PackedVector3Array()
	# Above 1.0 the clamped Canadian window mask is empty. Never sample
	# glass by accident while using these UVs for the procedural fibres.
	var distance := 2.0
	for i in (profile.size() if tier==1 else 4):
		var p: Vector2 = profile[i]
		var row := PackedVector3Array()
		for j in 4:
			var radius := 0.078 if j==0 or j==3 else 0.0
			row.append(a+across*float(edges[j])+front*(p.x-radius-p.y*slope)+Vector3.UP*(p.y-radius))
		if i>0:
			var ds := p.distance_to(profile[i-1])
			for j in 3:
				var tint := ink*float(shades[i-1])
				var left := tint*float(end_tint[j])
				var right := tint*float(end_tint[j+1])
				var n := (row[j]-last[j]).cross(across).normalized()
				mesh._quad(mesh.points.size())
				mesh._point(last[j],n,left,Vector2(edges[j],distance),BUNDLE)
				mesh._point(last[j+1],n,right,Vector2(edges[j+1],distance),BUNDLE)
				mesh._point(row[j+1],n,right,Vector2(edges[j+1],distance+ds),BUNDLE)
				mesh._point(row[j],n,left,Vector2(edges[j],distance+ds),BUNDLE)
			for f: float in [0.23,0.77]:
				var pull := (front+Vector3.UP)*0.012
				var x := last[1].lerp(last[2],f)+pull
				var y := row[1].lerp(row[2],f)+pull
				var cord := across*0.024
				mesh.face(x-cord,x+cord,y+cord,y-cord,Color(0.37,0.23,0.10))
			distance += ds
		last = row
	if tier==1:
		# Frayed stems in silhouette. Stable variations across restarts
		# and mirrored races, independent of the simulation's RNG.
		for i in 12:
			var wave := sin(a.x*4.1+a.z*3.8+i*12.01)
			var root := a.lerp(b,(i+0.5)/12.0)-front*(0.14+wave*0.12)-Vector3.UP*0.05
			var tip := root+across*(0.16+wave*0.15)+Vector3.UP*(0.13+wave*0.07)
			var side := (across-front)*0.019
			mesh.face(root-side,root+side,tip+side*0.2,tip-side*0.2,ink.lightened(0.23))
