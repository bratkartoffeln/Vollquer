extends "res://tests/course.gd"
## Exercise the serialized Jolt surfaces and Classic's 72 Hz tyre and
## wall probes independently, without using the generator's opening flags.
const Course = preload("../classic/germany/course.gd")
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
			check(false,"Bratwurst Blitz laden")
			break
		drive.level.actors.clear()
		axis.x = -1 if mirror else 1
		space = drive.get_world_3d().direct_space_state
		Course.update_bridge(drive.level,0.0)
		await physics_frame
		await physics_frame
		endpoints()
		configure(0)
		for branch in range(1,layout.lengths.size()):
			var fork: Array = Course.FORKS[branch-1]
			if branch!=4: # The full castle loop below includes the dungeon fork.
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
	check(open==4 and tips==10,"Vier Enden am Talsprung und zehn Trennspitzen, gefunden "+str([open,tips]))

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
