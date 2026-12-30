extends MeshInstance3D
## Caribbean hovercraft follow straight, parallel runs. Evaluate the wake
## from each displayed skirt, never across the jump to the next POS run.
const Level = preload("level.gd")
const Volume = preload("volume_smoke.gd")
const EffectView = preload("effect_view.gd")
const CELL := 12.0
const WATERLINE := -39.459
# The submerged crossing uses regular atlas tiles, including its banks.
const FORD := [6,7,20,21,208,209,210,211,224,225,226,227]
const BACK := Vector3(0.1,0,1)
const LIFE := 1.15
const LIMIT := 1536
const SIZE := 384
var rings: Array[Vector4] = []
var mask := SubViewport.new()
var ripples := Ripples.new()

# Accumulate expanding rings once over the ford, instead of looping over
# every tyre sample in every water fragment. The water mesh clips the banks.
class Ripples extends Node2D:
	var stamp := GradientTexture2D.new()
	var area := Rect2()
	var time := 0.0
	var local: Array[Vector4]
	var remote: Array[Vector4]

	func _init() -> void:
		material = CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		stamp.fill = GradientTexture2D.FILL_RADIAL
		stamp.fill_from = Vector2(0.5,0.5)
		stamp.fill_to = Vector2(1.0,0.5)
		stamp.gradient = Gradient.new()
		# Red is the turbulent centre, green the crest, blue the trough.
		stamp.gradient.offsets = PackedFloat32Array([0,0.26,0.53,0.66,0.76,0.90,1])
		stamp.gradient.colors = PackedColorArray([Color.RED,Color(0.3,0,0),
				Color.BLUE,Color(0,0,0.25),Color.GREEN,Color(0,0.08,0),Color.BLACK])

	func _draw() -> void:
		var scale_xz := Vector2.ONE*SIZE/area.size
		for source: Array[Vector4] in [local,remote]:
			for ring in source:
				var age := (time-ring.z)/LIFE
				if age<0 or age>=1:
					continue
				var centre := (Vector2(ring.x,ring.y)-area.position)*scale_xz
				var radius := scale_xz*(0.41+2.25*age)
				var power := ring.w*(1.0-smoothstep(0.0,1.0,age))/(1.0+4.0*age)
				draw_texture_rect(stamp,Rect2(centre-radius,2*radius),false,Color(power,power,power))

var craft: Array[Level.Moving] = []
var hulls: Array[Transform3D] = []
var water: Dictionary[Vector2i,PackedVector2Array] = {}
var shade := ShaderMaterial.new()
var clock := 0.0
var drops := PackedVector4Array()
var tint: Color

func _init(level: Level, night: bool) -> void:
	name = "HoverWake"
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.shader = preload("hover_wake.gdshader")
	shade.render_priority = -6 # Above the sea overlay (-10), below mist.
	shade.set_shader_parameter("wake_night",night)
	material_override = shade
	tint = Color("99bee5") if night else Color("e1fbff")
	for actor in level.actors:
		if actor.kind==300:
			craft.append(actor)
	_channel(level)
	mask.size = Vector2i(SIZE,SIZE)
	mask.disable_3d = true
	mask.transparent_bg = true
	mask.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(mask)
	mask.add_child(ripples)
	shade.set_shader_parameter("tyre_mask",mask.get_texture())
	var area := ripples.area.grow(2.5)
	ripples.area = area
	shade.set_shader_parameter("ford",Vector4(area.position.x,area.position.y,area.size.x,area.size.y))
	# A private set of launch parameters keeps both views in sync without
	# consuming any draws from the race simulation.
	var rng := RandomNumberGenerator.new()
	rng.seed = 253
	for i in 192:
		drops.append(Vector4(rng.randf(),rng.randf_range(-3.4,3.8),
				rng.randf_range(2.5,6.4)*(-1 if i%2 else 1),rng.randf_range(1.7,4.2)))

func _channel(level: Level) -> void:
	# The road grid has gaps on the sea. Use the actual water triangles
	# for spray as well as foam, excluding the sloping horizon panels.
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var side := -1.0 if level.reflected else 1.0
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,level.layers.faces*3,3):
		var a := terrain.transform*points[i]
		if uv[i].x>=0 and not (absf(a.y+39.417)<0.001 and preload("island_wind.gd").tile(uv[i]) in FORD):
			continue
		var triangle := PackedVector2Array()
		var face := PackedVector3Array()
		for j in 3:
			var p := terrain.transform*points[i+j]
			if uv[i].x<0:
				p = preload("canada_relief.gd").channel_rim(p,side,WATERLINE)
			if absf(p.y-WATERLINE)>=0.16:
				break
			face.append(p)
			triangle.append(Vector2(p.x,p.z))
		if triangle.size()!=3:
			continue
		if uv[i].x>=0:
			if not ripples.area.has_area():
				ripples.area = Rect2(triangle[0],Vector2.ZERO)
			for p in triangle:
				ripples.area = ripples.area.expand(p)
		for p in face:
			surface.add_vertex(p+Vector3.UP*0.012)
		var low := Vector2i((triangle[0].min(triangle[1]).min(triangle[2])/CELL).floor())
		var high := Vector2i((triangle[0].max(triangle[1]).max(triangle[2])/CELL).floor())
		for x in range(low.x,high.x+1):
			for z in range(low.y,high.y+1):
				var cell := Vector2i(x,z)
				if not water.has(cell):
					water[cell] = PackedVector2Array()
				water[cell].append_array(triangle)
	mesh = surface.commit()

func _wet(at: Vector3) -> bool:
	var p := Vector2(at.x,at.z)
	var cell := Vector2i((p/CELL).floor())
	if not water.has(cell):
		return false
	var points := water[cell]
	for i in range(0,points.size(),3):
		if Geometry2D.point_is_inside_triangle(p,points[i],points[i+1],points[i+2]):
			return true
	return false

func tyres(points: PackedVector2Array, travel: Vector2, time: float, dt: float) -> void:
	if points.is_empty() or dt<=0:
		return
	var distance := travel.length()
	var speed := distance/dt
	if speed<0.7:
		return
	# Bridge rapid motion between the 36 Hz contacts. Scale by distance
	# per stamp so slow tyres do not pile up a solid white stripe.
	var count := clampi(ceili(distance/0.4),1,8)
	var power := minf(0.36,distance/count)*smoothstep(0.7,9.0,speed)
	for point in points:
		for i in count:
			var p := point-travel*(float(i)/count)
			rings.append(Vector4(p.x,p.y,time,power))
	if rings.size()>LIMIT:
		rings = rings.slice(-LIMIT)

func project(time: float, view: Transform3D, hidden: bool, other = null, marks := true,
		planes: Array[Plane] = []) -> void:
	transform = view
	if time<clock or not marks:
		rings.clear()
	clock = time
	while rings and time-rings[0].z>=LIFE:
		rings.pop_front()
	ripples.local = rings
	if is_instance_valid(other):
		ripples.remote = other.rings
	else:
		ripples.remote = []
	var wet := not hidden and marks and (not rings.is_empty() or not ripples.remote.is_empty())
	if wet and not planes.is_empty():
		var area := ripples.area
		var ford := AABB(Vector3(area.position.x,WATERLINE-.2,area.position.y),Vector3(area.size.x,.4,area.size.y))
		wet = EffectView.intersects(planes,view*ford)
	if wet:
		ripples.time = time
		ripples.queue_redraw()
		mask.render_target_update_mode = SubViewport.UPDATE_ONCE
	hulls.clear()
	var poses := PackedVector4Array()
	for actor in craft:
		if hidden or not actor.is_visible_in_tree():
			continue
		var pose := actor.get_global_transform_interpolated()
		# The two models have different pivots, but the same rubber skirt.
		var base := actor.bounds.get_center()
		base.y = actor.bounds.position.y
		var centre := pose*base
		var back := (pose.basis*BACK).slide(Vector3.UP).normalized()
		# The foam extends 24 m aft even when the craft has left the
		# frame. Include the drifting spray above and behind the skirt.
		var stern := view*(centre+back*9)
		if not planes.is_empty() and not EffectView.sphere(planes,stern,20):
			continue
		var right := back.cross(Vector3.DOWN)
		if actor.mirror:
			right = -right
		hulls.append(Transform3D(Basis(right,Vector3.UP,back),centre))
		poses.append(Vector4(centre.x,centre.z,back.x,back.z))
	visible = wet or not poses.is_empty()
	if not visible:
		return
	shade.set_shader_parameter("tyre_waves",wet)
	shade.set_shader_parameter("wake_count",poses.size())
	if poses.size():
		poses.resize(4)
		shade.set_shader_parameter("wake_hulls",poses)
	shade.set_shader_parameter("wake_time",clock)

func mist(volume: Volume, view: Transform3D) -> void:
	for hull in hulls:
		if volume.eye.distance_squared_to(view*hull.origin)>10000:
			continue
		# Roll the spray out from both skirts. Older clouds expand and
		# disperse behind the fan. Use stable seeds as they drift aft.
		for side: float in [-1.0,0.0,1.0]:
			var phase := clock*19.0+side*0.23
			var count := 11 if side==0 else 15
			for i in count:
				var age := (i+fposmod(phase,1.0))/count
				var seed := floorf(phase)-i+side*31.0
				var reach := age*16.0+3.1 if side==0 else age*22.0-3.6
				var x := side*(2.34+age*2.2)+age*sin(seed*2.7)
				var point := hull*Vector3(x,0,reach)
				if not _wet(point):
					continue
				var at := view*point+Vector3.UP*(0.22+age*(1.1+0.49*cos(seed)))
				var radius := (1.0+2.25*age)*smoothstep(0,0.12,age)
				volume.puff(Volume.SPRAY,at,radius,age,Vector3(seed,side,0))

func spray(batch: ImmediateMesh, material: Material, camera: Camera3D, view: Transform3D) -> void:
	var drawing := false
	for hull in hulls:
		if camera.global_position.distance_squared_to(view*hull.origin)>6400:
			continue
		for drop in drops:
			# Ballistic droplets move outwards, losing ground to the craft.
			var life := 2.0*drop.w/9.81
			var age := fposmod(clock+drop.x*life,life)
			var x := signf(drop.z)*2.12+drop.z*age
			var point := hull*Vector3(x,0,drop.y+age*18.0)
			if not _wet(point):
				continue
			var at := view*point+Vector3.UP*(drop.w-4.905*age)*age
			var across := camera.global_basis.x*(0.022+0.027*drop.x)
			var streak := (hull.basis.x*drop.z+Vector3.UP*(drop.w-9.81*age)-hull.basis.z*5.0)*0.012
			if not drawing:
				batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
				drawing = true
			batch.surface_set_color(Color(tint,0.88*sin(PI*age/life)))
			batch.surface_add_vertex(at+streak)
			batch.surface_add_vertex(at-across-streak)
			batch.surface_add_vertex(at+across-streak)
	if drawing:
		batch.surface_end()
