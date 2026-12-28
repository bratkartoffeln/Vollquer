extends RefCounted

# Fahrzeugmaße aus den lokalen Modellkoordinaten, nach der Höhenkorrektur.
const U := 0.045
const CHROME := Color(0.78, 0.82, 0.87, 0.5)
const STEEL := Color(0.39, 0.43, 0.47, 0.75)
const BLACK := Color(0.11, 0.12, 0.14, 0.25)
const LENS := Color(1.0, 0.92, 0.69, 0.5)
const RED := Color(0.84, 0.065, 0.025)


static func detail(mesh, course: int, count: int, bounds: AABB) -> PackedInt32Array:
	match [course, count]:
		[0, 118]:
			_tractor(mesh)
			# Eckiger Auspuff, dessen Spitze und beide Radsätze. Schatten bleibt.
			return PackedInt32Array(range(30) + [56, 57] + range(60, 118))
		[0, 99]:
			_engine(mesh)
			_freight(mesh, [41, 207], -29, true)
		[0, 84]:
			_freight(mesh, [-167, 0, 167], -28, true)
		[0, 60]:
			_freight(mesh, [-166, 1, 167], -22, false)
		[1, 42]:
			_truck(mesh, bounds.position.z < -10.0)
		[1, 56]:
			_carts(mesh)
			return PackedInt32Array(range(24)) # Flache Radbilder
		[6, 20], [6, 12], [6, 14]:
			_express(mesh, bounds, count)
	return PackedInt32Array()


static func _axle(mesh, center: Vector3, axis: Vector3, offset: float, radius: float, width: float, rail: bool) -> void:
	var arm := axis * offset
	mesh.rod(center - arm, center + arm, radius * 0.26, BLACK)
	for side: float in [-1, 1]:
		mesh.wheel(center + arm * side, axis * side, radius, width, rail)


static func _lamp(mesh, center: Vector3, axis: Vector3, radius: float, lens := LENS) -> void:
	mesh.rod(center - axis * radius, center, radius, CHROME, 14)
	mesh.rod(center, center + axis * radius * 0.12, radius * 0.8, lens, 14)


static func _tractor(mesh) -> void:
	var back := Vector3(-0.35, 0, 0.937).normalized()
	var axis := Vector3(back.z, 0, -back.x)
	_axle(mesh, Vector3(16, -14, -39) * U, axis, 24 * U, 18 * U, 16 * U, false)
	_axle(mesh, Vector3(-10.75, -1.5, 32.5) * U, axis, 38.6 * U, 30.5 * U, 20 * U, false)
	var stack := Vector3(6, 24, -35) * U
	mesh.rod(stack, stack + Vector3.UP * 28 * U, 2.8 * U, STEEL, 14)
	mesh.rod(stack, stack + Vector3.UP * 16 * U, 3.6 * U, CHROME, 14)
	mesh.rod(stack + Vector3.UP * 28 * U, stack + Vector3.UP * 29 * U, 3.7 * U, BLACK)
	var sill := [Vector3(-25, 24, 0), Vector3(20, 24, 17), Vector3(6, 19, 57), Vector3(-40, 19, 40)]
	var roof := [Vector3(-22, 54, 7), Vector3(14, 54, 20), Vector3(3, 54, 51), Vector3(-34, 54, 38)]
	for i in 4:
		mesh.rod(sill[i] * U, roof[i] * U, 1.5 * U, STEEL)
		mesh.rod(roof[i] * U, roof[i - 1] * U, 1.4 * U, CHROME)
		mesh.rod(sill[i] * U, sill[i - 1] * U, 1.1 * U, BLACK)
	for s: float in [-1, 1]:
		_lamp(mesh, (Vector3(20.7, 16.7, -53) + axis * s * 10.6) * U, -back, 3.7 * U)
		_lamp(mesh, (Vector3(-18.5, 12, 53) + axis * s * 19) * U, back, 2.9 * U, RED)


static func _engine(mesh) -> void:
	for x: float in [-245, -215, -111, -80]:
		_axle(mesh, Vector3(x, -16, -1) * U, Vector3.BACK, 38 * U, 13 * U, 9 * U, true)
	for z: float in [-25, 23]:
		_lamp(mesh, Vector3(-267, -11, z) * U, Vector3.LEFT, 5 * U)
	_lamp(mesh, Vector3(-267, 16, -1) * U, Vector3.LEFT, 5.5 * U)
	mesh.rod(Vector3(-231, 29, -1) * U, Vector3(-216, 44, 2) * U, 1.6 * U, CHROME)
	for z: float in [-42, 40]:
		mesh.box(Vector3(-153, -5, z) * U, Vector3(201, 3, 9) * U, STEEL)
		mesh.rod(Vector3(-253, 11, z) * U, Vector3(-53, 11, z) * U, U, CHROME)
		for x in range(-253, -52, 40):
			mesh.rod(Vector3(x, -5, z) * U, Vector3(x, 11, z) * U, U, STEEL)
	for x: float in [-148, -112]:
		mesh.rod(Vector3(x, 40, -1) * U, Vector3(x, 49, -1) * U, 10 * U, STEEL)
		mesh.rod(Vector3(x, 49, -1) * U, Vector3(x, 50, -1) * U, 8 * U, BLACK)
	mesh.box(Vector3(-42, -15, -1) * U, Vector3(18, 8, 10) * U, BLACK)


static func _freight(mesh, cars: Array, base: float, tank: bool) -> void:
	mesh.box(Vector3((cars[0] + cars[-1]) * 0.5, base + 12, -1) * U, Vector3(cars[-1] - cars[0], 8, 10) * U, BLACK)
	for x: float in cars:
		for s: float in [-1, 1]:
			_axle(mesh, Vector3(x + s * 52, base + 11, -1) * U, Vector3.BACK, 38 * U, 11 * U, 8 * U, true)
			mesh.box(Vector3(x, base + 14, -1 + s * 38) * U, Vector3(150, 3, 4) * U, STEEL)
		if tank:
			mesh.rod(Vector3(x, base + 72, -1) * U, Vector3(x, base + 78, -1) * U, 11 * U, STEEL, 16)
			mesh.rod(Vector3(x, base + 78, -1) * U, Vector3(x, base + 80, -1) * U, 12 * U, CHROME, 16)
			# Reifbänder folgen den Knicken des Tankquerschnitts.
			for dx: float in [-50, 50]:
				var top := Vector3(x + dx, base + 74, -1)
				mesh.rod((top + Vector3.BACK * 16) * U, (top - Vector3.BACK * 16) * U, 1.7 * U, STEEL)
				for s: float in [-1, 1]:
					var bend := Vector3(x + dx, base + 45, -1 + s * 48)
					mesh.rod((top + Vector3.BACK * s * 16) * U, bend * U, 1.7 * U, STEEL)
					mesh.rod(bend * U, Vector3(x + dx, base + 12, -1 + s * 38) * U, 1.7 * U, STEEL)
		else:
			for dx in range(-66, 67, 33):
				mesh.rod(Vector3(x + dx, 49, -39) * U, Vector3(x + dx, 47, 37) * U, 1.6 * U, STEEL)
	if not tank:
		for z: float in [-30, 28]:
			_lamp(mesh, Vector3(245, 13, z) * U, Vector3.RIGHT, 4 * U, RED)


static func _carts(mesh) -> void:
	for x: float in [-74.5, -44.5, -13, 12, 43.5, 73]:
		_axle(mesh, Vector3(x, 1.5, 0) * U, Vector3.BACK, 20 * U, 6.5 * U, 5 * U, true)
	mesh.box(Vector3(0, 3, 0) * U, Vector3(154, 4, 9) * U, BLACK)
	for rim: Vector2 in [Vector2(-88, -30), Vector2(-28, 26), Vector2(29, 87)]:
		for z: float in [-16, 17]:
			mesh.rod(Vector3(rim.x, 26, z) * U, Vector3(rim.y, 26, z) * U, 1.2 * U, STEEL)
		for x: float in [rim.x, rim.y]:
			mesh.rod(Vector3(x, 26, -16) * U, Vector3(x, 26, 17) * U, 1.2 * U, STEEL)
			var bottom := x + (10 if x == rim.x else -10)
			for s: float in [-1, 1]:
				mesh.rod(Vector3(bottom, 4, s * 13) * U, Vector3(x, 26, s * 16.5 + 0.5) * U, U, STEEL)


static func _truck(mesh, opposite: bool) -> void:
	# Gegenverkehr hat einen anderen Ursprung und fährt um 180° gedreht.
	var nose := Vector3(-3, -34, 28) if opposite else Vector3(14.5, -43, -131)
	var back := Vector3(-0.11, 0, 0.994).normalized() * (-1 if opposite else 1)
	var axis := Vector3(back.z, 0, -back.x)
	for d: float in [41, 111, 141, 299, 330]:
		var center := nose + back * d + Vector3.UP * 11.5
		_axle(mesh, center * U, axis, 24 * U, 11.5 * U, 9 * U, false)
	for s: float in [-1, 1]:
		var edge := axis * s * 24
		var stack := nose + edge + back * 61
		mesh.rod((stack + Vector3.UP * 19) * U, (stack + Vector3.UP * 67) * U, 2.4 * U, CHROME)
		mesh.rod((stack + Vector3.UP * 67) * U, (stack + Vector3.UP * 68) * U, 2 * U, BLACK)
		_lamp(mesh, (nose + axis * s * 18 + Vector3.UP * 14 - back * 2) * U, -back, 3.8 * U)
		mesh.rod((nose + edge + Vector3.UP * 38) * U, (nose + back * 11 + edge * 0.8 + Vector3.UP * 55) * U, 1.1 * U, STEEL)
		var rear := nose + back * 349 + edge * 0.47
		mesh.rod((rear + Vector3.UP * 21) * U, (rear + Vector3.UP * 76) * U, 1.2 * U, CHROME)
		var rail := nose + edge + Vector3.UP * 79
		mesh.rod((rail + back * 76) * U, (rail + back * 348) * U, 1.3 * U, STEEL)
	for y in range(13, 33, 4):
		var mid := nose + Vector3.UP * y - back * 1.5
		mesh.rod((mid - axis * 11) * U, (mid + axis * 11) * U, 1.1 * U, CHROME)
	var bumper := nose + Vector3.UP * 5 - back * 2
	mesh.rod((bumper - axis * 25) * U, (bumper + axis * 25) * U, 3 * U, CHROME)


static func _express(mesh, bounds: AABB, count: int) -> void:
	# Die zwei Zuggarnituren haben unterschiedliche Längen und Spurweiten.
	var w := bounds.size.x
	var h := bounds.size.y
	var length := bounds.size.z
	var front := Vector3(bounds.get_center().x, bounds.position.y, bounds.position.z)
	var start := 0.175 if count == 20 else 0.0
	for d: float in [start + 0.117, 0.842]:
		for s: float in [-1, 1]:
			var center := front + Vector3(0, 0.105 * h, (d + s * 0.046) * length)
			_axle(mesh, center, Vector3.RIGHT, 0.48 * w, 0.105 * h, 0.085 * w, true)
	for s: float in [-1, 1]:
		var skirt := front + Vector3(s * 0.48 * w, 0.208 * h, 0)
		mesh.rod(skirt + Vector3.BACK * length * start, skirt + Vector3.BACK * length, h * 0.017, STEEL)
		if count == 20:
			_lamp(mesh, front + Vector3(s * 0.145 * w, 0.32 * h, -0.02 * h), Vector3.FORWARD, 0.057 * h)
		elif count == 14:
			_lamp(mesh, front + Vector3(s * 0.31 * w, 0.37 * h, length + 0.02 * h), Vector3.BACK, 0.05 * h, RED)
	for d: float in [0.39, 0.72]:
		var roof := front + Vector3(0, h, d * length)
		mesh.box(roof, Vector3(0.52 * w, 0.058 * h, 0.15 * length), STEEL)
		for i in range(-2, 3):
			mesh.box(roof + Vector3(0, h * 0.032, length * i * 0.022), Vector3(0.43 * w, 0.009 * h, 0.011 * length), BLACK)
