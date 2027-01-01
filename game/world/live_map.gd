extends RefCounted
## Optional local OSM producer. Each tile worker owns its own HTTP client.
## The session and coverage never change while a city is being driven.
var session := ""
var window := Rect2i()

static func _get_bytes(path: String) -> PackedByteArray:
	var client := HTTPClient.new()
	if client.connect_to_host("127.0.0.1",8946)!=OK:
		return PackedByteArray()
	var sent := false
	var result := PackedByteArray()
	var deadline := Time.get_ticks_msec()+5000
	while Time.get_ticks_msec()<deadline:
		if client.poll()!=OK:
			break
		match client.get_status():
			HTTPClient.STATUS_CONNECTED:
				if sent or client.request(HTTPClient.METHOD_GET,path,[])!=OK:
					break
				sent = true
			HTTPClient.STATUS_CONNECTING, HTTPClient.STATUS_REQUESTING:
				OS.delay_msec(1)
			HTTPClient.STATUS_BODY:
				var size := client.get_response_body_length()
				if client.get_response_code()!=200 or size<=0 or size>4194304:
					break
				var chunk := client.read_response_body_chunk()
				if chunk.is_empty():
					OS.delay_msec(1)
				result.append_array(chunk)
				if result.size()==size:
					return result
			_:
				break
	return PackedByteArray()

func connect_map(bounds: Rect2i) -> Array:
	var payload := _get_bytes("/world")
	if payload.is_empty():
		return []
	var info: Variant = JSON.parse_string(payload.decompress_dynamic(8388608,FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	if not info is Dictionary or info.get("format")!=5 or not info.get("session") is String \
			or not info.session.is_valid_int() or not info.get("window") is Array or info.window.size()!=4 \
			or not info.get("grades") is Array or info.grades.size()%3:
		return []
	var rect := Rect2i(info.window[0],info.window[1],info.window[2],info.window[3])
	if not rect.has_area() or not bounds.encloses(rect):
		return []
	window = rect
	session = info.session
	return info.grades

func read(id: Vector2i) -> PackedByteArray:
	return _get_bytes("/world/%s/%d/%d" % [session,id.x,id.y])
