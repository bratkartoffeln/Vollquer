extends Node3D
## Low-poly scenery for the arcade race. No additional Jolt bodies.
const Art = preload("../drive/visuals.gd")
const Spool = preload("spool.gd")
const Systems = preload("systems.gd")
const Line = preload("line.gd")
const Kit = preload("equipment.gd")
const INK := Color("102538")
const YELLOW := Color("ffbf16")
const GREEN := Color("18ff9e")
const RED := Color("f52f35")
const PALETTE := [RED,GREEN,YELLOW,Color("65baff"),Color("fa77ca")]
var art := Art.new()
var drums: Array[Node3D] = []
var shade: Array[MeshInstance3D] = []
var ground := PackedFloat32Array()
var crowds: Array[Node3D] = []
var warning := ""
var kit: Kit
var platen := Node3D.new()
var beacon := Node3D.new()
var blasts := {}
var normal_scales := PackedVector3Array()
const MARKS := 256
var rubber := MultiMesh.new()
var rear := PackedVector3Array()
var next_mark := 0
var cursor := 0

func setup(equipment: Kit, route: Line) -> void:
	kit = equipment
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_tracks()
	_groves(route)
	_press()
	for spool in kit.spools:
		_crossing(spool)
	for car in kit.cars:
		normal_scales.append(car.shell.scale)
		var patch := art.box(self,Vector3(1.86,0.015,3.8),Vector3.ZERO,Color("24212a"))
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shade.append(patch)
		ground.append(car.position.y-car.height)
		rear.append(Vector3.INF)
		rear.append(Vector3.INF)

# Two groves frame the outer bends. Use the same six-sided mesh for every crown.
func _groves(route: Line) -> void:
	var shape := CylinderMesh.new()
	shape.radial_segments = 6
	shape.rings = 0
	shape.top_radius = 0
	shape.bottom_radius = 1
	shape.height = 1
	var leaves := StandardMaterial3D.new()
	leaves.vertex_color_use_as_albedo = true
	shape.material = leaves
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	var trunks := Node3D.new()
	add_child(trunks)
	for end: int in [-1,1]:
		var positions := PackedVector3Array()
		for i in range(0,route.size,3):
			if route.points[i].x*end < 139:
				continue
			for side: int in [-1,1]:
				var pos := route.points[i]+route.right[i]*side*rng.randf_range(12.5,17.0)
				pos.y = -0.8
				positions.append(pos)
				art.box(trunks,Vector3(0.65,2.4,0.65),pos+Vector3.UP*1.2,Color("593836"))
		var batch := MultiMesh.new()
		batch.mesh = shape
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.instance_count = 2*positions.size()
		for i in positions.size():
			var scale_y := rng.randf_range(0.75,1.3)
			var color := Color("106955").lerp(Color("58ac4a"),rng.randf())
			for level in 2:
				var radius := 2.45-level*0.68
				var at := positions[i]+Vector3.UP*(3+level*1.8)*scale_y
				var pose := Transform3D(Basis(Vector3.UP,i),at)
				batch.set_instance_transform(2*i+level,pose.scaled_local(Vector3(radius,3.8*scale_y,radius)))
				batch.set_instance_color(2*i+level,color.lightened(0.1*level))
		var trees := MultiMeshInstance3D.new()
		trees.multimesh = batch
		add_child(trees)
	Art.batch_boxes(trunks)

# A single, fixed-size ring of tyre marks shared by the whole field.
func _tracks() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	plane.material = art.paint(Color("20242d"))
	rubber.mesh = plane
	rubber.transform_format = MultiMesh.TRANSFORM_3D
	rubber.instance_count = MARKS
	rubber.visible_instance_count = 0
	var tracks := MultiMeshInstance3D.new()
	tracks.multimesh = rubber
	tracks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tracks)

func _skid(i: int) -> void:
	var car := kit.cars[i]
	var skid := car.visible and car.contacts >= 3 and car.linear_velocity.length_squared() > 200 and (
		car.slide > 0.1 or absf(car.angular_velocity.y) > 0.67)
	for side in 2:
		var j := i*2+side
		var wheel := car.wheels[side+2]
		if not skid or not wheel.is_colliding():
			rear[j] = Vector3.INF
			continue
		var point := wheel.get_collision_point()+Vector3.UP*0.035
		var segment := point-rear[j]
		if segment.is_finite() and segment.length() > 0.1 and segment.length() < 5:
			var pose := Transform3D(Basis.looking_at(segment),point-segment*0.5)
			rubber.set_instance_transform(cursor,pose.scaled_local(Vector3(0.26,1,segment.length()+0.09)))
			cursor = (cursor+1)%MARKS
			rubber.visible_instance_count = mini(MARKS,rubber.visible_instance_count+1)
		rear[j] = point

func _crossing(zone: Spool) -> void:
	var road := Node3D.new()
	add_child(road)
	road.transform = zone.frame
	# Arrow pad on one side only. Leave the other half clear for dodging.
	var at := Vector3(zone.lane,0.10,Spool.TAKEOFF)
	art.box(road,Vector3(Spool.WIDTH,0.12,5.6),at,INK)
	for side: int in [-1,1]:
		art.box(road,Vector3(0.23,0.14,5.6),at+Vector3(side*2.39,0.02,0),GREEN)
		for j in 3:
			art.box(road,Vector3(2.22,0.14,0.53),at+Vector3(side*0.9,0.03,1.66*(j-1)),GREEN).rotation.y = -side*0.48
		var x := side*(zone.width+1.6)
		art.box(road,Vector3(3.2,0.9,5.5),Vector3(x,0.16,0),INK)
		for j in [-1,1]:
			var anchor := Vector3(x,1.2,j*2.3)
			art.box(road,Vector3(2.8,2.1,0.86),anchor,RED)
			for k in 4:
				art.box(road,Vector3(0.34,0.16,0.94),anchor+Vector3(k*0.68-1,1.06,0),YELLOW).rotation.y = 0.34
		for j in range(-5,6):
			var mark := Vector3(j*zone.width/6,0.08,side*1.72)
			art.box(road,Vector3(zone.width/13,0.03,0.44),mark,YELLOW).rotation.y = 0.34
		_stand(road,side,zone.width)
	Art.batch_boxes(road)
	var drum := Node3D.new()
	road.add_child(drum)
	drums.append(drum)
	_cylinder(drum,0.62,1.86,0,Color("793844"))
	for side: int in [-1,1]:
		_cylinder(drum,Spool.RADIUS,0.23,side*0.94,YELLOW)
		_cylinder(drum,0.43,0.26,side*0.95,INK)
		for j in 8:
			var angle := j*PI/4
			var pos := Vector3(sin(angle)*0.67,cos(angle)*0.67,side*0.94)
			art.box(drum,Vector3(0.22,0.39,0.26),pos,RED).rotation.z = -angle
	for j in 6:
		_cylinder(drum,0.65,0.12,j*0.27-0.68,Color("fc7139"))
	Art.batch_boxes(drum)

func _cylinder(parent: Node3D, radius: float, length: float, z: float, color: Color) -> void:
	var part := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.radial_segments = 12
	shape.rings = 0
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = length
	shape.material = art.paint(color)
	part.mesh = shape
	part.rotation.x = PI/2
	part.position.z = z
	parent.add_child(part)

func _stand(road: Node3D, side: int, width: float) -> void:
	var stand := Node3D.new()
	road.add_child(stand)
	stand.position = Vector3(side*(width+4.4),0,11)
	stand.rotation.y = PI if side > 0 else 0
	var crowd := Node3D.new()
	stand.add_child(crowd)
	crowds.append(crowd)
	for row in 2:
		art.box(stand,Vector3(1.4,1.65+row,14),Vector3(0.75-row*1.4,0.25+row*0.5,0),INK)
		for j in 10:
			var pos := Vector3(0.75-row*1.4,1.58+row,j*1.36-6.1)
			var color: Color = PALETTE[(j*3+row)%5]
			art.box(crowd,Vector3(0.70,0.91,0.8),pos,color)
			art.box(crowd,Vector3(0.76,0.6,0.9),pos+Vector3.UP*0.68,Art.WHITE)
			art.box(crowd,Vector3(0.16,0.28,0.81),pos+Vector3(0.36,0.7,0),INK)
			art.box(crowd,Vector3(0.22,0.83,0.22),pos+Vector3(0,0.53,0.57),color).rotation.x = 0.28
	Art.batch_boxes(crowd)
	Art.batch_boxes(stand)

func _press() -> void:
	var base := Node3D.new()
	add_child(base)
	base.transform = kit.press.pose
	base.add_child(platen)
	base.add_child(beacon)
	art.box(base,Vector3(1.35,6.8,2.1),Vector3(-4.4,2.4,0),INK)
	art.box(base,Vector3(5,0.65,0.86),Vector3(-2,5.6,0),YELLOW)
	art.box(platen,Vector3(4.2,0.68,3.8),Vector3.UP*0.34,RED)
	art.box(platen,Vector3(3.8,0.22,3.4),Vector3.UP*0.72,INK)
	art.box(platen,Vector3(0.75,4.6,0.75),Vector3.UP*2.9,Color("abc6d1"))
	for side: int in [-1,1]:
		for i in 5:
			art.box(platen,Vector3(0.42,0.12,0.86),Vector3(i*0.73-1.42,0.86,side*1.35),YELLOW).rotation.y = 0.43
		art.box(beacon,Vector3(0.48,0.06,5.6),Vector3(0,0.10,0),RED).rotation.y = side*0.78
	Art.batch_boxes(base)
	Art.batch_boxes(platen)
	Art.batch_boxes(beacon)

func _blast(slot: int, elapsed: int) -> void:
	if elapsed < 0 or elapsed >= Systems.CRASH:
		if blasts.has(slot):
			blasts[slot].free()
			blasts.erase(slot)
		return
	if not blasts.has(slot):
		var burst := Node3D.new()
		add_child(burst)
		burst.position = kit.cars[slot].systems.crash_position
		burst.position.y = maxf(ground[slot],burst.position.y)
		for j in 18:
			var color: Color = [YELLOW,RED,Color("fff2a1"),Color("413747")][j%4]
			art.box(burst,Vector3.ONE,Vector3.ZERO,color).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		blasts[slot] = burst
	var t := float(elapsed)/Systems.HZ
	for j in 18:
		var spark: MeshInstance3D = blasts[slot].get_child(j)
		var offset := Vector3.RIGHT.rotated(Vector3.UP,j*2.4)*t*(2+j%7)
		offset.y = maxf(0.15,t*(4+j%5)-6*t*t)
		spark.position = offset
		spark.rotation = Vector3(t*7,j+t*3,t*5)
		spark.scale = Vector3.ONE*(1.9 if j < 8 else 0.64)*(1-smoothstep(0.05,0.8,t))

func _squash(i: int, tick: int) -> void:
	var car := kit.cars[i]
	var flat := clampf((car.systems.flattened_until-tick)/12.0,0,1) if tick >= 0 else 0.0
	car.shell.scale = normal_scales[i]*Vector3(1+0.38*flat,1-0.8*flat,1+0.1*flat)
	car.shell.position.y = -flat*car.height*0.62
	for rim in car.rims:
		rim.scale = Vector3(1+flat,1-0.65*flat,1-0.65*flat)
	_blast(i,tick-car.systems.exploded_at)

func update() -> void:
	var tick := kit.race.tick
	var player := kit.cars[0]
	warning = ""
	platen.position.y = kit.press.clearance(tick)
	beacon.visible = posmod(tick,kit.press.CYCLE) > 64 and tick%30 < 18
	var approaching := kit.press.pose.inverse()*player.position
	if approaching.z > 3 and approaching.z < 45 and absf(approaching.x) < 9:
		warning = "Presse!   ·   Rechts vorbei"
	for i in drums.size():
		var zone := kit.spools[i]
		var x := zone.side_at(tick)
		drums[i].position = Vector3(x,Spool.RADIUS+0.07,0)
		drums[i].rotation.z = -x/Spool.RADIUS
		var local := zone.frame.inverse()*player.position
		if local.z > 3 and local.z < 65 and absf(local.x) < 10 and player.linear_velocity.dot(zone.frame.basis.z) < -5:
			warning = "Trommel!   ·   Sprung "+("links" if zone.lane < 0 else "rechts")
	for i in crowds.size():
		crowds[i].position.y = 0.32*absf(sin(tick*0.047+i))
	if tick >= next_mark:
		next_mark = tick+7
		for i in kit.cars.size():
			_skid(i)
	for i in shade.size():
		_squash(i,tick)
		var car := kit.cars[i]
		if car.contacts >= 2:
			ground[i] = car.position.y-car.height
		var pos := car.get_global_transform_interpolated().origin
		pos.y = ground[i]+0.035
		shade[i].visible = car.visible
		shade[i].transform = Transform3D(Basis(Vector3.UP,car.rotation.y),pos)
