extends Node3D
## Yodel Peaks in December. The timber work, cables and lamps follow the
## same chalet frames and moving branch tips as the daytime scenery.
const Chalets = preload("alpine_town.gd").Chalets
const Stand = preload("canada_forest.gd").Stand
const SCALE = preload("traffic_mesh.gd").SCALE
const TRIM = preload("canada_props.gd").TRIM
const UP := Vector3.UP
const CORD := Color("244338")
const WOOD := Color("7d3920")
const GOLD := Color("ffb746")
const STRAND := [GOLD,Color("ff3e23"),GOLD,Color("43e6a1"),GOLD,Color("65afff")]
# Static generation happens in the unmirrored village, route 154–173.
# Isolated huts and the forest along the ski run stay unadorned.
const VILLAGE := Rect2(-336,96,190,202)

class Batch:
	var mount := Stand.new()
	var lamps := Stand.new()

var batches: Dictionary[Vector2i,Batch] = {}
var pegs := {}
var batch: Batch
var paint: ShaderMaterial
var glow := ShaderMaterial.new()

static func add_to(level) -> void:
	if level.has_node("AlpineChristmas"):
		return
	var scene := new()
	scene.name = "AlpineChristmas"
	if level.reflected:
		scene.scale.x = -1.0
	var village := level.get_node_or_null("Terrain/AlpineTown") as Chalets
	if village:
		# Vary the decorated windows without consuming any race randomness.
		var ornaments := RandomNumberGenerator.new()
		ornaments.seed = 1224
		for sill in village.sills:
			if ornaments.randf()<0.45:
				scene._arch(sill)
		for i in range(0,village.eaves.size(),2):
			scene._garland(village.eaves[i],village.eaves[i+1],false)
		for i in range(0,village.rails.size(),2):
			scene._garland(village.rails[i],village.rails[i+1],true)
	var forest := level.get_node_or_null("AlpineForest") as Node3D
	if forest:
		for stand: MeshInstance3D in forest.get_children():
			scene._branches(stand.mesh.surface_get_arrays(0))
	if scene.batches.is_empty():
		scene.free()
		return
	scene.paint = level.paint
	scene.glow.shader = preload("alpine_christmas.gdshader")
	scene.glow.render_priority = -1 # Under mountain fog and falling snow.
	scene.glow.set_shader_parameter("night",level.paint.get_shader_parameter("night")==true)
	for block: Batch in scene.batches.values():
		block.mount.add(scene,scene.paint)
		block.lamps.add(scene,scene.glow)
	scene.batch = null
	scene.batches.clear()
	scene.pegs.clear()
	scene.process_priority = 10
	level.add_child(scene)

# Keep the projected centres coincident with the wires, including in
# split screen, where the two views have independent terrain matrices.
func _process(_delta: float) -> void:
	visible = paint.get_shader_parameter("overview")!=true
	if visible:
		for param in [&"elevation",&"wind_time",&"cutaway",&"driver"]:
			glow.set_shader_parameter(param,paint.get_shader_parameter(param))

func _select(p: Vector3, phase := 1.0) -> void:
	var key := Vector2i((Vector2(p.x,p.z)/62).floor())
	if not batches.has(key):
		batches[key] = Batch.new()
	batch = batches[key]
	batch.mount.tag = Vector2(TRIM.x,phase)

func _strip(a: Vector3, b: Vector3, w: Vector3, tint: Color, bend := 0.0) -> void:
	var mesh := batch.mount
	var k := mesh.points.size()
	for p: Vector3 in [a-w,b-w,b+w,a+w]:
		mesh.point(p/SCALE,tint,bend)
	mesh.face(k,k+1,k+2)
	mesh.face(k,k+2,k+3)

func _lamp(p: Vector3, hue: Color, radius: float, bend := 0.0) -> void:
	var mesh := batch.lamps
	mesh.tag = Vector2(radius,batch.mount.tag.y)
	var k := mesh.points.size()
	for uv: Vector2 in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		mesh.point(p/SCALE,hue,bend,uv)
	mesh.face(k,k+1,k+2)
	mesh.face(k,k+2,k+3)

# A curved, dark cherrywood Schwibbogen catches the light from the panes.
# Leave an opening below the bow and mount the candles along its arch.
func _arch(frame: Transform3D) -> void:
	if not VILLAGE.has_point(Vector2(frame.origin.x,frame.origin.z)):
		return
	var x := frame.basis.x*0.83
	var height := minf(frame.basis.y.length()*1.60,x.length()*1.1)
	var y := frame.basis.y.normalized()*height
	var base := frame.origin+frame.basis.z*0.07+UP*0.045
	_select(base)
	_strip(base-x,base+x,UP*0.057,WOOD)
	var previous := base+x
	for i in range(1,11):
		var angle := PI*i/10
		var point := base+x*cos(angle)+y*(0.62*sin(angle))
		_strip(previous,point,y*0.075,WOOD)
		previous = point
		if i%2==1:
			var flame := point+y*0.25
			_strip(point,flame,x*0.048,Color("d69343"))
			_lamp(flame+y*0.036,GOLD,clampf(height*0.45,0.24,0.55))

func _garland(a: Vector3, b: Vector3, balcony: bool) -> void:
	if not VILLAGE.has_point(Vector2(a.x,a.z)):
		return
	_select((a+b)*0.5)
	var spans := maxi(1,roundi(a.distance_to(b)/(3.6 if balcony else 4.5)))
	if not balcony:
		var inward := UP.cross(b-a).normalized()
		for i in spans+1:
			var anchor := a.lerp(b,float(i)/spans)
			if not pegs.has(anchor):
				pegs[anchor] = true
				_strip(anchor,anchor+inward*0.38,UP*0.034,WOOD)
	var previous := a
	for i in range(1,spans*5+1):
		var t := float(i)/(spans*5)
		var sag := sin(PI*(i%5)/5.0)
		var point := a.lerp(b,t)-UP*((0.43 if balcony else 0.57)*sag)
		_strip(previous,point,UP*(0.08 if balcony else 0.031),CORD)
		_lamp(point-UP*0.06,GOLD if balcony else STRAND[i%STRAND.size()],0.75 if balcony else 0.92)
		previous = point

# The Stand mesh has UV.x=1 at the centre of a whorl and 2 at each
# branch tip. Use the actual post-snow positions, bend and wind phase.
func _branches(arrays: Array) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var tag: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var color: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var tips := PackedVector3Array()
	var phase := 0.0
	var bend := 0.0
	var tier := 0
	var dress := false
	for i in points.size():
		if uv[i].x==1:
			if not tips.is_empty():
				_chain(tips,bend,phase)
				tips.clear()
			tier = tier+1 if phase==tag[i].y else 0
			phase = tag[i].y
			bend = color[i].a
			dress = tier%2==0 and VILLAGE.has_point(Vector2(points[i].x,points[i].z))
		elif dress and uv[i].x==2:
			tips.append(points[i]*SCALE)
	if not tips.is_empty():
		_chain(tips,bend,phase)

func _chain(tips: PackedVector3Array, bend: float, phase: float) -> void:
	_select(tips[0],phase)
	var previous := tips[-1]
	for i in tips.size():
		var point := tips[i]
		var mid := previous.lerp(point,0.5)-UP*minf(0.28,point.distance_to(previous)*0.12)
		_strip(previous,mid,UP*0.029,CORD,bend)
		_strip(mid,point,UP*0.029,CORD,bend)
		_lamp(point-UP*0.056,STRAND[i%STRAND.size()],0.84,bend)
		previous = point
