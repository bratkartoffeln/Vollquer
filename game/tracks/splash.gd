extends Node3D
## Water event 7. A single shared mesh and eleven frames for up to six vehicles.
const Level = preload("level.gd")
const Field = preload("field.gd")
const ReturnPath = preload("return_path.gd")
const FRAMES := 11
const PIXELS := FRAMES*64*64
var surface: ArrayMesh
var strip: Texture2D
var active := 0

func _ready() -> void:
	if Level.native():
		if ResourceLoader.exists("res://assets/splash.png"):
			strip = load("res://assets/splash.png")
	else:
		var path := Level.path(0).get_base_dir().path_join("splash.vqa")
		if FileAccess.file_exists(path) and FileAccess.get_size(path)==PIXELS:
			var alpha := FileAccess.get_file_as_bytes(path)
			if alpha.size()!=PIXELS:
				return
			var rgba := PackedByteArray()
			rgba.resize(PIXELS*4)
			rgba.fill(255)
			for i in PIXELS:
				rgba[4*i+3] = alpha[i]
			strip = ImageTexture.create_from_image(Image.create_from_data(64,FRAMES*64,false,Image.FORMAT_RGBA8,rgba))
	if strip:
		surface = _mesh()

static func _quad(builder: SurfaceTool, base: Vector3, across: Vector3, up: Vector3) -> void:
	for uv in [Vector2(0,1),Vector2(0,0),Vector2(1,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
		builder.set_uv(Vector2(uv.x,(0.5+uv.y*63)/64))
		builder.add_vertex(base+across*uv.x+up*(1-uv.y))

static func _mesh() -> ArrayMesh:
	# The Windows event at 0x4309c1 emits each quad twice with opposite
	# winding. Use double-sided faces for the spray and the two foam patches.
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span := 60*0.045
	# Fit the projected height to the Caribbean replay with the chase camera.
	var rise := Vector3.UP*300*0.032
	for side in [-40,40]:
		var offset: float = side*0.045
		_quad(builder,Vector3(-span,0,offset),Vector3.RIGHT*2*span,rise)
		_quad(builder,Vector3(offset,0,-span),Vector3.BACK*2*span,rise)
	for side in [-1,1]:
		_quad(builder,Vector3(-span,10*0.021,0),Vector3.RIGHT*2*span,Vector3.BACK*span*side)
	return builder.commit()

static func frame_at(seconds: float) -> int:
	var tick := floori(seconds*36+1e-6)
	return int(tick/3) if tick>=0 and tick<31 else -1

func _place(path: ReturnPath) -> void:
	if not path or not path.water:
		return
	var frame := frame_at(path.elapsed)
	if frame<0:
		return
	if active==get_child_count():
		var node := MeshInstance3D.new()
		node.mesh = surface
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.texture_repeat = false
		mat.albedo_texture = strip
		mat.albedo_color.a = 0.76
		mat.uv1_scale = Vector3(1,1.0/FRAMES,1)
		node.material_override = mat
		add_child(node)
	var view := get_child(active) as MeshInstance3D
	view.position = path.origin.origin
	var material := view.material_override as StandardMaterial3D
	material.uv1_offset = Vector3(0,float(frame)/FRAMES,0)
	view.show()
	active += 1

func sync(player: ReturnPath, other: ReturnPath, field: Field) -> void:
	if not surface:
		return
	var previous := active
	active = 0
	_place(player)
	_place(other)
	if field:
		for i in range(1,field.effects.size()):
			_place(field.effects[i].returning)
	for i in range(active,previous):
		get_child(i).hide()
