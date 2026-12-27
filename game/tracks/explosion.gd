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

var sources: Array[Vector3] = []
var started: Array[int] = []
var pieces: Array[Piece] = []
var sprites: Array[Sprite] = []
var random := RandomNumberGenerator.new()
var clock := 0
var fraction := 0.0

func clear() -> void:
	sources.clear()
	started.clear()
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
	return int((random.randf()*span+start)*1024)/1024.0

func _piece(center: Vector3, velocity: Vector3, life: int, gravity: int, burning := false, color := 0) -> void:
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
	piece.spin = Vector3(_draw_value(100,-50),_draw_value(100,-50),_draw_value(100,-50))*PI/1800
	piece.triangle = PackedVector3Array([
		Vector3(random.randi_range(8,12),0,0),
		Vector3(-random.randi_range(4,8),0,-random.randi_range(4,8)),
		Vector3(-random.randi_range(4,8),0,random.randi_range(4,8))])
	pieces.append(piece)

# 0x426109. Lightning and geysers throw a single smoking triangle.
func strike(at: Vector3) -> void:
	var velocity := Vector3(_draw_value(4,-2),_draw_value(3,3),_draw_value(4,-2))
	_piece(at+Vector3.UP*5*SCALE.y,velocity,30,460)

# 0x4242da. Approximate the mean axle displacement at 72 Hz using
# the horizontal velocity of the pair at the contact point.
func collision(at: Vector3, drift: Vector3) -> void:
	var step := drift.slide(Vector3.UP)/(72*SCALE.x)
	for i in 6:
		var velocity := Vector3(_draw_value(6,-3),_draw_value(3,3),_draw_value(6,-3))
		_piece(at+Vector3.UP*5*SCALE.y,step+velocity,15,614)

# 0x42b734. The funnel ejects debris independently of vehicle hits.
func whirlwind(at: Vector3) -> void:
	if random.randi_range(0,9)!=1:
		return
	var offset := Vector3(random.randi_range(-50,49),random.randi_range(200,299),random.randi_range(-50,49))
	var velocity := Vector3(_draw_value(20,-10),_draw_value(5,5),_draw_value(20,-10))
	_piece(at+offset*SCALE,velocity,60,460,false,random.randi_range(4,10))

func impact(at: Vector3, water: bool) -> void:
	if water or count()>=CAPACITY:
		return
	# Place the source five height units above the chassis datum.
	var center := at+Vector3.UP*5*SCALE.y
	sources.append(center)
	started.append(clock)
	_sprite(BOOM,center,Vector3.ZERO,550,0,614,26)
	for i in 15:
		if count()>=CAPACITY:
			break
		var velocity := Vector3(_draw_value(12,-6),_draw_value(5,5),_draw_value(12,-6))
		_piece(center,velocity,PIECE_LIFE,358,true)
	_emit(center,0)

func _emit(center: Vector3, age: int) -> void:
	# 0x42f1b1 emits secondary bursts at 1,3,...,19. The chance of
	# lingering smoke falls from 20 percent to almost zero by step 80.
	if age<20 and age%2:
		var offset := Vector3(_draw_value(100,-50),_draw_value(20,0),_draw_value(100,-50))
		_sprite(BOOM,center+offset*SCALE,Vector3.ZERO,_draw_value(300,250),0,614,26)
	if random.randf()>0.8+0.0025*age:
		# Unlike the secondary bursts the tiny offset here is already fixed-point.
		var shift := Vector3(_draw_value(40,-20),0,_draw_value(40,-20))/1024
		var rise := Vector3(_draw_value(2,-1),_draw_value(4,2),_draw_value(2,-1))
		_sprite(DARK,center+shift*SCALE,rise,300,2,102,79)

signal tiny(at: Vector3)
var sound_rng := RandomNumberGenerator.new()

func _step(smoke: bool) -> void:
	clock += 1
	for i in range(sprites.size()-1,-1,-1):
		if clock-sprites[i].born>=sprites[i].life:
			sprites.remove_at(i)
	while started and clock-started[0]>=SOURCE_LIFE:
		started.pop_front()
		sources.pop_front()
	for i in sources.size():
		_emit(sources[i],clock-started[i])
	for piece in pieces:
		if random.randf()>0.85:
			var point := piece.point(clock-piece.born-1)
			if not piece.burning:
				# 0x42fe35 writes one fixed-point unit, without the
				# multiplication by 1024 used for a burning fragment.
				if smoke:
					# Only the coloured debris from a funnel uses page 4.
					var kind := DUST if piece.color_index>0 else DARK
					_sprite(kind,point,Vector3.UP/1024,50,2,409,19)
				continue
			var before := sprites.size()
			_sprite(EMBER,point,Vector3.UP*_draw_value(1,1),50,2,256,28)
			# 0x42ffdc. Keep the extra sound draw independent of the visuals.
			if sprites.size()>before and sound_rng.randf()*24<2:
				tiny.emit(point)
	for i in range(pieces.size()-1,-1,-1):
		if clock-pieces[i].born>=pieces[i].life:
			pieces.remove_at(i)

func advance(dt: float, smoke := true) -> void:
	fraction += dt
	while fraction>=STEP-1e-8:
		fraction -= STEP
		if count():
			_step(smoke)
		else:
			clock = 0
