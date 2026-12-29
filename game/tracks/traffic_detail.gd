extends RefCounted
## Eigen only. Imported faces still define all collision tests, lights,
## trajectories and pivots. Never edit a shared PackedScene mesh.
const Parts = preload("traffic_mesh.gd")
const Finish = Parts.Finish
const Road = preload("traffic_road.gd")
const Harbour = preload("traffic_harbour.gd")
const Moving = preload("moving.gd")
const STEEL := Parts.STEEL
const CHROME := Parts.CHROME
const BLACK := Parts.BLACK

static func _tile(uv: Vector2) -> int:
	return floori(uv.x*16)+16*floori(uv.y*16)

static func _finish(course: int, count: int, id: int, tile: int) -> int:
	match course:
		0:
			if count==118 and tile==74:
				return Finish.TRACTOR # tractor cab
			if count==99 and id in [17,18,19,20]:
				return Finish.GLASS
		1:
			if count==42 and tile in [17,19,164,150]:
				return Finish.TRAILER
			if count==42 and id in [28,29,32,33,36,37]:
				return Finish.WINDOWS
			if count==56:
				return Finish.GOLD if tile==152 else Finish.METAL
		2:
			if tile==156:
				return Finish.RUBBER
			if tile in [158,173,172]:
				return Finish.WINDOWS
		4:
			if tile==122:
				return Finish.GONDOLA
		6:
			if count==190:
				if tile in [79,92]:
					return Finish.SIDE_GLASS # cockpit
				if tile in [176,163,122]:
					return Finish.PASSENGER
			elif tile in [72,73,74,91,151]:
				return Finish.PASSENGER # lit passenger windows
			elif tile==75:
				return Finish.SIDE_GLASS
	return Finish.PAINT

static func actor(item: Moving, course: int, paint: ShaderMaterial) -> void:
	if not item.get_child_count() or item.kind not in [200,300]:
		return
	var model := item.get_child(0) as MeshInstance3D
	if not model or not model.mesh:
		return
	var original := model.mesh
	var count: int = original.surface_get_array_len(0)/3
	var road := (course==0 and count in [118,99,84,60]) or (course==1 and count in [42,56])
	var train := course==6 and item.kind==200 and count in [12,14,20]
	var plane := course==6 and item.kind==300 and count==190
	var craft := course==2 and item.kind==300 and count==74
	var cabin := course==4 and item.kind==200 and count==36
	if not (road or train or plane or craft or cabin):
		return
	var data := original.surface_get_arrays(0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var bounds := original.get_aabb()
	bounds = AABB(bounds.position*Parts.SCALE,bounds.size*Parts.SCALE)
	var mesh := Parts.new()
	var omit := PackedInt32Array()
	if plane:
		_aircraft(mesh)
	elif craft:
		_hover_run(item)
		_hovercraft(mesh,points,coords)
	elif cabin:
		_gondola(mesh,points)
		_haul_rope(item,paint)
	else:
		mesh.rolling = true
		# Integrate the local POS displacement once. Both cameras and a
		# replay seek then evaluate exactly the same wheel angle.
		item.wheel_path.resize(item.route.size())
		for j in range(1,item.route.size()):
			var basis := item.route_pose(j-0.5).basis
			var delta := basis.inverse()*((item.route[j]-item.route[j-1])*Parts.SCALE)
			item.wheel_path[j] = item.wheel_path[j-1]+Vector2(delta.x,delta.z)
		omit = Road.detail(mesh,course,count,bounds)
	if course==1 and count==56:
		for i in range(24*3,30*3,6):
			mesh.gold(points[i],points[i+1],points[i+2],points[i+5],coords[i])
	var ids: PackedInt32Array
	if data[Mesh.ARRAY_INDEX]!=null:
		ids = data[Mesh.ARRAY_INDEX]
	else:
		ids = PackedInt32Array(range(points.size()))
	var selected := PackedInt32Array()
	var finish := {}
	for j in range(0,ids.size(),3):
		var id := ids[j]/3
		var tile := _tile(coords[ids[j]])
		if id in omit or (craft and tile in [40,27,65,24]):
			continue
		if cabin and id>=10 and id not in [32,33]:
			continue
		# Flat wheels, struts, contact plates and pentagonal engines.
		if plane and (id<25 or (id>=58 and id<=77) or tile in [199,164]):
			continue
		selected.append_array(ids.slice(j,j+3))
		finish[id] = _finish(course,count,id,tile)
	mesh.panels(points,coords,selected,finish,craft)
	var result := mesh.build()
	result.surface_set_material(0,paint)
	# Retain the original shade pass, except for the two fan discs and
	# their painted supports, which the new physical fan replaces.
	if original.get_surface_count()>1 and not craft:
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,original.surface_get_arrays(1))
		result.surface_set_material(1,original.surface_get_material(1))
	model.mesh = result

# The sea rises into a screen at both ends of the channel. Hide the
# turnaround behind it, without letting the bows emerge past its far edge.
# Only stretch the open water outside the bridge and ford (z = 20..230).
static func _hover_run(item: Moving) -> void:
	var route := item.route
	for i in route.size():
		var start := route[i]
		var end := route[i-1]
		if start.z<280 or end.z> -40:
			continue
		# Each pair's leading boat has its pivot farther aft. Leave
		# room for the second boat under the same narrow horizon strip.
		var long_bow := item.bounds.position.z< -6
		var axis := (start-end)/(start.z-end.z)
		var entry := axis*((316.0 if long_bow else 325.0)-start.z)
		var exit := axis*((-58.0 if long_bow else -50.0)-end.z)
		item.hover_run = route.duplicate()
		for j in route.size():
			var z := route[j].z
			if z>230:
				item.hover_run[j] += entry*smoothstep(230,start.z,z)
			elif z<20:
				item.hover_run[j] += exit*smoothstep(-20,-end.z,-z)
		item.position = item.hover_run[0]
		return

static func _hovercraft(mesh: Parts, points: PackedVector3Array, coords: PackedVector2Array) -> void:
	# The red and yellow craft have different origins. Locate the centre
	# from both faces of the fan instead of using the navigation pivot.
	var fan := AABB()
	var first := true
	for i in points.size():
		if _tile(coords[i])==40:
			var p := points[i]*Parts.SCALE
			fan = AABB(p,Vector3.ZERO) if first else fan.expand(p)
			first = false
	var center := fan.get_center()
	var axis := Vector3(0.10,0,1).normalized()
	var along := Vector3.UP.cross(axis)
	var front := center-axis*0.24
	var rear := center+axis*0.24
	mesh.band(front,rear,axis,2.14,2.14,STEEL,40)
	mesh.band(front,rear,axis,1.96,1.96,BLACK,40)
	for side: float in [-1.0,1.0]:
		var edge := center+side*axis*0.24
		mesh.band(edge,edge,axis*side,2.14,1.96,CHROME,40)
		mesh.rod(edge+Vector3.DOWN*0.23,edge+Vector3.DOWN*2.08,0.085,STEEL)
		for s: float in [-1.0,1.0]:
			mesh.rod(edge,edge+along*1.83*s+Vector3.UP*0.8,0.045,STEEL)
		var foot := center+along*1.04*side-Vector3.UP*2.30
		mesh.rod(foot,center+along*1.04*side+Vector3.DOWN*1.77,0.11,STEEL)
		mesh.rod(foot-axis*2.55,front+along*1.07*side+Vector3.UP*1.11,0.073,CHROME)
	mesh.rod(front-axis*0.13,rear+axis*0.13,0.36,CHROME,20)
	for i in 6:
		mesh.blade(center,along,Vector2.from_angle(i*TAU/6))
	# Edge trim on the inflatable skirt, following the original octagon.
	for i in range(0,points.size(),3):
		if _tile(coords[i])!=156:
			continue
		for j in 3:
			var a := points[i+j]*Parts.SCALE
			var b := points[i+(j+1)%3]*Parts.SCALE
			if is_equal_approx(a.y,b.y):
				mesh.rod(a,b,0.065,Parts.RUBBER)

static func _aircraft(mesh: Parts) -> void:
	var ahead := Vector3(-1,0,1).normalized()
	var across := Vector3(1,0,1).normalized()
	for side: float in [-1.0,1.0]:
		var intake := across*12.47*side+ahead*2.72-Vector3.UP*0.64
		var tail := intake-ahead*6.32
		var mouth := intake+ahead*0.24
		mesh.band(tail,intake,ahead,1.02,1.34,Color(0.72,0.18,0.105),32)
		mesh.band(intake,mouth,ahead,1.34,1.18,CHROME,32)
		mesh.band(mouth,intake,ahead,1.18,1.07,STEEL,32)
		mesh.band(intake,intake,ahead,1.07,0,BLACK,32)
		mesh.band(tail,tail,ahead,1.02,0.76,CHROME,32)
		mesh.band(tail,tail,ahead,0.76,0,BLACK,32)
		mesh.rod(intake,intake+ahead*0.34,0.26,STEEL,16)
		for i in 14:
			var ray := across.rotated(ahead,TAU*i/14)
			var tangent := ray.cross(ahead)
			var p := intake+ahead*0.05
			mesh.face(p+ray*0.2,p+ray*1.03,p+ray*1.02+tangent*0.18,p+ray*0.19+tangent*0.05,STEEL)
	# Three bogies along the oblique fuselage, replacing crossed wheel sprites.
	for p: Vector3 in [Vector3(-11.385,-3.69,11.54),Vector3(0.585,-3.625,-4.16),Vector3(4.30,-3.625,-0.43)]:
		var radius := p.y+4.41
		mesh.rod(p,p+Vector3.UP*2.7,0.14,CHROME)
		mesh.rod(p+Vector3.UP*0.28,p+Vector3.UP*2.5-ahead*1.04,0.084,STEEL)
		for s: float in [-1.0,1.0]:
			mesh.wheel(p+across*0.32*s,across,radius,0.48)

static func _gondola(mesh: Parts, points: PackedVector3Array) -> void:
	# Keep the illuminated glass and the floor. Rebuild the hanger around
	# the original cable centre, with two steel sheaves in the cable plane.
	const RED := Color(0.82,0.055,0.022,0.75)
	var a := points[24]*Parts.SCALE
	var b := points[25]*Parts.SCALE
	var c := points[26]*Parts.SCALE
	var d := points[29]*Parts.SCALE
	var centre := (a+b+c+d)*0.25
	Harbour.snow_cap(mesh,a,b,c,d,0.24)
	for i in range(0,24,6):
		var top := PackedVector3Array()
		for j in 6:
			var p := points[i+j]*Parts.SCALE
			if p.y> -1.0 and not top.has(p):
				top.append(p)
		if top.size()!=2:
			continue
		var left := top[0]
		var right := top[1]
		var out := ((left+right)*0.5-centre).normalized()
		var wide := left.distance_to(right)>4.0
		mesh.rod(left,right,0.095,RED)
		mesh.rod(left+Vector3.DOWN*1.52,right+Vector3.DOWN*1.52,0.07,CHROME)
		mesh.rod(left+Vector3.DOWN*2.85,right+Vector3.DOWN*2.85,0.09,BLACK)
		mesh.rod(left,left+Vector3.DOWN*2.85,0.09,RED)
		var bays := 4 if wide else 2
		for j in range(1,bays):
			var post := left.lerp(right,float(j)/bays)
			mesh.rod(post,post+Vector3.DOWN*(2.84 if wide and j==2 else 1.53),0.041,BLACK,8)
		if wide:
			for f: float in [0.46,0.54]:
				var grip := left.lerp(right,f)+out*0.095+Vector3.DOWN*1.63
				mesh.rod(grip,grip+Vector3.DOWN*0.39,0.037,CHROME,8)
			var step := (left+right)*0.5+out*0.15+Vector3.DOWN*2.86
			mesh.box(step,Vector3(2.56,0.12,0.44),STEEL)
		else:
			var rack := (left+right)*0.5+out*0.23+Vector3.DOWN*2.37
			mesh.box(rack,Vector3(0.50,0.62,1.52),BLACK)
			for j in 5:
				var foot := rack+Vector3.BACK*(j-2)*0.27
				var tip := foot+Vector3.UP*2.12+out*0.14
				var ink := RED if j%2 else CHROME
				mesh.rod(foot,tip,0.077,ink,8)
				mesh.rod(tip,tip+Vector3.UP*0.16+out*0.09,0.074,ink,8)
	var axle := Vector3(0,2.24,0)
	for s: float in [-1,1]:
		var arm := axle+Vector3.BACK*s*0.28
		var mount := centre+Vector3.BACK*s*0.83
		mesh.box(mount+Vector3.UP*0.21,Vector3(3.21,0.21,0.43),STEEL)
		for x: float in [-1.34,1.34]:
			mesh.rod(mount+Vector3.RIGHT*x+Vector3.UP*0.28,arm+Vector3.RIGHT*x*0.49,0.094,STEEL)
		mesh.rod(arm-Vector3.RIGHT,arm+Vector3.RIGHT,0.11,RED)
		var hub := axle+Vector3.RIGHT*s*0.85
		mesh.rod(hub-Vector3.BACK*0.19,hub+Vector3.BACK*0.19,0.37,BLACK,16)
		mesh.rod(hub-Vector3.BACK*0.22,hub+Vector3.BACK*0.22,0.27,STEEL,16)
		mesh.rod(hub-Vector3.BACK*0.48,hub+Vector3.BACK*0.48,0.12,CHROME)

# The imported pair of suspension cables is offset from the POS path.
# Run a thinner haul rope between the jaws of the moving carriage. The
# return journey retraces the uphill run, with a small rounding difference.
static func _haul_rope(item: Moving, paint: ShaderMaterial) -> void:
	var route := item.route
	if route.size()!=401 or not item.get_parent():
		return
	var mesh := Parts.new(true)
	var last := route[0]
	var step := Vector3.RIGHT*(-1 if item.mirror else 1)
	for i in range(4,route.size(),4):
		var point := route[i]
		if (point-last).dot(step)<0:
			break
		# Extend under the outer roller at both turnaround points.
		var a := last+Vector3.UP*(1.97/Parts.SCALE.y)
		var b := point+Vector3.UP*(1.97/Parts.SCALE.y)
		var tangent := (b-a).normalized()
		mesh.rod(a-tangent*(1.42 if i==4 else 0.02),b+tangent*0.02,0.077,STEEL,8)
		last = point
	if mesh.points.is_empty():
		return
	var end := last+Vector3.UP*(1.97/Parts.SCALE.y)
	mesh.rod(end,end+step*1.52,0.077,STEEL,8)
	var rope := MeshInstance3D.new()
	rope.name = "HaulRope"+str(item.name)
	rope.mesh = mesh.build()
	rope.material_override = paint
	rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rope.extra_cull_margin = 46.0
	item.get_parent().add_child(rope)

static func _buckets(mesh: Parts, points: PackedVector3Array, uv: PackedVector2Array) -> Dictionary:
	var surfaces := {}
	# Use the hanger's metal cell to share lift_vertex() with the load.
	mesh.tile = (Vector2(11,8)+Vector2.ONE*0.5)/16
	for i in range(0,points.size()-29,3):
		if _tile(uv[i])!=162 or _tile(uv[i+3])!=162 or _tile(uv[i+6])!=163:
			continue
		var rim: Array[Vector3] = [points[i],points[i+1],points[i+2],points[i+3]]
		var center: Vector3 = (rim[0]+rim[2])*0.5
		for h: Vector4 in preload("gold_lift.gd").HOOKS:
			var hook := Vector3(h.x,h.y,h.z)
			if center.distance_squared_to(hook)>1.1:
				continue
			mesh.gold(rim[0],rim[1],rim[2],rim[3],uv[i])
			for j in 10:
				surfaces[i/3+j] = Finish.GOLD if j<2 else Finish.METAL
			for j in 4:
				mesh.rod(rim[j],rim[j-1],0.057,STEEL)
				mesh.rod(rim[j],hook,0.036,CHROME)
			var axle := (rim[1]-rim[0]).normalized()*0.13
			mesh.rod(hook-axle,hook+axle,0.14,STEEL)
			break
	return surfaces

static func terrain(node: MeshInstance3D, course: int, arrays: Array,
		solid: PackedInt32Array, paint: ShaderMaterial, reflected: bool) -> PackedInt32Array:
	if course not in [1,4,5,6]:
		return solid
	var mesh := Parts.new(true)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	# The data-only loader reflects vertices. Packed scenes reflect the node.
	var undo := reflected and node.transform.basis.determinant()>0
	if undo:
		points = points.duplicate()
		for i in points.size():
			points[i].x *= -1
	var finishes := _buckets(mesh,points,coords) if course==1 else Harbour.detail(mesh,course,points,coords)
	if finishes.is_empty():
		return solid
	var keep := PackedInt32Array()
	var selected := PackedInt32Array()
	for i in range(0,solid.size(),3):
		var kind: int = finishes.get(solid[i]/3,0)
		if kind==Finish.REPLACED:
			continue
		var dest := selected if kind>0 else keep
		dest.append(solid[i])
		dest.append(solid[i+1])
		dest.append(solid[i+2])
	# Only move draw indices. Lights, masks, seams and track queries still
	# read the unchanged original vertex arrays in the original order.
	mesh.panels(points,coords,selected,finishes)
	var detail := MeshInstance3D.new()
	detail.name = "ParkedVehicles"
	detail.mesh = mesh.build()
	detail.material_override = paint
	detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if undo:
		detail.scale.x = -1
	# Frustum culling runs before terrain elevation and lift travel.
	detail.extra_cull_margin = 100.0 if course==1 else 28.0
	node.add_child(detail)
	return keep
