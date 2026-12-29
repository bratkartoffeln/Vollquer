extends RefCounted
## Tokyo Bullet. Fit metalwork to the original facade and roof triangles
## before the road mesh is refined. Keep the glass and neon UVs intact.
const Joinery = preload("canada_props.gd")
const Parts = preload("traffic_mesh.gd")
const WALLS := [24,25,26,27,40,41,43,69,70,71,84,88,101,102,103,116,117,118,119,164,208,209,210,211,224,225,226,227]
const SIGNS := [44,45,46,47,60,61,62,64]
const ROOFS := [231,244]
# Height of the join between the shop name and display windows in the tile.
const SHOPS := {42:21,123:21,165:22,185:38,186:20,200:22,202:22,213:20,216:24,240:29,246:26}
const STEEL := Color("778797")
const METAL := Color("373e4c")
const BRONZE := Color("ac8055")
const STONE := Color("c6bda8")
const UP := Vector3.UP
var trim := Joinery.new()
var blocks: Dictionary[Vector2i,Parts] = {}
var posts := {}

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or terrain.has_node("TokyoTown"):
		return
	var town := new()
	var baked: bool = level.reflected and terrain.basis.determinant()>0.0
	town._assemble(terrain.mesh.surface_get_arrays(0),baked)
	for i in level.sources.size():
		if level.source_types[i]==354:
			var bulb: Vector3 = level.sources[i]*Parts.SCALE
			if level.reflected:
				bulb.x = -bulb.x
			town._lamp(bulb)
	if town.blocks.is_empty():
		return
	var group := Node3D.new()
	group.name = "TokyoTown"
	if baked:
		group.scale.x = -1.0
	terrain.add_child(group)
	for batch: Parts in town.blocks.values():
		if batch.points.is_empty():
			continue
		batch.tags.fill(Joinery.TRIM)
		var part := MeshInstance3D.new()
		part.mesh = batch.build()
		part.material_override = level.paint
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.extra_cull_margin = 30.0
		group.add_child(part)

func _block(center: Vector3) -> void:
	var sector := Vector2i((Vector2(center.x,center.z)/100).floor())
	if not blocks.has(sector):
		blocks[sector] = Parts.new()
	trim.mesh = blocks[sector]

func _assemble(arrays: Array, baked: bool) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var scale := Parts.SCALE
	if baked:
		scale.x = -1.0
	for first in range(0,points.size(),3):
		var tile := Vector2i(uv[first]*16)
		var id := tile.x+tile.y*16
		if id not in WALLS and id not in ROOFS and id not in SIGNS and id not in SHOPS:
			continue
		var p := points[first]*scale
		var q := points[first+1]*scale
		var r := points[first+2]*scale
		var area := (q-p).cross(r-p)
		if area.length_squared()<1.0:
			continue
		var n := area.normalized()
		var origin := Vector2(tile*64)
		var a := uv[first]*1024-origin
		var b := uv[first+1]*1024-origin
		var c := uv[first+2]*1024-origin
		if absf((b-a).cross(c-a))<1.0:
			continue
		_block((p+q+r)/3)
		if id in ROOFS:
			if n.y>0.4 and area.length()>25.0:
				_roof([p,q,r],[a,b,c],n)
		elif absf(n.y)<0.3:
			_wall(id,[p,q,r],[a,b,c],n)

func _wall(id: int, xyz: Array, st: Array, n: Vector3) -> void:
	var warm := id in [24,25,26,27,88,116,117,118,119,200,202,213,216]
	var metal := BRONZE if warm else STEEL
	for i in 3:
		var j := (i+1)%3
		var a: Vector3 = xyz[i]
		var b: Vector3 = xyz[j]
		var span: Vector2 = (st[j]-st[i]).abs()
		var along := (b-a).normalized()
		var rise := absf(along.y)
		var post := span.x<1 and span.y>54 and rise>0.94
		var crossbar := span.y<1 and span.x>9 and rise<0.24
		if id in SIGNS:
			# The two printed sides share a single casing. Joinery deduplicates
			# matching edges regardless of the winding of the reverse side.
			if post or crossbar:
				trim._beam(a,b,0.17,METAL,0.22)
			continue
		# A small expansion joint keeps neighbouring end caps disjoint.
		var joint := along*0.02
		if post:
			# The two walls meeting at a corner can disagree on floor
			# height. A shared foot must still have only one mullion.
			var foot := a if a.y<b.y else b
			if not posts.has(foot):
				posts[foot] = true
				trim._beam(a+joint,b-joint,0.26,metal)
		elif crossbar and st[i].y<4 and span.x>53 and a.distance_to(b)>4:
			trim._beam(a+joint+n*0.08,b-joint+n*0.08,0.46,metal,0.24)
			if id in SHOPS:
				var k := (i+2)%3
				var bottom: Vector3 = xyz[k]
				var height := minf(a.y,b.y)-bottom.y
				if height>5.0 and st[k].y>SHOPS[id]:
					var drop := UP*height*inverse_lerp(st[i].y,st[k].y,SHOPS[id])
					_awning(id,a-drop,b-drop,n)

func _awning(id: int, a: Vector3, b: Vector3, n: Vector3) -> void:
	var canvas := Color("963e36") if id in [42,165,185,213] else Color("286269")
	var inset := (b-a).normalized()*0.37
	a += inset-n*0.15
	b -= inset+n*0.15
	var reach := n*1.14-UP*0.28
	trim.mesh.face(a,b,b+reach,a+reach,canvas)
	trim._beam(a+reach,b+reach,0.12,canvas.darkened(0.18),0.33)
	trim._beam(a+reach-UP*0.17,b+reach-UP*0.17,0.13,STONE,0.06)

func _roof(xyz: Array, st: Array, n: Vector3) -> void:
	# Follow constant U across each half of a sloping metal roof so the
	# folds meet on the diagonal, including on skewed and rotated panels.
	for k in range(1,7):
		var u := 2.0+60.0*k/7.0
		var ends: Array[Vector3] = []
		for i in 3:
			var j := (i+1)%3
			if (st[i].x<u)!=(st[j].x<u):
				ends.append(xyz[i].lerp(xyz[j],inverse_lerp(st[i].x,st[j].x,u)))
		if ends.size()!=2 or ends[0].distance_squared_to(ends[1])<0.04:
			continue
		var a := ends[0]
		var b := ends[1]
		var side := (b-a).cross(n).normalized()*0.068
		trim.mesh.face(a-side,b-side,b+n*0.09,a+n*0.09,METAL)
		trim.mesh.face(a+n*0.09,b+n*0.09,b+side,a+side,STEEL)
	if n.y>0.998 and st[0].y<4 and st[1].y>60:
		var center: Vector3 = (xyz[0]+xyz[1]+xyz[2])/3
		trim.mesh.box(center+UP*0.32,Vector3(2.7,0.94,1.8),STEEL)
		for x in [-0.65,0.65]:
			var fan := center+Vector3(x,0.8,0)
			trim.mesh.rod(fan-UP*0.04,fan+UP*0.07,0.53,METAL,12)
			for z in [-0.21,0.0,0.21]:
				trim.mesh.box(fan+Vector3(0,0.08,z),Vector3(0.88,0.03,0.045),STONE)

func _lamp(bulb: Vector3) -> void:
	_block(bulb)
	# All 17 posts share a fixed height relative to the source, including
	# the raised street. Leave the existing glass and light visible.
	var foot := bulb-UP*5.35
	trim.mesh.band(foot,foot+UP*0.67,UP,0.57,0.45,METAL,10)
	trim.mesh.rod(foot+UP*0.65,foot+UP*0.76,0.48,BRONZE)
	var crown := bulb+UP*1.19
	trim.mesh.rod(crown-UP*0.13,crown,0.54,BRONZE)
	trim.mesh.band(crown,crown+UP*0.32,UP,0.61,0.15,METAL,10)
	trim.mesh.rod(crown+UP*0.3,crown+UP*0.41,0.16,BRONZE)
