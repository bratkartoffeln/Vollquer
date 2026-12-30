extends "res://tests/course.gd"
const Drive = preload("../tracks/drive.gd")
const Rain = preload("../tracks/precipitation.gd")
var drive: Drive

# The original three local flurries are tested independently of the date.
# alpine_winter.gd covers the additional December snowfall.
class RegionalWeather extends Drive:
	func _december() -> bool:
		return false

func storm(mirror: bool) -> void:
	var weather := drive.weather
	var car := drive.car
	var side := -1 if mirror else 1
	# Canada.plc records 54 and 139. The second sample exercises a
	# three-slot lookahead and both extreme 14-bit offset values.
	var first := Vector3(-5289*side,-39,-2488)*Vector3(0.045,0.021,0.045)
	var last := Vector3(-417*side-100,385,-194+99)*Vector3(0.045,0.021,0.045)
	check(weather.impact_point(46,0,0.5,0.5).is_equal_approx(first),"Erster Blitzabschnitt")
	check(weather.impact_point(119,3,0,16383.0/16384).is_equal_approx(last),"Letzter Blitzabschnitt")
	var saved := car.flight.steering_slot
	var slots := car.flight.road_slots
	car.flight.road_slots = PackedInt32Array([46,45,46,46])
	car.flight.steering_slot = -46
	check(drive.weather_slot()==-46,"Nebenweg bleibt bei geteilter Hinterachse bestätigt")
	car.flight.road_slots = slots
	car.flight.steering_slot = saved
	weather.strike(first)
	check(weather.sparks.size()==8,"Acht bewegte Funken")
	var sparks := weather.sparks[0]
	var velocity := sparks.velocity
	var width := sparks.width
	var smoke := weather.mist.clouds.filter(func(p): return p.kind==301)
	check(smoke.size()==4 and smoke[0].page==768 and smoke[0].map_width()==100,"Vier dunkle Rauchwolken")
	var start := weather.frame
	var flash := weather.flash_enabled
	for tick in 6:
		weather.advance(car,(start+tick)/36.0,PackedInt32Array())
		check(weather.remaining==6-tick and weather.bolt.visible,"Sechs Blitzbilder")
		weather.flash_enabled = true
		check(is_equal_approx(weather.tint().a,[0.4,0.8,0.4,0.0,0.5,0.5][tick]),"Blitzhelligkeit")
		weather.flash_enabled = false
		check(is_equal_approx(weather.tint().a,weather.precipitation.amount*0.01),"Ohne Aufhellung")
		weather.flash_enabled = flash
		if tick==1:
			check(sparks.offset==velocity and sparks.width==width-614,"Bewegung vor Luftwiderstand")
			check(sparks.velocity==Vector3i(int(velocity.x*993.0/1024),velocity.y-153,int(velocity.z*993.0/1024)),"Funkenflug")
	weather.advance(car,(start+6)/36.0,PackedInt32Array())
	check(not weather.bolt.visible and weather.sparks.size()==8,"Funken nach Blitzende")
	weather.advance(car,(start+15)/36.0,PackedInt32Array())
	check(weather.sparks.is_empty() and smoke[0].map_width()==160 and smoke[0].tile()==2,"Rauch nach Funkenende")
	check(weather.marks.size()==1 and weather.marks[0].w==15,"Einschlagspur nach Funkenende")
	weather.advance(car,(start+49)/36.0,PackedInt32Array())
	check(weather.marks.size()==1 and weather.marks[0].w==49,"Letzter Schritt der Spur")
	weather.advance(car,(start+50)/36.0,PackedInt32Array())
	check(not weather.mist.clouds.has(smoke[0]) and weather.marks.is_empty(),"Blitzrauch und Spur entfernt")
	# A strike was recorded on the Windows road after the crossing jump.
	for slot in [45,46,84,94,106,119,120,-46]:
		weather.advance(car,0,PackedInt32Array())
		weather.random.seed = 0 # First sample is 38/16384.
		weather.advance(car,1.0/36,PackedInt32Array([slot]))
		check(weather.bolt.visible==Rain.active(0,slot),"Blitzfreigabe in Abschnitt %d" % slot)
	weather.advance(car,0,PackedInt32Array())
	check(weather.marks.is_empty(),"Keine Altspuren beim Neustart")

func capture_storm() -> void:
	var weather := drive.weather
	var at := drive.car.position-drive.car.basis.z*5
	at.y -= drive.car.height
	weather.strike(at)
	var start := weather.frame
	for tick in [0,1,3,8]:
		weather.advance(drive.car,(start+tick)/36.0,PackedInt32Array())
		drive._process(0.0)
		await process_frame
		await process_frame
		capture("gewitter-%d"%tick)
	check(drive.weather_tint.size==Vector2(root.get_visible_rect().size),"Wetter im ganzen Bild")

func drops() -> void:
	var trails := drive.trails
	trails.clear()
	var speed := Vector3.RIGHT*20
	for code in [-1,0,1,5,7,36,46,80,110]:
		trails.wet_tyre(code,Vector3.ZERO,speed)
	trails.wet_tyre(6,Vector3.ZERO,Vector3.RIGHT)
	check(trails.spray.is_empty(),"Kein Spritzwasser bei Schritttempo oder auf trockener Straße")
	for code in [6,16,26]:
		trails.wet_tyre(code,Vector3.ZERO,speed)
	check(trails.spray.size()==6,"Zwei Tropfen pro nasser Ecke")
	var drop := trails.spray[0]
	check(drop.point(1).y>0 and drop.point(1).x>0 and drop.point(10).y<drop.velocity.y*10,"Flugbahn")
	for i in 200:
		trails.wet_tyre(6,Vector3.ZERO,speed)
	check(trails.spray.size()==200,"Begrenzte Tropfenliste")
	trails.advance(61.0/36)
	check(trails.spray.is_empty(),"Tropfen entfernt")

func drive_through_water(index: int, mirror: bool) -> void:
	var point: Vector3 = {
		0: Vector3(-47.58,-5.271,178.605),
		2: Vector3(-195.255,-39.417,181.695),
		3: Vector3(119.22,-23.625,179.07)
	}[index]
	if mirror:
		point.x *= -1
	var yaw := drive.level.nearest_frame(point).basis.get_euler().y
	drive.spawn(8)
	drive.car.reset_at(point+Vector3.UP*(drive.car.height+0.07),20,yaw)
	drive.camera.reset(yaw)
	drive.camera.ground_y = point.y
	drive.set_physics_process(true)
	drive.set_process(true)
	for tick in 36:
		await physics_frame
	drive.set_physics_process(false)
	print("Spritzwasser ",index," | Spiegel ",mirror," | Tropfen ",drive.trails.spray.size())
	check(drive.trails.spray.size()>20,"Wasserkontakt in Fahrt")
	if not folder.is_empty() and not mirror:
		await process_frame
		await process_frame
		capture("spritzwasser-"+str(index))
	drive.set_process(false)

func inspect(index: int, mirror: bool) -> void:
	check(drive.choose(index,mirror),"Strecke")
	# Keep a random strike during the spray test from overlapping the
	# manually triggered strike whose individual particles we count.
	drive.weather.random.seed = 77
	if index in [0,2,3]:
		drive.weather.enabled = false
		await drive_through_water(index,mirror)
		drive.weather.enabled = true
		drive.level.clock = 0
		drive.weather.precipitation.advance(0,0)
	drive.spawn(8)
	var level := drive.level
	var rain := drive.weather.precipitation
	check(not rain.showers,"Keine zusätzlichen Schauer in Classic")
	if index in [0,4]:
		rain.rng.seed = 77
		rain.seed_volume()
	if index==0:
		storm(mirror)
	var wet := 0
	var at := Vector3.INF
	var yaw := 0.0
	var target := 0
	for i in level.surfaces.size():
		if level.surfaces[i] in [6,16,26]:
			wet += 1
	for point in level.centers:
		if index not in [0,1,4]:
			break
		yaw = level.nearest_frame(point).basis.get_euler().y
		drive.car.flight.measure(point,yaw,1,true)
		var slots := drive.car.flight.road_slots
		if slots.size()==4 and slots[0]==slots[1] and Rain.active(index,slots[0]) and slots[0]>0 and (index!=4 or slots[0]==46):
			target = slots[0]
			at = point
			break
	check(wet==[32,0,8,6,0,0,0][index],"Wasserflächen "+str(wet))
	check((rain.sound!=null)==(index in [0,1]),"Abschnittsklang")
	print(level.TITLES[index]," | Spiegel ",mirror," | Nass ",wet," | Abschnitt ",target)
	if index not in [0,1,4]:
		rain.advance(120,60)
		check(rain.amount==0 and rain.pairs.is_empty(),"Kein Niederschlag")
		return
	check(at.is_finite(),"Testabschnitt gefunden")
	if not at.is_finite():
		return
	drive.car.reset_at(at+Vector3.UP*(drive.car.height+0.07),0,yaw)
	drive.car.freeze = true
	drive.car.reset_physics_interpolation()
	drive.car.flight.measure(at,yaw,1,true)
	drive.camera.reset(yaw)
	drive.camera.ground_y = at.y
	drive._advance_course(4,false)
	check(rain.section==target and rain.amount==(0 if index==1 else 50),"Abschnitt aus beiden Hinterrädern")
	if rain.sound:
		rain.mix(false,false)
		check(rain.sound.playing and rain.volume==30000,"Schleife läuft")
		rain.mix(false,true)
		check(rain.sound.stream_paused,"Pause")
		rain.mix(false,false)
		check(not rain.sound.stream_paused,"Fortsetzen")
	if not folder.is_empty() and not mirror and index in [0,4]:
		await process_frame
		await process_frame
		drive._process(0.1)
		drive.camera.reset_physics_interpolation()
		await process_frame
		await process_frame
		var count := rain.batch.get_surface_count()
		check(count>0,"Wetter im Sichtfeld")
		var file := "regen" if index==0 else "schnee"
		capture(file)
		var after := root.get_texture().get_image().get_data()
		rain.hide()
		await process_frame
		await process_frame
		RenderingServer.force_draw()
		var before := root.get_texture().get_image().get_data()
		var changed := 0
		for i in range(0,after.size(),4):
			if before[i]!=after[i] or before[i+1]!=after[i+1] or before[i+2]!=after[i+2]:
				changed += 1
		print(file," | Pixel ",changed)
		check(changed>12,"Sichtbarer Niederschlag")
		rain.show()
		if index==0:
			await capture_storm()
	rain.advance(146,0)
	check(rain.amount==(0 if index==1 else 49),"Ausblenden")
	rain.advance(260,0)
	rain.mix(false,false)
	check(rain.amount==0 and (not rain.sound or not rain.sound.playing),"Trocken und still")
	rain.advance(0,0)
	check(rain.frame==0 and rain.offset==Vector3.ZERO,"Neustart")

func start_drive(mode: String) -> void:
	var config := ConfigFile.new()
	config.set_value("start","variant",mode)
	config.save("user://weather-test-start.cfg")
	drive = RegionalWeather.new()
	drive.race.save_path = "user://weather-test.cfg"
	root.add_child(drive)
	drive.set_physics_process(false)
	drive.set_process(false)

func snow_showers() -> void:
	start_drive("eigen")
	drive.variants.extras.weather = "original"
	for night in [false,true]:
		drive.race.config.set_value("night","4",night)
		for mirror in [false,true]:
			check(drive.choose(4,mirror),"Schneestrecke")
			var snow := drive.weather.precipitation
			check(snow.showers!=null,"Schauer in Eigen")
			if not snow.showers:
				continue
			var shader := snow.showers.material_override as ShaderMaterial
			check(shader.get_shader_parameter("night")==night,"Flockenfarbe")
			check(shader.get_shader_parameter("mirror")==snow.mirror,"Windrichtung")
			var centres: PackedVector2Array = shader.get_shader_parameter("centres")
			var state := snow.rng.state
			for slot in [35,60,83]:
				var at := drive.level.route[slot]
				check(centres.has(Vector2(at.x,at.z)),"Schauer über der Fahrbahn")
			var edge := centres[0]
			for centre in centres:
				if centre.y<edge.y:
					edge = centre
			drive.camera.position = Vector3(edge.x,18,edge.y)
			drive.camera.rotation = Vector3(-PI/2,0,0)
			drive.camera.reset_physics_interpolation()
			snow.advance(144,35)
			snow.draw_weather(drive.camera,true)
			check(snow.amount==50 and snow.showers.visible and shader.get_shader_parameter("clock")==4.0,
				"Zusätzliche Flocken zur Wetterzeit")
			snow.advance(180,35)
			drive.camera.position.z = edge.y-100
			snow.draw_weather(drive.camera,true)
			check(not snow.showers.visible and shader.get_shader_parameter("clock")==4.0,
				"Kein Shader-Update außerhalb der Schauer")
			drive.camera.position.z = edge.y-74
			drive.camera.rotation = Vector3.ZERO
			drive.camera.reset_physics_interpolation()
			snow.draw_weather(drive.camera,true)
			check(not snow.showers.visible,"Schauer hinter der Kamera")
			drive.camera.rotation.y = PI
			drive.camera.reset_physics_interpolation()
			snow.draw_weather(drive.camera,true)
			check(snow.showers.visible and shader.get_shader_parameter("clock")==5.0,
				"Sichtbarer Rand des Schauers mit aktueller Wetterzeit")
			check(state==snow.rng.state,"Schauer ohne Einfluss auf den Wetterzufall")
			if not folder.is_empty():
				await compare_showers(snow,night,mirror)
			snow.draw_weather(drive.camera,false)
			check(not snow.showers.visible,"Übersicht ohne Schauer")
			snow.advance(0,0)
			snow.draw_weather(drive.camera,true)
			check(not snow.showers.visible,"Trockener Neustart")
	for preset in ["clear","rain","snow"]:
		drive.variants.extras.weather = preset
		check(drive.choose(4),"Wetterwechsel")
		check((drive.weather.precipitation.showers!=null)==(preset=="snow"),"Wettervorgabe "+preset)
	check(drive.choose(2) and not drive.weather.precipitation.showers,"Keine Schauer auf der Insel mit Schneevorgabe")
	drive.variants.extras.weather = "original"
	check(drive.choose(Drive.Level.GERMANY),"Autobahnland mit Höhenwetter")
	var mountain := drive.shower
	var flakes := mountain.flakes.showers
	mountain.update_weather(116*mountain.Y,144,true,drive.camera)
	check(flakes.visible,"Schneeschauer bei der Burg")
	mountain.update_weather(0,180,true,drive.camera)
	check(not flakes.visible and flakes.material_override.get_shader_parameter("clock")==4.0,
		"Schneeschauer im Tal ausgeschaltet")
	mountain.update_weather(116*mountain.Y,216,true,drive.camera)
	check(flakes.visible and flakes.material_override.get_shader_parameter("clock")==6.0,
		"Schneeschauer wieder zur aktuellen Wetterzeit")
	drive.queue_free()
	await process_frame

func compare_showers(snow: Rain, night: bool, mirror: bool) -> void:
	for slot in [35,44,60,67,83]:
		drive.camera.position = drive.level.route[slot]+Vector3.UP*18
		drive.camera.rotation = Vector3(-PI/2,0,0)
		drive.camera.reset_physics_interpolation()
		snow.advance(snow.frame+1,slot)
		snow.draw_weather(drive.camera,true)
		await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image().get_data()
		snow.showers.hide()
		await RenderingServer.frame_post_draw
		var changed := image!=root.get_texture().get_image().get_data()
		check(changed==(slot in [35,60,83]),"Lokaler Schauer bei %d, Nacht %s, Spiegel %s"%[slot,night,mirror])

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		folder = args[0]
	for i in range(-130,131):
		check(Rain.active(0,i)==(i>=46 and i<=119),"Regen")
		check(Rain.active(1,i)==(absi(i) in range(1,30)),"USA")
		check(Rain.active(4,i)==(absi(i) in range(29,100)),"Schnee")
	start_drive("classic")
	drops()
	for index in 7:
		for mirror in [true,false]:
			await inspect(index,mirror)
	drive.queue_free()
	await process_frame
	if Drive.Level.native():
		await snow_showers()
	OS.delay_msec(300)
	print("Wetter | Fehler ",failures)
	quit(1 if failures else 0)
