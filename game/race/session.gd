extends Node3D
## Bridge between the completed Jolt step, the rules and the next input tick.
const Systems = preload("systems.gd")
const Director = preload("director.gd")
const Ghost = preload("ghost.gd")
const Car = preload("../drive/kiesel.gd")
const Circuit = preload("../drive/circuit.gd")
const Display = preload("display.gd")
const Art = preload("../drive/visuals.gd")
var race := Director.new()
var ghost := Ghost.new()
var shadow := Node3D.new()
var previous_best := INF
var previous_pose: Transform3D
const Instruments = preload("instruments.gd")
var instruments: Instruments
const Equipment = preload("equipment.gd")
var equipment: Equipment
const Club = preload("club.gd")
const Line = preload("line.gd")
const Frame = preload("input_frame.gd")
const Data = preload("../scripts/design_data.gd")
var cars: Array[Car] = []
var bots: Array[Club] = []
var lines: Array[Line] = []
var noses := PackedFloat32Array()
var start_seed := 1
var automate := false
var data: Data
var car: Car
var circuit: Circuit
var display: Display
var folder := "user://"
var aids: Array[bool] = []
var running := false
var next_sample := 0

func _ready() -> void:
	add_child(shadow)
	shadow.hide()
	var color := Color("40ffdc66")
	var art := Art.new()
	var material := art.paint(color)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	art.box(shadow,Vector3(1.7,0.5,3.55),Vector3(0,0.16,0),color)
	art.box(shadow,Vector3(1.35,0.55,1.9),Vector3(0,0.7,0.3),color)
	for side: int in [-1,1]:
		for z: float in [-1.1,1.1]:
			art.box(shadow,Vector3(0.26,0.56,0.7),Vector3(side*0.8,-0.16,z),color)
		art.box(shadow,Vector3(0.5,0.08,0.22),Vector3(side*0.52,0.44,-1.6),color)
	for child: MeshInstance3D in shadow.get_children():
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func start(vehicle: Car, road: Circuit, ui: Display, assist: Array[bool]) -> void:
	car = vehicle
	circuit = road
	display = ui
	running = true
	aids = assist
	var trial: bool = ui.choices[0] == 0
	var field: bool = ui.choices[0] >= 2
	var markers := PackedVector3Array()
	if field:
		lines.assign([Line.new(road.track,false),Line.new(road.track,true)])
	var art := Art.new()
	for i in (8 if field else 1):
		var racer := vehicle
		if i > 0:
			racer = Car.new()
			racer.setup(vehicle.model,data.lookup("cars",["V01","V02","V03"][i%3]).value)
			add_child(racer)
			if DisplayServer.get_name() != "headless":
				art.body(racer,i)
		cars.append(racer)
		var collider := racer.get_child(0) as CollisionShape3D
		noses.append(collider.shape.size.z*0.5-collider.position.z)
		var pose := circuit.track.frame(0).translated_local(Vector3(0,0,noses[i])) if trial else circuit.track.grid[i]
		_place(pose,racer)
		markers.append(_marker(i))
		bots.append(Club.new(i,start_seed,lines,racer.position) if field and (i > 0 or automate) else null)
	race.setup(circuit.track,trial,ui.choices[3]+1,markers)
	if ui.choices[0] >= 3:
		equipment = Equipment.new(race,cars,circuit.track,data.catalog.items,start_seed)
		if ui.choices[0] == Display.ARCADE:
			for i in 3:
				equipment.spools.append(Equipment.Spool.new(circuit.track,i))
			equipment.press = Equipment.Press.new(circuit.track)
			for driver in race.drivers:
				driver.systems.arcade = true
				driver.systems.energy = 100
	previous_pose = car.global_transform
	previous_best = INF
	ghost = Ghost.new()
	shadow.hide()
	if trial:
		var setup := "T01-v%d-%d-solo-v1-%s-%s-%d%d%d%d" % [circuit.track.plan.version,
			int(circuit.track.reverse),car.stock_id,car.model,int(aids[0]),int(aids[1]),int(aids[2]),int(aids[3])]
		ghost.open_file(folder,setup)
		previous_best = ghost.best
		ghost.begin(car.global_transform)
		next_sample = Ghost.STRIDE
	display.menu.hide()
	display.result.hide()
	display.hud.show()
	display.update_race(race,previous_best,ghost.message)

func stop() -> void:
	running = false
	if instruments:
		instruments.free()
		instruments = null
	car.systems = null
	equipment = null
	for i in range(1,cars.size()):
		cars[i].free()
	cars.clear()
	noses.clear()
	bots.clear()
	lines.clear()
	shadow.hide()
	display.hud.hide()
	display.result.hide()
	car.freeze = false
	car.collision_layer = 2
	car.collision_mask = 7

func _marker(i: int) -> Vector3:
	return cars[i].global_transform*Vector3(0,0,-noses[i])

func _place(pose: Transform3D, racer: Car) -> void:
	var hit := circuit.ground(pose.origin)
	var at: Vector3 = hit.get("position",pose.origin)
	racer.freeze = true
	racer.reset_at(at+Vector3.UP*racer.height,0,pose.basis.get_euler().y)

func _occupied(pose: Transform3D, racer: Car) -> bool:
	if circuit.ground(pose.origin).is_empty():
		return true
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = racer.get_child(0).shape
	query.transform = pose.translated(Vector3.UP*racer.height)*racer.get_child(0).transform
	query.collision_mask = 2 | 4
	query.exclude = [racer.get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func _outside(racer: Car) -> bool:
	if racer.contacts > 0 or not circuit.ground(racer.position).is_empty():
		return false
	for w in racer.wheels:
		if not circuit.ground(w.global_position).is_empty():
			return false
	return true

func _record(d: Director.Driver, previous_laps: int) -> void:
	var current := car.global_transform
	if d.laps.size() > previous_laps:
		var crossing := previous_pose.interpolate_with(current,clampf(d.lap_start-race.tick+1,0,1))
		if d.laps[-1] > 0:
			ghost.finish(d.laps[-1],crossing)
		ghost.begin(crossing)
		next_sample = Ghost.STRIDE
	var elapsed := race.tick-d.lap_start
	if elapsed >= next_sample:
		ghost.sample(next_sample,previous_pose.interpolate_with(current,1.0-(elapsed-next_sample)))
		next_sample += Ghost.STRIDE
	previous_pose = current
	shadow.visible = elapsed < ghost.best and not ghost.poses.is_empty() and race.tick >= 0
	if shadow.visible:
		shadow.transform = ghost.playback(elapsed)

func step(human: Frame, dt: float) -> bool:
	if race.phase == Director.Phase.RESULT:
		return false
	var d := race.drivers[0]
	var laps := d.laps.size()
	var commands: Array[Frame] = []
	var observations: Array[Dictionary] = []
	var resets := PackedInt32Array()
	# All decisions see the same completed physics step.
	for driver in race.drivers:
		var i := driver.slot
		var racer := cars[i]
		var crash := false
		var frame := bots[i].input(race.tick+1,driver,cars,lines) if bots[i] else human
		if not frame.valid(race.tick+1,i):
			frame = Frame.new(race.tick+1,i)
		if equipment:
			var s := driver.systems
			if s.arcade:
				if racer.contacts >= 2 and racer.basis.y.y > 0.6:
					# The contact count belongs to the position sampled before the Jolt step.
					s.last_road = racer.before_position
				crash = s.wrecked or racer.position.y < -3
				s.wrecked = false
			if racer.basis.y.y < 0 and racer.linear_velocity.length() < 0.6 and race.tick >= driver.hold_until:
				s.inverted += 1
			else:
				s.inverted = 0
			if s.inverted >= 2*Director.HZ:
				frame.reset = true
				frame.item = false
		commands.append(frame)
		resets.append(driver.resets)
		observations.append({"marker":_marker(i),"reset":frame.reset or (racer.position.y < -3 and not crash),"crash":crash,
			"outside":_outside(racer)})
	race.advance(observations)
	if equipment:
		equipment.step(commands)
	for driver in race.drivers:
		var i := driver.slot
		var racer := cars[i]
		var changed := driver.resets != resets[i]
		var wreck := driver.respawning
		if changed and wreck:
			driver.systems.explode(racer.position)
			racer.hide()
		if (changed and not wreck) or (wreck and race.tick == driver.hold_until):
			if equipment and driver.systems.inverted >= 2*Director.HZ:
				driver.reason = "Auf dem Dach"
			var pose: Transform3D
			if wreck and driver.systems.last_road.is_finite():
				# Drop a little behind the last grounded position so no gate is skipped.
				pose = circuit.nearest_frame(driver.systems.last_road).translated_local(Vector3.BACK*3.0)
				if circuit.ground(pose.origin).is_empty():
					pose = race.anchor(driver,_occupied.bind(racer))
			else:
				pose = race.anchor(driver,_occupied.bind(racer))
			_place(pose,racer)
			racer.show()
			driver.respawning = false
			racer.reset_physics_interpolation()
			driver.previous = _marker(i)
			if equipment:
				equipment.previous[i] = racer.position
			if bots[i]:
				bots[i].on_reset(driver.sector)
				if wreck:
					var path := bots[i].line
					bots[i].index = path.nearest(racer.position,0,path.size/2)
		var done := driver.finish != INF or driver.dnf
		var protected := race.tick >= 0 and race.tick < driver.protected_until
		racer.collision_layer = 0 if protected or done else 2
		racer.collision_mask = 0 if done or (wreck and race.tick < driver.hold_until) else (5 if protected else 7)
		racer.freeze = done or race.tick < driver.hold_until
		if done and i > 0:
			racer.hide()
		if not racer.freeze:
			commands[i].apply(racer,dt)
			if bots[i]:
				bots[i].count_passes(race)
	if race.trial and race.tick > 0:
		_record(d,laps)
	if race.phase == Director.Phase.RESULT:
		shadow.hide()
		display.show_result(race,previous_best,ghost.message)
		return false
	display.update_race(race,ghost.best if race.trial else d.best,ghost.message)
	return not car.freeze
