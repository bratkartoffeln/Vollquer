extends SceneTree
## Inspect the saved, triangulated terrain. The closest vertex alone misses
## water which intersects the road obliquely on an uphill or at a fork.
const Parking = preload("../classic/germany/parking.gd")
const Tunnel = preload("../classic/germany/tunnel.gd")
const Course = preload("../classic/germany/course.gd")
const Clearance = preload("../classic/germany/clearance.gd")
const Rail = preload("../classic/germany/railway.gd")
const Level = preload("../classic/level_scene.gd")
var layout := Course.new()
var samples := {}
var issues := {}
var covered := {}

func _initialize() -> void:
	var scene := load(Level.path(Level.GERMANY)).instantiate() as Level
	if not scene.prepare(false):
		quit(1)
		return
	var count := 0
	for branch in layout.lengths.size():
		var span := floori(layout.lengths[branch]) if branch else Course.LENGTH+Course.EXTRA
		for plan in range(0,span,2):
			var d := float(plan) if branch else Course.station(plan)
			if layout.gap(d,branch):
				continue
			var pose := layout.frame(d,branch)
			for side: int in [-2,-1,0,1,2]:
				var p := pose*Vector3(layout.width(d,branch)*.23*side,0,0)
				var key := Vector2i(floori(p.x*.25),floori(p.z*.25))
				if not samples.has(key):
					samples[key] = []
				samples[key].append(Vector4(p.x,p.y,p.z,branch*10000+plan))
				count += 1
	var terrain := scene.get_node("Terrain")
	var index := Clearance.new(terrain)
	if index.parked.size()<50:
		issues["Fehlende geparkte Fahrzeuge"] = 50-index.parked.size()
	# Check the baked surface and actual guardrail meshes at both
	# logging gates. A post left on the shoulder can snag the load.
	scene.setup_surfaces(Level.GERMANY)
	var crossing := layout.frame(Course.LOADER)
	for z in range(-5,6):
		var road := crossing*Vector3(0,0,z)
		if int(scene.surface_grid.contact(road,false,true).x)!=Course.MATERIALS.mud:
			issues["Schlammbelag am Holzplatz bei %d"%z] = 1
		for side in [-1,1]:
			var gate := crossing*Vector3(side*5.7,.3,z)
			if index.blocked(gate,.8,2):
				issues["Holzplatz versperrt bei %s"%gate] = 1
	_check_parking(index)
	_check_access(index)
	_check_railway(index)
	var plants := 0
	var trees := 0
	for grove in terrain.get_node("Vegetation").get_children():
		var forest: MultiMesh = grove.multimesh
		if forest.get_meta("placements").size()!=forest.instance_count*12:
			printerr("Fehlende Baumpositionen ",grove.name)
			issues[grove.name] = 1
		plants += forest.instance_count
		var tree := int(grove.name.get_slice("_",3))<6
		var radius := Clearance.radius(forest.mesh)
		var top := forest.mesh.get_aabb().end.y
		var placements: PackedFloat32Array = forest.get_meta("placements")
		for i in range(0,placements.size(),12):
			var p := Vector3(placements[i+3],placements[i+7],placements[i+11])
			if tree:
				trees += 1
				var scale_x := Vector2(placements[i],placements[i+8]).length()
				if index.blocked(p,radius*scale_x+.1,top*placements[i+5]):
					issues["%s@%s" % [grove.name,p]] = 1
			var key := Vector2i(floori(p.x*.25),floori(p.z*.25))
			for sample: Vector4 in samples.get(key,[]):
				if p.distance_to(Vector3(sample.x,sample.y,sample.z))<1.1:
					issues["%s@%d" % [grove.name,int(sample.w)]] = 1
	for mesh in terrain.get_children():
		if mesh is MeshInstance3D and (mesh.name.begins_with("Contour") or mesh.name=="Bergsee"):
			_check_ground(mesh)
		elif mesh is MeshInstance3D and mesh.name.begins_with("Roadside_"):
			_check_ground(mesh,true)
	for mesh in terrain.get_node("Environment").get_children():
		if mesh is MeshInstance3D:
			_check_ground(mesh,true)
	# Require continuous cover inside the vault, and nowhere else.
	for d in range(ceili(Tunnel.station(0)/2)*2+Course.EXTRA,int(Tunnel.EXIT)+Course.EXTRA,2):
		if covered.get(d)!=&"Burgtunnel":
			issues["Fehlendes Gewölbe@%d"%d] = 1
	for slot: int in covered:
		if covered[slot]==&"Burgtunnel" and slot-Course.EXTRA>=Tunnel.station(0) and slot-Course.EXTRA<=Tunnel.EXIT:
			continue
		if covered.has(slot+2) and covered.has(slot+4) and covered.has(slot+6):
			issues["Überdachung %s@%d" % [covered[slot],slot]] = 1
	print("Freiraum | ",count," Straßenproben, ",plants," Pflanzen, davon ",trees,
			" Bäume, ",index.parked.size()," geparkte Fahrzeuge | Überschneidungen ",issues)
	scene.free()
	quit(0 if issues.is_empty() else 1)

# Recover each parked car's oriented bounds from its own vertices, including
# cargo. Test all other triangles in its footprint against the body in local
# coordinates. The tyre contact patch may rest on a parking surface.
func _check_parking(index: Clearance) -> void:
	for vehicle: Array in index.parked:
		var first: int = vehicle[0]
		var last: int = vehicle[1]
		var pose: Transform3D = vehicle[2]
		var inverse := pose.affine_inverse()
		var box := AABB(inverse*index.vertices[first],Vector3.ZERO)
		for i in range(first,last):
			box = box.expand(inverse*index.vertices[i])
		box = box.grow(.12)
		box.position.y += .22
		box.size.y -= .22
		_check_box(index,pose,box,vehicle[3],first,last)

# Sweep a car-width entrance across each roadside kerb. A continuous
# guardrail or a fenced-off field would leave the parked vehicle stranded.
func _check_access(index: Clearance) -> void:
	for station: int in Parking.BAYS:
		var frame := Parking.pose(layout,station)
		var offset := layout.width(absi(station))*.5
		frame = frame.translated_local(Vector3.RIGHT*signi(station)*(offset+.43))
		_check_box(index,frame,AABB(Vector3(-.62,.21,-1.7),Vector3(1.24,2.1,3.4)),
				"Zufahrt %d" % station)
	# Forecourt aisles behind the cars and in front of the fuel pumps.
	var apron := Transform3D(Basis.from_scale(Vector3(1,Course.Y,1)),Vector3.RIGHT*Course.EAST_SHIFT)
	for x in [272,313]:
		_check_box(index,apron,AABB(Vector3(x,.16,65.6),Vector3(4,2.4,11.8)),"Raststätte")

# Sweep the full ICE envelope including corner swing
# along the visible line. Allow for overhang in the tight valley bends.
func _check_railway(index: Clearance) -> void:
	var line := Rail.route(layout)
	var flat := Transform3D(Vector3.RIGHT,Vector3(0,Rail.Y,0),Vector3.BACK,Vector3.ZERO)
	var box := AABB(Vector3(-.6,.15,-2.62),Vector3(1.2,5.7,5.24))
	for d in range(ceili(Rail.PORTAL),floori(line.get_baked_length())-35):
		for side in [-1,1]:
			var pose := Rail.pose(line,d).translated_local(Vector3.BACK*Rail.OFFSET*side)
			_check_box(index,flat*pose,box,"Trasse %d/%d" % [side,d])

func _check_box(index: Clearance,pose: Transform3D,box: AABB,label: String,first := -1,last := -1) -> void:
	var inverse := pose.affine_inverse()
	var region := pose*box
	var lo := Clearance._cell(region.position)
	var hi := Clearance._cell(region.end)
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			for i in index.cells.get(Vector2i(x,z),[]):
				var id := index.corners[i]
				if id>=first and id<last:
					continue
				var a := inverse*index.vertices[id]
				var b := inverse*index.vertices[index.corners[i+1]]
				var c := inverse*index.vertices[index.corners[i+2]]
				if _intersects(box,a,b,c):
					var batch := ""
					for start: int in index.batches:
						if start>id:
							break
						batch = index.batches[start]
					issues["%s@%s / %s" % [label,region.get_center(),batch]] = pose*a

func _intersects(box: AABB,a: Vector3,b: Vector3,c: Vector3) -> bool:
	if not box.intersects(AABB(a,Vector3.ZERO).expand(b).expand(c)):
		return false
	if box.has_point(a) or box.intersects_segment(a,b)!=null or box.intersects_segment(b,c)!=null or box.intersects_segment(c,a)!=null:
		return true
	for i in 8:
		for bit: int in [1,2,4]:
			if (i&bit)==0 and Geometry3D.segment_intersects_triangle(box.get_endpoint(i),box.get_endpoint(i|bit),a,b,c)!=null:
				return true
	return false

func _check_ground(mesh: MeshInstance3D, architecture:=false) -> void:
	var data := mesh.mesh.surface_get_arrays(0)
	var positions: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	for i in range(0,ids.size(),3):
		var a := positions[ids[i]]
		var b := positions[ids[i+1]]
		var c := positions[ids[i+2]]
		var lo := a.min(b).min(c)*.25
		var hi := a.max(b).max(c)*.25
		var ab := Vector2(b.x-a.x,b.z-a.z)
		var ac := Vector2(c.x-a.x,c.z-a.z)
		var det := ab.cross(ac)
		if absf(det)<.001:
			continue
		for z in range(floori(lo.z),floori(hi.z)+1):
			for x in range(floori(lo.x),floori(hi.x)+1):
				var key := Vector2i(x,z)
				if not samples.has(key):
					continue
				for point: Vector4 in samples[key]:
					var offset := Vector2(point.x-a.x,point.z-a.z)
					var u := offset.cross(ac)/det
					var v := ab.cross(offset)/det
					if u<0 or v<0 or u+v>1:
						continue
					var above := a.y+u*(b.y-a.y)+v*(c.y-a.y)-point.y
					if architecture and above>1.6 and above<12 and not mesh.name.begins_with("Roadside_"):
						var branch := int(point.w)/10000
						var d := int(point.w)%10000
						var center := layout.frame(d if branch else Course.station(d),branch).origin
						if absf(point.x-center.x)+absf(point.z-center.z)<.1:
							covered[int(point.w)] = mesh.name
					if (architecture and above>.065 and above<1.6) or (not architecture and above>-.012):
						var label := "%s@%d" % [mesh.name,int(point.w)]
						issues[label] = maxf(issues.get(label,-INF),above)
