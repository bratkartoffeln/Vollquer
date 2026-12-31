extends RefCounted
## A continuous relief under both lanes of each fork. Work in physical metres
## until the last step. Decks and approaches have independent height fields.
const M = preload("model.gd")
const Highway = preload("highway.gd")
const SCALE := preload("course.gd").MAP_SCALE
const STEP := 6*SCALE
# Twelve extra columns of hillside outside the longer entrance loop.
const W := 432
const H := 263
const PATCH := 36
const ORIGIN := Vector2(-1170,-1248)*SCALE
const LAKE := Vector2(490,-418)*SCALE
const WATER := 7.5
const BIRKENSEE := Vector2(725,-186)
const ISLAND := Vector2(737,-157)
const BIRCH_LEVEL := 5.5
var birch_bank := Curve2D.new()
var outline := PackedVector2Array()
var terrain := PackedFloat32Array()
var soil := PackedColorArray()
var materials := PackedByteArray()
var near := PackedFloat32Array()
var distance := PackedFloat32Array()
var region := PackedFloat32Array()
var noise := FastNoiseLite.new()
var roads: Array[Transform3D]
var water := M.new()
var banks := PackedFloat32Array()
var rims := PackedFloat32Array()
var level
var course
var logging_frame: Transform3D

func _init(scene,layout) -> void:
	level = scene
	course = layout
	logging_frame = course.frame(course.LOADER).inverse()
	noise.frequency = 0.016/SCALE
	noise.fractal_octaves = 3
	noise.seed = 1985
	for data: PackedFloat32Array in [terrain,near,distance,region,banks,rims]:
		data.resize(W*H)
	distance.fill(INF)
	near.fill(INF)
	banks.fill(INF)
	rims.fill(-INF)
	for d in [1340,3400,3520,4144,4957,5200,5510]:
		roads.append(layout.frame(d).affine_inverse())
	for branch in course.lengths.size():
		# The lakeside bends cover hundreds of metres in a few original
		# stations. Sample every physical cross section of the new road.
		for step: float in course.stations(branch):
			var pose: Transform3D = course.frame(step,branch)
			var radius: float = course.width(step,branch)*0.5
			var xz := Vector2(pose.origin.x,pose.origin.z)
			var right := Vector2(pose.basis.x.x,pose.basis.x.z)
			var median := xz-right*(radius+Highway.MEDIAN)
			if not branch:
				var shoulder: float = (course.entry_margin(step)+course.exit_margin(step))*.5
				xz += right*shoulder
				radius += shoulder
			var cell := Vector2i(((xz-ORIGIN)/STEP).round())
			var deck: bool = not branch and bridge(step)
			var y := pose.origin.y/M.Y
			# The underpasses must have open portals. Sample the ground
			# from the lower road, never from the viaduct above it.
			if not branch and ((step>579 and step<676) or (step>5910 and step<6020)):
				continue
			for iz in range(maxi(0,cell.y-18),mini(H,cell.y+19)):
				for ix in range(maxi(0,cell.x-18),mini(W,cell.x+19)):
					var k := iz*W+ix
					var point := Vector2(ix,iz)*STEP+ORIGIN
					var r := point.distance_to(xz)-radius
					if not branch and (step<561 or step>=Highway.JOIN):
						r = minf(r,point.distance_to(median)-Highway.HALF)
					if r<distance[k]:
						distance[k] = r
						region[k] = step if branch==0 else -branch
						terrain[k] = y
					if not deck and r<9:
						near[k] = minf(near[k],y+maxf(0,r-4)*0.38)
	# Trace channels before sampling the relief, then cut their beds
	# again after smoothing so the tributaries cannot dry up.
	_streams()
	_trace_bays()
	for iz in H:
		for ix in W:
			var k := iz*W+ix
			var p := Vector2(ix,iz)*STEP+ORIGIN
			var n := noise.get_noise_2d(p.x,p.y)
			var plan := p/SCALE
			var crag := _hill(plan,Vector2(686,-937),Vector2(390,375))
			var hills := 7+crag*167+7*n+21*_hill(plan,Vector2(936,-693),Vector2(280,226))
			# Broad, overlapping ridges lead up from the arable lowlands.
			# The highway sits in a shallow cutting between two spurs.
			hills += 38*_hill(plan,Vector2(-424,-231),Vector2(294,248))
			hills += 27*_hill(plan,Vector2(-355,265),Vector2(419,205))
			hills += 36*_hill(plan,Vector2(1148,-234),Vector2(238,326))
			hills += 46*_hill(plan,Vector2(364,-1024),Vector2(285,177))
			hills += 28*_hill(plan,Vector2(958,-788),Vector2(274,173))
			var outer := maxf(absf(plan.x-200)/940,absf(plan.y+476)/635)
			hills += 52*_hill(plan,Vector2(658,-1160),Vector2(340,222))
			hills += 31*_hill(plan,Vector2(-302,-171),Vector2(360,171))
			var peaks := noise.get_noise_2d(p.x*.29+15,p.y*.29)
			# The western rim falls away towards the motorway cutting.
			var cutting := smoothstep(620,770,-p.x)*smoothstep(-60,30,p.y)
			hills += smoothstep(0.95,1.35,outer)*(125+45*peaks)*(1-.68*cutting)
			# Keep the inside of the loop a low grassy embankment.
			# The high western rim would leave steep rock ledges here.
			var meadow := _hill(p,Vector2(Highway.WEST+58,54),Vector2(187,79))
			hills = lerpf(hills,8+4*n,meadow)
			# Cut road beds into the hills. Leave a gentle shoulder around
			# towns and yards, but let rock and pasture meet the open road.
			var d := region[k]
			var ridge := smoothstep(2880,3050,d)*(1-smoothstep(3980,4100,d))
			var valley := smoothstep(4632,4700,d)*(1-smoothstep(4856,4916,d))
			var fields := smoothstep(2200,2330,d)*(1-smoothstep(2860,2920,d))
			fields += smoothstep(6032,6120,d)*(1-smoothstep(6580,6700,d))
			var rate := lerpf(76,45,ridge+valley+fields*.47)
			var shoulder := terrain[k]-.36
			var y := lerpf(shoulder,hills,smoothstep(5,rate,distance[k]))
			var bank := smoothstep(3,19,distance[k])*(1-smoothstep(20,54,distance[k]))
			y += bank*((ridge+valley)*(2+6*n)+fields*(1+4*n))
			# The service area shares the elevation of the hard shoulder.
			var pad := (p-Vector2(316+course.EAST_SHIFT,108)).abs()-Vector2(96,61)
			y = lerpf(-.37,y,smoothstep(0,14,maxf(pad.x,pad.y)))
			var rim := shore(p)
			# Cut the old town and the promenade into a level terrace above the lake.
			var station := region[k]
			if station>=course.HAMLET_START-8 and station<=course.HAMLET_END+8:
				y = lerpf(terrain[k]-.4,y,smoothstep(19,27,distance[k]))
			# The keep and herb beds stand on the same stone terrace.
			# Let the ridge climb only *outside* the northern curtain wall.
			var court := (plan-Vector2(674,-959)).abs()-Vector2(126,90)
			var rampart := maxf(court.x,court.y)
			if y>course.SUMMIT-.4:
				y = lerpf(course.SUMMIT-.4,y,smoothstep(0,38,rampart))
			if station>=1440 and station<=2136 or station==-2:
				y = lerpf(terrain[k]-.34,y,smoothstep(30,53,distance[k]))
				rim += 0.62*(1.0-smoothstep(36,61,distance[k]))
			var inlet := _inlet(p)
			rim = minf(rim,inlet)
			if inlet<1.1:
				rims[k] = minf(rims[k],WATER-4+6*smoothstep(.88,1.1,inlet))
			if rim<1.17:
				y = lerpf(WATER-4+clampf((rim-0.8)*20,0,6),y,smoothstep(0.98,1.17,rim))
			var beach := birch_shore(p)
			if beach<30:
				# Ease the hillside into shallow water, with a dry margin
				# under the road and a small wooded island off the south bank.
				var bed := BIRCH_LEVEL+clampf(beach*.56,-5,3.8)
				var weight := smoothstep(1.9,5.8,distance[k])*(1-smoothstep(7,30,beach))
				y = lerpf(y,bed,weight)
				var isle := ((p-ISLAND)/Vector2(24,12)).length()
				y = maxf(y,BIRCH_LEVEL+4.5-6*isle*isle+n)
			y = minf(near[k]-0.4,y)
			terrain[k] = minf(near[k]-.4,minf(maxf(rims[k],_river(p,y)),banks[k]))
	# Relax the joins between adjacent banks. Preserve a clear road prism.
	for pass_id in 3:
		var old := terrain.duplicate()
		for iz in range(1,H-1):
			for ix in range(1,W-1):
				var k := iz*W+ix
				var mean := (old[k-1]+old[k+1]+old[k+W]+old[k-W])*0.25
				terrain[k] = minf(minf(near[k]-0.38,banks[k]),maxf(rims[k],lerpf(old[k],mean,0.68)))
	# Match the farmyard and field access, including the tractor headland.
	var farm: Transform3D = course.frame(2270).inverse()
	for iz in H:
		for ix in W:
			var k := iz*W+ix
			var point := _point(k)
			# Cut level turning pads on both sides. Recess just the
			# centre strip so the asphalt never fights the ground mesh.
			var yard := (logging_frame*point).abs()
			if yard.x<43 and yard.z<27:
				var falloff := smoothstep(0,13,maxf(yard.x-30,yard.z-14))
				var bed := -logging_frame.origin.y/M.Y-.18*(1-smoothstep(5,9,yard.x))
				terrain[k] = lerpf(bed,terrain[k],falloff)
			var q := farm*point
			if q.x<2 or q.x>56 or absf(q.z)>43:
				continue
			var weight := smoothstep(2,7,q.x)*(1-smoothstep(38,56,q.x))*(1-smoothstep(27,43,absf(q.z)))
			var target := -farm.origin.y/M.Y+preload("farm_drive.gd").height(q.z)-.38
			terrain[k] = minf(near[k]-.4,lerpf(terrain[k],target,weight))
	_motorway_cut()
	preload("railway.gd").grade(self)

# Extend the cut through the hills at both map edges. Keep the racing
# surface and its lower deck at the town entrance above the terrain.
func _motorway_cut() -> void:
	for ix in W:
		var x := ORIGIN.x+ix*STEP
		var west := x<=Highway.WEST
		if not west and x<Highway.EAST-STEP:
			continue
		var section := Highway.extension(x)
		var low := section.x-Highway.HALF
		var high := section.x+2*Highway.HALF+Highway.MEDIAN if west else section.x+Highway.HALF
		for iz in H:
			var z := ORIGIN.y+iz*STEP
			var edge := maxf(low-z,z-high)
			if edge>52:
				continue
			var k := iz*W+ix
			var cut := section.y-.65+maxf(0,edge-STEP)*.68
			terrain[k] = lerpf(minf(terrain[k],cut),terrain[k],smoothstep(10,52,edge))

static func bridge(d: float) -> bool:
	return (d>=590 and d<663) or (d>=1312 and d<1360) or (d>=3480 and d<3552) or (d>=4116 and d<4164) \
		or (d>=4916 and d<5036) or (d>=5492 and d<5528) or (d>=5928 and d<6012)

static func _hill(p: Vector2,center: Vector2,radii: Vector2) -> float:
	return 1.0-smoothstep(0.26,1.0,((p-center)/radii).length())

# Keep the west inlet open through the raised promenade terrace.
static func _inlet(p: Vector2) -> float:
	var delta := p-Vector2(336,-308)
	return (Vector2(delta.x,delta.y-.43*delta.x)/Vector2(53,25)).length()

static func shore(p: Vector2) -> float:
	var st := (p-LAKE)/(Vector2(108,150)*SCALE)
	var angle := st.angle()
	return minf(_inlet(p),st.length()+0.12*sin(3*angle)+0.085*sin(7*angle+0.9)+0.18*cos(angle*2.0) \
		+0.36*_hill(p/SCALE,Vector2(546,-338),Vector2(74,54)))

# Trace the inner verge from the eastern descent round to the last
# western bend. Vary the width of the grass and shingle between bays.
func _trace_bays() -> void:
	var points := PackedVector2Array()
	for i in range(1656,2785,24):
		var pose: Transform3D = course.frame(course.station(i))
		var setback := 14.5+2.35*sin(.046*i)+1.4*cos(.084*i)
		var p := pose*Vector3(-setback,0,0)
		points.append(Vector2(p.x,p.z))
	# The far side opens into a broader meadow below the autobahn.
	points.append_array(PackedVector2Array([Vector2(661,-45),Vector2(716,-66),
			Vector2(782,-62),Vector2(825,-88),Vector2(873,-80),Vector2(909,-91)]))
	birch_bank.bake_interval = 4
	for i in points.size()+1:
		var tangent := (points[(i+1)%points.size()]-points[i-1])*.16
		birch_bank.add_point(points[i%points.size()],-tangent,tangent)
	outline = birch_bank.get_baked_points()

# Signed metres from the bank, shared by soil, planting and the water.
func birch_shore(p: Vector2) -> float:
	if p.x<490 or p.x>965 or p.y< -337 or p.y> -8:
		return INF
	var span := p.distance_to(birch_bank.get_closest_point(p))
	return -span if Geometry2D.is_point_in_polygon(p,outline) else span

func _river(p: Vector2,y: float) -> float:
	for i in roads.size():
		var local := roads[i]*Vector3(p.x,0,p.y)
		var dist := absf(local.z+sin(local.x*.17)*1.6)
		var reach: float = [34,41,33,26,63,46,43][i]
		if absf(local.x)>reach:
			continue
		var width: float = [12,12,17,13,26,13,10][i]
		if i==5:
			dist = absf(local.x+21)
			if absf(local.z)>32:
				continue
		if i==1 and local.x> -7:
			continue
		var bed: float = [4,35,34,course.SUMMIT-19,12,10,9][i]
		y = lerpf(y,minf(y,bed),(1-smoothstep(width*0.39,width,dist))*(1-smoothstep(reach*.74,reach,absf(local.x))))
	return y

func cell(p: Vector3) -> int:
	var xy := Vector2i(((Vector2(p.x,p.z)-ORIGIN)/STEP).round())
	return clampi(xy.y,0,H-1)*W+clampi(xy.x,0,W-1)

func ground(p: Vector3) -> float:
	var q := (Vector2(p.x,p.z)-ORIGIN)/STEP
	var k := int(q.y)*W+int(q.x)
	var f := q-q.floor()
	if k<0 or k+W+1>=terrain.size():
		return 0
	if f.x>f.y:
		return (terrain[k]*(1-f.x)+terrain[k+1]*(f.x-f.y)+terrain[k+W+1]*f.y)*M.Y
	return (terrain[k]*(1-f.y)+terrain[k+W]*(f.y-f.x)+terrain[k+W+1]*f.x)*M.Y

func _point(k: int) -> Vector3:
	return Vector3(ORIGIN.x+(k%W)*STEP,terrain[k]*M.Y,ORIGIN.y+(k/W)*STEP)

func _paving(k: int) -> float:
	var d := region[k]
	if d==-1 or d==-2:
		return 1.0-smoothstep(4,12,distance[k])
	var plaza := smoothstep(880,894,d)*(1.0-smoothstep(2110,2160,d))
	# Broaden the apron around the town hall, waterfront and timber bridge.
	var width := 10.0+6.0*smoothstep(1100,1150,d)*(1.0-smoothstep(1270,1330,d))
	width += 3.0*smoothstep(1410,1460,d)*(1.0-smoothstep(1760,1830,d))
	width += 2.0*smoothstep(1910,1960,d)*(1.0-smoothstep(2070,2120,d))
	return plaza*(1.0-smoothstep(width-3,width+6,distance[k]))

func build(parent: Node3D) -> void:
	# All patches sharing a corner inherit its colour, including the
	# transition between paving, grass and the rock face below the keep.
	soil.resize(W*H)
	materials.resize(W*H)
	for z in H:
		for x in W:
			var k := z*W+x
			var right := mini(x+1,W-1)+z*W
			var down := x+mini(z+1,H-1)*W
			var slope := maxf(absf(terrain[k]-terrain[down+right-k]),absf(terrain[right]-terrain[down]))
			var tag := M.PASTURE
			var col := Color("819555")
			var meter := region[k]
			var p := ORIGIN+Vector2(x,z)*STEP
			var band := shore(p)
			var tint := noise.get_noise_2d(p.x,p.y)
			var forest := smoothstep(2710,3160,meter)*(1-smoothstep(3990,4150,meter))
			forest += smoothstep(4610,4740,meter)*(1-smoothstep(4900,5110,meter))
			col = col.lerp(Color("526943"),forest)
			if slope>3 or terrain[k]>179:
				var bare := maxf(smoothstep(3,8,slope),smoothstep(179,210,terrain[k]))
				if bare>.35:
					tag = M.ROCK
				col = col.lerp(Color("928d83"),bare)
			elif band<1.06 or birch_shore(p)<5 and terrain[k]<BIRCH_LEVEL+2.6:
				col = Color("baa87b")
				tag = M.GRAVEL
			elif (meter>=2160 and meter<3040 or meter>=6040 and meter<=6690) and distance[k]>9:
				# Fields follow a rotated valley axis. Keep the verge grassy
				# and soften the headlands near the forest and farmsteads.
				var parcel := Vector2(p.x,p.y).rotated(.36)
				var field := floori(parcel.x/68)+floori(parcel.y/91)*3
				var crop: Color = [Color("baab76"),Color("859354"),Color("aba56c"),Color("967b58")][posmod(field,4)]
				var amount := smoothstep(9,24,distance[k]+tint*4)
				amount *= smoothstep(2160,2280,meter)*(1-smoothstep(2860,3040,meter)) if meter<4000 else smoothstep(6040,6136,meter)*(1-smoothstep(6560,6690,meter))
				col = col.lerp(crop,amount)
				if amount>.45:
					tag = M.FIELD
			elif (meter>=4096 and meter<=4680 or meter>=5100 and meter<6010) and distance[k]<32:
				var castle := meter<4700
				var weight := smoothstep(4096,4164,meter)*(1-smoothstep(4572,4680,meter)) if castle else smoothstep(5100,5250,meter)*(1-smoothstep(5880,6010,meter))
				weight *= 1-smoothstep(15,32,distance[k])
				col = col.lerp(Color("b9a98c") if castle else Color("a6977e"),weight)
				if weight>.44:
					tag = M.SETTS if castle else M.GRAVEL
			if tag==M.PASTURE and (meter>=830 and meter<=2200 or meter==-1 or meter==-2):
				var amount := _paving(k)
				if amount>.35:
					tag = M.SETTS
				col = col.lerp(Color("bcaf98"),amount)
			# Worn grass at the road edge and broad changes in soil moisture.
			if tag==M.PASTURE:
				var dry := noise.get_noise_2d(p.x*.31+71,p.y*.31)
				col = col.lerp(Color("b1a269"),smoothstep(-.4,.65,dry)*.38)
				col = col.lerp(Color("98906b"),.78*(1-smoothstep(0,4.2,distance[k])))
			var yard := (logging_frame*_point(k)).abs()
			if yard.x<33 and yard.z<18:
				var edge := maxf(yard.x-26,yard.z-lerpf(5.5,11,smoothstep(6,14,yard.x)))
				var soil_mix := 1-smoothstep(-1,5,edge+tint*2)
				col = col.lerp(Color("825938"),soil_mix)
				if soil_mix>.5:
					tag = M.GRAVEL
			soil[k] = col.lightened(maxf(0,tint*.14)).darkened(maxf(0,-tint*.16))
			materials[k] = tag
	for iz in range(0,H-1,PATCH):
		for ix in range(0,W-1,PATCH):
			var m := M.new()
			for z in range(iz,mini(H-1,iz+PATCH)):
				for x in range(ix,mini(W-1,ix+PATCH)):
					var k := z*W+x
					var a := _point(k)
					var b := _point(k+1)
					var c := _point(k+W+1)
					var d := _point(k+W)
					var tag := materials[k]
					# Keep texels the same world size as the road and orient
					# adjoining tiles continuously across mesh boundaries.
					var repeat := STEP/(3.2 if tag==M.SETTS else 6.7)
					m.panel(a,b,c,d,soil[k],tag,Vector2.ONE*repeat,Vector2(x,z)*repeat)
					m.ink[-3] = soil[k+1]
					m.ink[-2] = soil[k+W+1]
					m.ink[-1] = soil[k+W]
			_relief(m,mini(PATCH,W-1-ix),mini(PATCH,H-1-iz))
			var patch := m.node(parent,"Contour_%d_%d" % [ix,iz])
			# The shader expands hills vertically around the camera's
			# ground plane. Include the raised peak in frustum culling.
			var bounds := patch.get_aabb()
			bounds.size.y += maxf(0,bounds.end.y)*(1.0/M.Y-1.0)
			patch.custom_aabb = bounds
	_lake(parent)
	_birkensee(parent)
	_horizon(parent)
	_west_bank(parent)

# Leave the road bed, channels, beaches and track ballast at their
# original elevations. Permit larger facets out in the hills.
func _classic_limits() -> PackedFloat32Array:
	var limits := PackedFloat32Array()
	limits.resize(W*H)
	for x in W:
		var east := ORIGIN.x+x*STEP
		var cut := east<=Highway.WEST or east>=Highway.EAST-STEP
		var axis := Highway.extension(east).x if cut else 0.0
		for z in H:
			var j := z*W+x
			limits[j] = clampf((distance[j]-5)*.045,.02,1.8)
			if banks[j]<INF or rims[j]>-INF or materials[j]==M.GRAVEL and terrain[j]<WATER+3:
				limits[j] = .01
			if cut and absf(ORIGIN.y+z*STEP-axis)<40:
				limits[j] = .02
	var rail := preload("railway.gd").route(course)
	for d in range(0,ceili(rail.get_baked_length()),3):
		var k := cell(rail.sample_baked(d))
		for z in range(maxi(0,k/W-2),mini(H,k/W+3)):
			for x in range(maxi(0,k%W-2),mini(W,k%W+3)):
				var j := z*W+x
				limits[j] = minf(limits[j],.1)
	return limits

# Test every sample against the two triangles of the proposed block.
# Rock and pasture share the Classic ground shader and UV scale.
func _fits(k: int,n: int,limits: PackedFloat32Array) -> bool:
	var a := terrain[k]
	var b := terrain[k+n]
	var c := terrain[k+n+n*W]
	var d := terrain[k+n*W]
	var ground := materials[k] in [M.PASTURE,M.ROCK]
	var limit := limits[k]
	var error := 0.0
	for z in n+1:
		for x in n+1:
			var j := k+z*W+x
			if x<n and z<n and materials[j]!=materials[k]:
				if not ground or materials[j] not in [M.PASTURE,M.ROCK]:
					return false
			var y := (a*(n-x)+b*(x-z)+c*z if x>=z else a*(n-z)+d*(z-x)+c*x)/n
			limit = minf(limit,limits[j])
			error = maxf(error,absf(terrain[j]-y))
			if error>limit:
				return false
	return true

# Adjacent cells can share all attributes except at a material boundary.
func _vertex(m: M, ids: Dictionary, k: int, tag: int) -> int:
	var key := k+tag*W*H
	if not ids.has(key):
		ids[key] = m.points.size()
		m.points.append(_point(k))
		m.tags.append(Vector2(3,tag))
		m.ink.append(soil[k])
		m.uv.append(Vector2(k%W,k/W)*(STEP/(3.2 if tag==M.SETTS else 6.7)))
	return ids[key]

func classic_geometry(parent: Node3D) -> void:
	var limits := _classic_limits()
	var corners := PackedByteArray()
	corners.resize(W*H)
	for iz in range(0,H-1,PATCH):
		for ix in range(0,W-1,PATCH):
			var blocks := PackedInt32Array()
			var last_x := mini(ix+PATCH,W-1)
			var last_z := mini(iz+PATCH,H-1)
			# Keep every vertex on a patch boundary, including the west bank.
			for z in range(iz,last_z+1):
				corners[z*W+ix] = 1
				corners[z*W+last_x] = 1
			for x in range(ix,last_x+1):
				corners[iz*W+x] = 1
				corners[last_z*W+x] = 1
			for z in range(iz,last_z,4):
				for x in range(ix,last_x,4):
					_subdivide(x,z,4,blocks,corners,limits)
			var m := M.new()
			var ids := {}
			for i in range(0,blocks.size(),2):
				var k := blocks[i]
				var n := blocks[i+1]
				var tag := materials[k]
				# Keep the original diagonal. Split each half at every
				# finer neighbour's corner to avoid opening T-junctions.
				for step: int in [1,-1]:
					var end := k+step*n*(W+1)
					var a := _vertex(m,ids,k,tag)
					var c := _vertex(m,ids,end,tag)
					for j in range(1,n):
						var p := k+step*j
						if corners[p]:
							var b := _vertex(m,ids,p,tag)
							m.indices.append_array([a,b,c])
							a = b
					for j in range(1,n):
						var p := end-step*j*W
						if corners[p]:
							var b := _vertex(m,ids,p,tag)
							m.indices.append_array([a,b,c])
							c = b
					m.indices.append_array([a,_vertex(m,ids,k+step*n,tag),c])
					k = end
			m.node(parent,"Contour_%d_%d" % [ix,iz])

func _subdivide(x: int,z: int,n: int,blocks: PackedInt32Array,corners: PackedByteArray,limits: PackedFloat32Array) -> void:
	if x>=W-1 or z>=H-1:
		return
	var k := z*W+x
	if n>1 and (x+n>=W or z+n>=H or not _fits(k,n,limits)):
		for dz in [0,n/2]:
			for dx in [0,n/2]:
				_subdivide(x+dx,z+dz,n/2,blocks,corners,limits)
		return
	blocks.append(k)
	blocks.append(n)
	for point in [k,k+n,k+n*W,k+n*W+n]:
		corners[point] = 1

# Close the view past the last bend. Continue the exact border vertices
# into the cutting with a few wider strips outside the collision grid.
func _west_bank(parent: Node3D) -> void:
	const FIRST_ROW := 166 # Continue the western edge from z = -189 m.
	var bank := M.new()
	var last := PackedVector3Array()
	var edge := PackedColorArray()
	for i in range(FIRST_ROW,H):
		last.append(_point(i*W))
		edge.append(soil[i*W])
	for offset in [6,12,18,24,30,36,48,72,100,124,170]:
		var next := PackedVector3Array()
		var tint := PackedColorArray()
		for j in last.size():
			var p := last[j]
			p.x = ORIGIN.x-offset
			var distance := absf(p.z-Highway.extension(p.x).x-Highway.MEDIAN)-24
			var noise_y := noise.get_noise_2d(p.x,p.z)
			var height := -.76+smoothstep(0,51,distance)*(24+noise_y*12)
			height += smoothstep(116,170,offset)*(56+noise_y*18)
			p.y = lerpf(_point((FIRST_ROW+j)*W).y,height*M.Y,smoothstep(0,12,offset))
			next.append(p)
			tint.append(Color("819555").lightened(noise_y*.13))
			if j:
				bank.tile = M.PASTURE
				bank.size = 6.7
				bank.quad(next[j-1],last[j-1],last[j],p,tint[j])
				bank.ink[-4] = tint[j-1]
				bank.ink[-3] = edge[j-1]
				bank.ink[-2] = edge[j]
		last = next
		edge = tint
	bank.node(parent,"Westhang")

# Join four cells only if the material stays constant and the new
# diagonals are within half a metre of the original ground. A border
# always keeps its full set of vertices, even against a different LOD.
static func _relief(m: M,w: int,h: int) -> void:
	var coarse := PackedByteArray()
	coarse.resize(w*h)
	for z in range(0,h-1,2):
		for x in range(0,w-1,2):
			var k := z*w+x
			var a := k*4
			var b := a+4
			var d := a+w*4
			var c := d+4
			var tile := m.tags[a].y
			if tile!=m.tags[b].y or tile!=m.tags[c].y or tile!=m.tags[d].y:
				continue
			var p := m.points
			if absf(p[a+2].y-(p[a].y+p[c+2].y)*.5)>.22:
				continue
			if absf(p[a+1].y-(p[a].y+p[b+1].y)*.5)>.22 or absf(p[a+3].y-(p[a].y+p[d+3].y)*.5)>.22:
				continue
			if absf(p[b+2].y-(p[b+1].y+p[c+2].y)*.5)>.22 or absf(p[d+2].y-(p[d+3].y+p[c+2].y)*.5)>.22:
				continue
			coarse[k] = 1
	var far := PackedInt32Array()
	for z in h:
		for x in w:
			var k := z*w+x
			if not coarse[(z-z%2)*w+x-x%2]:
				far.append_array(m.indices.slice(k*6,k*6+6))
			elif coarse[k]:
				var a := k*4
				var b := a+4
				var d := a+w*4
				var c := d+4
				_half(far,a,b+1,c+2,a+1,b+2,z==0 or not coarse[k-2*w],x+2>=w or not coarse[k+2])
				_half(far,c+2,d+3,a,d+2,a+3,z+2>=h or not coarse[k+2*w],x==0 or not coarse[k-2])
	if far.size()<m.indices.size()*.88:
		m.lods[.38] = far

static func _half(ids: PackedInt32Array,a: int,b: int,c: int,ab: int,bc: int,first: bool,last: bool) -> void:
	if first:
		ids.append_array([a,ab,c])
		a = ab
	if last:
		ids.append_array([a,bc,c])
		c = bc
	ids.append_array([a,b,c])

# Continue the motorway cutting beyond the traffic turnaround. A low
# folded ridge closes the horizon without adding another full terrain grid.
func _horizon(parent: Node3D) -> void:
	var ridge := M.new()
	ridge.tile = M.ROCK
	var previous := Vector3.ZERO
	var foot := Vector3.ZERO
	for i in range(-18,19):
		var z := i*25.0
		var height := 104+19*sin(i*.36)+12*sin(i*.91)+6*cos(i*2.9)
		var peak := Vector3(1310+54*cos(i*.45),height*M.Y,z)
		var base := Vector3(1100,-24,z)
		if i> -18:
			ridge.quad(foot,base,peak,previous,Color("798d92"))
		foot = base
		previous = peak
	ridge.node(parent,"HarzPanorama")

func _birkensee(parent: Node3D) -> void:
	# One continuous, independently culled sheet. Hide each edge below
	# the bank. Triangulate concave bays and keep UVs in world metres.
	var lake := M.new()
	var edge: PackedVector2Array = Geometry2D.offset_polygon(outline,4.7,Geometry2D.JOIN_MITER)[0]
	var ids := Geometry2D.triangulate_polygon(edge)
	for i in range(0,ids.size(),3):
		var a := edge[ids[i]]
		var b := edge[ids[i+1]]
		var c := edge[ids[i+2]]
		lake._face(Vector3(a.x,BIRCH_LEVEL*M.Y,a.y),Vector3(b.x,BIRCH_LEVEL*M.Y,b.y),
				Vector3(c.x,BIRCH_LEVEL*M.Y,c.y),Vector3.ZERO,Color("3b8285"),
				M.WATER,a/9,b/9,c/9,Vector2.ZERO,true)
	lake.node(parent,"Birkensee")

func _lake(parent: Node3D) -> void:
	var center := Vector3(LAKE.x,WATER*M.Y,LAKE.y)
	for i in 72:
		var a := TAU*i/72
		var b := TAU*(i+1)/72
		var p := center+Vector3(cos(a)*140,0,sin(a)*214)*SCALE
		var q := center+Vector3(cos(b)*140,0,sin(b)*214)*SCALE
		water.tile = M.WATER
		water.size = 9
		water._face(center,p,q,q,Color("427e88"),M.WATER,Vector2.ZERO,Vector2(p.x-center.x,p.z-center.z)/9,
			Vector2(q.x-center.x,q.z-center.z)/9,Vector2.ZERO,true)
	for i in roads.size():
		if i in [1,2,4,5,6]:
			continue
		var pose := roads[i].affine_inverse()
		var height := 6.0 if i==0 else float(course.SUMMIT)-14.0
		pose.origin.y = height*M.Y
		var width := 32.0 if i==0 else 24.0
		var depth := 12.0 if i==0 else 14.0
		water.transform = pose
		water.quad(Vector3(-width,0,-depth),Vector3(width,0,-depth),Vector3(width,0,depth),Vector3(-width,0,depth),Color("467f84"))
	water.node(parent,"Bergsee")

func _streams() -> void:
	# X, water level in metres, Z. The stream behind the falls feeds
	# the lake. The eastern channel of the mill crosses the timber yard.
	_tributary([Vector3(710,42,-708),Vector3(685,39,-681),Vector3(653,38,-648),
		Vector3(615,38,-640),Vector3(598,38,-663),Vector3(556,11,-653),
		Vector3(507,9,-586),Vector3(508,WATER,-543)],12)
	_tributary([Vector3(467,26,-783),Vector3(411,17,-743),Vector3(362,16,-773),Vector3(288,16,-839),
		Vector3(230,16,-891),Vector3(162,16,-866),Vector3(144,16,-820),
		Vector3(182,16,-737),Vector3(170,16,-708),Vector3(156,16,-661),
		Vector3(146,16,-626),Vector3(165,13,-584),Vector3(169,12,-525),
		Vector3(110,12,-445),Vector3(65,12,-407),Vector3(27,12,-433),
		Vector3(-23,12,-461),Vector3(-61,9,-459),Vector3(-131,5,-502),Vector3(-209,4,-479),Vector3(-297,2,-552)],10)
	_tributary([Vector3(169,11.9,-525),Vector3(230,9,-481),Vector3(282,8,-467),
		Vector3(333,7.6,-475),Vector3(387,7.5,-462),Vector3(455,7.5,-450)],7)
	# Railway and sawmill are wider than the winding section upstream.
	_channel(4,16,64,27)
	_channel(5,16,33,10,true)
	_channel(6,12,40,11)

func _tributary(path: Array[Vector3],r: float) -> void:
	for i in path.size():
		path[i] *= Vector3(SCALE,1,SCALE)
	_stream(path,r*SCALE)

func _channel(i: int,h: float,length: float,span: float,along := false) -> void:
	var pose := roads[i].affine_inverse()
	var a := pose*(Vector3(-21,0,length) if along else Vector3.LEFT*length)
	var b := pose*(Vector3(-21,0,-length) if along else Vector3.RIGHT*length)
	a.y = h+.035
	b.y = a.y
	_stream([a,b],span)

func _stream(path: Array,r: float) -> void:
	water.tile = M.WATER
	var edges := PackedVector3Array()
	var prev: Vector3
	var axis: Vector3
	for i in path.size():
		var a: Vector3 = path[maxi(0,i-1)]
		var b: Vector3 = path[mini(i+1,path.size()-1)]
		edges.append((b-a).cross(Vector3.UP).normalized()*(r+8))
	for j in path.size()-1:
		var a: Vector3 = path[j]
		var b: Vector3 = path[j+1]
		var n := ceili(a.distance_to(b)/4)
		for step in range(0 if j==0 else 1,n+1):
			var t := float(step)/n
			var p := a.lerp(b,t)
			var k := cell(p)
			# Culverts must stay below both the main route and a narrower
			# shortcut, including the diagonals along the bank.
			var cells := ceili((r+12)/STEP)
			for z in range(-cells,cells+1):
				for x in range(-cells,cells+1):
					p.y = minf(p.y,near[k+z*W+x]-2.0)
			var extent := ceili((r+13)/STEP)
			var radius := r+minf(r*.24,4.0)*noise.get_noise_2d(p.x*3,p.z*3)
			if path.size()>2 and j==0:
				radius *= smoothstep(0,.62,t)
			if r>20:
				radius *= .59+.41*smoothstep(0,.35,minf(t,1.0-t))
			for iz in range(-extent,extent+1):
				for ix in range(-extent,extent+1):
					var idx := k+iz*W+ix
					var q := _point(idx)
					var span := Vector2(p.x-q.x,p.z-q.z).length()
					if span<radius:
						banks[idx] = minf(banks[idx],p.y-2.5+4*smoothstep(radius*.64,radius,span))
					elif span<radius+12:
						rims[idx] = maxf(rims[idx],p.y+1.4-0.18*(span-radius))
			var side := edges[j].lerp(edges[j+1],t)
			p.y *= M.Y
			if step>0:
				water.panel(prev-axis,prev+axis,p+side,p-side,Color("427c85"),M.WATER,Vector2(r*.25,.5))
			prev = p
			axis = side
