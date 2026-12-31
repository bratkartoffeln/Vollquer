extends RefCounted
## One continuous height field. Roads and junctions are painted onto it, so
## crossing two ways never creates a second surface under the wheel rays.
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
const EDGE := Color("5b574f00")
const KERB := Color("d6cdb600")
const STRIPE := Color("fff3d300")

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

func _stroke(road: Dictionary, extra: float, ink: Color) -> void:
	_fill(Geometry2D.offset_polyline(road.points,0.5*road.width+extra,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND),ink)

# Retain the phase across short segments and tile boundaries. The same
# complete way is available to each tile, including the off-screen parts.
func _dashes(points: PackedVector2Array, size: float) -> void:
	var bounds := Rect2(0,0,size,size).grow(0.25)
	var offset := 0.0
	for i in points.size()-1:
		var a := points[i]
		var b := points[i+1]
		var length := a.distance_to(b)
		if length>0.01 and bounds.intersects(Rect2(a,b-a).abs(),true):
			var dir := (b-a)/length
			var side := dir.orthogonal()*0.13
			var pos := 4.0-fmod(offset,8.0)
			while pos<length:
				if pos+3.0>0:
					var p := a+dir*maxf(0,pos)
					var q := a+dir*minf(length,pos+3.0)
					_fill([PackedVector2Array([p-side,p+side,q+side,q-side])],STRIPE)
				pos += 8.0
		offset += length

func _raster(data: Dictionary, size: float) -> void:
	scale = PIXELS/size
	rows.resize(PIXELS)
	image.fill(Color("9faa6a04"))
	for kind: String in LAND:
		for area: Dictionary in data.land:
			if area.kind==kind:
				_fill([area.points],LAND[kind])
	# Paths first, then kerbs around the union of the roads. A crossing
	# never retains a kerb or pavement across the middle of the junction.
	var roads: Array[Dictionary] = []
	for road: Dictionary in data.roads:
		if road.points.size()<2:
			continue
		if road.kind in ["path","steps","footway","cycleway","bridleway"]:
			_stroke(road,0,_surface(road))
		else:
			roads.append(road)
	# All tiles use the same paint order, including at a shared junction.
	roads.sort_custom(func(a,b):
		if a.bridge!=b.bridge:
			return b.bridge
		if a.tunnel!=b.tunnel:
			return a.tunnel
		if a.width!=b.width:
			return a.width<b.width
		if a.kind!=b.kind:
			return a.kind<b.kind
		return a.surface<b.surface)
	for road in roads:
		if road.width>=4:
			_stroke(road,1.3,PAVING)
	for road in roads:
		_stroke(road,0.48,EDGE)
	for road in roads:
		_stroke(road,0.28,KERB)
	for road in roads:
		var ink := _surface(road)
		_stroke(road,0,ink)
		if ink==ASPHALT and road.width>=5.7 and not road.oneway and road.kind in [
				"motorway","trunk","primary","secondary","tertiary","unclassified","residential"]:
			_dashes(road.points,size)

static func prepare(data: Dictionary, height: Callable, size: float) -> Dictionary:
	var painter := new()
	painter._raster(data,size)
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
	for z in stride:
		for x in stride:
			var k := (z+1)*(stride+2)+x+1
			var slope := Vector3(heights[k-1]-heights[k+1],2*step,heights[k-stride-2]-heights[k+stride+2])
			normals.append(slope.normalized())
			vertices.append(Vector3(x*step,heights[k],z*step))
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
	return {"mesh":arrays,"image":image,"solid":solid,"loose":loose,"mask":mask,"size_m":size}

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

static func material_at(tile: Node3D, local: Vector2) -> int:
	var mask: Image = tile.get_meta("ground_mask")
	var texel := Vector2i(local*float(tile.get_meta("ground_scale")))
	return maxi(1,mask.get_pixelv(texel.clampi(0,mask.get_width()-1)).a8)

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
		var code := material_at(tile,Vector2(p.x,p.z))
		if not car.handling and wheel is Car.Easy:
			wheel.current_cof = GRIP[code]
		votes[code] += 1
		if votes[code]>votes[best]:
			best = code
	return best
