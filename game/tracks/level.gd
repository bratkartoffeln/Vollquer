extends Node3D
## Data-only VQT1 sidecar. No ResourceLoader access to external files.
const Circuit = preload("../drive/circuit.gd")
const FILES := ["canada","usa","carib","brazil","austria","iceland","japan"]
const TITLES := ["Kanada","USA","Karibik","Brasilien","Österreich","Island","Japan"]
var paint := ShaderMaterial.new()
var points := PackedVector3Array()
var angles := PackedFloat32Array()
var lips := PackedVector3Array()
var landings := PackedVector3Array()
var directions := PackedFloat32Array()
var road := PackedVector3Array()

static func path(index: int) -> String:
	var folder := OS.get_executable_path().get_base_dir().path_join("strecken")
	if not FileAccess.file_exists("res://project.binary"):
		folder = ProjectSettings.globalize_path("res://../build/strecken").simplify_path()
	return folder.path_join(FILES[index]+".vqt")

static func first() -> int:
	for i in FILES.size():
		if FileAccess.file_exists(path(i)):
			return i
	return -1

func _vertices(file: FileAccess, triangles: int) -> PackedVector3Array:
	var xyz := file.get_buffer(36*triangles).to_float32_array()
	var vertices := PackedVector3Array()
	vertices.resize(triangles*3)
	for i in vertices.size():
		var v := Vector3(xyz[3*i],xyz[3*i+1],xyz[3*i+2])
		if not v.is_finite() or v.length_squared() > 1e8:
			return PackedVector3Array()
		vertices[i] = v
	return vertices

func build(index: int) -> bool:
	var file := FileAccess.open(path(index),FileAccess.READ)
	if not file or file.get_length() < 28 or file.get_buffer(4).get_string_from_ascii() != "VQT1":
		return false
	var rows := file.get_32()
	var faces := file.get_32()
	var ground := file.get_32()
	var walls := file.get_32()
	var gates := file.get_32()
	var jumps := file.get_32()
	if rows < 1 or rows > 5 or faces < 1 or faces > 50000 or ground < 1 or ground > faces \
			or walls > 6*ground or gates < 1 or gates > 2048 or jumps > 32:
		return false
	var pixels := rows*1024*256*4
	if file.get_length() != 28+gates*16+jumps*28+faces*60+(ground+walls)*36+pixels:
		return false
	for i in gates:
		var point := Vector3(file.get_float(),file.get_float(),file.get_float())
		var yaw := file.get_float()
		if not point.is_finite() or point.length_squared() > 1e8 or not is_finite(yaw):
			return false
		points.append(point)
		angles.append(yaw)
	for i in jumps:
		var lip := Vector3(file.get_float(),file.get_float(),file.get_float())
		var landing := Vector3(file.get_float(),file.get_float(),file.get_float())
		var yaw := file.get_float()
		if not lip.is_finite() or not landing.is_finite() or not is_finite(yaw) \
				or lip.length_squared() > 1e8 or lip.distance_to(landing) > 90:
			return false
		lips.append(lip)
		landings.append(landing)
		directions.append(yaw)
	var vertices := _vertices(file,faces)
	var uv := file.get_buffer(24*faces).to_float32_array()
	road = _vertices(file,ground)
	var rails := _vertices(file,walls)
	if vertices.is_empty() or road.is_empty() or rails.size() != walls*3:
		return false
	Circuit.collision(self,"Tarmac",road,1,true)
	if walls:
		Circuit.collision(self,"Bande",rails,4)
	if DisplayServer.get_name() == "headless":
		return true
	var coords := PackedVector2Array()
	coords.resize(vertices.size())
	for i in coords.size():
		coords[i] = Vector2(uv[2*i],uv[2*i+1])
		if not coords[i].is_finite():
			return false
	var atlas := Image.create_from_data(1024,256*rows,false,Image.FORMAT_RGBA8,file.get_buffer(pixels))
	paint.shader = preload("terrain.gdshader")
	paint.set_shader_parameter("atlas",ImageTexture.create_from_image(atlas))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_TEX_UV] = coords
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var terrain := MeshInstance3D.new()
	terrain.mesh = mesh
	terrain.material_override = paint
	terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(terrain)
	return true
