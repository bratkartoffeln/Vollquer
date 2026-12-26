extends "res://tests/course.gd"
## Windows telemetry at throttle release and at the first airborne tick.
const Drive = preload("../tracks/drive.gd")
# Track, x, z, m/s, yaw, model, airborne m/s, x, z, outcome, first impact x, z.
const RUNS := [
	[2,-200.786,91.8825,39.6007,1.1053,0,31.7019,-209.1894,87.5441,"Ins Wasser gefallen",-228.3578,77.3391],
	[5,68.8725,-93.2847,47.8364,-2.2564,0,40.0827,75.3447,-87.9811,"",92.6401,-73.6662],
	[4,108.9632,-9.7635,46.2385,3.0509,5,41.0813,107.8303,2.4415,"Am Felsen abgestürzt",105.6731,24.68],
	[4,108.9677,-9.8895,48.1156,3.0509,0,38.7658,108.0068,0.3948,"Am Felsen abgestürzt",105.7835,23.2234],
	[3,146.2682,-205.2376,49.5512,3.1099,0,42.0152,145.9903,-196.5164,"",144.2745,-150.8208],
	[3,144.4924,-206.5161,40.1944,3.0438,0,32.8666,143.5085,-196.54,"Sprung verfehlt",139.8949,-164.9719],
	[5,67.41,-94.4715,46.8734,-2.2565,5,40.737,77.487,-86.218,"Am Felsen abgestürzt",90.6854,-75.3122],
	[5,72.1886,-90.552,46.613,-2.2565,5,43.7675,77.8832,-85.8946,"",94.9237,-71.8113],
	[6,-52.966,-31.2765,46.3205,0.0383,5,41.5164,-53.4496,-43.8844,"",-54.7637,-74.8137],
	[6,-53.0045,-32.2823,48.9281,0.0383,0,41.4243,-53.336,-40.9269,"",-54.6885,-72.7102],
	[6,-53.104,-31.0007,36.6058,0.0446,0,28.9652,-53.5478,-40.9386,"Am Felsen abgestürzt",-54.5959,-62.1815]
]
var drive: Drive
var max_speed_error := 0.0
var max_distance_error := 0.0
var max_impact_error := 0.0

func trial(row: Array, mirror: bool) -> void:
	var sign_x := -1.0 if mirror else 1.0
	var ramp := 1 if row[0] in [2,5] else 0
	var name := "%s Modell %s Spiegel %s Start %s" % [row[0],row[5],mirror,row[3]]
	check(drive.choose(row[0],mirror),"Strecke "+name)
	drive.weather.enabled = false
	drive.spawn(3+row[5])
	await physics_frame
	var car := drive.car
	var rear := Vector3(-0.9405,0,1.485) if row[5]==0 else Vector3(-1.1385,0,4.2075)
	var front := Vector3(0.891,0,-1.782) if row[5]==0 else Vector3(1.188,0,-2.376)
	check(car.flight.corners[0].is_equal_approx(rear),"Heck "+name)
	check(car.flight.corners[2].is_equal_approx(front),"Front "+name)
	var at := Vector3(sign_x*row[1],drive.level.lips[ramp].y,row[2])
	var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*4,at-Vector3.UP*4,1)
	var hit := car.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty(),"Anfahrt "+name)
	if hit.is_empty():
		return
	drive.restore()
	car.reset_at(hit.position+Vector3.UP*car.height,row[3],sign_x*row[4])
	pedals(0,0,0)
	for tick in 90:
		await physics_frame
		if drive.jump>=0:
			break
	check(drive.jump==ramp,"Absprung "+name)
	var speed_error := absf(drive.flight_velocity.length()-row[6])
	var distance_error := Vector2(drive.takeoff.x,drive.takeoff.z).distance_to(Vector2(sign_x*row[7],row[8]))
	max_speed_error = maxf(max_speed_error,speed_error)
	max_distance_error = maxf(max_distance_error,distance_error)
	check(speed_error<2,"Tempo "+name)
	check(distance_error<1.2,"Position "+name)
	for tick in 200:
		await physics_frame
		if drive.jump<0:
			break
	var impact_error := Vector2(car.position.x,car.position.z).distance_to(Vector2(sign_x*row[10],row[11]))
	max_impact_error = maxf(max_impact_error,impact_error)
	check(impact_error<4.0,"Aufsetzpunkt "+name)
	check(drive.jump<0 and car.systems.landings==int(row[9]=="") and car.systems.wreck_reason==row[9],
		"Landung "+name+" | "+car.systems.wreck_reason)

func run() -> void:
	drive = Drive.new()
	root.add_child(drive)
	for mirror in [false,true]:
		for row in RUNS:
			await trial(row,mirror)
		print("Spiegel ",mirror," | maximale Abweichung ",max_speed_error," m/s und ",max_distance_error," m am Absprung, ",max_impact_error," m beim Aufprall")
		max_impact_error = 0
		max_speed_error = 0
		max_distance_error = 0
	drive.queue_free()
	await process_frame
	print("Anfahrten | Fehler ",failures)
	quit(1 if failures else 0)
