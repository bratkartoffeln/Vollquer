extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
var game: Drive

var original := PackedVector4Array()

func windows(mirror: bool) -> void:
	var houses := game.canada_lights.houses
	var paint := game.level.paint
	check(paint.get_shader_parameter("houses")==true,"Fenster eingeschaltet")
	check(houses.lamps.size()==82 and houses.panes.size()==82,"Fenster auf den Fassaden")
	if mirror:
		check(original.size()==houses.lamps.size(),"Anzahl gespiegelter Fenster")
		for i in mini(original.size(),houses.lamps.size()):
			var a := original[i]
			var b := houses.lamps[i]
			check(Vector3(-a.x,a.y,a.z).distance_to(Vector3(b.x,b.y,b.z))<0.001,"Gespiegeltes Fenster")
			check(absf(cos(a.w)+cos(b.w))<0.001 and absf(sin(a.w)-sin(b.w))<0.001,"Lichtrichtung")
		return
	original = houses.lamps
	var mask := houses._mask(paint.get_shader_parameter("atlas").get_image())
	var tile := Vector2i(13,5)*64
	check(mask.get_pixelv(tile+Vector2i(25,15)).r>0.75,"Glas leuchtet")
	check(mask.get_pixelv(tile+Vector2i(30,15)).r==0,"Fenstersprosse ausgespart")
	check(mask.get_pixelv(tile+Vector2i(5,45)).r==0,"Holzwand dunkel")
	var grid := houses._grid()
	var stride := grid.get_width()/houses.SIDE
	for lamp in original:
		var outside := Vector2(lamp.x,lamp.z)+Vector2(cos(lamp.w),sin(lamp.w))*5
		var cell := Vector2i((outside/houses.CELL).floor())+Vector2i.ONE*(houses.SIDE/2)
		var base := Vector2i(cell.x*stride,cell.y)
		var found := false
		for i in int(grid.get_pixelv(base).r):
			var entry := grid.get_pixel(base.x+2*i+1,base.y)
			if Vector4(entry.r,entry.g,entry.b,entry.a).is_equal_approx(lamp):
				found = true
				break
		check(found,"Licht vor dem Fenster")

func cone_pass() -> void:
	var trails := game.trails
	var glow := trails.cone_glow
	check(glow!=null,"Eigener Lichtdurchgang für Blinkhütchen bei Tag und Nacht")
	if not glow:
		return
	check(glow.render_priority<trails.volume.paint.render_priority,"Blinklicht vor Rauch")
	check(glow.render_priority<game.alpine_fog.paint.render_priority,"Blinklicht vor Höhennebel")
	check(glow.get_shader_parameter("masks")==trails.cone_map,"Originalmasken")
	var camera := game.camera
	# Don't inherit the previous course's vertical camera offset.
	trails.terrain = Transform3D.IDENTITY
	var at := trails.warning_point(trails.cones[10])
	camera.position = at+Vector3(0,13,9)
	camera.look_at(at)
	camera.reset_physics_interpolation()
	trails.composite.begin(camera)
	trails.frustum = camera.get_frustum()
	game.weather.frame = 23
	trails.batch.clear_surfaces()
	trails._warning_cones()
	check(trails.composite.layers.is_empty(),"Kein zweiter Lichtschein aus der Palettenüberlagerung")
	check(trails.batch.get_surface_count()==1 and trails.batch.surface_get_material(0)==glow,"Eigener Lichtdurchgang")
	trails.batch.clear_surfaces()

func lightning() -> void:
	var weather := game.weather
	var paint := game.level.paint
	var point := weather.impact_point(46,0,0.5,0.5)
	var enabled := weather.flash_enabled
	weather.flash_enabled = true
	weather.strike(point)
	var start := weather.frame
	var previous := 0.0
	for tick in 7:
		weather.advance(game.car,(start+tick)/36.0,PackedInt32Array())
		game._process(0.0)
		var light: Vector4 = paint.get_shader_parameter("lightning")
		check(Vector3(light.x,light.y,light.z).is_equal_approx(point),"Blitzlicht am Einschlag")
		check(light.w>previous if tick<2 else light.w<previous,"Ein Lichtimpuls mit Ausklang")
		check(light.w==0 if tick==6 else light.w>0,"Sechs beleuchtete Blitzbilder")
		check(weather.tint(true).r<0.2,"Keine weiße Blende über der Nachtstrecke")
		previous = light.w
	weather.strike(point)
	weather.flash_enabled = false
	game._process(0.0)
	check(paint.get_shader_parameter("lightning").w==0,"Blitzlicht abschaltbar")
	weather.flash_enabled = enabled

func crossing(mirror: bool) -> void:
	check(game.choose(0,mirror),"Kanada laden")
	windows(mirror)
	cone_pass()
	var lights := game.canada_lights
	var level := game.level
	var paint := level.paint
	check(lights.signals.size()==4 and lights.train.size()==3 and lights.tractor!=null,"Vier Signale, Zug und Traktor")
	var sides := {}
	for tick in 30:
		level.clock = tick/36.0
		level.update_layers()
		game.rear_lights.project(paint,level,Transform3D.IDENTITY,lights,game.trails,tick)
		var count := 4
		for i in game.trails.cones.size():
			if Drive.CanadaLights.Trails.warning_frame(tick,i)>=0:
				count += 1
		check(paint.get_shader_parameter("warning_count")==count,"Blinkphase "+str(tick))
		var signal_light: Vector4 = paint.get_shader_parameter("warnings")[0]
		check(signal_light.w<0 and (signal_light.x>0)==mirror,"Rotes Signal auf richtiger Seite")
		sides[signal_light.x] = true
	check(sides.size()==2,"Beide roten Lampen blinken abwechselnd")
	check(paint.get_shader_parameter("rear_count")==2,"Beide Verkehrsfahrzeuge")
	var fronts: PackedVector4Array = paint.get_shader_parameter("headlights")
	var rear: PackedVector4Array = paint.get_shader_parameter("rear_lamps")
	for i in 2:
		check((fronts[i].x<rear[i].x)==(mirror if i==0 else not mirror),"Fahrtrichtung")
		check(paint.get_shader_parameter("rear_axes")[i].z>0,"Rücklicht")
	for actor in level.actors:
		actor.move(8,0)
		actor.reset_physics_interpolation()
	game.rear_lights.project(paint,level,Transform3D.IDENTITY,lights,game.trails,0)
	for i in 2:
		check(fronts[i].distance_to(paint.get_shader_parameter("headlights")[i])>25,"Front folgt Bewegung")
		check(rear[i].distance_to(paint.get_shader_parameter("rear_lamps")[i])>25,"Heck folgt Bewegung")
	lightning()

func slopes() -> void:
	var level := game.level
	var paint := level.paint
	var start := level.route[47]
	var direction := (level.route[46]-start).slide(Vector3.UP).normalized()
	game.camera.ground_y = start.y
	game.camera.scenery(true)
	var view := game.camera.terrain
	for model in 11:
		game.spawn(model+3)
		var car := game.car
		car.transform = Transform3D(Basis.looking_at(direction),start+Vector3.UP*car.height)
		car.rotate_object_local(Vector3.FORWARD,0.08)
		game.rear_lights.show_on(car.shell,model,0)
		car.reset_physics_interpolation()
		game.rear_lights.project(paint,level,view,game.canada_lights,game.trails)
		var pair := car.shell.get_node("RearLights")
		var profile: PackedVector4Array = paint.get_shader_parameter("beam_profiles")
		check(paint.get_shader_parameter("follow_road")==true,"Straßenprofil aktiv")
		for side in 2:
			var lens := pair.get_child(4+side) as Node3D
			check(absf(profile[0][side]-lens.global_position.y)<0.001,"Scheinwerferhöhe "+str(model))
		check(profile[1].z-profile[0].z>5,"Licht folgt der Steigung neben den Gleisen "+str(model))
		check(profile[0].w>profile[0].z and profile[1].x>profile[0].w,"Anstieg ab der Fahrzeugfront")
		# Tractor and locomotive use their own model-space mounts.
		for i in [1,2]:
			var front: Vector4 = paint.get_shader_parameter("headlights")[i]
			check(profile[2*i].x==front.y and profile[2*i].y==front.y,"Verkehrslicht")

func effects() -> void:
	var trails := game.trails
	var paint := game.level.paint
	var lights := game.rear_lights.effects
	var view := game.camera.terrain
	var at := game.car.position
	var eye := view*at
	trails.clear()
	trails.explosions.impact(at,true)
	lights.project(paint,trails,view,eye)
	check(paint.get_shader_parameter("flash_count")==0,"Kein Feuer beim Wassereintritt")
	var blast := trails.explosions.impact(at,false)
	trails.advance(0.125)
	lights.project(paint,trails,view,eye)
	var flash: Vector4 = paint.get_shader_parameter("blast_lights")[0]
	check(Vector3(flash.x,flash.y,flash.z).is_equal_approx(view*blast.center),"Feuer am Explosionsort")
	check(is_equal_approx(flash.w,0.125),"Licht folgt der Explosionsuhr")
	trails.turbo(game.car.transform,game.footprint,0,game.car.shell,Vector3.ZERO)
	trails.recovery(game.car,game.car.height,game.level.reflected,0)
	lights.project(paint,trails,view,eye)
	var sparks: PackedVector4Array = paint.get_shader_parameter("spark_lights")
	var gold := false
	var blue := false
	for i in paint.get_shader_parameter("spark_count"):
		gold = gold or sparks[i].w>0
		blue = blue or sparks[i].w<0
	check(gold and blue,"Nitro und Wiederbelebung gleichzeitig")
	# All three light sources are still in range, but behind the camera.
	var camera := game.camera
	var saved := camera.transform
	camera.position = eye+Vector3.UP*41
	camera.look_at(camera.position+Vector3.UP,Vector3.BACK)
	game.rear_lights.project(paint,game.level,view,null,trails,0,null,null,camera.get_frustum())
	for key in ["flash_count","spark_count","rear_count"]:
		check(paint.get_shader_parameter(key)==0,"Keine abgewandten Lichtquellen "+key)
	camera.look_at(eye,Vector3.BACK)
	game.rear_lights.project(paint,game.level,view,null,trails,0,null,null,camera.get_frustum())
	for key in ["flash_count","spark_count","rear_count"]:
		check(paint.get_shader_parameter(key)>0,"Licht nach Kameraschwenk "+key)
	camera.transform = saved
	trails.advance(trails.SPARK+0.01)
	lights.project(paint,trails,view,eye)
	check(paint.get_shader_parameter("spark_count")>0,"Blaue Sterne noch sichtbar")
	for i in paint.get_shader_parameter("spark_count"):
		check(paint.get_shader_parameter("spark_lights")[i].w<0,"Nitro erloschen")
	trails.advance(1.2)
	lights.project(paint,trails,view,eye)
	check(paint.get_shader_parameter("flash_count")==0 and paint.get_shader_parameter("spark_count")==0,
			"Kein Restlicht")

func all_courses() -> void:
	for index in 7:
		game.race.config.set_value("night",str(index),true)
		check(game.choose(index),"Nachtstrecke "+str(index))
		var paint := game.level.paint
		var view := game.camera.terrain
		game.camera.position = view*game.car.position+Vector3.UP*15
		game.trails.clear()
		game.trails.explosions.impact(game.car.position,false)
		game.trails.turbo(game.car.transform,game.footprint,0,game.car.shell,Vector3.ZERO)
		game.trails.recovery(game.car,game.car.height,false,0)
		game.rear_lights.project(paint,game.level,view,game.canada_lights,game.trails,0,game.town_lights)
		check(paint.get_shader_parameter("flash_count")==1,"Explosionslicht "+str(index))
		var sparks: PackedVector4Array = paint.get_shader_parameter("spark_lights")
		var gold := false
		var blue := false
		for i in paint.get_shader_parameter("spark_count"):
			gold = gold or sparks[i].w>0
			blue = blue or sparks[i].w<0
		check(gold and blue,"Beide Sternlichter "+str(index))
		stunts()
		jump_lights()

func jump_lights() -> void:
	game.spawn(5) # Red and white lenses sit at different heights on Evac.
	var car := game.car
	var paint := game.level.paint
	var start := car.transform
	game.jump = 0
	car.position.y += 5.0
	car.rotate_object_local(Vector3.RIGHT,0.24)
	car.rotate_object_local(Vector3.BACK,0.17)
	car.reset_physics_interpolation()
	car.reversing = true
	game.rear_lights.pedal = true
	game._process(0.01)
	game.rear_lights.project(paint,game.level,game.camera.terrain,game.canada_lights,game.trails)
	var pair := car.shell.get_node("RearLights")
	check(not car.flight.somersault and pair.get_child(6).visible,"Lichtvolumen beim normalen Sprung")
	var back: Vector4 = paint.get_shader_parameter("stunt_back")[0]
	check(back.w==1 and Vector3(back.x,back.y,back.z).is_equal_approx(car.shell.global_basis.z.normalized()),
		"Kegel folgt der Neigung beim Sprung")
	var axes: Vector4 = paint.get_shader_parameter("rear_axes")[0]
	check(axes.z>1 and axes.w>1,"Brems- und Rückfahrlicht bleiben an")
	var pairs := {"rear_lamps":0,"reverse_lamps":2,"headlights":4}
	for key in pairs:
		var first: int = pairs[key]
		var centre: Vector3 = (pair.get_child(first).global_position+pair.get_child(first+1).global_position)*0.5
		var source: Vector4 = paint.get_shader_parameter(key)[0]
		check(centre.distance_to(Vector3(source.x,source.y,source.z))<0.001,"Licht an der Karosserie "+key)
	if game.canada_lights:
		check(paint.get_shader_parameter("beam_profiles")[0]==Vector4.ZERO,"Kein Straßenprofil in der Luft")
	game.jump = -1
	car.reversing = false
	game.rear_lights.pedal = false
	car.transform = start
	car.reset_physics_interpolation()
	game._process(0.01)
	game.rear_lights.project(paint,game.level,Transform3D.IDENTITY,game.canada_lights,game.trails)
	check(not pair.get_child(6).visible and paint.get_shader_parameter("stunt_back")[0].w==0,"Licht nach der Landung")

func stunts() -> void:
	game.spawn(6)
	var car := game.car
	var paint := game.level.paint
	var start := car.transform
	for step in 9:
		var angle := step*TAU/8
		car.transform = start
		game.flipping = step<8
		car.flight.somersault = game.flipping
		game.jump = Drive.Flight.CREST if game.flipping else -1
		if game.flipping:
			car.position.y += 5
			car.rotate_object_local(Vector3.RIGHT,-angle)
		else:
			car.squash()
			game._flat_model()
		car.reset_physics_interpolation()
		game._process(0.01)
		game.rear_lights.project(paint,game.level,Transform3D.IDENTITY,game.canada_lights,game.trails)
		var group := car.shell.get_node("RearLights")
		check(group.get_child(0).is_visible_in_tree() and group.get_child(4).is_visible_in_tree(),"Lampen "+str(angle))
		var front: Vector4 = paint.get_shader_parameter("headlights")[0]
		var rear: Vector4 = paint.get_shader_parameter("rear_lamps")[0]
		var back: Vector4 = paint.get_shader_parameter("stunt_back")[0]
		check(group.get_child(6).visible==game.flipping,"Lichtvolumen beim Salto, aus nach der Landung")
		if game.flipping:
			var axis := car.shell.global_basis.z.normalized()
			check(back.w==1 and Vector3(back.x,back.y,back.z).is_equal_approx(axis),"Kegel folgt Fahrzeug "+str(angle))
			var centre: Vector3 = (group.get_child(4).global_position+group.get_child(5).global_position)*0.5
			check(centre.distance_to(Vector3(front.x,front.y,front.z))<0.001,"Kegel beginnt an den Linsen")
			check(axis.dot(Vector3(rear.x-front.x,rear.y-front.y,rear.z-front.z))>2.5,"Heck dreht mit")
		else:
			check(back.w==0,"Nach Landung wieder Straßenprofil")
			check(absf(front.y-start.origin.y)<1.3 and absf(rear.y-start.origin.y)<1.3,"Licht auf Fahrbahnhöhe")

func cone_fog() -> void:
	# Freeze the fog and camera. Only the blink phase changes. Sampling
	# the opaque scene in the halo used to leave a dark disc here.
	var trails := game.trails
	var at := trails.warning_point(trails.cones[10])
	var fog := game.alpine_fog
	fog.panels.clear()
	fog.panels.append(Transform3D(Basis.from_scale(Vector3(11,3,9)),at+Vector3.UP*2))
	fog.project(game.camera,trails.terrain,4,false)
	var shots: Array[Image] = []
	for tick in [11,23]:
		game.weather.frame = tick
		await process_frame
		await RenderingServer.frame_post_draw
		shots.append(root.get_texture().get_image())
	var centre := shots[0].get_size()/2
	var radius := centre.y/4
	var dark := 0
	var bright := 0
	for y in range(centre.y-radius,centre.y+radius):
		for x in range(centre.x-radius,centre.x+radius):
			var delta := shots[1].get_pixel(x,y).get_luminance()-shots[0].get_pixel(x,y).get_luminance()
			dark += int(delta < -0.02)
			bright += int(delta > 0.02)
	print("Blinkhütchen im Nebel | heller ",bright," | dunkler ",dark)
	check(bright>0 and dark==0,"Blinklicht hellt den Nebel ohne dunklen Rand auf")

func footprints() -> void:
	# Isolate actual surface lighting from the glowing bulbs and volumetric
	# shafts. A suspended car must not leave the same pools on a flat deck.
	game.level.hide()
	var camera := game.camera
	camera.set_orthogonal(24,0.1,50)
	camera.position = Vector3(0,30,-5)
	camera.rotation = Vector3(-PI/2,0,0)
	camera.reset_physics_interpolation()
	var deck := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE*48
	deck.mesh = plane
	var paint := ShaderMaterial.new()
	paint.shader = preload("../tracks/terrain.gdshader")
	var atlas := Image.create_empty(64,64,false,Image.FORMAT_RGB8)
	atlas.fill(Color(0.35,0.35,0.35))
	paint.set_shader_parameter("atlas",ImageTexture.create_from_image(atlas))
	deck.material_override = paint
	game.add_child(deck)
	var lights := Drive.RearLights.new()
	lights.night = true
	var shell := game.fleet.part(0)
	game.add_child(shell)
	var readings := PackedVector4Array()
	for height in [1.0,2.1,7.0]:
		shell.show()
		shell.position.y = height
		shell.reset_physics_interpolation()
		lights.show_on(shell,0,3,true)
		lights.project(paint)
		shell.hide()
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var scale := Vector2(image.get_size())/root.get_visible_rect().size
		var near := image.get_pixelv(Vector2i(scale*camera.unproject_position(Vector3(0.6,0,-6))))
		var far := image.get_pixelv(Vector2i(scale*camera.unproject_position(Vector3(0.6,0,-12))))
		var tail := image.get_pixelv(Vector2i(scale*camera.unproject_position(Vector3(0.6,0,2.5))))
		readings.append(Vector4(near.g,far.g,tail.r,tail.b))
	print("Licht am Boden | Abblendlicht nah und fern, Heck rot und weiß ",readings)
	check(readings[0].x>readings[1].x+0.12 and readings[1].y>readings[2].y+0.08
		and absf(readings[2].x-readings[2].y)<0.01,
		"Licht trifft beim Abheben zuerst weiter vorn, dann gar nicht mehr auf die Straße")
	check(readings[0].z>readings[1].z+0.12 and readings[0].w>readings[1].w+0.08,
		"Rote und weiße Lichtflecken werden mit der Höhe schwächer")

func run() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("start","variant","eigen")
	cfg.save("user://traffic-night-start.cfg")
	game = Drive.new()
	game.race.save_path = "user://traffic-night.cfg"
	root.add_child(game)
	game.race.config.set_value("night","0",true)
	crossing(false)
	slopes()
	effects()
	crossing(true)
	slopes()
	game.race.config.set_value("night","1",true)
	check(game.choose(1) and not game.canada_lights,"Nur Kanada")
	check(not game.trails.cone_glow,"Streckenwechsel ohne Hütchen")
	all_courses()
	game.race.config.set_value("night","0",false)
	check(game.choose(0) and not game.canada_lights,"Am Tag aus")
	cone_pass()
	check(game.level.paint.get_shader_parameter("houses")!=true,"Keine Fensterbeleuchtung am Tag")
	if DisplayServer.get_name()!="headless":
		game.set_process(false)
		game.set_physics_process(false)
		game.hud.hide()
		await cone_fog()
		await footprints()
	game.queue_free()
	await process_frame
	if DisplayServer.get_name()!="headless":
		OS.delay_msec(350)
		await process_frame
	print("Nachtverkehr | Fehler ",failures)
	quit(1 if failures else 0)
