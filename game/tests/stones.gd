extends "res://tests/course.gd"
## Movable USA rocks, separate from the POS boulders and the tornado.
const Drive = preload("../tracks/drive.gd")
const Moving = preload("../tracks/moving.gd")
const Grid = preload("../tracks/surface_grid.gd")
var drive: Drive
var positions := PackedVector3Array()
var rounded_landings := PackedVector3Array()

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
	if drive.variants.active=="eigen":
		check(faces.size()==480 and edges.size()==240 and actor.rock_vertices.size()==22,"Runde Steine und Auflagepunkte")
	else:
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

# A lateral collision can move the car even if its final velocity is zero.
func measured_step() -> void:
	var car := drive.car
	var box := car.flight.hull
	for hz: int in [72,120]:
		var rock := Moving.new()
		rock.kind = 152
		rock.position = Vector3(box.get_center().x,0,box.position.z-1.25)
		var dt := 1.0/hz
		var distance := 8*Grid.XZ
		drive.solo_phase = 0
		car.reset_at(Vector3.UP*car.height+Vector3.BACK*distance)
		car.linear_velocity = Vector3.FORWARD*distance*72
		var step := Vector3.ZERO
		for i in ceili(3.0*hz/72):
			car.position.z = distance*(1-i*dt*72)
			step = drive._prop_step(dt)
		check(step.distance_to(Vector3.FORWARD*8)<0.0001,"Achsweg bei %d Hz" % hz)
		car.position.z = 0
		car.linear_velocity = Vector3.ZERO
		check(rock.contact(car,box,step),"Verschiebung trotz Stillstand")
		check(rock.tumble==40 and absf(rock.travel.z+24.0/7)<0.001,"Wurf aus dem Achsweg")
		car.reset_at(Vector3(90,0,90))
		for tick in ceili(hz/72.0):
			step = drive._prop_step(dt)
		check(step==Vector3.ZERO,"Rücksetzung erzeugt keinen Wurf")
		rock.free()

func car_response() -> void:
	var car := drive.car
	var box := car.flight.hull
	var incoming := Vector3.FORWARD*26
	for side: int in [-1,0,1]:
		var rock := Moving.new()
		rock.kind = 152
		rock.position = Vector3(side*1.35,0,box.position.z-1.25)
		car.reset_at(Vector3.UP*car.height,26)
		car.linear_velocity = incoming
		car.angular_velocity = Vector3.ZERO
		for tick in 3:
			rock.move(0,1.0/120)
			check(not rock.contact(car,box),"Kontakt wartet auf den 36-Hz-Schritt")
		rock.move(0,1.0/120)
		check(rock.contact(car,drive.footprint),"Stein am Bus")
		if side==0:
			check(rock.tumble==40,"Auch mittige Treffer drehen den Stein")
		check(car.linear_velocity==incoming,"Kein Bremsimpuls am Antrieb")
		# At 10 cm overlap the chord joins the middle of the front
		# bumper to a point 10 cm down the corresponding side.
		var normal := Vector3.FORWARD
		var point := Vector3(box.get_center().x,0,box.position.z+0.1)
		if side!=0:
			var width := box.end.x if side>0 else -box.position.x
			normal = Vector3(side*0.1,0,-width).normalized()
			point = Vector3(side*width/2,0,box.position.z+0.05)
		var arm := point.cross(normal).y/Grid.XZ
		var expected := -1.5*incoming.dot(normal)/(72*Grid.XZ)*25/35*arm/(400+arm*arm)
		check(absf(car.angular_velocity.y-expected)<0.001,"Drehstoß am Bus "+str(side))
		check(not rock.contact(car,box),"Ein Stoß pro Stein")
		rock.free()

# Two successive Windows hits on the same stone. Use the measured
# contact frame and vertical velocity so the random toss is repeatable.
func replay(mirror: bool, fps: int) -> void:
	var rock := Moving.new()
	rock.kind = 152
	rock.grid = drive.level.surface_grid
	rock.mirror = mirror
	var sign_x := -1 if mirror else 1
	rock.position = Vector3(sign_x*(21989-Grid.ORIGIN)*Grid.XZ,567*Grid.Y,(23276-Grid.ORIGIN)*Grid.XZ)
	for hit: Array in [
		[Vector2(0.4781579,-0.8782739),-4.9952741,-6.3187151,Vector2(14.265422,3.106656),-0.8955549,
			Vector3(1.8537505,3.4240723,-3.4049436),45,Vector3(22099.208,502.303,23244.015)],
		[Vector2(0.4131144,0.9106791),12.6051436,-18.7094168,Vector2(3.367235,3.502988),-4.4335652,
			Vector3(12.575667,3.6696777,20.230703),450,Vector3(22558.539,488.737,23971.503)]
	]:
		var normal := Vector3(sign_x*hit[0].x,0,hit[0].y)
		var step := Vector3(sign_x*hit[3].x,0,hit[3].y)
		# Synthetic seeds reproducing the two recorded 14-bit draws.
		rock.launch_rng.seed = 8578 if rock.hits==0 else 4177
		check(rock._launch(normal,sign_x*hit[1],sign_x*hit[2],step,sign_x*hit[4]),"Wiederholter Anstoß")
		var launch: Vector3 = hit[5]*Vector3(sign_x,1,1)
		check(rock.travel.distance_to(launch)<0.001 and rock.tumble==hit[6],"Abflug und Drehung")
		var angle := rock.prop_angle
		var rebounded := false
		for i in 4*fps:
			var incoming := rock.travel.x
			rock.move(0,1.0/fps)
			if incoming*rock.travel.x<0:
				var id := rock.grid.prop_face(rock.position,mirror)
				if id!=Grid.EMPTY and rock.grid.strips[id+5]==90:
					rebounded = true
			if i==ceili(fps/36.0)-1:
				check(absf(angle_difference(angle,rock.prop_angle)-hit[6]*PI/1800)<0.0001,"Erste Drehung")
			if not rock.thrown:
				break
		var goal: Vector3 = (hit[7]-Vector3(Grid.ORIGIN,0,Grid.ORIGIN))*Vector3(sign_x*Grid.XZ,Grid.Y,Grid.XZ)
		if drive.variants.active=="eigen":
			# The first throw hits the outcrop. Its rounded surface changes
			# the rebound normal and therefore the start of the next throw.
			if rock.hits==1:
				check(rebounded,"Abprall am abgerundeten Felsen")
			if not mirror and fps==36:
				rounded_landings.append(rock.position)
			goal = rounded_landings[rock.hits-1]*Vector3(sign_x,1,1)
		check(not rock.thrown and rock.position.distance_to(goal)<0.002,"Ruheposition nach Stoß %d bei %d Hz" % [rock.hits,fps])
	rock.free()

func throw_sequence() -> void:
	var rng := drive.trails.explosions.collision_random
	rng.seed = 77
	var count := 0
	# Windows 0x429ee8 and 0x42a01e, three successive draws.
	for actor in drive.level.actors:
		if actor.kind!=152:
			continue
		check(actor.launch_rng==rng,"Gemeinsame Zufallsfolge für Steine und Splitter")
		var rock := Moving.new()
		rock.launch_rng = actor.launch_rng
		rock.kind = 152
		rock.position.y = -123.25*Grid.Y
		check(rock._launch(Vector3.RIGHT,0,0,Vector3.RIGHT*7,0),"Wurf mit sieben Einheiten")
		check(rock.travel.y==[2.035400390625,3.970947265625,2.5052490234375][count],"Starttempo")
		for i in 12:
			rock._fly()
		var height: float = [-130.0251953125,-106.7986328125,-124.38701171875][count]
		check(absf(rock.position.y/Grid.Y-height)<0.00005,"Höhe nach zwölf Schritten")
		check(absf(rock.prop_angle*1800/PI-376.74573346)<0.00001,"Drehung nach zwölf Schritten")
		rock.free()
		count += 1
		if count==3:
			break
	check(count==3,"Drei aufeinanderfolgende Würfe")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
	await _course("classic")
	folder = ""
	await _course("eigen")
	OS.delay_msec(300)
	print("USA-Steine | Fehler ",failures)
	quit(1 if failures else 0)

func _course(mode: String) -> void:
	positions.clear()
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant",mode)
	cfg.save("user://stones-start.cfg")
	drive = Drive.new()
	drive.race.save_path = "user://stones.cfg"
	root.add_child(drive)
	check(drive.variants.active==mode,"Variante "+mode)
	drive.set_physics_process(false)
	drive.set_process(false)
	drive.hud.hide()
	for mirror in [false,true]:
		check(drive.choose(1,mirror),"USA")
		drive.spawn(8)
		throw_sequence()
		measured_step()
		car_response()
		for fps in [36,120]:
			replay(mirror,fps)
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
			var pose := Transform3D(axes,before+axes.z*(1.25-drive.car.flight.hull.position.z))
			actor.launch_rng.seed = 77
			if not folder.is_empty() and not mirror and count==1:
				await picture(actor,"steine-vorher")
			check(actor.scatter(pose,drive.car.flight.hull,-axes.z*26,0),"Anstoß")
			check(absf(actor.yaw_impulse)<0.23,"Begrenzte Drehung beim Steinkontakt")
			var bounced := false
			for i in 1200:
				# Gravity acts before impact, even on a short hop.
				var incoming := actor.travel.y-0.4
				actor.move(0,1.0/36)
				bounced = bounced or (incoming<0 and actor.travel.y>0)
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
