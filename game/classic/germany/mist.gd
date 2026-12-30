extends MeshInstance3D
## One transparent draw per booth. The conversion stores only nozzle
## positions and particle seeds. Motion is evaluated from the race clock.
const Palette = preload("spray.gd")
const MistShader = preload("mist.gdshader")
const EffectView = preload("../../tracks/effect_view.gd")
const QUAD := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
@export_storage var water := false
var material: ShaderMaterial
var previous := -1
var classic_art := false

func build(booth: Node3D,wash: bool) -> void:
	name = "Mist"
	water = wash
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _spray_mesh()
	custom_aabb = AABB(Vector3(-7,-1,-7),Vector3(14,7,14))
	extra_cull_margin = 8
	booth.add_child(self)

func use_classic_art() -> void:
	classic_art = true
	mesh = _spray_mesh()

func _spray_mesh() -> ArrayMesh:
	var origins := PackedVector3Array()
	var corners := PackedVector2Array()
	var seeds := PackedVector2Array()
	var indices := PackedInt32Array()
	# Leave room for the rotating brush at the entrance of the wash.
	for side: int in [-1,1]:
		for z in ([-4,0] if water else [-4,0,4]):
			var origin := Vector3(side*5.56,2.76,z)
			for i in (12 if classic_art else (208 if water else 96)):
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
	return surface

func _ready() -> void:
	hide()

# Only the camera requests a draw. Reconstruct the current spray directly
# from the actor clock, even after a cut to another car or a LAN seek.
func project(camera: Camera3D, view: Transform3D, clock: float, night: bool) -> void:
	if not camera or camera.global_position.distance_squared_to(view*global_position)>160*160 \
			or not EffectView.sees(camera,((view*global_transform)*custom_aabb).grow(1.0)):
		hide()
		return
	if not material:
		# Level.prepare starts every geometry node with the terrain material.
		# Each viewport gets its own translucent material on first sight.
		material = ShaderMaterial.new()
		material.shader = MistShader
		material.set_shader_parameter("water",water)
		material.set_shader_parameter("classic_art",classic_art)
		material_override = material
	material.set_shader_parameter("elevation",Vector2(view.basis.y.y,view.origin.y))
	material.set_shader_parameter("night",night)
	material.set_shader_parameter("clock",clock)
	var index := Palette.index_at(clock)
	if not water and index!=previous:
		previous = index
		material.set_shader_parameter("pigment",Palette.COLOURS[index])
	show()
