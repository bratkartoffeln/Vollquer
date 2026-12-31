extends RefCounted
## The converted fleet already uses metres. Keep the free-drive suspension
## and arcade controls here, without the race track's height and time scales.
const Car = preload("../drive/kiesel.gd")
const Fleet = preload("../tracks/fleet.gd")
const HD = preload("../tracks/hd.gd")
const Catalog = preload("../scripts/design_data.gd")
const Art = preload("../drive/visuals.gd")

var fleet := Fleet.new()
var model := -1
var car: Car
var roll: Fleet.Wheels.Roll
var hub_offsets := PackedFloat32Array()

func setup(parent: Node3D, selected: int, eigen: bool, hd := false) -> Car:
	var stock: Dictionary
	if fleet.load_file():
		model = clampi(selected,0,Fleet.NAMES.size()-1)
		stock = fleet.spec(model)
		if eigen:
			# Use the race finish without the course's local lighting.
			var paint := ShaderMaterial.new()
			paint.shader = Fleet.Level.terrain_program(0,false,false)
			paint.set_shader_parameter("overview",true)
			fleet.bind_lighting(paint)
			if hd:
				# This material only renders cars, so reuse the car sheet
				# in the unused road slot instead of loading a course atlas.
				HD.new().bind(paint,0,"cars")
	else:
		if Fleet.Level.native():
			push_error("Die konvertierten Fahrzeuge konnten nicht geladen werden.")
			return null
		var data := Catalog.new()
		var error := data.load_files()
		if error:
			push_error(error)
			return null
		stock = data.lookup("cars","V01").value
	car = Car.new()
	car.setup(Car.EASY,stock)
	car.systems = Car.Systems.new()
	car.systems.arcade = true
	parent.add_child(car)
	if model<0:
		Art.new().body(car)
	else:
		_mount()
	return car

func _mount() -> void:
	fleet.body(car,model)
	roll = Fleet.Wheels.Roll.of(car)
	# The original pivot can be well ahead of the axle midpoint (Smoke,
	# School Bus). Centre the four equally loaded springs around the mass.
	var center := Vector3.ZERO
	for wheel in car.wheels:
		center += wheel.position.slide(Vector3.UP)*0.25
	car.shell.position -= center
	for i in car.wheels.size():
		car.wheels[i].position -= center
		var hub := fleet.visual_mount(5*model+i+1)
		hub_offsets.append(hub.y-car.radius)
	var box := fleet.footprint(model)
	var shape := car.chassis.shape as BoxShape3D
	shape.size = Vector3(box.size.x,shape.size.y,box.size.z)
	car.chassis.position += box.get_center().slide(Vector3.UP)-center
	for part in car.find_children("*","MeshInstance3D",true,false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED

# After InputFrame.apply: Classic's polygonal tyres have a fixed bottom
# face. Only the round Eigen tyres roll, each on its own axle.
func update(_dt: float) -> void:
	if model<0:
		return
	if roll:
		roll.sample(car.position,car.basis,not car.freeze)
	for i in car.rims.size():
		var wheel := car.wheels[i] as Car.Easy
		var rim := car.rims[i]
		rim.basis = Basis.IDENTITY
		rim.position.y = hub_offsets[i]-wheel.spring_current_length
		if roll:
			roll.apply(rim,wheel.position,wheel.basis,i>=2 and is_zero_approx(wheel.spin))
