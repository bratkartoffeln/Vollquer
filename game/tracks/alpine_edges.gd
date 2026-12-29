extends RefCounted
## Render-only closures on Yodel Peaks. The original points remain at the
## front of the rounded mesh, in local space even on mirrored courses.
const CAP := 165
const SIDE := 197
const CROWN := 236
var crowns := {}
var walls := {}
var boards := {}
var cliffs := {225:[],226:[],242:[],243:[]}
var ridge := {58:{},191:{},192:{},209:{},210:{},194:{}}
var tunnel := {}
var snow_top := {}
var snow_left := {}
var snow_bottom := {}
var shade := {}
var points := PackedVector3Array()
var uv := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or not level.layers or terrain.has_node("AlpineEdges"):
		return
	var edges := new()
	edges._scan(terrain.mesh.surface_get_arrays(0),level.layers.faces)
	edges._barriers()
	edges._rock()
	edges._skyline()
	edges._snow()
	if edges.points.is_empty():
		return
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = edges.points
	arrays[Mesh.ARRAY_TEX_UV] = edges.uv
	arrays[Mesh.ARRAY_COLOR] = edges.colors
	arrays[Mesh.ARRAY_INDEX] = edges.indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var part := MeshInstance3D.new()
	part.name = "AlpineEdges"
	part.mesh = mesh
	part.material_override = level.paint
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.extra_cull_margin = 32.0
	terrain.add_child(part)

func _scan(arrays: Array, faces: int) -> void:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var st: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var tint: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for first in range(0,mini(faces*3,v.size()),3):
		var cell := Vector2i(st[first]*16)
		var tile := cell.x+16*cell.y
		if tile not in [CAP,CROWN,SIDE,45,63] and not cliffs.has(tile) and not ridge.has(tile):
			continue
		for i in 3:
			var j := first+i
			var k := first+(i+1)%3
			var a := v[j]
			var b := v[k]
			var s := st[j]*1024-Vector2(cell)*64
			var t := st[k]*1024-Vector2(cell)*64
			var vertical := absf(s.x-t.x)<1.0 and absf(s.y-t.y)>54.0
			if tile==CROWN or tile==CAP:
				if tile==CAP or (absf(s.y-t.y)<1.0 and absf(s.x-t.x)>54.0):
					var key := [a,b] if a<b else [b,a]
					crowns[key] = crowns.get(key,0)+(2 if tile==CAP else 1)
			elif tile==SIDE:
				if vertical:
					var top := a if s.y<t.y else b
					walls[top] = Vector3.INF if walls.has(top) else (b if top==a else a)
			elif tile==45:
				if s.y>54.0 and t.y>54.0 and absf(s.x-t.x)>54.0:
					boards[a if s.x<t.x else b] = b if s.x<t.x else a
			elif tile==63:
				if vertical and s.x<8.0:
					tunnel[a if s.y<t.y else b] = b if s.y<t.y else a
			else:
				shade[a] = tint[j]
				if cliffs.has(tile):
					if vertical and (s.x>32.0)==(tile==225 or tile==242):
						cliffs[tile].append([a,b] if s.y<t.y else [b,a])
				elif tile==58 or tile==191 or tile==192:
					if vertical and (s.x>32.0)==(tile!=192):
						ridge[tile][a if s.y>t.y else b] = b if s.y>t.y else a
					elif tile==58:
						if vertical:
							snow_left[a if s.y>t.y else b] = b if s.y>t.y else a
						elif absf(s.y-t.y)<1.0 and absf(s.x-t.x)>54.0:
							var side := snow_top if s.y<8.0 else snow_bottom
							side[a if s.x<t.x else b] = b if s.x<t.x else a
				elif s.y<8 and t.y<8 and absf(s.x-t.x)>54.0:
					ridge[tile][a if s.x<t.x else b] = b if s.x<t.x else a

func _patch(tile: int, a: Vector3, b: Vector3, c: Vector3, d:=Vector3.INF, width:=60.0) -> void:
	var cell := Vector2(tile%16,tile>>4)*64+Vector2(2,2)
	var coords := [cell,cell+Vector2(width,0),cell+Vector2(width,60),cell+Vector2(0,60)]
	var corners := [a,b,c,d]
	var start := points.size()
	indices.append_array([start,start+1,start+2])
	if d.is_finite():
		indices.append_array([start,start+2,start+3])
	for i in (4 if d.is_finite() else 3):
		points.append(corners[i])
		uv.append(coords[i]/1024.0)
		colors.append(shade.get(corners[i],Color.WHITE) if tile!=CAP else Color.WHITE)

func _barriers() -> void:
	# Only a single snow crown bordered by two open side edges is an end.
	for key: Array in crowns:
		if crowns[key]!=1:
			continue
		var left: Vector3 = walls.get(key[0],Vector3.INF)
		var right: Vector3 = walls.get(key[1],Vector3.INF)
		if left.is_finite() and right.is_finite():
			_patch(CAP,key[0],key[1],right,left)
			# The timber retaining wall meets one foot of the cap. Tie its
			# other foot to the same point used by the adjacent seam patch.
			var anchor := left if boards.has(left) else right
			var tip := right if anchor==left else left
			if boards.has(anchor):
				var foot := Geometry3D.get_closest_point_to_segment(tip,anchor,boards[anchor])
				if not foot.is_equal_approx(anchor) and foot.distance_to(tip)<0.24:
					_patch(45,tip,anchor,foot)

func _rock() -> void:
	# The two courses of rock in the ravine have a small stagger at the
	# same vertical joint. Bridge just that strip with the left atlas edge.
	for tile: int in [225,242]:
		for a: Array in cliffs[tile]:
			for b: Array in cliffs[tile+1]:
				var gap := maxf(a[0].distance_to(b[0]),a[1].distance_to(b[1]))
				if gap>0.001 and gap<0.24:
					_patch(tile+1,a[0],b[0],b[1],a[1],1.0)

func _skyline() -> void:
	# The last uncovered ledge behind the chalet lacks the continuation
	# of the snowy ridge. Taper it into the three neighbouring rock faces.
	for foot: Vector3 in ridge[191]:
		if ridge[192].has(foot) or not ridge[209].has(foot):
			continue
		var sill: Vector3 = ridge[191][foot]
		var a: Vector3 = ridge[209][foot]
		if not ridge[58].has(sill) or not ridge[210].has(a):
			continue
		var b: Vector3 = ridge[210][a]
		if not ridge[194].has(b):
			continue
		var crest: Vector3 = ridge[58][sill]
		var high := a+(crest-foot)*0.84
		var low := b+(crest-foot)*0.49
		shade[high] = shade[crest]
		shade[low] = shade[sill]
		_patch(191,sill,a,foot)
		_patch(58,crest,high,a,sill)
		_patch(210,high,low,b,a)
		_patch(194,low,ridge[194][b],b)

func _snow() -> void:
	for start: Vector3 in snow_top:
		var end: Vector3 = snow_top[start]
		# Two roof spans meet one straight bank under the slatted tunnel
		# fence. The centre of the roof sits slightly above the bank.
		if tunnel.has(start) and tunnel.get(tunnel[start])==end:
			_patch(58,start,end,tunnel[start])
		# At the back of the village the ground ends at the rear walls.
		# Close the flat recess up to the foot of the long mountain face.
		if not snow_left.has(start) or not snow_bottom.has(end) or start.distance_to(end)<27.0:
			continue
		var a: Vector3 = snow_left[start]
		var b: Vector3 = snow_bottom[end]
		if not ridge[58].has(b):
			continue
		var c: Vector3 = ridge[58][b]
		if a.distance_to(c)<16.0 and absf(a.y-c.y)<0.15:
			_patch(58,start,end,b)
			_patch(58,start,b,c,a)
