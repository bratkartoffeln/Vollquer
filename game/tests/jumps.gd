extends "res://tests/course.gd"
## Verify every imported pair on the loaded road with the actual car body.
const Drive = preload("../tracks/drive.gd")
const Level = preload("../tracks/level.gd")
const COUNTS := [2,1,2,1,2,2,1]
var drive: Drive
var runs := 0
var short_jumps := 0
var coasting := false

func trial(k: int, slot: int, mirror: bool, speed := 43.0, angle := 0.0, miss := false, gas := false, high := false) -> float:
	var car := drive.car
	var lip := drive.level.lips[k]
	var landing := drive.level.landings[k]
	var direction := (landing-lip).slide(Vector3.UP).normalized()
	var aim := direction.rotated(Vector3.UP,angle)
	var approach := lip-aim*(8 if (gas or speed==43) and angle==0 else 4)
	var ray := PhysicsRayQueryParameters3D.create(approach+Vector3.UP*4,approach-Vector3.UP*4,1)
	var hit := car.get_world_3d().direct_space_state.intersect_ray(ray)
	var name := "%s %d Modell %d Spiegel %s Tempo %s Winkel %s" % [Level.FILES[drive.index],k,slot,mirror,speed,angle]
	name += " HI" if high else " LO"
	check(not hit.is_empty(),"Anfahrt "+name)
	if hit.is_empty():
		return 0
	drive.restore()
	var before := car.systems.landings
	var crashes := car.systems.explosions
	var yaw := atan2(-aim.x,-aim.z)
	drive.place_on_road(hit.position,hit.normal,yaw,speed)
	if high:
		car.handling.gear = 2
	car.systems.energy = 20
	pedals(1 if gas else 0,0,0)
	drive.camera.reset(yaw)
	drive.camera.ground_y = hit.position.y
	for tick in 120:
		await physics_frame
		if drive.jump>=0:
			break
	pedals(0,0,0)
	check(drive.jump==k,"Absprung "+name)
	if drive.jump!=k:
		return 0
	if not drive.level.contact_ids.is_empty():
		check(drive.upper_deck,"Obere Fahrbahn "+name)
	# The first frozen frame already includes a full tick of free travel
	# plus the part of the preceding tick beyond the sampled launch.
	var dt := 1.0/Engine.physics_ticks_per_second
	check(drive.elapsed_time>=dt-1e-8 and drive.elapsed_time<2*dt+1e-8,"Flugzeit am Übergang "+name)
	check((car.position-drive.takeoff).slide(Vector3.UP).length()>0.05,"Vortrieb beim Abheben "+name)
	var phase := car.systems.classic_turbo.phase
	var ticks := 0
	var refill := car.systems.refill_rate*car.systems.factor(3)/Drive.Systems.Turbo.RATE
	var charge := car.systems.energy
	check(drive.flight_velocity.normalized().dot(aim)>0.995,"Richtung "+name)
	var captured := false
	var sampled := false
	var height := drive.takeoff.y
	var initial_drop := drive.drop
	var down := initial_drop
	for tick in 210:
		await physics_frame
		ticks += 1
		# Compare the interpolated trajectory against discrete 72 Hz steps
		# before Jolt starts moving the car on the ground again.
		if drive.jump>=0 and not sampled and drive.elapsed_time>=0.25-1e-8:
			sampled = true
			for i in 18:
				down += 0.2
				height -= down*0.021
			var extra := maxf(0,drive.elapsed_time*72-18)
			check(extra<1,"Zeitpunkt der Flugmessung "+name)
			height -= (down+0.1*(1+extra))*extra*0.021
			var offset := Vector3.ZERO
			for i in range(1,20):
				var fraction := extra if i==19 else 1.0
				var front := Vector3.FORWARD.rotated(Vector3.UP,car.flight.yaw+car.flight.spin*i/72.0)
				var grade := front*tan(car.flight.pitch+0.01*i)+Vector3(front.z,0,front.x)*tan(car.flight.bank)
				offset.x += drive.flight_velocity.x*cos(atan(grade.x))*21.76*0.045/72*fraction
				offset.z += drive.flight_velocity.z*cos(atan(grade.z))*21.76*0.045/72*fraction
			check(absf(car.position.y-height)<0.001,"Fallhöhe "+name)
			if drive.flight_hits==0:
				check((car.position-drive.takeoff).slide(Vector3.UP).distance_to(offset)<0.001,"Flugweite "+name)
		if not folder.is_empty() and not captured and drive.elapsed_time>=0.35:
			captured = true
			await process_frame
			capture("%s-%d" % [Level.FILES[drive.index],k])
		if drive.jump<0:
			break
	var delta := car.position-drive.takeoff
	var distance := delta.slide(Vector3.UP).length()
	check(sampled,"Flugphase "+name)
	# Systems.power advances by one fixed race tick per input.
	var cycles := floori(phase+ticks*Drive.Systems.Turbo.RATE/Drive.Systems.HZ+1e-8)
	var expected := minf(100,charge+cycles*refill)
	check(is_equal_approx(car.systems.energy,expected),"Turbo lädt im Flug "+name)
	check(car.gear==car.handling.gear and car.gear in [1,2],"Fluggang "+name)
	# At the two short uphill approaches the original can still hit
	# the cliff around 40 m/s. A short attempt must end in one recovery.
	var narrow := (drive.index==4 and k==0) or (drive.index==5 and k==1)
	if gas and not high and drive.index==2 and k==1 and speed==42.8:
		check(car.systems.wreck_reason=="Ins Wasser gefallen","Knapp vor der Landekante "+name)
	if speed==43 and angle==0 and not miss:
		if Engine.physics_ticks_per_second==120:
			runs += 1
		# A synthetic start eight metres from the lip in LO gives the
		# Coop negative engine pull. Use the same limits at both rates.
		# These are synthetic inputs, not recorded Windows jumps.
		if gas and not high and slot==0 and (drive.index==1 or (drive.index==2 and k==1)):
			var desert := drive.index==1
			var expected_speed := 37.554 if desert else 37.689
			var expected_drop := -2.844 if desert else -2.428
			check(absf(drive.flight_velocity.length()-expected_speed)<0.02,"Abhebetempo "+name)
			check(absf(initial_drop-expected_drop)<0.02,"Fallrate beim Absprung "+name)
			miss = desert
			if miss:
				check(car.systems.wreck_reason=="Am Felsen abgestürzt","Aufprallort "+name)
		if miss or (car.systems.landings==before and (coasting or (narrow and car.systems.wreck_reason=="Am Felsen abgestürzt"))):
			check(not car.systems.wreck_reason.is_empty() or drive.flight_hits>0,"Aufprall vor dem Rücksetzen "+name)
			if Engine.physics_ticks_per_second==120:
				short_jumps += 1
			miss = true
			print("Zu kurz | ",name," | ",car.systems.wreck_reason)
	if miss:
		for tick in 450:
			await physics_frame
			if car.systems.explosions>crashes and car.visible and car.contacts>=2:
				break
		check(car.systems.landings==before and car.systems.explosions==crashes+1,"Absturz "+name)
		check(car.visible and not car.freeze and car.contacts>=2,"Rückkehr "+name)
		return distance
	check(car.systems.landings==before+1,"Landung "+name)
	# Coasting can put the car on the far road before the route marker
	# (2.54 m in Brazil). It must then cross the marker on its wheels.
	if not coasting:
		check((car.position-landing).dot(direction)>-2,"Gegenseite "+name)
	# The road beyond the ramp can have a second, unmarked crest.
	# Require wheel contact before it and again after the short hop.
	var downhill := drive.index==3 and slot==5 and speed==50 and high
	var first_y := car.position.y
	var peak := 0.0
	var touched := false
	for tick in 40:
		await physics_frame
		peak = maxf(peak,car.position.y-first_y)
		if drive.jump<0 and car.contacts>=2:
			touched = true
	# The long descent in Brazil also extends the rebound when coasting.
	if downhill:
		check(drive.jump==Drive.Flight.CREST and peak>0.75 and peak<1.1,"Rückprall am Gefälle "+name)
		print("Brasilien | Rückprall ",snappedf(peak,0.001)," m")
	var long_descent := drive.index==3
	if long_descent and coasting:
		check(drive.jump==Drive.Flight.CREST and peak>0.4,"Rückprall beim Ausrollen "+name)
	if drive.jump==Drive.Flight.CREST:
		check(touched,"Bodenkontakt vor der nächsten Kuppe "+name)
		for tick in (110 if long_descent else 60):
			await physics_frame
			if drive.jump<0 and car.contacts>=2:
				break
	# A 72 Hz touchdown unfreezes the car. Jolt refreshes wheel contacts
	# in the next 120 Hz step, even when touchdown is on the last tick.
	if drive.jump<0 and car.contacts<2 and car.visible and not car.freeze:
		await physics_frame
	if coasting:
		check((car.position-landing).dot(direction)>0,"Landemarke "+name)
	check(car.systems.landings==before+1,"Nur eine gewertete Landung "+name)
	check(car.visible and drive.jump<0 and car.systems.explosions==crashes and car.contacts>=2,"Radkontakt "+name)
	return distance

func waterfall(mirror: bool) -> void:
	drive.spawn(8)
	await physics_frame
	var short := await trial(0,5,mirror,34.0)
	var long := await trial(0,5,mirror,47.0)
	check(long>short+10,"Tempo bestimmt Flugweite")
	await trial(0,5,mirror,22.0,0.0,true)
	await trial(0,5,mirror,43.0,0.1)
	# One side reaches the cliff, the other only brushes the edge
	# of the road. Neither provides support on both sides.
	await trial(0,5,mirror,43.0,0.4,true)
	await trial(0,5,mirror,43.0,-0.4,true)
	print("Wasserfall | Weiten ",snappedf(short,0.1)," / ",snappedf(long,0.1)," m | Spiegel ",mirror)

# Flight samples from five time trials in the supplied Windows version.
# The first observed airborne state isolates flight from the approach.
func reference(course: int, slot: int, point: Vector3, down: float, nose: float, bank: float,
		speed: Vector3, ticks: int, delta: Vector2, reason: String) -> void:
	var sim := Drive.Flight.new()
	var yaw := atan2(-speed.x,-speed.z)
	sim.start(yaw,0,nose,bank)
	var end := ticks/72.0
	var path := sim.travel(speed,0,end)
	var name: String = Level.FILES[course]+" "+str(slot)+" / "+str(ticks)
	check(Vector2(path.x,path.z).distance_to(delta)<0.001,"Windows-Flugweg "+name)
	var sum := Vector3.ZERO
	var t := 0.0
	while t<end:
		var to := minf(t+1.0/120,end)
		sum += sim.travel(speed,t,to)
		t = to
	check(sum.distance_to(path)<0.001,"120 Hz "+name)
	for mirror in [false,true]:
		var sign_x := -1 if mirror else 1
		check(drive.choose(course,mirror),"Referenzstrecke")
		drive.weather.enabled = false
		drive.spawn(3+slot)
		await physics_frame
		drive.restore()
		var car := drive.car
		drive.takeoff = Vector3(point.x*sign_x,point.y-5*0.021+car.height,point.z)
		car.reset_at(drive.takeoff)
		car.freeze = true
		drive.jump = 0 if course==4 else 1
		drive.upper_deck = true
		drive.elapsed_time = 0
		drive.flight_hits = 0
		drive.flight_path = Vector3.ZERO
		drive.drop = down
		drive.flight_velocity = Vector3(speed.x*sign_x,0,speed.z)
		car.flight.start(yaw*sign_x,0,nose,bank*sign_x)
		for tick in 200:
			await physics_frame
			if drive.jump<0:
				break
		check(drive.jump<0 and car.systems.wreck_reason==reason,"Windows-Aufprall "+name)
		check(car.systems.landings==int(reason.is_empty()),"Windows-Landung "+name)

func comparisons() -> void:
	await reference(2,0,Vector3(-209.189449,-33.210407,87.544107),-1.690997,0.144667,0.085662,
		Vector3(-28.329089,0,-14.229282),55,Vector2(-19.168354,-10.204983),"Ins Wasser gefallen")
	await reference(4,0,Vector3(108.007765,-11.584356,0.384226),-2.109607,0.120253,-0.100068,
		Vector3(-3.505312,0,38.554716),47,Vector2(-2.220292,22.797762),"Am Felsen abgestürzt")
	await reference(5,0,Vector3(75.34469,16.002832,-87.981143),-2.850522,0.108511,0.054367,
		Vector3(31.025671,0,25.377752),41,Vector2(16.538083,13.677672),"")
	await reference(4,0,Vector3(107.996047,-11.583742,0.513696),-2.793787,0.109472,-0.100073,
		Vector3(-4.414733,0,48.557376),52,Vector2(-3.093029,31.527837),"")
	await reference(5,5,Vector3(77.562832,15.934666,-86.157083),-1.442403,0.098642,-0.042747,
		Vector3(36.117649,0,29.54679),35,Vector2(16.816504,13.877879),"")

# Drive the bus off the second ramp on Cape Thor. Vary only the line
# and the start time, so both contacts happen during normal flight.
func volcano(mirror: bool, clock: int, ball: int, lateral := 0.0) -> void:
	var car := drive.car
	var lip := drive.level.lips[1]
	var aim := (drive.level.landings[1]-lip).slide(Vector3.UP).normalized()
	var approach := lip-aim*8
	approach += aim.cross(Vector3.UP)*(-lateral if mirror else lateral)
	var ray := PhysicsRayQueryParameters3D.create(approach+Vector3.UP*4,approach-Vector3.UP*4,1)
	var hit := car.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(),"Anfahrt am Vulkan")
	if hit.is_empty():
		return
	drive.restore()
	drive.level.clock = clock/36.0
	drive.place_on_road(hit.position,hit.normal,atan2(-aim.x,-aim.z),50)
	car.handling.gear = 2
	car.systems.shield_until = 0
	var rocks := drive.level.actors.filter(func(a): return a.kind==300)
	var before := [rocks[0].hits,rocks[1].hits]
	var crashes := car.systems.explosions
	var landings := car.systems.landings
	pedals(1,0,0)
	var airborne := false
	var rise := 0.0
	for tick in 160:
		var previous_y: float = rocks[ball].position.y if ball>=0 else 0.0
		await physics_frame
		if drive.jump==1:
			airborne = true
			pedals(0,0,0)
		elif airborne:
			if ball>=0:
				rise = rocks[ball].position.y-previous_y
			break
	pedals(0,0,0)
	check(airborne and drive.jump<0 and not drive.flipping,"Vulkansprung ohne Geysir-Salto")
	for i in 2:
		check(rocks[i].hits-before[i]==int(i==ball),"Kontakt mit Vulkankugel %d" % i)
	if ball<0:
		check(car.systems.landings==landings+1 and car.systems.explosions==crashes,"Freie Landung über dem Krater")
		return
	print("Vulkankugel ",ball," | Spiegel ",mirror," | Höhenänderung beim Treffer ",rise)
	check(rise>0,"Treffer beim Aufstieg der Vulkankugel")
	check(car.systems.explosions==crashes+1 and drive.returning!=null,"Explosion im Flug")
	for tick in 480:
		await physics_frame
		if not drive.returning and car.visible and car.contacts>=2:
			break
	check(not drive.returning and car.visible and car.contacts>=2,"Rückkehr nach Vulkantreffer")

func unsupported_rebound() -> void:
	check(drive.choose(3),"Regenwald")
	drive.spawn(8)
	await physics_frame
	var car := drive.car
	var p := drive.level.centers[194]
	var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP*2,1)
	var road := drive.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not road.is_empty(),"Landezone im Regenwald")
	if road.is_empty():
		return
	drive.restore()
	drive.place_on_road(road.position,Vector3.UP,PI,12,0.65)
	var start := car.position.y
	var landings := car.systems.landings
	car.contacts = 0
	car.flight.touchdown(start,20)
	car.flight.landing_remainder = 0
	var peak := start
	var airborne := false
	for tick in 240:
		await physics_frame
		peak = maxf(peak,car.position.y)
		airborne = airborne or drive.jump==Drive.Flight.CREST
		if airborne and drive.jump<0 and car.contacts>=2:
			break
	check(airborne and peak>start+0.65,"Rücksprung bei verlorener Achslast")
	check(drive.jump<0 and car.contacts>=2 and car.systems.landings==landings,"Wieder Bodenkontakt ohne zusätzliche Rampenlandung")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	coasting = "--coast" in args
	if args.size() and not args[0].begins_with("--"):
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	for i in COUNTS.size():
		for mirror in [false,true] if folder.is_empty() else [false]:
			check(drive.choose(i,mirror),"Strecke")
			drive.weather.enabled = false
			check(drive.level.lips.size()==COUNTS[i],"Anzahl "+Level.FILES[i])
			for slot in range(11) if "--full" in args else [5]:
				drive.spawn(3+slot)
				await physics_frame
				for k in drive.level.lips.size():
					if coasting:
						await trial(k,slot,mirror)
					else:
						await trial(k,slot,mirror,50.0,0.0,false,true,true)
						if "--full" in args:
							await trial(k,slot,mirror,43.0,0.0,false,true)
							await trial(k,slot,mirror,43.0,0.0,false,true,true)
			if i==2:
				drive.spawn(3)
				await physics_frame
				if not coasting:
					if not mirror:
						await trial(1,0,mirror,42.8,0.0,true,true)
						await trial(1,0,mirror,42.9,0.0,false,true)
					if "--full" not in args:
						await trial(1,0,mirror,43.0,0.0,false,true)
					# Finish the current batch of physics steps before changing
					# the clock. At 15 fps it may still contain seven old steps.
					var rate := Engine.physics_ticks_per_second
					await process_frame
					Engine.physics_ticks_per_second = 72
					await physics_frame
					if not mirror:
						await trial(1,0,mirror,42.8,0.0,true,true)
						await trial(1,0,mirror,42.9,0.0,false,true)
					await trial(1,0,mirror,43.0,0.0,false,true)
					await process_frame
					Engine.physics_ticks_per_second = rate
					await physics_frame
				await trial(1,0,mirror,43.0,0.0,true)
				# Both outer edges of the crossed ramps guide an oblique jump.
				for k in 2:
					for degrees in [20,24]:
						var angle := deg_to_rad(degrees)*(-1 if mirror else 1)*(1 if k==0 else -1)
						await trial(k,0,mirror,50,angle,false,true)
						check(drive.flight_hits>0,"Fangbande über dem Wasser")
			if i==0 and folder.is_empty():
				await waterfall(mirror)
			if i==5 and folder.is_empty() and not coasting:
				drive.weather.enabled = true
				drive.spawn(8)
				await physics_frame
				await volcano(mirror,10,-1)
				await volcano(mirror,31,0,2.5)
				# The bus edge clips the second stone on the old line, but
				# the centre stays clear. Shift the takeoff for a direct hit.
				await volcano(mirror,31,-1)
				await volcano(mirror,24,1,-2.0)
				for actor in drive.level.actors:
					if actor.rolling_rock:
						actor.original_centres = false
				await volcano(mirror,31,1)
		if runs:
			print(Level.FILES[i]," | 43 m/s insgesamt ",runs," | zu kurz ",short_jumps)
	if folder.is_empty():
		await comparisons()
		await unsupported_rebound()
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		# Allow the audio server to release the loop playbacks before exit.
		OS.delay_msec(300)
	print("Sprünge | Fehler ",failures)
	quit(1 if failures else 0)
