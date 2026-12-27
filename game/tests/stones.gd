extends "res://tests/course.gd"
## Movable USA rocks, separate from the POS boulders and the tornado.
const Drive = preload("../tracks/drive.gd")
const Moving = preload("../tracks/moving.gd")
const Grid = preload("../tracks/surface_grid.gd")
var drive: Drive
var positions := PackedVector3Array()

func closed(actor: Moving) -> void:
	var faces := actor.triangles
	if actor.get_child_count():
		faces = (actor.get_child(0) as MeshInstance3D).mesh.get_faces()
	var edges := {}
	for i in range(0,faces.size(),3):
		for j in 3:
			var a := faces[i+j]
			var b := faces[i+(j+1)%3]
			var key := [a,b] if a<b else [b,a]
			edges[key] = edges.get(key,0)+1
	check(faces.size()==30 and edges.size()==15 and actor.rock_vertices.size()==7,"Sieben Ecken und zehn Flächen")
	for n in edges.values():
		check(n==2,"Geschlossene Kante")

func clearance(actor: Moving) -> float:
	var offset := actor.rock_offset
	if actor.get_child_count():
		var model := actor.get_child(0) as MeshInstance3D
		var shift := actor.basis*model.position
		check(shift.slide(Vector3.UP).length()<0.0001,"Keine seitliche Verschiebung")
		offset = shift.y
	var low := INF
	for vertex in actor.rock_vertices:
		var point := actor.position+actor.basis*vertex*Vector3(1,Grid.Y/Grid.XZ,1)
		var sample := actor.grid.probe(point,actor.mirror)
		if sample.x>=0 and sample.x<30:
			low = minf(low,point.y+offset-sample.y)
	return low*Grid.XZ/Grid.Y

func picture(actor: Moving, title: String) -> void:
	var at := actor.position
	var scale := Grid.XZ/Grid.Y
	drive.level.paint.set_shader_parameter("elevation",Vector2(scale,at.y*(1-scale)))
	drive.level.paint.set_shader_parameter("overview",true)
	drive.level.update_layers()
	drive.camera.position = at+Vector3(5,6,9)
	drive.camera.look_at(at)
	drive.camera.reset_physics_interpolation()
	await process_frame
	await process_frame
	capture(title)

func car_response() -> void:
	var car := drive.car
	var box := drive.footprint
	var incoming := Vector3.FORWARD*26
	for side: int in [-1,0,1]:
		var rock := Moving.new()
		rock.kind = 152
		rock.position = Vector3(side*1.35,0,box.position.z-1.25)
		car.reset_at(Vector3.UP*car.height,26)
		car.linear_velocity = incoming
		car.angular_velocity = Vector3.ZERO
		check(rock.contact(car,box),"Stein am Bus")
		check(car.linear_velocity==incoming,"Kein Bremsimpuls am Antrieb")
		# At 10 cm overlap the chord joins the middle of the front
		# bumper to a point 10 cm down the corresponding side.
		var expected := 0.0
		if side!=0:
			var width := box.end.x if side>0 else -box.position.x
			var normal := Vector3(side*0.1,0,-width).normalized()
			var point := Vector3(side*width/2,0,box.position.z+0.05)
			var arm := point.cross(normal).y/Grid.XZ
			expected = -1.5*incoming.dot(normal)/(72*Grid.XZ)*25/35*arm/(400+arm*arm)
		check(absf(car.angular_velocity.y-expected)<0.001,"Drehstoß am Bus "+str(side))
		check(not rock.contact(car,box),"Ein Stoß pro Stein")
		rock.free()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	drive.set_physics_process(false)
	drive.set_process(false)
	drive.hud.hide()
	for mirror in [false,true]:
		check(drive.choose(1,mirror),"USA")
		drive.spawn(8)
		car_response()
		drive.car.hide()
		var count := 0
		for actor in drive.level.actors:
			if actor.kind!=152:
				continue
			closed(actor)
			var before := actor.position
			var initial := clearance(actor)
			check(absf(initial)<0.002,"Stein berührt die Straße")
			var yaw := drive.level.nearest_frame(before).basis.get_euler().y
			var axes := Basis(Vector3.UP,yaw)
			var pose := Transform3D(axes,before+axes.z*(1.25-drive.footprint.position.z))
			actor.launch_rng.seed = 77
			if not folder.is_empty() and not mirror and count==1:
				await picture(actor,"steine-vorher")
			check(actor.scatter(pose,drive.footprint,-axes.z*26,0),"Anstoß")
			check(absf(actor.yaw_impulse)<0.23,"Begrenzte Drehung beim Steinkontakt")
			var bounced := false
			for i in 1200:
				var previous := actor.travel.y
				actor.move(0,1.0/36)
				bounced = bounced or (previous<0 and actor.travel.y>0)
				if not actor.thrown:
					break
			var end := actor.position
			var gap := clearance(actor)
			print(count," | Spiegel ",mirror," | m ",snappedf(end.distance_to(before),0.01)," | Boden ",gap)
			check(bounced and not actor.thrown and actor.visible and end.distance_to(before)>0.75,"Abprallen und Ausrollen")
			check(absf(gap)<0.002,"Auflage nach Drehung")
			if mirror:
				check(end.distance_to(positions[count]*Vector3(-1,1,1))<0.03,"Gespiegelte Bahn")
			else:
				positions.append(end)
			actor.move(0,5)
			check(actor.position==end,"Keine automatische Rückkehr")
			if not folder.is_empty() and not mirror and count==1:
				await picture(actor,"steine-nachher")
			count += 1
		check(count==11,"Alle USA-Steine")
	drive.queue_free()
	await process_frame
	OS.delay_msec(300)
	print("USA-Steine | Fehler ",failures)
	quit(1 if failures else 0)
