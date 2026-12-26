extends Resource
## The local profile and showroom geometry are imported once during conversion.
@export_storage var vehicles: Array[ArrayMesh] = []
@export_storage var mirror_complete := false

func read_file(path: String) -> bool:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file:
		return false
	mirror_complete = file.get_8()!=0
	for model in 11:
		var count := file.get_32()*3
		if count<=0 or file.get_position()+count*20>file.get_length():
			return false
		var data := file.get_buffer(count*20).to_float32_array()
		var points := PackedVector3Array()
		var uv := PackedVector2Array()
		for i in range(0,data.size(),5):
			points.append(Vector3(data[i],data[i+1],data[i+2]))
			uv.append(Vector2(data[i+3],data[i+4]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_TEX_UV] = uv
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		vehicles.append(mesh)
	return file.get_position()==file.get_length()
