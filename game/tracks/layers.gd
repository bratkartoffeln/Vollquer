extends Resource
## Original indexed textures for shading the colour already under a triangle.
@export_range(1,72) var ticks_per_frame := 1
@export var masks: Image
@export var conversion: Image
@export var colors: Image
@export var frames: Image
@export_storage var groups: Dictionary = {}
@export_storage var faces := 0
@export_storage var actors := 0

func read(path: String) -> bool:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<28 or file.get_buffer(4).get_string_from_ascii()!="VQS1":
		return false
	var rows := file.get_32()
	faces = file.get_32()
	actors = file.get_32()
	ticks_per_frame = file.get_32()
	var cycle := file.get_32()
	var count := file.get_32()
	if rows<1 or rows>5 or faces<1 or faces>50000 or actors>512 or count>faces \
			or ticks_per_frame<1 or ticks_per_frame>72 or cycle<1 or cycle>128:
		return false
	var pixels := 1024*256*rows
	var cells := 16*4*rows
	if file.get_length()!=28+4*count+2*cells*cycle+pixels+262144+196608:
		return false
	groups.clear()
	for i in count:
		var model := file.get_16()
		var triangle := file.get_16()
		if model>actors or triangle>=faces:
			return false
		if not groups.has(model):
			groups[model] = PackedInt32Array()
		var ids: PackedInt32Array = groups[model]
		if ids.size() and ids[-1]>=triangle:
			return false
		ids.append(triangle)
	frames = Image.create_from_data(cells,cycle,false,Image.FORMAT_RG8,file.get_buffer(cells*cycle*2))
	masks = Image.create_from_data(1024,256*rows,false,Image.FORMAT_R8,file.get_buffer(pixels))
	conversion = Image.create_from_data(512,512,false,Image.FORMAT_R8,file.get_buffer(262144))
	colors = Image.create_from_data(256,256,false,Image.FORMAT_RGB8,file.get_buffer(196608))
	return true

func frame_at(seconds: float) -> int:
	return floori(seconds*36/maxi(1,ticks_per_frame)+1e-6)%frames.get_height()

# Keep the collision mesh and the editable scene resources unchanged. The two
# draw lists reuse the same local coordinates, including on moving scenery.
func _split(node: MeshInstance3D, ids: PackedInt32Array, paint: ShaderMaterial, shade: ShaderMaterial) -> void:
	var arrays := node.mesh.surface_get_arrays(0)
	var count: int = arrays[Mesh.ARRAY_VERTEX].size()/3
	if ids.size()==count:
		node.material_override = shade
		return
	var solid := PackedInt32Array()
	var overlay := PackedInt32Array()
	var cursor := 0
	for i in count:
		var dest := solid
		if cursor<ids.size() and i==ids[cursor]:
			dest = overlay
			cursor += 1
		dest.append(3*i)
		dest.append(3*i+1)
		dest.append(3*i+2)
	var split := ArrayMesh.new()
	arrays[Mesh.ARRAY_INDEX] = solid
	split.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	split.surface_set_material(0,paint)
	arrays[Mesh.ARRAY_INDEX] = overlay
	split.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	split.surface_set_material(1,shade)
	node.material_override = null
	node.mesh = split

func apply(models: Array[MeshInstance3D], paint: ShaderMaterial) -> ShaderMaterial:
	if models.size()!=actors+1 or not models[0] or models[0].mesh.surface_get_array_len(0)!=3*faces:
		return null
	for id in groups:
		var node := models[id]
		if not node or not node.mesh or node.mesh.get_surface_count()!=1 \
				or node.mesh.surface_get_array_index_len(0)>0 or 3*groups[id][-1]+2>=node.mesh.surface_get_array_len(0):
			return null
	var shade := ShaderMaterial.new()
	shade.shader = preload("shade.gdshader")
	shade.render_priority = -10
	shade.set_shader_parameter("indices",ImageTexture.create_from_image(masks))
	shade.set_shader_parameter("cube",ImageTexture.create_from_image(conversion))
	shade.set_shader_parameter("shades",ImageTexture.create_from_image(colors))
	if frames.get_height()>1:
		var tiles := ImageTexture.create_from_image(frames)
		for mat in [paint,shade]:
			mat.set_shader_parameter("tiles",tiles)
			mat.set_shader_parameter("frame",0)
	for id in groups:
		_split(models[id],groups[id],paint,shade)
	return shade
