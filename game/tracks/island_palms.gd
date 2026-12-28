extends RefCounted
## Snake Island, Eigen. Preserve the location and lean of each palm.
## Only the display mesh changes. Flags still use IslandWind's cloth.
const Forest = preload("canada_forest.gd")
const Stand = Forest.Stand
const Wind = preload("island_wind.gd")
const UP := Forest.VERTICAL
const CROWN_BEND := 0.53
const LEAFLETS := 13
const GREEN := [Color("487936"),Color("36824b"),Color("528838"),Color("608535")]

var plants := Forest.new()
var rng := RandomNumberGenerator.new()
var wind := RandomNumberGenerator.new()

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or not level.shade or level.has_node("IslandPalms"):
		return
	var grove := new()
	grove._build(level,terrain)

func _build(level, terrain: MeshInstance3D) -> void:
	rng.seed = 276
	wind.seed = Forest.wind_seed
	var parent := Node3D.new()
	parent.name = "IslandPalms"
	# Generate asymmetrical fronds in unmirrored coordinates for both routes.
	if level.reflected:
		parent.scale.x = -1.0
	var arrays := terrain.mesh.surface_get_arrays(0)
	var xyz: PackedVector3Array = parent.transform*terrain.transform*arrays[Mesh.ARRAY_VERTEX]
	var coords: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var solid: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# Join the triangular trunk sections by position across their UV seams.
	# One trunk lacks a face, so counting consecutive faces is unreliable.
	var links := {}
	plants.rng.seed = 276
	for i in range(0,solid.size(),3):
		var id := Wind.tile(coords[solid[i]])
		# Tufts on the grass along the promenade. Leave tile 45's
		# footpath to the beach and the paved part of the verge bare.
		if id in [46,47,60]:
			var patch: Array[Vector3] = []
			for j in 3:
				var k := solid[i+j]
				var p := xyz[k]
				var local := fposmod(coords[k].y*16.0,1.0)
				if local<0.4:
					for m in 3:
						var other := solid[i+m]
						if fposmod(coords[other].y*16.0,1.0)>0.6:
							p = p.lerp(xyz[other],0.46)
							break
				patch.append(p)
			plants._verge(patch[0],patch[1],patch[2],id)
		if id!=83:
			continue
		for j in 3:
			var p := xyz[solid[i+j]]
			if not links.has(p):
				links[p] = []
			links[p].append(xyz[solid[i+(j+1)%3]])
	for start: Vector3 in links.keys():
		if not links.has(start):
			continue
		var queue: Array[Vector3] = [start]
		var rings: Array[Vector3] = []
		while not queue.is_empty():
			var p: Vector3 = queue.pop_back()
			if links.has(p):
				queue.append_array(links[p])
				links.erase(p)
				rings.append(p)
		if rings.size()==9:
			rings.sort_custom(func(a: Vector3,b: Vector3): return a.y<b.y)
			var root := (rings[0]+rings[1]+rings[2])/3
			var middle := (rings[3]+rings[4]+rings[5])/3
			var top := (rings[6]+rings[7]+rings[8])/3
			_palm(plants._stand(root),root,middle,top)
	for group: Stand in plants.stands.values():
		group.add(parent,level.paint)
	level.add_child(parent)

func _palm(mesh: Stand, root: Vector3, middle: Vector3, top: Vector3) -> void:
	mesh.tag.y = -1.0-wind.randf()*TAU
	var size := clampf((top.y-root.y)/4.3,0.77,1.15)
	var radius := 0.34*size
	var bark := Color("bd9562")*rng.randf_range(0.82,1.03)
	var ring := plants._ring(mesh,root-UP*1.35,radius*1.45,bark*0.42,0.0)
	# Curve through all three original rings. Scars left by old fronds
	# form shaded, flared bands that get closer together near the crown.
	var bow := middle-root.lerp(top,0.5)
	for i in 13:
		var t := 1.0-pow(1.0-float(i)/12,1.26)
		var axis := root.lerp(top,t)+bow*(4*t*(1.0-t))
		var r := radius*(0.99-0.36*t+0.38*pow(1.0-t,8))
		var bend := CROWN_BEND*t*t
		ring = plants._ring(mesh,axis,r,bark,bend,ring)
		ring = plants._ring(mesh,axis+UP*0.10,r*0.92,bark*0.61,bend,ring)
	var phase := rng.randf()*TAU
	for i in 3:
		var centre := top+Forest._radial(phase+i*TAU/3)*radius-UP*rng.randf_range(0.25,0.50)
		var husk := Color("aa842f")*rng.randf_range(0.65,1.0)
		var bottom := mesh.point(centre-UP*0.29,husk*0.53,CROWN_BEND)
		var stem := mesh.point(centre+UP*0.33,husk*1.28,CROWN_BEND)
		var fruit := plants._ring(mesh,centre,0.24,husk,CROWN_BEND)
		for j in 7:
			mesh.face(bottom,fruit+j,fruit+(j+1)%7)
			mesh.face(stem,fruit+(j+1)%7,fruit+j)
	var green: Color = GREEN[rng.randi()%GREEN.size()]
	for i in 13:
		# Older fronds droop below the crown, new growth points up.
		var youth := float(i)/12
		var dir := Forest._radial(phase+i*2.40+rng.randf_range(-0.15,0.15))
		var colour := green.lerp(Color("99b83a"),youth*youth*0.76)
		if i<2:
			colour = green.lerp(Color("b78133"),rng.randf_range(0.25,0.78))
		var light := (0.78+0.33*youth+0.19*dir.dot(Forest.SUN))*rng.randf_range(0.87,1.10)
		_frond(mesh,top,dir,size,youth,colour*light)

func _frond(mesh: Stand, top: Vector3, dir: Vector3, size: float, youth: float, colour: Color) -> void:
	var side := dir.cross(Vector3.UP)
	var length := size*rng.randf_range(4.4,5.3)*(1.0-0.48*pow(youth,4))
	var rise := size*(1.70+4.0*youth)
	var drop := size*(5.1-2.8*youth)*rng.randf_range(0.9,1.15)
	var drift := rng.randf_range(-0.62,0.62)
	var previous := mesh.point(top,colour*0.53,CROWN_BEND,Vector2(1,0))
	var left := previous
	var right := previous
	# A folded central strip gives the blade volume. Its serrated edges
	# are real leaflets with open slits, without alpha or facing sprites.
	for i in range(1,LEAFLETS+1):
		var t := float(i)/(LEAFLETS+1)
		var axis := top+dir*(t*length)+UP*(t*(rise-drop*t))+side*(drift*t*t)
		var bend := lerpf(CROWN_BEND,1.0,t)
		var ink := colour*(0.72+t*0.43)
		var spine := mesh.point(axis,ink*1.23,bend,Vector2(1.0+t,0))
		var width := size*(0.12+0.68*sin(PI*t))
		for sign_x in range(-1,2,2):
			var v := side*sign_x
			var prior := left if sign_x<0 else right
			var rim := axis+(v-UP*0.49)*width*0.34
			var edge := mesh.point(rim,ink*0.69,bend,Vector2(1.0+t,sign_x*0.34))
			mesh.face(previous,spine,edge)
			if i>1:
				mesh.face(previous,prior,edge)
			var tilt := rng.randf_range(0.49,0.84)
			var point := axis+(v+dir*0.66-UP*tilt)*width*rng.randf_range(0.78,1.19)
			var tip := mesh.point(point,ink*rng.randf_range(0.79,1.21),bend,Vector2(1.0+t,sign_x))
			mesh.face(edge,tip,prior)
			if sign_x<0:
				left = edge
			else:
				right = edge
		previous = spine
	var end := top+dir*length+UP*(rise-drop)+side*drift
	var apex := mesh.point(end,colour*1.35,1.0,Vector2(2,0))
	mesh.face(previous,left,apex)
	mesh.face(previous,right,apex)
