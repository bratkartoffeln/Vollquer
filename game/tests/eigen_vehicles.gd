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

# The Bug has no imported panels under the new bodywork. Cast down
# through each fender to detect a second painted arch above the tyre.
func bug_arches(fleet, arrays: Array) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var finish: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var panes := {}
	for tag in finish:
		if tag.x==1:
			check(false,"Bug ohne alte Karosserie")
			return
		if tag.x==4:
			panes[tag.y] = true
	check(panes.size()==3,"Bug Front-, Seiten- und Heckscheiben")
	var base := 7*5
	for wheel in range(1,5):
		var centre: Vector3 = fleet.visual_mount(base+wheel)-fleet.visual_mount(base)
		var radius: float = -fleet.visual_mesh(base+wheel).get_aabb().position.y
		var origin := Vector3(signf(centre.x)*19*0.045,2,centre.z)
		var heights := {}
		for i in range(0,indices.size(),3):
			var a := indices[i]
			if finish[a].x!=2 or colors[a].a<0.99:
				continue
			var hit = Geometry3D.ray_intersects_triangle(origin,Vector3.DOWN,
				points[a],points[indices[i+1]],points[indices[i+2]])
			if hit!=null and hit.y>centre.y+radius:
				heights[roundi(hit.y*1000)] = true
		check(heights.size()==1,"Bug genau ein Kotflügel über Rad "+str(wheel))

# Every segment around the old cutout needs both a body triangle and a
# matching wing. UV seams use separate indices.
func arches(fleet, slot: int, mesh: Mesh) -> void:
	if slot==7:
		bug_arches(fleet,mesh.surface_get_arrays(0))
		return
	var base := slot*5
	var source: ArrayMesh = fleet.meshes[base]
	var shell := preload("../tracks/eigen_body.gd").new()
	shell._shell(source.surface_get_arrays(0),source.get_aabb(),slot)
	# Reconstruct the shaped source seam before the centre cut reindexes it.
	var x0: float = shell.CENTRE[slot]*shell.UNIT
	var hubs: PackedVector4Array = fleet.arch_hubs[base].duplicate()
	for j in hubs.size():
		hubs[j].x += x0
	shell._shape(shell.Cars if slot in [0,1,3,9,10] else shell.Utility,slot)
	shell._chassis(hubs,slot,Vector2.ONE)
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
		var radius: float = -fleet.visual_mesh(base+wheel).get_aabb().position.y
		var rim := shell._opening(Vector3(absf(centre.x)+x0,centre.y,centre.z),radius)
		var label: String = fleet.names[slot]+" Radkasten "+str(wheel)
		check(rim.size()>2*shell.STEPS+1,label+" beide Seiten und Oberkante")
		for i in range(1,rim.size()):
			var a := shell.points[rim[i-1]]
			var b := shell.points[rim[i]]
			a.x = (a.x-x0)*signf(centre.x)
			b.x = (b.x-x0)*signf(centre.x)
			check(edges.get([a,b] if a<b else [b,a],0)==2,label+" geschlossener Anschluss")
			var nearest := Geometry2D.get_closest_point_to_segment(Vector2(centre.y,centre.z),Vector2(a.y,a.z),Vector2(b.y,b.z))
			check(nearest.distance_to(Vector2(centre.y,centre.z))>radius*1.05,label+" Reifenfreiheit")

# Measure the chords of the painted lip, including the edge where it
# returns into the dark liner. The left and right hub offsets can differ.
func lip_radius(arrays: Array, hub: Vector3) -> float:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var finish: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var radius := INF
	for i in range(0,indices.size(),3):
		var painted := false
		for j in 3:
			var k := indices[i+j]
			if finish[k].x==2 and colors[k].a>0.99 and points[k].x*hub.x>0:
				painted = true
		if not painted:
			continue
		for j in 3:
			var a := points[indices[i+j]]-hub
			var b := points[indices[i+(j+1)%3]]-hub
			var p := Geometry2D.get_closest_point_to_segment(Vector2.ZERO,Vector2(a.y,a.z),Vector2(b.y,b.z))
			radius = minf(radius,p.length())
	return radius

func suspension(game: Drive, slot: int, shell: MeshInstance3D) -> void:
	var fleet := game.fleet
	var base := slot*5
	var treads := fleet.tread_points(slot)
	var arrays := shell.mesh.surface_get_arrays(0)
	var body := shell.mesh.generate_triangle_mesh()
	var poses: Array[Transform3D] = []
	for road in [Basis.IDENTITY,Basis.from_euler(Vector3(0.31,1.3,-0.22))]:
		var angles: Vector3 = road.get_euler()
		for i in 16:
			for amplitude in [0.0,0.015,0.8]:
				var grade := Vector2.from_angle(i*TAU/16)*float(amplitude)-Vector2(angles.x,angles.z)
				var pose := game.camera.shell_pose(road,grade,treads,shell)
				poses.append(pose.affine_inverse())
	for i in treads.size():
		var tandem := slot==8 and i>=2
		var part := base+1+((i-2)/2+2 if tandem else i)
		var offset := fleet.visual_mount(part)-fleet.visual_mount(base)
		var hub := Vector3(offset.x,offset.y,treads[i].z)
		var label := fleet.names[slot]+" Rad "+str(i+1)
		var radius := -fleet.visual_mesh(part).get_aabb().position.y
		var rim := fleet.visual_mesh(part).surface_get_arrays(i%2 if tandem else 0)
		# Look up from inside the shoulder. At either lock, check the
		# end of the tread that swings out beyond the side of the car.
		var tyre := fleet.tread(part)
		var x := tyre.x+signf(hub.x)*tyre.y*0.75
		for angle in ([-40,0,40] if i<2 else [0]):
			var z := signf(angle*hub.x)*radius*0.5
			var point := hub+Basis(Vector3.UP,deg_to_rad(angle))*Vector3(x,radius*0.75,z)
			check(body.intersect_ray(point,Vector3.UP).is_empty(),label+" von oben sichtbar bei %d°"%angle)
		# A sphere around the front hub contains every steering angle and
		# spin. On the fixed rear axles project the full width under roll.
		var reach := 0.0
		var width := 0.0
		for v: Vector3 in rim[Mesh.ARRAY_VERTEX]:
			var p := v+offset-hub
			reach = maxf(reach,p.length() if i<2 else Vector2(p.y,p.z).length())
			width = maxf(width,absf(p.x))
		var travel := 0.0
		var swept := 0.0
		for inverse in poses:
			var shift := inverse*hub-hub
			var axis := inverse.basis.x
			var shoulder := width*Vector2(axis.y,axis.z).length() if i>=2 else 0.0
			swept = maxf(swept,reach+Vector2(shift.y,shift.z).length()+shoulder)
			travel = maxf(travel,absf(shift.y))
		check(travel>0.005 and travel<=radius*0.151,label+" bewegliche Federung mit Anschlag")
		if not tandem:
			var lip := lip_radius(arrays,hub)
			if slot==6:
				check(lip<radius*1.6,label+" eigener Radlauf über dem Reifen")
			check(is_finite(lip) and lip-swept>0.001,label+" Freiraum am Kotflügel "+str(lip-swept))

func symmetry(fleet, slot: int, mesh: Mesh) -> void:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var sides := points.size()/2
	var faces := indices.size()/2
	var reflected := Vector3(-1,1,1)
	if slot==5:
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var rear := 0
		for i in points.size():
			var pixel := uv[i]*Vector2(1024,512)
			if not Rect2(320,192,64,64).has_point(pixel):
				continue
			var door := Vector2(points[i].x,points[i].y)/0.045
			var expected := Vector2(352,232)+door*Vector2(1.27,-1.36)
			check(pixel.distance_to(expected)<0.002,"Schulbus gerade Heckscheiben")
			rear += 1
		check(rear>=20,"Schulbus Heckfläche")
	var label: String = fleet.names[slot]
	for i in sides:
		if points[i].x<0 or points[i]*reflected!=points[i+sides] or (normals[i]*reflected).distance_to(normals[i+sides])>0.001:
			check(false,label+" gespiegelte Karosserie und Normalen")
			break
	for i in range(0,faces,3):
		if indices[i]+sides!=indices[i+faces] or indices[i+1]+sides!=indices[i+faces+2] or indices[i+2]+sides!=indices[i+faces+1]:
			check(false,label+" Dreiecksorientierung")
			break
	for i in [slot*5+1,slot*5+3]:
		var left: Vector3 = fleet.visual_mount(i)+fleet.visual_mesh(i).get_aabb().get_center()
		var right: Vector3 = fleet.visual_mount(i+1)+fleet.visual_mesh(i+1).get_aabb().get_center()
		check((left*reflected).distance_to(right)<0.00001,label+" zentrierte Radpaare")

func inspect(game: Drive, eigen: bool) -> void:
	var fleet := game.fleet
	var first := reference.is_empty()
	for slot in 11:
		var label := fleet.names[slot]
		var geometry := [fleet.footprint(slot),fleet.spec(slot),fleet.tread_points(slot)]
		for j in 5:
			var index := 5*slot+j
			geometry.append(fleet.mount(index))
			geometry.append(fleet.visual_mount(index,true))
			# Only render mounts may shift laterally.
			var visible := fleet.visual_mount(index)
			geometry.append(visible.z)
			if j==0:
				var lift := 0.0
				for hub in range(index+1,index+5):
					lift += (fleet.visual_mount(hub).y-fleet.visual_mount(hub,true).y)*0.25
				check(is_equal_approx(visible.y,fleet.visual_mount(index,true).y+lift),label+" Karosseriehöhe")
			var original := fleet.meshes[index]
			var part := fleet.part(index)
			var name := label+" Teil "+str(j)
			if eigen:
				check(part.mesh!=original,name+" eigenes Mesh")
				check(triangles(part.mesh)>triangles(original),name+" mehr Geometrie")
				detailed(part.mesh,name)
				if j>0:
					var box := part.mesh.get_aabb()
					check(is_zero_approx(fleet.visual_mount(index).y+box.position.y),name+" Bodenkontakt")
					if slot==6:
						check(box.size.is_equal_approx(fleet.visual_mesh(31).get_aabb().size),name+" vier gleiche Reifen")
						check(is_equal_approx(box.position.y,fleet.meshes[31].get_aabb().position.y),name+" vorderer Radius")
					else:
						var mate := index+1 if j%2 else index-1
						var other := fleet.meshes[mate].get_aabb()
						var source := original.get_aabb()
						var radius := maxf(-source.position.y,-other.position.y)
						check(is_equal_approx(-box.position.y,radius),name+" größerer Achsradius")
						check(box.size.is_equal_approx(fleet.visual_mesh(mate).get_aabb().size),name+" gleiche Radgröße je Achse")
						var half := source.size.x*.5
						if j<=2:
							half = minf(half,-source.position.y*.60-absf(source.get_center().x))
						check(box.size.x>=2*half-.00001,name+" Reifen nicht verschmälert")
				else:
					symmetry(fleet,slot,part.mesh)
					arches(fleet,slot,part.mesh)
					suspension(game,slot,part)
					var ghost := fleet.part(index,true)
					check(not ghost.has_meta("arch_hubs"),name+" Geist ohne Eigen-Federung")
					ghost.free()
				rendered.append(part.mesh)
			else:
				check(part.mesh==original,name+" Classic-Original")
				check(not part.has_meta("arch_hubs"),name+" Classic-Federung")
			part.free()
		if first:
			reference.append(geometry)
		else:
			check(geometry==reference[slot],label+" Fahrzeugdaten und Montagepunkte")
	var tandem_sizes := []
	for index in [43,44]:
		var pair := fleet.tandem(index)
		check(pair.get_child_count()==2,"Smoke Doppelachse")
		for tyre: MeshInstance3D in pair.get_children():
			if eigen:
				detailed(tyre.mesh,"Smoke Doppelachse")
				var size := tyre.mesh.get_aabb().size
				if index==43:
					tandem_sizes.append(size)
				else:
					check(size.is_equal_approx(tandem_sizes[tyre.get_index()]),"Smoke gleiche Radgröße je Hinterachse")
				check(triangles(tyre.mesh)>100,"Smoke Profil")
				check(is_equal_approx(tyre.mesh.get_aabb().position.y,fleet.meshes[index].get_aabb().position.y),"Smoke Bodenkontakt")
		pair.free()

# Exercise both actual pose writers. Use an arbitrary wheel angle rather
# than a full turn, which would let stationary rims pass unnoticed.
func rolling(game: Drive) -> void:
	var fleet := game.fleet
	for slot in 11:
		game.spawn(slot+3)
		var car := game.car
		car.transform = Transform3D.IDENTITY
		var rival := Drive.Competition.Field.vehicle(fleet,slot)
		game.add_child(rival)
		for j in 4:
			var mount := fleet.mount(slot*5+j+1)
			check(car.wheels[j].position.x==mount.x and car.wheels[j].position.z==mount.z,"Physische Radposition "+fleet.names[slot])
		var turn := Basis(Vector3.UP,0.31)
		for i in 2:
			car.wheels[i].basis = turn
			rival.get_child(i+1).set_meta("steering",turn)
		# Forward, standstill, reverse, then a teleport with no extra roll.
		for z: float in [0,-0.23,-0.23,0,50]:
			car.position.z = z
			game._model_pose(Transform3D.IDENTITY)
			game.camera.vehicle(rival,car.position)
			for i in 4:
				var steer := turn if i<2 else Basis.IDENTITY
				var distance := minf(0,z)*steer.z.z
				var label := fleet.names[slot]+" Rad "+str(i+1)
				var player := car.rims[i]
				var other := rival.get_child(i+1) as Node3D
				var axis := car.wheels[i].basis*player.basis
				check(axis.is_equal_approx(other.basis),label+" Spieler und Gegner")
				if slot==8 and i>=2:
					check(axis.is_equal_approx(Basis.IDENTITY),label+" fester Achsträger")
					for pair: Node3D in [player,other]:
						check(pair.get_child_count()==2,label+" beide Hinterräder")
						for tyre: MeshInstance3D in pair.get_children():
							var radius := -tyre.mesh.get_aabb().position.y
							check(tyre.basis.is_equal_approx(Basis(Vector3.RIGHT,distance/radius)),label+" Doppelachse")
				else:
					var radius := -(player as MeshInstance3D).mesh.get_aabb().position.y
					check(axis.is_equal_approx(steer*Basis(Vector3.RIGHT,distance/radius)),label+" Abrollwinkel")
		game.rear_locked = true
		car.position.z -= 0.25
		game._model_pose(Transform3D.IDENTITY)
		game.rear_locked = false
		for i in 4:
			var rim := car.rims[i]
			var tyre := rim if rim is MeshInstance3D else rim.get_child(0) as Node3D
			check(tyre.basis.is_equal_approx(Basis.IDENTITY)==(i>=2),fleet.names[slot]+" Handbremse")
		rival.free()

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

# The track renderer also uses UV2 for moving obstacles. Check the actual
# Bug with both shaders so windows and headlamps cannot become traffic trim.
func compare_bug(view: SubViewport, game: Drive) -> void:
	var lens := view.get_camera_3d()
	lens.position = Vector3(-3.2,2.1,-5.4)
	lens.look_at(Vector3.ZERO)
	lens.reset_physics_interpolation()
	var body := game.fleet.part(7*5)
	var track := body.material_override.duplicate() as ShaderMaterial
	track.set_shader_parameter("overview",true) # Isolate the finish from local lights.
	track.set_shader_parameter("night",false)
	view.add_child(body)
	body.material_override = track
	await process_frame
	await RenderingServer.frame_post_draw
	var race := view.get_texture().get_image()
	body.material_override = view.cars[7].material_override
	await process_frame
	await RenderingServer.frame_post_draw
	var menu := view.get_texture().get_image()
	body.free()
	var samples := 0
	var changed := 0
	for y in race.get_height():
		for x in race.get_width():
			var pixel := menu.get_pixel(x,y)
			if pixel.a<0.99:
				continue
			var delta := pixel-race.get_pixel(x,y)
			samples += 1
			if Vector3(delta.r,delta.g,delta.b).length()>0.05:
				changed += 1
	print("Bug | Vorschau und Rennen | abweichend ",changed," von ",samples)
	check(samples>1000 and changed<samples*0.01,"Bug gleiche Materialien in Menü und Rennen")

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
		await compare_bug(view,game)
	view.free()

func second_view(first: Drive.Fleet) -> void:
	var second := Drive.Fleet.new()
	check(second.load_file(),"Zweite Fahrzeugauswahl")
	second.share_details(first)
	check(second.detailed.is_empty(),"Classic übernimmt keine Eigen-Modelle")
	second.bind_lighting(first.lighting.duplicate())
	var original := second.meshes[0]
	second.meshes[0] = second.meshes[5]
	second.share_details(first)
	check(second.detailed.is_empty(),"Eigene Karosserie behält ihre Geometrie")
	second.meshes[0] = original
	second.offsets[1] += Vector3.RIGHT
	second.share_details(first)
	check(second.detailed.is_empty(),"Geänderte Radpositionen benötigen eigene Radkästen")
	second.offsets[1] = first.offsets[1]
	second.share_details(first)
	for i in rendered.size():
		check(second.visual_mesh(i)==rendered[i],"Duell teilt Karosserie und Räder "+str(i))
	check(second.rear_pairs[43][0].mesh==first.rear_pairs[43][0].mesh,"Geteilte Doppelachse")
	check(second.lighting!=first.lighting and second.handling!=first.handling,"Eigene Beleuchtung und Physik")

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
			second_view(game.fleet)
			rolling(game)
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
