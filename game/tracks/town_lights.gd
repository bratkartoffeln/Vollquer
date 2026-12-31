extends Node3D
const Level = preload("level.gd")
const EffectView = preload("effect_view.gd")
const TownWindows = preload("town_windows.gd")
const IslandLights = preload("island_lights.gd")
var island: IslandLights
const GoldLift = preload("gold_lift.gd")
var lift: GoldLift
const Lava = preload("lava.gd")
var lava: Lava
var mouths := PackedVector3Array()
const CRANE := 22
const PORT := 23
const STARBOARD := 24
const RED := Vector3(1.0,0.015,0.005)
const GREEN := Vector3(0.01,1.0,0.24)
var navigation := PackedVector3Array()
var vessel_tilt := PackedVector3Array()
var crane_tip := Vector3.ZERO
const STREET := 10
const SIGNAL := 11
const MINE := 12
const CAMPFIRE := 13
const ForestFires = preload("forest_fires.gd")
var fires: ForestFires
var campfires := PackedVector3Array()
var houses: TownWindows
var trucks: Array[Level.Moving] = []
var lanterns := PackedVector3Array()
var harbour: Array[Node3D] = []
var signals := PackedVector3Array()
var mines := PackedVector3Array()
var halos: Array[MeshInstance3D] = []
var meshes := {}
var used := 0
var frustum: Array[Plane]

func setup(level: Level, index: int, gold_lift: GoldLift) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	houses = TownWindows.new(index)
	if index==5:
		lava = Lava.new(level)
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var globes := PackedVector3Array()
	var posts := PackedVector3Array()
	# Island roads replace triangles without removing their old vertices.
	# Only the triangle list that gets drawn may contribute window lights.
	var solid := PackedInt32Array()
	if index==2 and arrays[Mesh.ARRAY_INDEX]!=null:
		solid = arrays[Mesh.ARRAY_INDEX]
	var indexed := not solid.is_empty()
	var count := solid.size() if indexed else points.size()
	if index in [3,5,6] and level.layers:
		# The original faces precede all subdivisions. Use their complete
		# UV diagonals once per fire bed, window and lava vein.
		count = level.layers.faces*3
	for first in range(0,count,3):
		var i := solid[first] if indexed else first
		if uv[i].x<0:
			continue
		var tile := Vector2i(uv[i]*houses.atlas_size/64)
		var id := tile.x+tile.y*16
		if lava:
			lava.face(id,terrain.transform,points,uv,i)
		if index==3 and id in [82,125]:
			# Each painted fire bed spans two triangles. Their shared
			# diagonal passes through the embers, even on sloped ground.
			for j in 3:
				var a := i+j
				var b := i+(j+1)%3
				var span := (uv[a]-uv[b]).abs()*houses.atlas_size
				if span.x<50 or span.y<50:
					continue
				var center := terrain.transform*((points[a]+points[b])*0.5)
				if not campfires.has(center) and campfires.size()<4:
					houses.radial(center+Vector3.UP*0.38,CAMPFIRE+campfires.size())
					campfires.append(center)
		if index==2 and id in [138,170]:
			var vertices := globes if id==138 else posts
			for j in 3:
				vertices.append(terrain.transform*points[i+j])
		var before := houses.lamps.size()
		# The hanging signals and the mine sign tilt further than walls.
		var tilted := index==1 and id in [144,169]
		houses.face(tile,terrain.transform,points,uv,i,0.5 if tilted else 0.3)
		if index==5 and id==108:
			# Four lower glass faces share the tip on the post. The upper
			# cap (110) and post (109) stay dark.
			var tip := points[i]
			for j in [1,2]:
				if points[i+j].y<tip.y:
					tip = points[i+j]
			var bulb := terrain.transform*tip+Vector3.UP*0.27
			if not lanterns.has(bulb):
				lanterns.append(bulb)
				houses.radial(bulb,STREET)
		elif index==1 and id==108:
			var bulb := terrain.transform*points[i+2]+Vector3.UP*0.32
			if not lanterns.has(bulb):
				lanterns.append(bulb)
				houses.radial(bulb,STREET)
		elif houses.lamps.size()>before:
			var lamp := houses.lamps[before]
			var point := Vector3(lamp.x,lamp.y,lamp.z)
			if index==1 and id==144:
				signals.append(point)
				houses.lamps[before].w = SIGNAL
			elif index==1 and id==169:
				mines.append(point)
				houses.lamps[before].w = MINE
			elif (index==1 and id==170) or (index==5 and id==117):
				houses.lamps[before].w = STREET
	if index==1:
		lift = gold_lift
		for actor in level.actors:
			if actor.kind==300 and actor.bounds.size.z>15:
				trucks.append(actor)
	elif index==6:
		for i in level.sources.size():
			if level.source_types[i]==354:
				houses.radial(level.sources[i],STREET)
	elif index==2:
		island = IslandLights.new()
		add_child(island)
		island.setup(level)
		island.street_lamps(globes,posts)
		for point in island.streets:
			houses.radial(point,STREET)
	elif index==3:
		# Centres of the two openings in the carved stone faces (tile 205).
		for p in [Vector3(-194.3,-4.65,-157.5),Vector3(-162.1,-5.52,-161.1)]:
			mouths.append(Vector3(-p.x if level.reflected else p.x,p.y,p.z))
		fires = ForestFires.new()
		add_child(fires)
		fires.setup(campfires,level.reflected)
		for i in range(campfires.size(),fires.anchors.size()):
			houses.radial(fires.anchors[i]+Vector3.UP*0.9,CAMPFIRE+4+i%4)
	if lava:
		_harbour_lights(level.reflected)
		harbour = IslandLights.street_fixtures(self,lanterns.size())
		lava.bind(houses,level.paint)
	houses.bind(level.paint)

func _harbour_lights(mirror: bool) -> void:
	# Outermost joint of the lattice boom (164), just above the steel.
	crane_tip = Vector3(-92.79 if mirror else 92.79,-7.47,99.63)
	houses.radial(crane_tip,CRANE)
	# Forward roof corners, port first. Fishing boats (149) face opposite
	# directions. The freighter (91) points towards the container deck.
	for pair in [
		[Vector3(64.845,-13.57,104.805),Vector3(68.265,-13.57,108.765)],
		[Vector3(50.67,-13.55,123.39),Vector3(47.295,-13.55,119.385)],
		[Vector3(52.02,-8.84,139.68),Vector3(59.715,-8.9,148.23)]
	]:
		for side in 2:
			# Reflection reverses handedness. Keep red left of the bow.
			var at: Vector3 = pair[1-side if mirror else side]
			if mirror:
				at.x = -at.x
			navigation.append(at)
			houses.radial(at,PORT if side==0 else STARBOARD)

func _glow(point: Vector3, colour: Vector3, diameter: float) -> void:
	if not frustum.is_empty() and not EffectView.sphere(frustum,point,diameter*.5+.14):
		return
	var key := Vector4(colour.x,colour.y,colour.z,diameter)
	if not meshes.has(key):
		var quad := QuadMesh.new()
		var halo := ShaderMaterial.new()
		halo.shader = preload("rear_glow.gdshader")
		halo.set_shader_parameter("colour",colour)
		halo.set_shader_parameter("omni",true)
		halo.set_shader_parameter("diameter",diameter)
		halo.set_shader_parameter("intensity",0.48 if diameter>3 else 0.9)
		quad.material = halo
		meshes[key] = quad
	if used==halos.size():
		var glow := MeshInstance3D.new()
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.extra_cull_margin = 2.2
		add_child(glow)
		halos.append(glow)
	var node := halos[used]
	node.mesh = meshes[key]
	node.position = point
	node.show()
	used += 1

func project(level: Level, view: Transform3D, fronts: PackedVector4Array,
		lamps: PackedVector4Array, axes: PackedVector4Array, planes: Array[Plane] = []) -> void:
	frustum = planes
	if island:
		island.project(view,level.clock,planes)
	if fires:
		fires.project(view,level.clock)
		used = 0
		var sources := PackedVector4Array()
		for i in mouths.size():
			var p := view*mouths[i]
			var angle := (0.31 if i==0 else -0.21)*(-1.0 if level.reflected else 1.0)
			sources.append(Vector4(p.x,p.y,p.z,angle))
			if not planes.is_empty() and not EffectView.sphere(planes,p,14):
				continue
			var inside := p-Vector3(sin(angle),0,cos(angle))*3.0
			var across := Vector3(cos(angle),0,-sin(angle))
			for j in range(-2,3):
				var t := level.clock+3.1*i+0.83*j
				var rise := 0.54*sin(6.7*t)+0.26*sin(11.9*t)
				var at := inside+across*(2.15*j)+Vector3.UP*(rise-2.0)
				_glow(at,Vector3(0.54,0.115,0.012),13.0)
		level.paint.set_shader_parameter("rock_mouths",sources)
		var power := Vector4.ZERO
		for i in campfires.size():
			var t := level.clock+2.37*i
			power[i] = 0.88+0.12*sin(3.1*t)+0.07*sin(8.7*t)+0.035*sin(17.3*t)
		level.paint.set_shader_parameter("campfire_power",power)
		for i in range(used,halos.size()):
			halos[i].hide()
	if lava:
		used = 0
		IslandLights.project_street(harbour,lanterns,view,planes)
		for i in navigation.size():
			var point := navigation[i]
			if not vessel_tilt.is_empty():
				point = preload("iceland_ships.gd").afloat(point,vessel_tilt[i/2])
			_glow(view*point,RED if i%2==0 else GREEN,2.7)
		var flash := fposmod(level.clock,1.5)<0.42
		level.paint.set_shader_parameter("crane_flash",flash)
		if flash:
			_glow(view*crane_tip,RED,3.0)
		for ball in lava.project(level,view):
			if ball.w>0:
				_glow(Vector3(ball.x,ball.y,ball.z),Vector3(1.0,0.22,0.015),14.0)
		for i in range(used,halos.size()):
			halos[i].hide()
	if houses.course!=1:
		return
	used = 0
	for p in lift.project(level.paint,view):
		_glow(p,Vector3(1.0,0.61,0.055),4.8)
	var frames := level.layers.frames
	var frame := maxi(0,level.texture_frame)
	var amber := frames.get_pixel(144,frame).r8==0
	var red := frames.get_pixel(169,frame).r8==9
	level.paint.set_shader_parameter("signal_power",Vector2(float(amber),float(red)))
	for light in lanterns:
		_glow(view*light,Vector3(1,0.73,0.38),4.4)
	if amber:
		for light in signals:
			_glow(view*light,Vector3(1,0.47,0.02),2.1)
	if red:
		for light in mines:
			_glow(view*light,Vector3(1,0.02,0.01),2.0)
	var markers := PackedVector4Array()
	for truck in trucks:
		if not truck.is_visible_in_tree() or lamps.size()>=8:
			continue
		# The two articulated lorries have different model origins and headings.
		var pose := truck.get_global_transform_interpolated()
		pose.origin = view*pose.origin
		pose = pose*(truck.get_child(0) as Node3D).transform
		var second := truck.bounds.position.z< -10
		var front := pose*(Vector3(-0.135,-0.42,1.26) if second else Vector3(0.65,-0.61,-5.895))
		var rear := pose*(Vector3(1.5975,-0.54,-14.355) if second else Vector3(-1.08,-0.73,9.675))
		var back := (rear-front).slide(Vector3.UP).normalized()
		var side := Vector3(back.z,0,-back.x)
		# The entire 19 m cone may enter the frame ahead of the lorry.
		if planes.is_empty() or EffectView.sphere(planes,front-back*9.5,16) or EffectView.sphere(planes,rear,5):
			fronts.append(Vector4(front.x,front.y,front.z,0.78))
			lamps.append(Vector4(rear.x,rear.y,rear.z,0.84))
			axes.append(Vector4(back.x,back.z,1,0))
		for signum in [-1,1]:
			var edge := side*float(signum)
			_glow(front-back*0.1+edge*0.78,Vector3(1,0.92,0.72),1.65)
			var tail := rear+back*0.1+edge*0.84
			_glow(tail,Vector3(1,0.02,0.01),1.3)
			_glow(tail+Vector3.UP*2.85,Vector3(1,0.02,0.01),0.72)
			for t in [0.23,0.59,0.97]:
				var at := front.lerp(rear,t)+edge*1.14+Vector3.UP*0.38
				if not planes.is_empty() and not EffectView.sphere(planes,at,3.5):
					continue
				_glow(at,Vector3(1,0.46,0.02),0.85)
				markers.append(Vector4(at.x,at.y,at.z,0.45))
	level.paint.set_shader_parameter("warning_count",markers.size())
	if not markers.is_empty():
		markers.resize(12)
		level.paint.set_shader_parameter("warnings",markers)
	for i in range(used,halos.size()):
		halos[i].hide()
