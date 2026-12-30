extends "res://tests/course.gd"
## Exercise the contact, surface and wash triggers in the saved scene.
## Sample each vehicle separately so the first impact cannot remove a
## loose obstacle before the second driver arrives.
const Course = preload("../classic/germany/course.gd")
const Reaction = preload("../classic/germany/reaction.gd")
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
var course := Course.new()
var drive: Drive
var actor: Drive.Attractions
var field: Field
var cpu := 0
var samples := 0

func _contact(ai: bool) -> void:
	if ai:
		actor.rival(field,cpu,field.bodies[cpu].bounds)
	else:
		actor.contact(drive.car,drive.footprint)

func _sample(id: int,action: int,d: float,x: float,time: float,branch := 0,keep_passage := false, speed := 20.0) -> void:
	var pose := course.frame(d,branch).translated_local(Vector3.RIGHT*x)
	if actor.mirror:
		pose.origin.x *= -1
		pose.basis = Basis(Vector3.UP,-pose.basis.get_euler().y)
	var rival := field.effects[cpu].reaction
	if not keep_passage:
		actor.cooldown.clear()
	for ai in [false,true]:
		actor.events.fill(Drive.Attractions.REST)
		actor.reaction.clear()
		rival.clear()
		if ai:
			field.cars[cpu].transform = pose
			field.bodies[cpu].pose = pose
			field.guard[cpu] = 0
			field.speed[cpu] = speed
			field.effects[cpu].yaw_offset = 0
			field.lateral[cpu] = 0
		else:
			drive.place_on_road(pose.origin,Vector3.UP,pose.basis.get_euler().y,speed)
			drive.car.systems.shield_until = 0
		drive.level.clock = time
		drive._advance_course(0,false)
		_contact(ai)
		var hit: Reaction = rival if ai else actor.reaction
		var other: Reaction = actor.reaction if ai else rival
		var label := "%s%s Strecke %d/%d x=%.2f t=%.2f" % ["KI" if ai else "Spieler",
				" gespiegelt" if actor.mirror else "",branch,d,x,time]
		check(hit.action==action and (id==0 or hit.obstacle==id),
				"%s erwartet %02d/%d erhalten %02d/%d" % [label,id,action,hit.obstacle,hit.action])
		check(other.action==Reaction.NONE,"Fremder Treffer "+label)
		if id==27:
			var body: Node3D = field.cars[cpu] if ai else drive.car
			var start := body.transform
			var station := field.line.project(pose.origin,Course.plan_station(d)*Course.MAP_SCALE-Course.START_X)
			if ai:
				field.progress[cpu] = station
				field._attraction(cpu)
			var world_speed := speed*(field.motion_scale if ai else Drive.Car.Handling.TRAVEL)
			var mid := start
			for tick in 62:
				if ai:
					field._reaction_step(cpu,.01)
				else:
					drive._obstacle_step(.01)
				if tick==4:
					var travel := (start.origin-body.position).dot(start.basis.z)
					check(body.basis.z.dot(start.basis.z)<.9999 and travel>world_speed*.04,
							"Sofortige Drehung mit Schwung "+label)
				if tick==30:
					mid = body.transform
			var last := body.transform
			var slide := (start.origin-last.origin).dot(start.basis.z)
			check(absf(mid.basis.z.dot(start.basis.z))<.01 and last.basis.z.dot(start.basis.z)<-.9999,
					"Gleitende halbe Drehung "+label)
			check(absf(slide-world_speed*Reaction.TURN_TIME*.5)<.01 and mid.origin.distance_to(last.origin)<start.origin.distance_to(mid.origin),
					"Abnehmendes Rutschtempo "+label)
			check(not hit.active() and absf((course.frame(d).inverse()*actor._local(last.origin)).x)<1.6,
					"Wieder fahrbereit innerhalb der Fahrbahn "+label)
			if ai:
				check(absf(field.progress[cpu]-station-slide)<.03,"KI-Fortschritt beim Rutschen "+label)
		if id:
			# Completing an effect without moving out of the obstacle
			# must not immediately trigger another one.
			hit.clear()
			_contact(ai)
			check(hit.action==Reaction.NONE,"Mehrfachtreffer "+label)
		samples += 1

# Test both cars against the same damp surface without resetting the per-car
# passage. Slowing again requires leaving the area and waiting ten seconds.
func _deck() -> void:
	_sample(9,Reaction.SLOW,2047,0,1)
	_sample(0,Reaction.NONE,2100,0,4,0,true)
	_sample(0,Reaction.NONE,2047,0,7,0,true) # Returned too soon.
	_sample(0,Reaction.NONE,2047,0,13,0,true) # Still on damp timber.
	_sample(0,Reaction.NONE,2100,0,16,0,true)
	_sample(9,Reaction.SLOW,2047,0,19,0,true) # New passage.
	_sample(0,Reaction.NONE,2047,0,30,0,true)
	_sample(0,Reaction.NONE,2060,0,31,0,true)
	_sample(0,Reaction.NONE,2047,0,32,0,true) # Only crossed the edge.

# Align each stationary car's actual hull with the moving loader. Probe
# both sides just inside the tyres, the fork and the ends of the logs.
func _loader_edges() -> void:
	var rig := actor.root.get_node("Loader") as Node3D
	var machine := rig.get_node("Machine") as Node3D
	for t in [4.0,17.0]:
		actor.move(t,0)
		var frame := rig.transform*machine.transform
		frame.origin.y *= Course.Y
		if actor.mirror:
			frame = frame.scaled(Vector3(-1,1,1))
		for ai in [false,true]:
			var box: AABB = field.bodies[cpu].bounds if ai else drive.footprint
			var action: Reaction = field.effects[cpu].reaction if ai else actor.reaction
			for side in [-1,1]:
				for edge in [Vector3(1.65,0,1.46),Vector3(-1.65,0,1.46),
						Vector3(-4.1,0,2.26 if t==4 else 1.08)]:
					for gap in [-.05,.08]:
						var p: Vector3 = edge
						p.z = side*(p.z+box.size.z*.5+gap)
						var axes := Basis.looking_at(-frame.basis.z)
						var pose := Transform3D(axes,frame*p-axes*box.get_center().slide(Vector3.UP))
						if ai:
							field.cars[cpu].transform = pose
							field.speed[cpu] = 0
						else:
							drive.place_on_road(pose.origin,Vector3.UP,axes.get_euler().y,0)
							drive.car.systems.shield_until = 0
						actor.cooldown.clear()
						action.clear()
						_contact(ai)
						check((action.action==Reaction.EXPLODE)==(gap<0),
								"Laderflanke %s Seite %d Abstand %.2f KI %s t %.1f" % [edge,side,gap,ai,t])
						samples += 1
	actor.cooldown.clear()

# Leave the car in the crossing and drive the loader into each of its
# four faces. The first contact must be the fork, before the cab arrives.
func _loader_ram() -> void:
	var pose := course.frame(Course.LOADER)
	if actor.mirror:
		pose.origin.x *= -1
		pose.basis = Basis(Vector3.UP,-pose.basis.get_euler().y)
	var machine := actor.root.get_node("Loader/Machine") as Node3D
	for ai in [false,true]:
		var action: Reaction = field.effects[cpu].reaction if ai else actor.reaction
		for turn in 4:
			var heading := pose.basis.get_euler().y+turn*PI*.5
			if ai:
				field.cars[cpu].transform = Transform3D(Basis(Vector3.UP,heading),pose.origin)
				field.speed[cpu] = 0
			else:
				drive.place_on_road(pose.origin,Vector3.UP,heading,0)
				drive.car.systems.shield_until = 0
			actor.cooldown.clear()
			for start in [0.0,13.0]:
				var hits := 0
				for tick in range(90,241):
					actor.move(start+tick/60.0,1.0/60)
					action.clear()
					_contact(ai)
					if action.action==Reaction.EXPLODE:
						check(absf(machine.position.x)>5,"Treffer durch Greifer vor dem Fahrgestell")
						hits += 1
				check(hits==1,"Eine Explosion je Querung, Richtung %d KI %s Start %.1f" % [turn,ai,start])
				samples += 1
	actor.cooldown.clear()

func _test(mirror: bool) -> void:
	check(drive.choose(Drive.Level.GERMANY,mirror,3),"Deutschland laden")
	actor = drive.level.get_node("Attractions")
	check(actor.mirror==mirror and drive.reaction==actor.reaction,"Spieler und Strecke verbunden")
	drive.weather.enabled = true
	field = Field.new()
	field.setup(drive.level,drive.fleet,3,false,2)
	drive.race.field = field
	cpu = field.models.find(5)
	check(cpu>=field.first_cpu,"Gegner im Startfeld")
	_sample(1,Reaction.SLOW,548,-4.95,2.1)
	_sample(2,Reaction.SLOW,1073,-3.93,3.8)
	_sample(3,Reaction.SLOW,1278,3.94,3.8)
	_sample(4,Reaction.SLOW,course.lengths[1]*.39,0,5.1,1)
	_sample(0,Reaction.NONE,1616,-1,.8)
	_sample(0,Reaction.NONE,1740,-3.6,.8)
	_sample(7,Reaction.SLOW,1880,0,3.2)
	_sample(8,Reaction.SLOW,2008,-3.6,2.8)
	_deck()
	_sample(10,Reaction.EXPLODE,2270,2.5,4)
	# The tractor has left by 9.7 s. Only the wet right lane slows us.
	_sample(11,Reaction.SLOW,2272,2.5,9.7)
	_sample(0,Reaction.NONE,2272,-3,9.7)
	_sample(0,Reaction.NONE,2272,2.5,1)
	_sample(12,Reaction.SLOW,2490,0,4.8)
	_sample(13,Reaction.PUSH,2690,4.5,4)
	_sample(0,Reaction.NONE,2865,0,3.35) # Rolling hay bale.
	# 16a mud, 16b damp pasture and both wet timber bridges.
	_sample(16,Reaction.SLOW,course.lengths[3]*.75,0,4,3)
	_sample(16,Reaction.SLOW,course.lengths[3]*.87,0,4,3)
	_sample(16,Reaction.SLOW,3404,0,4)
	_sample(16,Reaction.SLOW,5504,0,4)
	_sample(16,Reaction.SLOW,3232,0,.2)
	_sample(17,Reaction.EXPLODE,3232,0,4,0,true)
	_sample(17,Reaction.EXPLODE,3232,0,17,0,true)
	_loader_edges()
	_loader_ram()
	_sample(19,Reaction.PUSH,4180,0,2.52)
	_sample(0,Reaction.NONE,course.lengths[4]*.69,0,5,4) # Dungeon gate.
	# The rock overlaps the roof on descent and again on the rebound.
	_sample(21,Reaction.FLAT,4718,-2,2.92)
	_sample(0,Reaction.NONE,4718,-2,3.09)
	_sample(0,Reaction.NONE,4718,0,3.78)
	_sample(0,Reaction.NONE,4560,3.6,1.3)
	_sample(24,Reaction.PUSH,5270,0,4)
	_sample(26,Reaction.SLOW,5319,0,4)
	_sample(0,Reaction.NONE,5356,0,3.35) # Rolling logs.
	for speed in [8.0,20.0,55.0]:
		_sample(27,Reaction.TURN,5736,3.6,2.4,0,false,speed)
	_sample(0,Reaction.NONE,5786,0,2.34)
	_sample(29,Reaction.SLOW,5837,0,2.34)
	drive.weather.enabled = false
	_sample(0,Reaction.NONE,2047,0,1)
	_sample(0,Reaction.NONE,3232,0,4)
	_sample(0,Reaction.NONE,5837,0,2.34)
	drive.race.field = null
	field = null

func run() -> void:
	drive = Drive.new()
	drive.race.save_path = "user://blitz-reaktionen.cfg"
	root.add_child(drive)
	drive.set_physics_process(false)
	await process_frame
	_test(false)
	_test(true)
	drive.free()
	print("Autobahnland | Reaktionen Spieler und KI | ",samples," Proben | Fehler ",failures)
	quit(1 if failures else 0)
