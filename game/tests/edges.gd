extends "res://tests/course.gd"
## Probe the actual playable course, including its ramps, rail contacts and recovery.
## Usage: --script tests/edges.gd -- COURSE_INDEX RESULT.json [CAR_SLOT] [BASELINE.json]
const Drive = preload("../tracks/drive.gd")
const Level = preload("../tracks/level.gd")
const Fleet = preload("../tracks/fleet.gd")
var drive: Drive

func coords(p: Vector3) -> Array:
	return [snappedf(p.x,0.001),snappedf(p.y,0.001),snappedf(p.z,0.001)]

func edge_id(a: Array, b: Array) -> Array:
	return [Vector3(a[0],a[1],a[2]),Vector3(b[0],b[1],b[2])]

func cast(a: Vector3, b: Vector3, mask := 1) -> Dictionary:
	return drive.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,mask))

func boundaries() -> Array:
	var edges := {}
	var road := drive.level.road
	for i in range(0,road.size(),3):
		for j in 3:
			var a := road[i+j]
			var b := road[i+(j+1)%3]
			var c := road[i+(j+2)%3]
			var key := [a,b] if a<b else [b,a]
			edges[key] = null if edges.has(key) else c
	var result := []
	for edge: Array in edges:
		if edges[edge]==null:
			continue
		var a: Vector3 = edge[0]
		var b: Vector3 = edge[1]
		var p := (a+b)/2
		var axis := (b-a).cross(Vector3.UP).normalized()
		if axis.is_zero_approx():
			continue
		if axis.dot(edges[edge]-p)>0:
			axis = -axis
		var at := p+Vector3.UP*0.55
		var rail := not cast(at-axis*0.4,at+axis*0.4,4).is_empty()
		result.append([a,b,axis,rail])
	return result

func trial(a: Vector3, b: Vector3, outward: Vector3, angle: float, speed: float) -> Dictionary:
	var p := (a+b)/2
	var along := (b-a).slide(Vector3.UP).normalized()
	var dir := outward.rotated(Vector3.UP,deg_to_rad(angle))
	var approach := p-dir*5.5
	var ground := cast(approach+Vector3.UP*3,approach-Vector3.UP*3)
	var row := {"angle":angle,"speed":speed,"result":"start"}
	if not ground or ground.normal.y<0.45:
		return row
	var car := drive.car
	var s := car.systems
	drive.safe = drive.level.points.find(drive.level.nearest_frame(ground.position).origin)
	drive.restore()
	s.damage.fill(0)
	s.tick = 0
	s.shield_until = 0
	var yaw := atan2(-dir.x,-dir.z)
	car.reset_at(ground.position+Vector3.UP*(car.height+0.07),speed,yaw)
	car.reset_physics_interpolation()
	var crossed := false
	var supported := false
	var last := p
	var air := 0
	var impact := s.impacts
	var explosions := s.explosions
	for tick in 360:
		await physics_frame
		if tick<16 and car.contacts>=3:
			supported = true
		if tick==16 and not supported:
			return row
		if drive.jump>=0:
			row.result = "jump"
			return row
		var delta := car.position-p
		if not crossed and delta.dot(outward)>=0:
			if absf(delta.dot(along))>(b-a).slide(Vector3.UP).length()*0.5+0.1:
				row.result = "miss"
				return row
			crossed = true
		if car.contacts>=2:
			last = car.position
			air = 0
		else:
			air += 1
		if not car.visible:
			var fall := drive.hud.info in ["Von der Strecke abgekommen","Am Felsen abgestürzt","Ins Wasser gefallen"]
			row.result = "fall" if crossed and fall and last.distance_to(p)<6 else "remote"
			row.last = coords(last)
			row.drop = snappedf(last.y-s.crash_position.y,0.1)
			for i in 395:
				await physics_frame
			row.reset = coords(drive.restored_at)
			row.recovered = car.visible and car.contacts>=2 and s.explosions==explosions+1
			return row
		if tick>=58 and air==0 and car.contacts>=3:
			if not crossed:
				row.result = "rail" if s.impacts>impact else "miss"
			elif last.distance_to(p)>3:
				row.result = "land" if delta.y< -2.0 else "road"
			else:
				continue
			return row
		if tick>=90 and not crossed and air<10:
			row.result = "rail" if s.impacts>impact else "miss"
			return row
	row.result = "unresolved"
	return row

func probe_drives() -> void:
	# Steer from the ordinary grid, including a control run on the same hill.
	# Report, rather than require, falls so that repaired edges can be retested.
	for entry in [[0,145,1],[0,157,1],[0,220,-1],[6,0,1]]:
		drive.choose(entry[0])
		drive.spawn(3+5)
		drive.weather.enabled = false
		var car := drive.car
		var line := drive.free_line
		var distance := 0.0
		var last := car.position
		var at := 0.0
		for tick in 80:
			await physics_frame
		for tick in 1600:
			if tick%4==0:
				var speed := car.linear_velocity.slide(Vector3.UP).length()
				distance = line.project(car.position,distance)
				var target := (line.at(distance+clampf(speed*0.48,8,24))-car.position).slide(Vector3.UP)
				var error := (-car.basis.z.slide(Vector3.UP)).signed_angle_to(target,Vector3.UP)
				var steer := clampf(-error*3.1+car.angular_velocity.y*0.17,-1,1)
				pedals(1,0,steer if distance<entry[1] else entry[2])
			await physics_frame
			if car.contacts>=2:
				last = car.position
				at = distance
			if not car.visible or distance>entry[1]+100:
				break
		pedals(0,0,0)
		print(entry," | ",car.systems.explosions," Explosionen | letzter Kontakt ",roundi(at)," m ",last," ",drive.hud.info)
		for tick in 410:
			await physics_frame
		check(car.contacts>=2 and car.visible,"Schulbus nach der Testfahrt")
	drive.queue_free()
	await process_frame
	quit(1 if failures else 0)

func probe_targets(directory: String) -> void:
	# The probe files come from the seven Windows courses.
	for index in Level.GERMANY:
		var path := directory.path_join("%d-targets.json" % index)
		var targets = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not targets is Array or not drive.choose(index):
			quit(1)
			return
		await physics_frame
		var counts := {}
		for item in targets:
			var result := "empty"
			if item.at:
				var p := Vector3(item.at[0],item.at[1],item.at[2])
				# The original retries at X - 20 units. Test the imported
				# pavement near the target deck, ignoring roads far below it.
				result = "gap"
				for x: float in [0.0,-0.9]:
					var q := p+Vector3.RIGHT*x
					var hit := cast(q+Vector3.UP*5.25,q-Vector3.UP*3)
					var bridge: bool = hit and hit.position.y-q.y>=3
					if bridge:
						hit = cast(q+Vector3.UP*2.99,q-Vector3.UP*3)
					if hit and absf(hit.position.y-q.y)<3 and hit.normal.y>0.45:
						result = "lower" if bridge else ("first" if x==0 else "retry")
						item.hit = coords(hit.position)
						break
			item.result = result
			counts[result] = counts.get(result,0)+1
		var output := FileAccess.open(directory.path_join("%d-ground.json" % index),FileAccess.WRITE)
		if not output:
			quit(1)
			return
		output.store_string(JSON.stringify(targets))
		output.close()
		print(Level.FILES[index]," ",targets.size()," Ziele ",counts)
	drive.queue_free()
	await process_frame
	quit()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or (args[0]!="--drives" and args.size()<2):
		quit(1)
		return
	drive = Drive.new()
	root.add_child(drive)
	if args[0]=="--drives":
		await probe_drives()
		return
	if args[0]=="--targets":
		await probe_targets(args[1])
		return
	var index := args[0].to_int()
	var slot := args[2].to_int() if args.size()>2 else 0
	if index<0 or index>=Level.course_count() or slot<0 or slot>=Fleet.NAMES.size():
		quit(1)
		return
	if not drive.imported or not drive.fleet.physical or not drive.choose(index):
		printerr("Import fehlt")
		quit(1)
		return
	drive.spawn(3+slot)
	drive.weather.enabled = false
	for i in 10:
		await physics_frame
	# Replay the same oblique approaches even where a new barrier now exists.
	var extra := {}
	if args.size()>3:
		var baseline = JSON.parse_string(FileAccess.get_file_as_string(args[3]))
		if not baseline is Dictionary or baseline.track!=Level.FILES[index] or baseline.model!=Fleet.NAMES[slot]:
			quit(1)
			return
		for old in baseline.edges:
			if not old.rail:
				extra[edge_id(old.a,old.b)] = true
	var edges := boundaries()
	var results := []
	var counts := {}
	var bad := 0
	for edge: Array in edges:
		var row := {"a":coords(edge[0]),"b":coords(edge[1]),"rail":edge[3],"trials":[]}
		var oblique: bool = not edge[3] or extra.has(edge_id(row.a,row.b))
		for angle: int in ([0,-45,45] if oblique else [0]):
			var test := await trial(edge[0],edge[1],edge[2],angle,20)
			row.trials.append(test)
			counts[test.result] = counts.get(test.result,0)+1
			if test.get("recovered",true)==false:
				bad += 1
		results.append(row)
		if results.size()%100==0:
			print(Level.FILES[index]," ",results.size(),"/",edges.size())
	var output := FileAccess.open(args[1],FileAccess.WRITE)
	if not output:
		quit(1)
		return
	output.store_string(JSON.stringify({"track":Level.FILES[index],"model":Fleet.NAMES[slot],"edges":results}))
	output.close()
	print(Level.FILES[index]," ",Fleet.NAMES[slot]," ",counts," | Rückkehrfehler ",bad)
	drive.queue_free()
	await process_frame
	quit(0 if results and counts.get("rail",0)>0 and bad==0 else 1)
