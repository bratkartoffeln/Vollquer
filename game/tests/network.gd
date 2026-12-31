extends "res://tests/course.gd"
## Launch twice with -- --host PORT and -- --guest PORT. Only binds loopback.
const Main = preload("../classic/main.gd")
const Network = preload("../classic/network.gd")
const Race = Network.Race
const Link = Network.Link
var host := false
var deadline := 0

func press(menu, code: Key, character := 0) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.unicode = character
	event.pressed = true
	menu.handle(event)

func reject() -> void:
	check(Link.local("127.0.0.1") and Link.local("192.168.10.5") and Link.local("172.16.0.3"),"LAN-Adressen")
	check(not Link.local("8.8.8.8") and not Link.local("10.0.300.2") and not Link.local(""),"Fremde Adressen")
	var socket := Link.new()
	socket.hosting = true
	socket.lobby_packet(PackedByteArray([Link.HELLO,Link.VERSION,11,65]))
	check(not socket.joined and not socket.failure.is_empty(),"Unbekannter Wagen")
	var client := Link.new()
	client.lobby_packet(PackedByteArray([Link.GRID,Link.VERSION,8,1,1,1,1,1,1,1,65]))
	check(not client.joined and not client.failure.is_empty(),"Unbekannte Strecke")
	var state := Network.State.new()
	check(not state.accept(PackedByteArray([0,1])),"Kurzes Paket")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	reject()
	if args.size()<2:
		quit(int(failures!=0))
		return
	host = args[0]=="--host"
	var port := int(args[1])
	var full := args.has("--lap")
	var abort := args.has("--abort")
	var island := args.has("--island")
	var snow := args.has("--snow")
	var lightning := args.has("--storm")
	var germany := args.has("--germany")
	if args.size()>2 and not args[2].begins_with("--"):
		folder = args[2]
	set_meta("classic_started",true)
	change_scene_to_file("res://classic/main.tscn")
	await scene_changed
	var game := current_scene as Main
	game.race.laps = 1
	game.race.obstacles = island or lightning or snow or germany
	if island or snow or germany:
		game.race.unlock = 2
		game.race.track = 7 if germany else (4 if snow else 5)
	game.race.skill = 2
	game.preferences.names[0] = "BUS" if host else "CAR"
	game.race.slot = 0 if host else 4
	var menu := game.front
	menu.lobby.port = port
	for code in [KEY_DOWN,KEY_ENTER,KEY_DOWN,KEY_ENTER]:
		press(menu,code)
	check(menu.page==menu.NETWORK,"Netzwerkmenü")
	if host:
		menu.lobby.address = "127.0.0.1"
	else:
		press(menu,KEY_DOWN)
		for c in "127.0.0.1":
			press(menu,c.unicode_at(0),c.unicode_at(0))
	await process_frame
	await process_frame
	capture("auswahl")
	press(menu,KEY_ENTER)
	check(menu.network and menu.page==menu.CARS,"Fahrzeugwahl")
	check(menu.selection_skill()==("PROFI" if host else ""),"Nur der Host kennt die Rennstufe bei der Wagenwahl")
	press(menu,KEY_ENTER)
	if host:
		check(menu.page==menu.COURSES,"Streckenwahl")
		press(menu,KEY_ENTER)
	var link: Link = menu.lobby.link
	print("WARTEN ",link.address," ",port," ",link.failure)
	deadline = Time.get_ticks_msec()+15000
	while not link.joined and not link.failure and Time.get_ticks_msec()<deadline:
		await process_frame
	if not link.joined:
		printerr("LOBBY ",link.failure)
		quit(1)
		return
	check(link.players==PackedStringArray(["BUS","CAR"]),"Beide Namen")
	var expected := 7 if germany else (4 if snow else (5 if island else 0))
	check(link.grid==[expected,0,4,1,island or lightning or snow or germany,2,Race.SINGLE],"Wagen, Strecke, Runden und Gegnerklasse")
	if host:
		await create_timer(0.3).timeout
		capture("lobby")
		press(menu,KEY_ENTER)
	await scene_changed
	var pair := current_scene as Network
	if not pair:
		quit(1)
		return
	var seat := int(not host)
	var player := pair.players[seat]
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		check(player.frame_ready and player.camera.position.y>player.car.position.y,
				"Lokale Kamera über dem Startfeld")
		check(pair.clock==0 and not pair.ready_to_race and player.race.light==0
				and player.race.countdown==player.race.duration,"Erstes Ampelbild vor der LAN-Freigabe")
	check(pair.local_seat==seat and pair.players.size()==2 and pair.field.cars.size()==6,"Sechs Fahrzeuge")
	check(pair.views[seat].size==Vector2i(1280,720) and not player.hud.panel.split,"Volles Sichtfeld")
	var fps_key := InputEventKey.new()
	fps_key.pressed = true
	fps_key.keycode = KEY_F
	pair._unhandled_input(fps_key)
	check(pair.fps.is_visible_in_tree() and not pair.request_reset,"FPS nur auf dem lokalen Bildschirm")
	pair._unhandled_input(fps_key)
	var initial := pair.players[1].car.position
	var line := pair.field.line
	var progress := Network.Field.FIRST_ROW
	var max_dist := 0.0
	var seen := 0
	var next_report := 10
	var last_progress := 0.0
	var check_at := 6.0
	var sample := false
	var forced := false
	var boosted := false
	var flipped := false
	var exploded := false
	var placed := false
	var captured := false
	var moved := false
	var struck := false
	var saw_bolt := false
	var buried := false
	var rejoined := false
	var burst := false
	var rival_buried := false
	deadline = Time.get_ticks_msec()+(270000 if full else 45000)
	while is_instance_valid(pair) and Time.get_ticks_msec()<deadline:
		await physics_frame
		if not is_instance_valid(pair) or pair.ending:
			break
		if not pair.ready_to_race:
			continue
		if snow and player.race.state==Race.RUNNING:
			var guest := pair.players[1]
			if host and not placed and player.race.time>2.2:
				placed = true
				var rock := guest.level.actors.filter(func(a): return a.kind==304)[0] as Network.Drive.Moving
				guest._avalanche(rock)
				pair.field.react(2,304,rock)
			if guest.returning and guest.returning.avalanche and not guest.car.visible:
				buried = true
				burst = burst or guest.returning.burst_sent
				if not pair.field.cars[2].visible:
					rival_buried = rival_buried or host or bool(pair.replica.snow_mask & (1<<2))
				check(guest.returning.blast==null,"Kein Feuerball in der Lawine")
			if buried and guest.car.visible:
				rejoined = true
		elif lightning and player.race.state==Race.RUNNING:
			var guest := pair.players[1]
			if host and not placed and player.race.time>2.2:
				placed = true
				var at := guest.car.position-Vector3.UP*guest.car.height
				guest.car.systems.shield_until = 0
				for driver in pair.players:
					driver.weather.strike(at)
			if player.weather.remaining>0:
				saw_bolt = true
				check(pair.players[0].weather.bolt.transform.is_equal_approx(guest.weather.bolt.transform),"Beide Blitzmodelle")
			if guest.flipping and guest.hud.info=="Blitztreffer!":
				struck = true
		elif not island and not snow and not germany and not full and not abort and not moved and player.race.time>1:
			for prop in pair.players[0].level.actors:
				if prop.kind==154:
					if host and not placed:
						placed = true
						prop.thrown = true
						prop.travel = Vector3(8,12,4)
					moved = prop.position.distance_to(prop.rest)>0.5
					break
		if island and player.race.state==Race.RUNNING:
			if host and not placed and player.race.time>2.2:
				place_island(pair)
				placed = true
			flipped = flipped or (pair.players[0].flipping and pair.players[0].car.systems.explosions==0
					and pair.players[0].hud.info=="Geysir!")
			exploded = exploded or (pair.players[1].returning!=null and pair.players[1].car.systems.explosions==1
					and pair.players[1].hud.info=="Vulkankugel getroffen")
			if not captured and flipped and exploded and player.race.time>=2.55:
				captured = true
				capture("geysir" if host else "vulkan")
		if full and pair.field.race_clock>=next_report:
			print("ZEIT ",next_report," Distanz ",roundi(progress)," von ",roundi(line.length)," | ",player.car.position," | ",pair.field.finish_times)
			next_report += 10
		max_dist = maxf(max_dist,pair.players[1].car.position.distance_to(initial))
		if pair.players[1].car.systems.launches>0:
			boosted = true
		if player.race.state==Race.RUNNING and pair.clock%2==0:
			var car := player.car
			progress = line.project(car.position,progress)
			if full and player.race.time>=check_at:
				if progress<last_progress+5:
					print("R bei ",progress)
					var reset := InputEventKey.new()
					reset.pressed = true
					reset.physical_keycode = KEY_R
					pair._unhandled_input(reset)
				last_progress = progress
				check_at += 5
			# The timber chute runs alongside the sawmill. Once a test
			# driver takes it, aim along that route until the merge.
			var mask := line.player_mask if germany else 0
			var ahead := line.move(progress,clampf(car.linear_velocity.slide(Vector3.UP).length()*0.48,8,24),mask)
			var target := (line.at(ahead,mask)-car.position).slide(Vector3.UP)
			var error := (-car.basis.z.slide(Vector3.UP)).signed_angle_to(target,Vector3.UP)
			pedals(1,0,clampf(-error*3.1+car.angular_velocity.y*0.17,-1,1))
			seen |= 1<<clampi(int(progress*4/line.length),0,3)
			if (not full and not host and player.race.time<0.25) or (full and player.race.time>5 and car.systems.energy>=100 and absf(error)<0.18):
				Input.action_press("boost")
			else:
				Input.action_release("boost")
			if not sample and player.race.time>2:
				sample = true
				if host:
					var state := Network.State.new()
					var packet := Network.State.encode(pair,pair.clock)
					check(state.accept(packet) and not state.accept(packet),"Doppelter Rennstand")
					check(not pair._receive(PackedByteArray([Link.CONTROL,255,255,255,255,255])),"Ungültige Eingabe")
				if germany and not host:
					var main := pair.players[0].level.get_node("Attractions") as Network.Drive.Attractions
					var guest := player.level.get_node("Attractions") as Network.Drive.Attractions
					check(main.convoy.remote.size()==Network.State.Convoy.FRAME_SIZE
							and main.convoy.snapshot()==guest.convoy.snapshot(),"Verkehr in der Ansicht des LAN-Gasts")
				capture("fahrt")
				print("FAHRT ",player.car.position," ",pair.field.order," ",pair.players[1].car.systems.launches)
				if host and abort:
					pair._leave()
					break
			if not full and host and not forced and player.race.time>(6 if island or snow else 4):
				forced = true
				pair.field.order.assign([1,0,2,3,4,5])
				for i in 6:
					pair.field.finish_times[i] = 4.1+i*0.1
				for i in [1,0]:
					pair.players[i].race.time = 4.1-i*0.1
					pair.players[i].race.complete_lap()
		if pair.results.visible and pair.board.age>5.7:
			break
	pedals(0,0,0)
	Input.action_release("boost")
	if abort:
		check(not is_instance_valid(pair) or pair.ending,"Abbruch im Rennen")
		if not current_scene is Main:
			await scene_changed
		await verify_menu(link)
		return
	if not is_instance_valid(pair) or not pair.results.visible:
		printerr("KEIN ZIEL ",link.failure," ",max_dist," ",seen," ",progress)
		quit(1)
		return
	check(sample and max_dist>20,"Gast fährt")
	check(full or boosted,"Nitro des Gasts")
	if snow:
		check(buried and rival_buried and burst and rejoined,"Lawinenfahrt und Rückkehr auf beiden Rechnern")
	elif island:
		print("ISLAND Salto ",flipped," Explosion ",exploded)
		check(flipped and exploded,"Geysir und Vulkankugel auf beiden Rechnern")
	elif lightning:
		print("GEWITTER Blitz ",saw_bolt," Salto ",struck)
		check(saw_bolt and struck and not player.weather.bolt.visible,"Synchroner Blitztreffer")
	elif germany:
		check(player.level.course_index==7 and player.hud.minimap.track==7,"Gast und Host auf Autobahnland")
	elif not full:
		check(moved,"Bewegtes Hütchen auf beiden Rechnern")
	check(not full or seen==15,"Vier Streckenviertel")
	check(pair.field.finish_times[0]>0 and pair.field.finish_times[1]>0,"Beide Zieleinfahrten")
	print("ZIEL ",pair.field.order," ",pair.field.finish_times.slice(0,2))
	capture("ziel")
	var local := pair.players[0].race
	var button := InputEventKey.new()
	button.pressed = true
	button.keycode = KEY_TAB
	pair._unhandled_input(button)
	var view := local.result_camera
	button.keycode = KEY_ASCIICIRCUM
	pair._unhandled_input(button)
	await process_frame
	check(view!=Race.FOLLOW and local.result_camera==view and local.table_hidden and pair.results.visible,
		"Lokale Zielansicht bleibt bei Netzwerkaktualisierung erhalten")
	pair._unhandled_input(button)
	check(not local.table_hidden,"Lokale Tabelle wieder sichtbar")
	if host:
		await create_timer(0.4).timeout
		pair._leave()
	await scene_changed
	await verify_menu(link)

func verify_menu(link: Link) -> void:
	check(current_scene is Main,"Rückkehr ins Menü")
	if not host:
		check(current_scene.front.page==Main.Menu.NETWORK and not link.failure.is_empty(),"Verbindungsende")
	unload_current_scene()
	await create_timer(0.35).timeout
	print("Netzwerk | Fehler ",failures)
	quit(1 if failures else 0)

func place_island(pair: Network) -> void:
	# Stage two simultaneous contacts. The regular physics step determines both outcomes.
	var first := pair.players[0]
	var second := pair.players[1]
	first.last_contact = first.weather.vents[0].position
	first.car.reset_at(first.last_contact+Vector3.UP*first.car.height,8)
	first.car.systems.shield_until = 0
	first.level.clock = 41.0/36-1.0/Engine.physics_ticks_per_second
	for rock in second.level.actors:
		if rock.kind!=300:
			continue
		rock.move(second.race.motion_time(),0)
		second.car.reset_at(rock.position+Vector3.UP*second.car.height)
		second.car.systems.shield_until = 0
		second.last_contact = second.level.lips[1]
		second.takeoff = second.car.position
		second._depart(1,Vector3.FORWARD*50)
		break
