extends "res://tests/course.gd"
## Exercise the complete player recovery and the rival's 72 Hz movement.
## Contact placement and obstacle timing are checked in germany_reactions.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Effect = Drive.GermanyReaction
const DT := 1.0/120
const EXPLOSIONS := {10:2270,17:3232}
const PUSHES := {13:2690,19:4180,24:5270}
var drive: Drive
var layout := Drive.Germany.new()
var mirror := false
var blasts := 0

func place(d: float, x := 0.0) -> void:
	var pose := layout.frame(d).translated_local(Vector3.RIGHT*x)
	var heading := pose.basis.get_euler().y
	if mirror:
		pose.origin.x *= -1
		heading *= -1
	drive.place_on_road(pose.origin,Vector3.UP,heading,30)
	var slot := drive.level.surface_grid.contact(pose.origin,mirror,true).z
	drive.car.flight.steering_slot = roundi(slot)
	drive.car.systems.shield_until = 0
	drive.last_contact = pose.origin
	drive.air = 0

func check_return(path, d: int) -> void:
	if not path or path.target<0:
		check(false,"Rücksetzpunkt fehlt "+str(d))
		return
	var pose := layout.frame(d)
	var center := drive.level.centers[path.target]
	var hit := drive.level.surface_grid.contact(center,mirror,true)
	if mirror:
		center.x *= -1
	var ahead := (center-pose.origin).dot(-pose.basis.z)
	check(ahead>(20 if d==2270 else 6) and hit.x>=0 and hit.x<30 and absf(hit.y-center.y)<1,
			"Rückkehr auf der Straße hinter dem Hindernis "+str(d))

func push(id: int, x: float) -> void:
	var d: int = PUSHES[id]
	place(d,x)
	var car := drive.car
	var origin := car.position
	var count := car.systems.explosions
	var side := layout.frame(d).basis.x*Vector3(-1 if mirror else 1,1,1)
	drive.reaction.start(id,car.transform,side,layout.width(d))
	for tick in 100:
		drive._update_drive(DT)
		if tick==20:
			check(car.visible and car.freeze and not drive.returning and car.position.distance_to(origin)>.5,
				"Erst sichtbar über die Bande schieben "+str(id))
		if drive.returning:
			break
	check(drive.returning!=null and not car.visible and car.systems.explosions==count+1,"Genau eine Explosion "+str(id))
	check_return(drive.returning,d)
	if drive.returning:
		var crash := car.systems.crash_position
		var surface := drive.level.surface_grid.contact(crash,mirror,true)
		if id==19:
			check((crash-origin).dot(car.basis.z)>8,"Rückstoß vor den Torturm")
		check((surface.x<0 or surface.x>=30) and drive.returning.blast!=null and not drive.returning.avalanche,
				"Feuerball erst neben der Strecke "+str(id))
		for i in 400:
			drive._update_drive(DT)
			if not drive.returning:
				break
		check(not drive.returning and car.visible and not car.freeze and not car.systems.wrecked,"Wieder auf der Straße")

func player() -> void:
	for id: int in PUSHES:
		for x: float in [-3.0,0.0,3.0]:
			push(id,x)
	place(2045)
	var car := drive.car
	var facing := car.basis.z
	var approach := car.classic_speed()
	drive.reaction.start(9,car.transform,car.basis.x,layout.width(2045))
	drive._obstacle_step(DT)
	check(is_equal_approx(car.classic_speed(),approach*Effect.SLOW_FACTOR) and not car.freeze
			and facing.is_equal_approx(car.basis.z) and not drive.reaction.active(),"Nasses Holz bremst ohne Drehung")
	for id: int in EXPLOSIONS:
		var d: int = EXPLOSIONS[id]
		place(d)
		var origin := car.position
		var count := car.systems.explosions
		drive.reaction.start(id,car.transform,car.basis.x,layout.width(d))
		drive._update_drive(DT)
		check(drive.returning!=null and drive.returning.blast!=null and not car.visible
				and car.systems.explosions==count+1 and car.systems.crash_position.is_equal_approx(origin),
				"Sofortiger Feuerball am Trefferort "+str(id))
		check_return(drive.returning,d)
		for i in 400:
			if not drive.returning:
				break
			drive._update_drive(DT)
		check(not drive.returning and car.visible and not car.freeze and car.systems.explosions==count+1,
				"Genau eine Explosion mit Rücksetzung "+str(id))
	place(5736)
	facing = car.basis.z
	drive.reaction.start(27,car.transform,car.basis.x,layout.width(5736))
	for i in 90:
		drive._update_drive(DT)
		if i==36:
			check(absf(facing.dot(car.basis.z))<.08 and car.freeze,"Drehung durchläuft 90 Grad")
		if not drive.reaction.active():
			break
	check(facing.dot(car.basis.z)<-.9999 and not car.freeze and car.visible,"Wagen um 180 Grad gedreht")
	place(1073)
	var speed := car.classic_speed()
	drive.reaction.start(2,car.transform,car.basis.x,layout.width(1073))
	drive._obstacle_step(DT)
	check(is_equal_approx(car.classic_speed(),speed*Effect.SLOW_FACTOR) and not car.freeze,"Kurzer Tempoverlust")
	place(4718)
	drive.reaction.start(21,car.transform,car.basis.x,layout.width(4718))
	drive._update_drive(DT)
	check(car.flattened() and car.shell.scale.y<drive.shell_scale.y*.3,"Platter Wagen nach Steinschlag")
	car.systems.tick = car.systems.flattened_until
	drive._release()
	drive._flat_model()
	check(not car.flattened() and car.shell.scale.is_equal_approx(drive.shell_scale),"Karosserie erholt sich")
	drive.reaction.start(27,car.transform,car.basis.x,10)
	drive._update_drive(DT)
	drive.restore()
	check(not drive.reaction.active() and not car.freeze,"Manueller Reset während der Drehung")

func rivals() -> void:
	var field := Field.new()
	field.setup(drive.level,drive.fleet,0,false,2)
	field.impact.connect(func(_point,_water): blasts+=1)
	var node := field.cars[1]
	var state := field.effects[1]
	var reaction := state.reaction
	field.speed[1] = 30
	reaction.start(9,node.transform,node.basis.x,12)
	field._attraction(1)
	check(is_equal_approx(field.speed[1],30*Effect.SLOW_FACTOR) and not reaction.active(),"Nasses Holz bremst auch die KI")
	var facing := node.basis.z
	reaction.start(27,node.transform,node.basis.x,12)
	field._attraction(1)
	for i in 60:
		if reaction.active():
			field._reaction_step(1,Field.STEP)
	check(facing.dot(node.basis.z)<-.9999 and not reaction.active(),"Drehung der KI")
	reaction.start(21,node.transform,node.basis.x,12)
	field._attraction(1)
	check(state.flat>0,"Platte KI")
	place(4180)
	node.transform = drive.car.transform.translated(Vector3.DOWN*drive.car.height)
	state.flight.steering_slot = drive.car.flight.steering_slot
	var before := blasts
	reaction.start(19,node.transform,node.basis.x*(-1 if mirror else 1),15)
	field._attraction(1)
	for i in 55:
		if reaction.active():
			field._reaction_step(1,Field.STEP)
		if i==12:
			check(blasts==before and node.visible,"KI bleibt beim Herausschieben sichtbar")
	check(blasts==before+1 and state.returning!=null and not node.visible,"KI explodiert nach dem Schub")
	check_return(state.returning,4180)
	for id: int in EXPLOSIONS:
		var d: int = EXPLOSIONS[id]
		place(d)
		var slot := 2 if id==10 else 3
		var other := field.cars[slot]
		other.transform = drive.car.transform.translated(Vector3.DOWN*drive.car.height)
		field.effects[slot].flight.steering_slot = drive.car.flight.steering_slot
		before = blasts
		field.effects[slot].reaction.start(id,other.transform,other.basis.x,layout.width(d))
		field._attraction(slot)
		check_return(field.effects[slot].returning,d)
		check(blasts==before+1 and field.effects[slot].returning!=null and not other.visible
				and not field.bodies[slot].active,"KI explodiert sofort bei Kontakt "+str(id))
	for i in range(1,field.cars.size()):
		field.cars[i].free()

func run() -> void:
	drive = Drive.new()
	drive.race.save_path = "user://blitz-effects.cfg"
	root.add_child(drive)
	drive.set_physics_process(false)
	drive.set_process(false)
	for reflected in [false,true]:
		mirror = reflected
		check(drive.choose(Drive.Level.GERMANY,mirror,3),"Deutschland laden")
		await physics_frame
		drive.weather.enabled = false
		player()
		rivals()
	drive.free()
	print("Autobahnland | Fahrzeugreaktionen | Fehler ",failures)
	quit(1 if failures else 0)
