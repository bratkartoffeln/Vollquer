extends MeshInstance3D
## One transparent draw per booth. The conversion stores only nozzle
## positions and particle seeds. Motion is evaluated from the race clock.
const Palette = preload("spray.gd")
const MistShader = preload("mist.gdshader")
const QUAD := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
@export_storage var water := false
var material: ShaderMaterial
var previous := -1
var prime := false

func build(booth: Node3D,wash: bool) -> void:
	name = "Mist"
	water = wash
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var origins := PackedVector3Array()
	var corners := PackedVector2Array()
	var seeds := PackedVector2Array()
	var indices := PackedInt32Array()
	# Leave room for the rotating brush at the entrance of the wash.
	for side: int in [-1,1]:
		for z in ([-4,0] if water else [-4,0,4]):
			var origin := Vector3(side*5.56,2.76,z)
			for i in (208 if water else 96):
				var start := origins.size()
				var seed := Vector2(i,start/4)
				for corner: Vector2 in QUAD:
					origins.append(origin)
					corners.append(corner)
					seeds.append(seed)
				indices.append_array([start,start+1,start+2,start,start+2,start+3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = origins
	arrays[Mesh.ARRAY_TEX_UV] = corners
	arrays[Mesh.ARRAY_TEX_UV2] = seeds
	arrays[Mesh.ARRAY_INDEX] = indices
	var surface := ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh = surface
	custom_aabb = AABB(Vector3(-7,-1,-7),Vector3(14,7,14))
	extra_cull_margin = 8
	booth.add_child(self)

func _ready() -> void:
	# Level.prepare assigns the terrain override to every geometry node.
	# Install the translucent override afterwards, local to this viewport.
	material = ShaderMaterial.new()
	material.shader = MistShader
	material.set_shader_parameter("water",water)
	material_override = material
	process_priority = 12
	advance(0.0)
	# Both booths share one program. Submit just the wash on the first
	# draw so OpenGL links it with the grid instead of during the race.
	if water and DisplayServer.get_name()!="headless":
		prime = true
		var margin := extra_cull_margin
		extra_cull_margin = 3000
		await RenderingServer.frame_post_draw
		extra_cull_margin = margin
		prime = false

func advance(clock: float) -> void:
	if not material:
		return
	material.set_shader_parameter("clock",clock)
	var index := Palette.index_at(clock)
	if not water and index!=previous:
		previous = index
		material.set_shader_parameter("pigment",Palette.COLOURS[index])

func _process(_delta: float) -> void:
	if not owner or not owner.paint:
		return
	var camera := get_viewport().get_camera_3d()
	var active := camera and camera.global_position.distance_squared_to(global_position)<160*160
	visible = active and not owner.paint.get_shader_parameter("overview")
	if prime and not visible:
		visible = true
		# Clip the spray above the camera even in an overview.
		material.set_shader_parameter("elevation",Vector2(1,100000))
		return
	if visible:
		material.set_shader_parameter("elevation",owner.paint.get_shader_parameter("elevation"))
		material.set_shader_parameter("night",owner.paint.get_shader_parameter("night"))
