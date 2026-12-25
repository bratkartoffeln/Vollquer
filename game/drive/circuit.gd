extends Node3D
## One render mesh and one Jolt shape per road material, built from identical faces.
const Track = preload("kranbogen.gd")
const Art = preload("visuals.gd")
const STEEL := Color("244059")
const DARK := Color("162333")
const MINT := Color("32e5bf")
const ORANGE := Color("ff5322")
const YELLOW := Color("ffcb12")
var track := Track.new()
var art := Art.new()
var walls := PackedVector3Array()
var mesh := ImmediateMesh.new()
var debug := Node3D.new()
var pointer := Node3D.new()

func build(plan: Dictionary, reverse: bool) -> String:
	var error := track.build(plan,reverse)
	if error:
		return error
	collision(self,"Tarmac",track.asphalt,1)
	collision(self,"Gravel",track.gravel,1)
	var geometry := MeshInstance3D.new()
	geometry.mesh = mesh
	add_child(geometry)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.roughness = 0.9
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
	_pave(track.asphalt,Color("293648"),false)
	_pave(track.gravel,Color("b67950"),true)
	for i in track.borders.size():
		# Outer ring and right edge of the shortcut face right in the source direction.
		_rail(track.borders[i],1 if i == 0 or i == track.borders.size()-1 else -1)
	collision(self,"Bande",walls,4)
	mesh.surface_end()
	art.lighting(self)
	art.box(self,Vector3(740,1,540),Vector3(0,-1.3,-100),Color("337969"))
	_start()
	_landmarks()
	Art.batch_boxes(self)
	_debug_markers()
	return ""

static func collision(root: Node3D, surface: String, faces: PackedVector3Array, layer: int, two_sided := false) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = surface
	body.add_to_group(surface)
	body.collision_layer = layer
	body.collision_mask = 2
	if layer == 4:
		var rail := PhysicsMaterial.new()
		rail.friction = 0.025
		body.physics_material_override = rail
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = two_sided or layer == 4
	shape.set_faces(faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	root.add_child(body)
	return body

func ground(at: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(at+Vector3.UP*8,at-Vector3.UP*8,1)
	return get_world_3d().direct_space_state.intersect_ray(query)

func _pave(faces: PackedVector3Array, color: Color, loose: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 73
	for i in range(0,faces.size(),3):
		var a := faces[i]
		var b := faces[i+1]
		var c := faces[i+2]
		mesh.surface_set_normal(Plane(a,b,c).normal)
		mesh.surface_set_color(color)
		for p: Vector3 in [a,b,c]:
			mesh.surface_add_vertex(p)
		if loose:
			for j in 10:
				var p := a.lerp(b,rng.randf()).lerp(c,rng.randf())+Vector3.UP*0.012
				mesh.surface_set_color(color.lightened(0.16) if j%2 else color.darkened(0.16))
				mesh.surface_add_vertex(p)
				mesh.surface_add_vertex(p+Vector3.RIGHT*rng.randf_range(0.05,0.22))
				mesh.surface_add_vertex(p+Vector3.BACK*0.1)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: Color,solid := false) -> void:
	mesh.surface_set_color(color)
	mesh.surface_set_normal(Plane(a,b,c).normal)
	for p: Vector3 in [a,b,c,a,c,d]:
		mesh.surface_add_vertex(p)
		if solid:
			walls.append(p)

func _rail(line: PackedVector3Array, side: int) -> void:
	var offset := Track.edge(line,0.20*side,line[0] == line[-1])
	var paint := Track.edge(line,-0.36*side,line[0] == line[-1])
	var shoulder := Track.edge(line,2.7*side,line[0] == line[-1])
	var up := Vector3.UP*0.9
	var lift := Vector3.UP*0.018
	for i in line.size()-1:
		var a := line[i]
		var b := line[i+1]
		# Leave the tips of the island clear where the two verges meet.
		if line[0] == line[-1] or (i > 12 and i < line.size()-14):
			var down := Vector3.DOWN*0.23
			var shade := Color("394657") if i%10 else Color("4a5565")
			_quad(a+down,b+down,shoulder[i+1]+down,shoulder[i]+down,shade)
			if i%12 == 0:
				var pos := a.lerp(shoulder[i],0.46)
				art.box(self,Vector3(0.25,1.5,0.25),pos+Vector3.UP*0.52,DARK)
				art.box(self,Vector3(0.28,0.3,0.28),pos+Vector3.UP*1.12,YELLOW)
		var stripe := Art.WHITE if i%6 < 3 else ORANGE
		_quad(a+lift,b+lift,paint[i+1]+lift,paint[i]+lift,stripe)
		_quad(a-Vector3.UP*1.1,b-Vector3.UP*1.1,b+up,a+up,STEEL,true)
		_quad(a+up,b+up,offset[i+1]+up,offset[i]+up,stripe,true)
		_quad(offset[i]+up,offset[i+1]+up,offset[i+1]-Vector3.UP,offset[i]-Vector3.UP,DARK,true)

func _place(pose: Transform3D, parent: Node3D = self) -> Node3D:
	var node := Node3D.new()
	node.transform = pose
	parent.add_child(node)
	return node

func _text(parent: Node3D, title: String, at: Vector3, size: float, color: Color) -> void:
	var label := Label3D.new()
	label.text = title
	label.position = at
	label.font_size = 96
	label.pixel_size = size/96
	label.rotation.x = -PI/2
	label.modulate = color
	label.outline_size = 0
	parent.add_child(label)

func _start() -> void:
	var portal := _place(track.frame(0))
	for i in 26:
		for j in 2:
			art.box(portal,Vector3(0.5,0.02,0.5),Vector3(-6.25+i*0.5,0.015,j*0.5),
				Art.WHITE if (i+j)%2 else DARK)
	for i in track.grid.size():
		var slot := _place(track.grid[i])
		for side: int in [-1,1]:
			art.box(slot,Vector3(0.12,0.03,4.7),Vector3(side*1.36,0.02,0),Art.WHITE)
		art.box(slot,Vector3(2.84,0.03,0.16),Vector3(0,0.02,-2.36),YELLOW)
		_text(slot,"%02d" % (i+1),Vector3(0,0.05,1.24),1.0,Art.WHITE)
	for side: int in [-1,1]:
		var x := 8.6*side
		art.box(portal,Vector3(2,1.3,6),Vector3(x,0,0),DARK)
		for z: int in [-2,2]:
			art.box(portal,Vector3(0.72,6.35,0.72),Vector3(x,3.28,z*0.65),YELLOW).rotation.x = -0.18*z*0.5
			art.box(portal,Vector3(0.93,0.6,0.93),Vector3(x,1.4,z*0.9),DARK)
		art.box(portal,Vector3(1.3,1,3.8),Vector3(x,6.15,0),YELLOW)
	var beam := _place(Transform3D.IDENTITY,portal)
	beam.position.y = -1.45
	art.gates.append(beam)
	for z: int in [-1,1]:
		art.box(beam,Vector3(22,0.75,0.42),Vector3(0,8.1,z),YELLOW)
		art.box(beam,Vector3(22,0.12,0.12),Vector3(0,8.94,z),YELLOW)
		for x in range(-10,11,2):
			art.box(beam,Vector3(0.1,0.6,0.1),Vector3(x,8.7,z),YELLOW)
	for x in range(-10,11):
		art.box(beam,Vector3(0.2,0.3,2.4),Vector3(x,8.1,0),YELLOW).rotation.y = 0.51 if x%2 else -0.51
	art.box(beam,Vector3(3.2,1.5,3.2),Vector3(5,8.6,0),DARK)
	art.box(beam,Vector3(3.3,0.22,3.3),Vector3(5,9.4,0),YELLOW)
	art.box(beam,Vector3(2.8,0.6,0.08),Vector3(5,8.7,1.62),MINT)
	art.box(beam,Vector3(8,0.18,1.9),Vector3(-1,8.5,0),YELLOW)
	Art.batch_boxes(beam)
	Art.batch_boxes(portal)
	_text(beam,"KRANBOGEN",Vector3(-1,8.61,0),1.04,DARK)

func _landmarks() -> void:
	for i in track.gates.size():
		_arch(track.gates[i],"K%d" % (i+1),YELLOW)
	var service := track.frame(int(track.plan.service_node))
	_arch(service,"+   SERVICE   +",MINT)
	var hall := _place(service)
	for side: int in [-1,1]:
		art.box(hall,Vector3(5,6.6,21),Vector3(11*side,2.3,0),STEEL)
		for z in range(-9,10,3):
			art.box(hall,Vector3(5.2,0.22,2.6),Vector3(11*side,5.7,z),MINT)
			art.box(hall,Vector3(0.12,2.6,2.6),Vector3(8.46*side,1.8,z),DARK)
	Art.batch_boxes(hall)
	# Container stacks beside the straight, clear of the driving envelope.
	for side: int in [-1,1]:
		for i in range(-9,11):
			var x := i*10.0
			var h := 2.6 if i%3 else 5.2
			var color: Color = [STEEL,Color("bb492f"),Color("208580")][posmod(i,3)]
			art.box(self,Vector3(9.6,h,4),Vector3(x,h/2-0.65,side*15),color)
			for k in range(-4,5):
				art.box(self,Vector3(0.13,0.12,3.9),Vector3(x+k,h-0.6,side*15),color.lightened(0.12))
	# Smelting furnaces outside the gravel lane.
	for i in range(-2,3):
		var pos := Vector3(i*14,0,-111)
		art.box(self,Vector3(12,5,8),pos+Vector3.UP*1.6,STEEL)
		for j in 3:
			art.box(self,Vector3(2.5,0.15,6),pos+Vector3(j*3.4-3.4,4.14,0),DARK)
			art.box(self,Vector3(1.7,0.25,5.6),pos+Vector3(j*3.4-3.4,4.15,0),ORANGE)
	_signs()

func _signs() -> void:
	var node := int(track.plan.merge_node if track.reverse else track.plan.split_node)
	var entry := _place(track.frame(node))
	for side: int in [-1,1]:
		var yard := side == (1 if track.reverse else -1)
		var color := ORANGE if yard else MINT
		var x := side*2.85
		var board := _place(Transform3D(Basis.IDENTITY,Vector3(x,0.18,4)),entry)
		art.box(board,Vector3(5,0.04,1.6),Vector3.ZERO,DARK)
		_text(board,"GIESSHOF" if yard else "SERVICE",Vector3(0,0.04,0),0.84,color)
		for k in 2:
			for sign_x: int in [-1,1]:
				art.box(board,Vector3(0.24,0.05,1.4),Vector3(sign_x*0.5,0,-1.6-k*1.6),color).rotation.y = sign_x*0.84

func _arch(pose: Transform3D, title: String, color: Color) -> void:
	var gate := _place(pose)
	for side: int in [-1,1]:
		var x := 7.15*side
		art.box(gate,Vector3(0.56,6.5,0.7),Vector3(x,2.8,0),DARK)
		art.box(gate,Vector3(0.62,3.4,0.78),Vector3(x,3.6,0),color)
	var top := _place(Transform3D.IDENTITY,gate)
	art.gates.append(top)
	art.box(top,Vector3(15,0.5,2.1),Vector3(0,5.85,0),DARK)
	art.box(top,Vector3(15,0.1,0.16),Vector3(0,6.13,0.96),color)
	_text(top,title,Vector3(0,6.14,0),1.35,color)

func _debug_markers() -> void:
	add_child(debug)
	debug.visible = false
	debug.add_child(pointer)
	for gate in track.gates:
		var mark := _place(gate,debug)
		art.box(mark,Vector3(track.plan.width_m,0.08,0.2),Vector3(0,0.14,0),MINT)
		for side: int in [-1,1]:
			art.box(mark,Vector3(0.22,0.08,2),Vector3(side*0.65,0.15,-1),MINT).rotation.y = side*0.74
	art.box(pointer,Vector3(0.22,0.1,4),Vector3(0,0.3,-4),MINT)
	for side: int in [-1,1]:
		art.box(pointer,Vector3(0.22,0.1,1.65),Vector3(side*0.53,0.3,-5.5),MINT).rotation.y = side*0.77

func nearest_frame(at: Vector3) -> Transform3D:
	var line := track.main
	var nearest := 0
	var best := INF
	for path: PackedVector3Array in [track.main,track.shortcut]:
		for i in path.size()-1:
			var distance := at.distance_squared_to(path[i])
			if distance < best:
				best = distance
				line = path
				nearest = i
	var aim := (line[nearest+1]-line[nearest]).normalized()*(-1 if track.reverse else 1)
	return Transform3D(Basis.looking_at(aim),line[nearest])

func inspect(at: Vector3) -> String:
	pointer.transform = nearest_frame(at)
	var aim := -pointer.transform.basis.z
	var hit := ground(at)
	var surface := "Luft" if hit.is_empty() else ("Schotter" if hit.collider.is_in_group("Gravel") else "Asphalt")
	return "%s   ·   Tangente  %+.2f / %+.2f / %+.2f" % [surface,aim.x,aim.y,aim.z]
