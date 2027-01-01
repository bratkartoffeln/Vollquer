extends SceneTree

const City = preload("res://world/map_data.gd")
const Ground = preload("res://world/ground.gd")
const STEP := City.TILE/float(Ground.STEPS)
var failed := false

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failed = true

func synthetic(fall: float, reverse: bool, hill: float) -> void:
	var source := func(p: Vector2) -> float: return (p.y-125)*hill+p.x*0.06
	var line := PackedVector2Array([Vector2(-20,125),Vector2(124,125),Vector2(126,125),Vector2(270,125)])
	if reverse:
		line.reverse()
	var road := {"kind":"primary","points":line,"width":7,"profile":[],
			"bridge":false,"tunnel":false,"crossfall":fall}
	var grid := PackedFloat32Array()
	for z in range(-1,66):
		for x in range(-1,66):
			grid.append(source.call(Vector2(x,z)*STEP))
	Ground.Roadbed.new().fit({"roads":[road]},source,grid,City.TILE,Ground.STEPS)
	var centre := 33*67+33
	var target := (fall if reverse else -fall) if is_finite(fall) else minf(hill,0.025)
	check(absf(grid[centre]-7.5)<0.001,"Achshöhe")
	check(absf(grid[centre+1]-grid[centre]-0.06*STEP)<0.001,"Längssteigung")
	for side in [-1,1]:
		check(absf(grid[centre+side*67]-7.5-target*side*STEP)<0.001,"Quergefälle "+str(fall))
		check(absf(grid[centre+side*268]-7.5-hill*side*4*STEP)<0.001,"Gelände außerhalb der Böschung")

func oberhof(city: City) -> void:
	var id := Vector2i(-81,122)
	var data := city.read_cell(id)
	var bed := Ground.prepare(data,city.elevation_for(id),City.TILE)
	var adjacent := id+Vector2i.DOWN
	var other := Ground.prepare(city.read_cell(adjacent),city.elevation_for(adjacent),City.TILE)
	for i in 65:
		var y: float = bed.surface.call(Vector2(i*STEP,City.TILE))
		check(absf(y-other.surface.call(Vector2(i*STEP,0)))<0.002,"Kachelnaht Oberhof")
	var tile := Node3D.new()
	root.add_child(tile)
	Ground.attach(tile,bed)
	await physics_frame
	var space := tile.get_world_3d().direct_space_state
	var found := false
	for road in data.roads:
		if road.id!=115675621:
			continue
		var line: PackedVector2Array = road.points
		for i in line.size()-1:
			var p := line[i].lerp(line[i+1],0.5)
			if p.distance_to(Vector2(94.35,82.85))>1:
				continue
			found = true
			var n := line[i].direction_to(line[i+1]).orthogonal()*2
			var q := absf(bed.surface.call(p+n)-bed.surface.call(p-n))/4
			print("Crawinkler Straße | Querneigung ",q*100," %")
			check(q<0.035,"Hangneigung auf der Fahrbahn")
			for point: Vector2 in [p-n,p+n]:
				var expected := Vector3(point.x,bed.surface.call(point),point.y)
				var contact := Ground.surface_at(tile,point,expected.y)
				check(contact.x==1 and absf(contact.y-expected.y)<0.002,"Radkontakt auf Asphalt")
				var ray := PhysicsRayQueryParameters3D.create(expected+Vector3.UP,expected-Vector3.UP,1)
				var hit := space.intersect_ray(ray)
				check(not hit.is_empty() and absf(hit.position.y-expected.y)<0.02,"Jolt und Fahrbahnhöhe")
	check(found,"Messstelle Crawinkler Straße")
	tile.queue_free()

func run() -> void:
	synthetic(INF,false,0.20)
	synthetic(INF,true,0.01)
	synthetic(0.0,false,0.20)
	synthetic(0.04,false,0.20)
	synthetic(0.04,true,0.20)
	var city := City.new()
	check(city.load_data(),"Kartendaten")
	if city.statewide:
		await oberhof(city)
	if not failed:
		print("OK | Querneigung und Unterbau | Thüringen ",city.statewide)
	quit(1 if failed else 0)
