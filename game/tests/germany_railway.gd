extends "res://tests/course.gd"
## Inspect the saved scene, including the actual triangulated river surface.
const Sailing = preload("../classic/germany/sailboats.gd")
const Rail = preload("../classic/germany/railway.gd")
const Course = preload("../classic/germany/course.gd")
const Level = preload("../classic/level_scene.gd")
const Attractions = preload("../classic/germany/attractions.gd")

func _alignment(line: Curve3D) -> void:
	var layout := Course.new()
	for d in range(4990,5151,5):
		var road := layout.frame(d)
		road.origin.y /= Course.Y
		var track := Rail.pose(line,line.get_closest_offset(road.origin))
		var gap := road.basis.x.dot(track.origin-road.origin)
		check(gap>layout.width(d)*.5+3 and gap<19 and track.basis.x.dot(-road.basis.z)>.94,
				"Gleis parallel und neben der Fahrbahn bei %d"%d)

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

func _motion(actor: Attractions,rig: Node3D,line: Curve3D) -> void:
	actor.setup_model()
	actor.drivers = PackedVector3Array([rig.position])
	var convoy := rig.get_node("ICE") as Node3D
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
							"Wagen verschwindet nur im ICE-Werk")
					hidden = true
				points.append(Vector3.INF)
		prev = points
	check(hidden and bend,"Vollständiger Umlauf mit einzeln drehenden Wagen")

func _boats(level: Level) -> void:
	var fleet := level.get_node("Terrain/Sailing") as Sailing
	check(fleet.get_child_count()==3,"Drei Segelboote auf dem Bergsee")
	for i in fleet.get_child_count():
		var boat := fleet.get_child(i) as MeshInstance3D
		var initial := boat.transform
		level.clock = 8.0
		fleet._process(0)
		check(boat.position.distance_to(initial.origin)>5,"Segelboot fährt mit der Streckenuhr")
		level.clock = Sailing.PERIOD[i]
		fleet._process(0)
		check(boat.position.distance_to(initial.origin)<.15,"Geschlossener Kurs auf dem Bergsee")
		level.clock = 0
		fleet._process(0)
		check(initial.is_equal_approx(boat.transform),"Segelboot nach Neustart")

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
		if line:
			if not mirror:
				_alignment(line)
				_river(line,level.get_node("Terrain/Bergsee"))
			_motion(actor,rig,line)
		level.free()
	print("Autobahnland | ICE | Fehler ",failures)
	quit(1 if failures else 0)
