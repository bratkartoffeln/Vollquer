extends RefCounted
## Local weather sources from PLC and POS. Movement and animation use
## integer 1/1024 map units, with one update per 36 Hz effects tick.
const Moving = preload("moving.gd")
const Level = preload("level.gd")
const SCALE := Vector3(0.045,0.021,0.045)
const REACH := 3500*0.045
const CAPACITY := 200
const LONGEST := 150

class Source:
	var kind: int
	var origin: Vector3
	var actor: Moving
	var counter := 0

	func _init(id: int, point: Vector3, moving: Moving = null) -> void:
		kind = id
		origin = point
		actor = moving

	func point() -> Vector3:
		return actor.position if actor else origin

	# 0x42ac79 and following. Draw a new threshold on every attempt.
	func due(sample: float) -> bool:
		counter += 1
		var threshold := 2+3*sample
		match kind:
			302: threshold = 1+sample
			353: threshold = 3+4*sample
			358: threshold = 10+10*sample
			359: threshold = 15+15*sample
		if counter<=threshold:
			return false
		counter = 0
		return true

class Puff:
	var kind: int
	var origin: Vector3
	var offset := Vector3i.ZERO
	var velocity := Vector3i.ZERO
	var width: int
	var growth: int
	var age := 0
	var life := 50
	var rate := 163
	var tile_start := 0
	var page := 640

	func _init(id: int) -> void:
		kind = id
		match kind:
			302:
				page = 512
				rate = 271
				life = 30
			351:
				page = 768
			353:
				rate = 51
				life = 100
				tile_start = 3
			358:
				rate = 53
				life = 150
			359:
				page = 768
				rate = 40
				life = 150

	func tile() -> int:
		return tile_start+((age*rate)>>10)

	func point() -> Vector3:
		return origin+Vector3(offset)*SCALE/1024

	func map_width() -> float:
		return width/1024.0

	func step() -> void:
		age += 1
		offset += velocity
		width += growth
		if kind==353:
			# Move first. Truncate both signs toward zero, including Z.
			velocity.x = int(velocity.x*1013.0/1024)
			velocity.z = int(velocity.z*1013.0/1024)
			velocity.y -= 102

var sources: Array[Source] = []
var clouds: Array[Puff] = []
var random := RandomNumberGenerator.new()
var mirror := 1

func setup(level: Level) -> void:
	mirror = -1 if level.reflected else 1
	for i in level.sources.size():
		var id := level.source_types[i]
		if id in [351,353,358,359]:
			sources.append(Source.new(id,level.sources[i]))
	for actor in level.actors:
		if actor.kind in [302,304,351]:
			sources.append(Source.new(actor.kind,actor.rest,actor))

func _value(low: int, high: int) -> int:
	return random.randi_range(low*1024,high*1024-1)

func emit(source: Source) -> Puff:
	var puff := Puff.new(source.kind)
	puff.origin = source.point()
	puff.width = _value(150,300) if source.kind in [302,358,359] else _value(100,200)
	puff.growth = _value(2,3) if source.kind in [358,359] else _value(2,4)
	match source.kind:
		302:
			puff.offset = Vector3i(random.randi_range(-75,74),0,random.randi_range(-75,74))*1024
			puff.velocity.y = random.randi_range(512,1023)
			puff.growth = _value(3,6)
		304,351:
			var rise := 1 if source.kind==304 else 2
			puff.velocity = Vector3i(random.randi_range(-511,511),_value(rise,rise+2),random.randi_range(-511,511))
		353:
			puff.velocity = Vector3i(_value(0,2),_value(3,4),_value(-9,-7))
		358:
			puff.offset = Vector3i(_value(0,40),_value(0,10),_value(0,40))
			puff.velocity.y = _value(2,3)
		359:
			puff.offset = Vector3i(_value(-75,75),_value(0,10),_value(-75,75))
			puff.velocity.y = _value(1,2)
	puff.offset.x *= mirror
	puff.velocity.x *= mirror
	return puff

func clear() -> void:
	clouds.clear()
	for source in sources:
		source.counter = 0

# 0x4303c3. Texture 5, eight dark smoke cells, 50 effects ticks.
func lightning(at: Vector3, rise: int) -> void:
	if clouds.size()>=CAPACITY:
		return
	var puff := Puff.new(301)
	puff.origin = at
	puff.velocity.y = rise
	puff.page = 768
	puff.width = 100*1024
	puff.growth = 4*1024
	puff.rate = 153
	clouds.append(puff)

func advance(first: int, last: int, driver: Vector3, enabled: bool) -> void:
	if sources.is_empty() and clouds.is_empty():
		return
	if last<first or last-first>LONGEST:
		clear()
	for tick in range(maxi(first+1,last-LONGEST+1),last+1):
		for i in range(clouds.size()-1,-1,-1):
			var puff := clouds[i]
			if puff.age+1>=puff.life:
				clouds.remove_at(i)
			else:
				puff.step()
		for source in sources:
			if source.actor and (not source.actor.visible or not enabled):
				continue
			if not source.due(random.randf()):
				continue
			var cloud := emit(source)
			# 0x434360 checks a square around the driver, irrespective of height.
			var d := cloud.point()-driver
			if absf(d.x)<REACH and absf(d.z)<REACH and clouds.size()<CAPACITY:
				clouds.append(cloud)

func obscured(at: Vector3) -> bool:
	for puff in clouds:
		if puff.kind in [353,358,359] and puff.point().distance_squared_to(at)<25:
			return true
	return false
