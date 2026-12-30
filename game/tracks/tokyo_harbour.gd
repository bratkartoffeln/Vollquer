extends RefCounted
## Tokyo Bullet. The harbour runs along the open, upper road in sectors
## 168–174. The black tile is also used on dry land at the opposite end
## of the city. The raised ring behind the ships closes the horizon.
const Grid = preload("surface_grid.gd")
const EffectView = preload("effect_view.gd")
const SEA := -681
const LINE := SEA*Grid.Y
const BANK := -225.0
const QUAY := -260.0
var water := PackedVector3Array()
var sides := PackedVector3Array()
var outline := {}
var hulls: Array[PackedVector2Array] = [PackedVector2Array(),PackedVector2Array()]
var rings := PackedVector3Array()
var active := 0

# Use the finished triangles, including bends, to keep the surface, the
# vertical quay and the contact shape together on the mirrored map too.
func take(tile: int, code: int, tri: Array, patch: PackedVector3Array) -> bool:
	# The water mesh has openings under the two moored ships. Collect
	# their actual waterlines before the roadway mesh is subdivided.
	if tile in [182,183] and tri[0].z<BANK:
		var side := false
		for p: Vector3 in tri:
			if p.y< -14.2:
				side = true
				hulls[int(absf(p.x)>130)].append(Vector2(p.x,p.z))
		if side:
			sides.append_array(tri)
		return false
	var apron: bool = tile==238 and code==110 and tri[0].z<QUAY
	if not apron:
		if tile!=11:
			return false
		for p: Vector3 in tri:
			if p.z>BANK or p.y> -14.2:
				return false
	var points := PackedVector3Array(tri) if patch.is_empty() else patch
	if not apron:
		water.append_array(points)
		return true
	# The original bevel was a rock hazard between the road and water.
	# Drop it to water level and close only the outside edges.
	for i in range(0,points.size(),3):
		for j in 3:
			var a := points[i+j]
			var b := points[i+(j+1)%3]
			var edge := [a,b] if a<b else [b,a]
			if not outline.erase(edge):
				outline[edge] = true
			water.append(_foot(a))
	return true

static func _foot(p: Vector3) -> Vector3:
	return Vector3(p.x,LINE,p.z) if p.y> -14.2 else p

func attach(terrain: MeshInstance3D, paint: ShaderMaterial) -> void:
	if water.is_empty():
		return
	for i in hulls.size():
		if hulls[i].size()>=3:
			hulls[i] = Geometry2D.convex_hull(hulls[i])
	rings.resize(6)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# UV2 keeps the basin separate from traffic, parked boats and signs.
	var inverse := terrain.transform.affine_inverse()
	surface.set_uv(Vector2(11.5,0.5)/16.0)
	surface.set_uv2(Vector2(3.25,0))
	for p in water:
		surface.add_vertex(inverse*p)
	surface.set_uv2(Vector2(3.25,1))
	for edge: Array in outline:
		var a: Vector3 = edge[0]
		var b: Vector3 = edge[1]
		var c := _foot(a)
		var d := _foot(b)
		if a!=c:
			for p: Vector3 in [a,b,c]:
				surface.add_vertex(inverse*p)
		if b!=d:
			for p: Vector3 in [c,b,d]:
				surface.add_vertex(inverse*p)
	var pool := MeshInstance3D.new()
	pool.name = "TokyoHarbour"
	pool.mesh = surface.commit()
	pool.material_override = paint
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.extra_cull_margin = 30.0
	terrain.add_child(pool)

# The flight sweep is used by both the player's suspension and rival cars.
# Keep the separate jump pit (110), the ships and all guardrails intact.
func contacts(code: int, faces: PackedVector3Array) -> PackedVector3Array:
	if water.is_empty() or code not in [80,110,131]:
		return faces
	if code==131:
		# Catch a fast fall at the visible hull, before the deck can hide
		# the car. Close the underside as a fallback for a vertical fall.
		var basin := water.duplicate()
		basin.append_array(sides)
		for hull in hulls:
			for i in range(2,hull.size()-1):
				for p: Vector2 in [hull[0],hull[i-1],hull[i]]:
					basin.append(Vector3(p.x,LINE,p.y))
		return basin
	var retained := PackedVector3Array()
	for i in range(0,faces.size(),3):
		if code==110 and faces[i].z<QUAY:
			continue
		if code==80 and faces[i].z<BANK and maxf(faces[i].y,maxf(faces[i+1].y,faces[i+2].y))< -14.2:
			continue
		retained.append(faces[i])
		retained.append(faces[i+1])
		retained.append(faces[i+2])
	return retained

# Corner probes use the integer strips, independently of the sweep.
# Never write into the cached resource used by Classic.
func flood(grid: Grid) -> Grid:
	if not grid or water.is_empty():
		return grid
	var strips := grid.strips.duplicate()
	for i in range(0,strips.size(),Grid.STRIDE):
		var code := strips[i+5]
		var z := (strips[i+9]-Grid.ORIGIN)*Grid.XZ
		if code==110 and z<QUAY:
			strips[i+5] = 131
			strips[i+6] = SEA
			strips[i+8] = SEA
			strips[i+10] = 0
			strips[i+11] = 0
		elif code in [79,80] and z<BANK and strips[i+6]*Grid.Y< -14.2 and strips[i+8]*Grid.Y< -14.2:
			strips[i+5] = 131
	var revised := grid.duplicate() as Grid
	revised.strips = strips
	return revised

# For a falling car that reaches the side of a freighter, keep the
# recovery camera, spray and ripples together on the water next to it.
func impact(point: Vector3) -> Vector3:
	var at := Vector2(point.x,point.z)
	for hull in hulls:
		if hull.size()<4:
			continue
		var nearest := Vector2.INF
		var outward := Vector2.ZERO
		for i in range(1,hull.size()):
			var hit := Geometry2D.get_closest_point_to_segment(at,hull[i-1],hull[i])
			if hit.distance_squared_to(at)<nearest.distance_squared_to(at):
				nearest = hit
				outward = hull[i-1].direction_to(hull[i]).orthogonal()
		if nearest.distance_squared_to(at)<0.25 or Geometry2D.is_point_in_polygon(at,hull):
			var splash := nearest+outward*3.0
			return Vector3(splash.x,LINE,splash.y)
	return point

# Positions are in course space, before the per-view height projection.
func ripples(paint: ShaderMaterial, splashes, view: Transform3D, planes: Array[Plane]) -> void:
	var count := 0
	for i in splashes.active:
		if count==rings.size():
			break
		var p: Vector3 = splashes.get_child(i).position
		var age: float = splashes.ages[i]
		# Include the outer foam band and the wave offset in tokyo_finish.
		if not EffectView.sphere(planes,view*Vector3(p.x,LINE,p.z),1.2+7.5*age):
			continue
		rings[count] = Vector3(p.x,p.z,age)
		count += 1
	if count!=active:
		active = count
		paint.set_shader_parameter("port_impacts",active)
	if active:
		paint.set_shader_parameter("port_rings",rings)
