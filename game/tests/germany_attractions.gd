extends "res://tests/course.gd"
## Run against a converted Classic project. No window is required.
const Drive = preload("../tracks/drive.gd")
const Highway = preload("../classic/germany/highway.gd")
const Course = preload("../classic/germany/course.gd")
const Attraction = Drive.Attractions
const Duel = preload("../classic/duel.gd")
const State = preload("../classic/lan_state.gd")
const Link = preload("../classic/lan.gd")
var course := Course.new()
var drive: Drive
var actor: Attraction

func _place(d: float, x: float, time: float, branch := 0,speed := 0.0) -> void:
	var pose := course.frame(d,branch).translated_local(Vector3.RIGHT*x)
	var yaw := pose.basis.get_euler().y
	if actor.mirror:
		pose.origin.x *= -1
		yaw *= -1
	drive.place_on_road(pose.origin,Vector3.UP,yaw,speed)
	drive.car.systems.shield_until = 0
	drive.level.clock = time
	drive._advance_course(0,false)

func _town_radar(root_node: Node3D) -> void:
	var lens := root_node.get_node("TownRadar/Flash") as Node3D
	var motorway := root_node.get_node("Radar/Flash") as Node3D
	var time := 16.0
	for kmh in [0.0,54.9,55.0,55.1,120.0]:
		var lane := 3.0 if kmh==120 else -3.0
		_place(Course.TOWN_RADAR-10,lane,time)
		_place(Course.TOWN_RADAR,lane,time+.2,0,kmh/3.6)
		check(lens.visible==(kmh>55) and not motorway.visible,"Ortseingang bei %.1f km/h" % kmh)
		_place(Course.TOWN_RADAR,lane,time+.45,0,kmh/3.6)
		check(not lens.visible,"Kurzer Blitz am Ortseingang")
		_place(Course.TOWN_RADAR,lane,time+3,0,kmh/3.6)
		check(not lens.visible,"Nur ein Blitz je Durchfahrt")
		time += 4

func _test(mirror: bool) -> void:
	drive.race.config.set_value("night","7",true)
	check(drive.choose(Drive.Level.GERMANY,mirror,3),"Deutschland laden")
	actor = drive.level.get_node("Attractions")
	check(actor.mirror==mirror and actor.events.size()==Attraction.CHANNELS,"Spiegelung und Ereigniskanäle")
	var root_node := actor.root
	drive.weather.enabled = true
	_place(Highway.RADAR_APPROACH,0,8.0)
	var traffic := root_node.get_node("Traffic") as Node3D
	var cab := traffic.get_node("Vehicle0") as Node3D
	var lane := course.frame(Highway.RADAR_APPROACH)
	var x := lane.basis.x.dot(traffic.transform*cab.position-lane.origin)
	check(absf(x+Highway.HALF+Highway.MEDIAN-Highway.lane(2,true))<0.02,"Gegenverkehr bleibt auf der Nebenfahrbahn")
	var pose := cab.transform
	actor.move(8.18,.18)
	actor.move(8,1.0/144)
	check(cab.transform.is_equal_approx(pose),"Gleiche Verkehrsposition bei gleicher Zeit")
	for name in ["FerrisWheel","Ship","ChairSwing","Clock","Catapult","Armour","Knights"]:
		check(not root_node.has_node(name),"Keine veraltete Attraktion "+name)
	_place(Highway.RADAR-4,0,9.0)
	check(root_node.get_node("Radar/Flash").visible,"Blitzer an der Autobahn")
	_place(Highway.RADAR-4,0,9.25)
	check(not root_node.get_node("Radar/Flash").visible,"Kurzer Kamerablitz")
	_place(Highway.RADAR-4,0,12.0)
	check(not root_node.get_node("Radar/Flash").visible,"Kein wiederholter Blitz im Stand")
	_town_radar(root_node)
	_loader(root_node)
	_place(3232,-4.32,1.51)
	for site in actor.nearby:
		check(site.speed==0,"Kein Verkehrstakt abseits der Autobahn")
	check(actor.contact(drive.car,drive.footprint) and actor.reaction.obstacle==16,"Nur Matsch auf freier Spur")
	actor.reaction.clear()
	_place(3232,0,4.0)
	check(actor.contact(drive.car,drive.footprint),"Holzlader trifft")
	check(actor.reaction.obstacle==17 and actor.reaction.action==Attraction.Reaction.EXPLODE,
			"Holzlader löst Explosion ohne zusätzlichen Seitenstoß aus")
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
	_markers()
	_farm_circuit(root_node)
	_lights()
	_welding(root_node.get_node("Production"))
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
	for d in [548,1880,2270,2490,2690,3232,4136,4180,4718,5270,5356,5736]:
		_place(d,0,5.14)
		check(actor.count==0,"Hindernisse aus bei %d"%d)
	check(not root_node.get_node("Tanker/Slurry").visible,"Keine Gülle")
	check(is_zero_approx(deck.rotation.x),"Zugbrücke eben")
	_place(2047,0,8.0)
	check(not actor.contact(drive.car,drive.footprint),"Keine Bremsung bei ausgeschalteten Hindernissen")

func _markers() -> void:
	var d := 548
	var x := -.5*course.width(d)+.64
	_place(d,x,2.0)
	var panel := actor.root.get_node("Marker0/Pieces") as Node3D
	var upright := panel.transform
	for site in actor.sites:
		if site.obstacle==1:
			check(absf(site.rig.get_node("Pieces").get_meta("pitch",0.0))<.4,"Leitbake am Fahrbahnrand steht aufrecht")
	check(actor.contact(drive.car,drive.footprint) and actor.reaction.obstacle==1,"Leitbake getroffen")
	actor.reaction.clear()
	actor.move(2.26,.26)
	check(panel.basis.y.dot(upright.basis.y)<.9,"Leitbake kippt")
	var tipping := panel.transform
	actor.move(3,.74)
	var down := panel.transform
	check(absf(panel.basis.y.dot(upright.basis.y))<.13,"Bake liegt flach")
	check(panel.get_node("Beacon").visible and panel.get_node("Board").visible,"Lampe und Bake bleiben zusammen")
	_place(d,x,63.0)
	actor.cooldown.clear()
	check(panel.is_visible_in_tree() and panel.transform.is_equal_approx(down),"Bake bleibt liegen")
	check(not actor.contact(drive.car,drive.footprint),"Keine zweite Kollision mit liegender Bake")
	actor.move(2.26,0)
	check(panel.transform.is_equal_approx(tipping),"Zurückspulen aus der Ruhelage")
	actor.move(1.9,0)
	check(panel.transform.is_equal_approx(upright),"Zurückspulen vor dem Treffer")
	actor.move(63,0)
	check(panel.transform.is_equal_approx(down),"Vorspulen in die Ruhelage")
	actor.events.fill(Attraction.REST)
	actor.move(0,0)
	check(panel.transform.is_equal_approx(upright),"Aufrechte Bake beim Neustart")

func _passages() -> void:
	_place(2047,0,14.0)
	drive.car.systems.shield_until = drive.car.systems.tick+1
	check(not actor.contact(drive.car,drive.footprint),"Schutz vor Fahrbahneffekten")
	drive.car.systems.shield_until = 0
	actor.guest = true
	check(not actor.contact(drive.car,drive.footprint),"Kein lokaler Gasttreffer")
	actor.guest = false
	check(actor.contact(drive.car,drive.footprint) and actor.reaction.obstacle==9
			and actor.reaction.action==Attraction.Reaction.SLOW,"Nasses Holz bremst")
	actor.reaction.clear()
	_place(2272,2.5,9.7)
	check(actor.contact(drive.car,drive.footprint) and actor.reaction.obstacle==11,"Güllespur bremst")
	actor.reaction.clear()
	for t: float in [13,23.7]:
		_place(2272,2.5,t)
		check(not actor.contact(drive.car,drive.footprint),"Keine zweite Bremsung im Stand")
	_place(4718,3.6,2.92)
	check(not actor.contact(drive.car,drive.footprint),"Freie Spur neben dem Steinschlag")
	_place(4718,-1.85,2.92)
	check(actor.contact(drive.car,drive.footprint) and actor.reaction.obstacle==21,"Fels auf dem Dach")
	actor.cooldown.clear()
	actor.reaction.clear()
	_place(4718,0,4.2)
	check(not actor.contact(drive.car,drive.footprint),"Rollender Fels ist harmlos")
	_roofs()

# Roof heights range from the 1.26 m sports car to the 2.88 m bus.
# A higher roof must be struck earlier in the first descent.
func _roofs() -> void:
	_place(4718,-2,2.74)
	var at := drive.car.position-Vector3.UP*drive.car.height
	var struck := {}
	for step in range(274,302):
		actor.move(step*.01,.01)
		for i in drive.fleet.meshes.size()/5:
			actor.cooldown.clear()
			if not struck.has(i) and actor._hit(drive.car,at,drive.fleet.footprint(i)):
				struck[i] = step
	check(struck.size()==drive.fleet.meshes.size()/5,"Fels erreicht alle Fahrzeugdächer")
	check(struck.get(6,0)<struck.get(9,0),"Bus wird vor Sportwagen getroffen")

# Probe left, middle and right over a whole cycle. Each animated obstacle
# must both hit a car and leave an opening in the course of its motion.
func _hazards() -> void:
	for d: int in [1880,2270,2490,2690,2865,3232,4180,5270,5356,5736]:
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

func _loader(root_node: Node3D) -> void:
	_place(3232,0,0)
	var rig := root_node.get_node("Loader")
	var machine := rig.get_node("Machine") as Node3D
	var lights := machine.get_node("Lights") as Node3D
	var beacon := machine.get_node("Beacon") as Node3D
	var load := machine.get_node("Fork/Timber") as Node3D
	var reverse := machine.get_node("Reverse") as Node3D
	var hazards := machine.get_node("Hazards") as Node3D
	var start := machine.transform
	check(not lights.visible and not beacon.visible,"Lader ruht vor dem Start")
	actor.move(.9,.01)
	check(start.is_equal_approx(machine.transform) and lights.visible and beacon.visible,"Licht vor dem Anfahren")
	var prior := machine.position
	var step := 0.0
	var beeps := 0
	for i in range(1,int(rig.get_meta("period")*60)+1):
		var previous_pulse := actor.loader.last_pulse
		actor.move(i/60.0,1.0/60)
		if actor.loader.last_pulse>previous_pulse:
			beeps += 1
		step = maxf(step,machine.position.distance_to(prior))
		prior = machine.position
		var leg := i%780
		var backing := i<1560 and leg>=522 and leg<648
		check(reverse.visible==backing and (actor.loader.last_pulse>=0)==backing,"Rückfahrlicht und Warnton beim Rangieren")
		if i<522 or i>=1226:
			check(not hazards.visible,"Warnblinker außerhalb der Rückfahrt aus")
		match i:
			530,865,1034: check(hazards.visible,"Warnblinker nach Abladen und bei Leerfahrt")
			550,890,1055: check(not hazards.visible,"Blinkpause bei Rückfahrt")
			240: check(load.visible and machine.basis.x.x>.99 and absf(prior.x)<.2,"Beladen nach links")
			510: check(not load.visible and rig.get_node("Delivered").visible and prior.x< -16,"Links abgeladen")
			1020: check(not load.visible and machine.basis.x.x<-.99 and absf(prior.x)<.2,"Leer nach rechts")
			1290: check(load.visible and prior.x>16,"Rechts aufgenommen")
	check(beeps==6,"Drei Pieptöne pro Rückwärtsmanöver")
	check(step<.13 and machine.transform.is_equal_approx(start),"Durchgehender Wendezyklus")

func _welding(line: Node3D) -> void:
	_place(5736,0,0)
	var camera := drive.level.get_viewport().get_camera_3d()
	var old := camera.global_transform
	camera.global_transform = Transform3D(Basis(Vector3.RIGHT,-PI*.5),drive.car.position+Vector3.UP*45)
	var active := 0
	var turned := false
	for tick in 180:
		actor.move(tick/30.0,1.0/30)
		actor.reset_physics_interpolation()
		var lamps := drive.german_lights
		lamps.project(drive.level.paint,Transform3D.IDENTITY,camera.global_position,
				PackedVector4Array(),PackedVector4Array(),PackedVector4Array())
		var count := 0
		for i in 6:
			var elbow := line.get_node("Arm%d/Elbow"%i) as Node3D
			if not elbow.get_node("Sparks").visible:
				continue
			active |= 1<<i
			var tip := elbow.to_global(Vector3(0,-1.37,4.15))
			var arc := lamps.arcs[count]
			check(Vector3(arc.x,arc.y-.18,arc.z).distance_to(tip)<.01 and arc.w>0,"Licht am Schweißpunkt")
			count += 1
			var touching := false
			for j in 12:
				var body := line.get_node("Chassis%d"%j) as Node3D
				var offset := body.to_local(tip)-Vector3(0,1.54,-.27)
				if absf(offset.x)<.77 and absf(offset.y)<.06 and absf(offset.z)<.79:
					touching = true
					break
			check(touching,"Schweißfunken nur am Karosseriedach")
		check(drive.level.paint.get_shader_parameter("weld_count")==count,"Licht nur an aktiven Brennern")
		if count and not turned:
			turned = true
			# The normal headless setup skips the sprite batch.
			var flashes := Drive.RoadFlashes.new()
			drive.level.add_child(flashes)
			flashes.setup(actor,drive.trails.cone_map)
			flashes.project(camera,Transform3D.IDENTITY,tick,true)
			check(flashes.batch.get_surface_count()>0,"Sichtbare Schweißfunken")
			camera.rotate_x(PI)
			lamps.project(drive.level.paint,Transform3D.IDENTITY,camera.global_position,
					PackedVector4Array(),PackedVector4Array(),PackedVector4Array())
			flashes.project(camera,Transform3D.IDENTITY,tick,true)
			check(drive.level.paint.get_shader_parameter("weld_count")==0 and flashes.batch.get_surface_count()==0,
					"Keine Schweißlichter oder fliegenden Funken hinter der Kamera")
			camera.rotate_x(-PI)
			flashes.project(camera,Transform3D.IDENTITY,tick,true)
			check(flashes.batch.get_surface_count()>0,"Funken beim Zurückschwenken wieder sichtbar")
			flashes.free()
	camera.global_transform = old
	check(active==63,"Alle sechs Schweißroboter arbeiten")

func _lights() -> void:
	var lamps := drive.german_lights
	check(lamps!=null,"Fahrzeuglicht bei Nacht")
	if not lamps:
		return
	check(lamps.signal_lenses.size()==6,"Sechs grüne Werkampeln")
	for d in [5552,5658,5866]:
		var frame := course.frame(d)
		var sides := 0
		for lens in lamps.signal_lenses:
			if actor.mirror:
				lens.x *= -1
			var local := frame.affine_inverse()*lens
			if absf(local.z-.26)<.05 and absf(absf(local.x)-7.54)<.06:
				sides |= 1 if local.x<0 else 2
		check(sides==3,"Lichtpunkte auf beiden Ampeln bei %d"%d)
	var camera := drive.level.get_viewport().get_camera_3d()
	var old := camera.global_transform
	for time in [4.8,5.1]:
		_place(2270,0,time)
		camera.global_transform = Transform3D(Basis(Vector3.RIGHT,-PI*.5),drive.car.position+Vector3.UP*45)
		var fronts := PackedVector4Array()
		var rear := PackedVector4Array()
		var axes := PackedVector4Array()
		lamps.project(drive.level.paint,Transform3D.IDENTITY,camera.global_position,fronts,rear,axes)
		check(fronts.size()==1 and rear.size()==1 and axes.size()==1,"Scheinwerfer und Rücklicht am Traktor")
		check(drive.level.paint.get_shader_parameter("warning_count")== (5 if time==4.8 else 2),
				"Zwei Rücklichter am Fass und drei synchronisierte Blinker")
		camera.rotate_x(PI)
		fronts.clear()
		rear.clear()
		axes.clear()
		lamps.project(drive.level.paint,Transform3D.IDENTITY,camera.global_position,fronts,rear,axes)
		check(fronts.is_empty() and drive.level.paint.get_shader_parameter("warning_count")==0,
				"Kein projiziertes Traktorlicht hinter der Kamera")
	camera.global_transform = old

func _farm_circuit(root_node: Node3D) -> void:
	const Route = preload("../classic/germany/farm_drive.gd")
	_place(2270,0,0)
	var tractor := root_node.get_node("Tanker/Tractor") as Node3D
	var tank := root_node.get_node("Tanker/Trailer") as Node3D
	var start := tank.transform
	var last := start.origin
	var slip := 0.0
	var gap := 0.0
	var bend := 0.0
	for i in range(1,int(Route.PERIOD*60)+1):
		actor.move(i/60.0,1.0/60)
		var pin := tractor.transform*Route.PIN
		gap = maxf(gap,pin.distance_to(tank.transform*Route.EYE))
		bend = maxf(bend,tractor.basis.z.angle_to(tank.basis.z))
		slip = maxf(slip,absf((tank.position-last).dot(tank.basis.x)))
		last = tank.position
		if i>=2*60 and i<=5*60:
			check(absf(tractor.position.x-3)<.03 and tractor.basis.z.z<-.98,"Rechte Fahrspur")
		if i==8*60:
			check(tractor.position.x>12 and tractor.basis.z.x>.95 and tank.position.x<9,"Rechts in den Hof")
		if i==23*60:
			check(tractor.position.z>16 and tractor.basis.z.x<-.98,"Rückweg durch das Feld")
	check(tank.transform.is_equal_approx(start),"Umlauf ohne Sprung")
	check(gap<.001 and slip<.003 and bend>.45 and bend<.8,"Deichsel und Achsführung")
	print("Gespann | Spiel ",gap," m | seitlicher Versatz ",slip," m | Knickwinkel ",rad_to_deg(bend))

func _surfaces(mirror: bool) -> void:
	var effects := drive.trails.debris
	var coat := Drive.MudCoat.new(drive.level,drive.weather.precipitation)
	check(coat.sample_treads and coat._per_metre(2,0)==0,"Sauberes Kopfsteinpflaster")
	check(coat._per_metre(6,0)>0 and coat._per_metre(8,0)>0 and coat._per_metre(5,0)<0,"Schmutz und Wasser")
	var axis := Vector3(-1,1,1) if mirror else Vector3.ONE
	const Ink = Drive.MudCoat.Residue
	# Work ruts, wet shoulder, loader crossing and snow either side of the tunnel.
	for site: Array in [[650,-1.5,Ink.MUD],[650,-0.6,Ink.CLEAN],[3232,0,Ink.CLAY],
			[3450,-4.5,Ink.MUD],[3450,1.0,Ink.CLEAN],[3990,0,Ink.CLEAN],[4104,0,Ink.SNOW]]:
		var at := (course.frame(site[0])*Vector3(site[1],0,0))*axis
		var road := drive.level.surface_grid.contact(at,mirror,true)
		check(coat._residue(int(road.x),int(road.z),at,0.0)==site[2],"Reifenbelag bei "+str(site))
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
	for site in main.sites:
		if site.obstacle!=1:
			continue
		main.events[site.key] = 2.0
		main.drivers = PackedVector3Array([site.station])
		other.drivers = PackedVector3Array([site.station])
		main.move(4.0,0)
		other.move(4.0,0)
		var path := "Marker0/Pieces"
		var host_panel := main.root.get_node(path) as Node3D
		var guest_panel := other.root.get_node(path) as Node3D
		check(host_panel.transform.is_equal_approx(guest_panel.transform) and absf(guest_panel.basis.y.y)<.3,
				"Gefallene Leitbake in beiden Duellansichten")
		break
	var trigger := main.events.size()-1
	main.events[trigger] = 3.8
	var car := pair.players[1].car.shell as MeshInstance3D
	other.wash._tint(car,4)
	var packet := State.encode(pair,520)
	check(packet.size()+1<=Link.MAX_PACKET,"LAN-Paketgröße")
	var snapshot := State.new()
	check(snapshot.accept(packet),"LAN-Zusatzdaten")
	var traffic := main.convoy.snapshot()
	for i in traffic.size():
		check(absf(snapshot.frame[State.TRAFFIC+i]-traffic[i])<=.0051,"Verkehr im LAN auf einen Zentimeter genau")
	var sample := packet.slice(0,State.TRAFFIC*8)
	for v in main.convoy.vehicles:
		check(ceili(v.length*100)<=(State.BUS_LIMIT_CM if v.bus else State.TRAFFIC_LIMIT_CM),
				"Gesamte Route von %s im LAN übertragbar" % v.site.rig.name)
	traffic[0] = 1601.56
	traffic[1] = -1.73
	traffic[2] = 3
	traffic[-3] = 2390.35
	traffic[-2] = -.72
	traffic[-1] = 26 # Hazard lights and brakes on the bus.
	State._append_traffic(sample,traffic)
	var decoded := State.new()
	check(decoded.accept(sample) and is_equal_approx(decoded.frame[State.TRAFFIC],1601.56)
			and is_equal_approx(decoded.frame[State.TRAFFIC+1],-1.73) and decoded.frame[State.TRAFFIC+2]==3,
			"LAN überträgt seitliche Verschiebung, Lichthupe und Bremslicht")
	check(is_equal_approx(decoded.frame[-3],2390.35) and is_equal_approx(decoded.frame[-2],-.72)
			and decoded.frame[-1]==26,"Busposition und Warnblinker im LAN")
	var invalid := packet.duplicate()
	invalid.encode_u32(State.TRAFFIC*8,(1024<<18) | (State.TRAFFIC_LIMIT_CM+1))
	check(not State.new().accept(invalid),"Ungültige Fahrzeugposition abweisen")
	invalid = packet.duplicate()
	invalid.encode_u32(invalid.size()-4,State.BUS_LIMIT_CM+1)
	check(not State.new().accept(invalid),"Ungültige Busposition abweisen")
	main.events[trigger] = Attraction.REST
	other.wash.restore_all()
	snapshot.apply(pair)
	check(is_equal_approx(other._event(trigger),3.8),"Kuhgruppe nach LAN-Abgleich")
	check(car.get_meta(Attraction.Paint.TAG,-1)==4,"Lackfarbe nach LAN-Abgleich")
	pair.players[1].weather.replicated = true
	other.prepare_view(pair.players[1])
	check(car.get_meta(Attraction.Paint.TAG,-1)==4,"Gast respektiert Lackfarbe des Hosts")
	packet.encode_double((State.TRAFFIC-1)*8,8)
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
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant","eigen")
	cfg.save("user://blitz-attraktionen-start.cfg")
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
	print("Autobahnland | Attraktionen, Kontakte und Lackierung | Fehler ",failures)
	quit(1 if failures else 0)
