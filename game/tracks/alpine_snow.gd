extends Node3D
## Loose snow on the road, outside the collision mesh and lap timing.
const Level = preload("level.gd")
const Field = preload("field.gd")
const Plume = preload("snow_plume.gd")
const Snowman = preload("alpine_snowman.gd")
const SITE := 158
# Route marker, lateral offset, half width. Leave room to pass on either side.
const BANKS := [[8,3.8,4.2],[24,-3.9,3.8],[33,3.2,4.6],[59,-4.2,4.2],
		[82,3.3,4.2],[98,-4.1,4.1],[155,-4.4,3.5],[169,4.1,3.6],[190,-3.5,4.1]]
const REFILL := 12.0
const UP := Vector3.UP

class Bank:
	var model := MeshInstance3D.new()
	var along: Vector3
	var side: Vector3
	var width: float
	var time := 0.0
	var track := 0.0

var banks: Array[Bank] = []
var man: Snowman
var paint: ShaderMaterial
var lap := 0
var finish: Vector3
var forward: Vector3
var previous := PackedVector3Array()
var spray := PackedVector3Array()
var headings := PackedVector3Array()

static func add_to(level: Level):
	if level.route.size()<=190 or not level.surface_grid:
		return null
	var snow := new()
	snow.name = "AlpineSnow"
	snow.paint = level.paint
	level.add_child(snow)
	snow.finish = level.route[0]
	snow.forward = _heading(level,0)
	for site in BANKS:
		snow._drift(level,site[0],site[1],site[2])
	var at := level.route[SITE]
	var hit := level.surface_grid.contact(at,level.reflected,true)
	if is_finite(hit.y):
		snow.man = Snowman.new()
		snow.add_child(snow.man)
		snow.man.build(level.paint)
		snow.man.position = Vector3(at.x,hit.y,at.z)
		snow._shade(1)
	return snow

static func _heading(level: Level, marker: int) -> Vector3:
	var d := level.route[marker+1]-level.route[marker-1]
	return Vector3(d.x,0,d.z).normalized()

func _drift(level: Level, marker: int, offset: float, width: float) -> void:
	var bank := Bank.new()
	bank.width = width
	bank.along = _heading(level,marker)
	bank.side = bank.along.cross(UP)*(-1 if level.reflected else 1)
	var at := level.route[marker]+bank.side*offset
	var road := level.surface_grid.contact(at,level.reflected,true)
	if not is_finite(road.y):
		bank.model.free()
		return
	at.y = road.y
	# Sample the actual camber across a curved, wind-packed ridge. UV holds
	# lateral distance and local depth for the cut made by passing tyres.
	var source := SurfaceTool.new()
	source.begin(Mesh.PRIMITIVE_TRIANGLES)
	source.set_uv2(Vector2(3,1.25))
	const STEPS := 20
	for row in STEPS+1:
		var y := 2.0*row/STEPS-1.0
		for col in STEPS+1:
			var x := 2.0*col/STEPS-1.0
			var reach := 2.65+0.52*sin(x*5+marker)+0.29*sin(marker*0.43)
			var local := bank.side*x*width+bank.along*(reach*y+1.6*x*x+0.45*x)
			var ground := level.surface_grid.contact(at+local,level.reflected,true)
			var ridge := maxf(0,1.0-x*x)*maxf(0,1.0-y*y)
			var flutes := sin(7*x+marker+2*y)+0.46*cos(14*y+4*x+marker)
			var height := ridge*(0.32+0.10*flutes+0.06*cos(5.0*y+x)+0.095*x*signf(offset))
			if is_finite(ground.y) and absf(ground.y-road.y)<1.55:
				local.y = ground.y-road.y+height-0.045
			else:
				local.y = -0.5
			source.set_uv(Vector2(x*width,height))
			source.set_color(Color("c8d5e0").lerp(Color("fcfeff"),smoothstep(0,0.37,height)))
			source.add_vertex(local)
			if row and col:
				var k := row*(STEPS+1)+col
				for corner: int in [k-STEPS-2,k-1,k,k,k-STEPS-1,k-STEPS-2]:
					source.add_index(corner)
	source.generate_normals()
	bank.model.name = "Drift%d"%marker
	bank.model.mesh = source.commit()
	bank.model.position = at
	bank.model.material_override = level.paint
	bank.model.extra_cull_margin = 30
	bank.model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bank.model)
	banks.append(bank)

func _spray(at: Vector3, heading: Vector3) -> void:
	if spray.size()>=Plume.LIMIT:
		return
	spray.append(at)
	headings.append(heading)

func project(plume: Plume, view: Transform3D, enabled: bool) -> void:
	if spray.is_empty():
		return
	if enabled:
		for i in spray.size():
			plume.drift(view*spray[i],headings[i])
	spray.clear()
	headings.clear()

func _shade(strength: float) -> void:
	var p := man.position
	paint.set_shader_parameter("snowman_ground",Vector4(p.x,p.y,p.z,strength))

func advance(dt: float, players: PackedVector3Array, field: Field) -> void:
	if man:
		man.advance(dt)
		if man.age>0 and man.age<=0.3+dt:
			_shade(1.0-smoothstep(0,0.3,man.age))
		if field and field.completed!=lap:
			lap = field.completed
			man.reset()
			_shade(1)
	for bank in banks:
		if bank.time>0:
			bank.time = maxf(0,bank.time-dt)
			bank.model.set_instance_shader_parameter("drift_track",Vector2(bank.track,smoothstep(0,REFILL-2,bank.time)))
	var opponents := field.cars.size()-field.first_cpu if field else 0
	var count := players.size()+maxi(0,opponents)
	if previous.size()!=count:
		previous.resize(count)
		previous.fill(Vector3.INF)
	for i in count:
		var last := previous[i]
		var at: Vector3
		if i<players.size():
			at = players[i]
		else:
			var car := field.cars[field.first_cpu+i-players.size()]
			if not car.visible:
				previous[i] = Vector3.INF
				continue
			at = car.position
		previous[i] = at
		# Do not sweep a reset, teleport or change of driver across the course.
		var step := at-last
		step.y = 0
		if step.length_squared()<0.000001 or step.length_squared()>64:
			continue
		var heading := step.normalized()
		if man:
			if not field and man.age>=0 and at.distance_squared_to(finish)<144 \
					and (last-finish).dot(forward)<0 and (at-finish).dot(forward)>=0:
				man.reset()
				_shade(1)
			if man.age<0 and at.distance_squared_to(man.position)<100:
				var delta := Geometry3D.get_closest_point_to_segment(man.position,last,at)-man.position
				if absf(delta.y)<1.3 and Vector2(delta.x,delta.z).length_squared()<5.29:
					man.direction = heading
					man.age = 0
					_spray(man.position+UP*0.4,heading)
					_spray(man.position+UP*1.6,-heading)
		for bank in banks:
			if bank.time>REFILL-2 or at.distance_squared_to(bank.model.position)>100:
				continue
			var delta := Geometry3D.get_closest_point_to_segment(bank.model.position,last,at)-bank.model.position
			var x := delta.dot(bank.side)/bank.width
			var z := delta.dot(bank.along)-1.6*x*x-0.45*x
			if absf(delta.y)<0.98 and x*x+z*z/6.0<1.0:
				bank.time = REFILL
				bank.track = delta.dot(bank.side)
				bank.model.set_instance_shader_parameter("drift_track",Vector2(bank.track,1))
				_spray(at,heading)
