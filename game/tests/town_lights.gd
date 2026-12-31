extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Ships = preload("../tracks/iceland_ships.gd")

func inspect_wind(game: Drive, enabled: bool) -> void:
	var mesh := (game.level.get_node("Terrain") as MeshInstance3D).mesh
	var arrays := mesh.surface_get_arrays(0)
	check((game.level.paint.get_shader_parameter("island_wind")==true)==enabled,"Wind nur in Eigen")
	check((game.level.paint.get_shader_parameter("facade_atlas")!=null)==enabled,"Neue Inselhäuser nur in Eigen")
	if not enabled:
		check(arrays[Mesh.ARRAY_COLOR]==null,"Originalgeometrie in Classic")
		return
	var weights: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var bases := {}
	var tips := {}
	var anchors := {}
	var cloth := {}
	var cloth_vertices := {}
	var sides: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	for k in weights.size():
		var w := weights[k]
		if w.a>0.75:
			continue
		var tile := preload("../tracks/island_wind.gd").tile(coords[k])
		if tile==83 and w.r==0:
			bases[points[k]] = true
		elif tile==98 and w.g>0.98:
			tips[points[k]] = true
		elif w.a>0.4:
			cloth_vertices[tile] = cloth_vertices.get(tile,0)+1
			check(sides[k]==Vector2.ZERO,"Fahne von beiden Seiten sichtbar")
			if w.r==0:
				anchors[tile] = true
			elif w.r>0.25 and w.r<0.85:
				cloth[tile] = true
	check(bases.size()==126 and tips.size()==126,"42 verankerte Palmen und 126 Blattspitzen")
	# Two subdivided triangles per panel, including each half of the finish.
	const STEPS := preload("../tracks/island_wind.gd").STEPS
	var panels := {137:5,168:4,184:3,185:1,186:1}
	for tile: int in panels:
		check(cloth_vertices.get(tile,0)==panels[tile]*(STEPS+1)*(STEPS+2),
				"Eine Stofflage pro Fahnentafel "+str(tile))
		check(anchors.has(tile) and cloth.has(tile),"Fester Saum und beweglicher Stoff "+str(tile))

func inspect_panes(game: Drive) -> void:
	var paint := game.level.paint
	var houses := game.town_lights.houses
	var slots: PackedInt32Array = paint.get_shader_parameter("facade_slots")
	var mask := (paint.get_shader_parameter("window_mask") as Texture2D).get_image()
	var scale := mask.get_width()>>10
	check(scale>=2 and mask.has_mipmaps(),"Hochauflösende Lichtmaske mit weichen Fernstufen")
	var panes := 0
	for pane in houses.panes:
		if pane.has_area():
			panes += 1
	check(panes==370,"Jedes Inselglas projiziert genau einmal")
	for id: int in houses.windows:
		check(slots[id]>0,"Neue Fassade für Fenstertyp %d" % id)
		var origin := Vector2i(id%16,id>>4)*64
		for rect: Rect2i in houses.windows[id]:
			var lit := 0
			for y in range(rect.position.y,rect.end.y):
				for x in range(rect.position.x,rect.end.x):
					if mask.get_pixelv((origin+Vector2i(x,y))*scale).r>0.25:
						lit += 1
			check(lit>rect.get_area()*0.25 and lit<rect.get_area(),"Glas und dunkle Sprossen %d" % id)
	var arch := Vector2i(4,5)*64
	check(mask.get_pixelv((arch+Vector2i(14,32))*scale).r>0.45,"Glas im Rundbogen")
	check(mask.get_pixelv((arch+Vector2i(17,32))*scale).r<0.15,"Mittelsteg wirft Schatten")
	check(mask.get_pixelv((arch+Vector2i(10,21))*scale).r==0.0,"Dunkles Mauerwerk neben dem Bogen")
	check(mask.get_pixelv((Vector2i(12,1)*64+Vector2i(23,50))*scale).r==0.0,"Holztür unter dem Glas bleibt dunkel")

func inspect_island(game: Drive) -> void:
	inspect_panes(game)
	var houses := game.town_lights.houses
	var fish := 0
	for lamp in houses.lamps:
		if absf(absf(lamp.x)-162)<9 and absf(lamp.z-134)<13 and absf(lamp.y+35)<1:
			fish += 1
	check(fish==22,"FISH-Hütte mit 22 Fenster- und Türgläsern")
	var island := game.town_lights.island
	var paint := game.level.paint
	var mirror := game.level.reflected
	var view := Transform3D(Basis.from_scale(Vector3(1,0.045/0.021,1)),Vector3.UP*7)
	check(island.pad.size()==8 and island.lamps.size()==8,"Acht Dachleuchten")
	check(island.streets.size()==38 and island.fixtures.size()==38,"26 Ausleger und 12 Lampenköpfe")
	check(island.streets[1].distance_to(Vector3(-144.855 if mirror else 144.855,-33.264,-242.0775))<0.01,
			"Kleiner Lampenkopf beim Hafen")
	check(island.craft.size()==4 and island.pairs.size()==4,"Vier Hovercrafts")
	check((island.tower.x<0)==mirror and (island.pad[0].x<0)==mirror,"Standorte gespiegelt")
	for time in [0.0,0.75,2.0,3.8,6.1,8.0]:
		game.level.clock = time
		game.rear_lights.project(paint,game.level,view,null,game.trails,0,game.town_lights)
		var centre := view*island.tower
		var left := island.lenses[0].global_position-centre
		var right := island.lenses[1].global_position-centre
		var axis: Vector2 = paint.get_shader_parameter("island_axis")
		check((left+right).length()<0.001 and absf(left.y)<0.001,"Linsen horizontal gegenüber")
		check(Vector2(right.x,right.z).normalized().is_equal_approx(axis),"Strahlachse durch beide Linsen")
		check(island.shaft_box.global_position.is_equal_approx(centre),"Lichtkegel mittig")
		check(island.shaft_box.get_aabb().size.x*0.5>729,"Reichweite bis zum Kartenrand")
		var angle := TAU*float(time)/8
		check(axis.is_equal_approx(Vector2(-cos(angle) if mirror else cos(angle),-sin(angle))),"Drehung mit Spielzeit")
		var lamps: PackedVector4Array = paint.get_shader_parameter("pad_lamps")
		if time==0.0 or time==0.75:
			for i in 8:
				check((lamps[i].w>0.5)==((i%2==0)==(time==0.0)),"Wechselblitz")
	for i in island.streets.size():
		check(island.fixtures[i].position.is_equal_approx(view*island.streets[i]),"Lampenhöhe")
	check(paint.get_shader_parameter("craft_count")==4,"Vier Lichtpaare")
	var before: PackedVector4Array = paint.get_shader_parameter("craft_fronts")
	for actor in island.craft:
		actor.move(3.0,0)
		actor.reset_physics_interpolation()
	island.project(view,3.0)
	var after: PackedVector4Array = paint.get_shader_parameter("craft_fronts")
	for i in 4:
		check(before[i].distance_to(after[i])>20,"Scheinwerfer folgen dem Bug")
		var midpoint: Vector3 = (island.pairs[i].get_child(0).global_position+island.pairs[i].get_child(1).global_position)*0.5
		check(midpoint.distance_to(Vector3(after[i].x,after[i].y,after[i].z))<0.001,"Kegel an den Leuchten")
	var camera := game.camera
	var old := camera.global_transform
	var far_plane := camera.far
	camera.far = 100
	var centre := view*island.tower
	for side: int in [-1,1]:
		camera.global_transform = Transform3D(Basis(Vector3.RIGHT,-PI*.5),centre+Vector3(side*838,18,0))
		var planes := camera.get_frustum()
		island.project(view,0,planes)
		check(not camera.is_position_in_frustum(centre) and island.shaft_box.visible,
				"Strahlspitze sichtbar bei verdecktem Leuchtturm")
		check(not island.lamps[0].visible and paint.get_shader_parameter("craft_count")==0,
				"Keine fernen Dach- und Hovercraftlichter")
		island.project(view,2,planes)
		check(not island.shaft_box.visible and paint.get_shader_parameter("island_axis")==Vector2.ZERO,
				"Kein Lichtvolumen nach dem Wegdrehen")
	var bow := island.pairs[0].global_position
	camera.global_position = bow-island.pairs[0].global_basis.z*17+Vector3.UP*4
	island.project(view,3,camera.get_frustum())
	check(not camera.is_position_in_frustum(bow) and island.pairs[0].visible,
			"Hovercraft-Kegel vor dem Bug bleibt sichtbar")
	camera.global_position = view*island.pad[0]+Vector3.UP*8
	island.project(view,0,camera.get_frustum())
	check(island.lamps[0].visible and paint.get_shader_parameter("pad_lamps")[0].w>.5,
			"Dachlichter folgen beim Einblenden der aktuellen Blinkphase")
	camera.global_transform = old
	camera.far = far_plane
	island.craft[0].hide()
	island.project(view,3.0)
	check(paint.get_shader_parameter("craft_count")==3 and not island.pairs[0].visible,"Verdecktes Hovercraft")

func inspect_gold(game: Drive, night: bool) -> Array:
	var lift := game.gold_lift
	var paint := game.level.paint
	var mirror := game.level.reflected
	var journey := []
	var view := Transform3D(Basis.from_scale(Vector3(1,2,1)),Vector3.UP*7)
	for time in [0.0,9.0,18.0,27.0,36.0]:
		game.level.clock = time
		lift.train.move(time,0)
		lift.train.reset_physics_interpolation()
		game._process(0.01)
		var targets: PackedVector4Array = paint.get_shader_parameter("ore_targets")
		check(targets.size()==4,"Vier Hängebehälter")
		var lights := PackedVector3Array()
		if night:
			lights = lift.project(paint,view)
			check(lights.size()==7,"Vier Hängebehälter und drei Loren")
			check(lights[5].distance_to(view*lift.train.position)<2,"Licht folgt der Lore")
		# OpenGL supplies zeroes for unset uniforms, headless returns null.
		var lamps: Variant = paint.get_shader_parameter("ore_lights")
		if lamps!=null:
			for lamp: Vector4 in lamps:
				check(lamp.w==float(night),"Goldlicht nur bei Nacht")
		var last := -1.0
		for i in 4:
			var p := Vector3(targets[i].x,targets[i].y,targets[i].z)
			check(p.distance_to(lift.cable.get_closest_point(p))<0.01,"Haken auf dem Seil")
			var d := lift.cable.get_closest_offset(p)
			check(d>last,"Reihenfolge am Seil")
			last = d
			if night:
				check(lights[i].distance_to(view*p)<2,"Licht unter dem Haken")
			if not journey.is_empty():
				var dx: float = (p.x-journey.back()[i].x)*(-1 if mirror else 1)
				check(dx>20 if time<=18 else dx< -20,"Gemeinsame Pendelrichtung")
		# The lift reuses its shader buffer. Keep independent frame snapshots.
		journey.append(targets.duplicate())
	check(journey.front()==journey.back(),"Rückkehr zur Startposition")
	return journey

func inspect_harbour(game: Drive, enabled: bool) -> void:
	var paint := game.level.paint
	check((paint.get_shader_parameter("iceland")==true)==enabled,"Island-Relief nur in Eigen")
	check(game.level.has_node("Terrain/IcelandTown")==enabled,"Hafendetails nur in Eigen")
	check((paint.get_shader_parameter("facade_atlas")!=null)==enabled,"Hafenfassaden nur in Eigen")
	if not enabled:
		return
	var floes := {}
	for mesh: MeshInstance3D in game.level.get_node("Terrain/IcelandTown").get_children():
		var data := mesh.mesh.surface_get_arrays(0)
		var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
		if tags[0]!=Vector2(3.0,1.25):
			continue
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var offsets: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		for i in points.size():
			var center := Vector2(points[i].x,points[i].z)-offsets[i]
			floes[center.snapped(Vector2(0.1,0.1))] = true
	check(floes.size()==18,"18 Schollen mit eigenen Kippachsen auf der Wasserfläche")
	var slots: PackedInt32Array = paint.get_shader_parameter("facade_slots")
	var mask := (paint.get_shader_parameter("window_mask") as Texture2D).get_image()
	check(mask.get_size()==Vector2i(2048,2560) and mask.has_mipmaps(),"20 Reihen in der Lichtmaske")
	for id in [117,158,159,166,172,175,187,188,190,191,192]:
		check(slots[id]>0,"Fenster im Hafen und am Küstenturm %d" % id)
	var window := Vector2i(0,12)*64+Vector2i(27,15)
	check(mask.get_pixelv((window+Vector2i(2,5))*2).r>0.5,"Glas in der oberen Holzwand")
	check(mask.get_pixelv((window+Vector2i(5,5))*2).r<0.1,"Senkrechte Sprosse der Holzwand")
	for id in [72,104]:
		check(mask.get_pixelv((Vector2i(id%16,id>>4)*64+Vector2i(16,18))*2).r==0.0,"Dunkle Container")
	check(mask.get_pixel(21*64,9*64).r>0.5,"Krankabine")
	check(mask.get_pixel(25*64,13*64).r>0.9,"Glas der Hafenlaterne")

func inspect_lava(game: Drive) -> void:
	var lights := game.town_lights
	var lava := lights.lava
	var paint := game.level.paint
	for tile in [72,104]:
		check(not lights.houses.windows.has(tile),"Container ohne Fenster "+str(tile))
	check(lights.houses.windows.has(91),"Brückenfenster erhalten")
	var sources := 0
	for lamp in lights.houses.lamps:
		if lamp.w==lava.HEAT:
			sources += 1
	check(sources>500,"Lichtquellen entlang der Lavaadern")
	var panes := 0
	for pane in lights.houses.panes:
		if Rect2(640,256,64,64).has_point(pane.position):
			panes += 1
	check(panes==4,"Vier leuchtende Scheiben der Krankabine")
	check((lights.crane_tip.x<0)==game.level.reflected,"Kranspitze gespiegelt")
	check(lights.navigation.size()==6,"Zwei Positionslichter pro Schiff")
	var bow := Vector3(-1 if game.level.reflected else 1,0,-1)
	for i in lights.navigation.size():
		var lamp := lights.navigation[i]
		var side := lights.PORT if i%2==0 else lights.STARBOARD
		check(lights.houses.lamps.has(Vector4(lamp.x,lamp.y,lamp.z,side)),"Positionslicht im Lichtgitter")
		if i%2==1:
			var heading := -bow if i==3 else bow
			check((lamp-lights.navigation[i-1]).dot(heading.cross(Vector3.UP))>0,"Grün an Steuerbord")
	check(lights.harbour.size()==11,"Elf Hafenlaternen")
	for point in lights.lanterns:
		check((point.x<0)==game.level.reflected,"Laterne gespiegelt")
		check(lights.houses.lamps.has(Vector4(point.x,point.y,point.z,lights.STREET)),"Licht auf Straße und Wagen")
	check(lava.balls.size()==2,"Zwei Lavabälle")
	var view := Transform3D(Basis.from_scale(Vector3(1,2,1)),Vector3.UP*7)
	var previous := PackedVector4Array()
	for time in [0.0,1.1]:
		game.level.clock = time
		game._process(0.01)
		var tilt: PackedVector3Array = paint.get_shader_parameter("vessel_tilt")
		check(tilt==Ships.swell(time,game.level.reflected),"Seegang folgt der Streckenzeit")
		var opposite := Ships.swell(time,not game.level.reflected)
		for ball in lava.balls:
			ball.move(time,0)
			ball.reset_physics_interpolation()
		lights.project(game.level,view,PackedVector4Array(),PackedVector4Array(),PackedVector4Array())
		check(paint.get_shader_parameter("crane_flash")==(time==0.0),"Kran blitzt nur kurz")
		for i in lights.navigation.size():
			var at := lights.navigation[i]
			var point := Ships.afloat(at,tilt[i/2])
			var flip := Vector3(-1,1,1)
			check(Ships.afloat(at*flip,opposite[i/2]).is_equal_approx(point*flip),"Gespiegelter Seegang")
			check(point.distance_to(at)>0.001 and point.distance_to(at)<0.22,"Leichtes Schaukeln am Liegeplatz")
			check(lights.halos[i].position.is_equal_approx(view*point),"Positionslicht auf dem bewegten Dach")
		for i in lights.harbour.size():
			check(lights.harbour[i].position.is_equal_approx(view*lights.lanterns[i]),"Kegel am Lampenkopf")
		var crater: Vector3 = paint.get_shader_parameter("crater")
		check((crater.x<0)==game.level.reflected,"Krater gespiegelt")
		var lamps: PackedVector4Array = paint.get_shader_parameter("lava_balls")
		for i in 2:
			var p := view*lava.balls[i].position
			check(lamps[i].is_equal_approx(Vector4(p.x,p.y,p.z,1)),"Licht am Lavaball")
			if not previous.is_empty():
				check(lamps[i].distance_to(previous[i])>1,"Licht bewegt sich mit")
		previous = lamps
	lava.balls[0].hide()
	check(lava.project(game.level,view)[1].w==0,"Kein Restlicht am ausgeblendeten Ball")

func inspect_ruins(game: Drive, enabled: bool) -> void:
	var level := game.level
	var paint := level.paint
	check((paint.get_shader_parameter("rainforest")==true)==enabled,"Glut nur in Eigen")
	check((level.shade.get_shader_parameter("rainforest_wind")==true)==enabled,"Blattwind nur in Eigen")
	check((level.shade.get_shader_parameter("rainforest_foliage")==true)==enabled,"Ersatz der alten Blattebene")
	check(level.has_node("RainforestFoliage")==enabled,"Räumliches Blätterdach nur in Eigen")
	check(level.has_node("Terrain/RuinsTown")==enabled,"Tempel und Hütten nur in Eigen")
	check((paint.get_shader_parameter("facade_atlas")!=null)==enabled,"Hüttenfassaden nur in Eigen")
	if not enabled:
		return
	var tags := {}
	var anchors := 0
	var leaves := 0
	for stand in level.get_node("RainforestFoliage").get_children():
		var data: Array = stand.mesh.surface_get_arrays(0)
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		var phase: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
		var ink: PackedColorArray = data[Mesh.ARRAY_COLOR]
		for i in uv.size():
			if ink[i].a==0.0:
				anchors += 1
			if uv[i].x==2.0 and ink[i].a>0.0:
				leaves += 1
				tags[phase[i].y] = true
	check(anchors>1000 and leaves>anchors and tags.size()>100,"Feste Ansätze und versetzte Blattspitzen")
	var mask := (paint.get_shader_parameter("window_mask") as Texture2D).get_image()
	var slots: PackedInt32Array = paint.get_shader_parameter("facade_slots")
	check(slots[152]>0 and slots[164]>0 and slots[182]>0 and slots[84]==0,"Hütten und Inselhäuser getrennt")
	var corner := Vector2i(536,594)
	check(mask.get_pixelv((corner+Vector2i(4,10))*2).r>0.5,"Licht durch das Hüttenfenster")
	check(mask.get_pixelv((corner+Vector2i(8,10))*2).r<0.12,"Mittelsteg wirft Schatten")
	if game.town_lights:
		var panes := 0
		for rect in game.town_lights.houses.panes:
			if rect.has_area():
				panes += 1
		check(panes==10,"Jedes Hüttenfenster wirft genau einmal Licht")

func inspect(game: Drive, index: int) -> void:
	var lights := game.town_lights
	var houses := lights.houses
	print(index," sources ",houses.lamps.size()," grid ",houses._grid().get_size())
	check(not houses.lamps.is_empty(),"Lichtquellen")
	check(game.level.paint.get_shader_parameter("houses")==true,"Fenster aktiv")
	if index==5:
		inspect_lava(game)
	if index==3:
		check(lights.campfires.size()==4,"Vier Feuerstellen")
		# A split corner near the temple used to produce two neighbouring
		# centres, displacing the fourth flame from the village entirely.
		for bed: Vector3 in [Vector3(-203.11,-5.21,-77.76),Vector3(-199.17,-5.66,-97.99),
				Vector3(-61.83,-19.85,-174.62),Vector3(145.51,-10.72,-19.76)]:
			if game.level.reflected:
				bed.x = -bed.x
			var found := false
			for point in lights.campfires:
				if point.distance_to(bed)<0.02:
					found = true
			check(found,"Lagerfeuer am ursprünglichen Glutbett "+str(bed))
		var fires := lights.fires
		check(fires.anchors.size()==16 and fires.get_child_count()==16,"Vier Lagerfeuer und zwölf Schalen")
		for i in fires.BOWLS.size():
			var p: Vector3 = fires.BOWLS[i]
			if game.level.reflected:
				p.x = -p.x
			check(fires.anchors[i+4]==p,"Position der Schale")
			check(houses.lamps.has(Vector4(p.x,p.y+0.9,p.z,17+i%4)),"Licht an der Schale")
		var pose := game.camera.transform
		for i in fires.anchors.size():
			var at := fires.anchors[i]
			game.camera.position = at+Vector3(0,9,4)
			game.camera.look_at(at)
			fires.project(Transform3D.IDENTITY,2)
			check(fires.get_child(i).visible and fires.get_child(i).position==at,"Flamme am Standort")
		game.camera.position = Vector3(0,100,30)
		game.camera.look_at(Vector3(0,130,31))
		fires.project(Transform3D.IDENTITY,3)
		for fire in fires.get_children():
			check(not fire.visible,"Feuer außerhalb des Bildes")
		check(is_equal_approx(fires.flame.get_shader_parameter("clock"),2),"Keine Shader-Updates für unsichtbare Feuer")
		game.camera.position = fires.anchors[0]+Vector3(0,9,4)
		game.camera.look_at(fires.anchors[0])
		var powers := []
		for t in [0.0,0.33]:
			game.level.clock = t
			lights.project(game.level,Transform3D.IDENTITY,PackedVector4Array(),PackedVector4Array(),PackedVector4Array())
			check(is_equal_approx(fires.flame.get_shader_parameter("clock"),t),"Flammen folgen der Spielzeit")
			check(fires.get_child(0).visible,"Feuer beim Kameraschwenk wieder sichtbar")
			var mouths: PackedVector4Array = game.level.paint.get_shader_parameter("rock_mouths")
			check(mouths.size()==2 and (mouths[0].x>0)==game.level.reflected,"Beide Felsausgänge gespiegelt")
			var power: Vector4 = game.level.paint.get_shader_parameter("campfire_power")
			powers.append(power)
			for i in lights.campfires.size():
				var p := lights.campfires[i]
				check(houses.lamps.has(Vector4(p.x,p.y+0.38,p.z,lights.CAMPFIRE+i)),"Licht am Glutbett")
				check(power[i]>0.6 and power[i]<1.2,"Begrenztes Glimmen")
		check(powers[0]!=powers[1],"Glut folgt der Spielzeit")
		game.camera.transform = pose
	else:
		check(lights.campfires.is_empty(),"Lagerfeuer nur in Brasilien")
	if index==2:
		inspect_island(game)
	else:
		check(not lights.island,"Inselbeleuchtung nur in der Karibik")
	if index!=1:
		return
	print("USA ",lights.lanterns.size()," ",lights.signals.size()," ",lights.mines.size()," ",lights.trucks.size())
	check(lights.lanterns.size()==12 and lights.signals.size()==12,"Laternen und Ampeln")
	check(lights.mines.size()==1,"Warnlicht")
	check(lights.trucks.size()==2,"Zwei Sattelzüge")
	var phases := []
	for frame in game.level.layers.frames.get_height():
		game.level.texture_frame = frame
		var fronts := PackedVector4Array()
		lights.project(game.level,Transform3D.IDENTITY,fronts,PackedVector4Array(),PackedVector4Array())
		check(fronts.size()==2,"Lkw-Fronten")
		check(game.level.paint.get_shader_parameter("warning_count")==12,"Seitenleuchten")
		phases.append(game.level.paint.get_shader_parameter("signal_power").x)
	check(phases.has(1.0) and phases.has(0.0),"Blinkphasen")

func run() -> void:
	for mode in ["classic","eigen"]:
		var cfg := ConfigFile.new()
		cfg.set_value("start","variant",mode)
		cfg.save("user://town-start.cfg")
		var game := Drive.new()
		game.race.save_path = "user://town.cfg"
		root.add_child(game)
		game.set_physics_process(false)
		game.set_process(false)
		var night_journeys := {}
		for index in [1,2,3,5,6]:
			for night in [true,false]:
				game.race.config.set_value("night",str(index),night)
				for mirror in [false,true]:
					check(game.choose(index,mirror),"Karte laden")
					var moving: bool = mode=="eigen" and index==1
					check((game.gold_lift!=null)==moving,"Seilbahn nur in Eigen auf Gold Rush")
					check((game.level.paint.get_shader_parameter("gold_rush")==true)==moving,"Seilbahn im Gelände")
					if moving:
						var journey := inspect_gold(game,night)
						if night:
							night_journeys[mirror] = journey
						else:
							check(journey==night_journeys[mirror],"Gleiche Korbpositionen und Winkel bei Tag und Nacht")
					var volcanic: bool = mode=="eigen" and night and index==5
					check((game.level.paint.get_shader_parameter("volcano")==true)==volcanic,"Vulkanglühen nur nachts in Eigen auf Cape Thor")
					if index in [5,6]:
						inspect_forest(game.level,mode=="eigen",43 if index==5 else 72)
					if index==6:
						for path in ["Terrain/TokyoTown","Terrain/TokyoHarbour"]:
							check(game.level.has_node(path)==(mode=="eigen"),path+" nur in Eigen")
						if mode=="eigen":
							game._process(0.01)
							check(game.level.paint.get_shader_parameter("wind_time")==game.level.clock,"Wind und Hafen zur Streckenzeit")
					if index==5:
						inspect_harbour(game,mode=="eigen")
					if index==3:
						game._process(0.01)
						inspect_ruins(game,mode=="eigen")
					if index==2:
						inspect_wind(game,mode=="eigen")
					if mode=="eigen" and night:
						inspect(game,index)
					else:
						check(not game.town_lights,"Classic und Tag")
					await process_frame
		game.queue_free()
		await process_frame
	print("Stadt bei Nacht | Fehler ",failures)
	quit(1 if failures else 0)

func inspect_forest(level: Drive.Level, enabled: bool, trees: int) -> void:
	var forest := level.get_node_or_null("AlpineForest") as Node3D
	check((forest!=null)==enabled,"Verschneite Fichten nur in Eigen")
	if not enabled or not forest:
		return
	check((forest.basis.determinant()<0)==level.reflected,"Fichten mit der Strecke gespiegelt")
	var fixed := 0
	var phases := {}
	var snow := 0
	for stand: MeshInstance3D in forest.get_children():
		check(stand.material_override==level.paint,"Fichten mit Geländebeleuchtung")
		var data := stand.mesh.surface_get_arrays(0)
		var colours: PackedColorArray = data[Mesh.ARRAY_COLOR]
		var tags: PackedVector2Array = data[Mesh.ARRAY_TEX_UV2]
		var sprays: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		for i in colours.size():
			if tags[i].y>=0.0:
				continue
			if colours[i].a==0.0:
				fixed += 1
			elif sprays[i].x>1.9:
				phases[tags[i].y] = true
			elif sprays[i].y>0.6:
				snow += 1
	# Two stationary rings of seven vertices per trunk, even on the slopes.
	check(fixed==trees*14,"Alle %d Stammfüße verankert" % trees)
	check(phases.size()>=trees-2 and snow>2000,"Bewegliche Zweige mit Schnee und eigenen Windphasen")
