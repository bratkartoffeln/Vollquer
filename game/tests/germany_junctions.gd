extends "res://tests/course.gd"
## Exercise the serialized Jolt surfaces and Classic's 72 Hz tyre and
## wall probes independently, without using the generator's opening flags.
const Course = preload("../classic/germany/course.gd")
const Model = preload("../classic/germany/model.gd")
const Drive = preload("../tracks/drive.gd")
const Flight = preload("../tracks/flight.gd")
const BODY_HEIGHT := Vector3.UP*.7
var layout := Course.new()
var drive: Drive
var space: PhysicsDirectSpaceState3D
var car := Flight.new()
var mass: float
var axis := Vector3.ONE
var roads := 0
var walls := 0
var frontal := 0

func run() -> void:
	drive = Drive.new()
	drive.race.save_path = "user://blitz-junctions.cfg"
	root.add_child(drive)
	drive.set_process(false)
	for mirror in [false,true]:
		if not drive.choose(Drive.Level.GERMANY,mirror):
			check(false,"Autobahnland laden")
			break
		drive.level.actors.clear()
		axis.x = -1 if mirror else 1
		space = drive.get_world_3d().direct_space_state
		Course.update_bridge(drive.level,0.0)
		await physics_frame
		await physics_frame
		if not mirror:
			check_decks(drive.level.get_node("Terrain"))
		endpoints()
		configure(0)
		landing_edges()
		for branch in range(1,layout.lengths.size()):
			var fork: Array = Course.FORKS[branch-1]
			if branch!=4: # The full castle loop includes its own junction.
				scan(0,fork[0]-12,fork[1]+12)
			scan(branch,0,layout.lengths[branch])
		scan(0,3596,4656)
		Course.update_bridge(drive.level,5.0)
		await physics_frame
		await physics_frame
		scan(0,4130,4160,5.0)
	drive.queue_free()
	await process_frame
	print("Deutschland | Bodenproben ",roads," | Bandenproben ",walls," | Frontalproben ",frontal," | Fehler ",failures)
	quit(1 if failures else 0)

# Physical tyre strips must overlap at a fork. The visible asphalt,
# boards or paving must cover the same area exactly once. Sample away
# from shared triangle edges and ignore the painted lane markings.
func check_decks(terrain: MeshInstance3D) -> void:
	var cells := {}
	var hits := {}
	for branch in range(1,layout.lengths.size()):
		for i in floori(layout.lengths[branch]*3):
			var d := (i+.41)/3.0
			var pose := layout.frame(d,branch)
			for lane in range(-4,5):
				var p := pose*Vector3((lane+.035)*layout.width(d,branch)*.115,0,0)
				var key := Vector2i(floori(p.x*.25),floori(p.z*.25))
				if not cells.has(key):
					cells[key] = PackedVector3Array()
				cells[key].append(p)
				hits[p] = 0
	_check_strip(terrain,cells,hits)
	var decks := terrain.find_children("Deck_*","MeshInstance3D",false,false)
	check(decks.size()>1,"Fahrbelag in Abschnitte geteilt")
	for deck: MeshInstance3D in decks:
		_check_strip(deck,cells,hits)
	for p: Vector3 in hits:
		if hits[p]!=1:
			check(false,"Sichtbare Fahrbahnen %d bei %s" % [hits[p],p])
	print("Abzweige | ",hits.size()," Sichtproben")

func _check_strip(terrain: MeshInstance3D,cells: Dictionary,hits: Dictionary) -> void:
	var data := terrain.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
	for i in range(0,ids.size(),3):
		if tags[ids[i]].y==Model.PAINT:
			continue
		var a := vertices[ids[i]]
		var b := vertices[ids[i+1]]
		var c := vertices[ids[i+2]]
		var lo := a.min(b).min(c)*.25
		var hi := a.max(b).max(c)*.25
		for x in range(floori(lo.x),floori(hi.x)+1):
			for z in range(floori(lo.z),floori(hi.z)+1):
				for p: Vector3 in cells.get(Vector2i(x,z),[]):
					if Geometry3D.segment_intersects_triangle(p-Vector3.UP,p+Vector3.UP,a,b,c)!=null:
						hits[p] += 1

func configure(model: int) -> void:
	car.configure(drive.fleet.meshes[model*5].get_aabb(),drive.level)
	mass = drive.fleet.spec(model).kg

# Detect the actual tips at the narrow end of each island. A car that
# straddles both edges may have all four wheels on road until too late.
func endpoints() -> void:
	var links := {}
	for edge: Array in drive.level.guardrails.indexed:
		for i in 2:
			var p: Vector3 = edge[i]
			if not links.has(p):
				links[p] = []
			links[p].append((edge[1-i]-p).slide(Vector3.UP).normalized())
	var tips := 0
	var open := 0
	for p: Vector3 in links:
		var arms: Array = links[p]
		if arms.size()==1:
			open += 1
			var jump := drive.level.lips[-1].distance_to(p)
			var landing := drive.level.landings[-1].distance_to(p)
			check(minf(jump,landing)<12,"Offenes Bandenende bei "+str(p))
		elif arms.size()==2 and arms[0].dot(arms[1])>.2:
			tips += 1
			var bisector: Vector3 = (arms[0]+arms[1]).normalized()
			for model: int in [0,5]:
				configure(model)
				for speed: float in [15,28,40]:
					frontal += 1
					check(impact(p,bisector,6,speed),"Trennspitze "+str([p,model,speed]))
	check(open==4 and tips==2*Course.FORKS.size(),"Vier Enden am Talsprung und zwölf Trennspitzen, gefunden "+str([open,tips]))

# Advance through the normal sensor and impulse path. A wall must stop
# the car by the tick in which its centre crosses the barrier.
func impact(point: Vector3, direction: Vector3, distance: float, speed: float) -> bool:
	var yaw := Basis.looking_at(direction).get_euler().y
	var velocity := direction*speed
	var at := point-direction*distance
	car.reset()
	for tick in ceili(distance/(speed*Flight.STEP)):
		var prior := at
		at += velocity*Flight.STEP
		if car.guardrail(drive.level,prior,at,yaw,mass,velocity,0,Flight.STEP):
			return true
	return false

# Probe above the road, outside ordinary rail height. The vehicle
# must meet the side of the landing before its centre crosses it.
func landing_edges() -> void:
	for jump in Course.LANDINGS.size():
		var landing: int = Course.LANDINGS[jump]
		var approach: int = Course.RAMPS[jump]-26
		var exit_zone := landing+(170 if jump==Course.LANDINGS.size()-1 else 98)
		for d in [approach,landing-6,landing+2,landing+22,landing+54,exit_zone]:
			var frame := layout.frame(d)
			var forward := -frame.basis.z*axis
			for side in [-1,1]:
				var lateral: Vector3 = frame.basis.x*axis*side
				if not layout.gap(d):
					var from := frame.origin*axis+Vector3.UP*3
					var ray := PhysicsRayQueryParameters3D.create(from,from+lateral*(layout.width(d)*.5+.4),4)
					var wall := not space.intersect_ray(ray).is_empty()
					check(wall==layout.rail(d,side),"Erhöhte Sprungbande "+str([jump,d,side]))
					if not wall:
						continue
				var velocity := forward*35+lateral*22
				var at := frame.origin*axis+Vector3.UP*5+lateral*layout.width(d)*.5
				car.reset()
				car.yaw = Basis.looking_at(velocity).get_euler().y
				var contact := false
				for tick in range(12,-1,-1):
					var p := at-velocity*Flight.STEP*tick
					if car.landing_rail(drive.level,jump,p-velocity*Flight.STEP,p,velocity,
							(13-tick)*Flight.STEP,mass,Flight.STEP,true):
						contact = true
						break
				check(contact,"Flugbegrenzung "+str([jump,d,side,drive.level.reflected]))

func supported(p: Vector3, tolerance: float) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP,1)
	var hit := space.intersect_ray(ray)
	var surface := drive.level.surface_grid.contact(p,drive.level.reflected,true)
	return not hit.is_empty() and absf(hit.position.y-p.y)<tolerance \
			and surface.x>=0 and surface.x<30 and absf(surface.y-p.y)<tolerance

# Sample every half station including the two shoulders. A missing
# wall is legitimate only where a second drivable surface continues.
func scan(branch: int, start: float, end: float, clock := 0.0) -> void:
	for i in ceili((end-start)*2):
		var d := minf(start+i*.5+.25,end)
		var frame := layout.frame(d,branch)
		var center := frame.origin*axis
		if branch:
			# Extended jump guides must leave both mouths of every
			# shortcut open, including above the normal collision mesh.
			var airborne := center+Vector3.UP*5
			var velocity := -frame.basis.z*axis*20
			car.reset()
			car.yaw = Basis.looking_at(velocity).get_euler().y
			var hit := car.rail(drive.level,airborne-velocity*Flight.STEP,airborne,
					velocity,Flight.STEP,mass,Flight.STEP,true)
			check(not hit,"Freie Abkürzung im Flug "+str([branch,d,drive.level.reflected]))
		var deck := d>=4136 and d<4152
		if deck:
			center.y += (d-4136)*Course.MAP_SCALE*Course.Y*tan(Course.bridge_angle(clock))
		var right := frame.basis.x*axis
		var radius := layout.width(d,branch)*.5
		for lane: float in [-.94,-.5,0,.5,.94]:
			roads += 1
			if not supported(center+right*(radius*lane),.05 if deck else .33):
				check(false,"Boden oder Reifen "+str([branch,d,lane]))
		for side: int in [-1,1]:
			var direction := right*side
			var from := center+BODY_HEIGHT
			var ray := PhysicsRayQueryParameters3D.create(from,from+direction*(radius+.3),4)
			var rail := space.intersect_ray(ray)
			if rail.is_empty():
				if not supported(center+direction*(radius+.19),.33):
					check(false,"Offener Rand "+str([branch,d,side]))
				continue
			walls += 1
			var point: Vector3 = rail.position-BODY_HEIGHT
			if center.distance_to(point)<radius-.15 or not impact(point,direction,2.6,15):
				check(false,"Bandenstoß "+str([branch,d,side]))
