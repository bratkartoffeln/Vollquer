extends Resource
## Samples are shared by all emitters with the same PLC sound number.
const Level = preload("level.gd")
@export_storage var origins := PackedVector2Array()
@export_storage var kinds := PackedInt32Array()
@export_storage var markers := PackedInt32Array()
@export_storage var clips: Array[AudioStreamWAV] = []

func read_file(path: String) -> bool:
	if not FileAccess.file_exists(path) or FileAccess.get_size(path)>8388608:
		return false
	var raw := FileAccess.get_file_as_bytes(path)
	if raw.size()<12 or raw.slice(0,4).get_string_from_ascii()!="VQA1":
		return false
	var count := raw.decode_u32(4)
	var total := raw.decode_u32(8)
	var cursor := 12+20*count
	if count>2048 or total>100 or cursor>raw.size():
		return false
	var samples: Dictionary[int,AudioStreamWAV] = {}
	for i in total:
		if cursor+16>raw.size():
			return false
		var id := raw.decode_u32(cursor)
		var size := raw.decode_u32(cursor+4)
		var end := raw.decode_u32(cursor+8)
		var mode := raw.decode_u32(cursor+12)
		cursor += 16
		if id>=100 or samples.has(id) or size<2 or size>524288 or cursor+size>raw.size() \
				or end<1 or end>size or mode not in [1,2]:
			return false
		var clip := AudioStreamWAV.new()
		clip.format = AudioStreamWAV.FORMAT_8_BITS
		clip.mix_rate = 11025
		clip.loop_mode = mode
		clip.loop_end = end
		clip.data = raw.slice(cursor,cursor+size)
		cursor += size
		samples[id] = clip
	if cursor!=raw.size():
		return false
	origins.clear()
	kinds.clear()
	markers.clear()
	clips.clear()
	for i in count:
		var j := 12+i*20
		var id := raw.decode_u32(j)
		var kind := raw.decode_u32(j+4)
		var moving := raw.decode_u32(j+8)
		var pos := Vector2(raw.decode_float(j+12),raw.decode_float(j+16))
		if not samples.has(id) or not pos.is_finite() or moving>1 or (kind!=400+id and kind!=357):
			return false
		origins.append(pos)
		markers.append(kind)
		kinds.append(kind if moving or kind==357 else 0)
		clips.append(samples[id])
	return true

class Accent:
	var player := AudioStreamPlayer.new()
	var locations := PackedVector2Array()
	var level: float
	var radius: float
	var inside := false
	var next := -INF
	var loop: bool

	func mix(listeners: PackedVector3Array, muted: bool, clock: float) -> void:
		var distance_sq := radius*radius
		for at in listeners:
			var ear := Vector2(at.x,at.z)
			for point in locations:
				distance_sq = minf(distance_sq,point.distance_squared_to(ear))
		var near := distance_sq<radius*radius
		if muted or not near:
			if inside:
				player.stop()
		else:
			var gain := 1.0-sqrt(distance_sq)/radius
			player.volume_linear = level*smoothstep(0,1,gain)
			if not player.playing and (loop or (not inside and clock>=next)):
				player.play()
				next = clock+25.0
		inside = near and not muted

class Mixer:
	# Optional local additions. Older conversions still have their original sound bank.
	static func extra(name: String) -> AudioStreamWAV:
		var file := name+".wav"
		if Level.native():
			return load("res://assets/"+file) if ResourceLoader.exists("res://assets/"+file) else null
		var path := Level.path(0).get_base_dir().path_join(file)
		if FileAccess.file_exists(path) and FileAccess.get_size(path)<524288:
			return AudioStreamWAV.load_from_file(path)
		return null

	# 0x42aac0..0x42abf4. Horizontal distance in whole map units.
	static func gain(offset: Vector2) -> float:
		var units := Vector2i(offset.abs()/0.045)
		return maxf(0,1.0-Vector2(units).length()/1500.0)

	var points := PackedVector2Array()
	var actors: Array[Level.Moving] = []
	var voices: Array[AudioStreamPlayer] = []
	var scale := PackedFloat32Array()
	var accents: Dictionary[String,Accent] = {}
	var silent := false

	func accent(parent: Node, name: String, point: Vector2, gain: float, radius: float, loop: bool) -> void:
		if not accents.has(name):
			var clip := extra(name)
			if not clip:
				return
			var source := Accent.new()
			source.level = gain
			source.radius = radius
			source.loop = loop
			if loop:
				clip = clip.duplicate()
				clip.loop_mode = AudioStreamWAV.LOOP_PINGPONG if name=="snowjet" else AudioStreamWAV.LOOP_FORWARD
				clip.loop_end = mini(roundi(clip.get_length()*clip.mix_rate),5570 if name=="snowjet" else 35839)
			source.player.stream = clip
			parent.add_child(source.player)
			accents[name] = source
		accents[name].locations.append(point)

	func bind(parent: Node, level: Level) -> void:
		for source in accents.values():
			source.player.stop()
			source.player.queue_free()
		accents.clear()
		for voice in voices:
			voice.stop()
			voice.queue_free()
		voices.clear()
		actors.clear()
		scale.clear()
		points.clear()
		var base := Level.path(level.course_index).get_basename()
		var bank: Resource
		if Level.native():
			var path: String = "res://geometry/"+Level.FILES[level.course_index]+"_audio.res"
			if not ResourceLoader.exists(path):
				return
			bank = load(path)
		else:
			bank = load("res://tracks/course_audio.gd").new()
			if not bank.read_file(base+".vqa"):
				return
		var used := {}
		for i in bank.origins.size():
			var point: Vector2 = bank.origins[i]
			if level.reflected:
				point.x *= -1
			var actor: Level.Moving
			if bank.kinds[i]:
				for candidate in level.actors:
					if candidate.kind==bank.kinds[i] and not used.has(candidate):
						actor = candidate
						used[actor] = true
						break
			var player := AudioStreamPlayer.new()
			player.stream = bank.clips[i]
			parent.add_child(player)
			voices.append(player)
			actors.append(actor)
			points.append(point)
			scale.append(1.0 if level.course_index==4 and i<2 else 0.75)
			# Additional sound design at existing lift, wind, forge and traffic markers.
			var id: int = bank.markers[i] if i<bank.markers.size() else 0
			if level.course_index==4 and id==404:
				accent(parent,"bells",point,0.19,42,false)
			elif level.course_index==4 and id==402 and not accents.has("yodel"):
				accent(parent,"yodel",point,0.18,68,false)
			elif (level.course_index==1 and id==405) or (level.course_index==6 and id==400):
				accent(parent,"city",point,0.15,65,true)
		if level.course_index==4:
			for i in level.sources.size():
				if level.source_types[i]==353:
					var at := level.sources[i]
					accent(parent,"snowjet",Vector2(at.x,at.z),0.26,36,true)

	func mix(listeners: PackedVector3Array, muted: bool, obstacles: bool, clock: float) -> void:
		if muted and silent:
			return
		silent = muted
		for source in accents.values():
			source.mix(listeners,muted,clock)
		for i in voices.size():
			var point := points[i]
			var actor := actors[i]
			var volume := 0.0
			if not muted and (not actor or obstacles):
				if actor:
					point = Vector2(actor.position.x,actor.position.z)
				for at in listeners:
					# Keep room for truncation to whole map units at 67.5 m.
					if absf(point.x-at.x)<68 and absf(point.y-at.z)<68:
						volume = maxf(volume,gain(point-Vector2(at.x,at.z)))
			var player := voices[i]
			if volume<=0:
				if player.playing:
					player.stop()
				continue
			# Leave headroom for overlapping sources and the motors.
			player.volume_linear = volume*scale[i]*0.32
			if not player.playing:
				player.play(fposmod(clock,player.stream.get_length()))
