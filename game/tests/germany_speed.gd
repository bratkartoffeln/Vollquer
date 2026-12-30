extends "res://tests/course.gd"
## One unopposed lap per model, class and direction, using the normal
## 72 Hz rival physics. Optionally select -- --class=2 or add --shortcuts
## to request the four shortcuts offered to computer drivers.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
var drive: Drive
var short := false
var returns := 0
var impacts := 0

func run() -> void:
	var args := OS.get_cmdline_user_args()
	short = "--shortcuts" in args
	var classes := range(4)
	for arg in args:
		if arg.begins_with("--class="):
			classes = [int(arg.get_slice("=",1))]
	drive = Drive.new()
	drive.race.save_path = "user://blitz-speed.cfg"
	root.add_child(drive)
	drive.set_process(false)
	drive.set_physics_process(false)
	for mirror in [false,true]:
		if not drive.choose(Drive.Level.GERMANY,mirror,3):
			check(false,"Autobahnland laden")
			break
		await physics_frame
		drive.car.hide()
		drive.car.freeze = true
		drive.weather.enabled = false
		drive.level.actors.clear()
		Drive.Germany.update_bridge(drive.level,0)
		# Change only the probability, leaving the timing gates, physical
		# junctions and tyre-based correction of the driver's plan intact.
		var choices := drive.level.decisions
		for i in range(1,choices.size(),6):
			choices[i] = 100 if short else 0
		drive.level.decisions = choices
		for skill: int in classes:
			for model in drive.fleet.names.size():
				_lap(model,skill)
	drive.free()
	print("Autobahnland | Geschwindigkeiten | Abkürzungen ",short," | Fehler ",failures)
	quit(1 if failures else 0)

func _line(field: Field, label: String) -> void:
	drive.race.focus = 1
	drive._show_ideal_line(true,drive.camera.terrain)
	var ribbon := drive.debug_line
	var top := field.effects[1].driver.motor.max_speed()
	check(ribbon.vehicle==field.models[1] and ribbon.visible,"Fahrzeug der Ideallinie "+label)
	check(ribbon.path.size()==field.line.points.size()-1 and ribbon.speeds.size()==ribbon.path.size(),
			"Länge der Ideallinie "+label)
	for i in ribbon.path.size():
		if not ribbon.path[i].is_finite() or not (ribbon.speeds[i]>0 and ribbon.speeds[i]<=top+.001):
			check(false,"Ungültiges Geschwindigkeitsprofil "+label+" Tor "+str(i))
			break
	drive.race.focus = 0
	drive._show_ideal_line(false,drive.camera.terrain)

func _lap(model: int,skill: int) -> void:
	var level := drive.level
	var fleet := drive.fleet
	var order := fleet.rival_order
	fleet.rival_order = order.duplicate()
	fleet.rival_order[skill*10] = model
	var field := Field.new()
	field.setup(level,fleet,5 if model!=5 else 3,false,skill)
	fleet.rival_order = order
	field.lap_limit = 1
	while field.order.size()>2:
		field.cars[field.order.pop_back()].hide()
	drive.race.field = field
	var label := "%d %d %d" % [skill,model,int(level.reflected)]
	check(field.models[1]==model,"Fahrzeug im Startfeld "+label)
	_line(field,label)
	var effect := field.effects[1]
	var brakes := 0
	var slow := 0
	var jumps := 0
	var branches := 0
	returns = 0
	impacts = 0
	field.impact.connect(func(_at,_water): returns+=1)
	field.rail_sound.connect(func(_at,closing):
		if closing>15:
			impacts+=1)
	for tick in 72*330:
		field.advance(Field.STEP,level,drive.car,skill,false)
		if effect.driver.brake:
			brakes += 1
		if field.progress[1]>112.5 and effect.measured_speed*3.6<65:
			slow += 1
		if effect.flight.jump>=0 and effect.flight.jump<7:
			jumps |= 1<<effect.flight.jump
		if effect.section<0:
			for road in field.line.roads:
				if road.bit and -effect.section>road.first+4 and -effect.section<road.exit-4:
					branches |= road.bit
		if field.finish_times[1]>0:
			break
	check(field.racers[1].laps==1 and field.finish_times[1]>0,"Rundenwertung "+label)
	check(returns==0,"Rücksetzung auf freier Strecke "+label)
	if not short:
		check(brakes*Field.STEP<.08*field.finish_times[1],"Bremszeit unter 8 % "+label)
	print("Tempo ",label," ",snappedf(field.finish_times[1],.01)," ",brakes," ",slow," ",impacts,
			" ",returns," ",jumps," ",branches)
	drive.race.field = null
	for i in range(1,field.cars.size()):
		field.cars[i].free()
