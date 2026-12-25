extends Node3D
## Ground and ramp are shared by the test runner and the playable yard.
const START := Vector3(-16, 0.48, 0)
const GRAVEL := Vector3(16, 0.48, 0)
const RAMP := Vector3(75, 0.48, 0)
const CIRCLE := Vector3(-75, 0.48, 0)

func build() -> void:
	floor_box("Testflaeche", "Tarmac", Vector3(-95, -0.5, -280), Vector3(190, 1, 960))
	floor_box("Schotter", "Gravel", Vector3(30, -0.5, -280), Vector3(60, 1, 960))
	floor_box("Anlauf", "Tarmac", Vector3(110, -0.5, -280), Vector3(100, 1, 960))
	var ramp := floor_box("Rampe", "Tarmac", Vector3(75, 0.48, -56), Vector3(10, 1, 12))
	ramp.rotation.x = deg_to_rad(10)

func floor_box(label: String, surface: String, at: Vector3, size: Vector3) -> StaticBody3D:
	var ground := StaticBody3D.new()
	ground.name = label
	ground.position = at
	ground.add_to_group(surface)
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	ground.add_child(collider)
	add_child(ground)
	return ground
