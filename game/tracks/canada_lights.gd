extends Node3D
## Canadian crossing and traffic. Mounts are in model space. Only the
## pivot of a POS actor follows the camera's vertical terrain scale.
const Level = preload("level.gd")
const Trails = preload("trails.gd")
const SIGNAL := 101
const MAX_WARNINGS := 12 # Four signs and up to eight of the 22 cones.
var houses := preload("house_lights.gd").new()
var signals: Array[PackedVector3Array] = []
var train: Array[Node3D] = []
var tractor: Node3D
var quad := QuadMesh.new()
var used := 0
var red := _material(Vector3(1,0.035,0.012),1.85)
var white := _material(Vector3(1,0.94,0.76),1.65)

func _material(colour: Vector3, size: float) -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("rear_glow.gdshader")
	paint.set_shader_parameter("colour",colour)
	paint.set_shader_parameter("diameter",size)
	paint.set_shader_parameter("intensity",1.15)
	paint.set_shader_parameter("omni",true)
	return paint

func setup(level: Level) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for actor in level.actors:
		if actor.tractor:
			tractor = actor
		elif actor.kind==300:
			train.append(actor)
	# Locate both bulbs from the sign's UV triangle. The back face
	# shares the top edge in reverse order, even on the mirrored map.
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	# Subdivision keeps the source vertices. Only the indexed triangles
	# still carry visible bulbs and windows after rebuilding the slopes.
	var indices = arrays[Mesh.ARRAY_INDEX]
	for j in range(0,indices.size() if indices else points.size(),3):
		var i: int = indices[j] if indices else j
		var tile := Vector2i(uv[i]*16)
		houses.face(tile,terrain.transform,points,uv,i)
		if tile.x+tile.y*16!=SIGNAL or uv[i].x>=uv[i+2].x or uv[i+1].y<=uv[i].y:
			continue
		var bulbs := PackedVector3Array()
		for x in [0.33,0.67]:
			var top := points[i].lerp(points[i+2],x)
			bulbs.append(terrain.transform*points[i+1].lerp(top,0.78))
		signals.append(bulbs)
	houses.bind(level.paint)

func _glow(point: Vector3, material: ShaderMaterial) -> void:
	if used==get_child_count():
		var lamp := MeshInstance3D.new()
		lamp.mesh = quad
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(lamp)
	var glow := get_child(used) as MeshInstance3D
	glow.position = point
	glow.material_override = material
	glow.show()
	used += 1

func _mount(node: Node3D, view: Transform3D) -> Transform3D:
	var pose := node.get_global_transform_interpolated()
	pose.origin = view*pose.origin
	return pose

func _pair(centre: Vector3, back: Vector3, width: float, material: ShaderMaterial,
		road_y := NAN) -> Vector4:
	var offset := Vector3.UP.cross(back)*width
	_glow(centre-offset,material)
	_glow(centre+offset,material)
	return Vector4(centre.x,centre.y if is_nan(road_y) else road_y+0.55,centre.z,width)

func project(level: Level, view: Transform3D, trails: Trails, tick: int,
		fronts: PackedVector4Array, lamps: PackedVector4Array, axes: PackedVector4Array) -> void:
	used = 0
	var warnings := PackedVector4Array()
	if level.layers and level.texture_frame>=0:
		var side := int(level.layers.frames.get_pixel(SIGNAL,level.texture_frame).r8==6)
		for bulbs in signals:
			var point := view*bulbs[side]
			_glow(point,red)
			warnings.append(Vector4(point.x,point.y,point.z,-1))
	for i in trails.cones.size():
		var frame := Trails.warning_frame(tick,i)
		var cone := trails.cones[i]
		if frame>=0 and cone.is_visible_in_tree() and warnings.size()<MAX_WARNINGS:
			var point := view*Trails.warning_point(cone)
			warnings.append(Vector4(point.x,point.y,point.z,1.0 if frame==1 else 0.6))
	level.paint.set_shader_parameter("warning_count",warnings.size())
	warnings.resize(MAX_WARNINGS)
	level.paint.set_shader_parameter("warnings",warnings)
	if tractor and tractor.is_visible_in_tree():
		var pose := _mount(tractor,view)
		var back := pose.basis*Vector3(-0.35,0,0.937).normalized()
		# Keep rear pools just above the road below the POS pivots.
		var road := pose.origin.y-0.62*view.basis.y.y
		fronts.append(_pair(pose*Vector3(0.93,0.75,-2.39),back,0.48,white))
		lamps.append(_pair(pose*Vector3(-0.86,0.54,2.4),back,0.86,red,road))
		axes.append(Vector4(back.x,back.z,0.8,0))
	if not train.is_empty() and train.front().is_visible_in_tree() and train.back().is_visible_in_tree():
		var engine := _mount(train.front(),view)
		var wagon := _mount(train.back(),view)
		var back := engine.basis.x.normalized()
		fronts.append(_pair(engine*Vector3(-12,-0.5,-0.045),back,1.1,white))
		_glow(engine*Vector3(-11.95,0.72,-0.045),white)
		lamps.append(_pair(wagon*Vector3(11.02,0.58,-0.045),back,1.32,red,wagon.origin.y-0.96*view.basis.y.y))
		axes.append(Vector4(back.x,back.z,1,0))
	for i in range(used,get_child_count()):
		get_child(i).hide()
