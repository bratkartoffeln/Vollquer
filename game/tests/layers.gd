extends "res://tests/course.gd"
## Verify the imported table data, actor materials and a complete wave cycle.
const Drive = preload("../tracks/drive.gd")
const Level = preload("../tracks/level.gd")
const SpriteBatch = preload("../tracks/compositor.gd")
const COUNTS := [24,381,925,782,404,119,959]
const CYCLES := [4,8,16,56,1,4,1]
const POINTS := [Vector3(-36,-3,172),Vector3.ZERO,Vector3(-229,-38,76),Vector3(40,0,-162),
	Vector3(-142,2,-185),Vector3(-3,7,-141),Vector3(-51,-2,-189)]
var drive: Drive

func projection() -> void:
	# Captured 10-bit fixed-point widths and both Windows projection products.
	var samples := [
		[170996,164,Vector2(10937121,10937121)],
		[175943,425,Vector2(22514310,27022670)],
		[103009,550,Vector2(16478061,19774317)],
	]
	var camera := drive.camera
	var saved := camera.resolution
	for mode in samples.size():
		camera.resolution = mode
		var row: Array = samples[mode]
		var size := SpriteBatch.effect_size(camera,row[0]/1024.0)
		var product := size*(float(row[1])*1024.0/0.045)
		check(product.distance_to(row[2])<5,"Dampfprojektion im Modus %d" % mode)
		if mode==2:
			var pixels := product/(658.3*1024)
			check(absf(pixels.x-25)<1 and absf(pixels.y-29)<1,"Erste Wolke bei 800 × 600")
	camera.resolution = saved

func verify(index: int, layers: Level.Layers) -> void:
	check(layers.remap!=null and layers.remap.get_data().size()==65536,"Alle SHD-Indizes")
	var count := 0
	for ids in layers.groups.values():
		count += ids.size()
	check(count==COUNTS[index],"Schattierte Dreiecke %d" % index)
	check(layers.frames.get_height()==CYCLES[index],"Bildfolge %d" % index)
	check(layers.frame_at(CYCLES[index]*layers.ticks_per_frame/36.0)==0,"Wiederholung")
	if layers.remap:
		var table := layers.remap.get_data()
		check(table[213*256]==215 and table[213*256+255]==215,"Gelber Kern")
		for mask in [219,220,221]:
			check(table[256*mask]!=table[256*mask+251],"Durchscheinende Randstufe %d" % mask)
		if index==0:
			check(table[220*256+215]==117,"Rand über Gelb")
	if index==0:
		check(layers.colors.get_pixel(0,213).is_equal_approx(Color8(255,224,0)),"Feuer statt roter Systemfarbe")
		check(layers.colors.get_pixel(255,213).is_equal_approx(Color8(255,224,0)),"Deckender Feuerkern")
		check(layers.colors.get_pixel(0,220)!=layers.colors.get_pixel(255,220),"Durchscheinender Rand")
	if index==1:
		check(layers.ticks_per_frame==20,"USA-Intervall")
	if index==2:
		check(layers.ticks_per_frame==2 and layers.frame_at(1.0)==2,"18 Wasserbilder pro Sekunde")
		check(layers.colors.get_pixel(104,46).is_equal_approx(Color8(3,63,75)),"SHD über Blau")
		var tiles := layers.frames.get_data()
		var seen := {}
		for i in 16:
			var at := (16+6+layers.frames.get_width()*i)*2
			seen[tiles[at]+tiles[at+1]*16] = true
		check(seen.size()==16,"Alle Karibikbilder")

func picture(index: int) -> void:
	var level := drive.level
	var point: Vector3 = POINTS[index]
	if index==1:
		for actor in level.actors:
			if actor.kind==302:
				point = actor.position
				var mesh: Mesh = actor.get_child(0).mesh
				check(mesh.get_surface_count()==2 and mesh.surface_get_material(1)==level.shade
					and mesh.surface_get_array_index_len(1)==124*3 and mesh.surface_get_array_index_len(0)==6,
					"Tornado mit zwei Kontaktflächen und 124 schattierten Dreiecken")
	level.paint.set_shader_parameter("overview",true)
	drive.camera.position = point+Vector3(8,21,14)
	drive.camera.look_at(point)
	drive.camera.reset_physics_interpolation()
	var images := {}
	for i in 17 if index==2 else 1:
		level.clock = i*level.layers.ticks_per_frame/36.0
		level.update_layers()
		await process_frame
		RenderingServer.force_draw()
		var view := root.get_texture().get_image()
		if i==0:
			check(view.save_png(folder.path_join("lagen-%d.png" % index))==OK,"Bild")
		if index==2:
			var id := hash(view.get_data())
			if i==16:
				check(images.get(id,-1)==0,"Welle wieder am Anfang")
			images[id] = i
	if index==2:
		check(images.size()==16,"16 unterschiedliche Renderbilder, gesehen %d" % images.size())

func composite(index: int) -> void:
	# Two uniform test tiles use real remap rows. The front layer must see
	# the yellow rear layer, even though it was submitted first.
	var trails := drive.trails
	var material := trails.flashes
	var original: Texture2D = material.get_shader_parameter("indices")
	# Mark just the expected address. Pure magenta survives the renderer's
	# colour conversion even on devices that round dark values differently.
	var palette: Texture2D = material.get_shader_parameter("shades")
	var marked := drive.level.layers.colors.duplicate() as Image
	marked.set_pixel(215,220,Color.MAGENTA)
	material.set_shader_parameter("shades",ImageTexture.create_from_image(marked))
	var image := Image.create_empty(256,896,false,Image.FORMAT_R8)
	image.fill_rect(Rect2i(0,0,64,64),Color8(213,0,0))
	image.fill_rect(Rect2i(64,0,64,64),Color8(220,0,0))
	material.set_shader_parameter("indices",ImageTexture.create_from_image(image))
	var pool := trails.explosions
	var camera := drive.camera
	for depth: int in [10,12]:
		var center := camera.position-camera.basis.z*depth
		pool._sprite(0,trails.terrain.affine_inverse()*center,Vector3.ZERO,300,0,0,10)
	pool.sprites[0].rate = 1024
	pool.advance(1.0/36)
	await process_frame
	await process_frame
	RenderingServer.force_draw()
	var result := root.get_texture().get_image()
	var pixel := result.get_pixelv(result.get_size()/2)
	print(index," | SHD 220 über 215 ",pixel.to_html(false))
	check(pixel.to_html(false)=="ff00ff","Überlagerte Feuerbälle")
	pool.clear()
	material.set_shader_parameter("indices",original)
	material.set_shader_parameter("shades",palette)

func light_blend() -> void:
	var trails := drive.trails
	trails.set_process(false)
	var material := trails.flashes
	var camera := drive.camera
	camera.position = Vector3(0,2000,0)
	camera.rotation = Vector3.ZERO
	camera.reset_physics_interpolation()
	var scene := trails.composite
	await process_frame
	await process_frame
	var size := Vector2(root.get_texture().get_image().get_size())
	var scale := root.get_visible_rect().size/size
	var center := size*0.5
	var tiles := [56,57,58,62,66,67,68]
	var positions: Array[Vector2i] = []
	for i in tiles.size():
		positions.append(Vector2i(center)+Vector2i(34*(i-3),0))
	var images: Array[Image] = []
	# Capture the background, the Windows lookup, then the game setting.
	for step in 3:
		trails.batch.clear_surfaces()
		if step>0:
			material.set_shader_parameter("light_background",0.0 if step==1 else null)
			scene.begin(camera)
			for i in tiles.size():
				var p := camera.project_position(Vector2(positions[i])*scale,10)
				var width := camera.project_position((Vector2(positions[i])+Vector2.RIGHT*33)*scale,10).distance_to(p)
				scene.add(p,width,tiles[i])
			scene.draw(trails.batch,material)
		await process_frame
		await process_frame
		RenderingServer.force_draw()
		images.append(root.get_texture().get_image())
	for i in positions.size():
		var changes := 0
		var errors := 0
		var police := i in [2,3]
		for y in range(-7,7):
			for x in range(-7,7):
				var p := positions[i]+Vector2i(x,y)
				var behind := images[0].get_pixelv(p)
				var raw := images[1].get_pixelv(p)
				var pixel := images[2].get_pixelv(p)
				if raw!=pixel:
					changes += 1
				if police:
					continue
				var expected := raw.lerp(behind,0.18)
				# Near black the captured raw channel can already be clipped.
				for channel in 3:
					var tolerance := 0.035 if raw[channel]==0 else 0.015
					if absf(pixel[channel]-expected[channel])>tolerance:
						errors += 1
		var center_pixel := positions[i]
		check(images[1].get_pixelv(center_pixel)!=images[0].get_pixelv(center_pixel),"Lichtkern "+str(i))
		check(errors==0 and (changes==0 if police else changes>20),"Lichtmischung "+str(i))
	trails.batch.clear_surfaces()
	trails.set_process(true)

func mixed(index: int) -> void:
	var trails := drive.trails
	trails.set_process(false)
	var material := trails.flashes
	var original: Texture2D = material.get_shader_parameter("indices")
	var sparks: Texture2D = material.get_shader_parameter("sparks")
	var image := Image.create_empty(256,896,false,Image.FORMAT_R8)
	image.fill_rect(Rect2i(0,0,64,64),Color8(213,0,0))
	image.fill_rect(Rect2i(0,512,64,64),Color8(46,0,0))
	image.fill_rect(Rect2i(0,768,64,64),Color8(43,0,0))
	var lights := Image.create_empty(256,256,false,Image.FORMAT_R8)
	lights.fill_rect(Rect2i(0,0,42,42),Color8(70,0,0))
	lights.fill_rect(Rect2i(0,148,33,33),Color8(31,0,0))
	material.set_shader_parameter("indices",ImageTexture.create_from_image(image))
	material.set_shader_parameter("sparks",ImageTexture.create_from_image(lights))
	var camera := drive.camera
	camera.position = Vector3(0,2000,0)
	camera.rotation = Vector3.ZERO
	camera.reset_physics_interpolation()
	var scene := trails.composite
	var remap := drive.level.layers.remap.get_data()
	var palette: Texture2D = material.get_shader_parameter("shades")
	# Mark the two target addresses so display-space rounding of low RGB
	# values cannot hide an incorrect index or cause device-specific failures.
	var marked := Image.create_empty(256,256,false,Image.FORMAT_RGB8)
	var base := remap[213*256]
	marked.set_pixel(base,70,Color.CYAN)
	for m in [70,31,46]:
		base = remap[m*256+base]
	marked.set_pixel(base,43,Color.MAGENTA)
	material.set_shader_parameter("shades",ImageTexture.create_from_image(marked))
	# Different order of submission, five real SHD lookups and enough
	# empty masks to cross both a reference group and a data texture row.
	for blocked in [false,true]:
		var wall := MeshInstance3D.new()
		wall.mesh = BoxMesh.new()
		wall.scale = Vector3(6,6,0.1)
		wall.position = camera.position+Vector3.FORWARD*5
		wall.visible = blocked
		drive.add_child(wall)
		trails.batch.clear_surfaces()
		scene.begin(camera)
		for tile: int in [48,0,32,58,56]:
			var depth := 12-[0,58,56,32,48].find(tile)
			scene.add(camera.position+Vector3.FORWARD*depth,4,tile,tile in [48,32,56])
		for j in 128:
			scene.add(camera.position+Vector3.FORWARD*10,1,1)
		scene.add(camera.position+Vector3.BACK,1,1)
		scene.add(camera.position+Vector3.RIGHT*100+Vector3.FORWARD*10,1,1)
		scene.draw(trails.batch,material)
		check(scene.layers.size()==133 and scene.references>133,"Sichtbare Ebenen und Zellen")
		await process_frame
		await process_frame
		RenderingServer.force_draw()
		var result := root.get_texture().get_image()
		var expected := Color.CYAN if blocked else Color.MAGENTA
		var bad := 0
		for y in range(-32,32):
			for x in range(-32,32):
				var color := result.get_pixelv(result.get_size()/2+Vector2i(x,y))
				if color.to_html(false)!=expected.to_html(false):
					bad += 1
		print(index," | Mischtest mit Wand ",blocked," Abweichungen ",bad," von 4096 ",expected.to_html(false)," ",result.get_pixelv(result.get_size()/2).to_html(false))
		check(bad==0,"Feuer, Licht, Stern und zwei Rauchmasken")
		wall.free()
	trails.batch.clear_surfaces()
	material.set_shader_parameter("indices",original)
	material.set_shader_parameter("sparks",sparks)
	material.set_shader_parameter("shades",palette)
	trails.set_process(true)

func _island_shore(arrays: Array, mirror: bool) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var solid: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	# Count neighbours on the visible edges by the fish hut. A second
	# surface deep below the sea also fills some of these gaps in Classic.
	var inlet := Vector3(-142.2,-39.417,139.86)
	var opposite := Vector3(-143.685,-39.417,176.31)
	var water := Vector2i.ZERO
	var edges := {}
	var depth := {}
	for i in range(0,solid.size(),3):
		var sea := colors[solid[i]].a>0.95 and colors[solid[i]].a<0.98
		for j in 3:
			var a := points[solid[i+j]]
			var b := points[solid[i+(j+1)%3]]
			if sea:
				var value := colors[solid[i+j]].b
				if depth.has(a) and absf(depth[a]-value)>0.01:
					check(false,"Tiefensprung im Wasser bei "+str(a))
				depth[a] = value
			if minf(a.y,b.y)>=-39.51 and maxf(a.y,b.y)<=-39.35 and a!=b:
				var edge := [a,b] if a<b else [b,a]
				edges[edge] = edges.get(edge,Vector2i.ZERO)+(Vector2i.DOWN if sea else Vector2i.RIGHT)
			a.x = -absf(a.x)
			if not sea or (not a.is_equal_approx(inlet) and not a.is_equal_approx(opposite)):
				continue
			for k in [1,2]:
				var tip := points[solid[i+(j+k)%3]]
				tip.x = -absf(tip.x)
				if a.is_equal_approx(inlet) and tip.is_equal_approx(Vector3(-134.01,-45.633,132.66)):
					water.x += 1
				if a.is_equal_approx(opposite) and tip.is_equal_approx(Vector3(-140.625,-45.633,201.06)):
					water.y += 1
	check(water==Vector2i(2,2),"Wasser beiderseits der Fischhütte geschlossen, Spiegel "+str(mirror))
	# The rear cliff, courtyard and missing sea tiles share the shoreline
	# mesh with the small decorative rocks.
	var shore := drive.level.get_node("Terrain/IslandShore") as MeshInstance3D
	var extra := shore.mesh.surface_get_arrays(0)
	var xyz: PackedVector3Array = extra[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = extra[Mesh.ARRAY_INDEX]
	var tint: PackedColorArray = extra[Mesh.ARRAY_COLOR]
	var closed := 0
	for i in range(0,ids.size(),3):
		var alpha := tint[ids[i]].a
		if absf(alpha-0.84)>0.01 and absf(alpha-0.96)>0.01:
			continue
		for j in 3:
			var a := xyz[ids[i+j]]
			var b := xyz[ids[i+(j+1)%3]]
			var edge := [a,b] if a<b else [b,a]
			if edges.has(edge):
				edges[edge] += Vector2i.DOWN if alpha>0.9 else Vector2i.RIGHT
				closed += 1
	check(closed>=13,"Westklippe und offene See geschlossen, Spiegel "+str(mirror))
	var coast := 0
	var hut := 0
	for edge: Array in edges:
		var pair: Vector2i = edges[edge]
		if pair.y!=1:
			continue
		var point: Vector3 = (edge[0]+edge[1])*0.5
		check(pair.x>0,"Offene Küstenkante "+str(edge))
		coast += 1
		point.x = -absf(point.x)
		if point.distance_to(inlet)<7 and point.z<inlet.z:
			hut += 1
	check(coast>1200,"Durchgehend unterteilte Inselufer, Spiegel "+str(mirror))
	check(hut>=5,"Gemeinsame Sand- und Wasserkurve an der Fischhütte, Spiegel "+str(mirror))

func boards(index: int, mirror: bool) -> void:
	var model: MeshInstance3D
	for child in drive.level.get_children():
		if child is MeshInstance3D and child.mesh and child.mesh.get_surface_count()==2:
			model = child
			break
	check(model!=null,"Gelände")
	if not model:
		return
	var backdrop := model.get_node_or_null("DistantTerrain") as MeshInstance3D
	check(backdrop!=null,"Geländeabschluss "+Level.FILES[index])
	if backdrop:
		var tile: Vector2i = Level.Layers.DISTANT_TILES[index]
		var material := backdrop.material_override as ShaderMaterial
		var grid := backdrop.mesh.surface_get_arrays(0)
		var points: PackedVector3Array = grid[Mesh.ARRAY_VERTEX]
		var coords: PackedVector2Array = grid[Mesh.ARRAY_TEX_UV]
		var atlas := material.get_shader_parameter("atlas") as Texture2D
		check(backdrop.mesh is ArrayMesh and backdrop.get_child_count()==0 and material==drive.level.paint,
			"Geländeabschluss ohne Kollision")
		check(points.size()>4 and points.size()<=45*45 and backdrop.get_aabb().size.y>0,
			"Begrenztes Höhenraster")
		var cell := atlas.get_image()
		if cell.is_compressed():
			cell.decompress()
		check(cell.get_region(Rect2i(tile*64,Vector2i(64,64))).detect_alpha()==Image.ALPHA_NONE,"Deckende Geländekachel")
		for uv in coords:
			check(Vector2i(uv*Vector2(atlas.get_size())/64)==tile,"UV im Gelände")
		if index==0:
			check(tile==Vector2i(11,13),"Gras am kanadischen Bahnübergang")
	var arrays := model.mesh.surface_get_arrays(0)
	var sides: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var texture_uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var solid: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var seams: int = model.get_meta("seams",0)
	var terrain_end := 3*(drive.level.layers.faces+seams)
	var scale := Vector2(drive.level.layers.masks.get_size())/64
	var count := 0
	var marked := {}
	var planes: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var faces := {}
	# Count original sign pairs once. Subdivision copies some black
	# masks and also uses UV2.x above 2.1 to identify road surfaces.
	for j in range(0,terrain_end,3):
		if sides[j]==Level.Layers.SOLID_BLACK:
			var tile := Vector2i((texture_uv[j]+texture_uv[j+1]+texture_uv[j+2])*scale/3)
			marked[tile] = marked.get(tile,0)+1
			check(sides[j+1]==sides[j] and sides[j+2]==sides[j],"Komplettes schwarzes Dreieck")
		else:
			for k in 3:
				if sides[j+k]!=Vector2.ZERO and sides[j+k].x<2.1:
					check(sides[j+k].is_normalized(),"Normale der Schildseite")
					count += 1
					var face := Vector3(sides[j+k].x,sides[j+k].y,planes[j+k])
					faces[face] = faces.get(face,0)+1
	for face: Vector3 in faces:
		check(faces[face]%6==0 and faces.get(-face,0)==faces[face],
				"Gemeinsame Ebene für beide Schildseiten "+Level.FILES[index])
	check(count==12*[9,22,21,1,8,16,61][index],"Alle Schildpaare "+Level.FILES[index])
	var expected := {}
	if index==5:
		expected = {Vector2i(2,14):16,Vector2i(2,12):12}
	elif index==6:
		expected = {Vector2i(4,0):10,Vector2i(12,13):7,Vector2i(15,5):4}
	check(marked==expected,"Deckende schwarze Flächen %s" % [marked])
	print(Level.FILES[index]," | Spiegel ",mirror," | Tafeln ",count/12," | Nähte ",seams)
	var land: int = [236,166,275,152,146,130,216][index]
	# Eigen appends the subdivided cloth after the ocean triangles.
	var extra := 0
	if index==2 and drive.level.paint.get_shader_parameter("island_wind")==true:
		const STEPS := preload("../tracks/island_wind.gd").STEPS
		extra = 14*(STEPS+1)*(STEPS+2)
	# RoadCurves appends one vertex per index after the cloth. Account
	# for every new vertex, including the island cliffs and sand banks.
	var first := terrain_end+extra
	var next := first
	if drive.level.rounded_roads:
		for k in solid:
			if k>=first:
				check(k==next,"Lückenlose Unterteilung "+Level.FILES[index])
				next += 1
	check(sides.size()==next,"Anzahl Gelände- und Fahnenpunkte")
	if index==1:
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var prints := {}
		for j in range(0,terrain_end,3):
			var tile := Vector2i(texture_uv[j]*scale)
			if tile not in [Vector2i(4,8),Vector2i(14,7),Vector2i(15,7),Vector2i(2,9)]:
				continue
			if points[j]==points[j+1]:
				continue
			prints[tile] = prints.get(tile,0)+1
			check(sides[j].is_normalized(),"Gold Rush Schildseite "+str(tile))
			var right := Vector3(sides[j].y,0,-sides[j].x)
			for k in 3:
				var a := j+k
				var b := j+(k+1)%3
				if texture_uv[a].y==texture_uv[b].y:
					var edge := model.transform.basis*(points[b]-points[a])
					check(edge.dot(right)*(texture_uv[b].x-texture_uv[a].x)>0,"Gold Rush lesbar "+str(j))
		check(prints=={Vector2i(4,8):14,Vector2i(14,7):4,Vector2i(15,7):4,Vector2i(2,9):4},"Gold Rush Motive")
	if index==2:
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if drive.level.rounded_roads:
			_island_shore(arrays,mirror)
		# FISH uses the same cutout on both faces. U must increase to
		# the viewer's right on both sides, including the mirrored route.
		var fish_faces := 0
		for j in range(0,terrain_end,3):
			if Vector2i(texture_uv[j]*scale)!=Vector2i(12,0):
				continue
			fish_faces += 1
			var right := Vector3(sides[j].y,0,-sides[j].x)
			for k in 3:
				var a := j+k
				var b := j+(k+1)%3
				if texture_uv[a].y==texture_uv[b].y:
					var edge := model.transform.basis*(points[b]-points[a])
					check(edge.dot(right)*(texture_uv[b].x-texture_uv[a].x)>0,"FISH lesbar")
		check(fish_faces==4,"Zwei vollständige FISH-Seiten")
		# The roof apex and cliff corners need a closed fan, including the join
		# to the long bottom edge of the parapet.
		for tip: Vector3 in [Vector3(192.96,-24.675,-5.67),Vector3(219.87,-26.481,-11.88),
				Vector3(223.29,-27.342,-21.51),Vector3(208.44,-29.274,-41.175),
				Vector3(202.905,-17.619,-21.825)]:
			if mirror and not Level.native():
				tip.x *= -1
			var neighbors := {}
			# Test only the rendered fan. The original, coarser triangle
			# vertices are retained in the buffer for contact queries.
			for j in solid.size():
				if not points[solid[j]].is_equal_approx(tip):
					continue
				for step in [1,2]:
					var other := points[solid[j-j%3+(j+step)%3]]
					neighbors[other] = neighbors.get(other,0)+1
			check(neighbors.size()>=3 and neighbors.values().all(func(n): return n==2),
					"Geschlossene Inselnaht %s, Spiegel %s" % [tip,mirror])
		# The Long Way / Short Way gantry has two different diagonals
		# per panel, three top heights and a leaning outside edge.
		var approach := Vector2(-0.89 if mirror else 0.89,-0.46).normalized()
		for j in [2910,2911,2912,2913,2930,2931,2932,2933]:
			var facing := approach if j<2930 else -approach
			for corner in 3:
				check(sides[j*3+corner].dot(facing)>0.99,"Beach Wegweiser %d, Spiegel %s" % [j,mirror])
		var ocean_start := 3*(drive.level.layers.faces+land)
		check(seams-land>=1000 and seams-land<=2500,"Begrenzte Erweiterung der Wasserfläche")
		var probes := [Vector2(287.744,17.028),Vector2(152.62,44.678)]
		var hits := [0,0]
		for j in range(ocean_start,terrain_end,3):
			var area := (points[j+1]-points[j]).cross(points[j+2]-points[j])
			check(absf(area.y)>=0.00002,"Wasserfläche mit Inhalt")
			for probe in probes.size():
				if Geometry2D.point_is_inside_triangle(probes[probe],Vector2(points[j].x,points[j].z),
						Vector2(points[j+1].x,points[j+1].z),Vector2(points[j+2].x,points[j+2].z)):
					hits[probe] += 1
			for k in 3:
				check(is_equal_approx(points[j+k].y,-45.633) and Rect2i(8,5,4,2).has_point(
					Vector2i(texture_uv[j+k]*scale)),"Offenes Meer auf Meereshöhe")
		check(hits==[1,1],"Wasser an den beiden Nahtstellen %s" % [hits])
	else:
		check(seams==land,"Geschlossene Geländenähte")
	check(count%12==0,"Vollständige Schildseiten")
	if index==1:
		var overlay := model.mesh.surface_get_arrays(1)
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var size := Vector2(drive.level.layers.masks.get_size())
		var timber := Rect2(0,640,64,64)
		var beams := 0
		for j in arrays[Mesh.ARRAY_INDEX]:
			if timber.has_point(uv[j]*size):
				beams += 1
		check(beams==44*3,"Holzbalken mit Farbtextur")
		for j in overlay[Mesh.ARRAY_INDEX]:
			check(not timber.has_point(uv[j]*size),"Keine Lichtmaske auf Holz")
	if index!=4:
		return
	# Two differently triangulated faces at Austrian gate 50.
	var x := -1 if mirror else 1
	var center := Vector3(123.165*x,-11.865,-90.1125)
	var normal := Vector3(3.195*x,0,1.17).normalized()
	var recto := 0
	var verso := 0
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in sides.size():
		if (model.transform*vertices[i]).distance_to(center)>2.17:
			continue
		var dot := sides[i].dot(Vector2(normal.x,normal.z))
		if dot>0.99:
			recto += 1
		elif dot< -0.99:
			verso += 1
	check(recto==6 and verso==6,"Schild 50 mit zwei Seiten %s" % [Vector2i(recto,verso)])
	if not folder.is_empty():
		drive.level.paint.set_shader_parameter("overview",true)
		drive.level.paint.set_shader_parameter("elevation",Vector2(0.045/0.021,center.y*(1-0.045/0.021)))
		drive.level.update_layers()
		drive.camera.position = center+normal*10+Vector3.UP*2
		drive.camera.look_at(center)
		drive.camera.reset_physics_interpolation()
		await process_frame
		capture("schild-%d" % int(mirror))

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var eigen := args.has("--eigen")
	args.erase("--eigen")
	if args.size():
		folder = args[0]
	drive = Drive.new()
	if eigen:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant","eigen")
		cfg.save("user://layers-test-start.cfg")
		drive.race.save_path = "user://layers-test.cfg"
	root.add_child(drive)
	if eigen:
		check(drive.variants.active=="eigen","Eigen aktiv")
	drive.set_physics_process(false)
	drive.set_process(false)
	drive.hud.hide()
	projection()
	for mirror in [false,true]:
		for i in 7:
			check(drive.choose(i,mirror),"Strecke")
			drive.car.hide()
			var level := drive.level
			var layers := level.layers
			if not Level.native() and DisplayServer.get_name()=="headless":
				layers = Level.Layers.new()
				check(layers.read(Level.path(i).get_basename()+".vqs"),"Tabellen")
			else:
				check(level.shade!=null,"Material %d" % i)
				await boards(i,mirror)
				if i==2:
					var craft := 0
					for actor in level.actors:
						if actor.kind!=300:
							continue
						var model := actor.get_child(0) as MeshInstance3D
						var mesh := model.mesh
						if eigen:
							check(mesh.get_surface_count()==1 and mesh.surface_get_array_index_len(0)>60*3,
								"Massiver Lüfter ersetzt die Schattierungsflächen")
							check(actor.triangles.size()==74*3,"Hovercraft-Kontaktgeometrie trotz neuem Lüfter")
						else:
							check(mesh.surface_get_array_index_len(0)==60*3 and mesh.surface_get_array_index_len(1)==20*3,
								"Geschlossene Luftschürze und getrennte Schattierung")
							check(mesh.surface_get_array_len(0)==74*3 and model.get_instance_shader_parameter("opaque_skirt")==true,
								"Hovercraft mit ursprünglicher Kontaktgeometrie")
						craft += 1
					check(craft==4,"Vier Hovercrafts")
				var fire := drive.trails.flashes
				check(fire!=null and fire.get_shader_parameter("shades")==level.shade.get_shader_parameter("shades"),"Effekttabelle %d" % i)
			if not layers:
				continue
			verify(i,layers)
			if not folder.is_empty() and not mirror:
				await picture(i)
				await composite(i)
				await mixed(i)
				if i in [0,3]:
					await light_blend()
	if drive.fx and drive.fleet.physical:
		drive.spawn(3)
		check(not drive.classic_cutaway,"Klassik ohne Sichtfenster")
		for enabled in [true,false]:
			drive.classic_cutaway = enabled
			drive._process(0.01)
			check(drive.level.paint.get_shader_parameter("cutaway")==enabled,"Sichtfenster im Gelände")
			check(drive.level.shade.get_shader_parameter("cutaway")==null,"Effekte ohne Ausschnitt")
	drive.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(300)
	print("Schattierung | Fehler ",failures)
	quit(1 if failures else 0)
