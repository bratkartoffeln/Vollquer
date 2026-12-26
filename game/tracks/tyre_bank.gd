extends Resource
## Local archive conversion. Store signed PCM and preserve the loop intro.
@export var rolling_hz := PackedInt32Array()
@export var skid_hz := PackedInt32Array()
@export var skid_volume := PackedInt32Array()
@export var samples: Array[AudioStreamWAV] = []

func read_file(path: String) -> bool:
	if not FileAccess.file_exists(path) or FileAccess.get_size(path)>524288:
		return false
	return decode(FileAccess.get_file_as_bytes(path))

func decode(raw: PackedByteArray) -> bool:
	if raw.size()<124 or raw.slice(0,4).get_string_from_ascii()!="VQR1":
		return false
	var offset := 124
	var loops: Array[AudioStreamWAV] = []
	for i in 30:
		if raw.decode_u32(4+i*4)>(44100 if i<20 else 65536):
			return false
	for i in 7:
		if raw.size()<offset+16:
			return false
		var size := raw.decode_u32(offset)
		var start := raw.decode_u32(offset+4)
		var end := raw.decode_u32(offset+8)
		var mode := raw.decode_u32(offset+12)
		offset += 16
		if size>65536 or offset+size>raw.size() or start>=end or end>size or mode not in [1,2]:
			return false
		var stream := AudioStreamWAV.new()
		stream.format = AudioStreamWAV.FORMAT_8_BITS
		stream.mix_rate = 22050
		stream.loop_begin = start
		stream.loop_end = end
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD if mode==1 else AudioStreamWAV.LOOP_PINGPONG
		stream.data = raw.slice(offset,offset+size)
		loops.append(stream)
		offset += size
	if offset!=raw.size():
		return false
	rolling_hz = raw.slice(4,44).to_int32_array()
	skid_hz = raw.slice(44,84).to_int32_array()
	skid_volume = raw.slice(84,124).to_int32_array()
	samples = loops
	return true
