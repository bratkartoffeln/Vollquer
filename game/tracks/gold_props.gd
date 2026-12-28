extends RefCounted
## Gold Rush, Eigen. Build the hardware around the existing glass, lettering,
## transparent openings and track. Only the original surfaces receive contact.
const Parts = preload("traffic_mesh.gd")
const TIMBER := Color("875333")
const PINE := Color("bc8857")
const IRON := Color("383435")
const STEEL := Color("878684")
const BRASS := Color("ce9b50")
const STONE := Color("99877a")
const PANELS := [30,98,109,127,128,130,141,142,144,169,170,171,176,177]
var batches: Dictionary[Vector2i,Parts] = {}
var seen := {}
var masts := {}
var panels := {}
var mesh: Parts

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or terrain.has_node("GoldProps"):
		return
	var builder := new()
	var baked: bool = level.reflected and terrain.basis.determinant()>0
	var scale := Parts.SCALE
	if baked:
		scale.x = -1
	builder._read(terrain.mesh.surface_get_arrays(0),scale)
	var root := Node3D.new()
	root.name = "GoldProps"
	if baked:
		root.scale.x = -1
	terrain.add_child(root)
	for parts: Parts in builder.batches.values():
		if parts.points.is_empty():
			continue
		parts.tags.fill(Vector2(3,1))
		for i in parts.colors.size():
			var n := (parts.normals[i]/Parts.SCALE).normalized()
			parts.colors[i] = parts.colors[i].darkened(0.30*(1-absf(n.dot(Vector3(-0.45,0.84,-0.30)))))
		var item := MeshInstance3D.new()
		item.mesh = parts.build()
		item.material_override = level.paint
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var bounds := item.mesh.get_aabb().grow(0.5)
		bounds.position.y -= 32
		bounds.size.y += 64
		item.custom_aabb = bounds
		root.add_child(item)

func _batch(p: Vector3) -> void:
	var key := Vector2i(floori(p.x/64),floori(p.z/64))
	if not batches.has(key):
		batches[key] = Parts.new()
	mesh = batches[key]

func _read(arrays: Array, scale: Vector3) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in range(0,points.size(),3):
		var tile := Vector2i(uv[i]*16)
		var id := tile.y*16+tile.x
		if id not in PANELS and id not in [88,108,139,160]:
			continue
		var a := points[i]*scale
		var b := points[i+1]*scale
		var c := points[i+2]*scale
		var origin := Vector2(tile*64)
		var s := uv[i]*1024-origin
		var t := uv[i+1]*1024-origin
		var u := uv[i+2]*1024-origin
		if id==108:
			# One rib per pentagonal pane and one cap per common tip.
			_batch(c)
			_beam(a,c,0.027,IRON)
			if not seen.has(c):
				seen[c] = true
				_lamp(c,a.y-c.y)
		elif id==88:
			var top := a if s.y<5 else b
			if masts.has(top) or top.y-c.y<1:
				continue
			masts[top] = true
			_batch(top)
			var base := Vector3(top.x,c.y,top.z)
			_beam(base,top,0.088,IRON,6)
			_beam(base,base+Vector3.UP*0.57,0.22,IRON,6)
			mesh.rod(base+Vector3.UP*0.53,base+Vector3.UP*0.60,0.23,BRASS,6)
		elif id==139:
			# Pulley faces are fans, unlike the moving hangers on the same tile.
			if u.y<5 and s.y>55 and t.y>55 and not seen.has(c) and a.distance_to(b)>0.6:
				seen[c] = true
				_batch(c)
				_pulley(c,(a-c).cross(b-c).normalized(),c.distance_to(a))
		elif id==160:
			# The derrick base is 3.2 m wide. Water towers are wider than 4 m.
			if s.y<5 and t.y>55 and u.y>55 and b.distance_to(c)<4:
				_batch(a)
				_beam(a,b,0.15,TIMBER)
				for k in range(1,4):
					_beam(a.lerp(b,k*0.25),a.lerp(c,k*0.25),0.075,PINE)
		else:
			_panel(id,[a,b,c],[s,t,u])

# Join each pair along its full UV diagonal. This handles both triangle
# orders and ignores the duplicate reverse faces of signs and fencing.
func _panel(id: int, p: Array[Vector3], st: Array[Vector2]) -> void:
	var width := 16 if id==144 else 50
	var height := 18 if id==98 else 50
	for j in 3:
		var span := (st[j]-st[j-1]).abs()
		if span.x<width or span.y<height:
			continue
		var mid := (p[j]+p[j-1])*0.5
		if seen.has(mid):
			return
		var corners: Dictionary = panels.get(mid,{})
		for k in 3:
			var right := st[k].x>width*0.65
			var bottom := st[k].y>height*0.75
			corners[2*int(bottom)+int(right)] = p[k]
		if corners.size()<4:
			panels[mid] = corners
			return
		panels.erase(mid)
		seen[mid] = true
		# Diamond road signs use the other diagonal on the reverse.
		if id in [127,128,130]:
			var center := Vector3i(((corners[0]+corners[1]+corners[2]+corners[3])*25).round())
			if seen.has(center):
				return
			seen[center] = true
		_batch(mid)
		_fixture(id,corners[0],corners[1],corners[2],corners[3])
		return

# Open sections for beams that terminate inside other beams. No hidden caps.
func _beam(a: Vector3, b: Vector3, radius: float, ink: Color, sides := 4) -> void:
	mesh.band(a,b,(b-a).normalized(),radius,radius,ink,sides)

func _fixture(id: int, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	match id:
		98:
			# Follow the lean and grade of the original pickets.
			_beam(a,b,0.105,PINE)
			_beam(a.lerp(c,0.79),b.lerp(d,0.79),0.088,TIMBER)
			var n := ceili(a.distance_to(b)/3.2)
			for i in n+1:
				var top := a.lerp(b,float(i)/n)
				if seen.has(top):
					continue
				seen[top] = true
				mesh.rod(c.lerp(d,float(i)/n),top+Vector3.UP*0.16,0.15,TIMBER,4)
				_beam(top,top+Vector3.UP*0.05,0.17,IRON)
		30,141,142:
			# Half-buried sleepers and thin polished rail heads, flush at the crossing.
			var count := roundi(a.distance_to(b)/0.88)
			if id!=30:
				for i in count:
					var f := (i+0.5)/count
					var near := a.lerp(b,f)
					var far := c.lerp(d,f)
					mesh.rod(near.lerp(far,0.32),near.lerp(far,0.68),0.088,TIMBER,4)
			for side: float in [-1,1]:
				var p := (a+c)*0.5+Vector3.BACK*side*1.04
				var q := (b+d)*0.5+Vector3.BACK*side*1.04
				_beam(p,q,0.10,IRON)
				_beam(p+Vector3.UP*0.083,q+Vector3.UP*0.083,0.045,STEEL)
		169,170:
			var inset := 0.10 if id==169 else 0.055
			mesh.rod(a,b,0.29,PINE,5)
			for side: float in [inset,1-inset]:
				var top := a.lerp(b,side)
				var foot := c.lerp(d,side)
				mesh.rod(top,foot,0.33,TIMBER,6)
				mesh.rod(top.lerp(foot,0.05),top.lerp(foot,0.09),0.36,IRON,6)
				mesh.rod(top.lerp(foot,0.23),top.lerp((a+b)*0.5,0.38),0.19,PINE,5)
		176,177:
			# Opposite halves of a painted highway arch. The inner top corner
			# lies over the lane centre, the outer edge ends in the cliff.
			if id==176:
				_arch(b,a,d,c)
			else:
				_arch(a,b,c,d)
		144:
			# Visors project outwards from the sloping signal housing.
			# One casing tapers to a point, so use both horizontal edges.
			var across := (b-a+d-c).normalized()
			var front := across.cross(a+b-c-d).normalized()
			mesh.rod(a,b,0.054,BRASS,5)
			for row in 3:
				var mid := ((a+b)*0.5).lerp((c+d)*0.5,0.025+row*0.33)
				var edge := across*0.245
				mesh.face(mid-edge,mid+edge,mid+edge+front*0.21,mid-edge+front*0.21,IRON)
		171:
			mesh.rod(a,b,0.086,STEEL,6)
			mesh.rod(c,d,0.052,IRON,5)
		_:
			var radius := 0.11 if id==109 else 0.056
			for pair in [[a,b],[b,d],[d,c],[c,a]]:
				_beam(pair[0],pair[1],radius,IRON)

func _arch(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var axis := (b-a).normalized()
	for i in 8:
		var left := (i+0.03)*PI/16
		var right := (i+0.97)*PI/16
		var near := a.lerp(c,1-0.60*cos(left)).lerp(b.lerp(d,1-0.60*cos(left)),0.62*sin(left))
		var far := a.lerp(c,1-0.60*cos(right)).lerp(b.lerp(d,1-0.60*cos(right)),0.62*sin(right))
		var tint := STONE.darkened(0.07*(i%3))
		var u := (axis*sin(left)+Vector3.UP*cos(left))*0.55
		var v := (axis*sin(right)+Vector3.UP*cos(right))*0.55
		var lip := axis.cross(Vector3.UP)*0.24
		for side: float in [-1,1]:
			var p := near+lip*side
			var q := far+lip*side
			mesh.face(p,q,q+v,p+u,tint)
			mesh.face(near,near+u,p+u,p,tint.darkened(0.38))
		mesh.face(near+u-lip,near+u+lip,far+v+lip,far+v-lip,tint.lightened(0.11))

func _lamp(base: Vector3, height: float) -> void:
	var rim := base+Vector3.UP*height
	var crown := rim+Vector3.UP*0.25
	mesh.rod(base-Vector3.UP*0.09,base+Vector3.UP*0.12,0.14,BRASS,8)
	mesh.rod(rim-Vector3.UP*0.06,rim,0.42,IRON,10)
	mesh.band(rim,crown,Vector3.UP,0.43,0.076,STEEL,10)
	mesh.rod(crown,crown+Vector3.UP*0.13,0.079,BRASS,8)

func _pulley(center: Vector3, axis: Vector3, radius: float) -> void:
	var r := Vector3.UP*radius
	mesh.rod(center-axis*0.31,center+axis*0.31,0.18,BRASS,8)
	for i in 12:
		var next := r.rotated(axis,TAU/12)
		_beam(center+r,center+next,0.092,IRON)
		if i%2==0:
			_beam(center,center+r,0.075,STEEL)
		r = next
