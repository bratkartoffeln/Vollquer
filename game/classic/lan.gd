extends RefCounted
## One private IPv4 race. Only the host simulates vehicles and accepts commands.
## A length-prefixed byte stream avoids deserializing remote objects or resources.
const PORT := 34142
const VERSION := 6 # Longer motorway, 18-bit distances for cars and lorries.
const MAX_PACKET := 2064 # Includes the message type and 28 traffic records.
const TIMEOUT := 10000
const LOAD_TIMEOUT := 120000 # The other machine may still be compiling its first shaders.
enum {HELLO, GRID, START, READY, CONTROL, SNAPSHOT, LEAVE, PROP}
var server: TCPServer
var socket: StreamPeerTCP
var hosting := false
var joined := false
var running := false
var failure := ""
var last_packet := 0
var pending := PackedByteArray()
var outgoing := PackedByteArray()
var players := PackedStringArray(["PL1","PL2"])
var grid := [0,0,0,3,true,0,0]
var weather_seed := 0
var address := ""
var port := PORT

static func local(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ":" in ip:
		return false
	var parts := ip.split(".")
	return parts[0] in ["127","10"] or ip.begins_with("192.168.") or (
		parts[0]=="172" and int(parts[1])>=16 and int(parts[1])<=31)

static func addresses() -> PackedStringArray:
	var list := PackedStringArray()
	for ip in IP.get_local_addresses():
		if local(ip) and not ip.begins_with("127.") and not list.has(ip):
			list.append(ip)
	list.append("127.0.0.1")
	return list

static func initials(name: String) -> String:
	var alias := ""
	for c in name.to_upper():
		if c in "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789":
			alias += c
	return alias.left(3) if alias else "PLR"

func close(reason := "") -> void:
	if server:
		server.stop()
		server = null
	if socket:
		socket.disconnect_from_host()
		socket = null
	if not failure:
		failure = reason
	running = false

func open(host: bool, ip: String, name: String, slot: int) -> void:
	hosting = host
	address = ip
	players[int(not host)] = initials(name)
	grid[1 if host else 2] = slot
	if not local(ip):
		close("LAN-ADRESSE PRUEFEN")
		return
	if hosting:
		server = TCPServer.new()
		if server.listen(port,ip)!=OK:
			close("HOST NICHT BEREIT")
		return
	socket = StreamPeerTCP.new()
	last_packet = Time.get_ticks_msec()
	if socket.connect_to_host(ip,port)!=OK:
		close("KEINE VERBINDUNG")
	else:
		send(HELLO,PackedByteArray([VERSION,slot])+players[1].to_ascii_buffer())

func send(kind: int, data := PackedByteArray()) -> void:
	if not socket:
		return
	var size := data.size()+1
	if size>MAX_PACKET or outgoing.size()+size+2>MAX_PACKET*16:
		close("VERBINDUNG ZU LANGSAM")
		return
	outgoing.append_array(PackedByteArray([size&255,size>>8,kind]))
	outgoing.append_array(data)
	_flush()

func _flush() -> void:
	if outgoing.is_empty() or socket.get_status()!=StreamPeerTCP.STATUS_CONNECTED:
		return
	var sent := socket.put_partial_data(outgoing)
	if sent[0]!=OK:
		close("VERBINDUNG GETRENNT")
	else:
		outgoing = outgoing.slice(sent[1])

func poll(timeout_ms := TIMEOUT) -> Array[PackedByteArray]:
	var packets: Array[PackedByteArray] = []
	if server and server.is_connection_available():
		socket = server.take_connection()
		server.stop()
		server = null
		if not socket or not local(socket.get_connected_host()):
			close("NUR LOKALES NETZ")
			return packets
		last_packet = Time.get_ticks_msec()
	if not socket:
		return packets
	socket.poll()
	var status := socket.get_status()
	if status not in [StreamPeerTCP.STATUS_CONNECTING,StreamPeerTCP.STATUS_CONNECTED]:
		close("VERBINDUNG GETRENNT" if joined else "KEINE VERBINDUNG")
		return packets
	if (running or not joined) and Time.get_ticks_msec()-last_packet>timeout_ms:
		close("ZEIT ABGELAUFEN")
		return packets
	if status==StreamPeerTCP.STATUS_CONNECTING:
		return packets
	socket.set_no_delay(true)
	_flush()
	if not socket:
		return packets
	var size := mini(socket.get_available_bytes(),MAX_PACKET*8)
	if size>0:
		var chunk := socket.get_partial_data(size)
		if chunk[0]!=OK:
			close("EMPFANGSFEHLER")
			return packets
		pending.append_array(chunk[1])
	var at := 0
	while pending.size()-at>=2:
		var length := pending.decode_u16(at)
		if length<1 or length>MAX_PACKET:
			close("DATENFEHLER")
			break
		if pending.size()-at<length+2:
			break
		var packet := pending.slice(at+2,at+2+length)
		at += length+2
		last_packet = Time.get_ticks_msec()
		if packet[0]==LEAVE:
			close("SPIELER GETRENNT")
			break
		packets.append(packet)
	pending = pending.slice(at)
	return packets

func lobby_packet(packet: PackedByteArray) -> void:
	if hosting and not joined and packet[0]==HELLO and packet.size() in [4,5,6] and packet[1]==VERSION and packet[2]<11:
		players[1] = initials(packet.slice(3).get_string_from_ascii())
		grid[2] = int(packet[2])
		weather_seed = randi()&0xffffff
		joined = true
		var offer := PackedByteArray([VERSION,grid[0],grid[1],grid[3],int(grid[4]),grid[5],
				weather_seed&255,(weather_seed>>8)&255,weather_seed>>16])
		send(GRID,offer+players[0].to_ascii_buffer())
	elif not hosting and not joined and packet[0]==GRID and packet.size() in [11,12,13] and packet[1]==VERSION \
			and packet[2]<preload("../tracks/level.gd").course_count() and packet[3]<11 \
			and packet[4]>=1 and packet[4]<=9 and packet[5]<=1 and packet[6]<=3:
		players[0] = initials(packet.slice(10).get_string_from_ascii())
		grid = [int(packet[2]),int(packet[3]),grid[2],int(packet[4]),bool(packet[5]),int(packet[6]),0]
		weather_seed = packet[7]+(packet[8]<<8)+(packet[9]<<16)
		joined = true
	elif not hosting and joined and packet[0]==START and packet.size()==1:
		running = true
	else:
		close("VERSION PRUEFEN")

func start() -> void:
	if hosting and joined and socket:
		running = true
		send(START)
