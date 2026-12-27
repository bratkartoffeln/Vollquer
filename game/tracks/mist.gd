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

	func point(motion := NAN) -> Vector3:
		if not actor:
			return origin
		if not is_finite(motion) or actor.route.is_empty():
			return actor.position
		# Sample the emitter at the effects tick, not at the later
		# physics frame that happens to present it.
		var phase := fmod(motion*actor.frames_per_second,actor.route.size())
		var i := int(phase)
		return actor.route[i].lerp(actor.route[mini(i+1,actor.route.size()-1)],phase-i)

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

	# 0x42ac56 and 0x42aeaa gate exhaust and avalanche dust.
	# The funnel at 0x42b540 and the mist sources have no such gate.
	func visible(smoke: bool) -> bool:
		return smoke or kind not in [301,304,351]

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
signal debris(at: Vector3, velocity: Vector3, spin: Vector3, color: int)
var random := preload("classic_random.gd").new()
var mirror := 1

func setup(level: Level) -> void:
	mirror = -1 if level.reflected else 1
	for i in level.sources.size():
		var id := level.source_types[i]
		if id in [351,353,358,359]:
			sources.append(Source.new(id,level.sources[i]))
	for actor in level.actors:
		if actor.kind in [304,351]:
			sources.append(Source.new(actor.kind,actor.rest,actor))
	# Type 302 is in a separate pass after all regular PLC emitters.
	for actor in level.actors:
		if actor.kind==302:
			sources.append(Source.new(actor.kind,actor.rest,actor))

# Draw in Windows order. Random.fixed truncates signed velocities
# toward zero. Offsets added before truncating a map coordinate use floor.
func emit(source: Source, motion := NAN) -> Puff:
	var puff := Puff.new(source.kind)
	puff.origin = source.point(motion)
	match source.kind:
		302:
			puff.offset = Vector3i(int(random.sample()*150)-75,0,int(random.sample()*150)-75)*1024
			puff.velocity.y = random.fixed(0.5,0.5)
		304,351:
			var rise := 1 if source.kind==304 else 2
			puff.velocity = Vector3i(random.fixed(-0.5,1),random.fixed(rise,2),random.fixed(-0.5,1))
		353:
			puff.velocity = Vector3i(random.fixed(0,2),random.fixed(3,1),random.fixed(-9,2))
		358:
			puff.offset = Vector3i(random.fixed(0,40),random.fixed(0,10),random.fixed(0,40))
			puff.velocity.y = random.fixed(2,1)
		359:
			puff.offset = Vector3i(int(random.sample()*150*1024)-75*1024,random.fixed(0,10),
				int(random.sample()*150*1024)-75*1024)
			puff.velocity.y = random.fixed(1,1)
	puff.width = random.fixed(150,150) if source.kind in [302,358,359] else random.fixed(100,100)
	puff.growth = random.fixed(3,3) if source.kind==302 else random.fixed(2,1 if source.kind in [358,359] else 2)
	puff.offset.x *= mirror
	puff.velocity.x *= mirror
	return puff

# 0x42b734 tests for a fragment even on ticks without a dust cloud.
# Consume its draws in both views. Only one view owns the physical piece.
func _whirlwind(at: Vector3) -> void:
	if int(random.sample()*10)!=1:
		return
	# 0x42b787 adds the signed POS height before truncating. This
	# matters on custom courses whose funnel is below -200 units.
	var x := (int(random.sample()*100)-50)*mirror
	var y := int(roundi(at.y/SCALE.y)+200+random.sample()*100)
	var offset := Vector3(x,0,int(random.sample()*100)-50)
	var origin := at+offset*SCALE
	origin.y = y*SCALE.y
	var velocity := Vector3(random.fixed(-10,20)*mirror,random.fixed(5,5),random.fixed(-10,20))/1024
	var spin := Vector3(random.fixed(-50,100),random.fixed(-50,100),random.fixed(-50,100))/1024
	debris.emit(origin,velocity,spin*PI/1800,4+int(random.sample()*7))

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

func advance(first: int, last: int, driver: Vector3, enabled: bool, motion := NAN, smoke := true) -> void:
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
			# 0x42ac56 and 0x42aeaa skip even the counter and RNG draw.
			if not smoke and source.kind in [304,351]:
				continue
			if source.due(random.sample()):
				var cloud := emit(source,motion)
				# 0x434360 checks a square around the driver, irrespective of height.
				var d := cloud.point()-driver
				if absf(d.x)<REACH and absf(d.z)<REACH and clouds.size()<CAPACITY:
					clouds.append(cloud)
			if source.kind==302:
				_whirlwind(source.point(motion))

func obscured(at: Vector3) -> bool:
	for puff in clouds:
		if puff.kind in [353,358,359] and puff.point().distance_squared_to(at)<25:
			return true
	return false
