extends RefCounted
## Classic and Eigen vehicle artwork on the unscaled World terrain.
const Car = preload("../drive/kiesel.gd")
const Fleet = preload("../tracks/fleet.gd")
const ClassicCamera = preload("../tracks/classic_camera.gd")
const RearLights = preload("../tracks/rear_lights.gd")
const Frame = preload("../race/input_frame.gd")
const HD = preload("../tracks/hd.gd")
const Catalog = preload("../scripts/design_data.gd")
const Art = preload("../drive/visuals.gd")

var fleet := Fleet.new()
var model := -1
var car: Car
var roll: Fleet.Wheels.Roll
var rear_lights: RearLights
var spring := ClassicCamera.Suspension.new()
var shell_mount: Vector3
var hubs := PackedVector3Array()

func setup(parent: Node3D, selected: int, eigen: bool, hd := false) -> Car:
	var stock: Dictionary
	if fleet.load_file():
		model = clampi(selected,0,Fleet.NAMES.size()-1)
		stock = fleet.spec(model)
		if eigen:
			rear_lights = RearLights.new()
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
	shell_mount = car.shell.position
	for i in car.wheels.size():
		car.wheels[i].position -= center
		hubs.append(fleet.visual_mount(5*model+i+1)-center-Vector3.UP*car.height)
	var box := fleet.footprint(model)
	var shape := car.chassis.shape as BoxShape3D
	shape.size = Vector3(box.size.x,shape.size.y,box.size.z)
	car.chassis.position += box.get_center().slide(Vector3.UP)-center
	for part in car.find_children("*","MeshInstance3D",true,false):
		if not part.mesh is QuadMesh:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED

func reset() -> void:
	if model<0:
		return
	spring = ClassicCamera.Suspension.new()
	if roll:
		roll.reset()
	if rear_lights:
		rear_lights.pedal = false
		rear_lights.show_on(car.shell,model,rear_lights.player(false))
	if car.handling:
		_pose(Transform3D.IDENTITY,Transform3D.IDENTITY,false)
		car.reset_physics_interpolation()

# After InputFrame.apply, when the axle probes have sampled this tick.
func update(dt: float, frame: Frame) -> void:
	if model<0:
		return
	if not car.handling:
		# Older fleet files without handling data use the Easy springs.
		for i in car.rims.size():
			var wheel := car.wheels[i] as Car.Easy
			car.rims[i].basis = Basis.IDENTITY
			car.rims[i].position.y = hubs[i].y+car.height-car.radius-wheel.spring_current_length
		return
	if rear_lights:
		rear_lights.input(frame,car.reversing,car.handling.manual,car.automatic_brake)
		rear_lights.show_on(car.shell,model,rear_lights.player(car.reversing))
	var target := Vector2.INF
	if car.contacts>=2 or car.flight.landing_samples>0:
		if car.handling.shell_grade.is_finite() or car.linear_velocity.slide(Vector3.UP).length_squared()>0.01:
			target = car.handling.grade
	elif car.handling.shell_grade.is_finite():
		target = Vector2(-car.rotation.x,-car.rotation.z)
	car.handling.suspend(target,dt)
	var pose := _alignment(dt)
	var tilt := ClassicCamera.shell_pose(car.basis*pose.basis,car.handling.shell_grade,
			car.get_meta("tread_points"),car.shell)
	_pose(pose,tilt,frame.handbrake)

# The map collision triangles and the rendered terrain have identical
# heights. Reuse the wheel hits instead of the race course's compressed Y.
func _rise(axes: Basis) -> float:
	var base := car.position-Vector3.UP*car.height
	var rise := 0.0
	for wheel in car.wheels:
		if not wheel.is_colliding():
			continue
		var normal := wheel.get_collision_normal()
		if normal.y>0.45:
			var foot := base+axes*wheel.position.slide(Vector3.UP)
			rise = maxf(rise,normal.dot(wheel.get_collision_point()-foot)/normal.y)
	return minf(rise,Car.Handling.SUSPENSION_TRAVEL)

func _alignment(dt: float) -> Transform3D:
	var tyres := car.handling.tyre_grade
	if not tyres.is_finite() or car.basis.y.y<0.45:
		spring.last = Vector3.INF
		return Transform3D.IDENTITY
	var angles := Vector3(-tyres.x,car.rotation.y,-tyres.y)
	var rise := _rise(Basis.from_euler(angles))
	var response := spring.follow(Vector3(angles.x,rise,angles.z),car.position,dt)
	var axes := Basis.from_euler(Vector3(response.x,angles.y,response.z))
	# Stop the damped tyre plane at the ground, let it rebound freely.
	var height := maxf(response.y,_rise(axes))
	if height>response.y:
		spring.pose.y = height
		spring.rate.y = maxf(0,spring.rate.y)
	var offset := Vector3.UP*height+(axes.y-Vector3.UP)*car.height
	return Transform3D(car.basis.transposed()*axes,car.basis.transposed()*offset)

func _pose(pose: Transform3D, tilt: Transform3D, locked: bool) -> void:
	car.shell.transform = pose*Transform3D(tilt.basis,shell_mount+tilt.origin)
	if roll:
		roll.sample(car.position,car.basis,car.visible and not car.freeze)
	for i in car.rims.size():
		var wheel := car.wheels[i]
		var rim := car.rims[i]
		rim.transform = wheel.transform.affine_inverse()*pose*Transform3D(wheel.basis,hubs[i])
		if roll:
			roll.apply(rim,hubs[i],wheel.basis,i>=2 and locked)
