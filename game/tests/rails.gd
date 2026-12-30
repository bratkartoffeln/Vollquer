extends "res://tests/course.gd"
## Isolated wall contacts from the Windows races, in the imported level.
## Track, model, probe scale, heading, VX/VZ, spin, Godot position,
## displacement X/Z in metres, then resulting VX/VZ and spin.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Flight = preload("../tracks/flight.gd")
const RivalFlight = preload("../tracks/rival_flight.gd")
const Impact = preload("../tracks/impact.gd")
const ROWS := [
	[0,5,1.05016311,4.91133179,0.80669009,-4.0012131,0.00003214,[12.21250223,1.95672751,-196.37848454],0.00830743,0.24986194,0.96003185,0.6108353,-0.20462098],
	[0,0,1.78517194,3.96854629,-37.68464894,-29.95226879,3.06425103,[64.77159508,-3.82950003,-54.32502084],-0.07211258,0.23937371,-44.36030996,-7.79278289,0.74993198],
	[0,1,1.79889483,4.77187664,-7.30217931,-49.37387754,2.39212577,[18.37822681,-3.92166794,-82.40612415],0.2498557,0.00849293,4.35809817,-48.97752907,2.0283013],
	[1,5,1.54324265,-1.02463935,8.65213145,-35.11879742,0.0,[89.58281226,1.79444208,102.34475715],-0.24968077,-0.01262977,2.0997454,-35.45024107,-0.65607635],
	# The centre probe already sees a lower surface at the crest.
	[1,5,1.75547395,-1.49986738,13.68144695,-44.48368884,-3.6319527,[96.51934655,4.73752467,50.13765714],-0.24109681,-0.0661236,-3.1237312,-49.09270394,-1.88937693],
	# Only the pre-travel footprint sees the rail on this USA contact.
	[1,9,1.8772200724,-11.2702815861,14.60766463,51.83132197,0.46779493,[-74.86514053,1.029,-97.26460358],0.24062616,-0.06781631,14.73473891,51.79550829,0.46541832]
]

func replay(drive: Drive, rows: Array) -> void:
	var probe := Flight.new()
	var worst := Vector3.ZERO
	for row: Array in rows:
		var course := int(row[0])
		if course!=drive.index:
			check(drive.choose(course),"Strecke")
		var slot := int(row[1])
		probe.reset()
		probe.configure(drive.fleet.meshes[slot*5].get_aabb(),drive.level)
		var kg: float = drive.fleet.spec(slot).kg
		var at := Vector3(row[7][0],row[7][1],row[7][2])
		var heading: float = 1.5*PI-row[3]
		var incoming := Vector3(row[4],0,row[5])*Impact.TRAVEL
		var kmh: float = (row[2]-1)*220
		var rails := drive.level.guardrails
		probe.rail_kmh = kmh
		# The road flag and the impulse belong to the same 72 Hz step.
		var prior := at-incoming*Flight.STEP
		var hit := probe.guardrail(drive.level,prior,at,heading,kg,incoming,-row[6],Flight.STEP)
		check(hit!=null,"Leitplanke bei "+str(at))
		if not hit:
			continue
		var error := Vector3(
			(-hit.normal*Impact.SEPARATION/Impact.UNIT).distance_to(Vector3(row[8],0,row[9])),
			(hit.velocity/Impact.TRAVEL).distance_to(Vector3(row[10],0,row[11])),
			absf(hit.spin+row[12]))
		worst = worst.max(error)
		check(error[error.max_axis_index()]<0.002,"Abweichung %s bei %s" % [error,at])
		check(not rails.strike(at,heading,probe.corners,kg,hit.velocity,hit.spin,kmh),"Kein zweiter Impuls")
		# The release hop must still hit this wall at maximum lift.
		var spring := Flight.new()
		spring.configure(drive.fleet.meshes[slot*5].get_aabb(),drive.level)
		spring.rail_kmh = kmh
		var arc := preload("../tracks/squash.gd")
		var top := 30*Flight.STEP
		var raised := at+Vector3.UP*arc.lift(top)
		var before := prior+Vector3.UP*arc.lift(top-Flight.STEP)
		var impact := spring.guardrail(drive.level,before,raised,heading,kg,incoming,-row[6],
				Flight.STEP,Vector3.ZERO,top)
		check(impact!=null and impact.velocity.distance_to(hit.velocity)<0.01,"Aufsprung am Rand "+str(at))
		# Replay the same movement as the even step of a crest flight.
		# The road flag and the footprint must both survive to impact.
		probe.hill_ground = prior.y
		probe.next_footprint_kmh = kmh
		probe.start(heading+row[6]*2*Flight.STEP,-row[6],0,0,true)
		probe.sample_landing(prior,incoming/Impact.TRAVEL,0,0)
		check(is_equal_approx(probe.landing_kmh,kmh),"Letzte Messbreite beim Abheben")
		probe.prior_kmh = kmh
		probe.sample_landing(prior,incoming/Impact.TRAVEL,Flight.STEP,0)
		var airborne := probe.hill_rail(drive.level,prior,at,incoming/Impact.TRAVEL,
				2*Flight.STEP,kg,Flight.STEP)
		check(airborne and airborne.velocity.distance_to(hit.velocity)<0.002 and absf(airborne.spin-hit.spin)<0.002,
				"Leitplanke im zweiten Flugschritt "+str(at))
		# At 120 Hz the second frame extends 1/360 s beyond contact.
		probe.reset()
		probe.rail_kmh = kmh
		var dt := 1.0/120
		var middle := prior+incoming*dt
		var first := probe.guardrail(drive.level,prior,middle,heading+row[6]*(Flight.STEP-dt),
				kg,incoming,-row[6],dt)
		check(not first,"Kein vorzeitiger Stoß bei 120 Hz")
		var second := probe.guardrail(drive.level,middle,prior+incoming*(2*dt),
				heading+row[6]*(Flight.STEP-2*dt),kg,incoming,-row[6],dt)
		check(second and second.velocity.distance_to(hit.velocity)<0.002 and absf(second.spin-hit.spin)<0.002,
				"Gleicher Stoß bei 72 und 120 Hz "+str(at))
		check(absf(probe.rail_phase-(2*dt-Flight.STEP))<1e-8,"Restzeit nach dem Stoß")
		if second:
			drive.spawn(slot+3)
			var motor := drive.car.handling
			motor.road_phase = 2*dt/Flight.STEP
			probe.previous_road = middle
			probe.previous_forward = incoming.length()/Impact.TRAVEL
			var rebound_speed := absf(second.velocity.dot(Vector3.FORWARD.rotated(Vector3.UP,heading)))/Impact.TRAVEL
			probe.tyres(motor,at+second.velocity*probe.rail_phase,heading,rebound_speed,dt)
			check(absf(probe.next_footprint_kmh-rebound_speed*3.6)<0.001,"Reifentempo unmittelbar nach dem Stoß")
			check(probe.rail_start.distance_to(at-second.normal*Impact.SEPARATION)<0.001,"Versatz am Kontaktpunkt")
	print(rows.size()," Leitplankentreffer | größte Abweichung in m, m/s und rad/s ",worst)

func repairs(drive: Drive) -> void:
	var level := drive.level
	var rails := level.guardrails
	var probe := Flight.new()
	probe.configure(drive.fleet.meshes[25].get_aabb(),level)
	# Both sides of the divider at both ends of each German shortcut
	# require a footprint check, even when all tyres are on the road.
	var ends := 4*preload("../classic/germany/course.gd").FORKS.size()
	check(rails.repairs.size()==2*[1,4,2,11,1,8,3,ends][drive.index],"Ergänzte Randstücke "+str(drive.index))
	if OS.is_debug_build():
		var active := rails._active_edges(level.surface_grid,level.reflected)
		var points := active.size()+rails.repairs.size()
		if drive.index==Drive.Level.GERMANY:
			# The generated mesh already omits the gaps at all forks.
			check(not active.is_empty() and active==rails.debug_edges,"Alle erzeugten Banden wirksam")
		else:
			check(active.size()>rails.debug_edges.size()*0.9 and active.size()<rails.debug_edges.size(),
					"Feste Kanten ohne offene Übergänge")
		level.show_rails(true,drive.camera.terrain)
		var display := level.debug_rails
		check(display and display.visible and display.mesh.surface_get_array_len(0)==points*9,"Wirksame Kanten sichtbar")
		level.show_footprint(Vector3.ZERO,0,probe.corners,110)
		check((level.debug_footprint.transform*Vector3(-1,0,-1)).is_equal_approx(probe.corners[3]*1.5),
				"Prüfrechteck bei 110 km/h")
		if not rails.guides.is_empty():
			check(not display.get_node("Guides").visible,"Keine Fanglinien am Boden")
			level.show_rails(true,drive.camera.terrain,true)
			check(display.get_node("Guides").visible,"Fanglinien im Sprung")
		level.show_rails(false,Transform3D.IDENTITY)
		check(not display.visible,"Anzeige ausgeschaltet")
	var rival := RivalFlight.new()
	rival.configure(drive.fleet.meshes[25].get_aabb(),level)
	rival.mass = drive.car.mass
	for k in rails.outward.size():
		var a := rails.repairs[2*k]
		var b := rails.repairs[2*k+1]
		var normal := rails.outward[k]
		var yaw := atan2(-normal.x,-normal.z)
		var center := a.lerp(b,0.5)
		var at_edge := center-normal*0.5
		if rails.open_above(a,b):
			check(not rails.contact(at_edge,yaw,probe.corners,drive.car.mass,normal*10,0,true),
					"Freier Überflug bei "+str(center))
		rival.reset()
		rival.touchdown(center.y,18)
		rival.rail_kmh = 36
		rival.rail_contact = false
		var rebound := rival.ground_rail(level,at_edge-normal*10*Flight.STEP,at_edge,yaw+PI/3,
				normal*10,0,5,Flight.STEP)
		check(rebound and rebound.velocity.dot(normal)<10,"KI beim Rücksprung an "+str(center))
		for speed: float in [10.0,55.0]:
			var velocity := normal*speed
			for t in [0.15,0.5,0.85]:
				probe.reset()
				var start := a.lerp(b,t)-normal*7
				var stopped := false
				while (start-a).dot(normal)<0:
					var at := start+velocity*Flight.STEP
					var hit := probe.guardrail(level,start,at,yaw,drive.car.mass,velocity,0,Flight.STEP)
					if hit and hit.velocity.dot(normal)<0:
						stopped = true
						break
					start = at
				check(stopped,"Seitliche Anfahrt %s bei %s" % [speed,a.lerp(b,t)])

# Pick the closest longitudinal barrier on each side beyond the landing.
# At three different heights an outward slide must meet that same deck.
func landing_sides(drive: Drive) -> void:
	var level := drive.level
	var probe := Flight.new()
	probe.configure(drive.fleet.meshes[25].get_aabb(),level)
	for j in level.lips.size():
		var land := level.landings[j]
		var forward := (land-level.lips[j]).slide(Vector3.UP).normalized()
		for side: int in [-1,1]:
			var right := forward.cross(Vector3.UP)*side
			var best := INF
			var target := Vector3.ZERO
			var tangent := Vector3.ZERO
			for pairs: PackedVector3Array in level.guardrails.cells.values():
				for k in range(0,pairs.size(),2):
					var a := pairs[k]
					var b := pairs[k+1]
					# Shared crossing edges are open on this upper deck.
					if level.guardrails.open_above(a,b):
						continue
					var mid := a.lerp(b,0.5)
					var delta := mid-land
					var t := delta.dot(forward)
					if t<1 or t>40 or absf(delta.y)>6 or delta.dot(right)<2 or absf((b-a).normalized().dot(forward))<0.55:
						continue
					if delta.length()<best:
						best = delta.length()
						target = mid
						tangent = (b-a).slide(Vector3.UP).normalized()
			check(is_finite(best),"Seitliche Begrenzung an der Landung")
			if not is_finite(best):
				continue
			var normal := tangent.cross(Vector3.UP)
			if normal.dot(right)<0:
				normal = -normal
			for height: float in [0.2,3.0,6.0]:
				probe.start(atan2(-tangent.x,-tangent.z),0,0,0)
				var v := normal*15+tangent*24
				var at := target-normal*0.6+Vector3.UP*height
				var prior := at-v*Flight.STEP
				probe.sample_landing(prior,v,0,4)
				var hit := probe.landing_rail(level,j,prior,at,v,Flight.STEP,drive.car.mass,Flight.STEP)
				check(hit!=null and hit.velocity.dot(normal)<v.dot(normal),"Flugkontakt %s bei %s" % [height,target])

func open_landing(drive: Drive) -> void:
	var level := drive.level
	var axis := Vector3(-1,1,1) if level.reflected else Vector3.ONE
	var target := Vector3(-138.375,21.9975,-59.625)*axis
	var normal := Vector3(0.226514,0,-0.974008)*axis
	var tangent := Vector3(11.61,0,2.7).normalized()*axis
	var probe := Flight.new()
	probe.configure(drive.fleet.meshes[25].get_aabb(),level)
	for height: float in [0.2,3.0,6.0]:
		probe.start(atan2(-tangent.x,-tangent.z),0,0,0)
		var v := normal*15+tangent*24
		var at := target-normal*0.6+Vector3.UP*height
		var prior := at-v*Flight.STEP
		probe.sample_landing(prior,v,0,4)
		check(not probe.landing_rail(level,0,prior,at,v,Flight.STEP,drive.car.mass,Flight.STEP),
				"Offene obere Fahrbahn bei "+str(at))

func tracks(drive: Drive) -> void:
	for i in drive.level.course_count():
		for mirror in [false,true]:
			check(drive.choose(i,mirror),"Strecke "+str(i))
			drive.spawn(8)
			repairs(drive)
			landing_sides(drive)
			if i==1:
				open_landing(drive)
			drive.spawn(3)
			var car := drive.car
			var level := drive.level
			var found := false
			for pairs: PackedVector3Array in level.guardrails.cells.values():
				var a := pairs[0]
				var b := pairs[1]
				# The generated course samples the guardrail every four metres.
				if a.distance_to(b)<(3 if i==Drive.Level.GERMANY else 10):
					continue
				var tangent := (b-a).slide(Vector3.UP).normalized()
				var across := tangent.cross(Vector3.UP)
				var mid := a.lerp(b,0.5)
				var road := mid-across*0.8
				var yaw := atan2(-tangent.x,-tangent.z)
				car.reset_at(road+Vector3.UP*car.height,0,yaw)
				car.linear_velocity = tangent*20+across*10
				drive._rail(Flight.STEP)
				if car.linear_velocity.dot(across)>0:
					continue
				check(absf(car.linear_velocity.dot(tangent)-20)<0.001,"Tempo entlang der Bande")
				check(car.systems.impacts>0 and not car.systems.wrecked,"Stoß ohne Explosion")
				check(car.systems.damage.max()==0 and car.systems.lateral()==1,"Keine bleibenden Arcade-Schäden")
				check(car.get_collision_exceptions().any(func(node): return node.is_in_group("Bande")),"Kein doppelter Jolt-Stoß")
				found = true
				break
			check(found,"Seitlicher Kontakt "+str([i,mirror]))
	print(drive.level.course_count()," Strecken normal und gespiegelt geprüft")

func drive_by(drive: Drive) -> void:
	check(drive.choose(0),"Kanada")
	drive.spawn(3)
	drive.weather.enabled = false
	var car := drive.car
	var row: Array = ROWS[1]
	var at := Vector3(row[7][0],row[7][1],row[7][2])
	var yaw: float = 1.5*PI-row[3]
	for i in 12:
		await physics_frame
	if drive.fx:
		for voice in drive.fx.impacts:
			voice.stop()
		drive.rail_sound(car.position,5)
		check(not drive.fx.impacts.any(func(v): return v.playing),"Stiller Streifkontakt")
		drive.rail_sound(car.position,15)
		var playing := drive.fx.impacts.filter(func(v): return v.playing)
		check(playing.size()==1 and absf(playing[0].volume_linear-25000.0/65536)<0.001,"Lautstärke am Wagen")
	car.reset_at(at+Vector3.UP*car.height,0,yaw)
	drive.camera.reset(yaw)
	car.reset_physics_interpolation()
	car.linear_velocity = Vector3(row[4],0,row[5])*Impact.TRAVEL
	car.angular_velocity = Vector3.UP*-row[6]
	car.flight.rail_kmh = (row[2]-1)*220
	var prior := car.systems.impacts
	for i in 10:
		await physics_frame
	check(car.systems.impacts>prior,"Leitplankentreffer in Fahrt")
	await process_frame
	capture("leitplanke")
	for i in 60:
		await physics_frame
	check(car.systems.explosions==0 and car.contacts>=2 and car.visible,"Weiterfahrt mit Bodenkontakt")
	check(car.position.distance_to(at)>10,"Am Rand entlanggleiten")

# Two successive 72 Hz steps per Windows observation. The contact is on
# the first step, neither step or the second step, respectively.
const BENDS := [
	{slot=3, section=55, at=Vector3(-168.851771,-4.259035,-22.021192), yaw=3.52396909,
		v=Vector3(22.406662,0,59.335838), prior=64.004610, spin=1.882104, lock=-0.16114286,
		pull=-41.458534, throttle=0.86, steering=-47.85701, hit=1,
		target=Vector3(-167.888838,0,-20.791112), out=Vector3(35.098893,0,45.225325),
		limits=Vector2(0.003,0.1)},
	{slot=5, section=72, at=Vector3(12.576923,-3.027121,42.327614), yaw=4.43062169,
		v=Vector3(56.840244,0,35.644082), prior=64.195439, spin=-2.671559, lock=0.1725,
		pull=28.183619, throttle=1.0, steering=46.812266, hit=0,
		target=Vector3(14.090392,0,43.245299), out=Vector3(56.656653,0,33.381769),
		limits=Vector2(0.06,1.8)},
	{slot=5, section=73, at=Vector3(21.997212,-1.836599,49.108655), yaw=3.88954329,
		v=Vector3(44.356860,0,37.219130), prior=58.088510, spin=-2.447159, lock=0.165,
		pull=-40.947742, throttle=1.0, steering=44.988943, hit=2,
		target=Vector3(22.983987,0,50.304874), out=Vector3(35.958118,0,44.304722),
		limits=Vector2(0.008,0.5)}
]

func corner_contacts(drive: Drive, mirror: bool) -> void:
	check(drive.choose(0,mirror),"Kanada")
	drive.car.hide()
	drive.car.freeze = true
	var sign_x := -1.0 if mirror else 1.0
	var flip := Vector3(sign_x,1,1)
	for row: Dictionary in BENDS:
		var field := Field.new()
		field.setup(drive.level,drive.fleet,5,false,2)
		var i: int = row.slot
		field.order.assign([0,i])
		for j in range(1,field.cars.size()):
			field.cars[j].visible = j==i
		var effect := field.effects[i]
		var node := field.cars[i]
		var point: Vector3 = row.at*flip
		var velocity: Vector3 = row.v*flip
		node.transform = Transform3D(Basis(Vector3.UP,row.yaw*sign_x),point)
		field.progress[i] = field.line.project(point.slide(Vector3.UP),field.line.lengths[row.section-1])
		var pose := field._road_pose(i)
		var along := -pose.basis.z.slide(Vector3.UP).normalized()
		field.lane[i] = (point-pose.origin).dot(pose.basis.x)
		field.speed[i] = along.dot(velocity)
		field.lateral[i] = pose.basis.x.dot(velocity)*field.motion_scale
		field.bodies[i].spin = row.spin*sign_x
		effect.yaw_offset = along.signed_angle_to(-node.basis.z,Vector3.UP)
		effect.flight.steering_slot = row.section
		effect.flight.next_footprint_kmh = row.prior*3.6
		effect.driver.motor.lock_angle = row.lock*sign_x
		effect.driver.motor.pull = row.pull
		effect.driver.throttle = row.throttle
		effect.driver.steering = row.steering*sign_x
		var hits: Array[float] = []
		field.rail_sound.connect(func(_at: Vector3, closing: float): hits.append(closing))
		for tick in [1,2]:
			field.advance(Field.STEP,drive.level,drive.car,2,false)
			check(hits.size()==int(row.hit>0 and tick>=row.hit),"Bandenkontakt %s" % str([row.section,mirror,tick]))
		var distance := node.position.slide(Vector3.UP).distance_to(row.target*flip)
		var error := (field.bodies[i].velocity/field.motion_scale).distance_to(row.out*flip)
		print("Kanada ",row.section," | Spiegel ",mirror," | m ",distance," | m/s ",error)
		check(distance<row.limits.x and error<row.limits.y,"Fahrt an der Bande "+str(row.section))

func projected_edges() -> void:
	var a := Vector3(12,1,-12)
	var b := Vector3(20,1,-12)
	for units in [15,16]:
		var offset := Vector3(units*0.045,-8,-units*0.045)
		var rails := preload("../tracks/rails.gd").new()
		rails.bridge_edges({10: PackedVector3Array([a,b,a+Vector3.BACK*5]),
				110: PackedVector3Array([b+offset,a+offset,a+offset+Vector3.FORWARD*5])})
		check(rails.open_above(a,b)==(units<16),"Toleranz an der Kreuzung "+str(units))

# Aim across a Canadian guardrail so the release hop peaks at the edge.
# With the height cutoff alone, the car clears the wall and falls away.
func release_at_edge(mode: String) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant",mode)
	cfg.save("user://rail-release-start.cfg")
	var drive := Drive.new()
	drive.race.save_path = "user://rail-release.cfg"
	root.add_child(drive)
	check(drive.variants.active==mode,"Variante "+mode)
	drive.weather.enabled = false
	var row: Array = ROWS[1]
	var at := Vector3(row[7][0],row[7][1],row[7][2])
	for speed: int in [16,20]:
		drive.spawn(3)
		var car := drive.car
		var velocity := Vector3(0.29,0,-0.957)*speed
		car.reset_at(at+Vector3.UP*car.height-velocity*0.41,0,1.5*PI-row[3])
		for i in 20:
			await physics_frame
		car.squash()
		car.systems.flattened_until = car.systems.tick+2
		car.linear_velocity = velocity
		var prior := car.systems.impacts
		var peak := car.position.y
		var base := peak
		for i in 160:
			await physics_frame
			peak = maxf(peak,car.position.y)
		check(peak-base>drive.level.guardrails.HEIGHT,"Aufsprung über Leitplankenhöhe")
		check(car.systems.impacts>prior and car.position.distance_to(at)<2,"Am Rand gehalten "+mode)
		check(car.contacts==4 and car.visible and car.systems.explosions==0,"Sichere Landung "+mode)
	drive.queue_free()
	await process_frame

func run() -> void:
	projected_edges()
	var drive := Drive.new()
	root.add_child(drive)
	replay(drive,ROWS)
	for arg in OS.get_cmdline_user_args():
		if arg.ends_with(".json"):
			var rows: Array = JSON.parse_string(FileAccess.get_file_as_string(arg))
			check(not rows.is_empty(),"Messdaten")
			replay(drive,rows)
		else:
			folder = arg
	tracks(drive)
	await drive_by(drive)
	for mirror in [false,true]:
		corner_contacts(drive,mirror)
	drive.queue_free()
	await process_frame
	for mode in ["classic","eigen"]:
		await release_at_edge(mode)
	print("Leitplanken | Fehler ",failures)
	quit(1 if failures else 0)
