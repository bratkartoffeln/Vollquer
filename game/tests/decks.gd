extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
var drive: Drive

func jump(k: int, speed: float, reason: String) -> void:
	var car := drive.car
	var lip := drive.level.lips[k]
	var direction := (drive.level.landings[k]-lip).slide(Vector3.UP).normalized()
	var approach := lip-direction*4
	var ray := PhysicsRayQueryParameters3D.create(approach+Vector3.UP*4,approach-Vector3.UP*4,1)
	var hit := car.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(),"Anfahrt zur Rampe")
	if not hit:
		return
	drive.restore()
	var before := car.systems.landings
	var crashes := car.systems.explosions
	car.reset_at(hit.position+Vector3.UP*car.height,speed,atan2(-direction.x,-direction.z))
	for tick in 160:
		await physics_frame
		if drive.jump>=0:
			break
	check(drive.jump==k and drive.upper_deck,"Absprung vom oberen Weg")
	var launch := drive.flight_velocity.length()
	for tick in 240:
		await physics_frame
		if drive.jump<0:
			break
	var name := "Rampe %d bei %d km/h" % [k,roundi(launch*3.6)]
	check(car.systems.wreck_reason==reason,reason+" "+name)
	if speed==32:
		check(drive.flight_hits==0,"Direkter Felsaufprall ohne Abprallen "+name)
	for tick in 320:
		await physics_frame
		if not folder.is_empty() and speed==19 and tick in [82,164,258]:
			await process_frame
			capture("rueckkehr-%d" % tick)
		if car.visible and car.systems.explosions>crashes and drive.returning and drive.returning.placed():
			break
	check(car.visible and car.freeze and drive.returning!=null,"Rückkehr in der Luft "+name)
	if k==1:
		var x := 86.535 if lip.x>0 else -86.535
		check((car.position-Vector3.UP*car.height).distance_to(Vector3(x,8.337,-18.63))<0.02,"Windows-Absetzhöhe "+name)
	for tick in 90:
		await physics_frame
		if not folder.is_empty() and speed==19 and tick==32:
			await process_frame
			capture("rueckkehr-fall")
		if not car.freeze:
			break
	check(car.systems.explosions==crashes+1 and car.systems.landings==before,"Genau ein Absturz "+name)
	if k==1:
		check(drive.restored_at.distance_to(drive.level.centers[105])<0.1,"Rückkehr auf dem oberen Weg "+name)
	for tick in 35:
		await physics_frame
	check(car.contacts>=2 and car.visible and not car.freeze,"Bodenkontakt "+name)
	check(drive.trails.stars.any(func(s): return s.recovery),"Blaue Sterne "+name)
	print(name," | Kontakte ",drive.flight_hits," | Rückkehr ",drive.restored_at)
	if speed==19 and not folder.is_empty():
		await process_frame
		capture("rueckkehr")
	for tick in ceili(drive.trails.RECOVERY_LIFE*Engine.physics_ticks_per_second)+1:
		await physics_frame
	check(drive.trails.stars.is_empty(),"Sterne abgelaufen "+name)

func lower_road(mirror: bool) -> void:
	var car := drive.car
	var sign_x := -1.0 if mirror else 1.0
	var p := Vector3(-112.7*sign_x,-3.9,5.1)
	var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP*2,1)
	var hit := car.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(),"Unterer Weg")
	if not hit:
		return
	drive.restore()
	var before := car.systems.explosions
	car.reset_at(hit.position+Vector3.UP*car.height,27,-1.87*sign_x)
	pedals(1,0,0)
	var crossed := false
	for tick in 110:
		await physics_frame
		if car.contacts>=2 and car.position.x*sign_x>-92 and car.position.y<0:
			crossed = true
			break
	pedals(0,0,0)
	check(crossed and car.visible and drive.jump<0 and car.systems.explosions==before,
			"Freie Fahrt auf der unteren Straße")

# The school bus briefly lifts off on the approach to the first puddle.
# The centre ray finds the lower road while the chassis still touches it.
func bus_under_bridge(mirror: bool) -> void:
	drive.restore()
	var car := drive.car
	var route := drive.level.route
	var forward := (route[64]-route[61]).slide(Vector3.UP).normalized()
	var start := route[60]+Vector3.UP*(car.height+0.035)
	car.reset_at(start,195.0/3.6,atan2(-forward.x,-forward.z))
	pedals(1,0,0)
	var landed := false
	var max_loss := 0.0
	for tick in 100:
		var flying := drive.jump==Drive.Flight.CREST
		var before := car.classic_speed()
		await physics_frame
		if flying and drive.jump<0:
			landed = true
		max_loss = maxf(max_loss,(before-car.classic_speed())*3.6)
		if (car.position-route[63]).dot(forward)>0:
			break
	pedals(0,0,0)
	print("Schulbus unter der Brücke | Spiegel ",mirror," | Max. Verlust pro Tick in km/h ",max_loss)
	check(landed and max_loss<5 and (car.position-route[63]).dot(forward)>0,
			"Schulbus behält beim Aufsetzen an der Pfütze sein Tempo")

# SRF references from the seven supplied courses, grouped like flight_shapes.
# Upper deck, lower deck, barriers 80/90, rock and water.
const SURFACES := [
	[98,137,2189,295,309,26], [22,42,571,1646,102,0],
	[75,0,253,3286,25,102], [36,32,692,2170,402,34],
	[56,53,604,2776,113,0], [39,54,413,2024,322,0], [53,0,586,1862,43,14]
]

func inspect_faces(index: int) -> void:
	var level := drive.level
	var counts := [0,0,0,0,0,0]
	var tested := false
	for body in level.get_children():
		if not (body is StaticBody3D and body.has_meta("contact_code")):
			continue
		var code: int = body.get_meta("contact_code")
		var shape: ConcavePolygonShape3D = body.get_child(0).shape
		var points := shape.get_faces()
		counts[[10,20,80,90,110,131].find(code)] += points.size()/3
		if code!=110:
			continue
		# A short fall through a real rock face, outside the ramp code.
		for j in range(0,points.size(),3):
			var normal := (points[j+1]-points[j]).cross(points[j+2]-points[j])
			if normal.length()<1:
				continue
			var at := (points[j]+points[j+1]+points[j+2])/3
			var delta := normal.normalized()*0.1
			if delta.y<0:
				delta = -delta
			var car := drive.car
			car.reset_at(at+Vector3.UP*car.height+delta)
			car.position -= 2*delta
			drive.air = 0.01
			check(drive._fell(0.01) and car.systems.wreck_reason=="Am Felsen abgestürzt","Felskontakt "+str(index))
			drive.restore()
			tested = true
			break
	check(tested and counts==SURFACES[index],"Kontaktflächen %d %s" % [index,counts])
	check(level.guardrails.guides.size()==(6 if index==2 else 0),"Fangkanten "+str(index))

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size():
		folder = args[0]
	drive = Drive.new()
	root.add_child(drive)
	for mirror in [false,true] if folder.is_empty() else [false]:
		for i in 7:
			check(drive.choose(i,mirror),"Strecke laden")
			await physics_frame
			var level := drive.level
			check(not level.contact_ids.is_empty(),"SRF-Flächen")
			for body in level.get_children():
				if body is StaticBody3D and body.has_meta("contact_code"):
					check(body.collision_mask==0 and body.collision_layer&7==0,"Nur für Flugabfragen")
			inspect_faces(i)
			for j in level.lips.size():
				var p := level.lips[j]-(level.landings[j]-level.lips[j]).slide(Vector3.UP).normalized()*1.25
				var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*2,p-Vector3.UP*2,1)
				var hit := level.get_world_3d().direct_space_state.intersect_ray(ray)
				check(hit and level.deck_at(hit.position)==10,"Obere Rampe %d / %d" % [i,j])
		drive.choose(0,mirror)
		drive.weather.enabled = false
		drive.spawn(8)
		await physics_frame
		await lower_road(mirror)
		await bus_under_bridge(mirror)
		await jump(1,19,"Sprung verfehlt")
		await jump(1,23,"Am Felsen abgestürzt")
		await jump(1,27,"Am Felsen abgestürzt")
		await jump(1,30,"Am Felsen abgestürzt")
		await jump(1,32,"Am Felsen abgestürzt")
		await jump(0,23,"Ins Wasser gefallen")
	drive.queue_free()
	await process_frame
	# Allow the audio mixer to release the crash sample in accelerated renders.
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("Ebenen | Fehler ",failures)
	quit(1 if failures else 0)
