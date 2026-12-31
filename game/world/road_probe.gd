extends "../tracks/flight.gd"
## Supply the regular 72 Hz Classic tyre and suspension probes from loaded
## World tiles. There are no course slots or overlapping decks in this map.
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
		var code: int = CODES[Ground.material_at(tile,local)]
		# Interpolate on the very triangle used by the Jolt wheel ray.
		# A second bilinear sample of the DEM would round the diagonals.
		var vertices: PackedVector3Array = tile.get_meta("ground_vertices")
		var cell := local*(Ground.STEPS/TILE)
		var corner := Vector2i(cell).clampi(0,Ground.STEPS-1)
		var f := cell-Vector2(corner)
		var stride := Ground.STEPS+1
		var k := corner.y*stride+corner.x
		var y: float
		if f.x+f.y<=1:
			y = vertices[k].y*(1-f.x-f.y)+vertices[k+1].y*f.x+vertices[k+stride].y*f.y
		else:
			y = vertices[k+stride+1].y*(f.x+f.y-1)+vertices[k+stride].y*(1-f.x)+vertices[k+1].y*(1-f.y)
		return Vector3(code,y,NO_SLOT)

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
