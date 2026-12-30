extends RefCounted
## Orthographic sunlight baked at conversion. Trees use a crown proxy,
## the roofs and arches cast the actual silhouette of their triangles.
const M = preload("model.gd")
# Fit the west loop and the eastern farms without growing the 3072²
# pixel budget. Keep two shadow texels and one lamp texel per metre.
const W := 3584
const H := 2624
const ORIGIN := Vector2(880,1052)
const RAY := Vector2(.53,-.42)
var heights := PackedByteArray()
var lamps := {}
var illumination := Image.create_empty(W/2,H/2,false,Image.FORMAT_RGBA8)

static func _project(p: Vector3) -> Vector2:
	return (ORIGIN+Vector2(p.x,p.z)+RAY*(p.y/M.Y))*2

func bake(world: Node3D,trees: PackedVector3Array) -> ImageTexture:
	heights.resize(W*H)
	for part in world.find_children("*","MeshInstance3D",true,false):
		if part.name==&"Fireflies" or part.name.begins_with("Catenary"):
			continue
		var arrays: Array = part.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var ink: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
		# Project each vertical pane onto the pavement, in front of the
		# facade only. Triangle pairs share the same four vertices.
		for i in range(0,ids.size(),3):
			var first := ids[i]
			if tags[first].y==M.WINDOW and ids[i+1]==first+1:
				_window(points[first],points[first+1],points[first+2])
		for i in points.size():
			# One emitter per group of two metres. The buildings get a
			# warm reflected light, the paint shop uses cold neon.
			if ink[i].a<.4 or tags[i].y==M.WINDOW:
				var p := points[i]
				var key := Vector2i(roundi(p.x*.5),roundi(p.z*.5))
				var color := Color("ffb556") if tags[i].y==M.WINDOW else ink[i]
				if color.is_equal_approx(M.glow(M.SIGNAL_GREEN)):
					continue # Bake the smaller signal pools separately from the factory neon.
				if p.x<56 and p.z> -263 and p.z< -67:
					color = Color("82d9ff")
				elif p.z< -311 and p.z> -562 and p.x<150:
					color = Color("ff8422")
				elif p.z< -652 and p.x>398:
					color = Color("ff8c35")
				lamps[key] = color
		for i in range(0,ids.size(),3):
			var a := points[ids[i]]
			var b := points[ids[i+1]]
			var c := points[ids[i+2]]
			_raster(a,b,c)
	for p in trees:
		for j in 3:
			var y := 4+j*3
			var center := _project(Vector3(p.x,(p.y+y)*M.Y,p.z))
			var r := 6-j
			for i in range(-r,r+1):
				for k in range(-r,r+1):
					if i*i+k*k<=r*r:
						_stamp(roundi(center.x)+i,roundi(center.y)+k,p.y+y+.2)
	# Amber washes on the keep, runway lamps and blue light in the factory.
	for d in range(68,241,12):
		lamps[Vector2i(17,-d/2)] = Color("93deff")
	for i in 12:
		var theta := TAU*i/12
		lamps[Vector2i(248+8*cos(theta),-370+7*sin(theta))] = Color("ffb359")
	for p: Vector2i in lamps:
		var color: Color = lamps[p]
		var x := p.x*2+int(ORIGIN.x)
		var y := p.y*2+int(ORIGIN.y)
		var flood := p.x<75 and p.y< -155 and p.y> -281
		var span := 19 if flood else 10
		for j in range(-span,span+1):
			for i in range(-span,span+1):
				var r := i*i+j*j
				if r>=span*span or x+i<0 or y+j<0 or x+i>=W/2 or y+j>=H/2:
					continue
				var strength := (.84 if flood else .60)*pow(1-r/float(span*span),2.4)
				var tint := illumination.get_pixel(x+i,y+j)
				tint = Color(maxf(tint.r,color.r*strength),maxf(tint.g,color.g*strength),maxf(tint.b,color.b*strength))
				illumination.set_pixel(x+i,y+j,tint)
	for lens: Vector3 in world.get_meta("signal_lenses"):
		var center := ORIGIN+Vector2(lens.x,lens.z)
		for y in range(int(center.y)-5,int(center.y)+7):
			for x in range(int(center.x)-5,int(center.x)+7):
				var fade := 1.0-smoothstep(.35,5.5,center.distance_to(Vector2(x,y)))
				var light := illumination.get_pixel(x,y)
				illumination.set_pixel(x,y,light.lerp(M.SIGNAL_GREEN,.90*fade))
	return ImageTexture.create_from_image(Image.create_from_data(W,H,false,Image.FORMAT_R8,heights))

func _window(a: Vector3,b: Vector3,c: Vector3) -> void:
	var along := Vector2(b.x-a.x,b.z-a.z)
	if along.length_squared()<.001 or absf(c.y-b.y)<.01:
		return
	var center := ORIGIN+Vector2(a.x+c.x,a.z+c.z)*.5
	var side := along.normalized()
	var out := Vector2(-side.y,side.x)
	var radius := along.length()*.5
	for y in range(maxi(0,int(center.y)-9),mini(H/2,int(center.y)+10)):
		for x in range(maxi(0,int(center.x)-9),mini(W/2,int(center.x)+10)):
			var ray := Vector2(x,y)-center
			var depth := ray.dot(out)
			if depth<=0 or depth>=9:
				continue
			var width := radius+.28*depth
			var fade := 1.0-smoothstep(width*.5,width+.8,absf(ray.dot(side)))
			var strength := fade*(1.0-smoothstep(1.0,9.0,depth))
			var light := illumination.get_pixel(x,y)
			if strength>light.r:
				illumination.set_pixel(x,y,Color(strength,strength*.62,strength*.26))

func _stamp(x: int,z: int,y: float) -> void:
	if x>=0 and x<W and z>=0 and z<H:
		var j := z*W+x
		heights[j] = maxi(heights[j],clampi(roundi(y+8),1,255))

func _raster(a: Vector3,b: Vector3,c: Vector3) -> void:
	var p := _project(a)
	var q := _project(b)
	var r := _project(c)
	var m := q-p
	var n := r-p
	var area := m.cross(n)
	if absf(area)<.12:
		return
	var lo := p.min(q).min(r)
	var hi := p.max(q).max(r)
	for j in range(ceili(lo.y),floori(hi.y)+1):
		for i in range(ceili(lo.x),floori(hi.x)+1):
			var s := Vector2(i,j)-p
			var u := s.cross(n)/area
			var v := m.cross(s)/area
			if u>=0 and v>=0 and u+v<=1:
				_stamp(i,j,(a.y+u*(b.y-a.y)+v*(c.y-a.y))/M.Y)
