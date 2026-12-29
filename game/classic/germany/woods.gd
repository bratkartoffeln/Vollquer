extends "village.gd"
## Stands use spatially grouped MultiMeshes. Large numbers of trees use
## a handful of reusable silhouettes and a single terrain material.
const Land = preload("land.gd")
const Clearance = preload("clearance.gd")
const NEEDLES := [Color("315d38"),Color("245c41"),Color("3d753b")]
const LEAVES := [Color("5b873f"),Color("7b9348"),Color("4a7339")]
var meshes: Array[Mesh] = []
var stands := {}
var points := PackedVector3Array()
var loader_frame: Transform3D
var sign_frame: Transform3D
var shortcuts: Array[PackedVector2Array] = []
var space: Clearance
var radii := PackedFloat32Array()

func build() -> void:
	space = Clearance.new(root.get_parent())
	loader_frame = course.frame(3232).affine_inverse()
	sign_frame = course.frame(3252).affine_inverse()
	# A main-road verge can cross the side road well past a clipped
	# rail end. Keep the full shrub and flower spread clear of both gates.
	for branch in range(1,course.lengths.size()):
		var stations: PackedFloat32Array = course.stations(branch)
		var outline := PackedVector2Array()
		outline.resize(stations.size()*2)
		for i in stations.size():
			var pose: Transform3D = course.frame(stations[i],branch)
			var margin: float = course.width(stations[i],branch)*.5+2.0
			var a := pose.origin-pose.basis.x*margin
			var b := pose.origin+pose.basis.x*margin
			outline[i] = Vector2(a.x,a.z)
			outline[-1-i] = Vector2(b.x,b.z)
		shortcuts.append(outline)
	for i in 3:
		meshes.append(_pine(i))
	for i in 3:
		meshes.append(_fruit(i))
	meshes.append(_bush())
	meshes.append(_grass())
	for mesh in meshes:
		radii.append(Clearance.radius(mesh))
	# Avoid regular rows even along the planted windbreaks.
	for i in 33200:
		var p := Vector3(rng.randf_range(-845,1320),0,rng.randf_range(-1140,264))*Land.SCALE
		var k: int = land.cell(p)
		var d: float = land.region[k]
		var side: float = land.distance[k]
		var crown := 1.0
		if d<0 and d!=-course.SERVICES or Land.shore(Vector2(p.x,p.z))<1.09 or side<9.5:
			continue
		if d>=0 and d<560 and side<22 or d>4100 and d<4650 and side<51:
			continue
		if d>=4850 and d<=5930 and (d<5020 or d>5140) and side<43 or d>=850 and d<2250 and side<41:
			continue
		var deep := p.z< -654*Land.SCALE or (d>=2930 and d<4110)
		var density: float = land.noise.get_noise_2d(p.x-265,p.z+171)
		if not deep and (density<.08 or rng.randf()<.58):
			continue
		if d>=2250 and d<2930 and side<28:
			continue
		if deep and density<-.31 and side>26:
			continue
		var plan := Vector2(p.x,p.z)/Land.SCALE
		if plan.y< -710 and plan.y> -901 and plan.x>140 and plan.x<354 and side<61:
			continue
		var scale_factor := rng.randf_range(.56,1.38)
		if side>52:
			crown = 1.24
		_plant(p,(0 if deep or i%4==0 else 3)+i%3,crown*scale_factor)
	for d in range(2934,4102,4):
		var face: Transform3D = course.frame(d)
		for s: int in SIDES:
			if d<2990 and s<0 or d<2944:
				continue
			if d>3205 and d<3254 and s>0 or d>3364 and d<3444 or d>3480 and d<=3550:
				continue
			if d>3600 and d<3680 and s>0:
				continue
			# Leave the ranger cabin, the lookout points and
			# the switchback parking bays out of the dense tree line.
			if s<0 and (abs(d-3151)<11 or abs(d-3855)<8) or s>0 and abs(d-3991)<8:
				continue
			if d>=3600 and d<4100:
				var bays := [3629,3712,3879,3974] if s<0 else [3749,3838,3999,4098]
				if bays.any(func(pos: int): return absi(d-pos)<8):
					continue
			var x: float = course.width(d)*.5
			if rng.randf()>.32:
				_plant(face*Vector3(s*(x+rng.randf_range(4.6,10.6)),0,rng.randf_range(-1,1)),d%3,rng.randf_range(.7,1.34))
			_plant(face*Vector3(s*(x+rng.randf_range(1.7,3)),0,0),6,rng.randf_range(.38,1.24))
	# Orchards, picnic groves and pairs of clipped shrubs round the town.
	for d in range(0,course.LENGTH,5):
		if Land.bridge(d) or (d>4890 and d<5920) or (d>1390 and d<2170) or d>=4100 and d<4650:
			continue
		var s := -1 if d%10 else 1
		if d<560 and (s<0 or d>=350 and d<470) or d>3364 and d<3444 or d>3600 and d<3680 and s>0:
			continue
		if (s>0 and d>=2200 and d<2318) or (d>=2480 and d<=2500):
			continue
		var frame: Transform3D = course.frame(d)
		var w: float = course.width(d)*.5
		# Keep the sheds, machinery and the entrances to the cattle
		# crossing open. Carry the orchard into a second staggered row.
		var orchard := (d>=2360 and d<2450) or (d>=2555 and d<2635) \
			or (d>=2695 and d<2720) or (s>0 and d>=2790 and d<2845)
		if orchard:
			_plant(frame*Vector3(s*(w+10),0,0),3+d%3,rng.randf_range(.73,1.12))
			_plant(frame*Vector3(s*(w+18),0,4),4,rng.randf_range(.72,1.08))
		if (d<538 or d>2160 and d<4090 or d>5010 and d<5140 or d>6090 and d<6640) and course.rail(d,s):
			for j in 3:
				_plant(frame*Vector3(s*(w+1.4+rng.randf()),0,j*1.17),7,rng.randf_range(.34,.79))
	# Group alders and pines beyond the barriers. Leave the ramp merge,
	# the service area and the sight triangles at the slip road open.
	for d in range(8,488,3):
		var face: Transform3D = course.frame(d)
		for side in SIDES:
			if side>0 and (d>=110 and d<196 or d>=240 and d<471):
				continue
			var edge := 16.8 if side>0 else 37.5
			var p := face*Vector3(side*(edge+rng.randf_range(0,9)),0,0)
			if land.distance[land.cell(p)]>6:
				_plant(p,3 if d%5 else d%3,rng.randf_range(.73,1.37))
	for d in range(6096,6660,6):
		var face: Transform3D = course.frame(d)
		for side in SIDES:
			if (d+side*40)%137<58:
				continue
			var p := face*Vector3(side*rng.randf_range(9.8,14.7),0,0)
			if land.distance[land.cell(p)]>5:
				_plant(p,3 if d%5 else 5,rng.randf_range(.63,1.12))
	# Oak groups around the service road, spaced back from the kerbs
	# and the sight triangles at the motorway junction.
	for d in range(40,int(course.lengths[course.SERVICES])-22,6):
		var face: Transform3D = course.frame(d,course.SERVICES)
		for s: int in SIDES:
			if d>87 and d<219:
				continue
			var edge := face*Vector3(s*rng.randf_range(9.5,17.2),0,rng.randf_range(-2,2))
			if land.distance[land.cell(edge)]>4.5:
				_plant(edge,3+(d/6)%3,rng.randf_range(.66,1.1))
	# Follow the stream and shaded edges of the wood, leaving windows
	# of open pasture at the crests and on the valley side.
	for range_dd in [[1990,2224],[2836,3060],[4672,4904],[5060,5190],[5960,6110]]:
		for d in range(range_dd[0],range_dd[1],5):
			var face: Transform3D = course.frame(d)
			var side := 1 if d%10<5 else -1
			if land.noise.get_noise_2d(face.origin.x,face.origin.z*1.4)<-.3:
				continue
			var p := face*Vector3(side*rng.randf_range(12,21),0,0)
			if land.distance[land.cell(p)]>6:
				_plant(p,d%3+(3 if d<2930 or d>5100 else 0),rng.randf_range(.65,1.04))
	# The windbreak on the peninsula uses the same placement rules.
	for j in 11:
		var p := Vector3(537+j%4*3,0,-333-5*j)*Land.SCALE
		if land.ground(p)>=Land.WATER*Y:
			_plant(p,j%3,.9)
	for key: Vector3i in stands:
		var data: Array = stands[key]
		var forest := MultiMesh.new()
		forest.transform_format = MultiMesh.TRANSFORM_3D
		forest.mesh = meshes[key.z]
		forest.instance_count = data.size()
		# The headless renderer does not retain MultiMesh's GPU buffer.
		# Store the rows explicitly and upload them when loading the track.
		var rows := PackedFloat32Array()
		for pose: Transform3D in data:
			for i in 3:
				rows.append_array([pose.basis.x[i],pose.basis.y[i],pose.basis.z[i],pose.origin[i]])
		forest.set_meta("placements",rows)
		var patch := MultiMeshInstance3D.new()
		patch.name = "Grove_%d_%d_%d" % [key.x,key.y,key.z]
		patch.multimesh = forest
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.extra_cull_margin = 13
		root.add_child(patch)

func _plant(p: Vector3,kind: int,factor: float) -> void:
	var k: int = land.cell(p)
	if land.banks[k]<INF or land.distance[k]<4 and kind<6:
		return
	var plan := Vector2(p.x,p.z)/Land.SCALE
	if p.x<Land.Highway.WEST or p.x>=Land.Highway.EAST:
		var delta := p.z-Land.Highway.extension(p.x).x
		if delta> -16 and delta<(37 if p.x<Land.Highway.WEST else 16):
			return
	if plan.x>550 and plan.x<806 and plan.y< -890 and plan.y> -1045:
		return
	if plan.x>=-620 and plan.x<557 and plan.y> -41 and plan.y<1 or plan.x>558 and plan.x<706 and plan.y>26 and plan.y<78:
		return
	p.y = land.ground(p)
	if p.y<Land.WATER*M.Y and Land.shore(Vector2(p.x,p.z))<1.24:
		return
	var angle := rng.randf()*TAU
	var basis := Basis(Vector3.UP,angle)*Basis.from_scale(Vector3(1,Y*rng.randf_range(.88,1.19),1)*factor)
	for outline in shortcuts:
		if Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),outline):
			return
	# Thin both random and roadside pines in the approach sightlines.
	if kind<6:
		if space.blocked(p,radii[kind]*factor+.25,meshes[kind].get_aabb().end.y*basis.y.y):
			return
		var loader := loader_frame*p
		var signpost := sign_frame*p
		if loader.x>0 and loader.x<28 and loader.z> -19 and loader.z<32:
			return
		if signpost.x<0 and signpost.x> -18 and signpost.z> -5 and signpost.z<13:
			return
	var group := Vector3i(floori(p.x/280),floori(p.z/280),kind)
	if not stands.has(group):
		stands[group] = []
	stands[group].append(Transform3D(basis,p))
	if kind<6:
		points.append(Vector3(p.x,p.y/Y,p.z))

func _pine(i: int) -> Mesh:
	var tree := M.new()
	tree.tile = M.BARK
	tree.cylinder(Vector3.UP*2,.4,6,BEAM,5,.25)
	tree.tile = M.FOLIAGE
	for layer in 4:
		var high := 2+layer*2.35
		var r := 3.04-layer*.52
		var crown := Vector3(.13*layer,high+5.23+.72*i,0)
		var boughs := PackedVector3Array()
		for j in 12:
			var radius := r*(.69 if j%2 else 1.08)*(1+.099*sin(2.42*j+layer+i))
			var theta := TAU*j/12+layer*.8
			boughs.append(Vector3(radius*cos(theta),high+rng.randf_range(-.46,.53)+(j%2)*.8,radius*sin(theta)))
		for j in 12:
			var tint: Color = NEEDLES[i].lightened(.021*layer+rng.randf_range(0,.09))
			tree.tri(boughs[j],boughs[(j+1)%12],crown,tint)
			tree.tri(boughs[j],boughs[(j+1)%12],Vector3.UP*(high+.23),NEEDLES[i])
	return tree.mesh()

func _fruit(i: int) -> Mesh:
	var tree := M.new()
	tree.tile = M.BARK
	tree.cylinder(Vector3.UP*2.15,.38,5.8,BEAM,7,.21)
	for j in 4:
		var angle := j*2.36+i
		var bough := Vector3(1.7-j*.24,4.48+j*.87,0).rotated(Vector3.UP,angle)
		tree.tile = M.BARK
		tree.bar(Vector3.UP*(2.33+j*.5),bough,.134,BEAM,5)
		tree.tile = M.FOLIAGE
		var ring := PackedVector3Array()
		for k in 3:
			var prior := ring
			ring = PackedVector3Array()
			for n in 8:
				var radial := Vector3.RIGHT.rotated(Vector3.UP,n*TAU/8+angle+k*.22)
				var h := k*1.46-.18+.32*sin(4.7*n+j+i*k)
				var r := 2.0+.61*sin(k*PI*.5)+.22*cos(2.45*n+k*i)
				ring.append(bough+Vector3.UP*h+radial*r)
			for n in 8:
				var col: Color = LEAVES[i].lightened(.035*k+.018*cos(n*4.3))
				if k==0:
					tree.tri(ring[n-1],ring[n],bough-Vector3.UP*1.3,col.darkened(.16))
				else:
					tree.quad(prior[n-1],prior[n],ring[n],ring[n-1],col)
				if k==2:
					tree.tri(ring[n-1],ring[n],bough+Vector3.UP*3.86,col.lightened(.048))
	return tree.mesh()

func _bush() -> Mesh:
	var bush := M.new()
	bush.tile = M.FOLIAGE
	for i in 7:
		var across := Vector3.BACK.rotated(Vector3.UP,i*TAU/7)*1.5
		bush.tri(Vector3.LEFT*.35,Vector3.RIGHT*.35,across+Vector3.UP*1.87,GREEN)
		bush.tri(across+Vector3.UP*.95,Vector3.UP*1.3,Vector3.ZERO,LEAVES[i%3])
	bush.cylinder(Vector3.UP*.65,.78,1.83,GRASS,7,.13)
	return bush.mesh()

func _grass() -> Mesh:
	var grass := M.new()
	grass.tile = M.FOLIAGE
	for i in 9:
		var v := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/9)
		var u := v.cross(Vector3.UP)
		grass.tri(v*.3-u*.16,v*.3+u*.16,v*.59+Vector3.UP*(.6+i%3*.24),LEAVES[i%3])
		if i in [3,7]:
			grass.cylinder(v*.6+Vector3.UP*.93,.12,.17,GOLD if i==3 else WHITE,5)
	# Extra flower spikes sway in Eigen. Keep the coarse tufts in Classic.
	grass.tile = M.WILDFLOWERS
	for i in 5:
		var v := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/5)
		var u := v.cross(Vector3.UP)
		var top := v*1.1+Vector3.UP*(.83+i*.18)
		grass.tri(v*.39-u*.12,v*.39+u*.12,top,GREEN)
		grass.tri(top-u*.15,top+u*.15,top+Vector3.UP*.29,WHITE if i%2 else Color("af7ddd"))
	return grass.mesh()
