extends "res://tests/course.gd"
## Check the saved geometry and the actual animated traffic independently.
const Actor = preload("../classic/germany/attractions.gd")
const Level = preload("../classic/level_scene.gd")
const Land = preload("../classic/germany/land.gd")
const Highway = preload("../classic/germany/highway.gd")
const WEST := Land.ORIGIN.x
const EAST := WEST+(Land.W-1)*Land.STEP
var samples := {}
var unsupported := {}
var blocked := {}

func run() -> void:
	var level := load(Level.path(Level.GERMANY)).instantiate() as Level
	if not level.prepare(false):
		quit(1)
		return
	var actor := level.get_node("Attractions") as Actor
	var traffic := actor.get_node("Diorama/Traffic") as Node3D
	var path: Array = traffic.get_meta("poses")
	check(path.front().origin.x<WEST-6 and path.back().origin.x>EAST+6,"Gegenfahrbahn bis über beide Kartenränder")
	_motion(actor,traffic)
	# Check all six lanes, including the left lane reserved for racing.
	# In addition, follow both fleets through the lane change and exit.
	var course := Highway.Course.new()
	var stations := course.stations()
	check(course.frame(Highway.EXIT).origin.x>600 and Highway.EAST>EAST-230,"Ausfahrt und Bauende am östlichen Kartenrand")
	for metres: int in [300,200,100]:
		var station := Highway.before_exit(course,metres+Highway.EXIT_BOARD)
		var point := course.frame(station).origin
		var distance := 0.0
		for i in range(stations.bsearch(station,false),stations.bsearch(Highway.EXIT)+1):
			var next := course.frame(stations[i]).origin
			distance += point.distance_to(next)
			point = next
		print("Bake bei %.2f | %.2f m vor der Ausfahrttafel"%[station,distance-Highway.EXIT_BOARD])
		check(absf(distance-metres-190)<.01,"Entfernung zur Raststättenausfahrt")
	_cross_section(path,true)
	var main := Highway.approach_poses(course)
	for d in range(Highway.FIRST+course.STEP,0,course.STEP):
		main.append(course.frame(d))
	for d in stations:
		if d>Highway.LAST:
			break
		main.append(course.frame(d))
	_cross_section(Highway.sample(main),false)
	_entry(level)
	_exit_lane(course,level)
	# Follow both lanes of the service area, including both merges.
	var branch := Highway.Course.SERVICES
	for d in range(floori(course.lengths[branch])):
		var pose := course.frame(d,branch)
		for side: int in [-1,1]:
			_wheels(pose,side*course.width(d,branch)*.25)
	for rig in ["Motorists","Haulage"]:
		var cars := actor.get_node("Diorama/"+rig)
		var route: Array = cars.get_meta("poses")
		for i in route.size()-1:
			var pose: Transform3D = route[i].interpolate_with(route[i+1],.5)
			pose.origin.y *= Actor.Y
			_wheels(pose,0)
	var count := unsupported.size()
	var terrain := level.get_node("Terrain")
	for mesh in [terrain]+terrain.get_children()+terrain.get_node("Environment").get_children():
		if mesh is MeshInstance3D:
			_test_mesh(mesh)
	print("Autobahn | ",traffic.get_child_count()," Fahrzeuge, ",count," Straßenproben")
	check(unsupported.is_empty(),"Fahrbahnlücken %d, erste Positionen %s" % [unsupported.size(),unsupported.keys().slice(0,5)])
	check(blocked.is_empty(),"Hindernisse auf der Autobahn %s" % [blocked])
	level.free()
	quit(0 if failures==0 else 1)

# Measure from the island tip, independently of the circular race
# stations. Sample the full usable lane, not just the old shoulder.
func _entry(level: Level) -> void:
	level.setup_surfaces(Level.GERMANY)
	check(Highway.WEST>WEST and Highway.WEST-WEST<60,"Einfahrt am westlichen Kartenrand")
	check(Highway.ENTRY_END<Highway.Course.START_X,"Einfädelungsstreifen endet vor dem Start")
	for d in [0,Highway.Course.LENGTH]:
		check(is_zero_approx(Highway.Course.entry_margin(d)),"Keine verbreiterte Bande am Ziel")
	var lamps := level.paint.get_shader_parameter("blitz_lamps") as Texture2D
	var origin: Vector2 = level.paint.get_shader_parameter("blitz_origin")
	var coverage := Rect2(-origin,lamps.get_size()).grow(-12)
	for point in level.route:
		check(coverage.has_point(Vector2(point.x,point.z)),"Lichtkarte deckt Fahrbahn und Straßenrand ab")
	for metre in 251:
		var x := Highway.WEST+metre
		var expected := Highway.LANE_WIDTH*minf(1.0,(250-metre)/60.0)
		check(is_equal_approx(Highway.entry_width(x),expected),"Einfahrt E1 bei %d m"%metre)
		for position: float in [.1,.5,.9]:
			var p := Vector3(x,0,Highway.RIGHT+expected*position)
			_probe(p)
			for mirrored in [false,true]:
				var contact := level.surface_grid.contact(Vector3(-x if mirrored else x,0,p.z),mirrored)
				check(contact.x>=0 and contact.x<30 and absf(contact.y)<.06,
						"Fahrbahn auf Einfädelungsstreifen bei %s"%p)
	check(Highway.SOLID==50.0,"Fahrstreifenbegrenzung ab der Sperrflächenspitze")

func _exit_lane(course: Highway.Course,level: Level) -> void:
	for metres in 251:
		var d := Highway.before_exit(course,metres)
		var tr := course.frame(d)
		var extra := Highway.Course.exit_margin(d)
		check(is_equal_approx(extra,1.65) if metres<=190 else extra<1.65,"A1-Verziehung bei %d m"%metres)
		for fraction: float in [.1,.5,.9]:
			var p := tr*Vector3(lerpf(Highway.RIGHT,Highway.HALF+extra,fraction),0,0)
			_probe(p)
			for mirrored in [false,true]:
				var road := level.surface_grid.contact(Vector3(-p.x if mirrored else p.x,p.y,p.z),mirrored,true)
				check(road.x>=0 and road.x<30 and absf(road.y-p.y)<.06,"Durchgehender Ausfädelungsstreifen "+str(p))

func _motion(actor: Actor,traffic: Node3D) -> void:
	var site := Actor.Site.new(traffic,0)
	var fleet := traffic.get_children()
	check(fleet.size()==30,"Zehn Fahrzeuge je Spur im Gegenverkehr")
	var minimum := INF
	var wraps := {}
	var previous := {}
	for step in range(ceili(site.period*8)+1):
		var time := step*.125
		actor._animate(site,time,fposmod(time,site.period),time)
		# Each third vehicle is the next one on the same lane, including
		# the wrap between the last and first groups.
		for i in fleet.size():
			var car := fleet[i] as Node3D
			var neighbour := fleet[(i+3)%fleet.size()] as Node3D
			minimum = minf(minimum,car.position.distance_to(neighbour.position))
			if step:
				var last: Vector3 = previous[car]
				if last.x<WEST and car.position.x>EAST:
					wraps[car] = true
				else:
					var delta := car.position-last
					check(delta.x<0 and delta.length()<6,"Gegenverkehr springt bei %s/%s" % [car.name,time])
					# Workshop.truck puts the headlights on local +Z.
					check(delta.normalized().dot(car.basis.z)>.94,"Gegenverkehr fährt rückwärts bei %s/%s" % [car.name,time])
			previous[car] = car.position
	print("Gegenverkehr | kleinster Abstand %.1f m"%minimum)
	check(minimum>30,"Abstand auf allen drei Gegenfahrspuren")
	check(wraps.size()==traffic.get_child_count() and wraps.size()>0,"Alle Fahrzeuge durchfahren die gesamte Autobahn")

func _cross_section(path: Array,opposing: bool) -> void:
	for i in path.size()-1:
		var pose: Transform3D = path[i].interpolate_with(path[i+1],.5)
		if opposing:
			pose.origin.y *= Actor.Y
		for lane in 3:
			_wheels(pose,Highway.lane(lane,opposing))
		_probe(pose*Vector3((Highway.RIGHT+Highway.HALF)*(.5 if not opposing else -.5),0,0))

func _wheels(pose: Transform3D,lane: float) -> void:
	for side: float in [-1.28,0,1.28]:
		_probe(pose*Vector3(lane+side,0,0))

func _probe(p: Vector3) -> void:
	var key := Vector2i(floori(p.x*.25),floori(p.z*.25))
	if not samples.has(key):
		samples[key] = []
	samples[key].append(p)
	unsupported[p] = true

# Test triangles at the wheel tracks as well as the centre of the driving lanes.
# A lower road below the motorway bridge must never count as support.
func _test_mesh(mesh: MeshInstance3D) -> void:
	var road := mesh.name==&"Terrain" or mesh.name.begins_with("Roadside_") or mesh.name.begins_with("Deck_")
	var data := mesh.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	for i in range(0,ids.size(),3):
		var a := vertices[ids[i]]
		var b := vertices[ids[i+1]]
		var c := vertices[ids[i+2]]
		var lo := a.min(b).min(c)
		var hi := a.max(b).max(c)
		if lo.z>Highway.ACCESS_END+6 or hi.z< -54:
			continue
		for z in range(floori(lo.z*.25),floori(hi.z*.25)+1):
			for x in range(floori(lo.x*.25),floori(hi.x*.25)+1):
				for p: Vector3 in samples.get(Vector2i(x,z),[]):
					var hit = Geometry3D.segment_intersects_triangle(p-Vector3.UP*.08,p+Vector3.UP*Actor.Y*4.2,a,b,c)
					if hit!=null:
						if hit.y>p.y+.075:
							blocked[mesh.name] = p
						elif road:
							unsupported.erase(p)
