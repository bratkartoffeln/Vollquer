extends "res://tests/course.gd"
## Lightning and vent motion, measured on the Canadian start straight.
const Drive = preload("../tracks/drive.gd")
const Mist = preload("../tracks/mist.gd")
const Field = preload("../tracks/field.gd")
const Flight = preload("../tracks/rival_flight.gd")
var drive: Drive

# The player exchanged impulses with other cars in the original race.
# Replay the two intervals in which the horizontal velocity stayed constant.
func replay(first: int, mirror: bool) -> void:
	var sign_x := -1.0 if mirror else 1.0
	var flight := Flight.new()
	var a := first==42
	var last := 62 if a else 78
	var heading := 1.5*PI-(3.143574325 if a else 3.597716606)
	var spin := -1.428649088 if a else 0.794666952
	var velocity := Vector3(-42.20057115,0,12.470821124) if a else Vector3(-37.481285598,0,-9.255701041)
	var start := Vector3(52.683517387,-0.663738079,-54.330426993) if a else Vector3(45.120993463,-2.382859293,-51.748730997)
	var end := Vector3(46.434406631,-1.734139013,-51.707674098) if a else Vector3(40.782700977,-3.80005976,-52.958057783)
	velocity.x *= sign_x
	start.x *= sign_x
	end.x *= sign_x
	flight.hill_rate = 0.048573653
	flight.strike((heading-spin*first*Flight.STEP)*sign_x,spin*sign_x,Vector2(0.01030858,0.006958493*sign_x))
	var ahead := Vector3.FORWARD.rotated(Vector3.UP,heading*sign_x)
	check(is_equal_approx(flight.forward_speed(-ahead*12,first*Flight.STEP),-12),"Rückwärts trotz Drehung")
	var point := start+flight.travel(velocity,first*Flight.STEP,last*Flight.STEP)
	point.y += Flight.fall(flight.rate,first)-Flight.fall(flight.rate,last)
	print("Salto ",first," bis ",last," | Spiegel ",mirror," | Abstand in m ",point.distance_to(end))
	check(point.distance_to(end)<0.0001,"Flugabschnitt aus der Windows-Fassung")
	check(is_equal_approx(flight.nose_at(last),4.836 if a else 6.084),"Drehwinkel")
	check(is_equal_approx(flight.nose_at(80),6.24) and flight.nose_at(81)==0,"Letzter Schritt und Freigabe")
	flight.hill_rate = -4
	flight.strike(0,0,Vector2.ZERO)
	check(flight.rate== -10,"Impuls an einer Steigung begrenzt")
	flight.start(0,0,0,0)
	check(not flight.somersault and is_equal_approx(flight.nose_at(10),0.1),"Normaler Sprung nach Treffer")

func moving(mirror: bool) -> void:
	drive.choose(0,mirror)
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	var car := drive.car
	var grid := field.grid_pose(drive.level,0)
	var yaw := grid.basis.get_euler().y
	var from := grid.origin+Vector3.UP*car.height
	car.reset_at(from,40,yaw)
	drive.last_contact = grid.origin
	var planar := car.linear_velocity
	drive._strike()
	check(drive.flipping and car.freeze and drive.jump==Flight.CREST,"Salto bei 144 km/h")
	check((drive.flight_velocity*Flight.TRAVEL).is_equal_approx(planar),"Geschwindigkeit beim Treffer")
	for i in 180:
		drive._fly(1.0/120)
		if drive.jump<0:
			break
		if i==66:
			check(car.basis.y.y< -0.98 and car.position.y>from.y+3,"Kopfüber am Scheitel")
			check(car.position.distance_to(from)>10,"Vorwärtsbewegung während der Drehung")
	var distance := (car.position-from).slide(Vector3.UP).length()
	print("Spieler | Spiegel ",mirror," | Distanz ",distance," | Dauer ",drive.elapsed_time," | m/s ",car.linear_velocity.length())
	check(not car.freeze and not car.systems.wrecked and drive.jump<0,"Landung auf der Straße")
	check(distance>25 and car.linear_velocity.length()>35,"Weiterfahrt mit Schwung")
	check(car.systems.jumps==0 and car.systems.landings==0,"Kein Rampenpunkt")
	var node := field.cars[1]
	var flight := field.effects[1].flight
	var prior := node.position
	field.speed[1] = 40
	field.react(1,305)
	var initial_rate := flight.drop
	field.react(1,301)
	check(initial_rate== -8 and flight.drop==initial_rate,"Kein zweiter Impuls in der Luft")
	for i in 120:
		field._air_step(1,drive.level,Flight.STEP)
		if flight.jump<0:
			break
	print("Gegner | Spiegel ",mirror," | Distanz ",node.position.distance_to(prior)," | Dauer ",flight.elapsed)
	check(flight.jump<0 and not field.effects[1].returning and node.position.distance_to(prior)>25,"Geysir mit Anfahrt")
	check(field.speed[1]>35 and not flight.somersault,"Weiterfahrt nach Geysir")

func geysers(mirror: bool) -> void:
	drive.choose(5,mirror)
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	var weather := drive.weather
	check(weather.vents.size()==5,"Alle fünf Geysire")
	for i in weather.vents.size():
		drive.spawn(8)
		var car := drive.car
		var slot := i+1
		var node := field.cars[slot]
		var effect := field.effects[slot]
		var flight := effect.flight
		var at := weather.vents[i].position
		var nearest := 0
		for j in field.line.points.size():
			if field.line.points[j].distance_squared_to(at)<field.line.points[nearest].distance_squared_to(at):
				nearest = j
		field.progress[slot] = field.line.project(at,field.line.lengths[nearest])
		var pose := field.line.pose(field.progress[slot],0)
		var yaw := atan2(pose.basis.z.x,pose.basis.z.z)
		node.transform = Transform3D(Basis(Vector3.UP,yaw),at)
		field.speed[slot] = 8
		weather.frame = 40-i*8
		var pool := drive.trails.explosions
		field.hazards(drive.level,weather,drive.trails,1)
		check(flight.jump<0 and pool.count()==0,"Ruhephase am Geysir %d" % i)
		car.reset_at(at+Vector3.UP*car.height,8,yaw)
		var pose_on_road := car.transform.translated_local(Vector3.DOWN*car.height)
		check(not weather.hit(pose_on_road,drive.footprint),"Spieler in der Ruhephase am Geysir %d" % i)
		weather.frame += 1
		field.hazards(drive.level,weather,drive.trails,2)
		check(flight.somersault and flight.drop== -8,"Gegner am aktiven Geysir %d" % i)
		check(pool.pieces.size()==1 and pool.sources.is_empty(),"Gegner verliert einen Splitter")
		drive.last_contact = at
		car.systems.power(true,true,28.8)
		# Use the actual player contact path on the first active frame.
		car.systems.shield_until = 0
		drive.level.clock = weather.frame/36.0-1.0/120
		var strikes := weather.struck
		drive._physics_process(1.0/120)
		check(weather.struck==strikes+1 and drive.flipping and car.flight.somersault
			and car.systems.explosions==0 and not drive.returning,"Spielersalto am Geysir %d" % i)
		check(pool.pieces.size()==2 and pool.sources.is_empty(),"Je ein Splitter ohne Explosion")
		effect.driver.turbo.advance(0,true,0.4)
		# Compare the AI at step 40 of 72 Hz with the closest 120 Hz frame.
		for tick in range(1,151):
			if tick>1 and drive.jump>=0:
				drive._drive_flight(1.0/120)
			if flight.jump>=0 and flight.elapsed+Flight.STEP<=tick/120.0+1e-8:
				field._air_step(slot,drive.level,Flight.STEP)
				if not field.effects[slot].returning:
					field._command(slot,Flight.STEP,false,drive.level,drive.car,2)
			if tick==67:
				check(node.basis.y.y< -0.98 and car.basis.y.y< -0.98,"Beide kopfüber")
				check(is_equal_approx(effect.driver.motor.previous_speed,8)
					and is_equal_approx(car.handling.previous_speed,8),"Vorwärts trotz Salto")
				check(car.systems.energy==50 and effect.driver.turbo.charge==50,"Nitro läuft weiter")
				drive.race.field = field
				drive.race.focus = slot
				drive.watched = slot
				drive.camera.reset(yaw)
				drive.camera.step(yaw,node.position.y,0.1,28.8,yaw,0,false,false)
				drive._finish_course(1.0/36)
				check(absf(angle_difference(yaw,drive.camera.azimuth))<0.001
					and drive.camera.last_pitch==0.1,"Stabile Zielkamera beim Salto")
				drive.race.focus = -1
				drive.race.field = null
		check(flight.jump<0 and not effect.returning and not flight.somersault,"Gegner landet")
		check(drive.jump<0 and not drive.flipping and not car.systems.wrecked,"Spieler landet")

func gust_sequence() -> void:
	# Windows 0x42b574 followed by 0x4262c0. A low custom POS point
	# tests truncation across zero before the car takes the next draws.
	var mist := Mist.new()
	var pool := preload("../tracks/explosion.gd").new()
	mist.random = pool.collision_random
	mist.debris.connect(pool.whirlwind)
	var at := Vector3(1817,-300,1430)*mist.SCALE
	mist.sources.append(mist.Source.new(302,at))
	mist.advance(0,1,at,true)
	check(pool.pieces.size()==1,"Trümmerteil vor dem Treffer")
	if pool.pieces:
		var piece := pool.pieces[0]
		check(piece.origin.is_equal_approx(Vector3(1805,-38,1396)*mist.SCALE),"Abschneiden der negativen Abwurfhöhe")
		check(piece.velocity*1024==Vector3(9415,8706,5977),"Geschwindigkeit im Wirbel")
	var flight := Flight.new()
	flight.hill_rate = -5.5
	flight.strike(0,-0.75,Vector2.ZERO,mist.random)
	check(flight.rate== -10 and flight.spin==1.790557861328125,"Begrenzter Auftrieb mit vorhandener Drehung")
	check(mist.random.seed==3250303071,"Zufallszustand nach Trümmerteil und Treffer")

# Replay only the Gold Rush funnel, with eight scheduled contacts.
# The other two moving sources on the course have their own tests.
func gust_route() -> void:
	drive.choose(1)
	var mist := drive.weather.mist
	var pool := drive.trails.explosions
	pool.clear()
	var funnel := mist.sources.filter(func(s): return s.kind==302)[0] as Mist.Source
	mist.sources.clear()
	mist.sources.append(funnel)
	var expected := [
		[-234924,76917],[-196896,109026],[-222492,85368],[-211014,110481],
		[-208308,91479],[-190050,83538],[-211338,90651],[-171828,120528]]
	check(funnel.actor.route.size()==1201,"Vollständiger POS-Umlauf")
	for smoke in [false,true]:
		mist.clear()
		pool.clear()
		mist.random.seed = 1988
		var emitted := 0
		for i in 1201:
			funnel.actor.move(i/36.0,1.0/36)
			var before := pool.pieces.size()
			mist.advance(i,i+1,funnel.point(),true)
			emitted += pool.pieces.size()-before
			if i%160==40:
				var flight := Flight.new()
				flight.strike(0,-0.25,Vector2.ZERO,pool.collision_random)
				var row: Array = expected[i/160]
				check(flight.rate*32768==row[0] and flight.spin*32768==row[1],"Sturmtreffer bei Schritt %d"%i)
			pool.advance(pool.STEP,smoke)
		check(emitted==126 and mist.random.seed==1093809726,"Gleiche Folge über den ganzen Umlauf")

func gust_contacts(funnel: Drive.Moving, sign_x: int) -> void:
	# 0x428813 follows the POS origin, even when the visible mesh turns.
	# Two points on opposite sides distinguish this from a rotating plate.
	for tick in [1,48,319,601,1201]:
		funnel.move(tick/36.0,0)
		var center := funnel.position-Vector3.UP*(5*0.021)
		check(funnel._traffic(center-Vector3.RIGHT*(sign_x*120*0.045)),
			"Sturm trifft außerhalb der Markierung bei Schritt %d" % tick)
		check(not funnel._traffic(center+Vector3.RIGHT*(sign_x*100*0.045)),
			"Freiraum neben dem Sturm bei Schritt %d" % tick)
		check(funnel._traffic(center+Vector3.BACK*(120*0.045)),
			"Sturm folgt der Position bei Schritt %d" % tick)
	for y in [-475,0,129]:
		for offset in [-50.01,-50.0,-49.99,0.0,49.99,50.0,50.01]:
			check(Drive.Moving._near_road((y+offset)*0.021,y*0.021)==(absf(offset)<50),
				"Höhengrenze des Wirbelsturms bei %s" % offset)
	funnel.move(0,0)

func gust_race(mirror: bool) -> void:
	drive.race.track = 1
	drive.race.skill = 3 if mirror else 0
	drive.race.start()
	var field := drive.race.field
	var pool := drive.trails.explosions
	var rng := pool.collision_random
	check(field.collision_random==rng and drive.weather.mist.random==rng,"Gemeinsame Folge für Sturm und Kontakte")
	var funnel := drive.level.actors.filter(func(a): return a.kind==302)[0] as Drive.Moving
	var car := drive.car
	var sign_x := -1 if mirror else 1
	gust_contacts(funnel,sign_x)
	var incoming := Vector3(2*sign_x,0,-15)
	car.linear_velocity = incoming
	car.angular_velocity = Vector3.UP*0.25
	car.flight.hill_rate = -1
	rng.seed = 1988
	drive._strike(funnel)
	check(drive.drop== -6.6956787109375 and car.flight.spin==3.740142822265625,"Spieler erhält das erste Wertepaar")
	check((drive.flight_velocity*Flight.TRAVEL).is_equal_approx(incoming),"Seitliche Bewegung beim Abheben")
	field.bodies[1].spin = -0.5
	field.react(1,302,funnel)
	var other := field.effects[1].flight
	check(other.drop== -7.19146728515625 and other.spin==3.41064453125,"Gegner erhält das zweite Wertepaar")
	field.react(1,302,funnel)
	check(rng.seed==4231058888,"Kein weiterer Zufallswert während des Flugs")

func wind() -> void:
	# Two 14-bit draws recovered from the pre/post-hit velocity samples.
	var impulse := Flight.gust(1425,14600)
	var rate := 0.0372472169-impulse.x+2*Flight.GRAVITY
	check(absf(rate+4.3236780761)<1e-8,"Vertikalimpuls nach zwei Schritten")
	check(absf(impulse.y-3.8366699219)<1e-8,"Drehimpuls des Windows-Wagens")
	drive.choose(1)
	var funnel := drive.level.actors.filter(func(a): return a.kind==302)[0] as Drive.Moving
	var trails := drive.trails
	var pool := trails.explosions
	var weather := drive.weather
	var mist := weather.mist
	var first := PackedVector3Array()
	for smoke in [true,false]:
		trails.clear()
		mist.clear()
		mist.random.seed = 193
		trails.show_smoke = smoke
		for i in 90:
			weather.advance(drive.car,(weather.frame+1)/36.0,PackedInt32Array())
			trails.advance(1.0/36)
		var dust := mist.clouds.filter(func(p): return p.kind==302)
		check(dust.size()==15 and dust.all(func(p): return p.life==30 and p.rate==271),
			"Eine Staubwolke alle zwei Schritte")
		check(trails.clouds.is_empty(),"Kein zweiter Ausstoß über die Reifenspuren")
		check(not pool.pieces.is_empty(),"Trümmer im Sturm")
		var points := PackedVector3Array()
		for piece in pool.pieces:
			check(piece.color_index in range(4,11) and piece.life==60 and piece.gravity==460
				and not piece.burning,"Farbige Trümmer im Sturm")
			points.append(piece.point(pool.clock-piece.born))
		if smoke:
			first = points
			check(not pool.sprites.is_empty() and pool.sprites.all(func(p): return p.kind==pool.DUST),"Helle Staubspur")
		else:
			check(first==points and pool.sprites.is_empty(),"Unveränderte Trümmer bei abgeschaltetem Rauch")
	trails.show_smoke = true
	trails.clear()
	mist.clear()
	weather.enabled = false
	weather.advance(drive.car,(weather.frame+36)/36.0,PackedInt32Array())
	trails.advance(1)
	check(pool.count()==0 and not mist.clouds.any(func(p): return p.kind==302),"Kein Sturm bei abgeschalteten Hindernissen")
	weather.enabled = true
	for sample in [[130,1817,192,1430,504],[199,2003,148,1159,2448]]:
		funnel.move(sample[0]/36.0,0)
		var point := Vector3(sample[1]*0.045,sample[2]*0.021,sample[3]*0.045)
		check(funnel.position.distance_to(point)<0.0001,"Position des Wirbelsturms")
		check(absf(angle_difference(funnel.rotation.y,-sample[4]*PI/1800))<0.0001,"Winkel des vorherigen POS-Schritts")
	var field := Field.new()
	field.setup(drive.level,drive.fleet,5,false,2)
	field.react(1,302)
	var flight := field.effects[1].flight
	check(flight.spin>=2.5 and flight.spin<4 and not flight.somersault,"Drehung des Gegners im Sturm")
	check(flight.drop<= -4.5 and flight.drop> -7.5,"Hub des Gegners im Sturm")
	drive.choose(2)
	var found := false
	for actor in drive.level.actors:
		if actor.kind==300 and actor.rest.distance_to(Vector3(-4265*0.045,-1837*0.021,6707*0.045))<0.001:
			actor.move(127.0/36,0)
			found = actor.position.distance_to(Vector3(-4526*0.045,-1837*0.021,4265*0.045))<0.001
	check(found,"Position auf Snake Island")

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	drive.set_physics_process(false)
	for mirror in [false,true]:
		replay(42,mirror)
		replay(68,mirror)
		moving(mirror)
		geysers(mirror)
		await process_frame
	wind()
	gust_sequence()
	gust_route()
	for mirror in [false,true]:
		gust_race(mirror)
	print("Salto und Sturm | Fehler ",failures)
	quit(0 if failures==0 else 1)
