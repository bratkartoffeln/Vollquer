extends Node3D
## Local mist and spray are inferred from the positions of effect markers.
const Car = preload("../drive/kiesel.gd")
const Level = preload("level.gd")
const WARNING := 1.05
const RADIUS := 3.6
var zones := PackedVector3Array()
var volcanic := false
var target := Vector3.ZERO
var fog := 0.0
var spray := PackedVector3Array()
var flip := false
var enabled := true
var countdown := 0.0
var cooldown := 0.0
var struck := 0
var mesh := ImmediateMesh.new()
var paint := StandardMaterial3D.new()

func setup(level: Level, index: int) -> void:
	for i in level.sources.size():
		var kind := level.source_types[i]
		var point := level.sources[i]
		if kind == 358 or (index == 5 and kind in [351,359]) or (index == 3 and kind == 359):
			spray.append(point)
	volcanic = index == Level.FILES.find("iceland")
	for actor in level.actors:
		if volcanic and actor.kind == 305:
			zones.append(actor.rest)
			continue
		if index != Level.FILES.find("canada") or actor.kind < 408 or actor.kind > 413:
			continue
		var distance := INF
		var at := actor.rest
		for point in level.points:
			var d := (point-actor.rest).slide(Vector3.UP).length_squared()
			if d < distance:
				distance = d
				at = point
		zones.append(at)
	if not zones.is_empty():
		var marker := MeshInstance3D.new()
		marker.mesh = mesh
		marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(marker)
		paint.vertex_color_use_as_albedo = true
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED

func advance(car: Car, dt: float, active: bool) -> void:
	var density := 0.0
	flip = false
	for p in spray:
		var rel := car.position-p
		rel.y *= 0.6
		density = maxf(density,1-smoothstep(6,23,rel.length()))
	fog = move_toward(fog,density,dt*1.6)
	if zones.is_empty() or not enabled:
		return
	cooldown -= dt
	if countdown > -0.22 and cooldown > 0:
		var before := countdown
		countdown -= dt
		if active and before > 0 and countdown <= 0 and car.position.distance_to(target) < RADIUS:
			if volcanic:
				car.systems.wreck("Lavatreffer")
			else:
				flip = true
			struck += 1
		_draw_strike()
	elif active and cooldown <= 0:
		var speed := car.linear_velocity.length()
		var look := car.position+car.linear_velocity*WARNING
		var best := 12.0
		for zone in zones:
			var d := zone.distance_to(look)
			if d < best and zone.distance_to(car.position) < maxf(14,speed*1.35):
				best = d
				target = zone
				countdown = WARNING
				cooldown = 2.8

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	mesh.surface_set_color(color)
	for v in [a,b,c,a,c,d]:
		mesh.surface_add_vertex(v)

func _draw_strike() -> void:
	mesh.clear_surfaces()
	if countdown <= -0.22:
		return
	position = target+Vector3.UP*(0.46 if volcanic else 0.23)
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
	for j in 28:
		var a := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/28)
		var b := Vector3.RIGHT.rotated(Vector3.UP,(j+0.84)*TAU/28)
		_quad(a*RADIUS,b*RADIUS,b*(RADIUS-0.42),a*(RADIUS-0.42),Color("ffcc29"))
	if countdown <= 0 and volcanic:
		for i in 12:
			var dir := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/12)
			var tip := Vector3.UP*(4+i%5) + dir*(0.8+i%3)
			var side := dir.cross(Vector3.UP)
			_quad(dir*1.6-side,dir*1.6+side,tip+side*0.2,tip-side*0.2,
				Color("ff4918") if i%2 else Color("ffbf30"))
	elif countdown <= 0:
		var from := Vector3.ZERO
		for i in 12:
			var to := Vector3(sin(22.7*i)*1.6,(i+1)*1.6,cos(18.2*i)*1.3)
			for axis in [Vector3.RIGHT,Vector3.BACK]:
				var w: Vector3 = axis*0.24
				_quad(from-w,from+w,to+w,to-w,Color("a7f2ff"))
			from = to
	mesh.surface_end()
