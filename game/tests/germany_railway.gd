extends "res://tests/course.gd"
## Inspect the saved scene, including the actual triangulated river surface.
const Sailing = preload("../classic/germany/sailboats.gd")
const Rail = preload("../classic/germany/railway.gd")
const Course = preload("../classic/germany/course.gd")
const Level = preload("../classic/level_scene.gd")
const Attractions = preload("../classic/germany/attractions.gd")
const Driftwood = preload("../classic/germany/driftwood.gd")

func _drift(level: Level) -> void:
	var pose := Course.new().frame(5356)
	var surface := Driftwood.SURFACE-pose.origin.y/Course.Y
	var wood := Driftwood.new()
	var river := PackedVector3Array()
	var bed := PackedVector3Array()
	for mesh in level.get_node("Terrain").get_children():
		if not (mesh.name.begins_with("Contour") or mesh.name=="Bergsee"):
			continue
		var faces: PackedVector3Array = pose.inverse()*mesh.transform*mesh.mesh.get_faces()
		var target := river if mesh.name=="Bergsee" else bed
		for i in range(0,faces.size(),3):
			if faces[i].length()<155:
				for j in 3:
					target.append(faces[i+j]*Vector3(1,1/Course.Y,1))
	for i in 61:
		var age := lerpf(Driftwood.IMPACT,Driftwood.COUNT*Driftwood.PERIOD,i/60.0)
		var frame := wood.drift(age,surface)
		for side: int in [-1,0,1]:
			var p := frame*(Vector3.UP*(side*Driftwood.LENGTH*.5))
			check(absf(_height(river,p)-surface)<.1 and _height(bed,p)<p.y-.83,
					"Stamm im Wasser bei %.2f s, Ende %d"%[age,side])

func _height(faces: PackedVector3Array,p: Vector3) -> float:
	var top := -INF
	for i in range(0,faces.size(),3):
		var hit = Geometry3D.segment_intersects_triangle(p+Vector3.UP*100,p-Vector3.UP*100,
				faces[i],faces[i+1],faces[i+2])
		if hit!=null:
			top = maxf(top,hit.y)
	return top


func _alignment(line: Curve3D,reverse: bool) -> void:
	var layout := Course.new()
	for d in range(4990,5151,5):
		var road := layout.frame(d)
		road.origin.y /= Course.Y
		var track := Rail.pose(line,line.get_closest_offset(road.origin))
		var gap := road.basis.x.dot(track.origin-road.origin)
		check(gap>layout.width(d)*.5+3 and gap<19+Rail.OFFSET and track.basis.x.dot(road.basis.z if reverse else -road.basis.z)>.94,
				"Gleis parallel und neben der Fahrbahn bei %d"%d)

func _passing(line: Curve3D,other: Curve3D) -> void:
	var median := Rail.route(Course.new())
	var clearance := INF
	for d in range(1,floori(line.get_baked_length())):
		var frame := Rail.pose(line,d)
		var opposite := Rail.pose(other,other.get_closest_offset(frame.origin))
		check(absf(frame.origin.distance_to(opposite.origin)-2*Rail.OFFSET)<.08,"Gleisabstand bei %d"%d)
		check(frame.basis.x.dot(opposite.basis.x)<-.99,"Gegenrichtung bei %d"%d)
	# Check overhang at both ends and the centre of a coach on each
	# curve. Local +Z points towards the median on both running lines.
	for track: Curve3D in [line,other]:
		for i in range(14,floori((track.get_baked_length()-7)*2)):
			var car := Rail.pose(track,i*.5,Rail.BOGIE)
			for x in [-Rail.HALF,0,Rail.HALF]:
				var p := car*Vector3(x,0,1.52)
				clearance = minf(clearance,p.distance_to(median.get_closest_point(p)))
	print("ICE | Mindestabstand zur Trassenmitte %.2f m"%clearance)
	check(clearance>.2,"Freiraum bei Zugbegegnungen")

func _river(line: Curve3D,water: MeshInstance3D) -> void:
	var triangles := water.mesh.get_faces()
	var minimum := INF
	var samples := 0
	for d in range(ceili(Rail.PORTAL),floori(line.get_baked_length())):
		var frame := Rail.pose(line,d)
		for side: int in [-1,0,1]:
			var p := frame*Vector3(0,0,side*2.2)
			p.y *= Course.Y
			# Test the centre and full ICE width, not just vertices
			# on the riverbank, which can be several metres from a wheel.
			for i in range(0,triangles.size(),3):
				var hit = Geometry3D.segment_intersects_triangle(p+Vector3.UP*15,p-Vector3.UP*25,
						triangles[i],triangles[i+1],triangles[i+2])
				if hit!=null:
					minimum = minf(minimum,(p.y-hit.y)/Course.Y)
					samples += 1
	print("Bahnbrücken | ",samples," Wasserproben, mindestens %.2f m Abstand"%minimum)
	check(samples>0 and minimum>4,"Trasse über dem Fluss")

func _motion(actor: Attractions,rig: Node3D,line: Curve3D,reverse: bool) -> void:
	actor.setup_model()
	actor.drivers = PackedVector3Array([rig.position])
	var convoy := rig.get_child(Rail.FLEET if reverse else 0) as Node3D
	check(convoy.get_child_count()==Rail.CARS+1 and convoy.has_node("Cab0") and convoy.has_node("Cab%d"%Rail.CARS),
			"Zwei ICE-Triebköpfe und Reisezugwagen")
	check(convoy.find_child("Steam*",true,false)==null,"Keine Dampfwolken am ICE")
	var period: float = rig.get_meta("period")
	var prev := PackedVector3Array()
	var step := .1
	var hidden := false
	var bend := false
	for i in ceili(period*Rail.FLEET/step)+1:
		actor.move(i*step,step)
		var points := PackedVector3Array()
		for car: Node3D in convoy.get_children():
			var p := (rig.transform*convoy.transform*car.transform).origin
			var j := car.get_index()
			if car.visible:
				if i and prev[j].is_finite():
					check(p.distance_to(prev[j])<3.1,"Kein Sprung des Wagens %d bei %.1f s"%[j,i*step])
				if j and points[j-1].is_finite():
					check(absf(p.distance_to(points[j-1])-Rail.PITCH)<1.1,"Kupplungsabstand bei %.1f s"%(i*step))
					var ahead := convoy.get_child(j-1) as Node3D
					bend = bend or car.basis.x.dot(ahead.basis.x)<.95
					var joint := car.get_node("Gangway") as Node3D
					var end := ahead.transform.affine_inverse()*car.transform
					var a := joint.transform*(Vector3.LEFT*.5)
					var b := end*(joint.transform*(Vector3.RIGHT*.5))
					check(joint.visible and a.x<Rail.HALF and a.x>Rail.HALF-.5
							and b.x>-Rail.HALF and b.x<-Rail.HALF+.5 and absf(a.z)+absf(b.z)<.01,
							"Wagenübergang an beiden Stirnseiten")
					for side: int in [-1,1]:
						var corner := end*Vector3(Rail.HALF,2.4,1.52*side)
						check(corner.x < -Rail.HALF,"Keine Überlappung der Stirnseiten")
				for end: int in [-1,1]:
					var bogie := p+car.basis.x*Rail.BOGIE*end
					check(line.get_closest_point(bogie).distance_to(bogie)<.1,
							"Beide Drehgestelle auf dem Gleis")
				points.append(p)
			else:
				if i and prev[j].is_finite():
					check(line.get_closest_offset(prev[j])>line.get_baked_length()-12,
							"Wagen verschwindet nur am Streckenende")
					hidden = true
				points.append(Vector3.INF)
		prev = points
	check(hidden and bend,"Vollständiger Umlauf mit einzeln drehenden Wagen")

func _boats(level: Level) -> void:
	var fleet := level.get_node("Terrain/Sailing") as Sailing
	check(fleet.get_child_count()==3,"Drei Segelboote auf dem Bergsee")
	var lake := level.get_node("Terrain/Birkensee") as MeshInstance3D
	var water := lake.mesh.get_faces()
	var visible: Array[Plane] = [Plane(Vector3.UP,1000)]
	fleet.project(Transform3D.IDENTITY,visible,0)
	check(fleet.fleet.size()==5 and lake.get_child_count()==2,"Zwei weitere Segelboote auf dem Birkensee")
	for i in fleet.fleet.size():
		var boat := fleet.fleet[i]
		var initial := boat.transform
		fleet.project(Transform3D.IDENTITY,visible,8)
		check(boat.position.distance_to(initial.origin)>5,"Segelboot fährt mit der Streckenuhr")
		fleet.project(Transform3D.IDENTITY,visible,Sailing.PERIOD[i])
		check(boat.position.distance_to(initial.origin)<.15,"Geschlossener Segelkurs")
		if i>=Sailing.BERGSEE_COUNT:
			for step in 40:
				var p := Sailing.pose(i,Sailing.PERIOD[i]*step/40.0).origin
				check(absf(_height(water,p)-p.y)<.1,"Segelboot %d auf der Wasserfläche bei %d"%[i,step])
		fleet.project(Transform3D.IDENTITY,visible,0)
		check(initial.is_equal_approx(boat.transform),"Segelboot nach Neustart")
	var hidden: Array[Plane] = [Plane(Vector3.UP,-1000)]
	fleet.project(Transform3D.IDENTITY,hidden,4)
	for boat in fleet.fleet:
		check(not boat.visible,"Segelboot außerhalb des Sichtfelds ausgeblendet")

func run() -> void:
	for mirror in [false,true]:
		var level := load(Level.path(Level.GERMANY)).instantiate() as Level
		check(level.prepare(mirror),"Deutschland laden")
		_boats(level)
		var actor := level.get_node("Attractions") as Attractions
		var rig := actor.get_node("Diorama/Railway") as Node3D
		var line: Curve3D = rig.get_meta("rail_path",null)
		check(line!=null and actor.mirror==mirror,"Bahnlinie in beiden Fahrtrichtungen")
		var sound: AudioStreamWAV = rig.get_meta("rail_sound",null)
		check(sound!=null and is_equal_approx(sound.get_length(),3.0),"Fahrgeräusch im Streckenimport")
		var other: Curve3D = rig.get_meta("return_path")
		check(other!=null and rig.get_child_count()==2*Rail.FLEET,"ICE-Gegenverkehr")
		if line and other:
			if not mirror:
				_drift(level)
				_passing(line,other)
			for reverse in [false,true]:
				var track := other if reverse else line
				if not mirror:
					_alignment(track,reverse)
					_river(track,level.get_node("Terrain/Bergsee"))
				_motion(actor,rig,track,reverse)
		level.free()
	print("Autobahnland | ICE | Fehler ",failures)
	quit(1 if failures else 0)
