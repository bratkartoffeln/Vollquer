extends RefCounted
const Link = preload("lan.gd")
const Art = preload("option_art.gd")
const Fleet = preload("../tracks/fleet.gd")
var link: Link
var hosting := true
var choices := PackedStringArray()
var address := ""
var port := Link.PORT
var picture: ImageTexture
var previous := ""

func open(menu) -> void:
	choices = Link.addresses()
	address = choices[0]
	menu.page = menu.NETWORK
	menu.row = 0

func cancel(menu) -> void:
	if link:
		link.close()
		link = null
	menu.page = menu.MULTI
	menu.row = 1
	menu.network = false

func handle(menu, code: Key, event: InputEvent) -> void:
	if code==KEY_ESCAPE:
		menu.sound("2_no")
		cancel(menu)
	elif link:
		if code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			if link.failure:
				cancel(menu)
			elif hosting and link.joined:
				link.start()
	elif code in [KEY_UP,KEY_DOWN]:
		menu.row = 1-menu.row
		address = choices[0] if menu.row==0 else ""
		menu.sound("1_flip")
	elif code in [KEY_LEFT,KEY_RIGHT] and menu.row==0:
		address = choices[posmod(choices.find(address)+(1 if code==KEY_RIGHT else -1),choices.size())]
	elif code in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
		if not Link.local(address):
			menu.sound("2_no")
			return
		hosting = menu.row==0
		menu.network = true
		menu.sound("0_sel")
		menu.open_setup(false,false)
	elif menu.row==1:
		if code in [KEY_BACKSPACE,KEY_DELETE]:
			address = address.left(-1)
		elif event is InputEventKey and address.length()<15:
			var c := String.chr(event.unicode) if event.unicode>0 else ""
			if c in [",","."] or code in [KEY_PERIOD,KEY_KP_PERIOD]:
				address += "."
			elif c.length()==1 and c in "0123456789":
				address += c
	menu.queue_redraw()

func wait_for_player(menu) -> void:
	link = Link.new()
	link.port = port
	var race = menu.race
	link.grid = [race.track,race.slot,0,race.laps,race.obstacles,race.skill,race.SINGLE]
	link.open(hosting,address,menu.host.preferences.names[0],race.slot)
	menu.page = menu.NETWORK
	menu.row = 0

func advance(menu) -> void:
	if not link or link.failure:
		return
	for packet in link.poll():
		link.lobby_packet(packet)
	if link.running:
		var tree: SceneTree = menu.get_tree()
		tree.set_meta("lan",link)
		tree.set_meta("duel",link.grid)
		link = null
		tree.change_scene_to_file("res://classic/network.tscn")

func draw(menu, zoom: float) -> void:
	var rows := ["SPIEL HOSTEN","BEITRETEN"]
	var line := "IP %s" % address
	var note := "ADRESSE WbHLEN" if menu.row==0 else "HOST-IP EINGEBEN"
	var selected: int = menu.row
	if link:
		selected = -1
		rows = ["NETZWERKSPIEL"]
		note = "WARTE AUF SPIELER" if hosting else "VERBINDE MIT HOST..."
		if link.joined:
			var grid := link.grid
			rows = [menu.course_labels[grid[0]]+"  "+str(grid[3])+" R.",
				link.players[0]+"  "+Art.name_label(menu.host.fleet.names[Fleet.ORDER[grid[1]]]),
				link.players[1]+"  "+Art.name_label(menu.host.fleet.names[Fleet.ORDER[grid[2]]])]
			note = "ENTER ZUM STARTEN" if hosting else "WARTE AUF HOST"
		if link.failure:
			rows = ["NETZWERKSPIEL"]
			line = "ESC ZURhCK"
			note = link.failure
	var key := str([rows,selected,line,note])
	if not menu.separate_buttons() and previous!=key:
		previous = key
		var art = menu.host.preferences.art
		var page: Image = art.picture(art.column(0,55,rows,selected,false))
		var help: Image = art.picture(art.column(0,120,[line,note],-1,true))
		page.blend_rect(help,Rect2i(0,0,320,200),Vector2i.ZERO)
		picture = ImageTexture.create_from_image(page)
	menu.plate(menu.images.front,Vector2.ZERO,Rect2(0,0,320,60))
	if menu.separate_buttons():
		preload("lettering.gd").column(menu,0,55,rows,selected)
		preload("lettering.gd").column(menu,0,120,[line,note],-1,true)
	else:
		menu.draw_texture_rect(picture,menu.SCREEN,false)
	if not link:
		for i in 2:
			menu.boxes.append(Rect2(menu.SCREEN.position+Vector2(70,63+i*19)*zoom,Vector2(180,19)*zoom))
	elif link.failure or (hosting and link.joined):
		menu.boxes.append(Rect2(menu.SCREEN.position+Vector2(45,147)*zoom,Vector2(230,19)*zoom))
