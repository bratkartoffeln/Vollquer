extends Node2D
## Local to the race viewport. The same altitude envelope drives the
## wet road, including when a second player is still down in the valley.
const Y := 0.021/0.045
var snow := 0.0
var flakes := PackedVector2Array()
var strength := 0.0
var clock := -1.0
var streaks := PackedVector2Array()
var seeds := PackedVector3Array()

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3803
	for i in 288:
		seeds.append(Vector3(rng.randf(),rng.randf(),rng.randf_range(.55,1.35)))
	streaks.resize(2*seeds.size())
	flakes.resize(2*seeds.size())
	z_index = -1

static func intensity(height: float) -> float:
	return smoothstep(53,76,height)*(1.0-smoothstep(98,111,height))

static func snowfall(y: float) -> float:
	return smoothstep(97,111,y/Y)

func update_weather(y: float,time: float,enabled: bool) -> void:
	var last := strength+snow
	snow = snowfall(y) if enabled else 0.0
	strength = intensity(y/Y) if enabled else 0.0
	visible = strength+snow>.001
	if visible and (clock!=time or last!=strength+snow):
		clock = time
		queue_redraw()

func _draw() -> void:
	var span := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO,span),Color(.095,.16,.22,.21*strength))
	draw_rect(Rect2(Vector2.ZERO,span),Color(.61,.72,.84,.105*snow))
	var i := 0
	for s in seeds:
		var t := clock*s.z
		var point := span*Vector2(fposmod(s.x-.21*t,1),fposmod(s.y+1.39*t,1))
		streaks[i] = point
		streaks[i+1] = point+Vector2(-.18,1)*span.y*.019*s.z
		if snow>0:
			var drift := .017*sin(t*1.6+s.x*19)
			var flake := span*Vector2(fposmod(s.x+.038*t+drift,1),fposmod(s.y+.156*t,1))
			var size := span.y*.003*s.z
			flakes[i] = flake
			flakes[i+1] = flake+Vector2(size*.2,size)
		i += 2
	if strength>0:
		draw_multiline(streaks,Color(.81,.91,.98,.48*strength))
	if snow>0:
		draw_multiline(flakes,Color(.96,.98,1,.85*snow),maxf(1,span.y*.0027))
