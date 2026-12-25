extends Node3D
## Bridge between the completed Jolt step, the rules and the next input tick.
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
var nose := 0.0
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
	var collider := car.get_child(0) as CollisionShape3D
	nose = collider.shape.size.z*0.5-collider.position.z
	var pose := circuit.track.frame(0).translated_local(Vector3(0,0,nose)) if trial else circuit.track.grid[0]
	_place(pose)
	race.setup(circuit.track,trial,ui.choices[3]+1,PackedVector3Array([_marker()]))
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
	shadow.hide()
	display.hud.hide()
	display.result.hide()
	car.freeze = false
	car.collision_layer = 2
	car.collision_mask = 7

func _marker() -> Vector3:
	return car.global_transform*Vector3(0,0,-nose)

func _place(pose: Transform3D) -> void:
	var hit := circuit.ground(pose.origin)
	var at: Vector3 = hit.get("position",pose.origin)
	car.freeze = true
	car.reset_at(at+Vector3.UP*car.height,0,pose.basis.get_euler().y)

func _occupied(pose: Transform3D) -> bool:
	if circuit.ground(pose.origin).is_empty():
		return true
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = car.get_child(0).shape
	query.transform = pose.translated(Vector3.UP*car.height)*car.get_child(0).transform
	query.collision_mask = 2 | 4
	query.exclude = [car.get_rid()]
	return not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func _outside() -> bool:
	if car.contacts > 0 or not circuit.ground(car.position).is_empty():
		return false
	for w in car.wheels:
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

func step(manual: bool) -> bool:
	if race.phase == Director.Phase.RESULT:
		return false
	var d := race.drivers[0]
	var laps := d.laps.size()
	var resets := d.resets
	race.advance([{"marker":_marker(),"reset":manual or car.position.y < -3,"outside":_outside()}])
	if d.resets != resets:
		_place(race.anchor(d,_occupied))
		d.previous = _marker()
	if race.trial and race.tick > 0:
		_record(d,laps)
	if race.phase == Director.Phase.RESULT:
		car.freeze = true
		shadow.hide()
		display.show_result(race,previous_best,ghost.message)
		return false
	var protected := race.tick >= 0 and race.tick < d.protected_until
	car.collision_layer = 0 if protected else 2
	car.collision_mask = 5 if protected else 7
	car.freeze = race.tick < 0 or race.tick < d.hold_until
	display.update_race(race,ghost.best if race.trial else d.best,ghost.message)
	return not car.freeze
