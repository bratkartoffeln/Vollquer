extends RefCounted
## Windows events 3, 4 and 5. All distances below use map units until rendering.
const STEP := 1.0/36
const SCALE := Vector3(0.045,0.021,0.045)
const CAPACITY := 200
const PIECE_LIFE := 60
const SOURCE_LIFE := 80
enum { BOOM, DARK, EMBER, DUST }

class Sprite:
	var kind: int
	var origin: Vector3
	var velocity: Vector3
	var width: float
	var growth: int
	var rate: int
	var life: int
	var born: int

	func tile(age: int) -> int:
		return (age*rate)>>10

	func point(age: int) -> Vector3:
		return origin+velocity*age*SCALE

class Piece:
	var origin: Vector3
	var velocity: Vector3
	var spin: Vector3
	var born: int
	var life := PIECE_LIFE
	var gravity := 358
	var burning := false
	var color_index := 0
	var triangle: PackedVector3Array

	func point(age: int) -> Vector3:
		# 0x430194 advances the position before updating the velocity.
		var fall := gravity/1024.0*age*(age-1)*0.5
		return origin+(velocity*age-Vector3.UP*fall)*SCALE

class Source:
	var center: Vector3
	var born: int
	var lift := PackedFloat64Array()

var sources: Array[Source] = []
var pieces: Array[Piece] = []
var sprites: Array[Sprite] = []
var collision_random := preload("classic_random.gd").new(1)
var clock := 0
var fraction := 0.0

func clear() -> void:
	sources.clear()
	pieces.clear()
	sprites.clear()
	clock = 0
	fraction = 0

func count() -> int:
	return sources.size()+pieces.size()+sprites.size()

func _sprite(kind: int, point: Vector3, velocity: Vector3, width: float, growth: int, rate: int, life: int) -> void:
	if count()>=CAPACITY:
		return
	var puff := Sprite.new()
	puff.born = clock
	puff.kind = kind
	puff.origin = point
	puff.velocity = velocity
	puff.width = width
	puff.growth = growth
	puff.rate = rate
	puff.life = life
	sprites.append(puff)

func _draw_value(span: int, start: int) -> float:
	return collision_random.fixed(start,span)/1024.0

func _piece(center: Vector3, velocity: Vector3, life: int, gravity: int, burning := false, color := 0, spin := Vector3.INF) -> void:
	# Windows rolls all six components before asking for a free slot.
	if not spin.is_finite():
		spin = Vector3(_draw_value(100,-50),_draw_value(100,-50),_draw_value(100,-50))*PI/1800
	if count()>=CAPACITY:
		return
	var piece := Piece.new()
	piece.born = clock
	piece.origin = center
	piece.velocity = velocity
	piece.life = life
	piece.gravity = gravity
	piece.burning = burning
	piece.color_index = color
	piece.spin = spin
	pieces.append(piece)

# 0x42fc89 builds the triangle on the first update of event 5,
# after all the fragments have received their velocity and spin.
func _triangle(piece: Piece) -> void:
	var rng := collision_random
	piece.triangle = PackedVector3Array([
		Vector3(8+int(5*rng.sample()),0,0),
		Vector3(-4-int(5*rng.sample()),0,-4-int(5*rng.sample())),
		Vector3(-4-int(5*rng.sample()),0,4+int(5*rng.sample()))])

# 0x426109. Lightning and geysers throw a single smoking triangle.
func strike(at: Vector3) -> void:
	var velocity := Vector3(_draw_value(4,-2),_draw_value(3,3),_draw_value(4,-2))
	_piece(at+Vector3.UP*5*SCALE.y,velocity,30,460)

# 0x4242da..0x4244c0. Truncate after adding both cars' motion.
# Unlike a strike, the origin is the mean chassis height without a lift.
func collision(at: Vector3, axle_step: Vector3) -> void:
	var rng := collision_random
	for i in 6:
		var velocity := Vector3(rng.fixed(axle_step.x-3,6),rng.fixed(3,3),
				rng.fixed(axle_step.z-3,6))/1024
		_piece(at,velocity,15,614)

func whirlwind(at: Vector3, velocity: Vector3, spin: Vector3, color: int) -> void:
	_piece(at,velocity,60,460,false,color,spin)

func impact(at: Vector3, water: bool) -> Source:
	if water or count()>=CAPACITY:
		return null
	# Place the source five height units above the chassis datum.
	var center := at+Vector3.UP*5*SCALE.y
	var source := Source.new()
	source.center = center
	source.born = clock
	sources.append(source)
	_sprite(BOOM,center,Vector3.ZERO,550,0,614,26)
	for i in 15:
		var velocity := Vector3(_draw_value(12,-6),_draw_value(5,5),_draw_value(12,-6))
		_piece(center,velocity,PIECE_LIFE,358,true)
	_emit(source,0)
	return source

func _emit(source: Source, age: int) -> void:
	var center := source.center
	# 0x42f1b1 emits secondary bursts at 1,3,...,19. The chance of
	# lingering smoke falls from 20 percent to almost zero by step 80.
	if age<20 and age%2:
		var offset := Vector3(_draw_value(100,-50),_draw_value(20,0),_draw_value(100,-50))
		_sprite(BOOM,center+offset*SCALE,Vector3.ZERO,_draw_value(300,250),0,614,26)
	if collision_random.sample()>0.8+0.0025*age:
		# Unlike the secondary bursts the tiny offset here is already fixed-point.
		var shift := Vector3(floorf(40*collision_random.sample()-20),0,
				floorf(40*collision_random.sample()-20))/1024
		var rise := Vector3(_draw_value(2,-1),_draw_value(4,2),_draw_value(2,-1))
		_sprite(DARK,center+shift*SCALE,rise,300,2,102,79)

	# 0x42f436 also draws at age 20, when the amplitude reaches zero.
	if age<=20:
		source.lift.append((20-age)*collision_random.sample()*25)

signal tiny(at: Vector3)

func _step(smoke: bool) -> void:
	clock += 1
	for i in range(sprites.size()-1,-1,-1):
		if clock-sprites[i].born>=sprites[i].life:
			sprites.remove_at(i)
	for piece in pieces:
		if piece.triangle.is_empty():
			_triangle(piece)
		if collision_random.sample()>0.85:
			var point := piece.point(clock-piece.born-1)
			if not piece.burning:
				# 0x42fe35 writes one fixed-point unit, without the
				# multiplication by 1024 used for a burning fragment.
				collision_random.sample() # int(1+sample) is always one.
				if smoke:
					# Only the coloured debris from a funnel uses page 4.
					var kind := DUST if piece.color_index>0 else DARK
					_sprite(kind,point,Vector3.UP/1024,50,2,409,19)
				continue
			var before := sprites.size()
			_sprite(EMBER,point,Vector3.UP*_draw_value(1,1),50,2,256,28)
			# 0x42ffdc draws only after a successful allocation.
			if sprites.size()>before and collision_random.sample()*24<2:
				tiny.emit(point)
	for i in range(pieces.size()-1,-1,-1):
		if clock-pieces[i].born>=pieces[i].life:
			pieces.remove_at(i)

	# The first update of the newly allocated fragments belongs to
	# their source tick. Only then does the next source tick begin.
	while sources and clock-sources[0].born>=SOURCE_LIFE:
		sources.pop_front()
	for source in sources:
		_emit(source,clock-source.born)

func advance(dt: float, smoke := true) -> void:
	fraction += dt
	while fraction>=STEP-1e-8:
		fraction -= STEP
		if count():
			_step(smoke)
		else:
			clock = 0
