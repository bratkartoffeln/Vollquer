extends RefCounted
## Render-only masonry for both bores on Yodel Peaks. Fit the lining to the
## finished road shoulders, including the bank and bend in the uphill tunnel.
const Parts = preload("traffic_mesh.gd")
const TRIM = preload("canada_props.gd").TRIM
const UP := Vector3.UP
const BLOCKS := 21
const ARCH := 2*BLOCKS
const SPRING := 3.05
const RISE := 5.18
const STONE := Color("828589")
const MORTAR := Color("383d47")
const SNOW := Color("ddeaf0")
var mesh := Parts.new()
var rng := RandomNumberGenerator.new()

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or not level.shade or terrain.has_node("AlpineTunnels"):
		return
	var arrays := terrain.mesh.surface_get_arrays(0)
	var xyz: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var solid: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# Tile 49 only occurs on the tunnel floors. The second half of each
	# floor uses a rotated tile, so both U edges can belong to either wall.
	var shoulders := {}
	for i in range(0,solid.size(),3):
		if Vector2i(uv[solid[i]]*16)!=Vector2i(1,3):
			continue
		for j in 3:
			var k := solid[i+j]
			if absf(uv[k].x*16-1.5)>0.42:
				shoulders[xyz[k]] = true
	var inverse := terrain.transform.affine_inverse()
	var group := Node3D.new()
	group.name = "AlpineTunnels"
	for gate: int in [43,141]:
		if level.route.size()<=gate+2:
			continue
		var tunnel := new()
		var start: Vector3 = level.route[gate]
		var finish: Vector3 = level.route[gate+2]
		tunnel._build(shoulders,inverse*start,inverse*finish,gate)
		if tunnel.mesh.points.is_empty():
			continue
		tunnel.mesh.tags.fill(TRIM)
		var part := MeshInstance3D.new()
		part.name = "Vault%d"%gate
		part.mesh = tunnel.mesh.build()
		part.material_override = level.paint
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.extra_cull_margin = 32.0
		group.add_child(part)
	if group.get_child_count():
		terrain.add_child(group)
	else:
		group.free()

func _build(points: Dictionary, start: Vector3, finish: Vector3, gate: int) -> void:
	var axis := (finish-start).slide(UP).normalized()
	var across := axis.cross(UP)
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for p: Vector3 in points:
		if p.distance_squared_to(start)>36*36:
			continue
		if (p-start).dot(across)<0:
			left.append(p*Parts.SCALE)
		else:
			right.append(p*Parts.SCALE)
	if left.size()!=right.size() or left.size()<3:
		return
	var along := func(a: Vector3,b: Vector3): return a.dot(axis)<b.dot(axis)
	left.sort_custom(along)
	right.sort_custom(along)
	for i in left.size():
		var width := left[i].distance_to(right[i])
		if width<14.0 or width>17.0:
			return
	rng.seed = gate
	var previous := PackedVector3Array()
	for i in left.size():
		var portal := i==0 or i==left.size()-1
		var ring := _section(left[i],right[i],portal)
		if portal:
			var outward := (right[i]-left[i]).cross(UP).normalized()
			_portal(left[i],right[i],ring,outward if i==0 else -outward)
		if i>0:
			_lining(previous,ring,i)
		previous = ring

# The first and last points sit exactly on the two road edges. Follow
# the slight inward lean of the original jambs at each end of the bore.
func _section(left: Vector3, right: Vector3, portal: bool, thickness := 0.0, flare := 0.0) -> PackedVector3Array:
	var side := (right-left).slide(UP).normalized()
	var ring := PackedVector3Array()
	var toe := side*(thickness+flare)+UP*flare
	ring.append(left-toe)
	var lean := 0.32 if portal else 0.0
	var footing := side*(thickness+flare-lean*1.14/SPRING)
	ring.append(left-footing+UP*1.14)
	for k in ARCH+1:
		var angle := PI*k/ARCH
		var x := -cos(angle)
		var foot := left.lerp(right,0.5+0.5*x)
		ring.append(foot+side*x*(thickness+flare-lean)+UP*(SPRING+sin(angle)*(RISE+thickness)))
	ring.append(right+footing+UP*1.14)
	ring.append(right+side*(thickness+flare)-UP*flare)
	return ring

func _lining(a: PackedVector3Array, b: PackedVector3Array, bay: int) -> void:
	# Shallow ribs at the joints sit above the shoulders. The side walls
	# use flush darker plinths that trace the identical curved road seam.
	for i in a.size()-1:
		var j := i+1
		var row := mini(i,a.size()-2-i)
		var ink := Color("4a4b51")
		if row==0:
			ink = Color("353944")
		elif row==1:
			ink = Color("a3936d") if bay%3==2 else Color("626367")
		if bay%2==1:
			ink = ink.darkened(0.08)
		if row>=2 and bay%3==0:
			var drop := UP*0.15
			var p := a[i].lerp(b[i],0.78)
			var q := a[j].lerp(b[j],0.78)
			var r := a[i].lerp(b[i],0.89)-drop
			var s := a[j].lerp(b[j],0.89)-drop
			# Fade out at the spring line without splitting the wall edge.
			if i==2:
				mesh.face(a[i],a[j],q,s,ink)
				mesh.face(a[i],s,b[j],b[i],MORTAR)
			elif j==a.size()-3:
				mesh.face(a[j],a[i],p,r,ink)
				mesh.face(a[j],r,b[i],b[j],MORTAR)
			else:
				mesh.face(a[i],a[j],q,p,ink)
				mesh.face(p,q,s,r,STONE)
				mesh.face(r,s,b[j],b[i],MORTAR)
		else:
			mesh.face(a[i],a[j],b[j],b[i],ink)

func _portal(left: Vector3, right: Vector3, ring: PackedVector3Array, outward: Vector3) -> void:
	# Splay the masonry into the bank on the approaches. The outer return
	# extends into the rock to seal the angular opening behind the stones.
	var throat := _section(left,right,true,0.0,0.54)
	var rim := _section(left,right,true,1.52,0.54)
	var back := _section(left,right,true,1.85)
	var lip := outward*1.18
	for k in ring.size()-1:
		var j := k+1
		mesh.face(ring[k],ring[j],throat[j]+lip,throat[k]+lip,Color("50535b"))
		mesh.face(throat[k]+lip,throat[j]+lip,rim[j]+lip,rim[k]+lip,MORTAR)
		mesh.face(rim[k]+lip,rim[j]+lip,back[j]-outward,back[k]-outward,STONE)
	for i in BLOCKS:
		var k := 2+2*i
		var stone := Color("b8ad96") if 2*i+1==BLOCKS else STONE*rng.randf_range(0.82,1.16)
		for j in range(k,k+2):
			_block(throat[j]+lip,throat[j+1]+lip,rim[j+1]+lip,rim[j]+lip,outward,stone,j==k,j==k+1)
	# Square coursed stones at each foot with contrasting marker bands.
	for i in [0,1,ring.size()-3,ring.size()-2]:
		var steps := 3 if i==1 or i==ring.size()-3 else 2
		for j in steps:
			var a := float(j)/steps
			var b := float(j+1)/steps
			var ink := STONE*rng.randf_range(0.81,1.09)
			if steps==3:
				ink = Color("b8402c") if j==1 else Color("ddd9c9")
			_block(throat[i].lerp(throat[i+1],a)+lip,throat[i].lerp(throat[i+1],b)+lip,
					rim[i].lerp(rim[i+1],b)+lip,rim[i].lerp(rim[i+1],a)+lip,outward,ink,true,true)
	_snow(rim,lip,outward)

func _block(a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3,
		ink: Color, first: bool, last: bool) -> void:
	var along := (b-a).normalized()*0.039
	var side_a := (d-a).normalized()*0.04
	var side_b := (c-b).normalized()*0.04
	var raised := outward*0.14
	var s := along if first else Vector3.ZERO
	var t := along if last else Vector3.ZERO
	var p := a+s+side_a+raised
	var q := b-t+side_b+raised
	var r := c-t-side_b+raised
	var u := d+s-side_a+raised
	mesh.face(p,q,r,u,ink)
	mesh.face(a,b,q,p,ink.darkened(0.32))
	mesh.face(d,c,r,u,ink.lightened(0.09))
	if first:
		mesh.face(a,p,u,d,ink.darkened(0.24))
	if last:
		mesh.face(b,q,r,c,ink.darkened(0.24))

# On the original ridge the flatter side of the arch is higher than
# the middle. Carry a bank of snow back over both shoulders of the rock.
func _snow(rim: PackedVector3Array, lip: Vector3, outward: Vector3) -> void:
	var prior := PackedVector3Array()
	var side := (rim[-1]-rim[0]).slide(UP).normalized()
	for k in range(2,ARCH+3):
		var base := rim[k]+lip
		var angle := PI*(k-2)/ARCH
		var crown := sin(angle)
		# Taper the snow into the recessed ledges at the spring line.
		# At the crown the bank follows the narrower stonework again.
		var spread := side*(-cos(angle)*pow(absf(cos(angle)),5.0))
		var drift := 1.15+1.85*pow(1.0-crown,0.62)
		var depth := rng.randf_range(0.20,0.37)*crown
		var row := PackedVector3Array([base-outward*3.1-UP*0.14+spread*2.35,
				base-outward*1.79+UP*drift+spread*2.70,
				base-outward*0.92+UP*(drift*0.92+depth)+spread*2.55,
				base-outward*0.38+UP*(drift*0.50+depth)+spread*1.39,base+UP*depth,
				base+outward*0.21+UP*depth*0.52,base+outward*0.17-UP*0.055,base-UP*0.11])
		for j in prior.size()-1:
			mesh.face(prior[j],prior[j+1],row[j+1],row[j],SNOW if j<5 else Color("b6cadb"))
		if k>7 and k<ARCH-3 and rng.randf()<0.28:
			var tip := row[-2]+outward*0.015
			mesh.band(tip,tip-UP*rng.randf_range(0.18,0.52),-UP,0.09,0,Color("b1d1e4"),6)
		prior = row

# Open a view through the overburden only after reaching the entrance.
# Test the line from the driver back to the eye in either driving direction.
static func sight(route: PackedVector3Array, car: Vector3, eye: Vector3) -> float:
	if route.size()<=143:
		return 0
	for gate: int in [43,141]:
		var delta := car-route[gate+1]
		if delta.x*delta.x+delta.z*delta.z>34.0*34.0:
			continue
		var axis := route[gate+2]-route[gate]
		axis.y = 0
		var half := axis.length()*0.5
		axis = axis.normalized()
		if (car-eye).dot(axis)<0:
			axis = -axis
		var progress := delta.dot(axis)
		var behind := maxf(0,(eye-car).dot(-axis))
		return smoothstep(0,4.0,progress+half)*(1.0-smoothstep(half+behind,half+behind+4,progress))
	return 0
