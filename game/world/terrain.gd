extends RefCounted
## Unsigned 2 cm samples cover elevations above 655 m in the Thüringer Wald.
const TILE := 250.0
const STEP := TILE/16
const DATUM := 190.0
var offset: Vector2
var grid: Vector2i
var heights := PackedByteArray()
var grades := {}

func _init(at: Vector2, dimensions: Vector2i) -> void:
	offset = at
	grid = dimensions

func _rise(point: Vector2) -> float:
	var uv := point*(64.0/TILE)
	var p := Vector2i(uv.floor())
	var t := uv-Vector2(p)
	var a: float = grades.get(p,0.0)
	if t==Vector2.ZERO:
		return a
	return lerpf(lerpf(a,grades.get(p+Vector2i.RIGHT,0.0),t.x),
			lerpf(grades.get(p+Vector2i.DOWN,0.0),grades.get(p+Vector2i.ONE,0.0),t.x),t.y)

# Uniform cubic B-splines keep the slope continuous at each sample row.
# Otherwise a car leaving a steep riverbank can launch at a tile seam.
static func _smooth(a: float,b: float,c: float,d: float,t: float) -> float:
	return ((a+4*b+c)+t*(3*(c-a)+t*(3*(a-2*b+c)+t*(3*(b-c)+d-a))))/6

func _row(y: int, x: int, t: float) -> float:
	var first := 2*grid.x*clampi(y,0,grid.y-1)
	var i := first+2*x
	return _smooth(heights.decode_u16(maxi(first,i-2)),heights.decode_u16(i),heights.decode_u16(i+2),
			heights.decode_u16(mini(first+2*(grid.x-1),i+4)),t)

func sample(point: Vector2, origin := Vector2.ZERO) -> float:
	var p := ((point+origin-offset)/STEP).clamp(Vector2.ZERO,Vector2(grid-Vector2i.ONE))
	var c := Vector2i(p).min(grid-Vector2i(2,2))
	var f := p-Vector2(c)
	return _smooth(_row(c.y-1,c.x,f.x),_row(c.y,c.x,f.x),_row(c.y+1,c.x,f.x),
			_row(c.y+2,c.x,f.x),f.y)*0.02-DATUM+_rise(point+origin)
