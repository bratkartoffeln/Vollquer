extends SceneTree
## Constant inputs for repeatable cornering and glancing impacts.
const Car = preload("../drive/kiesel.gd")
const Yard = preload("../drive/yard.gd")
const Circuit = preload("../drive/circuit.gd")
const Data = preload("../scripts/design_data.gd")
const DT := 1.0/120.0
var data := Data.new()
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		printerr("FEHLER | ",label)
		failures += 1

func spawn(id: String, model: String) -> Car:
	var car := Car.new()
	car.setup(model,data.lookup("cars",id).value)
	if "--baseline" in OS.get_cmdline_user_args():
		car.max_contacts_reported = 8 # 0.0.4 did not report body contacts.
	root.add_child(car)
	return car

func run() -> void:
	if not data.load_files().is_empty():
		quit(1)
		return
	var yard := Yard.new()
	root.add_child(yard)
	yard.build()
	for model: String in [Car.EASY,Car.ADVANCED]:
		for id: String in ["V01","V02","V03"]:
			var car := spawn(id,model)
			await physics_frame
			for kmh: float in [25,60,90,120]:
				await turn(car,kmh,false)
			await turn(car,60,true)
			await sustained(car)
			car.free()
	yard.free()
	var circuit := Circuit.new()
	root.add_child(circuit)
	check(circuit.build(data.track,false).is_empty(),"T01")
	for id: String in ["V01","V02","V03"]:
		var car := spawn(id,Car.EASY)
		await physics_frame
		await hairpin(car,circuit)
		for angle: float in [15,-15,35,-35,60,-60,90,-90]:
			await impact(car,angle)
		await scrape(car)
		await coast(car)
		car.free()
	print("Fehler ",failures)
	quit(1 if failures else 0)

func turn(car: Car, kmh: float, loose: bool) -> void:
	car.reset_at(Vector3(48 if loose else -75,car.height,0),kmh/3.6)
	var min_contacts := 4
	var early := 0.0
	var max_slip := 0.0
	var distance := 0.0
	var yaw := 0.0
	var last := car.rotation.y
	for i in 120:
		var old := car.position
		car.step(DT,0.5,0.0,-1.0)
		await physics_frame
		distance += old.distance_to(car.position)
		yaw += angle_difference(last,car.rotation.y)
		last = car.rotation.y
		min_contacts = mini(min_contacts,car.contacts)
		var v := car.linear_velocity * car.global_basis
		max_slip = maxf(max_slip,absf(atan2(v.x,-v.z)))
		if i == 29:
			early = yaw
	var heading := atan2(-car.linear_velocity.x,-car.linear_velocity.z)
	var minimum := 23 if loose else int({25:55,60:40,90:31,120:23}[int(kmh)])
	check(heading > deg_to_rad(minimum) and early > deg_to_rad(4.5),"Einlenken")
	check(min_contacts == 4 and max_slip < deg_to_rad(26),"Bodenkontakt und Schlupf")
	check(car.linear_velocity.length()*3.6 > kmh*0.75,"Übermäßiger Verlust an Tempo")
	print("%s %s %s %3d km/h | 250 ms %.1f° | 1 s %.1f° | Kurs %.1f° | R %.1f m | %.1f km/h | Schlupf %.1f° | %d" % [
		car.stock_id,car.model,"G" if loose else "A",kmh,rad_to_deg(early),rad_to_deg(yaw),rad_to_deg(heading),
		distance/maxf(0.001,heading),car.linear_velocity.length()*3.6,rad_to_deg(max_slip),min_contacts])

func impact(car: Car, angle: float) -> void:
	car.reset_at(Vector3(-40,car.height,0),80.0/3.6,deg_to_rad(-90-angle))
	var hit := -1
	var x := 0.0
	var initial := 0.0
	var max_z := 0.0
	var duration := 240 if absf(angle) == 90 else 120
	for tick in 360:
		car.step(DT,0.5,0,0)
		await physics_frame
		max_z = maxf(max_z,absf(car.position.z))
		if hit == -1 and car.get_contact_count() > 0:
			hit = tick
			x = car.position.x
			initial = car.linear_velocity.x
		if hit != -1 and tick-hit >= duration:
			break
	var forward := -car.global_basis.z
	check(hit >= 0 and max_z < 7 and car.contacts == 4,"Bande durchbrochen oder verfehlt")
	if duration == 120:
		check(car.position.x-x > 8 and car.linear_velocity.x > 8 and forward.x > 0.9,"Bande blockiert oder Dreher")
	else:
		check(forward.x > 0.7 and car.position.x > x+1,"Anfahren nach frontalem Kontakt")
	print("%s %3d° | Kontakt %d | vx %.1f → %.1f km/h | Weg %.1f m | Winkel %.1f° | z max %.2f" % [
		car.stock_id,angle,hit,initial*3.6,car.linear_velocity.x*3.6,car.position.x-x,rad_to_deg(atan2(forward.z,forward.x)),max_z])

func sustained(car: Car) -> void:
	car.reset_at(Vector3(-75,car.height,0),90/3.6)
	var worst := 0.0
	for tick in 360:
		car.step(DT,1.0,0.0,1.0 if tick < 240 else 0.0)
		await physics_frame
		var v := car.linear_velocity * car.global_basis
		worst = maxf(worst,absf(atan2(v.x,-v.z)))
		if tick == 239:
			print(car.stock_id," ",car.model," Vollgas | 2 s Kurs %.1f° | Schlupf %.1f° | %.1f km/h" % [
				rad_to_deg(atan2(car.linear_velocity.x,-car.linear_velocity.z)),rad_to_deg(worst),car.linear_velocity.length()*3.6])
	check(worst < deg_to_rad(25) and absf(car.angular_velocity.y) < deg_to_rad(10),"Vollgasdreher")
	print("nach Loslassen | Drehung %.1f°/s | max Schlupf %.1f°" % [rad_to_deg(car.angular_velocity.y),rad_to_deg(worst)])

func hairpin(car: Car, circuit: Circuit) -> void:
	# Enter K1 with the same speed and controller in every build, exit at K2.
	var line := circuit.track.main
	var index := 64
	var aim := (line[index+1]-line[index-1]).normalized()
	car.reset_at(line[index]+Vector3.UP*car.height,85/3.6,atan2(-aim.x,-aim.z))
	var touches := 0
	var worst := 0.0
	for tick in 1800:
		var target := index
		while target < line.size()-1 and line[index].distance_to(line[target]) < 13:
			target += 1
		var local := car.to_local(line[target])
		var steer := clampf(atan2(local.x,-local.z)*1.3,-1,1)
		var gas := clampf((85/3.6-car.linear_velocity.length())*0.6,0,1)
		car.step(DT,gas,0,steer)
		await physics_frame
		for j in range(index+1,index+7):
			if line[j].distance_squared_to(car.position) < line[index].distance_squared_to(car.position):
				index = j
		worst = maxf(worst,line[index].distance_to(car.position))
		if car.get_contact_count() > 0:
			touches += 1
		if index >= 256:
			break
	print("%s K1–K2 | Index %d | Abstand max %.2f m | Kontaktticks %d | %.1f km/h" % [
		car.stock_id,index,worst,touches,car.linear_velocity.length()*3.6])
	check(index >= 256 and touches == 0,"K1–K2")

func scrape(car: Car) -> void:
	# Continue pushing the nose into the barrier, then steer away.
	car.reset_at(Vector3(-48,car.height,0),75/3.6,deg_to_rad(-105))
	var hit := -1
	var x := 0.0
	var start_z := 0.0
	for tick in 480:
		var steering := 0.0
		if hit >= 0:
			steering = 0.4 if tick-hit < 240 else -0.5
		car.step(DT,0.65,0,steering)
		await physics_frame
		if hit == -1 and car.get_contact_count() > 0:
			hit = tick
			x = car.position.x
		if hit >= 0 and tick-hit == 240:
			start_z = car.position.z
			print("%s Schleifen | Weg in 2 s %.1f m | %.1f km/h" % [car.stock_id,car.position.x-x,car.linear_velocity.x*3.6])
			check(car.position.x-x > 18 and car.linear_velocity.x > 5,"Schleifen bis zum Stillstand")
		if hit >= 0 and tick-hit == 300:
			break
	check(hit >= 0 and car.position.z < start_z-0.5,"Von der Bande weglenken")

func coast(car: Car) -> void:
	# With no throttle, parking nose-first must not start a powered turn.
	car.reset_at(Vector3(0,car.height,4.0),5/3.6,PI)
	var touched := false
	for i in 240:
		car.step(DT,0,0,0)
		await physics_frame
		touched = touched or car.get_contact_count() > 0
	print(car.stock_id," Ausrollen | Kontakt ",touched," | x %.2f m | %.2f km/h" % [
		car.position.x,car.linear_velocity.length()*3.6])
	check(touched and absf(car.position.x) < 0.5 and car.linear_velocity.length() < 0.5,
		"Ungewollter Schub ohne Gas")
