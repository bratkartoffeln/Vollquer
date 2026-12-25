extends RefCounted
## Procedural workshop yard. All markings and bodywork are decorative.
const Yard = preload("yard.gd")
const Car = preload("kiesel.gd")
const WHITE := Color("f5eddb")
const GOLD := Color("ffac19")
const RUBBER := Color("141922")
var gates: Array[Node3D] = []
var paints: Dictionary = {}

func paint(color: Color) -> StandardMaterial3D:
	if not paints.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.81
		paints[color] = material
	return paints[color]

func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = paint(color)
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = pos
	parent.add_child(part)
	return part

func body(car: Car) -> void:
	var shell := Node3D.new()
	car.add_child(shell)
	box(shell, Vector3(1.69,0.42,3.55), Vector3(0,0.12,0.22), GOLD)
	box(shell, Vector3(1.65,0.14,3.48), Vector3(0,0.36,0.22), GOLD)
	box(shell, Vector3(1.44,0.54,1.93), Vector3(0,0.69,0.49), Color("233745"))
	box(shell, Vector3(1.42,0.10,1.79), Vector3(0,0.98,0.50), WHITE)
	box(shell, Vector3(1.51,0.07,0.18), Vector3(0,0.96,1.47), RUBBER)
	box(shell, Vector3(1.62,0.19,0.05), Vector3(0,0.22,2.01), RUBBER)
	box(shell, Vector3(0.47,0.13,0.035), Vector3(0,0.20,2.05), WHITE)
	box(shell, Vector3(1.69,0.15,0.12), Vector3(0,-0.05,2), RUBBER)
	for side: int in [-1,1]:
		box(shell, Vector3(0.07,0.54,0.11),Vector3(side*0.72,0.7,0.46), RUBBER)
		box(shell, Vector3(0.08,0.54,0.14),Vector3(side*0.71,0.7,1.4), GOLD)
		box(shell, Vector3(0.18,0.11,0.16),Vector3(side*0.85,0.59,-0.37), RUBBER)
		box(shell, Vector3(0.43,0.13,0.06),Vector3(side*0.56,0.24,2.05), Color("ff3825"))
		box(shell, Vector3(0.42,0.14,0.05),Vector3(side*0.55,0.24,-1.56), WHITE)
		box(shell, Vector3(0.13,0.012,1.0),Vector3(side*0.24,0.44,-1.0), RUBBER)
	var number := Label3D.new()
	number.text = "73"
	number.font_size = 100
	number.pixel_size = 0.009
	number.modulate = RUBBER
	number.outline_size = 0
	number.rotation.x = -PI / 2
	number.position = Vector3(0,1.04,0.5)
	shell.add_child(number)
	for w in car.wheels:
		var rim := Node3D.new()
		w.add_child(rim)
		car.rims.append(rim)
		for hub: bool in [false,true]:
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.16 if hub else car.RADIUS
			cyl.bottom_radius = cyl.top_radius
			cyl.height = 0.26 if hub else 0.24
			cyl.material = paint(WHITE if hub else RUBBER)
			var part := MeshInstance3D.new()
			part.mesh = cyl
			part.rotation.z = PI / 2
			rim.add_child(part)

func yard(root: Node3D) -> void:
	for ground: Node in root.get_children():
		if ground is StaticBody3D:
			var size: Vector3 = ground.get_child(0).shape.size
			var color := Color("a57550") if ground.is_in_group("Gravel") else Color("303948")
			box(ground, size, Vector3.ZERO, color if ground.name != "Rampe" else Color("d4642b"))
			if ground.name == "Rampe":
				for i in 6:
					for side: int in [-1,1]:
						box(ground, Vector3(4,0.02,0.28),Vector3(side*1.8,0.51,4-i*1.6),WHITE).rotation.y = -side*0.39
	for x: int in [-16,16,75]:
		for side: int in [-1,1]:
			box(root,Vector3(0.16,0.015,830),Vector3(x+side*5,0,-300),WHITE)
			for i in range(-1,34):
				var z := float(-20*i)
				var at := Vector3(x+side*5.7,0,z)
				box(root,Vector3(0.34,0.72,0.34),at+Vector3.UP*0.36,Color("ed562c"))
				box(root,Vector3(0.36,0.14,0.36),at+Vector3.UP*0.51,WHITE)
				box(root,Vector3(0.25,0.018,3),Vector3(x+side*3.2,0,z-1.6),GOLD)
		for i in 20:
			for j in 2:
				var pos := Vector3(x-4.75+i*0.5,0.008,-4.0-j*0.5)
				box(root,Vector3(0.5,0.016,0.5),pos,WHITE if (i+j)%2 else RUBBER)
		for i in 12:
			box(root,Vector3(0.14,0.02,2.7),Vector3(x,0,-10-i*7),WHITE)
		var gate := Node3D.new()
		gate.position = Vector3(x,0,-12)
		root.add_child(gate)
		gates.append(gate)
		for side: int in [-1,1]:
			box(gate,Vector3(0.34,4,0.34),Vector3(side*5.8,2,0),RUBBER)
		box(gate,Vector3(12,1.6,0.4),Vector3(0,4,0),RUBBER)
		box(gate,Vector3(12,0.14,0.44),Vector3(0,3.2,0),GOLD)
		var signboard := Label3D.new()
		signboard.text = {-16:"01    /    ASPHALT",16:"02    /    SCHOTTER",75:"04    /    RAMPE"}[x]
		signboard.position = Vector3(0,4,0.23)
		signboard.font_size = 100
		signboard.pixel_size = 0.012
		signboard.outline_size = 0
		gate.add_child(signboard)
	for i in 96:
		var angle := TAU*i/96
		for radius: int in [25,39]:
			var center := Vector3(Yard.CIRCLE.x-32+radius*cos(angle),0,radius*sin(angle))
			box(root, Vector3(0.52,0.025,radius*TAU/96),center,WHITE if i%2 else Color("e45b31")).rotation.y = -angle
	for i in range(-2,20):
		for x: int in [-163,130]:
			var h := 4 + (i*13+39)%7
			box(root,Vector3(18,h,29),Vector3(x,h*0.5,-i*34),Color("46596a"))
			box(root,Vector3(18.5,0.5,30),Vector3(x,h,-i*34),Color("ce582c"))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -58, 0)
	sun.light_color = Color("ffe6be")
	sun.light_energy = 0.63
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90
	root.add_child(sun)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("f5bc8e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d0dcff")
	env.ambient_light_energy = 0.31
	env.fog_enabled = true
	env.fog_light_color = Color("f1c1a6")
	env.fog_density = 0.0016
	world.environment = env
	root.add_child(world)
