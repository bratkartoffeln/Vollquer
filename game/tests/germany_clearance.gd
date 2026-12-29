extends SceneTree
## Inspect the saved, triangulated terrain. The closest vertex alone misses
## water which intersects the road obliquely on an uphill or at a fork.
const Course = preload("../classic/germany/course.gd")
const Level = preload("../classic/level_scene.gd")
var layout := Course.new()
var samples := {}
var issues := {}

func _initialize() -> void:
	var scene := load(Level.path(Level.GERMANY)).instantiate() as Level
	if not scene.prepare(false):
		quit(1)
		return
	var count := 0
	for branch in layout.lengths.size():
		for d in range(0,floori(layout.lengths[branch]),2):
			if layout.gap(d,branch):
				continue
			var pose := layout.frame(d,branch)
			for side: int in [-2,-1,0,1,2]:
				var p := pose*Vector3(layout.width(d,branch)*.23*side,0,0)
				var key := Vector2i(floori(p.x*.25),floori(p.z*.25))
				if not samples.has(key):
					samples[key] = []
				samples[key].append(Vector4(p.x,p.y,p.z,branch*10000+d))
				count += 1
	var terrain := scene.get_node("Terrain")
	var trees := 0
	for grove in terrain.get_node("Vegetation").get_children():
		var forest: MultiMesh = grove.multimesh
		if forest.get_meta("placements").size()!=forest.instance_count*12:
			printerr("Fehlende Baumpositionen ",grove.name)
			issues[grove.name] = 1
		trees += forest.instance_count
		var placements: PackedFloat32Array = forest.get_meta("placements")
		for i in range(0,placements.size(),12):
			var p := Vector3(placements[i+3],placements[i+7],placements[i+11])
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
	print("Freiraum | ",count," Straßenproben, ",trees," Vegetationsinstanzen | Überschneidungen ",issues)
	scene.free()
	quit(0 if issues.is_empty() else 1)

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
					if (architecture and above>.065 and above<1.6) or (not architecture and above>-.012):
						var label := "%s@%d" % [mesh.name,int(point.w)]
						issues[label] = maxf(issues.get(label,-INF),above)
