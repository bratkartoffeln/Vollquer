extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Level = preload("../tracks/level.gd")
const Grid = preload("../tracks/surface_grid.gd")
const Curves = preload("../tracks/road_curves.gd")

func _subcells() -> void:
	# Both span directions, shared edges, a zero-height lip and tied
	# surfaces. Only the first two cells of the imported grid own them.
	var coarse := Grid.new()
	coarse.strips = PackedInt32Array([
		64,0,-32768,65536,512,1,10,0,0,0,0,0,0,
		64,0,-32768,65536,512,1,10,0,0,0,0,0,1,
		64,0,-32768,65536,512,1,10,0,0,0,0,0,1,
		512,511,65537,-32768,-511,1,30,0,0,0,0,0,1])
	coarse.entries = PackedInt32Array([0,2,1,3,0,2,1,3])
	coarse.offsets.resize(Grid.CELLS+1)
	coarse.offsets.fill(coarse.entries.size())
	coarse.offsets[0] = 0
	coarse.offsets[1] = 4
	var builder := preload("../tracks/curve_grid.gd").new()
	builder.refined.strips = coarse.strips
	builder._index(coarse,PackedInt32Array([0,1,2,3]))
	var fine := builder.refined
	for z in [0,1,63,64,65,127,128,255,256,447,448,510,511,512]:
		for x in [0,1,63,64,65,127,128,255,256,447,448,511,512,513,575,576,767,768]:
			for y in [10,30]:
				for support in [false,true]:
					check(fine.select(x,y,z,support)==coarse.select(x,y,z,support),
							"Unterzelle %d/%d/%d Kontakt %s" % [x,y,z,support])

func _forest(level: Level) -> Dictionary:
	var crowns := {}
	var roots := 0
	var phases := {}
	for stand in level.get_node("CanadaForest").get_children():
		var data: Array = stand.mesh.surface_get_arrays(0)
		var weights: PackedColorArray = data[Mesh.ARRAY_COLOR]
		var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		for i in tags.size():
			if tags[i].y>=0:
				continue
			if weights[i].a==0.0:
				roots += 1
			elif uv[i]==Vector2.RIGHT:
				crowns[points[i]] = Vector2(tags[i].y,weights[i].a)
				phases[tags[i].y] = true
	check(roots==94*14,"Zwei feste Siebenerringe pro Stamm")
	check(crowns.size()>=94*6 and phases.size()>90,"Bewegliche Astkränze mit individuellen Windphasen")
	return crowns

func _island(level: Level, label: String) -> Dictionary:
	var mesh := (level.get_node("Terrain") as MeshInstance3D).mesh
	var arrays := mesh.surface_get_arrays(0)
	var solid: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var cliffs := 0
	for i in range(0,solid.size(),3):
		var k := solid[i]
		if preload("../tracks/island_wind.gd").tile(uv[k]) in [83,97,98,99]:
			check(false,label+" doppelte Palmen")
			break
		cliffs += int(colors[k].a>0.76 and colors[k].a<0.85)
	check(cliffs>5000,label+" unterteilte Klippen")
	var overlay := mesh.surface_get_arrays(1)
	var film := 0
	for k in overlay[Mesh.ARRAY_INDEX]:
		var st := uv[k]
		film += int(Vector2i(Vector2(fposmod(st.x,1.0),st.y)*16)==Vector2i(6,1))
	check(film==0 and not overlay[Mesh.ARRAY_INDEX].is_empty(),label+" nur alte Wellen entfernt")
	var crowns := {}
	var tips := 0
	var grass := 0
	for path in ["IslandPalms","Terrain/IslandTown","Terrain/IslandProps"]:
		var group := level.get_node(path)
		check(group.get_child_count()>1,label+" räumliche Gruppen "+path)
		for part: MeshInstance3D in group.get_children():
			check(part.material_override==level.paint,label+" gemeinsame Beleuchtung")
			var data := part.mesh.surface_get_arrays(0)
			var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
			var weights: PackedColorArray = data[Mesh.ARRAY_COLOR]
			var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
			var st: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
			for j in tags.size():
				if tags[j].x!=3 or ((tags[j].y<=0)!=(path=="IslandPalms")):
					check(false,label+" Material "+path)
					break
				if tags[j].y==0:
					grass += 1
				elif tags[j].y<0:
					if st[j]==Vector2.RIGHT:
						crowns[points[j]] = tags[j].y
					elif st[j]==Vector2(2,0) and weights[j].a>0.99:
						tips += 1
	check(crowns.size()==42 and tips==42*13,label+" Palmwedel im Wind")
	check(grass>0,label+" Bewuchs an der Strandpromenade")
	return crowns

func _ruins(level: Level, label: String) -> Vector2i:
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var solid: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var relief := Vector2i.ZERO
	var falls := Vector2i.ZERO
	for i in range(0,solid.size(),3):
		var k := solid[i]
		var tile := floori(16*uv[k].x)+16*floori(16*uv[k].y)
		if tile in [168,184]:
			check(colors[k].a>0.99,label+" keine Felsstruktur im Wasserfall")
			falls[int(tile==184)] += 1
		elif colors[k].a<0.75:
			relief[int(colors[k].a>0.25)] += 1
	# Both sheets have twenty source triangles. Existing road bends and
	# seam repairs contribute another six and two triangles respectively.
	check(falls==Vector2i(26,22),label+" unveränderte obere und untere Wasserfälle")
	check(relief.x>15000 and relief.y>10000,label+" feinere Regenwaldfelsen und Hänge")
	var bank := terrain.get_node("RuinsShore") as MeshInstance3D
	var bounds := bank.get_aabb()
	check(bank.material_override==level.paint and bounds.position.y< -46.389 and bounds.end.y> -46.389 \
			and bounds.end.y< -45.0,label+" Steine am Wasserspiegel unterhalb der Strecke")
	return relief

func _alps(level: Level, label: String) -> Vector2i:
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var solid: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var firs := level.has_node("AlpineForest")
	var relief := Vector2i.ZERO
	for i in range(0,solid.size(),3):
		var k := solid[i]
		var tile := floori(16*uv[k].x)+16*floori(16*uv[k].y)
		if firs and tile in [129,130,131,144,145,146]:
			check(false,label+" alte Baumflächen im Tannenwald")
			break
		if tile in [161,176,197,198,199,236]:
			check(colors[k].a>0.99,label+" Dächer, Tunnel und Brüstungen ohne Felsrelief")
		elif colors[k].a<0.75:
			relief[int(colors[k].a>0.25)] += 1
	check(relief.x>20000 and relief.y>22000,label+" feinere Felswände und Schneefelder")
	return relief

func _cape(level: Level, label: String) -> Vector3i:
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var solid: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var relief := Vector3i.ZERO
	var falls := Vector3i.ZERO
	var glacier := 0
	var basalt := 0
	check(solid.has(213) and not solid.has(384),label+" Holzgiebel ohne doppelte Rasenfläche")
	for k in [375,378]:
		check(Vector2i(uv[k]*Vector2(16,20))==Vector2i(6,6),label+" Blech an der Containerrückseite")
	for i in range(0,solid.size(),3):
		var k := solid[i]
		var tile := floori(16*uv[k].x)+16*floori(20*uv[k].y)
		var kind := roundi(colors[k].a*4)
		if kind<3:
			relief[kind] += 1
		if tile in [79,107,123]:
			falls[[79,107,123].find(tile)] += 1
		if tile in [79,107,123,106,111,114,115,130,200,201]:
			check(kind==4,label+" Wasser, Krater und Straßenränder ohne Relief")
		# The two transition tiles on the seventeenth row would be lost
		# with the usual 16x16 UV scale.
		if tile in [256,257] and kind==1:
			glacier += 1
		if tile in [70,71,84,85,226] and kind==0:
			basalt += 1
	check(relief.x>20000 and relief.y>7000 and relief.z>12000,label+" Basalt, Schnee und Gras")
	check(glacier>20 and basalt>1500,label+" Gletscherränder und Vulkanflanken")
	check(falls==Vector3i(10,6,6),label+" Wasserfälle")
	var shore := terrain.get_node("VolcanicShore") as MeshInstance3D
	var bounds := shore.get_aabb()
	check(shore.material_override==level.paint and bounds.position.y< -29.2 and bounds.end.y> -29.2 \
			and bounds.end.y< -27.0,label+" Basalt am Meeresspiegel")
	# Counts from the rounded road before the volcanic scenery pass.
	check(level.road.size()==13017 and level.surface_grid.strips.size()==469586,label+" unveränderte Fahrkontakte")
	return relief

func _gold_rocks(level: Level, label: String) -> void:
	var rocks := level.get_node("Terrain/GoldRocks") as MeshInstance3D
	var arrays := rocks.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = rocks.global_transform*arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var visible := {}
	for i in range(0,indices.size(),3):
		var tri := [vertices[indices[i]],vertices[indices[i+1]],vertices[indices[i+2]]]
		visible[tri] = true
	check(visible.size()==2*18*64,label+" beide Felsen unterteilt")
	var shape := level.get_node("Flight_90").get_child(0) as CollisionShape3D
	var faces: PackedVector3Array = shape.global_transform*shape.shape.get_faces()
	for i in range(0,faces.size(),3):
		visible.erase([faces[i],faces[i+1],faces[i+2]])
	check(visible.is_empty(),label+" Felsform und Flugkollision stimmen überein")
	var count := Vector2i.ZERO
	for actor in level.actors:
		if actor.kind not in [152,303]:
			continue
		var model := actor.get_child(0) as MeshInstance3D
		check(model.mesh.surface_get_array_index_len(0)>=160*3,label+" abgerundeter Stein")
		check(model.mesh.get_aabb().size.distance_to(actor.bounds.size)<0.001,label+" ursprüngliche Steingröße")
		if actor.kind==152:
			check(actor.rock_vertices.size()==22,label+" reduzierte Auflagepunkte")
			count.x += 1
		else:
			count.y += 1
	check(count==Vector2i(11,2),label+" lose Steine und rollende Felsen")

func _gold_rush(level: Level, label: String) -> Array:
	_gold_rocks(level,label)
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var solid: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var cliffs := 0
	var sand := 0
	for i in range(0,solid.size(),3):
		var k := solid[i]
		if floori(16*uv[k].x)+16*floori(16*uv[k].y) in [97,103]:
			check(false,label+" alte Pflanzenflächen noch sichtbar")
			break
		cliffs += int(colors[k].a<0.25)
		sand += int(colors[k].a>0.25 and colors[k].a<0.75)
	check(cliffs>12000 and sand>1500,label+" unterteilte Fels- und Sandflächen")
	var phases := {}
	var bases := 0
	var tips := 0
	for path in ["GoldVegetation","Terrain/GoldProps","Terrain/GoldTown"]:
		var group := level.get_node(path)
		check(group.get_child_count()>1,label+" räumliche Gruppen "+path)
		for part: MeshInstance3D in group.get_children():
			check(part.material_override==level.paint,label+" gemeinsame Beleuchtung")
			var data := part.mesh.surface_get_arrays(0)
			var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
			var weights: PackedColorArray = data[Mesh.ARRAY_COLOR]
			for j in tags.size():
				if tags[j].x!=3 or ((tags[j].y<0)!=(path=="GoldVegetation")):
					check(false,label+" Material "+path)
					break
				if tags[j].y<0:
					phases[tags[j].y] = true
					bases += int(weights[j].a==0.0)
					tips += int(weights[j].a>0.0)
	check(phases.size()>100 and bases>100 and tips>100,label+" feste Wurzeln und individuelle Windphasen")
	var rolling := 0
	for actor in level.actors:
		if actor.kind==153:
			rolling += 1
			var model := actor.get_child(0) as MeshInstance3D
			check(model.mesh.surface_get_array_index_len(0)>0 and model.material_override==level.paint,
					label+" Steppenläufer am beweglichen Hindernis")
	check(rolling==6,label+" sechs Steppenläufer")
	print(label," | Fels ",cliffs," Sand ",sand," Wind ",phases.size())
	return [cliffs,sand,phases,bases,tips]

func _relief_layouts() -> void:
	var relief := Curves.Relief.new()
	for mask in 8:
		var layout := relief._layout(mask,Curves.STEPS)
		var rim: int = layout[1]
		var indices: PackedInt32Array = layout[2]
		var weights: PackedVector3Array = layout[3]
		var edges := {}
		var area := 0.0
		for i in range(0,indices.size(),3):
			var cross := (weights[i+1]-weights[i]).cross(weights[i+2]-weights[i])
			check(cross.x>0.0001,"Orientierung im Hang "+str(mask))
			area += cross.x
			for j in 3:
				var a := indices[i+j]
				var b := indices[i+(j+1)%3]
				var key := Vector2i(mini(a,b),maxi(a,b))
				edges[key] = edges.get(key,0)+1
		check(is_equal_approx(area,1.0),"Vollständige Hangfläche "+str(mask))
		for j in rim:
			var k := (j+1)%rim
			var key := Vector2i(mini(j,k),maxi(j,k))
			check(edges.get(key,0)==1,"Gemeinsame Hangkante "+str(mask))
			edges.erase(key)
		for count in edges.values():
			check(count==2,"Geschlossene Innenkante "+str(mask))

func _lighthouse(rails: PackedVector3Array, label: String) -> void:
	# Follow the outer wall downhill from the red bridge. A straightened
	# span still has six segments, but turns sharply at the next joint.
	var downhill := {}
	for i in range(0,rails.size(),2):
		var a := rails[i]
		var b := rails[i+1]
		downhill[a if a.y>b.y else b] = b if a.y>b.y else a
	var p := Vector3.INF
	for a: Vector3 in downhill:
		if Vector3(absf(a.x),a.y,a.z).is_equal_approx(Vector3(181.755,-23.709,-20.97)):
			p = a
			break
	var previous := Vector3.ZERO
	for step in 7*Curves.STEPS:
		if not downhill.has(p):
			check(false,label+" unterbrochene Außenmauer am Leuchtturm")
			return
		var next: Vector3 = downhill[p]
		var direction := Curves._flat(next-p)
		if step>0:
			check(previous.angle_to(direction)<deg_to_rad(12),label+" Knick am Leuchtturm "+str(p))
		previous = direction
		p = next
	check(Vector3(absf(p.x),p.y,p.z).is_equal_approx(Vector3(201.6,-29.253,-42.435)),
			label+" Außenmauer bis zur Unterführung")

func _collision(level: Level, label: String) -> void:
	var faces := PackedVector3Array()
	var sectors := PackedInt32Array()
	var rails := PackedVector3Array()
	for body in level.get_children():
		if not body is StaticBody3D:
			continue
		var shape := body.get_child(0) as CollisionShape3D
		var points: PackedVector3Array = body.transform*shape.transform*shape.shape.get_faces()
		if body.has_meta("sectors"):
			var material: int = body.get_meta("surface_code")
			for j in body.get_meta("sectors").size():
				if level.surfaces[sectors.size()+j]%10!=material:
					check(false,label+" Material "+str(material))
					break
			faces.append_array(points)
			sectors.append_array(body.get_meta("sectors"))
		elif body.collision_layer==4 and not shape.disabled:
			for i in range(0,points.size(),6):
				rails.append(points[i])
				rails.append(points[i+1])
	check(level.road==faces and level.sectors==sectors,label+" Jolt und Fahrbahn")
	check(level.road.size()==3*sectors.size() and level.surfaces.size()==sectors.size(),label+" Beläge")
	if OS.is_debug_build():
		check(rails==level.guardrails.debug_edges,label+" sichtbare Kollisionskanten")
	if level.course_index==2:
		_lighthouse(rails,label)
	for actor in level.actors:
		if actor.kind in [150,152,153,154]:
			check(actor.grid==level.surface_grid,label+" bewegliche Hindernisse")

func _panel_tags(level: Level) -> Dictionary:
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var sides: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var planes: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var tags := {}
	# Subdivision appends vertices. Compare the original sign planes and
	# opaque black masks even on faces also listed as contact triangles.
	for i in level.layers.faces*3:
		if sides[i].is_normalized() or sides[i]==Level.Layers.SOLID_BLACK:
			tags[i] = Vector3(sides[i].x,sides[i].y,planes[i])
	return tags

func _tread_heights(game: Drive, label: String) -> void:
	var camera := game.camera
	var index := camera.tread_cells
	var level := game.level
	check(not index.is_empty(),label+" Reifenraster")
	# Compare the original ordered search at seams and inside triangles,
	# including slopes, junctions and the upper decks of crossings.
	for i in range(0,level.sectors.size(),41):
		var j := i*3
		var at := level.road[j]
		var middle := (at+level.road[j+1]+level.road[j+2])/3
		var deck := int(level.surfaces[i]/10)
		for p: Vector3 in [at,middle]:
			var height := camera._tread_delta(level,deck,p,Vector3.ZERO)
			camera.tread_cells = {}
			var reference := camera._tread_delta(level,deck,p,Vector3.ZERO)
			camera.tread_cells = index
			check(height==reference,label+" gleiche Reifenhöhe an Fläche "+str(i))

func _rendered(level: Level, label: String) -> void:
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = terrain.transform*arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var road := {}
	for i in range(0,level.road.size(),3):
		road[[level.road[i],level.road[i+1],level.road[i+2]]] = true
	var matched := 0
	for i in range(0,indices.size(),3):
		var a := indices[i]
		if uv[a].x<2.1 or uv[a].x>=2.6:
			continue
		if road.has([points[a],points[indices[i+1]],points[indices[i+2]]]):
			matched += 1
		else:
			check(false,label+" sichtbares Straßendreieck ohne Kollision")
			break
	check(matched>level.sectors.size()*0.8,label+" Straßenmaterial und Geometrie")

func run() -> void:
	_subcells()
	_relief_layouts()
	var original := {}
	var trees := {}
	var palms := {}
	var desert := []
	var jungle := Vector2i.ZERO
	var alps := Vector2i.ZERO
	var cape := Vector3i.ZERO
	for mode: String in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://curves-start.cfg")
		var game := Drive.new()
		game.race.save_path = "user://curves.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		# Only converted original roads are subdivided in Eigen.
		for i in Level.GERMANY:
			var grid: Grid
			for mirror in [false,true]:
				var label := "%s %s Spiegel %s" % [mode,Level.FILES[i],mirror]
				game.race.config.set_value("night",str(i),mirror)
				check(game.choose(i,mirror),label)
				var level := game.level
				var eigen := mode=="eigen"
				check(level.rounded_roads==eigen,label+" Variante")
				var cache := preload("../tracks/road_cache.gd").path(i,mirror)
				if eigen and Level.native() and ResourceLoader.exists(cache):
					var terrain := level.get_node("Terrain") as MeshInstance3D
					var data = load(cache)
					check(terrain.mesh==data.mesh and level.surface_grid==data.grid,label+" Kurvendaten aus Import")
					check(terrain.get_active_material(0)==level.paint and terrain.get_active_material(1)==level.shade,
							label+" Lokale Materialien bei geteiltem Mesh")
				for path in ["CanadaForest","Terrain/CanadianDetails","Terrain/RiverAndBridges","Terrain/Shore"]:
					check(level.has_node(path)==(eigen and i==0),label+" "+path)
				for path in ["GoldVegetation","Terrain/GoldProps","Terrain/GoldTown","Terrain/CanyonShore","Terrain/GoldRocks"]:
					check(level.has_node(path)==(eigen and i==1),label+" "+path)
				for path in ["IslandPalms","Terrain/IslandTown","Terrain/IslandProps","Terrain/IslandShore"]:
					check(level.has_node(path)==(eigen and i==2),label+" "+path)
				check(level.has_node("Terrain/RuinsShore")==(eigen and i==3),label+" Felsufer")
				check(level.has_node("Terrain/VolcanicShore")==(eigen and i==5),label+" Basaltküste")
				var id := 2*i+int(mirror)
				var g := level.surface_grid
				if not eigen:
					check(game.camera.tread_cells.is_empty(),label+" klassisches Reifenraster")
					check(g.bases.is_empty(),label+" ursprüngliches Raster")
					original[id] = [level.road.size(),level.start_center(),level.lips,level.landings,g,g.strips.duplicate(),_panel_tags(level),level.ski_lip]
					continue
				if i==0:
					if mirror:
						check(_forest(level)==trees,"Gleicher Wind im gespiegelten Wald bei Nacht")
					else:
						trees = _forest(level)
				if i==1:
					if mirror:
						check(_gold_rush(level,label)==desert,label+" gespiegeltes Gelände und gleicher Wind")
					else:
						desert = _gold_rush(level,label)
				if i==2:
					if mirror:
						check(_island(level,label)==palms,label+" gespiegelte Palmen mit gleichen Windphasen")
					else:
						palms = _island(level,label)
				if i==3:
					if mirror:
						check(_ruins(level,label)==jungle,label+" gespiegelte Regenwaldhänge")
					else:
						jungle = _ruins(level,label)
				var base: Array = original[id]
				if i==4:
					check(level.ski_lip.is_finite() and level.ski_lip==base[7],label+" Absprung der Skischanze")
					if mirror:
						check(_alps(level,label)==alps,label+" gespiegelte Alpenhänge")
					else:
						alps = _alps(level,label)
				if i==5:
					if mirror:
						check(_cape(level,label)==cape,label+" gespiegelte Vulkanhänge")
					else:
						cape = _cape(level,label)
				check(not base[6].is_empty() and _panel_tags(level)==base[6],label+" Schildseiten und Schwarzmasken")
				check(level.road.size()>base[0]*2,label+" zusätzliche Kurvensegmente")
				check(level.start_center()==base[1] and level.lips==base[2] and level.landings==base[3],label+" Start und Sprünge")
				check(g!=base[4] and base[4].strips==base[5] and g.strips.size()>base[5].size(),label+" eigenes Kontaktraster")
				check(g.slots.size()*Grid.STRIDE==g.strips.size() and g.offsets[-1]==g.entries.size(),label+" Rastergröße")
				check(g.bases.size()==Grid.CELLS,label+" Unterzellen")
				if mirror:
					check(g.strips==grid.strips and g.entries==grid.entries and g.slots==grid.slots and g.offsets==grid.offsets and g.bases==grid.bases,label+" gespiegelte Kontakte")
				else:
					grid = g
				_tread_heights(game,label)
				_collision(level,label)
				_rendered(level,label)
				await physics_frame
				var space := level.get_world_3d().direct_space_state
				for p in level.points:
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP,p-Vector3.UP,1))
					check(not hit.is_empty(),label+" Rücksetzpunkt "+str(p))
		game.queue_free()
		await process_frame
	print("Eigen-Kurven und Kollisionen | Fehler ",failures)
	quit(1 if failures else 0)
