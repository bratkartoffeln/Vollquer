extends RefCounted
## Road junctions share one terrain surface. Bridge decks carry their own
## triangles so the river or another road can continue beneath them.
const TransportSigns = preload("transport_signs.gd")
const Rails = preload("rails.gd")
const Tunnels = preload("tunnels.gd")
const Roadbed = preload("roadbed.gd")
const Roads = preload("roads.gd")
const Bridges = preload("bridges.gd")
const Circuit = preload("../drive/circuit.gd")
const Car = preload("../drive/kiesel.gd")
const ShaderSource = preload("ground.gdshader")
const PIXELS := 1024
const STEPS := 64
# The fourth channel is a material id, also read by the tyre mesh builder.
# 0 = paint, 1 = tarmac, 2 = setts, 3 = slabs, 4 = grass, 5 = dirt, 6 = water.
const SOFT := 4
const WATER := 6
const LABEL := ["–","Asphalt","Pflaster","Platten","Gras","Schotter","Wasser"]
const GRIP := [1.0,1.0,0.88,0.96,0.68,0.76,0.46]
const LAND := {
	"residential":Color("a9a69a03"), "commercial":Color("a29b9103"),
	"industrial":Color("96979603"), "farmland":Color("c5ab6305"),
	"grass":Color("91ab5f04"), "park":Color("7eab5504"), "wood":Color("5c864904"),
	"square":Color("bfad9102"), "water":Color("42859406")
}
const ASPHALT := Color("5b5f6901")
const STONE := Color("87796e02")
const PAVING := Color("c2b49a03")
const TRACK := Color("be9d7005")
const SURFACE := [Color.BLACK,ASPHALT,STONE,PAVING,LAND.grass,TRACK,LAND.water,PAVING]

# Worker-local rasterizer. Half-open scanlines handle holes around islands
# in closed roads and clip even very large polygons to the current tile.
var image := Image.create_empty(PIXELS,PIXELS,false,Image.FORMAT_RGBA8)
var scale: float
var rows: Array[Array] = []

func _fill(rings: Array, ink: Color) -> void:
	var top := PIXELS
	var end := 0
	for ring: PackedVector2Array in rings:
		if ring.size()<3:
			continue
		var a := ring[-1]*scale
		for point in ring:
			var b := point*scale
			var first := maxi(0,ceili(minf(a.y,b.y)-0.5))
			var last := mini(PIXELS,ceili(maxf(a.y,b.y)-0.5))
			if first<last:
				var slope := (b.x-a.x)/(b.y-a.y)
				var x := a.x+(first+0.5-a.y)*slope
				for y in range(first,last):
					rows[y].append(clampi(ceili(x-0.5),0,PIXELS))
					x += slope
				top = mini(top,first)
				end = maxi(end,last)
			a = b
	for y in range(top,end):
		var row := rows[y]
		if row.is_empty():
			continue
		row.sort()
		for i in range(0,row.size()-1,2):
			var width: int = row[i+1]-row[i]
			if width>0:
				image.fill_rect(Rect2i(row[i],y,width,1),ink)
		row.clear()

static func _surface(road: Dictionary) -> Color:
	match road.surface:
		"sett","cobblestone","unhewn_cobblestone","paving_stones","paving_stones:20","brick":
			return STONE
		"concrete","concrete:plates","concrete:lanes","metal","wood":
			return PAVING
		"grass","grass_paver":
			return LAND.grass
		"gravel","fine_gravel","ground","unpaved","sand","dirt","earth","mud","compacted","pebblestone","woodchips":
			return TRACK
		"":
			if road.kind in ["pedestrian","footway","steps"]:
				return STONE
			if road.kind in ["track","path"]:
				return TRACK
	return ASPHALT

func _raster(data: Dictionary, size: float, bridges: Bridges, height: Callable) -> void:
	scale = PIXELS/size
	rows.resize(PIXELS)
	image.fill(Color("9faa6a04"))
	for kind: String in LAND:
		for area: Dictionary in data.land:
			if area.kind==kind:
				_fill([area.points],LAND[kind])
	# Gravel off the street. Inset rails keep the street tyre material.
	for rail: Dictionary in data.rails:
		if rail.bridge or rail.tunnel:
			continue
		var line: PackedVector2Array = rail.points
		for i in line.size()-1:
			if rail.inset[i] or rail.rise[i] or rail.rise[i+1]:
				continue
			var n: Vector2 = line[i].direction_to(line[i+1]).orthogonal()*(rail.gauge*0.5+0.88)
			_fill([PackedVector2Array([line[i]-n,line[i]+n,line[i+1]+n,line[i+1]-n])],TRACK)
	bridges.add_decks(data,size,height)
	for road: Dictionary in data.roads:
		if road.points.size()<2:
			continue
		if road.bridge:
			if not road.structure:
				bridges.add(road,data.roads,height,size,_surface(road),PAVING,data)
		elif road.kind in ["path","steps","footway","cycleway","bridleway"]:
			_fill(Geometry2D.offset_polyline(road.points,0.5*road.width,
				Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND),_surface(road))
	# Tyre probes and the road mesh are derived from the same outlines.
	for face: Dictionary in data.faces:
		_fill([face.points],SURFACE[face.code])

static func prepare(data: Dictionary, height: Callable, size: float) -> Dictionary:
	var tunnel: Tunnels
	if data.has("tubes"):
		tunnel = Tunnels.new()
		tunnel.build(data.tubes,size)
	var painter := new()
	var bridges := Bridges.new()
	painter._raster(data,size,bridges,height)
	var image: Image = painter.image
	var step := size/STEPS
	var stride := STEPS+1
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var solid := PackedVector3Array()
	var loose := PackedVector3Array()
	# The one-sample border gives identical lighting on shared vertices.
	var heights := PackedFloat32Array()
	for z in range(-1,STEPS+2):
		for x in range(-1,STEPS+2):
			heights.append(height.call(Vector2(x,z)*step))
	Roadbed.new().fit(data,height,heights,size,STEPS)
	bridges.fit_banks(data,heights,step,STEPS)
	# Keep the mountain above the roof. At the portals separate the
	# approach from the upper layer instead of spanning it with a ramp.
	var portal := {}
	var roads := Roads.new()
	for z in stride:
		for x in stride:
			var k := (z+1)*(stride+2)+x+1
			var slope := Vector3(heights[k-1]-heights[k+1],2*step,heights[k-stride-2]-heights[k+stride+2])
			normals.append(slope.normalized())
			var y := heights[k]
			if tunnel:
				var sec := tunnel.section(Vector2(x,z)*step)
				if sec.z<10 and sec.y> -14:
					var blend := 1-smoothstep(4,10,sec.z)
					if sec.y>Tunnels.APRON:
						y = lerpf(y,maxf(y,sec.x+7.0),blend)
					else:
						y = lerpf(y,sec.x-0.045,blend*smoothstep(-14,0,sec.y))
					if absf(sec.y-Tunnels.APRON)<6 and sec.z<5:
						portal[vertices.size()] = sec.y>Tunnels.APRON
			vertices.append(Vector3(x*step,y,z*step))
			uv.append(Vector2(x,z)/STEPS)
	indices.resize(6*STEPS*STEPS)
	var offset := 0
	for z in STEPS:
		for x in STEPS:
			var i := z*stride+x
			var j := i+stride
			indices[offset] = i
			indices[offset+1] = i+1
			indices[offset+2] = j
			indices[offset+3] = j
			indices[offset+4] = i+1
			indices[offset+5] = j+1
			# Choose each triangle's grip at its centroid. The faces themselves
			# come verbatim from the visual mesh, including on steep roads.
			for half in 2:
				if tunnel:
					var upper := false
					var lower := false
					for n in 3:
						var vertex := indices[offset+n]
						if portal.has(vertex):
							if portal[vertex]:
								upper = true
							else:
								lower = true
					if upper and lower:
						roads.openings[offset/3] = true
						indices[offset+1] = indices[offset]
						indices[offset+2] = indices[offset]
						offset += 3
						continue
				var p := (Vector2(x,z)+Vector2.ONE*((1+half)/3.0))*PIXELS/STEPS
				var faces := loose if image.get_pixelv(Vector2i(p)).a8>=SOFT else solid
				for n in 3:
					faces.append(vertices[indices[offset+n]])
				offset += 3
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = indices
	# Retain a smaller, unfiltered copy for the tyres. The full colour map
	# only needs to survive until the renderer has uploaded its mip chain.
	var mask := image.duplicate() as Image
	mask.resize(PIXELS/2,PIXELS/2,Image.INTERPOLATE_NEAREST)
	mask.convert(Image.FORMAT_LA8)
	image.generate_mipmaps()
	roads.build(data,vertices,STEPS,size)
	var rails := Rails.new()
	rails.build(data,vertices,STEPS,size,height,bridges)
	var surface := func(p: Vector2) -> float:
		if p.x<0 or p.y<0 or p.x>size or p.y>size:
			return height.call(p)
		return Roads.elevation(vertices,p/step,STEPS)
	var signs := TransportSigns.prepare(data,surface,bridges.grid,size)
	return {"surface":surface,"tunnel":tunnel,"mesh":arrays,"image":image,"solid":solid,"loose":loose,"mask":mask,"size_m":size,
			"bridges":bridges,"roads":roads,"rails":rails,"signs":signs}

static func attach(root: Node3D, prepared: Dictionary) -> void:
	root.set_meta("ground_mask",prepared.mask)
	root.set_meta("ground_scale",PIXELS*0.5/prepared.size_m)
	root.set_meta("ground_vertices",prepared.mesh[Mesh.ARRAY_VERTEX])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,prepared.mesh)
	var material := ShaderMaterial.new()
	material.shader = ShaderSource
	material.set_shader_parameter("map",ImageTexture.create_from_image(prepared.image))
	var part := MeshInstance3D.new()
	part.name = "Ground"
	part.mesh = mesh
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(part)
	if not prepared.solid.is_empty():
		Circuit.collision(root,"Tarmac",prepared.solid,1)
	if not prepared.loose.is_empty():
		Circuit.collision(root,"Gravel",prepared.loose,1)
	if prepared.tunnel:
		prepared.tunnel.attach(root)
	prepared.roads.attach(root)
	prepared.bridges.attach(root)
	prepared.rails.attach(root)
	TransportSigns.attach(root,prepared.signs)

static func _material(tile: Node3D, local: Vector2) -> int:
	var mask: Image = tile.get_meta("ground_mask")
	var texel := Vector2i(local*float(tile.get_meta("ground_scale")))
	return maxi(1,mask.get_pixelv(texel.clampi(0,mask.get_width()-1)).a8)

# (material, elevation) from the uppermost accessible triangle.
static func surface_at(tile: Node3D, local: Vector2, height := INF) -> Vector2:
	if tile.has_meta("tunnels") and is_finite(height):
		var tunnel: Tunnels = tile.get_meta("tunnels")
		var floor_hit := Bridges.sample(tunnel.floor_mesh.grid,local,height)
		if floor_hit.x>0 and height<floor_hit.y+5.5:
			return floor_hit
	var upper := Vector2(0,-INF)
	if tile.has_meta("bridge_grid"):
		upper = Bridges.sample(tile.get_meta("bridge_grid"),local,height)
		# A wheel can hit a deck owned by the neighbouring tile.
		if upper.x>0 and not Rect2(Vector2.ZERO,Vector2.ONE*PIXELS*0.5/tile.get_meta("ground_scale")).has_point(local):
			return upper
	# Interpolate on the very triangle used by the Jolt wheel ray.
	# A second bilinear sample of the DEM would round the diagonals.
	var vertices: PackedVector3Array = tile.get_meta("ground_vertices")
	var cell := local*(STEPS*float(tile.get_meta("ground_scale"))/(PIXELS*0.5))
	var y := Roads.elevation(vertices,cell,STEPS)
	return upper if upper.y>=y else Vector2(_material(tile,local),y)

static func road_height(tile: Node3D, local: Vector2, height := INF) -> float:
	return surface_at(tile,local,height).y

static func material_at(tile: Node3D, local: Vector2, height := INF) -> int:
	if not tile.has_meta("bridge_grid") and not tile.has_meta("tunnels"):
		return _material(tile,local)
	return int(surface_at(tile,local,height).x)

# The regular Tarmac/Gravel meshes govern rolling resistance for the
# fallback car. Classic uses these same texels through its 72 Hz probes.
static func contact(car: Car) -> int:
	var votes := [0,0,0,0,0,0,0]
	var best := 0
	for wheel in car.wheels:
		if not wheel.is_colliding() or not is_instance_valid(wheel.get_collider()):
			continue
		var tile := wheel.get_collider().get_parent() as Node3D
		if not tile or not tile.has_meta("ground_mask"):
			continue
		var p := tile.to_local(wheel.get_collision_point())
		var code := material_at(tile,Vector2(p.x,p.z),p.y)
		if not car.handling and wheel is Car.Easy:
			wheel.current_cof = GRIP[code]
		votes[code] += 1
		if votes[code]>votes[best]:
			best = code
	return best
