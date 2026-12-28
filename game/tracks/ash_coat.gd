extends RefCounted
## Eigen only. Sample the ash emitters in map space, independently of
## render distance, the active camera and the player's smoke setting.
const Mud = preload("mud_coat.gd")
const Weather = preload("weather.gd")
const Trails = preload("trails.gd")
const Explosion = preload("explosion.gd")
const Grid = preload("surface_grid.gd")

class Layer:
	var amount := 0.0
	var road: Mud.Layer

	func _init(sample: Mud.Layer) -> void:
		road = sample

	func apply(shell: MeshInstance3D, next: float) -> void:
		if next==amount:
			return
		amount = next
		shell.set_instance_shader_parameter(&"ash_cover",amount)
		for wheel in road.wheels:
			wheel.set_instance_shader_parameter(&"ash_cover",amount)

var mud: Mud
var weather: Weather
var trails: Trails
var sources := PackedVector3Array()

func _init(sample: Mud, climate: Weather, effects: Trails) -> void:
	mud = sample
	weather = climate
	trails = effects
	for source in weather.mist.sources:
		if source.kind==359:
			sources.append(source.origin)

func layer_for(shell: MeshInstance3D) -> Layer:
	if shell.has_meta(&"ash_coat"):
		return shell.get_meta(&"ash_coat")
	var layer := Layer.new(mud.layer_for(shell))
	shell.set_meta(&"ash_coat",layer)
	return layer

# No dedicated SRF material. The four Cape Thor emitters sit inside
# the crater, 27-33 m from the road around its rim. Let fine ash settle
# out to that road, with a height cutoff for unrelated road decks.
func _fallout(point: Vector3) -> float:
	var density := 0.0
	for origin in sources:
		var delta := point-origin
		if absf(delta.y)<8.0:
			density += (1.0-smoothstep(12.0,42.0,delta.length()))*(1.0-smoothstep(3.0,8.0,absf(delta.y)))
	return minf(density,1.0)

# Same centres, widths and fade-out as Trails.gather_volumes(). Sample
# the cabin at half a metre above the tyres, correcting the map Y scale.
static func _coverage(delta: Vector3, radius: float, progress: float) -> float:
	delta.y = delta.y*(Grid.XZ/Grid.Y)+0.5
	var reach := radius+1.0
	return (1.0-smoothstep(0.0,reach*reach,delta.length_squared()))*(1.0-smoothstep(0.38,1.0,progress))

func _blast(point: Vector3, pool: Explosion) -> float:
	var density := 0.0
	for puff in pool.sprites:
		if puff.kind==Explosion.DARK:
			var age := pool.clock-puff.born
			var radius := (puff.width+puff.growth*age)*0.009
			density = maxf(density,_coverage(point-puff.point(age),radius,float(age)/puff.life))
	return density

func advance(shell: MeshInstance3D, point: Vector3, grounded: bool, dt: float) -> void:
	var layer := layer_for(shell)
	var road := layer.road
	if dt<=0 or not road.previous.is_finite():
		return
	if road.raining or road.water>0:
		var wash := road.distance*road.water*0.15
		if road.raining:
			wash += dt*0.12
		layer.apply(shell,maxf(0.0,layer.amount-wash))
		return
	if layer.amount>=1.0:
		return
	var cloud := _blast(point,trails.explosions)
	if is_instance_valid(trails.other):
		cloud = maxf(cloud,_blast(point,trails.other.explosions))
	if not sources.is_empty():
		for puff in weather.mist.clouds:
			if puff.kind==359:
				cloud = maxf(cloud,_coverage(point-puff.point(),puff.map_width()*0.014,float(puff.age)/puff.life))
	var settled := _fallout(point)*(dt*0.016+(road.distance*0.0038 if grounded else 0.0))
	var airborne := cloud*(dt*0.16+road.distance*0.024)
	layer.apply(shell,minf(1.0,layer.amount+settled+airborne))

func mirror(source: MeshInstance3D, copy: MeshInstance3D) -> void:
	if source.has_meta(&"ash_coat"):
		var original: Layer = source.get_meta(&"ash_coat")
		layer_for(copy).apply(copy,original.amount)
