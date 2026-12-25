extends RefCounted
## Rules shared between human and AI drivers in the free race.
const Director = preload("director.gd")
const Track = preload("../drive/kranbogen.gd")
const Car = preload("../drive/kiesel.gd")
const Frame = preload("input_frame.gd")
const Systems = preload("systems.gd")
const HZ := Director.HZ
const SPACING := 4.0
const PAD_RADIUS := 1.65
const Press = preload("press.gd")
var press: Press
const Spool = preload("spool.gd")
var spools: Array[Spool] = []
var race: Director
var cars: Array[Car]
var gates: Array[Transform3D] = []
var sectors: Array[int] = []
var excluded := PackedVector3Array()
var rows: Array = []
var pads: Array[Dictionary] = []
var previous := PackedVector3Array()
var names := ["Leer"]
var durations := [0]
var start_seed: int

func _init(rules: Director, field: Array[Car], track: Track, items: Array, value: int) -> void:
	race = rules
	cars = field
	start_seed = value
	for i in range(1,9):
		for item: Dictionary in items:
			if item.id == "P%02d" % i:
				names.append(item.name)
				durations.append(roundi(item.seconds*HZ))
	for d in race.drivers:
		d.systems = Systems.new()
		cars[d.slot].systems = d.systems
		previous.append(cars[d.slot].position)
	for node in track.plan.pickups_nodes:
		gates.append(track.frame(int(node)))
	gates.append(track.frame(int(track.plan.service_node)))
	sectors.assign([4,1,2] if track.reverse else [0,3,2])
	for gate in race.gates:
		excluded.append(gate.origin)
	for grid in track.grid:
		excluded.append(grid.origin)
	excluded.append(gates[2].origin)
	for lap in race.target:
		var choices := []
		for row in 2:
			var rng := RandomNumberGenerator.new()
			rng.seed = start_seed*137+lap*2+row
			var pool := [1,2,3,4,5,6,7,8]
			var icons := []
			for lane in 3:
				icons.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
			choices.append(icons)
		rows.append(choices)

func key(d: Director.Driver, row: int) -> Vector4i:
	return Vector4i(race.run_id,d.slot,d.laps.size(),row)

static func crossing(gate: Transform3D, a: Vector3, b: Vector3) -> float:
	var before := gate.inverse()*a
	var after := gate.inverse()*b
	if before.z <= 0 or after.z > 0:
		return INF
	var hit := before.lerp(after,before.z/(before.z-after.z))
	return hit.x if hit.y >= -0.5 and hit.y <= 3.0 and absf(hit.x) <= 6.5 else INF

func collect(d: Director.Driver, a: Vector3, b: Vector3) -> void:
	var s := d.systems
	if not active(d) or not d.started:
		return
	for row in 3:
		if d.sector != sectors[row] or s.taken.has(key(d,row)):
			continue
		var x := crossing(gates[row],a,b)
		if not is_finite(x):
			continue
		if row == 2:
			s.service()
		elif s.item == 0:
			# The three trigger strips share a plane. At a shared edge take the lower ID.
			var item := 9
			for lane in 3:
				if absf(x-(lane-1)*SPACING) <= 2.0:
					item = mini(item,rows[d.laps.size()][row][lane])
			if item == 9:
				continue
			s.item = item
			s.collected += 1
			s.note("Extra   ·   "+names[item])
		else:
			continue
		s.taken[key(d,row)] = true

func active(d: Director.Driver) -> bool:
	return race.tick >= d.protected_until and d.finish == INF and not d.dnf

func target(d: Director.Driver, radio: bool) -> int:
	var car := cars[d.slot]
	var best := -1
	var distance := 18.0 if radio else 12.0
	var cosine := cos(deg_to_rad(20 if radio else 25))
	for other in race.drivers:
		if other == d or not active(other) or race.tick < other.systems.immune_until:
			continue
		var rival := cars[other.slot]
		var delta := rival.position-car.position
		var gap := delta.length()
		if gap > distance or delta.normalized().dot(-car.basis.z) < cosine:
			continue
		if radio and best >= 0 and not race.ahead(other,race.drivers[best]):
			continue
		var ray := PhysicsRayQueryParameters3D.create(car.position,rival.position,6,[car.get_rid()])
		var hit := car.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.get("collider") != rival:
			continue
		best = other.slot
		if not radio:
			distance = gap
	return best

func use(d: Director.Driver) -> bool:
	var s := d.systems
	var now := race.tick
	if not active(d) or s.item == 0 or s.last_action == now:
		return false
	s.last_action = now
	if s.item in [4,5,6] and now < 5*HZ:
		s.note("Angriffe ab 5 s")
		return false
	var car := cars[d.slot]
	var until := now+int(durations[s.item])
	match s.item:
		1:
			s.energy = minf(100,s.energy+45)
		2:
			if s.repair(20,false) == 0:
				s.note("Kein Schaden")
				return false
		3:
			s.shield_until = until
		4:
			var at := car.position+car.basis.z*3.0
			for node in excluded:
				if node.distance_squared_to(at) < 100:
					s.note("Sperrzone")
					return false
			var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP,at-Vector3.UP*2,1)
			var ground := car.get_world_3d().direct_space_state.intersect_ray(ray)
			if ground.is_empty():
				return false
			pads.append({"owner":d.slot,"at":ground.position+Vector3.UP*0.06,
				"armed":now+72,"end":until})
		5,6:
			var slot := target(d,s.item == 6)
			if slot < 0:
				s.note("Kein freies Ziel")
				return false
			var victim := cars[slot]
			if not victim.systems.block_attack():
				if s.item == 5:
					var direction := car.basis.x
					if direction.dot(victim.position-car.position) < -0.0001:
						direction = -direction
					victim.apply_central_impulse(direction*2.0*victim.mass)
					victim.systems.note("Luftstoß   ·   2 m/s")
				else:
					victim.systems.jam_until = until
					victim.systems.note("Funkstille   ·   Schub gesperrt")
		7:
			s.grip_until = until
		8:
			s.wind_until = until
	s.note(names[s.item]+" eingesetzt")
	s.item = 0
	s.used += 1
	return true

func trigger_pads() -> void:
	for i in range(pads.size()-1,-1,-1):
		var pad := pads[i]
		if race.tick >= pad.end:
			pads.remove_at(i)
			continue
		if race.tick < pad.armed:
			continue
		var best := INF
		var victim: Systems
		for d in race.drivers:
			if d.slot == pad.owner or not active(d) or race.tick < d.systems.immune_until:
				continue
			var a := previous[d.slot]
			var b := cars[d.slot].position
			var t := 0.0
			if a.distance_squared_to(pad.at) > PAD_RADIUS*PAD_RADIUS:
				var hit: Variant = Geometry3D.segment_intersects_sphere(a,b,pad.at,PAD_RADIUS)
				if hit == null or hit.is_empty():
					continue
				t = a.distance_to(hit[0])/a.distance_to(b)
			if t < best:
				best = t
				victim = d.systems
		if victim:
			if not victim.block_attack():
				victim.glue_until = race.tick+HZ
				victim.note("Klebepad   ·   Haftung −15 %")
			pads.remove_at(i)

func step(commands: Array[Frame]) -> void:
	if race.tick < 0:
		return
	for d in race.drivers:
		d.systems.tick = race.tick
	trigger_pads()
	for d in race.drivers:
		var car := cars[d.slot]
		var frame := commands[d.slot]
		var s := d.systems
		if active(d):
			# A full slot at the crossing leaves the row untouched. A newly
			# collected item cannot be spent retroactively by this frame.
			var requested := frame.item and s.item != 0
			if s.arcade:
				for spool in spools:
					spool.step(car,previous[d.slot],d.slot,d.laps.size())
				Spool.flight(car)
				press.step(car,d.slot)
			collect(d,previous[d.slot],car.position)
			if requested:
				use(d)
		previous[d.slot] = car.position
	# Resolve attacks for every seat before any engine gets torque this tick.
	for d in race.drivers:
		var car := cars[d.slot]
		var frame := commands[d.slot]
		var ground := false
		for wheel in car.wheels:
			if frame.boost:
				wheel.force_raycast_update()
			if wheel.is_colliding():
				ground = true
				break
		d.systems.power(frame.boost and active(d),ground and active(d),car.linear_velocity.length()*3.6)
