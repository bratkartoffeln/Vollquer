extends SubViewport
## Eigen daylight. One orthographic atlas per view, with two silhouettes
## per car. All casters share the racing meshes but no lights or materials.
const Car = preload("../drive/kiesel.gd")
const CELL := 14.0
const PIXELS := 224
const SUN := Vector2(0.56,0.40)
const CAST := Basis(Vector3.RIGHT,Vector3(SUN.x,1,SUN.y),Vector3.BACK)
var ink := StandardMaterial3D.new()
var parts: Array[MeshInstance3D] = []
var used := 0

func _init() -> void:
	world_3d = World3D.new()
	transparent_bg = true
	msaa_3d = Viewport.MSAA_2X
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	render_target_update_mode = UPDATE_DISABLED
	size = Vector2i(3,4)*PIXELS
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	var camera := Camera3D.new()
	camera.set_orthogonal(4*CELL,0.1,32)
	camera.position.y = 16
	camera.rotation.x = -PI/2
	add_child(camera)

func bind(paint: ShaderMaterial) -> void:
	paint.set_shader_parameter("vehicle_masks",get_texture())
	paint.set_shader_parameter("shadow_projection",Vector3(SUN.x,SUN.y,1.0/CELL))

# Cull the receiving area, not the car. A jumping rival just outside
# the frame can still cast a shadow across the edge of the road.
static func reaches_view(planes: Array[Plane], ground: Vector3, lift: float) -> bool:
	# Match vehicle_shade in vehicle_shadows.gdshaderinc. The terrain
	# accepts +/-1.25 in map height, stretched by 0.045/0.021 plus wind.
	var reach := Vector2(8,8)+SUN*maxf(0,lift)
	var half_size := Vector3(reach.x,4.0,reach.y)
	for plane in planes:
		if plane.distance_to(ground)>plane.normal.abs().dot(half_size):
			return false
	return true

# Pool the instances. A hidden or replaced car must leave no stale mask.
func _draw_mesh(mesh: Mesh, pose: Transform3D) -> void:
	if used==parts.size():
		var part := MeshInstance3D.new()
		part.material_override = ink
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)
		parts.append(part)
	var proxy := parts[used]
	if proxy.mesh!=mesh:
		proxy.mesh = mesh
	proxy.transform = pose
	proxy.visible = true
	used += 1

func _part(mesh: MeshInstance3D, pose: Transform3D, cell: Vector3) -> void:
	# Top half is projected along sunlight. The bottom half looks straight
	# down and gives the tyres and underbody a shorter contact shadow.
	_draw_mesh(mesh.mesh,Transform3D(CAST,cell)*pose)
	_draw_mesh(mesh.mesh,pose.translated(cell+Vector3.BACK*(2*CELL)))

func project(index: int, vehicle: Node3D, center: Vector3) -> void:
	var cell := Vector3(index%3-1,0,floorf(index/3.0)-1.5)*CELL
	var body := Transform3D.IDENTITY
	if not vehicle is Car:
		body = vehicle.get_global_transform_interpolated()
		body.origin -= center
	# Player rims sit under steering pivots. Other drivers have five
	# display parts, already aligned and height-corrected by the camera.
	for j in 5:
		var part: Node3D
		var pose: Transform3D
		if vehicle is Car:
			part = vehicle.shell if j==0 else vehicle.rims[j-1]
			pose = part.get_global_transform_interpolated()
			pose.origin -= center
		else:
			part = vehicle.get_child(j)
			pose = body*part.transform
		if part is MeshInstance3D:
			_part(part,pose,cell)
		# Include Smoke's twin rear axles and stacks. Never project the
		# transparent quads for beacons, headlights or particle effects.
		if not part is MeshInstance3D or part.has_meta("stacks"):
			for child in part.get_children():
				if child is MeshInstance3D and not child.mesh is QuadMesh and child.name!=&"Wipers":
					_part(child,pose*child.transform,cell)

func finish() -> void:
	for i in range(used,parts.size()):
		parts[i].visible = false
	render_target_update_mode = UPDATE_ONCE if used else UPDATE_DISABLED
	used = 0
