extends RefCounted
## One unlit mesh per cell. All poles are visual and have no collision.
const Model = preload("../classic/germany/model.gd")
const STEEL := Color("77878c")
const DARK := Color("23343c")
const PAPER := Color("fffbed")
const GREEN := Color("05643b")
const YELLOW := Color("ffdc38")
const TRAM := Color("cd3657")
const TRAIN := Color("1558b3")
const LENSES := [Color("ff4141"),Color("ffb632"),Color("2aed8a")]

static func _rect(model: Model, x: float, y: float, z: float, w: float, h: float, ink: Color) -> void:
	var c := Vector3(x,y,z)
	var a := Vector3.RIGHT*w*0.5
	var b := Vector3.UP*h*0.5
	model.quad(c-a-b,c+a-b,c+a+b,c-a+b,ink)

static func _disc(model: Model, c: Vector3, radius: float, ink: Color, sides := 12) -> void:
	var a := c+Vector3.RIGHT*radius
	for i in range(1,sides+1):
		var angle := TAU*i/sides
		var b := c+Vector3(cos(angle),sin(angle),0)*radius
		model.tri(c,a,b,ink)
		a = b

static func _light(model: Model) -> void:
	model.box(Vector3(0,2.95,0),Vector3(0.58,1.44,0.26),DARK)
	_rect(model,0,2.95,0.14,0.54,1.40,Color("c7d1ca"))
	_rect(model,0,2.95,0.15,0.49,1.35,Color("121c21"))
	for i in 3:
		var y := 3.38-i*0.43
		_disc(model,Vector3(0,y,0.16),0.17,LENSES[i])
		model.box(Vector3(0,y+0.19,0.22),Vector3(0.42,0.045,0.18),DARK)

static func _bus(model: Model) -> void:
	model.cylinder(Vector3(0,2.9,0),0.53,0.10,GREEN,20,-1,Model.along(Vector3.BACK))
	for side: int in [-1,1]:
		_disc(model,Vector3(0,2.9,side*0.06),0.45,YELLOW,20)
		for x: float in [-0.16,0.16]:
			_rect(model,x,2.9,side*0.07,0.12,0.55,GREEN)
		_rect(model,0,2.9,side*0.07,0.22,0.12,GREEN)

static func _rail(model: Model, tram: bool) -> void:
	var face := TRAM if tram else TRAIN
	model.box(Vector3(0,2.9,0),Vector3(1.05,1.12,0.10),PAPER)
	for side: int in [-1,1]:
		_rect(model,0,2.9,side*0.06,0.97,1.04,face)
		var lift := -0.07 if tram else 0.03
		_rect(model,0,2.93+lift,side*0.07,0.62,0.58,PAPER)
		_rect(model,0,3.01+lift,side*0.08,0.51,0.27,face)
		_rect(model,0,3.01+lift,side*0.09,0.04,0.27,PAPER)
		for x: int in [-1,1]:
			_disc(model,Vector3(x*0.18,2.76+lift,side*0.08),0.06,face,8)
			model.beam(Vector3(x*0.14,2.63+lift,side*0.08),
					Vector3(x*0.28,2.47,side*0.08),0.052,PAPER)
			if tram:
				# The pantograph distinguishes the tram even without colour.
				var elbow := Vector3(x*0.14,3.26,side*0.08)
				model.beam(elbow,Vector3(0,3.16,side*0.08),0.044,PAPER)
				model.beam(elbow,Vector3(0,3.36,side*0.08),0.044,PAPER)

static func prepare(data: Dictionary, height: Callable) -> Dictionary:
	var model := Model.new()
	var labels := {}
	for item: Dictionary in data.signs:
		var p: Vector2 = item.point
		var base := Vector3(p.x,height.call(p),p.y)
		var dir: Vector2 = item.direction
		# Local +Z faces the approaching driver. Stops have two faces.
		var rotation := Basis.IDENTITY if dir.is_zero_approx() else Basis.looking_at(Vector3(dir.x,0,dir.y))
		model.transform = Transform3D(rotation,base)
		model.cylinder(Vector3(0,1.11,0),0.075,2.68,STEEL,6)
		model.cylinder(Vector3(0,0.14,0),0.12,0.32,DARK,6)
		if item.kind=="light":
			_light(model)
			continue
		if item.kind=="bus":
			_bus(model)
		else:
			_rail(model,item.kind=="tram")
		if not item.name.is_empty() and not labels.has(item.name):
			labels[item.name] = base+Vector3.UP*3.94
	return {"model":model,"labels":labels}

static func attach(root: Node3D, prepared: Dictionary) -> void:
	var model: Model = prepared.model
	if model.points.is_empty():
		return
	var mesh := model.node(root,"Ampeln und Haltestellen")
	var paint := StandardMaterial3D.new()
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	mesh.material_override = paint
	for stop: String in prepared.labels:
		var label := Label3D.new()
		label.text = stop
		label.position = prepared.labels[stop]
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 30
		label.pixel_size = 0.014
		label.outline_size = 8
		label.outline_modulate = DARK
		label.visibility_range_end = 36
		label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.add_child(label)
