extends "res://tests/course.gd"
## Run against the converted project at --fixed-fps 120.
## --full covers every model, --field adds two three-lap races.
## --lap substitutes uninterrupted player laps for isolated jumps.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Course = preload("../classic/germany/course.gd")
var drive: Drive
var layout := Course.new()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	drive = Drive.new()
	drive.race.save_path = "user://blitz-driving.cfg"
	root.add_child(drive)
	drive.set_process(false)
	for mirror in [false,true]:
		if not drive.choose(Drive.Level.GERMANY,mirror):
			check(false,"Autobahnland im konvertierten Projekt nicht geladen")
			break
		await physics_frame
		await physics_frame
		print("Spiegel ",mirror," | Länge ",drive.free_line.length," m | Rücksetzpunkte ",drive.level.centers.size())
		routes()
		descent(mirror)
		if "--field" in args:
			race(3)
			if "--full" in args:
				for first in [0,4,8]:
					# Start each grid with a fresh clock and fresh props. An
					# event in the previous race can lie in this one's future.
					if not drive.choose(Drive.Level.GERMANY,mirror):
						check(false,"Neues Startfeld")
						break
					await physics_frame
					race(1,first)
		# Isolate the jumps and both arms of each fork from unrelated
		# obstacles. Advance the moving deck to a known phase by hand.
		drive.weather.enabled = false
		drive.level.actors.clear()
		Course.update_bridge(drive.level,0)
		var settings := drive.preferences
		drive.preferences = null
		var models := range(11) if "--full" in args else [5]
		for model: int in models:
			drive.spawn(3+model)
			await physics_frame
			if "--lap" in args:
				await lap()
				continue
			if model==5:
				for k in range(1,layout.lengths.size()):
					var road := drive.free_line.roads[k]
					# The castle service road forks halfway around the tight castle bend.
					var target := 23.0 if k==4 else 28.0
					var longer := await passage(road,0,target)
					var shorter := await passage(road,road.bit,target)
					print("Abzweig ",k," | Gewinn ",snappedf(longer-shorter,0.01)," s")
					check(shorter>0 and longer>shorter,"Zeitgewinn "+str(k))
			for j in 7:
				var normal := await jump(j,false)
				if j==6:
					var boosted := await jump(j,true)
					check(boosted>normal+5,"Turbo am Talsprung")
			if model==5:
				# Neither of these launches is on an upper deck. Include a
				# short ramp and the real gap, with both directions of drift.
				for j in [1,6]:
					for side in [-1,1]:
						await jump(j,false,side*20)
		drive.preferences = settings
	drive.queue_free()
	await process_frame
	print("Autobahnland | Fehler ",failures)
	quit(1 if failures else 0)

# Trace all four tyres on the imported mesh at a fixed road speed.
# Stop before the intended launch. One map unit is the tyre effect
# tolerance used by Flight.tyres_clear().
func descent(mirror: bool) -> void:
	var worst := 0.0
	for model in 11:
		var sensor := Drive.Flight.new()
		sensor.configure(drive.fleet.meshes[model*5].get_aabb(),drive.level)
		for kmh in [120,160,200,245]:
			sensor.reset_hill()
			var d := 4510.0
			while d<4900:
				var pose := layout.frame(d)
				var yaw := pose.basis.get_euler().y
				if mirror:
					pose.origin.x *= -1
					yaw *= -1
				var y := sensor.hill_sample(pose.origin,yaw,kmh)
				if not is_finite(y):
					check(false,"Bodenprobe "+str(d))
					return
				sensor.hill_step(y,kmh)
				worst = maxf(worst,sensor.hill_lift())
				d += kmh/3.6*Drive.STEP/Course.MAP_SCALE
	print("Talabfahrt | maximaler Hub ",worst," m")
	check(worst<=Drive.Flight.UNIT,"Bodenkontakt bis zur Anfahrt auf den Talsprung")

func routes() -> void:
	var line := drive.free_line
	var level := drive.level
	var grid := level.surface_grid
	var mirror := level.reflected
	var axis := Vector3(-1,1,1) if mirror else Vector3.ONE
	check(absf(line.length-Course.DISTANCE)<10 and line.roads.size()==7,"Länge und Nebenrouten")
	check(level.lips.size()==7 and line.main.ramps.size()==7,"Sieben Sprungkorridore")
	sawmill()
	var bounds := drive.fleet.footprint(5)
	for i in level.centers.size():
		var pose = level.placement(i,null,0,bounds)
		check(pose!=null and pose.origin.distance_to(level.centers[i])<2,"Rücksetzung "+str(i))
	# The bus has the longest wheel probes. At speed the front probes
	# must not skip the first gate before the rear reaches the last.
	var bus := Field.RivalFlight.new()
	bus.configure(drive.fleet.meshes[5*5].get_aabb(),level)
	for speed: float in [51.0,66.0]:
		var finish := Field.Standing.new(grid.slot_count)
		finish.quarters = 3
		var d := -24.0
		while d<15:
			var pose := line.pose(d,0)
			bus.measure(pose.origin+Vector3.UP*(5*bus.UNIT),pose.basis.get_euler().y,1+speed*3.6/220,true)
			finish.observe(bus.road_slots,true)
			d += speed*Field.STEP
		check(finish.laps==1,"Zielüberfahrt Bus "+str(speed))
	for branch in layout.lengths.size():
		var road := line.roads[branch]
		var standing := Field.Standing.new(grid.slot_count)
		var d := 0.0
		var side := false
		while d<line.length:
			var sample := grid.contact(line.at(d,road.bit),mirror)
			if sample.x>=0 and sample.x<30:
				var slot := int(sample.z)
				if slot<-(road.first+5) and slot>-(road.exit-5):
					side = true
				standing.observe([slot,slot,slot,slot],true)
			d = line.move(d,2,road.bit)
		check(standing.laps==1 and side==bool(branch),"Sektoren und Rundenzählung "+str(branch))
		for pos in layout.stations(branch):
			if layout.gap(pos,branch):
				continue
			# Include the shoulders to catch crossing rail strips at forks.
			var section := layout.frame(pos,branch)
			for lane: float in [-0.42,0.0,0.42]:
				var p := (section*Vector3(lane*layout.width(pos,branch),0,0))*axis
				var hit := grid.contact(p,mirror)
				check(hit.x>=0 and hit.x<30 and absf(hit.y-p.y)<0.33,"Fahrbahn "+str([branch,pos,lane]))
	var tractor := layout.frame(2272)
	var deck := layout.frame(4150).origin*axis
	Course.update_bridge(level,5)
	for x: float in [-2.5,2.5]:
		var surface := grid.contact((tractor*Vector3(x,0,0))*axis,mirror)
		check(surface.x==(Course.MATERIALS.slurry if x>0 else Course.MATERIALS.asphalt),"Güllespur")
	var rise := (4150-4136)*Course.MAP_SCALE*Course.Y*tan(Course.bridge_angle(5))
	check(absf(grid.contact(deck,mirror).y-deck.y-rise)<0.05,"Angehobene Zugbrücke")
	Course.update_bridge(level,0)
	check(absf(grid.contact(deck,mirror).y-deck.y)<0.05,"Abgesenkte Zugbrücke")

# A sliding rear axle can read the other arm in the common entrance.
func sawmill() -> void:
	var field := Field.new()
	field.course = drive.level
	field.line = drive.free_line
	var effect := Field.Reaction.new()
	var chute := field.line.roads[5]
	effect.lock_choice = true
	for mask: int in [0,chute.bit]:
		effect.mask = mask
		var sign := -1 if mask else 1
		effect.flight.steering_slot = -sign*(chute.first+3)
		check(field._steering_slot(effect)==sign*(chute.first+3),"Kurs halten vor der Holzrutsche")
		effect.flight.steering_slot = -sign*(chute.first+6)
		check(field._steering_slot(effect)==effect.flight.steering_slot,"Reifenspur hinter der Trennung")
	var driver := Field.Driver.new()
	driver.track = Field.Level.GERMANY
	driver.backing = true
	driver.stuck = 60
	driver.manoeuvre(chute.first+5,-6,6)
	check(not driver.backing,"Kurzes Zurücksetzen im Sägewerk")
	for d: float in [0,2,-1,1,7,6,9,7]:
		check(not driver.needs_recovery(d,2),"Wiederanfahrt ohne Rücksetzung")
	check(driver.needs_recovery(8,2),"Festgefahrene KI befreien")
	driver.reset()
	check(not driver.needs_recovery(7,2),"Blockade nach Rücksetzung aufheben")

func place(at: Vector3, yaw: float, speed: float) -> void:
	var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*4,at-Vector3.UP*4,1)
	var hit := drive.car.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(),"Anfahrt "+str(at))
	if hit.is_empty():
		return
	drive.restore()
	drive.place_on_road(hit.position,hit.normal,yaw,speed)
	if speed>0:
		drive.car.handling.gear = 2
	drive.car.systems.interrupt_boost()
	drive.car.systems.energy = 100
	drive.camera.reset(yaw)
	drive.camera.ground_y = hit.position.y

# Reproduce the original no-turbo driving test independently of
# the rival braking points. Keep the same speed inputs across builds.
static func _test_speed(d: float) -> int:
	for zone: Array in [
		[380,535,138],[535,800,79],[840,1096,96],[1096,1264,83],
		[1264,1380,151],[1380,1660,105],[1660,1792,86],[1792,2120,153],
		[2120,2230,130],[2230,2360,112],[2360,2700,167],[2700,2810,144],[2810,3030,96],
		[3030,3470,112],[3470,4070,82],[4070,4240,142],[4240,4600,92],
		[4640,4870,125],[4870,4940,175],[5020,5440,96],[5470,5690,118],[5840,6050,78],
		[6050,6630,154],[6630,Course.LOOP-10,105],[Course.LOOP-10,Course.RAMP+6,78]
	]:
		if d>=zone[0] and d<zone[1]:
			return zone[2]
	return 0

# Follow the main line from a standing start. The line supplies a steering
# command and speed limits only. Wheel probes decide the actual lap.
func lap() -> void:
	var car := drive.car
	var line := drive.free_line
	var standing := Field.Standing.new(drive.level.surface_grid.slot_count)
	var pose := line.pose(0,0)
	place(pose.origin,pose.basis.get_euler().y,0)
	var d := 0.0
	var elapsed := 0.0
	var crashes := car.systems.explosions
	for tick in 330*120:
		var v := car.classic_speed()
		var steer := line.run_out_steer(car.transform,d,0,v,car.angular_velocity.y)
		var look := d+12
		var start := Course.STRETCH_FROM*Course.MAP_SCALE
		var end := Course.STRETCH_TO*Course.MAP_SCALE-Course.START_X
		var station := (look+Course.START_X)/Course.MAP_SCALE
		if look<end:
			station = remap(look,start,end,Course.STRETCH_FROM,Course.STRETCH_TO)
		var limit := _test_speed(Course.station(station))
		var target := limit/3.6 if limit else 49.0
		pedals(clampf((target-v)*0.45,0,1),clampf((v-target)*0.22,0,1),steer if drive.jump<0 else 0.0)
		await physics_frame
		standing.observe(car.flight.road_slots,true,drive.jump>=0)
		d = line.project(car.position,d) if tick%4==0 else d+v/120
		if d>line.length:
			elapsed = (tick+1)/120.0
			break
	pedals(0,0,0)
	check(standing.laps==1 and elapsed>0 and car.systems.explosions==crashes,"Spielerrunde "+str(drive.model-3))
	print("Spielerrunde ",drive.model-3," | ",snappedf(elapsed,0.01)," s | Landungen ",car.systems.landings)

# Identical approaches, target speed and finish for both roads.
func passage(road: Field.Line.Road, mask: int, target: float) -> float:
	var line := drive.free_line
	var car := drive.car
	var d := road.lengths[0]-25.0
	var pose := line.pose(d,0)
	place(pose.origin,pose.basis.get_euler().y,target)
	var before := car.systems.explosions
	var side := false
	var elapsed := 0.0
	for tick in 3600:
		var v := car.classic_speed()
		var steer := line.run_out_steer(car.transform,d,mask,v,car.angular_velocity.y)
		pedals(clampf((target-v)*0.45,0,1),clampf((v-target)*0.22,0,1),steer if drive.jump<0 else 0.0)
		await physics_frame
		var slot := car.flight.steering_slot
		if slot<-(road.first+5) and slot>-(road.exit-5):
			side = true
		if tick%2:
			continue
		d = line.project(car.position,d)
		if d>road.lengths[-1]+20:
			elapsed = (tick+1)/120.0
			break
	pedals(0,0,0)
	check(before==car.systems.explosions and elapsed>0 and side==bool(mask),"Durchfahrt "+str([road.bit,mask]))
	return elapsed

func jump(j: int, boost: bool, degrees := 0) -> float:
	var car := drive.car
	var lip := drive.level.lips[j]
	var direction := (drive.level.landings[j]-lip).slide(Vector3.UP).normalized()
	Course.update_bridge(drive.level,5 if j==5 else 0)
	await physics_frame
	var approach := 10 if degrees else (25 if j==6 else 9)
	place(lip-direction*approach,atan2(-direction.x,-direction.z)+deg_to_rad(degrees),52 if degrees else 50)
	var before := car.systems.landings
	var crashes := car.systems.explosions
	pedals(1,0,0)
	for tick in 180:
		if boost and tick==6:
			Input.action_press("boost")
		await physics_frame
		if drive.jump>=0:
			break
	pedals(0,0,0)
	Input.action_release("boost")
	check(drive.jump==j,"Absprung "+str([drive.model-3,j+1]))
	if drive.jump!=j:
		return 0
	var elapsed := 0.0
	var start := drive.takeoff
	for tick in 360:
		await physics_frame
		if drive.jump<0:
			break
		elapsed = drive.elapsed_time
	var span := (car.position-start).slide(Vector3.UP).length()
	if degrees:
		check(drive.flight_hits>0,"Seitlicher Flugkontakt "+str([j+1,degrees,drive.level.reflected]))
	print("Modell ",drive.model-3," | Sprung ",j+1," | Turbo ",boost," | ",snappedf(span,0.1)," m | ",snappedf(elapsed,0.01)," s")
	for tick in 35:
		await physics_frame
	check(car.systems.landings>before and car.systems.explosions==crashes,"Landung "+str([drive.model-3,j+1]))
	if j==6 and not boost:
		check(span>=45 and span<=80 and elapsed>=1.5 and elapsed<=2.5,"Talsprung")
	return span

# An empty human starting box leaves five real rivals. Optional extra
# batches replace the entry list so every car drives a complete lap.
func race(laps: int, first := -1) -> void:
	var level := drive.level
	var fleet := drive.fleet
	var field := Field.new()
	var order := fleet.rival_order
	var n := 5 if first<0 else mini(4,11-first)
	if first>=0:
		fleet.rival_order = order.duplicate()
		for i in n:
			fleet.rival_order[20+i] = first+i
	field.setup(level,fleet,2 if first==4 else 5,false,2)
	fleet.rival_order = order
	field.lap_limit = laps
	while field.order.size()>n+1:
		field.cars[field.order.pop_back()].hide()
	drive.car.freeze = true
	drive.car.hide()
	drive.race.field = field
	drive.weather.enabled = true
	var last := field.progress.duplicate()
	var idle := PackedInt32Array([0,0,0,0,0,0])
	for tick in 72*330*laps:
		var time := tick*Field.STEP
		for actor in level.actors:
			if actor is Drive.Attractions:
				actor.prepare_view(drive)
				actor.move(time,Field.STEP)
		field.advance(Field.STEP,level,drive.car,2,false)
		field.hazards(level,drive.weather,drive.trails,tick)
		if tick%72:
			continue
		var done := true
		for i in range(1,n+1):
			if field.racers[i].laps>=laps:
				continue
			done = false
			idle[i] = idle[i]+1 if absf(last[i]-field.progress[i])<5 else 0
			last[i] = field.progress[i]
			check(idle[i]!=15,"Stillstand Modell %d bei %.1f m" % [field.models[i],last[i]])
		if done:
			break
	for i in range(1,n+1):
		check(field.racers[i].laps==laps,"KI im Ziel "+str(field.models[i]))
		print("KI ",field.models[i]," | ",field.racers[i].laps," Runden | ",snappedf(field.finish_times[i],0.01)," s")
	for i in range(1,field.cars.size()):
		field.cars[i].free()
	drive.race.field = null
