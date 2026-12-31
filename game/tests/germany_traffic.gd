extends "res://tests/course.gd"
## Verify the moving traffic in the converted map, including the shared
## exit lane, replay clock, CPU decision and non-authoritative LAN client.
const Drive = preload("../tracks/drive.gd")
const Field = preload("../tracks/field.gd")
const Traffic = preload("../classic/germany/traffic.gd")
const Vehicle = preload("../classic/germany/convoy.gd").Vehicle
const Highway = Traffic.Highway
var drive: Drive
var field: Field
var actor: Drive.Attractions

# On the bends the bodies can point in different directions. Project
# both rectangles onto each pair of axes and require 25 cm of clearance.
static func _reach(v: Vehicle,axis: Vector3) -> float:
	return .5*(v.size.x*absf(v.node.basis.x.dot(axis))+v.size.z*absf(v.node.basis.z.dot(axis)))

static func _separated(a: Vehicle,b: Vehicle) -> bool:
	var offset := b.node.position-a.node.position
	if offset.length_squared()>15*15:
		return true
	for axis: Vector3 in [a.node.basis.x,a.node.basis.z,b.node.basis.x,b.node.basis.z]:
		if absf(offset.dot(axis))>_reach(a,axis)+_reach(b,axis)+.25:
			return true
	return false

func _motion(cars: Node3D, trucks: Node3D) -> void:
	check(cars.get_child_count()==11 and trucks.get_child_count()==14,"Elf Pkw und vierzehn Lkw in Rennrichtung")
	var all := actor.convoy.vehicles.slice(0,Traffic.CARS+Traffic.TRUCKS)
	var last := {}
	var wraps := {}
	var free := true
	var smooth := true
	var wildi := actor.convoy.vehicles[Traffic.CARS-1]
	var peak := 0.0
	var grid := true
	var speeds := {}
	# Allow one additional slot for the fast estate on the shared exit.
	for step in range(1+ceili(10*(trucks.get_meta("period")+Traffic.HEADWAY))):
		var time := step*.1
		actor.move(time,.1)
		for v: Vehicle in all:
			var a := v.node
			var nose := v.size.z*.5
			if time<6 and a.position.x+nose>Highway.Course.START_X-42 and a.position.x-nose<Highway.Course.START_X+6:
				grid = false
			if step:
				var previous: Vector3 = last[a]
				var delta := a.position-previous
				if previous.x>250 and a.position.x<Highway.WEST_EDGE+4:
					wraps[a] = true
				else:
					var limit := 4.0
					if a==wildi.node:
						peak = maxf(peak,delta.length()*10)
						limit = wildi.speed*.11+.05 # Outer lane covers a longer arc.
					smooth = smooth and delta.length()<limit and delta.normalized().dot(a.basis.z)>.95
				if step==1:
					speeds[a] = delta.length()*10
			last[a] = a.position
			for j in range(v.slot+1,all.size()):
				free = free and _separated(v,all[j])
	check(free,"Auch beim Einfädeln auf die gemeinsame Ausfahrt bleiben die Fahrzeuge getrennt")
	check(smooth and wraps.size()==all.size(),"Vorwärtsfahrt, Zurücksetzen nur hinter der Ausfahrt")
	check(peak>96 and peak<112,"WILDI schneller als Turbo-Feld auf freier Spur")
	check(grid,"Startfeld bei der Aufstellung frei")
	var car := cars.get_child(0)
	var truck := trucks.get_child(0)
	check(speeds[car]>speeds[truck] and speeds[car]<28 and speeds[truck]>16,"Langsamer Schwerverkehr")
	print("Autobahn | Kombi %.1f km/h, LKW %.1f km/h" % [speeds[car]*3.6,speeds[truck]*3.6])

func _contact(vehicle: Node3D, size: Vector3, lane: int) -> void:
	actor.move(1,.1)
	check(absf(vehicle.position.z-Highway.lane(lane))<.01,"Spur %d" % lane)
	var forward := Vector3.LEFT if actor.mirror else Vector3.RIGHT
	var right := forward.cross(Vector3.UP)
	var position := vehicle.position*Vector3(forward.x,Highway.Course.Y,1)
	var pose := Transform3D(Basis.looking_at(forward),position-forward*(size.z*.5+.7))
	drive.place_on_road(pose.origin,Vector3.UP,pose.basis.get_euler().y,0)
	drive.car.systems.shield_until = 0
	drive.car.linear_velocity = forward*45
	var before := vehicle.transform
	actor.guest = true
	actor.move(5,.1)
	actor.move(1,.1)
	check(vehicle.transform.is_equal_approx(before),"Identische Pose nach Zeitsprung beim Gast")
	check(not actor.contact(drive.car,drive.footprint),"Keine lokalen Treffer beim Gast")
	actor.guest = false
	actor.move(1,.1)
	check(actor.contact(drive.car,drive.footprint),"Spieler trifft den Verkehr")
	var speed := drive.car.linear_velocity.dot(forward)
	check(speed>12 and speed<26,"Spieler fällt auf Verkehrstempo zurück")
	var cpu := field.first_cpu
	field.cars[cpu].transform = pose
	field.guard[cpu] = 0
	field.speed[cpu] = 45/field.motion_scale
	field.lateral[cpu] = 0
	actor.rival(field,cpu,field.bodies[cpu].bounds)
	check(absf(speed-field.speed[cpu]*field.motion_scale)<.01,"Gleicher Aufprall für KI und Spieler")
	check(absf(field.lateral[cpu]-drive.car.linear_velocity.dot(right))<.01,"Gleiche Ausweichrichtung")
	drive.car.position.z = Highway.lane(0)
	check(not actor.contact(drive.car,drive.footprint),"Linke Spur bleibt frei")
	var center := Vector3(position.x,0,0)-forward*18
	field.progress[cpu] = field.line.project(center,0)
	field.lane[cpu] = right.dot(position-center)
	var target := field._motorway_lane(cpu,pose.basis,center,45,field.lane[cpu],-5.4,5.4)
	check(absf(target-field.lane[cpu])>2.65,"KI weicht vorausfahrendem Verkehr aus")
	# The race menu sets the toggle before the first animation update.
	drive.weather.enabled = false
	target = field._motorway_lane(cpu,pose.basis,center,45,field.lane[cpu],-5.4,5.4)
	check(is_equal_approx(target,field.lane[cpu]),"KI ignoriert deaktivierten Verkehr sofort")
	drive.car.position = pose.origin+Vector3.UP*drive.car.height
	check(not actor.contact(drive.car,drive.footprint),"Keine veraltete Kollision nach dem Abschalten")
	drive.weather.enabled = true

func _open_lane() -> void:
	var cpu := field.first_cpu
	var sign_x := -1.0 if actor.mirror else 1.0
	var pose := field.line.pose(90,0)
	field.progress[cpu] = 90
	field.lane[cpu] = 4*sign_x
	var saved: Array[Transform3D] = []
	var motors: Array[Node3D] = []
	for slot in actor.count:
		var vehicle: Node3D = actor.blocks[slot].vehicle
		if vehicle:
			motors.append(vehicle)
			saved.append(vehicle.transform)
			vehicle.position = Vector3(2000,0,0)
	var base := pose.origin.x*sign_x
	for i in 2:
		motors[i].transform = Transform3D(Basis(Vector3.UP,PI/2),Vector3(base+32,0,-5 if i==0 else 5))
	var target := field._motorway_lane(cpu,pose.basis,pose.origin,45,4*sign_x,-6,6)
	check(absf(target)<2.5 and field.effects[cpu].traffic_limit==0,"Freie Mitte zwischen zwei Kolonnen nutzen")
	field.effects[cpu].passing = 0
	field._motorway_lane(cpu,pose.basis,pose.origin,45,4*sign_x,-6,6,0)
	check(field.effects[cpu].traffic_limit>0,"Beim Überholen keine durch Rennwagen belegte Lücke wählen")
	field.effects[cpu].passing = -1
	field.effects[cpu].traffic_limit = 0
	motors[2].transform = Transform3D(Basis(Vector3.UP,PI/2),Vector3(base+24,0,0))
	field._motorway_lane(cpu,pose.basis,pose.origin,45,4*sign_x,-6,6)
	check(field.effects[cpu].traffic_limit>0,"Bei drei belegten Spuren bremsen")
	for i in motors.size():
		motors[i].transform = saved[i]
	field.effects[cpu].traffic_limit = 0

func _indicators() -> void:
	var convoy := actor.convoy
	for v in [convoy.vehicles[0],convoy.vehicles[Traffic.CARS]]:
		var on: float = 1.62-v.phase
		v.braking = false
		v.distance = v.length-v.off_ramp-315
		v.signal_lights(.05,on)
		check(v.indicators==(0 if v.truck else Traffic.RIGHT),"Nur die Mittelspur kündigt den Wechsel an")
		v.distance = v.length-v.off_ramp-204
		v.signal_lights(.05,on)
		check(v.indicators==Traffic.RIGHT,"Blinker vor der Ausfahrt")
		v.signal_lights(.05,on+.38)
		check(v.indicators==0,"Dunkelphase an der Ausfahrt")
		v.distance = v.length-v.off_ramp+55
		v.signal_lights(.05,on+.76)
		check(v.indicators==0,"Blinker nach der Ausfahrt aus")
		for side in [-1,1]:
			v.offset = side
			v.signal_lights(.05,on)
			check(v.indicators==(Traffic.LEFT if side<0 else Traffic.RIGHT),"Rückkehr zur Fahrspur")
		v.offset = 0
	actor.move(0,0)

func _jam(truck: bool) -> void:
	var convoy := actor.convoy
	actor.move(0,0)
	var first := convoy.vehicles[Traffic.CARS+1 if truck else 1]
	var second := convoy.vehicles[Traffic.CARS if truck else 0]
	var forward := Vector3.LEFT if actor.mirror else Vector3.RIGHT
	var pos := first.node.position*Vector3(forward.x,Highway.Course.Y,1)
	var stop := pos+forward*48
	var basis := Basis.looking_at(forward)
	drive.place_on_road(stop,Vector3.UP,basis.get_euler().y,0)
	actor.prepare_view(drive)
	# Keep the rest of the starting field off this lane.
	actor.drivers.resize(1)
	var clear := true
	var flashed := false
	var hazard_on := false
	var hazard_off := false
	var follower := false
	var minimum := INF
	for step in range(1,361):
		actor.move(step*.05,.05)
		var gap := actor.drivers[0].x-first.node.position.x-first.size.z*.5-drive.footprint.size.z*.5
		minimum = minf(minimum,gap)
		clear = clear and first.distance-second.distance>first.size.z+1
		flashed = flashed or first.flashing
		if step>240:
			hazard_on = hazard_on or first.indicators==Traffic.HAZARDS
			hazard_off = hazard_off or first.indicators==0
			follower = follower or second.indicators==Traffic.HAZARDS
	check(minimum>1 and minimum<3,"Sicherheitsabstand am stehenden Rennwagen %.2f"%minimum)
	check(clear and first.speed<.05 and second.speed<.05,"Stau mit Abstand und vollständigem Stillstand")
	check(flashed and first.braking and second.braking,"Lichthupe und Bremslichter im Stau")
	check(hazard_on and hazard_off and follower,"Warnblinker in der stehenden Kolonne")
	check(second.warned<0,"Kein Hupkonzert bei normaler Folgefahrt")
	actor.drivers.clear()
	for step in range(361,421):
		actor.move(step*.05,.05)
	check(first.indicators!=Traffic.HAZARDS and second.indicators!=Traffic.HAZARDS,"Warnblinker beim Anfahren aus")
	check(first.speed>4 and second.speed>1 and second.speed<first.speed,"Zeitversetztes Anfahren")
	# Abrupt cut-in with a short but still positive bumper gap.
	actor.move(0,0)
	drive.place_on_road(pos+forward*12,Vector3.UP,basis.get_euler().y,0)
	actor.prepare_view(drive)
	actor.drivers.resize(1)
	actor.move(.02,.02)
	check(first.indicators!=Traffic.HAZARDS,"Kein Warnblinker beim kurzen Bremsen")
	check(first.flashing and first.braking and first.honking and first.warned>0,"Sofortige Warnung beim Einscheren")
	var warning := first.warned
	actor.move(.17,.15)
	check(not first.flashing,"Pause zwischen den Lichtimpulsen")
	actor.move(.30,.13)
	check(first.flashing and first.warned==warning,"Doppelblitz ohne zweite Hupe")
	actor.move(0,0)
	var across := Vector3.BACK
	drive.place_on_road(pos+across*(first.size.x*.5+.35),Vector3.UP,basis.get_euler().y,0)
	drive.car.systems.shield_until = 0
	drive.car.linear_velocity = forward*20
	check(actor.contact(drive.car,drive.footprint),"Seitlicher Kontakt")
	actor.drivers.clear()
	for step in range(1,12):
		actor.move(step*.05,.05)
	check(first.offset>1 and first.offset<2.6,"Verkehr weicht dem seitlichen Druck aus")
	for step in range(12,101):
		actor.move(step*.05,.05)
	check(is_zero_approx(first.offset),"Verkehr findet zur Spur zurück")
	actor.prepare_view(drive)

func _lookahead() -> void:
	# The motorway spacing alone must not trigger the speed cap. Compare
	# the driver's sight targets with independently marked launch gates.
	var driver := Field.Driver.new()
	var ramps := field.line.main.ramps
	check(ramps.size()==Highway.Course.RAMPS.size(),"Alle Sprünge markiert")
	for section in drive.level.route.size():
		driver.bearings(drive.level,field.line,section,0)
		var expected := false
		for offset in drive.level.lookahead[4]:
			if ramps.has(section-1+offset):
				expected = true
				break
		check(Field._launch_ahead(driver)==expected,"Sprungvorschau an Tor %d" % section)

func _train_lights(camera: Camera3D) -> void:
	var lamps := drive.german_lights
	var view := Transform3D(Basis.from_scale(Vector3(1,1.0/Highway.Course.Y,1)),Vector3.ZERO)
	actor.drivers.clear()
	actor.move(0,0)
	actor.reset_physics_interpolation()
	var tested := 0
	for i in lamps.cabs.size():
		var cab := lamps.cabs[i]
		if not cab.is_visible_in_tree():
			continue
		var pose := view*cab.get_global_transform_interpolated()
		var leading := i%2==0
		var lens := pose*Vector3(6.08 if leading else -6.08,1.47,0)
		camera.global_position = lens+Vector3.UP*30
		var n := lamps._trains(camera,camera.get_frustum(),view,0)
		var found := false
		for j in n:
			var head := lamps.traffic_front[j]
			var tail := lamps.traffic_rear[j]
			if Vector3(head.x,head.y,head.z).distance_to(lens)>.01:
				continue
			var axis := lamps.traffic_axis[j]
			var back := -pose.basis.x.slide(Vector3.UP).normalized()
			check(Vector2(axis.x,axis.y).is_equal_approx(Vector2(back.x,back.z)),"ICE-Licht folgt dem jeweiligen Triebkopf")
			check((head.w<0 and tail.w==0) if leading else (head.w==0 and tail.w>0),"ICE weiß vorn, rot hinten")
			found = true
		check(found,"ICE-Licht an der Fahrzeugspitze")
		tested += 1
	check(tested>=8,"Beide ICE-Fahrtrichtungen geprüft")

func _lights(cars: Node3D, trucks: Node3D) -> void:
	var lamps := drive.german_lights
	check(lamps!=null,"Fahrzeuglicht bei Nacht")
	if not lamps:
		return
	var paint := drive.level.paint
	var camera := drive.level.get_viewport().get_camera_3d()
	var old := camera.global_transform
	var far_plane := camera.far
	var fronts := PackedVector4Array()
	var rear := PackedVector4Array()
	var axes := PackedVector4Array()
	fronts.resize(8)
	rear.resize(8)
	axes.resize(8)
	camera.far = 6000
	camera.global_transform = Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3.UP*3000)
	lamps.project(paint,Transform3D.IDENTITY,camera.global_position,fronts,rear,axes)
	var count := cars.get_child_count()+trucks.get_child_count()+Traffic.ONCOMING+Traffic.BUSES
	check(lamps.white.visible_instance_count==2*count and lamps.red.visible_instance_count==2*count,"Zwei Scheinwerfer und Rücklichter pro Fahrzeug")
	check(lamps.get_child_count()==5,"Lichthöfe nach Farbe gebündelt")
	check(paint.get_shader_parameter("traffic_count")==count,"Alle Fahrzeuge trotz vollem Starterfeld beleuchtet")
	check(fronts.size()==8 and rear.size()==8 and axes.size()==8,"Separate Lichtpaare für den Verkehr")
	var car := cars.get_child(0) as Node3D
	var forward := car.global_basis.z.normalized()
	check(lamps.traffic_axis[0].is_equal_approx(Vector4(-forward.x,-forward.z,0,0)),"Licht folgt der Fahrtrichtung")
	check(paint.get_shader_parameter("traffic_near")==0,"Ferne Lichter bleiben aus der Nahberechnung heraus")
	camera.global_position = car.global_position+Vector3.UP*45
	lamps.project(paint,Transform3D.IDENTITY,camera.global_position,fronts,rear,axes)
	check(paint.get_shader_parameter("traffic_near")>0,"Nahes Fahrzeug beleuchtet die Fahrbahn")
	camera.global_transform = Transform3D(Basis.IDENTITY,Vector3.UP*3000)
	lamps.project(paint,Transform3D.IDENTITY,camera.global_position,fronts,rear,axes)
	check(paint.get_shader_parameter("traffic_count")==0,"Verkehr außerhalb des Bilds ausgeblendet")
	check(lamps.white.visible_instance_count==0 and lamps.red.visible_instance_count==0,"Keine alten Lichthöfe nach Kameraschwenk")
	# A car behind the camera shines into the frame for the last 9 m.
	var planes := camera.get_frustum()
	var front := camera.global_position+Vector3.BACK*10
	check(lamps._in_view(planes,front,front+Vector3.BACK*5,Vector3.BACK),"Lichtkegel im Bild trotz verdecktem Fahrzeug")
	check(not lamps._in_view(planes,front,front+Vector3.FORWARD*5,Vector3.FORWARD),"Abgewandter Lichtkegel ausgeblendet")
	camera.global_transform = Transform3D(Basis(Vector3.RIGHT,-PI*.5),Vector3.UP*30)
	_train_lights(camera)
	camera.global_transform = old
	camera.far = far_plane

func _express() -> void:
	actor.drivers.clear()
	actor.move(0,0)
	var car := actor.convoy.vehicles[Traffic.CARS-1]
	check(car.express,"WILDI-Kombi im Verkehr")
	var flashes := 0
	var lit := false
	var minimum := INF
	var slow := false
	for i in range(1,176):
		# A slower racer occupies the passing lane, then pulls right.
		var at := Vector3(Highway.Course.START_X+30+maxf(0,i-73)*1.6,0,Highway.lane(0 if i<135 else 1))
		actor.drivers = PackedVector3Array([at])
		actor.move(i*.1,.1)
		if i<135:
			var gap := at.x-car.node.position.x
			minimum = minf(minimum,gap)
			slow = slow or (gap<20 and car.speed<20)
			if car.flashing and not lit:
				flashes += 1
			lit = car.flashing
		else:
			check(not car.flashing,"Lichthupe endet bei freier Spur")
	check(flashes>=2 and slow,"Doppelblitz und Abbremsen hinter langsamem Fahrer")
	check(minimum>4 and minimum<18,"Dichtes Auffahren ohne Kontakt")
	check(car.speed>24,"Kombi beschleunigt wieder")
	actor.drivers.clear()
	actor.prepare_view(drive)

func _green() -> void:
	# The general scenery clock holds at the end of the countdown.
	# Traffic must still close in on a racer leaving the starting grid.
	var race := drive.race
	var car := actor.convoy.vehicles[Traffic.CARS-1]
	race.grid_motion = 5.5
	race.state = race.GRID
	actor.prepare_view(drive)
	actor.drivers.clear()
	for i in 111:
		actor.move(i*.05,.05)
	var behind := car.node.position.x
	check(behind<Highway.Course.START_X-42,"WILDI wartet hinter der Startaufstellung")
	race.state = race.RUNNING
	var flashed := false
	for i in range(1,81):
		race.time = i*.05
		actor.prepare_view(drive)
		var x := Highway.Course.START_X+(8*race.time*race.time if race.time<3 else 48*race.time-72)
		actor.drivers = PackedVector3Array([Vector3(x,0,Highway.lane(0))])
		actor.move(race.motion_time(),.05)
		flashed = flashed or car.flashing
		check(car.node.position.x<x-4,"Kein Durchfahren nach Grün")
	check(flashed and car.node.position.x>Highway.Course.START_X,"Lichthupe beim Aufschließen nach Grün")
	race.state = race.FREE
	race.grid_motion = 0
	race.time = 0
	actor.prepare_view(drive)

func _tailgate() -> void:
	# A rolling cut-in inside the ordinary bumper clearance used to force
	# the estate to zero. Then sample the leader at the rivals' 72 Hz.
	actor.drivers.clear()
	actor.move(0,0)
	var convoy := actor.convoy
	var car := convoy.vehicles[Traffic.CARS-1]
	car.distance = 350
	car.speed = 75
	car.node.transform = car.pose()
	var half := car.size.z*.5+actor.driver_extent(0,car.node.basis.x,car.node.basis.z).y
	var start := car.node.position.x+half+1.2
	actor.drivers = PackedVector3Array([Vector3(start,0,Highway.lane(1))])
	convoy.advance(actor,0)
	var rolling := true
	var closest := INF
	var farthest := 0.0
	var flashes := 0
	var lit := false
	for tick in range(1,601):
		var time := tick/120.0
		# Hold 18 m/s, accelerate at 12 m/s², then cruise at 36 m/s.
		var elapsed := maxi(0,(tick-180)*72/120)/72.0
		var ramp := minf(elapsed,1.5)
		var x := start+18*minf(1.5,time)+ramp*(18+6*ramp)+36*(elapsed-ramp)
		actor.drivers[0] = Vector3(x,0,Highway.lane(0))
		convoy.advance(actor,time)
		var gap := x-car.node.position.x-half
		rolling = rolling and car.speed>16 and gap>.5
		if tick==180:
			check(absf(car.speed-18)<.25 and gap<3,"WILDI hält Anschluss nach knappem Einscheren")
		if tick>480:
			closest = minf(closest,gap)
			farthest = maxf(farthest,gap)
			rolling = rolling and absf(car.speed-36)<2
		if car.flashing and not lit:
			flashes += 1
		lit = car.flashing
	check(rolling and closest>1 and farthest<4,"WILDI folgt ohne Halt oder Pendeln")
	check(flashes>=3 and flashes<=6,"WILDI warnt mit Doppelblitz ohne Flackern")
	print("WILDI | Abstand %.2f bis %.2f m bei 36 m/s" % [closest,farthest])
	for tick in range(601,781):
		convoy.advance(actor,tick/120.0)
	check(car.speed<.05 and actor.drivers[0].x-car.node.position.x>half,"WILDI hält vor stehendem Fahrer")
	actor.prepare_view(drive)

func _express_exit() -> void:
	actor.drivers.clear()
	actor.move(0,0)
	var convoy := actor.convoy
	var car := convoy.vehicles[Traffic.CARS-1]
	var truck := convoy.vehicles[Traffic.CARS]
	var gate := Highway.Course.new().frame(Highway.EXIT)
	var fork := car.length-car.off_ramp
	convoy.clock = 10
	car.distance = fork-306
	car.speed = car.SPRINT
	car.node.transform = car.pose()
	truck.distance = truck.length-truck.off_ramp+8
	truck.node.transform = truck.pose()
	var late := true
	var full_speed := true
	var signalled := false
	var alongside := false
	var passed := false
	var clear := true
	for tick in range(1,961):
		convoy.advance(actor,10+tick/120.0)
		var before := fork-car.distance
		var lateral := gate.basis.x.dot(car.node.position-gate.origin)
		if before>80:
			late = late and absf(lateral-Highway.lane(0))<.1
		if before>0:
			full_speed = full_speed and not car.braking and car.speed==car.SPRINT
			signalled = signalled or car.indicators==Traffic.RIGHT
		else:
			var side := truck.node.transform.affine_inverse()*car.node.position
			if absf(side.z)<2:
				alongside = true
				clear = clear and side.x>2.65 and side.x<4.2
			if alongside and side.z>10:
				passed = true
		if car.to_exit()<60:
			break
	check(late and full_speed,"WILDI bleibt bis zum späten Ausscheren links und bis zur Abfahrt auf Vollgas")
	check(signalled and alongside and passed and clear,"WILDI blinkt und überholt den Lkw in der Ausfahrt")
	check(car.node.position.z>93 and car.node.basis.z.z>.96,"WILDI biegt auf den Rasthof ab")

	# A stationary rival on the passing line must stop the estate.
	# As soon as that side opens up, it should resume the pass.
	car.distance = fork-150
	car.speed = car.SPRINT
	car.node.transform = car.pose()
	var obstacle := car.pose(190).origin
	actor.drivers = PackedVector3Array([obstacle])
	convoy.clock = 20
	for tick in range(1,481):
		convoy.advance(actor,20+tick/120.0)
	check(car.speed<.1 and car.distance<fork+36 and car.node.position.distance_to(obstacle)>4,
			"WILDI hält vor einem blockierten Überholweg in der Ausfahrt")
	actor.drivers.clear()
	for tick in range(1,121):
		convoy.advance(actor,24+tick/120.0)
	check(car.speed>20 and car.distance>fork+40,"WILDI zieht bei freier Ausfahrt wieder vorbei")
	actor.prepare_view(drive)

func _turbo() -> void:
	# A boosted rival pulls into the passing lane on the straight.
	var car := actor.convoy.vehicles[Traffic.CARS-1]
	actor.drivers.clear()
	actor.move(0,0)
	var flashes := 0
	var lit := false
	var minimum := INF
	var start := 0.0
	for tick in range(1,231):
		if tick==165:
			start = car.node.position.x+29
		if tick>=165:
			var lane := 0 if tick<204 else 1
			var x := start+(tick-165)*.05*95
			actor.drivers = PackedVector3Array([Vector3(x,0,Highway.lane(lane))])
		actor.move(tick*.05,.05)
		if tick>=166 and tick<204:
			var gap := actor.drivers[0].x-car.node.position.x
			minimum = minf(minimum,gap)
			if car.flashing and not lit:
				flashes += 1
			lit = car.flashing
		elif tick>=204:
			check(not car.flashing,"Keine Lichthupe auf der Nachbarspur")
	check(flashes>=2,"Doppelblitz auch bei Turbo")
	check(minimum>5 and minimum<21,"Bei Turbo aufschließen und Abstand halten")
	actor.drivers.clear()
	actor.prepare_view(drive)

func _wheels() -> void:
	for path in ["Motorists","Haulage","LineBus","Traffic"]:
		var car := actor.root.get_node(path).get_child(0) as MeshInstance3D
		var tags: PackedVector2Array = car.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		var rear := false
		var front := false
		for tag in tags:
			rear = rear or tag.x==-1
			front = front or tag.x< -1.5
		check(rear and front,path+" mit Roll- und Lenkachsen")
		var before: Vector2 = car.get_instance_shader_parameter(&"wheel_travel")
		actor.move(1.1,.1)
		check(before!=car.get_instance_shader_parameter(&"wheel_travel"),path+" rollt")
		actor.move(1,.1)

	# Keep the convoy active while moving the spectator away. A distant
	# wheel should update once per cycle and catch up on the very next
	# close frame, using the same absolute pose as an unrestricted replay.
	var focus := actor.focus
	var v := actor.convoy.vehicles[0]
	var node := v.node as MeshInstance3D
	var expected: Vector2 = node.get_instance_shader_parameter(&"wheel_travel")
	actor.drivers.append(v.node.position)
	actor.focus = v.node.position+Vector3.RIGHT*300
	var changes := 0
	var last := expected
	for step in range(1,7):
		actor.move(1+step/120.0,1.0/120)
		var current: Vector2 = node.get_instance_shader_parameter(&"wheel_travel")
		changes += int(current!=last)
		last = current
	check(changes==1,"Entfernte Radanimation über sechs Schritte verteilt")
	actor.focus = v.node.position
	actor.move(1,0)
	check(expected==node.get_instance_shader_parameter(&"wheel_travel"),"Radstellung nach Kamerasprung aktuell")
	actor.drivers.clear()
	actor.focus = focus

func _bus() -> void:
	actor.drivers.clear()
	var buses := actor.convoy.vehicles.slice(Traffic.CARS+Traffic.TRUCKS)
	check(buses.size()==4,"Vier Linienbusse")
	actor.move(0,0)
	var bus := actor.convoy.vehicles[Traffic.CARS+Traffic.TRUCKS]
	for coach in buses:
		var ahead := actor.convoy.vehicles[coach.leader]
		var gap := fposmod(ahead.service_time()-coach.service_time(),coach.cycle)
		check(ahead.bus and absf(gap-coach.cycle/buses.size())<.01,"Gleichmäßiger Fahrplantakt beim Start")
		check(coach.distance<coach.stop or coach.dwell==coach.WAIT,"Kein Phantomhalt auf der Autobahn")
		if coach.distance>coach.entry:
			for truck in actor.convoy.vehicles.slice(Traffic.CARS,Traffic.CARS+Traffic.TRUCKS):
				var separation := absf(truck.to_exit()-coach.to_exit())
				check(separation>(truck.size.z+coach.size.z)*.5+1,"Linienbus startet in freier Lkw-Lücke")
	check(bus.bus and bus.size==Traffic.BUS,"Linienbus im Verkehrsverbund")
	# Their projected distances to the exit already overlap, but the
	# two vehicles are still separated by the verge of the on-ramp.
	var lorry := actor.convoy.vehicles[Traffic.CARS]
	bus.distance = bus.entry-bus.RESERVE
	bus.speed = 11
	bus.dwell = bus.WAIT
	lorry.distance = lorry.length-bus.to_exit()+4
	lorry.speed = 17
	actor.move(.1,.1)
	check(bus.speed>=11-5.2*.1,"Kein Sofortstopp neben einem Lkw auf der Auffahrtskurve")
	actor.move(0,0)
	var signals: Array[int] = []
	var halt := 0.0
	var joined := false
	var stop := Highway.Course.new().frame(6512)
	var arrivals: Array[float] = []
	var parked := Vector2.ZERO
	var lock := 0.0
	var lateral := 0.0
	var clear := true
	for i in 2100:
		actor.move(i*.1,.1)
		for coach in buses:
			if coach.distance==coach.stop and coach.dwell==0:
				check(coach.slot==buses[posmod(-arrivals.size(),buses.size())].slot,"Reihenfolge der Linienbusse")
				arrivals.append(i*.1)
			if coach.distance<coach.entry-50:
				continue
			for other in actor.convoy.vehicles:
				if other!=coach:
					clear = clear and _separated(coach,other)
		if arrivals.size()>buses.size():
			break
		if arrivals.size()==buses.size():
			continue
		if bus.distance>bus.stop+90 and bus.distance<bus.entry:
			var curve := absf(bus.site.bends[floori(bus.distance/Highway.STEP)])
			lateral = maxf(lateral,bus.speed*bus.speed*curve)
		var lights := int(bus.node.get_meta("warning_lights",0))
		var blink := lights & Traffic.HAZARDS
		if bus.distance<bus.entry and blink and (signals.is_empty() or signals.back()!=blink):
			signals.append(blink)
		var wheels: Vector2 = bus.node.get_instance_shader_parameter(&"wheel_travel")
		lock = maxf(lock,absf(wheels.y))
		if bus.distance==bus.stop:
			if halt==0:
				parked = wheels
			check(wheels==parked,"Räder stehen am Bordstein still")
			halt += .1
			var at := stop.inverse()*(bus.node.position*Vector3(1,Highway.Course.Y,1))
			check(absf(at.x-3.88)<.08 and absf(at.z)<.1,"Bus am Bordstein")
			check(is_zero_approx(bus.speed) and lights & Traffic.BRAKE,"Bremslicht beim Halt")
		if bus.distance>bus.entry+170 and bus.distance<bus.entry+220:
			joined = true
			check(absf(bus.node.position.z-Highway.lane(2))<.05,"Bus auf der rechten Autobahnspur")
	check(lock>.1,"Bus lenkt in der Kurve ein")
	check(lateral>2 and lateral<4.2,"Bus passt das Tempo an Dorfkurven und Autobahnauffahrt an")
	check(clear,"Lücken für alle Busse ab der Auffahrtskurve bis zur Raststätte")
	check(arrivals.size()==buses.size()+1,"Vier Halte und die nächste Fahrt des ersten Busses")
	for i in range(1,arrivals.size()):
		var interval := arrivals[i]-arrivals[i-1]
		check(absf(interval-bus.cycle/buses.size())<5,"Regelmäßiger Bustakt, Abstand %.1f s" % interval)
	check(joined and absf(halt-5)<.2,"Fünf Sekunden Halt, anschließend Auffahrt")
	check(signals==[Traffic.RIGHT,Traffic.HAZARDS,Traffic.LEFT],"Rechts blinken, Warnblinker, links blinken")
	actor.prepare_view(drive)

# A rival in the factory still changes colour while this viewport faces
# away. On a spectator cut the first frame uses the current race clock.
func _spray() -> void:
	var split := SubViewport.new()
	split.render_target_update_mode = SubViewport.UPDATE_DISABLED
	check(not Drive.EffectView.active(split),"Abgeschaltete zweite Kamera")
	split.render_target_update_mode = SubViewport.UPDATE_ONCE
	check(Drive.EffectView.active(split),"Einzelbild bei Pausenbeginn")
	split.free()
	var paint := actor.root.get_node("Paint/Mist") as Drive.Attractions.Mist
	var wash := actor.root.get_node("Wash/Mist") as Drive.Attractions.Mist
	var rival := field.cars[field.first_cpu]
	var shell := rival.get_child(0) as MeshInstance3D
	var camera := drive.camera
	var view := Transform3D(Basis.from_scale(Vector3(1,2,1)),Vector3.UP*18)
	var centre := view*paint.global_position
	var eye := centre+Vector3.UP*30
	camera.position = eye
	camera.look_at(eye+Vector3.UP,Vector3.BACK)
	drive.race.state = drive.race.FREE
	rival.position = paint.global_position
	actor.prepare_view(drive)
	actor.move(7,.1)
	actor.project_spray(camera,view,true)
	check(shell.has_meta(actor.Paint.TAG),"KI wird außerhalb des Bilds lackiert")
	check(not paint.visible and not wash.visible and not paint.material and not wash.material,
			"Keine Nebelmaterialien für einen verdeckten Gegner")
	rival.position = wash.global_position
	actor.prepare_view(drive)
	actor.move(9,.1)
	check(not shell.has_meta(actor.Paint.TAG),"KI wird außerhalb des Bilds gewaschen")
	camera.look_at(centre,Vector3.BACK)
	actor.project_spray(camera,view,true)
	check(paint.visible and not wash.visible and not wash.material,"Nur die sichtbare Kabine zeichnet")
	check(paint.material.get_shader_parameter("clock")==9.0 and paint.previous==actor.Paint.index_at(9),
			"Aktuelle Zeit und Farbe beim Einschalten")
	actor.move(13,.1)
	camera.position = view*wash.global_position+Vector3.UP*30
	actor.project_spray(camera,view,true)
	check(wash.visible and not paint.visible and paint.material.get_shader_parameter("clock")==9.0,
			"Inaktive Kabine ohne Shader-Updates")
	actor.project_spray(null,view,true)
	check(not wash.visible,"Kein Nebel bei deaktivierter Kamera")
	camera.position = eye
	actor.project_spray(camera,view,false)
	check(paint.visible and paint.previous==actor.Paint.index_at(13) and not paint.material.get_shader_parameter("night"),
			"Rückkehr ohne veralteten Sprühnebel")

func _scenery() -> void:
	var camera := drive.camera
	var view := Transform3D(Basis.from_scale(Vector3(1,1.0/actor.Y,1)),Vector3.UP*18)
	var car := actor.root.get_node("Traffic/Vehicle0") as MeshInstance3D
	var cab := actor.root.get_node("Railway/ICE/Cab0") as Node3D
	actor.drivers.clear()
	actor.move(.1,.1)
	var road := car.transform
	var train := cab.transform
	var wheel: Vector2 = car.get_instance_shader_parameter(&"wheel_travel")
	actor.move(0,.1)
	var old_road := car.transform
	var old_train := cab.transform
	camera.position = Vector3.UP*250
	camera.look_at(camera.position+Vector3.UP,Vector3.BACK)
	actor.project_scenery(camera,view,camera.get_frustum(),1)
	actor.move(.2,.2)
	actor.project_scenery(camera,view,camera.get_frustum(),1)
	check(not car.is_visible_in_tree() and not cab.is_visible_in_tree(),"Gegenverkehr und ICE außerhalb der Kamera")
	check(car.transform==old_road and cab.transform==old_train,"Keine Bewegung hinter der Kamera")
	for node: Node3D in [car,cab]:
		var point := view*node.global_position
		camera.position = point+Vector3.UP*30
		camera.look_at(point,Vector3.BACK)
		var before := actor.convoy.snapshot()
		actor.project_scenery(camera,view,camera.get_frustum(),.5)
		check(node.is_visible_in_tree() and node.transform.is_equal_approx(road if node==car else train),
				"Interpolierte Position nach Kamerasprung bei "+node.name)
		check(actor.convoy.snapshot()==before,"Kamerawechsel ändert keine Verkehrsdaten")
		# A beam can enter the view from behind the camera.
		var pose := view*node.global_transform
		var direction := (pose.basis.z if node==car else pose.basis.x).normalized()
		camera.position = pose.origin+direction*14
		camera.look_at(camera.position+direction)
		actor.project_scenery(camera,view,camera.get_frustum(),.5)
		check(camera.is_position_behind(pose.origin) and node.is_visible_in_tree(),
				"Lichtkegel bleibt vom Bildrand aus aktiv bei "+node.name)
	check(car.get_instance_shader_parameter(&"wheel_travel")==wheel,"Räder nach Kamerasprung aktuell")
	check(actor.gantries.size()==4,"Vier Schilderbrücken auf der A 38")
	for span: MeshInstance3D in actor.gantries:
		var centre := span.get_aabb().get_center()
		actor.focus = Vector3(centre.x+4,0,centre.z)
		var side := -1 if actor.mirror else 1
		camera.position = Vector3((centre.x-8)*side,18,centre.z)
		actor.project_scenery(camera,view,camera.get_frustum(),1)
		check(not span.visible,"Sicht aufs Fahrzeug unter "+span.name)
		camera.position.x = (centre.x+12)*side
		actor.project_scenery(camera,view,camera.get_frustum(),1)
		check(span.visible,"Schilderbrücke beim Blick zurück sichtbar")
	actor.project_scenery(null,view,[],1)
	check(not car.is_visible_in_tree() and not cab.is_visible_in_tree(),"Kein Gegenverkehr im inaktiven Teilbild")

func _test(mirror: bool) -> void:
	drive.race.config.set_value("night","7",true)
	check(drive.choose(Drive.Level.GERMANY,mirror,3),"Deutschland laden")
	actor = drive.level.get_node("Attractions")
	field = Field.new()
	field.setup(drive.level,drive.fleet,3,false,2)
	drive.race.field = field
	drive.weather.enabled = true
	actor.prepare_view(drive)
	_lookahead()
	_indicators()
	var cars := actor.root.get_node("Motorists") as Node3D
	var trucks := actor.root.get_node("Haulage") as Node3D
	actor.move(1,.1)
	_lights(cars,trucks)
	_wheels()
	_bus()
	_express()
	_tailgate()
	_express_exit()
	_turbo()
	_green()
	if not mirror:
		actor.drivers.clear()
		_motion(cars,trucks)
		actor.prepare_view(drive)
	_contact(cars.get_child(0),Traffic.ESTATE,1)
	_contact(trucks.get_child(0),Traffic.LORRY,2)
	_open_lane()
	_jam(false)
	_jam(true)
	drive.weather.enabled = false
	actor.prepare_view(drive)
	actor.move(1,.1)
	check(not cars.visible and not trucks.visible and actor.count==0,"Verkehr ohne Hindernisse")
	check(actor.root.get_node("Traffic").visible,"Gegenverkehr bleibt sichtbar")
	_spray()
	_scenery()
	drive.race.field = null
	field = null

func run() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant","eigen")
	cfg.save("user://blitz-verkehr-start.cfg")
	drive = Drive.new()
	drive.race.save_path = "user://blitz-verkehr.cfg"
	root.add_child(drive)
	drive.set_physics_process(false)
	await process_frame
	_test(false)
	_test(true)
	drive.free()
	print("Verkehr und Überholen | Fehler ",failures)
	quit(1 if failures else 0)
