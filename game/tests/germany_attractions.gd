extends "res://tests/course.gd"
## Run against a converted Classic project. No window is required.
const Drive = preload("../tracks/drive.gd")
const Course = preload("../classic/germany/course.gd")
const Attraction = Drive.Attractions
const Duel = preload("../classic/duel.gd")
const State = preload("../classic/lan_state.gd")
const Link = preload("../classic/lan.gd")
var course := Course.new()
var drive: Drive
var actor: Attraction

func _place(d: float, x: float, time: float, branch := 0) -> void:
	var pose := course.frame(d,branch).translated_local(Vector3.RIGHT*x)
	var yaw := pose.basis.get_euler().y
	if actor.mirror:
		pose.origin.x *= -1
		yaw *= -1
	drive.place_on_road(pose.origin,Vector3.UP,yaw,0)
	drive.car.systems.shield_until = 0
	drive.level.clock = time
	drive._advance_course(0,false)

func _test(mirror: bool) -> void:
	check(drive.choose(Drive.Level.GERMANY,mirror,3),"Deutschland laden")
	actor = drive.level.get_node("Attractions")
	check(actor.mirror==mirror and actor.events.size()==Attraction.CHANNELS,"Spiegelung und Ereigniskanäle")
	var root_node := actor.root
	drive.weather.enabled = true
	_place(0,0,8.0)
	var traffic := root_node.get_node("Traffic") as Node3D
	var cab := traffic.get_node("Vehicle0") as Node3D
	var lane := course.frame(280)
	var x := lane.basis.x.dot(traffic.transform*cab.position-lane.origin)
	check(absf(x+course.width(280)*0.5+12.87)<0.02,"Gegenverkehr bleibt auf der Nebenfahrbahn")
	_place(1480,0,1.3)
	var wheel := root_node.get_node("FerrisWheel/Base/Axle") as Node3D
	for i in 16:
		var cabin := wheel.get_child(i) as Node3D
		check((wheel.basis*cabin.basis).y.is_equal_approx(Vector3.UP),"Gondel %d aufrecht" % i)
	var pose := wheel.transform
	actor.move(1.48,0.18)
	actor.move(1.3,1.0/144)
	check(wheel.transform.is_equal_approx(pose),"Gleiche Pose bei gleicher Zeit")
	_place(3232,-4.32,1.51)
	check(not actor.contact(drive.car,drive.footprint),"Ausweichspur Kuckuck")
	_place(3232,0,1.51)
	check(actor.contact(drive.car,drive.footprint),"Kuckuck trifft")
	check(actor.reaction.obstacle==17 and actor.reaction.action==Attraction.Reaction.TURN,
			"Kuckuck dreht den Wagen ohne zusätzlichen Seitenstoß")
	check(drive.car.linear_velocity.is_zero_approx(),"Keine doppelte Trefferwirkung")
	actor.reaction.clear()
	check(not actor.contact(drive.car,drive.footprint),"Kein Mehrfachtreffer")
	_place(3232,0,13.51)
	check(not actor.contact(drive.car,drive.footprint),"Kein zweiter Treffer im Stand")
	_place(4139,0,5.2)
	var deck := root_node.get_node("Bridge/Deck") as Node3D
	check(is_equal_approx(deck.rotation.x,Course.bridge_angle(5.2)),"Zugbrücke am oberen Anschlag")
	_place(4180,0,2.52)
	check(actor.contact(drive.car,drive.footprint) and actor.reaction.obstacle==19
			and actor.reaction.action==Attraction.Reaction.PUSH,"Fallgitter schiebt")
	actor.reaction.clear()
	_place(4458,0,4.52)
	var helm := root_node.get_node("Armour/Helmet") as Node3D
	check(helm.position.y<1,"Rüstung zerfällt")
	_place(4458,0,7.2)
	check(helm.position.y>3.5,"Rüstung wieder aufgestellt")
	_place(2272,0,7.31)
	check(root_node.get_node("Tanker/Slurry").visible,"Gülle auf der Straße")
	_surfaces(mirror)
	_place(course.lengths[1]*0.39,0,5.1,1)
	check(actor.contact(drive.car,drive.footprint),"Bäckereitür bricht")
	check(actor.reaction.obstacle==4 and actor.reaction.action==Attraction.Reaction.SLOW,"Bäckereitor bremst")
	actor.reaction.clear()
	check(actor.events.has(5.1),"Treffer auf Netzwerkkanal")
	_place(course.lengths[1]*0.39,0,5.6,1)
	check(not actor.contact(drive.car,drive.footprint),"Offene Bäckereitür")
	check(root_node.get_node("Door1/Flour").visible,"Mehlwolke")
	var shell := drive.car.shell as MeshInstance3D
	var paint := shell.material_override
	_place(5786,0,10.0)
	check(shell.has_meta(Attraction.Paint.TAG),"Lackierkabine")
	_place(5837,0,11.0)
	check(not shell.has_meta(Attraction.Paint.TAG) and shell.material_override==paint,"Originallack nach Wäsche")
	check(actor.contact(drive.car,drive.footprint) and actor.reaction.obstacle==29,"Waschanlage bremst")
	actor.reaction.clear()
	check(not actor.contact(drive.car,drive.footprint),"Nur einmal pro Wäsche")
	_passages()
	_hazards()
	drive.weather.enabled = false
	for d in [548,1616,1740,1880,2270,2490,2690,3232,4136,4180,4425,4560,5270,5356,5736]:
		_place(d,0,5.14)
		check(actor.count==0,"Hindernisse aus bei %d"%d)
	check(not root_node.get_node("Tanker/Slurry").visible,"Keine Gülle")
	check(is_zero_approx(deck.rotation.x),"Zugbrücke eben")
	_place(2047,0,8.0)
	check(not actor.contact(drive.car,drive.footprint),"Keine Bremsung bei ausgeschalteten Hindernissen")

func _passages() -> void:
	_place(2047,0,14.0)
	drive.car.systems.shield_until = drive.car.systems.tick+1
	check(not actor.contact(drive.car,drive.footprint),"Schutz vor Fahrbahneffekten")
	drive.car.systems.shield_until = 0
	actor.guest = true
	check(not actor.contact(drive.car,drive.footprint),"Kein lokaler Gasttreffer")
	actor.guest = false
	check(actor.contact(drive.car,drive.footprint) and actor.reaction.obstacle==9
			and actor.reaction.action==Attraction.Reaction.SLOW,"Bier bremst")
	actor.reaction.clear()
	_place(2272,2.5,9.7)
	check(actor.contact(drive.car,drive.footprint) and actor.reaction.obstacle==11,"Güllespur bremst")
	actor.reaction.clear()
	for t: float in [13,23.7]:
		_place(2272,2.5,t)
		check(not actor.contact(drive.car,drive.footprint),"Keine zweite Bremsung im Stand")
	_place(4425,3.6,2.96)
	check(not actor.contact(drive.car,drive.footprint),"Freie Spur neben der fallenden Wurst")
	_place(4425,-1.85,2.96)
	check(actor.contact(drive.car,drive.footprint) and actor.reaction.obstacle==21,"Wurst auf dem Dach")
	actor.cooldown.clear()
	actor.reaction.clear()
	_place(4425,0,4.2)
	check(not actor.contact(drive.car,drive.footprint),"Rollende Wurst ist harmlos")
	_roofs()

# Roof heights range from the 1.26 m sports car to the 2.88 m bus.
# A higher roof must be struck earlier in the first descent.
func _roofs() -> void:
	_place(4425,-2,2.89)
	var at := drive.car.position-Vector3.UP*drive.car.height
	var struck := {}
	for step in range(289,302):
		actor.move(step*.01,.01)
		for i in drive.fleet.meshes.size()/5:
			actor.cooldown.clear()
			if not struck.has(i) and actor._hit(drive.car,at,drive.fleet.footprint(i)):
				struck[i] = step
	check(struck.size()==drive.fleet.meshes.size()/5,"Wurst erreicht alle Fahrzeugdächer")
	check(struck.get(6,0)<struck.get(9,0),"Bus wird vor Sportwagen getroffen")
	_place(4560,3.6,1.3)
	at = drive.car.position-Vector3.UP*drive.car.height
	for i in drive.fleet.meshes.size()/5:
		actor.cooldown.clear()
		check(actor._hit(drive.car,at,drive.fleet.footprint(i))!=null,"Ritterlanze erreicht Modell %d" % i)

# Probe left, middle and right over a whole cycle. Each animated obstacle
# must both hit a car and leave an opening in the course of its motion.
func _hazards() -> void:
	for d: int in [1616,1740,1880,2270,2490,2690,2865,3232,4180,4560,5270,5356,5736]:
		_place(d,0,0)
		var line := course.frame(d).basis.x
		if actor.mirror:
			line.x *= -1
		var hit := false
		var clear := false
		for i in 90:
			actor.move(i*0.16,0.16)
			for lane in [-3.6,0.0,3.6]:
				actor.cooldown.clear()
				actor.events.fill(Attraction.REST)
				var p := drive.car.position-Vector3.UP*drive.car.height+line*float(lane)
				if actor._hit(drive.car,p,drive.footprint):
					hit = true
				else:
					clear = true
			if hit and clear:
				break
		check(hit and clear,"Treffer und freie Passage bei %d"%d)
	actor.events.fill(Attraction.REST)

func _surfaces(mirror: bool) -> void:
	var effects := drive.trails.debris
	var coat := Drive.MudCoat.new(drive.level,drive.weather.precipitation)
	check(coat.sample_treads and coat._per_metre(2,0)==0,"Sauberes Kopfsteinpflaster")
	check(coat._per_metre(6,0)>0 and coat._per_metre(8,0)>0 and coat._per_metre(5,0)<0,"Schmutz und Wasser")
	var axis := Vector3(-1,1,1) if mirror else Vector3.ONE
	effects.rng.seed = 1985
	for fraction: float in [0.61,0.75,0.87]:
		var distance := course.lengths[3]*fraction
		var point := course.frame(distance,3).origin*axis
		var sample := drive.level.surface_grid.contact(point,mirror)
		var grassy := fraction!=0.75
		check(sample.x==(Course.MATERIALS.grass if grassy else Course.MATERIALS.mud)
				and coat._per_metre(int(sample.x),int(sample.z))>0,"Wiesenspur bei %d" % distance)
		for i in 12:
			effects.scatter(int(sample.x),point,Vector3.FORWARD*38,0)
		check(not effects.chips.is_empty() and effects.chips[0].colour in effects.TINTS[effects.GRASS if grassy else 8],"Gras und Matsch")
		effects.advance(1)
	effects.rng.seed = 2141
	# Sample gravel before the timber chute. Both surfaces meet
	# within a car width of the centreline at the junction.
	for d: int in [2047,2272,2462,2690,2865,3404,5180,5319,-1]:
		var pose := course.frame(d) if d>=0 else course.frame(course.lengths[3]*0.79,3)
		var p := (pose*Vector3(2.5 if d==2272 else 0,0,0))*axis
		var code := int(drive.level.surface_grid.contact(p,mirror).x)
		for i in 12:
			drive.trails.wet_tyre(code,p,-pose.basis.z*axis*37)
		check(not effects.chips.is_empty(),"Reifenpartikel bei %d"%d)
		effects.advance(drive.trails.now+1)
		check(effects.chips.is_empty(),"Partikellebensdauer")

func _network() -> void:
	set_meta("duel",[Drive.Level.GERMANY,0,4,1,true,2,Duel.Race.SINGLE])
	var pair := load("res://classic/duel.tscn").instantiate() as Duel
	root.add_child(pair)
	remove_meta("duel")
	var main := pair.players[0].level.get_node("Attractions") as Attraction
	var other := pair.players[1].level.get_node("Attractions") as Attraction
	check(other.shared==main,"Gemeinsamer Zustand im Duell")
	var trigger := main.events.size()-1
	main.events[trigger] = 3.8
	var car := pair.players[1].car.shell as MeshInstance3D
	other.wash._tint(car,4)
	var packet := State.encode(pair,520)
	check(packet.size()+1<=Link.MAX_PACKET,"LAN-Paketgröße")
	var snapshot := State.new()
	check(snapshot.accept(packet),"LAN-Zusatzdaten")
	main.events[trigger] = Attraction.REST
	other.wash.restore_all()
	snapshot.apply(pair)
	check(is_equal_approx(other._event(trigger),3.8),"Kuhgruppe nach LAN-Abgleich")
	check(car.get_meta(Attraction.Paint.TAG,-1)==4,"Lackfarbe nach LAN-Abgleich")
	pair.players[1].weather.replicated = true
	other.prepare_view(pair.players[1])
	check(car.get_meta(Attraction.Paint.TAG,-1)==4,"Gast respektiert Lackfarbe des Hosts")
	packet.encode_double(packet.size()-8,8)
	check(not State.new().accept(packet),"Ungültige Lackierung abweisen")
	var host := pair.players[0].race
	var guest := pair.players[1].race
	host.state = Duel.Race.RESULTS
	host.time = 185
	host.finish_age = 125
	guest.state = Duel.Race.RUNNING
	guest.time = host.time+host.finish_age
	main.events[trigger] = guest.time
	var tick := Engine.physics_ticks_per_second*315
	check(snapshot.accept(State.encode(pair,tick)),"Später Treffer des Gasts nach Zieleinlauf des Hosts")
	main.events[trigger] = guest.time+121
	check(not snapshot.accept(State.encode(pair,tick+1)),"Ungültigen Ereigniszeitpunkt abweisen")
	pair.free()

func run() -> void:
	drive = Drive.new()
	drive.race.save_path = "user://blitz-attraktionen.cfg"
	root.add_child(drive)
	drive.set_physics_process(false)
	await process_frame
	_test(false)
	_test(true)
	check(drive.choose(0,false),"Direktwechsel nach Kanada")
	check(not drive.trails.debris and drive.fleet.handling.surfaces==drive.fleet.rules.surface_grip,
			"Haftung und Reifeneffekte nach Deutschland zurückgesetzt")
	drive.free()
	_network()
	print("Bratwurst Blitz | Attraktionen, Kontakte und Lackierung | Fehler ",failures)
	quit(1 if failures else 0)
