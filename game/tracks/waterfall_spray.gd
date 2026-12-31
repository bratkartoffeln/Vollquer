extends RefCounted
## Eigen. Build the waterfalls once in reflected map space.
const Level = preload("level.gd")
const Volume = preload("volume_smoke.gd")
const Grid = preload("surface_grid.gd")
const TILES := {0:29,3:168,5:79}
# The Icelandic basin is over 80 m from the camera on the road above it.
const REACH := 140.0

class Impact extends MultiMeshInstance3D:
	var centre: Vector3
	var span: Vector3
	var flow: Vector3
	var strength: float
	var curtain: MeshInstance3D

var edges: Array[Impact] = []
var paint := ShaderMaterial.new()
var water: ShaderMaterial
var clock := 0.0

func _init(level: Level, night: bool) -> void:
	# All falls share one batch of launch parameters, independent of race RNG.
	var rng := RandomNumberGenerator.new()
	rng.seed = 270
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.use_custom_data = true
	drops.mesh = QuadMesh.new()
	drops.instance_count = 640
	for i in drops.instance_count:
		drops.set_instance_transform(i,Transform3D.IDENTITY)
		drops.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	paint.shader = preload("waterfall_spray.gdshader")
	paint.set_shader_parameter("tint",Color("99bee5") if night else Color("e1fbff"))
	var course := level.course_index
	var terrain := level.get_node("Terrain") as MeshInstance3D
	var arrays := terrain.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var atlas := Vector2(level.layers.masks.get_size())/64
	var lips: Array[Vector3] = []
	for i in range(0,level.layers.faces*3,3):
		var tile := Vector2i(uv[i]*atlas)
		var id := tile.y*16+tile.x
		if course==5 and id in [79,107,123]:
			# One top edge per panel, in the unanimated atlas. The original
			# triangles need not be ordered from the source to the pool.
			for j in 3:
				var k := (j+1)%3
				if maxf(uv[i+j].y,uv[i+k].y)*atlas.y-tile.y<0.1:
					lips.append(terrain.transform*((points[i+j]+points[i+k])*0.5))
		if id!=TILES[course]:
			continue
		# Only the triangle with two low corners has an impact edge.
		# Canada and Iceland also reuse this tile higher up the wall.
		for j in 3:
			var a := terrain.transform*points[i+j]
			var b := terrain.transform*points[i+(j+1)%3]
			var high := terrain.transform*points[i+(j+2)%3]
			if high.y-maxf(a.y,b.y)<1.0 or absf(a.y-b.y)>0.5:
				continue
			if (course==0 and a.y> -4) or (course==5 and a.y> -28):
				continue
			var edge := Impact.new()
			edge.centre = (a+b)*0.5
			# On Cape Thor the original panels include both rocky banks.
			edge.span = (b-a)*(0.26 if course==5 else 0.81)
			edge.flow = edge.span.cross(Vector3.UP).normalized()
			if edge.flow.dot(high-a)>0:
				edge.flow = -edge.flow
			# Keep the spray low where the upper falls cross the Brazilian road.
			edge.strength = 0.65 if course==3 and a.y> -40 else 1.0
			edge.multimesh = drops
			edge.material_override = paint
			edge.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			edge.custom_aabb = AABB(Vector3(-1,-0.5,-0.5),Vector3(2,4,7))
			edge.hide()
			level.add_child(edge)
			edges.append(edge)
	if course==5:
		water = ShaderMaterial.new()
		water.shader = preload("iceland_cascade.gdshader")
		water.render_priority = -1
		water.set_shader_parameter("night",night)
		if DisplayServer.get_name()!="headless":
			water.set_shader_parameter("field",Volume.density_field())
		for edge in edges:
			_build_cascade(level,edge,lips)

# Tangential outflow at each ledge and a parabolic drop to the next.
# Construct the mesh once in map units. The two viewports can then each
# project it with the same elevation transform as their surrounding rocks.
func _build_cascade(level: Level, edge: Impact, lips: Array[Vector3]) -> void:
	var course: Array[Vector3] = []
	for lip in lips:
		if lip.distance_squared_to(edge.centre)<60.0*60.0:
			course.append(lip)
	if course.is_empty():
		return
	course.sort_custom(func(a: Vector3,b: Vector3): return a.y>b.y)
	course.append(edge.centre-Vector3.UP*0.15)
	var crest := course[0]
	var height := crest.y-course[-1].y
	var metres := height*Grid.XZ/Grid.Y
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var row := 0
	const COLUMNS := 16
	const STEPS := 12
	for tier in range(-1,course.size()-1):
		var a := course[tier] if tier>=0 else crest-edge.flow*2.4+Vector3.UP*0.12
		var b := course[tier+1]
		for j in range(0 if tier<0 else 1,STEPS+1):
			var t := float(j)/STEPS
			var mid := a.lerp(b,t)
			if tier>=0:
				mid.y = lerpf(a.y,b.y,t*t)
			var drop := (crest.y-mid.y)/height
			var bend := 4*t*(1.0-t)
			for col in COLUMNS+1:
				var x := 2.0*col/COLUMNS-1.0
				var p := mid+edge.span*(x*(0.78+0.22*drop+0.056*bend)+0.045*sin(17.0*drop))
				var fold := 0.19*sin(14.0*x+9.0*drop)+0.09*sin(32.0*x-11.0*drop)
				var clearance := 0.63+fold+0.25*bend
				if tier<0:
					clearance *= t
					p.y += 0.12*bend
				p += edge.flow*clearance
				surface.set_uv(Vector2(x,drop))
				surface.set_uv2(Vector2(tier+t,metres))
				surface.add_vertex(p)
				if row>0 and col>0:
					var i := row*(COLUMNS+1)+col
					for vertex in [i-COLUMNS-2,i-COLUMNS-1,i,i,i-1,i-COLUMNS-2]:
						surface.add_index(vertex)
			row += 1
	var sheet := MeshInstance3D.new()
	sheet.mesh = surface.commit()
	sheet.material_override = water
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sheet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sheet.hide()
	level.add_child(sheet)
	edge.curtain = sheet

func project(camera: Camera3D, view: Transform3D, time: float, hidden: bool) -> void:
	clock = time
	var planes := camera.get_frustum()
	var drawing := false
	var flowing := false
	for edge in edges:
		if edge.curtain:
			var bounds := view*edge.curtain.get_aabb()
			edge.curtain.visible = not hidden and preload("effect_view.gd").intersects(planes,bounds)
			if edge.curtain.visible:
				edge.curtain.transform = view
				flowing = true
		var at := view*edge.centre
		if hidden or camera.global_position.distance_squared_to(at)>REACH*REACH:
			edge.hide()
			continue
		var radius := edge.span.length()*0.5+5.0
		var on_screen := true
		for plane in planes:
			if plane.distance_to(at)>radius:
				on_screen = false
				break
		edge.visible = on_screen
		if on_screen:
			edge.transform = Transform3D(Basis(view.basis*edge.span,Vector3.UP*edge.strength,edge.flow),at)
			drawing = true
	if drawing:
		paint.set_shader_parameter("clock",clock)
	if flowing:
		water.set_shader_parameter("clock",clock)

func mist(volume: Volume) -> void:
	for edge in edges:
		if not edge.visible:
			continue
		# Stagger short rolling crests and longer plumes of rising mist.
		var count := ceili(edge.span.length()*3.5)+8
		for i in count:
			var phase := (clock+edge.centre.z)*(0.62 if i%3==0 else 1.13)+i*0.618
			var t := fposmod(phase,1.0)
			var seed := floorf(phase)+i*17.0
			var at := edge.position+edge.basis.x*((i+0.5)/count-0.5)
			var height := 2.8 if i%3==0 else 0.9
			if edge.curtain and i%3==0:
				# A taller column of spray curls out of the deep basins.
				height = 4.7
				at += edge.basis.x*(0.21*t*sin(seed+3.0*t))
			at += edge.basis.y*(0.25+height*t*(1.0+0.3*sin(seed)))
			at += edge.flow*(0.75+t*(2.3+cos(seed)))*edge.strength
			var radius := (1.0+1.6*t)*edge.strength*smoothstep(0.0,0.12,t)
			volume.puff(Volume.SPRAY,at,radius,t,Vector3(seed,i,0),REACH)
