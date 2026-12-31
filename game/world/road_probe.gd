extends "../tracks/flight.gd"
## Supply the regular 72 Hz Classic tyre and suspension probes from loaded
## World tiles. The sampled elevation selects the bridge deck or the ground.
const Car = preload("../drive/kiesel.gd")
const Germany = preload("../classic/germany/course.gd")
const Ground = preload("ground.gd")
const TILE := preload("map_data.gd").TILE
const ROAD := Germany.MATERIALS
const CODES := [ROAD.asphalt,ROAD.asphalt,ROAD.cobbles,ROAD.concrete,ROAD.grass,ROAD.gravel,ROAD.slurry]
const WHEEL_ORDER := [2,3,1,0] # Flight probes rear left, rear right, front right, front left.

class TileGrid:
	extends "../tracks/surface_grid.gd"
	var tiles: Dictionary

	func contact(point: Vector3, _mirrored: bool, _support := false) -> Vector3:
		var pos := Vector2(point.x,point.z)
		var id := Vector2i((pos/TILE).floor())
		var tile: Node3D = tiles.get(id)
		if not tile:
			return Vector3(EMPTY,point.y,NO_SLOT)
		var local := pos-Vector2(id)*TILE
		var road := Ground.surface_at(tile,local,point.y)
		return Vector3(CODES[int(road.x)],road.y,NO_SLOT)

static func bind_car(car: Car, loaded: Dictionary) -> void:
	var surface := TileGrid.new()
	surface.tiles = loaded
	var probe := new()
	probe.grid = surface
	var size := (car.chassis.shape as BoxShape3D).size
	probe.configure(AABB(car.chassis.position-size*0.5,size))
	# Keep the hull for body contacts. On narrow city streets the tyres
	# start at the actual axles.
	for i in 4:
		probe.corners[i] = car.wheels[WHEEL_ORDER[i]].position.slide(Vector3.UP)
	car.flight = probe
	var asphalt := car.handling.surfaces[ROAD.asphalt]
	var grips := PackedFloat32Array()
	for ratio: float in Germany.GRIP:
		grips.append(asphalt*ratio)
	car.handling.surfaces = grips

func angles(heights: PackedFloat64Array, scale: float, compact: bool, prior: Vector2) -> Vector2:
	# Flight assumes a rectangular footprint. Some cars (e.g. Smoke)
	# have a narrower front axle, so project its slope to the rear track.
	var compressed := heights.duplicate()
	var across := (heights[2]-heights[3])/maxf(0.001,corners[2].x-corners[3].x)
	compressed[2] += across*(corners[1].x-corners[2].x)
	compressed[3] += across*(corners[0].x-corners[3].x)
	# Flight expects compressed map Y for the angle calculation only.
	# Leave elevations and the suspension in actual world metres.
	for i in 4:
		compressed[i] = (compressed[i]-heights[0])*Germany.Y
	return super.angles(compressed,scale,compact,prior)
