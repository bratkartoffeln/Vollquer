extends RefCounted
## Snake Island, Eigen. Fit permanent hardware to the unbent CARIB mesh.
## Keep lettering, animated bulbs, beacons and collision on their original faces.
const Parts = preload("traffic_mesh.gd")
const Lights = preload("island_lights.gd")
const STEEL := Color("778996")
const IRON := Color("303d4a")
const BRASS := Color("c29757")
const ENAMEL := Color("e4dfcd")
const OXIDE := Color("983729")
const EDGE := Color("c55739")
const TEAK := Color("956139")

var batches: Dictionary[Vector2i,Parts] = {}
var mesh: Parts

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or terrain.has_node("IslandProps"):
		return
	var builder := new()
	var baked: bool = level.reflected and terrain.basis.determinant()>0
	var scale := Parts.SCALE
	if baked:
		scale.x = -1
	builder._read(terrain.mesh.surface_get_arrays(0),scale)
	var root := Node3D.new()
	root.name = "IslandProps"
	if baked:
		root.scale.x = -1
	terrain.add_child(root)
	for parts: Parts in builder.batches.values():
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

func _beam(a: Vector3, b: Vector3, r: float, ink: Color, sides := 6) -> void:
	mesh.band(a,b,(b-a).normalized(),r,r,ink,sides)

func _read(arrays: Array, scale: Vector3) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var globes := PackedVector3Array()
	var posts := PackedVector3Array()
	var piers := PackedVector3Array()
	var pad := false
	var cap := false
	for i in range(0,points.size(),3):
		var tile := Vector2i(uv[i]*16)
		var id := tile.y*16+tile.x
		if id not in [58,59,69,70,103,119,138,155,170,235,248]:
			continue
		var a := points[i]*scale
		var b := points[i+1]*scale
		var c := points[i+2]*scale
		match id:
			138:
				globes.append_array(PackedVector3Array([a,b,c]))
			170:
				# street_tip expects the unscaled vertical coordinate.
				posts.append_array(PackedVector3Array([a/Parts.SCALE,b/Parts.SCALE,c/Parts.SCALE]))
			119:
				piers.append_array(PackedVector3Array([a,b,c]))
			103:
				if not pad:
					_helipad()
					pad = true
			58:
				# Seven roof ribs converge above the revolving lens.
				if Vector2(c.x,c.z).distance_to(Vector2(202.90,-21.83))<0.2:
					_batch(c)
					_beam(a,b,0.095,IRON)
					_beam(a,c,0.052,STEEL)
					if not cap:
						mesh.band(c,c+Vector3.UP*0.36,Vector3.UP,0.42,0.12,IRON,10)
						mesh.rod(c+Vector3.UP*0.3,c+Vector3.UP*1.65,0.067,STEEL,8)
						cap = true
			59:
				# Only the first triangle of each double-sided gallery panel.
				if absf(a.y-b.y)<0.12 and c.y-b.y>2 and uv[i].x<uv[i+1].x:
					_gallery(a,b,c)
			69,70,155:
				_sign(id,[a,b,c],[uv[i],uv[i+1],uv[i+2]])
			248:
				# Ridge of the triangular crossbeam spanning each portal.
				if c.x-a.x>10 and absf(a.y-c.y)<0.1 and b.y<a.y-1:
					_portal(a,c)
			235:
				# The top of each suspension girder is a two-triangle strip.
				# Trace its long edges, omitting the shared diagonal.
				if minf(a.y,minf(b.y,c.y))>-22*scale.y and absf((b-a).cross(c-a).normalized().y)>0.5:
					var p := PackedVector3Array([a,b,c])
					for j in 3:
						var delta := (p[j]-p[j-1]).abs()
						if delta.z>6 and delta.x<0.7:
							_batch(p[j])
							_beam(p[j],p[j-1],0.095,EDGE)
	for bounds in Lights.globe_bounds(globes):
		_lantern(bounds.get_center(),bounds.size.y*0.5)
	for i in range(0,posts.size()-29,30):
		_street_post(posts.slice(i,i+30))
	for i in range(0,piers.size()-47,48):
		_boathouse(piers.slice(i,i+48))

func _sign(id: int, p: Array[Vector3], uv: Array[Vector2]) -> void:
	_batch(p[0])
	for j in 3:
		var span := (uv[j]-uv[j-1]).abs()*1024
		if span.x>50 and span.y>50:
			continue
		# Tiles 69 and 70 meet along the middle of the same blue board.
		if span.y>50 and ((id==69 and uv[j].x*16>5.5) or (id==70 and uv[j].x*16<6.5)):
			continue
		mesh.rod(p[j],p[j-1],0.075 if id==155 else 0.11,STEEL,6)
		if span.y>50 and id!=155:
			var base := p[j] if p[j].y<p[j-1].y else p[j-1]
			_beam(base,base+Vector3.DOWN*6.28,0.22,IRON,8)
			for k in 3:
				var collar := base+Vector3.DOWN*(0.25+k*2.7)
				mesh.rod(collar,collar+Vector3.UP*0.16,0.245,STEEL,8)

func _gallery(a: Vector3, b: Vector3, c: Vector3) -> void:
	_batch(a)
	_beam(a,b,0.19,IRON,8)
	_beam(a+Vector3.DOWN*0.24,b+Vector3.DOWN*0.24,0.11,ENAMEL,8)
	_beam(b,c,0.085,IRON,8)
	_beam(a.lerp(b,0.5),a.lerp(b,0.5)+(c-b)*0.37,0.047,IRON)
	_beam(a+(c-b)*0.37,b.lerp(c,0.37),0.065,STEEL)
	mesh.rod(b,b.lerp(c,0.1),0.14,BRASS,8)

func _helipad() -> void:
	# Same tile extents and registration as the two flashing groups.
	var center := Vector3(188.9775,-23.1,-157.32)*Parts.SCALE
	_batch(center)
	for point in Lights.pad_points():
		var p := point*Parts.SCALE
		mesh.band(p,p+Vector3.UP*0.09,Vector3.UP,0.24,0.17,IRON,10)
		mesh.band(p+Vector3.UP*0.09,p+Vector3.UP*0.19,Vector3.UP,0.17,0.10,Color("be3022"),10)
		mesh.band(p+Vector3.UP*0.19,p+Vector3.UP*0.22,Vector3.UP,0.10,0,Color("f46945"),10)
	for side: float in [-1,1]:
		mesh.box(center+Vector3(4.32*side,0,0),Vector3(0.12,0.16,9.78),STEEL)
		mesh.box(center+Vector3(0,0,4.84*side),Vector3(8.67,0.16,0.12),STEEL)
		for k in 9:
			mesh.box(center+Vector3(4.32*side,0.08,k-4),Vector3(0.13,0.035,0.47),ENAMEL)

func _portal(left: Vector3, right: Vector3) -> void:
	_batch(left)
	_beam(left,right,0.18,OXIDE,8)
	for side: float in [-1,1]:
		var base := Vector3(0,-1.62,0.6*side)
		_beam(left+base,right+base,0.15,IRON,8)
		for k in 8:
			var p := left.lerp(right,k/8.0)
			var q := left.lerp(right,(k+1)/8.0)
			if k%2==0:
				_beam(p,q+base,0.078,EDGE)
			else:
				_beam(p+base,q,0.078,EDGE)
		var top := (left if side<0 else right)+Vector3(side*0.68,4.50,0)
		mesh.box(top,Vector3(1.63,0.28,2.52),OXIDE)
		mesh.box(top+Vector3.UP*0.19,Vector3(1.34,0.12,2.2),STEEL)
		for k in 5:
			var strap := top+Vector3.DOWN*(6.15+k*3.46)
			mesh.box(strap,Vector3(1.60,0.26,2.56),OXIDE)
			for z: float in [-1.0,1.0]:
				var bolt := strap+Vector3(0.53*side,0,z*1.26)
				mesh.rod(bolt,bolt+Vector3.BACK*z*0.1,0.10,STEEL,6)
		for z: float in [-1.0,1.0]:
			var p := top+Vector3(side*0.68,-6.15,z*1.13)
			_beam(p,p+Vector3.DOWN*14.1,0.11,EDGE)

func _lantern(p: Vector3, radius: float) -> void:
	_batch(p)
	var top := p+Vector3.UP*radius
	var base := p+Vector3.DOWN*radius
	mesh.band(top-Vector3.UP*0.26,top+Vector3.UP*0.1,Vector3.UP,0.51,0.1,IRON,10)
	mesh.rod(top,top+Vector3.UP*0.26,0.12,BRASS,8)
	mesh.band(base,base+Vector3.UP*0.2,Vector3.UP,0.09,0.27,IRON,10)
	for k in 4:
		var offset := Vector3.RIGHT.rotated(Vector3.UP,k*PI*0.5)
		_beam(base+Vector3.UP*0.2+offset*0.24,top-Vector3.UP*0.25+offset*0.43,0.033,STEEL,4)

func _street_post(points: PackedVector3Array) -> void:
	# Fit the reflector above the live lamp, leaving it exposed.
	var lamp := Lights.street_tip(points)*Parts.SCALE
	if not lamp.is_finite():
		return
	var low := points[0]
	for p in points:
		if p.y<low.y:
			low = p
	var feet := PackedVector3Array()
	for p in points:
		if p.y-low.y<0.11 and not feet.has(p):
			feet.append(p)
	var base := Vector3.ZERO
	for p in feet:
		base += p
	base = base*Parts.SCALE/feet.size()
	_batch(base)
	var elbow := Vector3(base.x,lamp.y+0.12,base.z)
	mesh.band(base-Vector3.UP*0.12,base+Vector3.UP*0.72,Vector3.UP,0.43,0.31,IRON,10)
	mesh.band(base+Vector3.UP*0.72,base+Vector3.UP*0.85,Vector3.UP,0.31,0.21,STEEL,10)
	_beam(base+Vector3.UP*0.8,elbow,0.205,STEEL,8)
	_beam(elbow+Vector3.DOWN*1.25,elbow.lerp(lamp,0.63)+Vector3.UP*0.13,0.09,IRON)
	mesh.rod(elbow,elbow+Vector3.UP*0.33,0.27,IRON,8)
	mesh.band(lamp+Vector3.UP*0.07,lamp+Vector3.UP*0.37,Vector3.UP,0.55,0.21,IRON,10)
	mesh.band(lamp+Vector3.UP*0.07,lamp+Vector3.UP*0.14,Vector3.UP,0.55,0.25,ENAMEL,10)
	mesh.rod(lamp+Vector3.UP*0.36,lamp+Vector3.UP*0.43,0.21,BRASS,8)

func _boathouse(points: PackedVector3Array) -> void:
	# Each over-water shelter has four open timber piles. Add shoes, knee
	# braces and a short landing on the seaward side, away from the track.
	var corners := PackedVector3Array()
	for i in range(0,48,12):
		var bounds := AABB(points[i],Vector3.ZERO)
		for j in 12:
			bounds = bounds.expand(points[i+j])
		var top := bounds.get_center()+Vector3.UP*bounds.size.y*0.5
		var base := top-Vector3.UP*bounds.size.y
		corners.append(top)
		_batch(top)
		_beam(base,top,0.25,TEAK,8)
		mesh.rod(base,base+Vector3.UP*0.5,0.29,IRON,8)
		mesh.rod(top-Vector3.UP*0.57,top-Vector3.UP*0.39,0.28,BRASS,8)
	for i in 4:
		var a := corners[i]
		var b := corners[i-1]
		_beam(a,b,0.21,TEAK,6)
		_beam(a+Vector3.DOWN*1.4,a.lerp(b,0.26),0.14,TEAK)
		_beam(b+Vector3.DOWN*1.4,b.lerp(a,0.26),0.14,TEAK)
	var quay := (corners[2]+corners[3])*0.5+Vector3(0,-4.28,-0.65)
	for k in 5:
		mesh.box(quay+Vector3(0,0,(k-2)*0.34),Vector3(5.78,0.22,0.32),TEAK.lightened(0.04*(k%3)))
	for x: float in [-2.4,2.4]:
		var post := quay+Vector3(x,0,-0.56)
		mesh.rod(post+Vector3.DOWN*3.6,post+Vector3.UP*0.68,0.22,IRON,8)
		mesh.rod(post+Vector3.UP*0.61,post+Vector3.UP*0.74,0.27,ENAMEL,8)
