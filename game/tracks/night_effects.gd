extends RefCounted
## Local to one night viewport. Read the sprite clocks without
## advancing the simulation or consuming any of the collision RNG.
const Level = preload("level.gd")
const Trails = preload("trails.gd")
const EffectView = preload("effect_view.gd")
const MAX_FLASHES := 8
const MAX_STARS := 32
var flashes := PackedVector4Array()
var stars := PackedVector4Array()

# Two lens heights followed by the deck at 0, 4, ... 20 m. Follow the
# last supported deck through gaps instead of picking up a lower road.
func profile(level: Level, view: Transform3D, front: Vector4, back: Vector4,
		heights: Vector2) -> PackedVector4Array:
	var point := view.affine_inverse()*Vector3(front.x,front.y,front.z)
	var step := -Vector3(back.x,0,back.y).normalized()*4
	var road := PackedFloat32Array()
	for i in 6:
		var hit := level.surface_grid.contact(point,level.reflected,true) if level.surface_grid else Vector3.INF
		if hit.x>=0 and hit.x<30 and absf(hit.y-point.y)<2.2:
			point.y = hit.y
		elif i==0:
			point.y -= 0.55/view.basis.y.y
		road.append((view*point).y)
		point += step
	return PackedVector4Array([Vector4(heights.x,heights.y,road[0],road[1]),
			Vector4(road[2],road[3],road[4],road[5])])

# Combine nearby sparks of the same colour, retaining the centre of
# brightness. A dense exhaust trail must not turn the road solid white.
func _spark(p: Vector3, weight: float) -> void:
	for i in stars.size():
		var lamp := stars[i]
		if lamp.w*weight<=0:
			continue
		var centre := Vector3(lamp.x,lamp.y,lamp.z)
		if p.distance_squared_to(centre)<3.24:
			var sum := lamp.w+weight
			centre = centre.lerp(p,weight/sum)
			stars[i] = Vector4(centre.x,centre.y,centre.z,sum)
			return
	if stars.size()<MAX_STARS:
		stars.append(Vector4(p.x,p.y,p.z,weight))

func _collect(source: Trails, view: Transform3D, eye: Vector3, planes: Array[Plane]) -> void:
	var pool := source.explosions
	for blast in pool.sources:
		var age := (pool.clock-blast.born)*pool.STEP+pool.fraction
		var centre := view*blast.center
		if age>=1.6 or flashes.size()>=MAX_FLASHES or centre.distance_squared_to(eye)>=10000:
			continue
		# The road flash grows from 8 to 17 m. Smoke receives light to 12 m.
		var radius := maxf(12,8+9*smoothstep(0,.24,age))
		if planes.is_empty() or EffectView.sphere(planes,centre,radius):
			flashes.append(Vector4(centre.x,centre.y,centre.z,age))
	for i in range(source.stars.size()-1,-1,-1):
		var star := source.stars[i]
		var age := source.now-star.time
		if star.expired(age):
			continue
		var p := view*star.point(age)
		if p.distance_squared_to(eye)>6400:
			continue
		# Recovery stars illuminate a tall column below the vehicle.
		if not planes.is_empty():
			var extent := Vector3(4,17,4) if star.recovery else Vector3(3,4,3)
			if not EffectView.intersects(planes,AABB(p-extent,2*extent)):
				continue
		var life := Trails.RECOVERY_LIFE if star.recovery else Trails.SPARK
		var strength := 1.0-smoothstep(0.35,1.0,age/life)
		if strength>0.001:
			_spark(p,-strength if star.recovery else strength)

func project(paint: ShaderMaterial, trails: Trails, view: Transform3D, eye: Vector3,
		planes: Array[Plane] = []) -> void:
	flashes.clear()
	stars.clear()
	_collect(trails,view,eye,planes)
	if is_instance_valid(trails.other):
		_collect(trails.other,view,eye,planes)
	paint.set_shader_parameter("flash_count",flashes.size())
	paint.set_shader_parameter("spark_count",stars.size())
	if flashes.size():
		flashes.resize(MAX_FLASHES)
		paint.set_shader_parameter("blast_lights",flashes)
	if stars.size():
		stars.resize(MAX_STARS)
		paint.set_shader_parameter("spark_lights",stars)
