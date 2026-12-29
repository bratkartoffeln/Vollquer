extends "res://tests/course.gd"
## Inspect the saved scene, including the actual triangulated river surface.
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
			# Test the centre and full locomotive width, not just vertices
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
	var convoy := rig.get_node("Freight") as Node3D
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
					bend = bend or car.basis.x.dot(convoy.get_child(j-1).basis.x)<.95
				check(line.get_closest_point(p).distance_to(p)<.6,"Radstand auf dem Gleis")
				points.append(p)
			else:
				if i and prev[j].is_finite():
					check(line.get_closest_offset(prev[j])>line.get_baked_length()-12,
							"Wagen verschwindet nur im Lokschuppen")
					hidden = true
				points.append(Vector3.INF)
		prev = points
	check(hidden and bend,"Vollständiger Umlauf mit einzeln drehenden Wagen")

func run() -> void:
	for mirror in [false,true]:
		var level := load(Level.path(Level.GERMANY)).instantiate() as Level
		check(level.prepare(mirror),"Deutschland laden")
		var actor := level.get_node("Attractions") as Attractions
		var rig := actor.get_node("Diorama/Railway") as Node3D
		var line: Curve3D = rig.get_meta("rail_path",null)
		check(line!=null and actor.mirror==mirror,"Bahnlinie in beiden Fahrtrichtungen")
		if line:
			if not mirror:
				_alignment(line)
				_river(line,level.get_node("Terrain/Bergsee"))
			_motion(actor,rig,line)
		level.free()
	print("Bratwurst Blitz | Dampflok und Waggons | Fehler ",failures)
	quit(1 if failures else 0)
