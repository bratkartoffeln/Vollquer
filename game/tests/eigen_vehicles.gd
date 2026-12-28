extends "res://tests/course.gd"
## Compare rendered geometry with the unmodified driving model and test a
## full Classic → Eigen → Classic switch using the same imported resources.
const Drive = preload("../tracks/drive.gd")
const SAVE := "user://eigen-vehicles.cfg"
var reference := []
var rendered: Array[Mesh] = []

func triangles(mesh: Mesh) -> int:
	var count := 0
	for i in mesh.get_surface_count():
		var indices: int = mesh.surface_get_array_index_len(i)
		count += indices if indices>0 else mesh.surface_get_array_len(i)
	return floori(count/3.0)

func detailed(mesh: Mesh, label: String) -> void:
	for i in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(i)
		var normals = arrays[Mesh.ARRAY_NORMAL]
		if normals==null or normals.size()!=arrays[Mesh.ARRAY_VERTEX].size():
			check(false,label+" Normalen fehlen")
			continue
		for n: Vector3 in normals:
			if not n.is_finite() or not is_equal_approx(n.length(),1.0):
				check(false,label+" ungültige Normale")
				break

# Every segment around the old cutout needs both a body triangle and a
# matching wing (or Monster side panel). UV seams use separate indices.
func arches(fleet, slot: int, mesh: Mesh) -> void:
	var base := slot*5
	var source: ArrayMesh = fleet.meshes[base]
	var shell := preload("../tracks/eigen_body.gd").new()
	shell._shell(source.surface_get_arrays(0),source.get_aabb(),slot)
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var edges := {}
	for i in range(0,indices.size(),3):
		for j in 3:
			var a := points[indices[i+j]]
			var b := points[indices[i+(j+1)%3]]
			var key := [a,b] if a<b else [b,a]
			edges[key] = edges.get(key,0)+1
	for wheel in range(1,3 if slot==8 else 5):
		var centre: Vector3 = fleet.visual_mount(base+wheel)-fleet.visual_mount(base)
		var radius: float = -fleet.meshes[base+wheel].get_aabb().position.y
		var rim := shell._opening(centre,radius)
		var label: String = fleet.names[slot]+" Radkasten "+str(wheel)
		check(rim.size()>2*shell.STEPS+1,label+" beide Seiten und Oberkante")
		for i in range(1,rim.size()):
			var a := points[rim[i-1]]
			var b := points[rim[i]]
			check(edges.get([a,b] if a<b else [b,a],0)==2,label+" geschlossener Anschluss")
			var nearest := Geometry2D.get_closest_point_to_segment(Vector2(centre.y,centre.z),Vector2(a.y,a.z),Vector2(b.y,b.z))
			check(nearest.distance_to(Vector2(centre.y,centre.z))>radius*1.05,label+" Reifenfreiheit")

func inspect(game: Drive, eigen: bool) -> void:
	var fleet := game.fleet
	var first := reference.is_empty()
	for slot in 11:
		var label := fleet.names[slot]
		var geometry := [fleet.footprint(slot),fleet.spec(slot),fleet.tread_points(slot)]
		for j in 5:
			var index := 5*slot+j
			geometry.append(fleet.visual_mount(index))
			var original := fleet.meshes[index]
			var part := fleet.part(index)
			var name := label+" Teil "+str(j)
			if eigen:
				check(part.mesh!=original,name+" eigenes Mesh")
				check(triangles(part.mesh)>triangles(original),name+" mehr Geometrie")
				detailed(part.mesh,name)
				if j>0:
					check(is_equal_approx(part.mesh.get_aabb().position.y,original.get_aabb().position.y),name+" Bodenkontakt")
				else:
					arches(fleet,slot,part.mesh)
				rendered.append(part.mesh)
			else:
				check(part.mesh==original,name+" Classic-Original")
			part.free()
		if first:
			reference.append(geometry)
		else:
			check(geometry==reference[slot],label+" Fahrzeugdaten und Montagepunkte")
	for index in [43,44]:
		var pair := fleet.tandem(index)
		check(pair.get_child_count()==2,"Smoke Doppelachse")
		for tyre: MeshInstance3D in pair.get_children():
			if eigen:
				detailed(tyre.mesh,"Smoke Doppelachse")
				check(triangles(tyre.mesh)>100,"Smoke Profil")
				check(is_equal_approx(tyre.mesh.get_aabb().position.y,fleet.meshes[index].get_aabb().position.y),"Smoke Bodenkontakt")
		pair.free()

# The same flat patch with the same UV and sun angle. Only the direction
# to the camera changes. A highlight baked into the texture would fail.
func reflections(view: SubViewport, paint: ShaderMaterial) -> void:
	view.size = Vector2i(129,129)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var lens := view.get_camera_3d()
	var panel := MeshInstance3D.new()
	panel.material_override = paint
	view.add_child(panel)
	for material: String in ["Lack","Glas","Chrom"]:
		var glass := material=="Glas"
		var area := Vector2(531,16) if glass else Vector2(99,95)
		var data := PlaneMesh.new().get_mesh_arrays()
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		for k in uv.size():
			uv[k] = (area+uv[k]*4.0)/Vector2(1024,512)
		data[Mesh.ARRAY_TEX_UV] = uv
		var tags := PackedVector2Array()
		tags.resize(uv.size())
		tags.fill(Vector2(1,float(glass)))
		data[Mesh.ARRAY_TEX_UV2] = tags
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		panel.mesh = mesh
		if material=="Chrom":
			panel.set_instance_shader_parameter("metal",Color.WHITE)
		var samples := PackedColorArray()
		for z in [1,-1,1]:
			lens.position = Vector3(1,1,z)
			lens.look_at(Vector3.ZERO)
			lens.reset_physics_interpolation()
			await process_frame
			await RenderingServer.frame_post_draw
			samples.append(view.get_texture().get_image().get_pixel(64,64))
		print(material," | ",samples)
		# A chrome glint can saturate the blue channel in both views.
		var change := samples[0]-samples[1]
		check(Vector3(change.r,change.g,change.b).length()>0.05,material+" reflektiert blickabhängig")
		check(samples[0].is_equal_approx(samples[2]),material+" bei gleicher Blickrichtung")

func showroom(game: Drive, eigen: bool) -> void:
	var view := preload("../classic/showroom.gd").new()
	root.add_child(view)
	view.setup(game.fleet if eigen else null)
	for id in 11:
		var car := view.cars[id]
		if eigen:
			check(car.mesh==rendered[id*5],"Vorschau Karosserie "+str(id))
			for j in 4:
				check(car.get_child(j).mesh==rendered[id*5+j+1],"Vorschau Rad "+str(id))
		else:
			check(car.mesh==view.models.vehicles[id],"Classic-Vorschau "+str(id))
	if eigen and DisplayServer.get_name()!="headless":
		await reflections(view,view.cars[0].material_override)
	view.free()

func run() -> void:
	for mode in ["classic","eigen","classic"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save(SAVE.get_basename()+"-start.cfg")
		var game := Drive.new()
		game.race.save_path = SAVE
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		game.preferences.values.resolution = 3
		check(game.choose(0) and game.variants.active==mode,"Variante "+mode)
		inspect(game,mode=="eigen")
		await showroom(game,mode=="eigen")
		if mode=="eigen":
			game.race.config.set_value("night","1",true)
			check(game.choose(1,true),"Streckenwechsel")
			for i in rendered.size():
				var part := game.fleet.part(i)
				check(part.mesh==rendered[i],"Mesh wiederverwendet "+str(i))
				check(part.material_override==game.level.paint,"Neue Streckenbeleuchtung "+str(i))
				part.free()
		game.queue_free()
		await process_frame
	# Drain asynchronous loads from the final course before destroying the renderer.
	if DisplayServer.get_name()!="headless":
		await create_timer(0.6).timeout
	print("Eigen-Fahrzeuge | Fehler ",failures)
	quit(1 if failures else 0)
