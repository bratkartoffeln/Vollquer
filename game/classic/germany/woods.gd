extends "village.gd"
## Stands use spatially grouped MultiMeshes. Large numbers of trees use
## a handful of reusable silhouettes and a single terrain material.
const Land = preload("land.gd")
const Clearance = preload("clearance.gd")
const NEEDLES := [Color("354f3e"),Color("2a443a"),Color("4b6141")]
const LEAVES := [Color("687f43"),Color("818c45"),Color("476839")]
const BIRCH := 9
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
	loader_frame = course.frame(course.LOADER).affine_inverse()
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
	meshes.append(_sunflower())
	meshes.append(_fruit(1,true))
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
		if land.birch_shore(Vector2(p.x,p.z))<16:
			continue
		if d>=0 and d<560 and side<22 or d>4100 and d<4650 and side<51:
			continue
		if d>=4850 and d<=5930 and (d<5020 or d>5140) and side<43 or d>=850 and d<2250 and side<41:
			continue
		var deep := p.z< -654*Land.SCALE or (d>=2930 and d<4110)
		var density: float = land.noise.get_noise_2d(p.x-265,p.z+171)
		if not deep and (density<.08 or rng.randf()<.58):
			continue
		if d>=2250 and d<2930 and side<(45 if d<2318 else 28):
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
			# Leave the ranger cabin and the lookout points out of the dense tree line.
			if s<0 and (abs(d-3151)<11 or abs(d-3855)<8) or s>0 and abs(d-3991)<8:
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
	# Replace the flat floating crop sheets with rows rooted in the terrain.
	# Leave tramlines between the blocks on the long valley field.
	for field: Vector3i in [Vector3i(116,137,19),Vector3i(315,349,21),
			Vector3i(-2335,2353,8),Vector3i(2563,2579,7),Vector3i(-6196,6266,21)]:
		_field(field)
	# Follow the outside of the west bend, keeping the inside clear
	# so that drivers can see approaching motorway traffic.
	for d in range(course.HAMLET_END,course.RAMP-24,5):
		var pose: Transform3D = course.frame(d)
		var edge: float = course.width(d)*.5
		var tree := pose*Vector3(-edge-rng.randf_range(7,15),0,rng.randf_range(-1,1))
		if tree.x>Land.ORIGIN.x+2:
			_plant(tree,(d/5)%6,rng.randf_range(.66,1.08))
		var shrub := pose*Vector3(-edge-rng.randf_range(3.2,5.6),0,1.5)
		_plant(shrub,6,rng.randf_range(.56,1.16))
	_birch_groves()
	# Small groups of deciduous trees behind the open sight triangle.
	# Leave the verge of the acceleration lane clear of tall vegetation.
	for grove: Vector2 in [Vector2(-797,57),Vector2(-757,61),Vector2(-702,48),Vector2(-667,65)]:
		for i in 7:
			var p := grove+Vector2.from_angle(2.4*i+grove.y)*sqrt(i)*4.3
			_plant(Vector3(p.x,0,p.y),3+i%3,rng.randf_range(.72,1.15))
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

# Frame the water instead of closing off views from the bends. Most
# high crowns belong on the slope behind the road or on the island.
func _birch_groves() -> void:
	for i in 7:
		var p := Land.ISLAND+Vector2((i-3)*4,sin(i*2.7)*3)
		_plant(Vector3(p.x,0,p.y),BIRCH if i%3 else 3,.64+.15*(i%3))
	for i in range(1508,2830,7):
		var d: float = course.station(i)
		var pose: Transform3D = course.frame(d)
		var x := rng.randf_range(16,32)
		if i%91<56:
			_plant(pose*Vector3(x,0,0),BIRCH if i%3 else i%6,rng.randf_range(.66,1.31))
		# Loose pairs and trios of alder and birch close to the high bank.
		# Keep the inside of the bends open except on wider spits of land.
		if i%47<33:
			var high := pose*Vector3(rng.randf_range(10.7,14.7),0,0)
			_plant(high,BIRCH if i%2 else 3+i%3,rng.randf_range(.66,.93))
		if i%107<19:
			var spit := pose*Vector3(-11.2,0,0)
			if land.birch_shore(Vector2(spit.x,spit.z))>3:
				_plant(spit,BIRCH,rng.randf_range(.57,.74))
		var verge := pose*Vector3(-rng.randf_range(8.7,11.3),0,0)
		if land.distance[land.cell(verge)]>2.5:
			_plant(verge,6 if i%3 else 7,rng.randf_range(.44,.9))

func _field(field: Vector3i) -> void:
	var side := signi(field.x)
	for d in range(absi(field.x),field.y):
		var face: Transform3D = course.frame(d)
		var heading := face.basis.get_euler().y-side*.87
		for row in field.z:
			if row in [6,9] and field.z>15:
				continue
			var width: float = course.width(d)*.5+3.46+.76*row+rng.randf_range(-.11,.11)
			var p := face*Vector3(side*width,0,rng.randf_range(-.12,.12))
			p.y = land.ground(p)
			if space.blocked(p,.46,1.26):
				continue
			_plant(p,8,rng.randf_range(.85,1.08),heading+rng.randf_range(-.25,.25))

func _plant(p: Vector3,kind: int,factor: float,orientation := INF) -> void:
	var tree := kind<6 or kind==BIRCH
	# Clear the sightline between the last hairpin and the keep.
	if kind<6 and p.x>430 and p.x<512 and p.z< -648 and p.z> -701:
		return
	var k: int = land.cell(p)
	if land.region[k]>=course.HAMLET_START-8 and land.region[k]<=course.HAMLET_END+12 and land.distance[k]<20:
		return
	if land.region[k]>=3905 and land.region[k]<4048 and land.distance[k]<12:
		return
	if kind<8 and land.distance[k]<28 and land.region[k]>=6186 and land.region[k]<6275:
		return
	if kind in [6,7] and space.blocked(Vector3(p.x,land.ground(p),p.z),factor*.5,factor*Y):
		return
	if land.banks[k]<INF or land.distance[k]<4 and tree:
		return
	var plan := Vector2(p.x,p.z)/Land.SCALE
	if p.x<Land.Highway.WEST or p.x>=Land.Highway.EAST:
		var delta := p.z-Land.Highway.extension(p.x).x
		if delta> -16 and delta<(37 if p.x<Land.Highway.WEST else 16):
			return
	if plan.x>550 and plan.x<806 and plan.y< -890 and plan.y> -1045:
		return
	var east: float = plan.x-course.EAST_SHIFT/Land.SCALE
	if kind!=8 and (p.x>=Land.Highway.WEST-4 and east<557 and plan.y> -41 and plan.y<1 or east>558 and east<706 and plan.y>26 and plan.y<78):
		return
	p.y = land.ground(p)
	if p.y<(Land.BIRCH_LEVEL+.35)*M.Y and land.birch_shore(Vector2(p.x,p.z))<16:
		return
	if p.y<Land.WATER*M.Y and Land.shore(Vector2(p.x,p.z))<1.24:
		return
	var angle := rng.randf()*TAU if orientation==INF else orientation
	var basis := Basis(Vector3.UP,angle)*Basis.from_scale(Vector3(1,Y*rng.randf_range(.88,1.19),1)*factor)
	for outline in shortcuts:
		if Geometry2D.is_point_in_polygon(Vector2(p.x,p.z),outline):
			return
	var yard := (loader_frame*p).abs()
	if yard.x<30 and yard.z<14:
		return
	# Thin both random and roadside pines in the approach sightlines.
	if tree:
		if space.blocked(p,radii[kind]*factor+.25,meshes[kind].get_aabb().end.y*basis.y.y):
			return
		var signpost := sign_frame*p
		if signpost.x<0 and signpost.x> -18 and signpost.z> -5 and signpost.z<13:
			return
	# All plants in one MultiMesh use the detail level of the nearest
	# plant. Split dense pine forests, grass and sunflower fields more
	# finely, but keep the sparse orchard rows together in long views.
	var span := 280.0
	if kind<3:
		span = 175.0
	elif kind==7 or kind==8:
		span = 140.0
	var group := Vector3i(floori(p.x/span),floori(p.z/span),kind)
	if not stands.has(group):
		stands[group] = []
	stands[group].append(Transform3D(basis,p))
	if tree:
		points.append(Vector3(p.x,p.y/Y,p.z))

func _pine(i: int) -> Mesh:
	var tree := M.new()
	tree.tile = M.BARK
	tree.cylinder(Vector3.UP*2,.4,6,BEAM,5,.25)
	tree.tile = M.FOLIAGE
	for layer in 4:
		var high := 2+layer*2.35
		var r := 2.92-layer*.46+.22*cos(i*3.1+layer*2.7)
		var crown := Vector3(.09*layer,high+5.11+.87*i,.06*layer*sin(i*3.9))
		var boughs := PackedVector3Array()
		for j in 12:
			var radius := r*(.72 if j%2 else 1.05)*(1+.18*sin(2.42*j+layer+i))
			var theta := TAU*j/12+layer*.8+.11*sin(j*3.2+i*4.68)
			boughs.append(Vector3(radius*cos(theta),high+rng.randf_range(-.46,.53)+(j%2)*.8,radius*sin(theta)))
		for j in 12:
			var tint: Color = NEEDLES[i].lightened(.021*layer+rng.randf_range(0,.09))
			tree.tri(boughs[j],boughs[(j+1)%12],crown,tint)
			tree.tri(boughs[j],boughs[(j+1)%12],Vector3.UP*(high+.23),NEEDLES[i])
	var pine := M.new()
	pine.tile = M.BARK
	pine.cylinder(Vector3.UP*1.35,.31,4.7,BEAM,3,.18)
	pine.tile = M.FOLIAGE
	for layer in 2:
		var low := 2+layer*4
		var height := 7.0+layer*(1.16+.87*i)
		pine.cylinder(Vector3.UP*(low+height*.5),2.79-layer*.94,height,NEEDLES[i].lightened(.05+.04*layer),6,0)
	tree.silhouette(pine,.15)
	return tree.mesh()

func _fruit(i: int,birch := false) -> Mesh:
	var tree := M.new()
	var bark := Color("dedbc9") if birch else BEAM
	tree.tile = M.BARK
	tree.cylinder(Vector3.UP*2.15,.25 if birch else .38,5.8,bark,7,.16 if birch else .21)
	if birch:
		for i_band in 7:
			var p := Vector3(.13,.41+i_band*.48,0).rotated(Vector3.UP,i_band*2.3)
			tree.cylinder(p,.145,.16,Color("514f43"),5,.1)
	for j in 4:
		var angle := j*2.36+i
		var bough := Vector3(1.7-j*.24,4.48+j*.87,0).rotated(Vector3.UP,angle)
		tree.tile = M.BARK
		tree.bar(Vector3.UP*(2.33+j*.5),bough,.134,bark,5)
		tree.tile = M.FOLIAGE
		var ring := PackedVector3Array()
		for k in 3:
			var prior := ring
			ring = PackedVector3Array()
			for n in 8:
				var radial := Vector3.RIGHT.rotated(Vector3.UP,n*TAU/8+angle+k*.22)
				var h := k*1.39-.18+.56*sin(4.7*n+j+i*k)
				var r := 1.91+.64*sin(k*PI*.5)+.36*cos(2.45*n+k*i)
				ring.append(bough+Vector3.UP*h+radial*r)
			for n in 8:
				var col: Color = LEAVES[i].lightened(.035*k+.018*cos(n*4.3))
				if k==0:
					tree.tri(ring[n-1],ring[n],bough-Vector3.UP*1.3,col.darkened(.16))
				else:
					tree.quad(prior[n-1],prior[n],ring[n],ring[n-1],col)
				if k==2:
					tree.tri(ring[n-1],ring[n],bough+Vector3.UP*3.86,col.lightened(.048))
	tree.silhouette(_crown(LEAVES[i],3.2,3.8,10.4),.15)
	if birch:
		for j in tree.points.size():
			tree.points[j] *= Vector3(.74,1.29,.74)
	return tree.mesh()

func _crown(color: Color,radius: float,base: float,top: float) -> M:
	var proxy := M.new()
	if base>0:
		proxy.tile = M.BARK
		proxy.cylinder(Vector3.UP*1.72,.35,4.88,BEAM,3,.23)
	proxy.tile = M.FOLIAGE
	for j in 7:
		var a := Vector3.RIGHT.rotated(Vector3.UP,j*TAU/7)*radius
		var b := a.rotated(Vector3.UP,TAU/7)
		var lower := Vector3.UP*lerpf(base,top,.33)
		var upper := Vector3.UP*lerpf(base,top,.72)
		proxy.tri(lower+a,lower+b,Vector3.UP*base,color.darkened(.13))
		proxy.quad(lower+a,lower+b,upper+b*.88,upper+a*.88,color)
		proxy.tri(upper+a*.88,upper+b*.88,Vector3.UP*top,color.lightened(.07))
	return proxy

func _sunflower() -> Mesh:
	var flower := M.new()
	var stalk := Color("637331")
	var head := Vector3(0,1.83,.12)
	flower.tri(Vector3(-.045,-.11,0),Vector3(.045,-.11,0),head,stalk)
	flower.tri(Vector3(0,-.11,.045),Vector3(0,-.11,-.045),head,stalk)
	flower.tile = M.FOLIAGE
	for i in 6:
		var tip := Vector3.RIGHT.rotated(Vector3.UP,i*2.39)
		var base := head*(.19+i*.108)
		var mid := base+tip*.24+Vector3.UP*.15
		var edge := tip.cross(Vector3.UP)*.147
		flower.quad(base,mid+edge,base+tip*.43,mid-edge,Color("5d752f") if i%2 else Color("76923f"))
	flower.tile = M.PAINT
	# A tilted seed disc and a single fringed petal ring.
	var up := Vector3(0,.94,-.342)
	for j in 12:
		var a := Vector2.from_angle(j*TAU/12)
		var b := Vector2.from_angle((j+1)*TAU/12)
		var p := Vector3.RIGHT*a.x+up*a.y
		var q := Vector3.RIGHT*b.x+up*b.y
		flower.tri(head,head+p*.137,head+q*.137,Color("604222"))
		flower.tri(head+p*.137,head+q*.137,head+(p+q)*.144,Color("edb125") if j%2 else Color("ffcd31"))
	var proxy := M.new()
	proxy.tri(Vector3.LEFT*.06,Vector3.RIGHT*.06,head,stalk)
	proxy.tri(head-Vector3.RIGHT*.27,head+Vector3.RIGHT*.27,head+up*.29,GOLD)
	proxy.tri(head-Vector3.RIGHT*.27,head+Vector3.RIGHT*.27,head-up*.29,GOLD)
	flower.silhouette(proxy,.09)
	return flower.mesh()

func _bush() -> Mesh:
	var bush := M.new()
	bush.tile = M.FOLIAGE
	for i in 4:
		var p := Vector3.RIGHT.rotated(Vector3.UP,i*2.38)*(.68 if i else .08)
		var top := p+Vector3.UP*(1.71-i*.26)
		for j in 7:
			var a := p+Vector3.RIGHT.rotated(Vector3.UP,TAU*j/7+i)*.76+Vector3.UP*(.79-.09*i+.2*sin(j*2.1))
			var b := p+Vector3.RIGHT.rotated(Vector3.UP,TAU*(j+1)/7+i)*.76+Vector3.UP*(.79-.09*i+.2*sin((j+1)%7*2.1))
			bush.tri(a,b,top,LEAVES[i%3])
			bush.tri(a,b,p+Vector3.DOWN*.16,LEAVES[i%3].darkened(.17))
	bush.silhouette(_crown(LEAVES[1],1.21,-.12,1.71),.09)
	return bush.mesh()

func _grass() -> Mesh:
	var grass := M.new()
	grass.tile = M.FOLIAGE
	var tuft := PackedInt32Array()
	for i in 9:
		var v := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/9)
		var u := v.cross(Vector3.UP)
		grass.tri(v*.3-u*.16,v*.3+u*.16,v*.59+Vector3.UP*(.6+i%3*.24),LEAVES[i%3])
		if i in [0,2,5,7]:
			tuft.append_array(grass.indices.slice(-3))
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
	grass.lods[.08] = tuft
	return grass.mesh()
