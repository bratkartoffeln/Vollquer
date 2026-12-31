extends RefCounted
## The original plan stations are common anchors for scenery, tyre
## contacts and elevation. Plan steps are 75 cm apart except on the
## motorway, the six side roads are measured in actual metres. Godot
## world heights retain the 21:45 compression of the Classic chase camera.
const Y := 0.021/0.045
const STEP := 4
const GATE_STEP := STEP*2
const GATE_SCALE := .32
const GATE_INSET := .81
const TOWN_RADAR := 884
const LOADER := 3232
const HAMLET_START := 6664
const HAMLET_END := 7140
const LOOP := HAMLET_END+20
# A 150 m semicircle brings the slip road round to the motorway
# tangent. The painted island starts where the two verges meet.
const TURN := LOOP+8
const JOIN := TURN+200
const RAMP := JOIN-52
const LENGTH := JOIN+456
const RAMP_HALF := 5.5
const RAMP_MARKED := 9.5
const HIGHWAY_HALF := 9.75
const ENTRY_EXTRA := 1.65
const ENTRY_LENGTH := 250.0
const TAPER := 60.0
const START_X := -432.0
const SUMMIT := 116.0
const MAP_SCALE := 0.75
const STRETCH_FROM := 80
const STRETCH_TO := 464
const EAST_SHIFT := 480.0
const EAST_STEPS := 640
const LAKE_STEPS := 1480
const EXTRA := EAST_STEPS+LAKE_STEPS
const DISTANCE := (LENGTH+EXTRA)*MAP_SCALE-START_X
const RUN_UP := 20
const RAMPS := [1340,2120,2376,2592,2808,4152,4940]
const LANDINGS := [1356,2136,2392,2608,2824,4168,4968]
# Cover the whole approach plus space for a rebound after a turbo jump.
# The drop into the valley adds another 54 metres of flight.
const GUIDE_APPROACH := 36
const GUIDE_RUNOUT := 120
const VALLEY_RUNOUT := 192
# End station and outgoing compass heading (east = 0, south = +90).
# Constant heading is a straight, otherwise integrate a circular arc.
const EAST_PLAN := [
	[186,0],[344,21],[456,0],[1176,0],
	[1212,22],[1248,-22],[1280,0],[1298,0],[1439,270],[1490,270],
	# Round the reservoir from the east and curve back towards town.
	# The final two turns restore the old position and tangent at 994.
	[1602,270],[1714,244],[1810,248],[1951,205],[2026,183],[2178,185],
	[2310,180],[2410,90],[2490,89.999032104],[2590,61],[2662,-15.599395196],
	[2754,95],[2884,180],[3004,180],[3114,320]
]
const PLAN := [
	[1050,246],[1104,299],[1172,299],
	[1268,119],[1392,119],[1450,228],
	[1550,138],[1620,218],[1670,168],[1770,336],[1840,290],[1920,290],
	[1980,304],[2040,289],[2100,297],[2160,297],[2250,387],
	[2276,387],[2296,403],[2336,371],[2356,387],[2430,387],[2510,331],[2620,331],
	[2720,386],[2736,376],[2768,396],[2784,386],[2840,386],[2950,211],
	[3000,218],[3050,175],[3100,225],[3152,165],[3200,224],
	[3280,224],[3360,138],[3480,138],[3550,282],[3600,360],
	[3640,360],[3704,180],[3760,180],[3830,360],
	[3890,360],[3966,180],[4010,180],[4090,360],
	[4200,360],[4270,264],[4320,264],[4410,84],[4510,188],[4590,188],[4650,212],
	[4690,212],[4780,130],[4800,121],[4840,139],[4860,130],[5100,130],[5150,155],
	[5230,58],[5280,58],[5370,172],[5440,127],[5550,127],
	[5640,33],[5700,90],[5864,90],[5884,102],[5924,78],[5944,90],
	[5994,90],[6029,180],[6181,147.542939],[6333,180],[6485,212.457061],
	[6637,180],[HAMLET_START,180],
	# Swing the last village street south to make room for the loop.
	# The integrated arcs still meet the A 38 at (-774, 0) exactly.
	[6716,123.831296],[6740,123.831296],[6828,212],[6904,135.18812057],[6928,135.18812057],
	[7032,198.82666601],[7072,198.82666601],[7146,180],
	[TURN,180],[JOIN,360],[LENGTH,360]
]
# Measured heights in the player's perspective. Extra points on either
# side of the crests define the approach and the run-out.
const PROFILE := [
	[0,0],[190,0],[238,2],[305,0],[450,0],[600,14],[656,14],
	[776,3.54],[808,3],[864,3],[865,8],[866,12],[868,11],[870,14],
	[872,17],[874,13],[876,11],[878,9],[910,9],[1160,11],[1300,11],[1320,11.8],
	[1340,14.8],[1360,10.5],[1412,10.8],[1450,12],
	[1700,14],[1850,15],[2096,15],[2120,18.9],[2140,13],[2250,15],
	[2340,21],[2376,26.6],[2404,20],[2440,21],[2500,26],
	[2556,27],[2592,33.6],[2632,24.5],[2680,24],[2752,30],
	[2780,31],[2808,36.1],[2832,28],[2892,30],[2950,35],
	[3020,43],[3130,58],[LOADER-12,67.5],[LOADER+12,67.5],[3280,72],[3380,81],[3470,89],[3600,98],
	[3710,102],[3820,106],[3970,111],[4100,SUMMIT],[4152,SUMMIT],
	[4160,SUMMIT-2.4],[4200,SUMMIT-1],[4524,SUMMIT],
	# One eased vertical curve between the courtyard junction and the valley run-up.
	[4904,75],[4940,82.4],
	[4968,35.5],[5040,33],[5150,30],[5300,23],[5480,15],[5550,15],
	[5690,9],[5830,9],[5900,6],[5952,12],[6028,12],[6152,4],[6252,6],
	[6400,16],[6512,13],[6636,4],[LOOP-4,4],[RAMP,0],[LENGTH,0]
]
# The imported car bodies average 1.784 m across, the bus is 2.115 m.
const WIDTHS := [
	[0,19.5],[492,19.5],[570,11],[864,11],[865,12],[878,12],[880,10],[1120,10],
	[1180,10.6],[1290,10.6],[1328,13],[1356,18],[1384,18],[1432,12],
	[1700,13],[1900,12],[1980,8.9],[2096,8.9],[2136,18],[2176,18],
	[2220,12],[2336,12],[2392,18],[2432,18],[2480,12],
	[2552,12],[2608,19],[2640,19],[2680,12],[2776,12],[2824,18],
	[2856,18],[2930,10.6],[3600,10.6],[3640,12],[4072,12],
	[4120,10],[4152,10],[4168,17],[4192,17],[4224,8.9],[4560,8.9],
	[4650,12],[4840,13],[4932,17],[4968,22],[5080,24],[5160,12],
	[5688,12],[5712,13],[5788,13],[5812,12],[5850,12],[5940,14],[6032,14],[6100,11],
	[RAMP,RAMP_HALF*2],[JOIN,HIGHWAY_HALF*2],[LENGTH,HIGHWAY_HALF*2]
]
# [entrance, exit, side, tangent length at entrance, length at exit].
# Branch zero is the main road. Other distances run from the junction
# along the actual shortcut, independently of the standings scale.
const SAWMILL := 5
const SERVICES := 6
const FORKS := [
	[1144,1296,-1,31,31], [1632,1832,1,39,34], [2736,2984,-1,61,57],
	[4240,4520,-1,44,55], [5200,5432,1,52,42], [360,800,1,45,24]
]
const RAIL_DEPTH := 2.7
# Classic has ten grip slots per elevation. The damp pasture shares
# the wet boards' 68% grip, with distinct tread effects on the fork.
const MATERIALS := {
	"concrete":0,"asphalt":1,"cobbles":2,"wood":3,"gravel":4,"grass":5,
	"wet_wood":5,"slurry":6,"sawdust":7,"mud":8,"damp_deck":9
}
const GRIP := [0.98,1.0,0.90,0.88,0.80,0.68,0.40,0.60,0.55,0.50]
var lengths := PackedFloat32Array([LENGTH])
var _routes: Array[PackedVector3Array] = []
var _stations: Array[PackedFloat32Array] = []
var _normals: Array[PackedVector3Array] = []
var _trimmed := {}
var _reach := {}

# Preserve the stations used by scenery, traffic and obstacles. The
# new stretches have many physical samples between two such landmarks.
static func station(plan: float) -> float:
	if plan<=240: return plan
	if plan<464: return remap(plan,240,464,240,288)
	if plan<848: return remap(plan,464,848,288,360)
	if plan<1104: return remap(plan,848,1104,360,464)
	if plan<=1504: return plan-EAST_STEPS
	if plan<3000: return remap(plan,1504,3000,864,880)
	return plan-EXTRA

static func plan_station(d: float) -> float:
	if d<=240: return d
	if d<288: return remap(d,240,288,240,464)
	if d<360: return remap(d,288,360,464,848)
	if d<464: return remap(d,360,464,848,1104)
	if d<=864: return d+EAST_STEPS
	if d<880: return remap(d,864,880,1504,3000)
	return d+EXTRA

func _init() -> void:
	var road := PackedVector3Array([Vector3(START_X,0,0)])
	var s := PackedFloat32Array([0])
	var start := 0
	var heading := 0.0
	var x := 0.0
	var z := 0.0
	for leg: Array in EAST_PLAN+PLAN:
		var end: int = leg[0] if start<EAST_PLAN[-1][0] else leg[0]+EXTRA
		var turn := (deg_to_rad(leg[1])-heading)/(end-start)
		for plan in range(start+1,end+1):
			x += cos(heading+turn*0.5)
			z += sin(heading+turn*0.5)
			heading += turn
			if plan%STEP==0:
				var d := station(plan)
				s.append(d)
				var offset := START_X*(1.0-clampf(inverse_lerp(STRETCH_FROM,STRETCH_TO,plan),0.0,1.0))
				road.append(Vector3(x*MAP_SCALE+offset,Y*_profile(d),z*MAP_SCALE))
		start = end
	# Distribute closure error away from the straight bridge and factory.
	var drift := road[-1]-road[0]
	for i in road.size():
		road[i] -= drift*smoothstep(4750,5670,s[i])
	_register(road,s)
	# The central difference at the end of the arc would tilt the
	# shared cross section, including the straight opposing lanes.
	_normals[0][s.bsearch(JOIN)] = Vector3.BACK
	for i in FORKS.size():
		_shortcut(i+1)
		_junction(i+1,false)
		_junction(i+1,true)

func _register(road: PackedVector3Array, samples: PackedFloat32Array) -> void:
	var normals := PackedVector3Array()
	for i in road.size():
		var a := road[maxi(0,i-1)]
		var b := road[mini(i+1,road.size()-1)]
		normals.append((b-a).cross(Vector3.UP).normalized())
	_routes.append(road)
	_normals.append(normals)
	_stations.append(samples)

func _shortcut(branch: int) -> void:
	var junction: Array = FORKS[branch-1]
	var a := frame(junction[0])
	var b := frame(junction[1])
	var curve := Curve3D.new()
	curve.bake_interval = 0.35
	if branch==SERVICES:
		# A level forecourt between the pumps and the restaurant. The
		# exit wraps around the lorry park and joins from the opposite
		# shoulder before the road passes under the motorway.
		curve.add_point(a.origin,Vector3.ZERO,(-a.basis.z).rotated(Vector3.UP,-deg_to_rad(24))*junction[3])
		curve.add_point(Vector3(245+EAST_SHIFT,0,72),Vector3.LEFT*30,Vector3.RIGHT*32)
		curve.add_point(Vector3(342+EAST_SHIFT,0,72),Vector3.LEFT*32,Vector3.RIGHT*31)
		curve.add_point(Vector3(412+EAST_SHIFT,1.3,112),Vector3.LEFT*27,Vector3.RIGHT*31)
		curve.add_point(b.origin,b.basis.z.rotated(Vector3.UP,-deg_to_rad(26))*junction[4])
	else:
		var bend := deg_to_rad(junction[2]*(14.0 if branch==SAWMILL else 24.0))
		curve.add_point(a.origin,Vector3.ZERO,(-a.basis.z).rotated(Vector3.UP,-bend)*junction[3]*MAP_SCALE)
		curve.add_point(b.origin,b.basis.z.rotated(Vector3.UP,bend)*junction[4]*MAP_SCALE)
	var length := curve.get_baked_length()
	lengths.append(length)
	var count := ceili(length/STEP)
	var road := PackedVector3Array()
	var samples := PackedFloat32Array()
	for i in count+1:
		var d := length*i/count
		samples.append(d)
		var p := curve.sample_baked(d)
		if d<32:
			var start := frame(junction[0]+d/MAP_SCALE).origin
			p.y = lerpf(start.y,p.y,smoothstep(14,32,d))
		elif length-d<32:
			var end := frame(junction[1]-(length-d)/MAP_SCALE).origin
			p.y = lerpf(end.y,p.y,smoothstep(14,32,length-d))
		if branch==4:
			# A ramp beneath the stone treads keeps all four tyre probes
			# in contact. Rise gently back to the courtyard past the cells.
			p.y -= 2.4*Y*smoothstep(24,42,d)*(1.0-smoothstep(52,81,d))
		road.append(p)
	_register(road,samples)

static func _knot(keys: Array, d: float) -> int:
	var low := 0
	var high := keys.size()-1
	while low+1<high:
		var mid := (low+high)>>1
		if d<keys[mid][0]:
			high = mid
		else:
			low = mid
	return low

static func _profile(d: float) -> float:
	var i := _knot(PROFILE,d)
	var a: Array = PROFILE[i]
	var b: Array = PROFILE[i+1]
	var t := inverse_lerp(a[0],b[0],d)
	# Round the five low crests into the land. Preserve the final two
	# tyre samples on the approach and ease the fall into the landing.
	if b[0] in RAMPS and b[0]<4152:
		var lead: float = 1.0-12.0/(b[0]-a[0])
		var u := minf(1,t/lead)
		return lerpf(a[1],b[1],t-.68*lead*u*(1-u)*(1-u))
	if a[0] in RAMPS and a[0]<4152:
		# Keep the bus axle probes clear of the first bridge lip.
		if a[0]==RAMPS[0]:
			return lerpf(a[1],b[1],t+.65*t*t*t*(1-t))
		return lerpf(a[1],b[1],lerpf(t,smoothstep(0,1,t),.45))
	if a[0] in RAMPS or b[0] in RAMPS:
		return lerpf(a[1],b[1],t)
	var before: Array = PROFILE[maxi(i-1,0)]
	var after: Array = PROFILE[mini(i+2,PROFILE.size()-1)]
	var h: float = b[0]-a[0]
	var m := 0.0
	var n := 0.0
	if (b[1]-a[1])*(a[1]-before[1])>0:
		m = h*(b[1]-before[1])/(b[0]-before[0])
	if (b[1]-a[1])*(after[1]-b[1])>0:
		n = h*(after[1]-a[1])/(after[0]-a[0])
	return lerpf(a[1],b[1],smoothstep(0,1,t))+t*(1-t)*((1-t)*m-t*n)

func stations(branch := 0) -> PackedFloat32Array:
	return _stations[branch]

func frame(d: float, branch := 0) -> Transform3D:
	d = clampf(d,0,lengths[branch]) if branch else fposmod(d,LENGTH)
	var samples := _stations[branch]
	var i := clampi(samples.bsearch(d,false)-1,0,samples.size()-2)
	var t := inverse_lerp(samples[i],samples[i+1],d)
	var side := _normals[branch][i].lerp(_normals[branch][i+1],t).normalized()
	var at := _routes[branch][i].lerp(_routes[branch][i+1],t)
	return Transform3D(Basis(side,Vector3.UP,side.cross(Vector3.UP)),at)

func width(d: float, branch := 0) -> float:
	if branch==SERVICES:
		return 8.5
	if branch:
		return 7.6 if branch==SAWMILL else (6.6 if branch==3 else 5.8)
	var i := _knot(WIDTHS,d)
	var a: Array = WIDTHS[i]
	var b: Array = WIDTHS[i+1]
	return lerpf(a[1],b[1],smoothstep(a[0],b[0],d))

# A diagonal merge into a slope reaches the asphalt at two different
# heights. Blend the visible corners separately to avoid a sawtooth seam.
func merge_corner(p: Vector3, d: float, branch: int) -> Vector3:
	var at_exit := d>lengths[branch]*.5
	if minf(d,lengths[branch]-d)>32:
		return p
	var gate: int = FORKS[branch-1][1 if at_exit else 0]
	var gap := INF
	var y := p.y
	var index := _stations[0].bsearch(gate)
	for j in range(index-12,index+13):
		var a := _routes[0][j]
		var b := _routes[0][j+1]
		var span := (b-a).slide(Vector3.UP)
		var t := clampf((p-a).dot(span)/span.length_squared(),0,1)
		var closest := a.lerp(b,t)
		var r := (p-closest).slide(Vector3.UP).length()
		if r<gap:
			gap = r
			y = closest.y
	var edge := width(gate)*.5
	p.y = lerpf(y,p.y,smoothstep(edge+1,edge+3,gap))
	return p

func material(d: float, branch := 0) -> String:
	match branch:
		1: return "cobbles"
		2,SAWMILL: return "wood"
		SERVICES: return "asphalt"
		3:
			var fraction := d/lengths[3]
			if fraction<0.55:
				return "wood"
			return "mud" if fraction>=0.66 and fraction<0.82 else "grass"
		4: return "cobbles"
	if d<540: return "asphalt"
	if d<864: return "concrete"
	if d<880: return "asphalt"
	if d<1440: return "cobbles"
	if d<1968: return "asphalt"
	if d<2136: return "damp_deck" if d>=2040 and d<2052 else "wood"
	if logging_access(d) or d>=3320 and d<3332: return "mud"
	if d>=3380 and d<3428: return "wet_wood"
	if d<4100: return "asphalt"
	if d<4656: return "wood" if d>=4136 and d<4152 else "cobbles"
	if d<5152: return "asphalt"
	if d<5464: return "sawdust" if d>=5312 and d<5328 else "gravel"
	if d<5552: return "wet_wood" if d>=5496 and d<5520 else "wood"
	if d<5944: return "concrete"
	return "asphalt"

static func logging_access(d: float) -> bool:
	return d>=LOADER-8 and d<LOADER+8

# Centre and strength of the four lorry ruts painted by Road._mud.
static func work_rut(t: float, wheel: int) -> Vector2:
	var lane := wheel>>1
	var weight := smoothstep(600,638,t)*(1-smoothstep(674,724,t))
	if lane:
		weight = .76*smoothstep(614,657,t)*(1-smoothstep(669,703,t))
	var x := .33+.34*lane+.061*sin(.085*t+.39*lane)+.09*(1 if wheel%2 else -1)
	return Vector2(x,weight)

# These patches keep the grip of the underlying concrete or asphalt.
# Measure across the existing gates, including the midpoint of each bend.
static func tyre_mud(level, at: Vector3, slot: int) -> bool:
	if slot<=0 or slot>=level.route.size():
		return false
	# Count back from the rest area merge, independent of start grid length.
	const REJOIN := 4*(SERVICES-1)+1
	var end: int = FORKS[SERVICES-1][1]+(slot-level.forks[REJOIN])*GATE_STEP
	var works := end>600 and end<724+GATE_STEP
	var h := at.y/Y
	if not works and (h<=53 or h>=111):
		return false
	var a := _xz(level.route[slot-1])
	var b := _xz(level.route[slot])
	var mid := _xz(level.centers[slot-1])
	var start_edge := _xz(level.gate_edges[slot-1])
	var end_edge := _xz(level.gate_edges[slot])
	var p := _xz(at)
	var into := (p-a).cross(start_edge)
	var f := clampf(into/(into-(p-b).cross(end_edge)),0,1)
	var centre := a.lerp(mid,2*f) if f<.5 else mid.lerp(b,2*f-1)
	var side := start_edge.lerp(end_edge,f)
	var across := (p-centre).dot(side.normalized())*GATE_SCALE/(side.length()+GATE_INSET)
	if works:
		var t := end-(1-f)*GATE_STEP
		for wheel in 4:
			var rut := work_rut(t,wheel)
			# Average the ragged fringe over the tyre footprint.
			if absf(across+.5-rut.x)<(.022+.024)*rut.y:
				return true
		return false
	# Match the wet shoulder and the transverse runoff in blitz_colour.
	var x := -at.x if level.reflected else at.x
	var wash := sin(x*.39+at.z*.27)
	var flow := sin(x*1.38+sin(at.z*1.7))+cos(at.z*.91-x*.48+wash)+wash*.46
	var wet := smoothstep(53,76,h)*(1-smoothstep(98,111,h))
	var runoff := smoothstep(71.5,75,h)*(1-smoothstep(77,80.5,h))
	return wet*smoothstep(.63,1.02,absf(across)*2+flow*.16+runoff*.66)>.4

func gap(d: float, branch := 0) -> bool:
	return branch==0 and d>=4940 and d<4968

static func _jump_zone(d: float) -> bool:
	for i in RAMPS.size():
		var runout := VALLEY_RUNOUT if i==RAMPS.size()-1 else GUIDE_RUNOUT
		if d>=RAMPS[i]-GUIDE_APPROACH and d<LANDINGS[i]+runout:
			return true
	return false

static func ramp_blend(d: float) -> float:
	return smoothstep(JOIN-104,JOIN,d)

# The centreline follows the through road at JOIN. Ease the right
# verge out independently, keeping it parallel to the slip lane.
static func entry_margin(d: float) -> float:
	if d<LOOP:
		return 0
	if d<JOIN:
		const GROWTH := HIGHWAY_HALF-RAMP_HALF
		return (GROWTH+ENTRY_EXTRA)*ramp_blend(d)-GROWTH*smoothstep(RAMP,JOIN,d)
	var metres := (d-JOIN)*MAP_SCALE
	return ENTRY_EXTRA*(1-smoothstep(ENTRY_LENGTH-TAPER,ENTRY_LENGTH,metres))

# The right lane takes over the hard shoulder beside the rest area.
# Use the straight's actual plan metres for both ends of the taper.
static func exit_margin(d: float) -> float:
	if d<288 or d>400:
		return 0
	var metres := (plan_station(d)-plan_station(FORKS[SERVICES-1][0]))*MAP_SCALE
	return 1.65*smoothstep(-ENTRY_LENGTH,-ENTRY_LENGTH+TAPER,metres)*(1-smoothstep(0,30,metres))

func _edge(i: int, side: int, branch: int) -> Vector3:
	var d := _stations[branch][i]
	var pose := frame(d,branch)
	var extra := entry_margin(d)+exit_margin(d) if not branch and side>0 else 0.0
	return pose.origin+pose.basis.x*(side*width(d,branch)*.5+extra)

# The visible kerb, the Jolt wall and the Classic contact strip must
# all end on exactly the same point, even halfway through a segment.
func rail_span(i: int, side: int, branch := 0) -> PackedVector3Array:
	var key := Vector3i(i,side,branch)
	if _trimmed.has(key):
		return _trimmed[key]
	if gap(_stations[branch][i],branch):
		return PackedVector3Array()
	return PackedVector3Array([_edge(i,side,branch),_edge(i+1,side,branch)])

func rail(d: float, side: int, branch := 0) -> bool:
	var last := _stations[branch].size()-1
	var i := clampi(_stations[branch].bsearch(d,false)-1,0,last-1)
	return not rail_span(i,side,branch).is_empty()

func rail_reach(point: Vector3) -> float:
	return _reach.get(point,RAIL_DEPTH)

static func _xz(p: Vector3) -> Vector2:
	return Vector2(p.x,p.z)

func _trim(i: int, side: int, branch: int, tip: Vector3, keep_start: bool) -> void:
	var edge := rail_span(i,side,branch)
	# Don't leave a sub-pixel sliver at the point. In particular the
	# final dungeon wall used to be just 3 mm long after clipping.
	if edge[0 if keep_start else 1].distance_to(tip)<.5:
		_trimmed[Vector3i(i,side,branch)] = PackedVector3Array()
		i += -1 if keep_start else 1
		edge = rail_span(i,side,branch)
	edge[1 if keep_start else 0] = tip
	_trimmed[Vector3i(i,side,branch)] = edge

# The inside of a split can be much narrower than a tyre sensor.
# Taper both sensors to the nose of the island so they cover the gap
# without registering a wall in the other lane.
func _taper(points: PackedVector3Array, opposite: PackedVector3Array) -> void:
	for p in points:
		var depth := RAIL_DEPTH
		for i in opposite.size()-1:
			var q := Geometry2D.get_closest_point_to_segment(_xz(p),_xz(opposite[i]),_xz(opposite[i+1]))
			depth = minf(depth,.8*_xz(p).distance_to(q))
		if depth<RAIL_DEPTH:
			_reach[p] = depth

# Intersect each edge of the shortcut with the near edge of the main
# road. Keep the outside contour and a closed island between both arms.
func _junction(branch: int, exit: bool) -> void:
	var fork: Array = FORKS[branch-1]
	var side: int = -fork[2] if branch==SERVICES and exit else fork[2]
	var gate := _stations[0].bsearch(fork[int(exit)])
	var step := -1 if exit else 1
	var count := _stations[branch].size()-1
	var start := count if exit else 0
	var openings := PackedInt32Array()
	for wall: int in [side,-side]:
		for back in ceili((plan_station(fork[1])-plan_station(fork[0]))*.5/STEP):
			var i := gate+back*step-int(exit)
			var a := _edge(i,side,0)
			var b := _edge(i+1,side,0)
			for along in ceili(count*.5):
				var j := start+along*step-int(exit)
				var u := _edge(j,wall,branch)
				var v := _edge(j+1,wall,branch)
				var hit = Geometry2D.segment_intersects_segment(_xz(a),_xz(b),_xz(u),_xz(v))
				if hit==null:
					continue
				var tip := a.lerp(b,_xz(a).distance_to(hit)/_xz(a).distance_to(_xz(b)))
				_trim(i,side,0,tip,exit==(wall!=side))
				_trim(j,wall,branch,tip,exit)
				openings.append(i)
				for k in range(j+1,count) if exit else range(j):
					_trimmed[Vector3i(k,wall,branch)] = PackedVector3Array()
				if wall!=side:
					var main := PackedVector3Array([tip])
					var arm := PackedVector3Array([tip])
					for n in range(1,9):
						main.append(_edge(i+n*step+int(exit),side,0))
						arm.append(_edge(j+n*step+int(exit),wall,branch))
					_taper(main,arm)
					_taper(arm,main)
				break
			if openings.size()==(1 if wall==side else 2):
				break
	assert(openings.size()==2,"Missing junction edges at "+str(fork))
	for i in range(mini(openings[0],openings[1])+1,maxi(openings[0],openings[1])):
		_trimmed[Vector3i(i,side,0)] = PackedVector3Array()

static func bridge_angle(clock: float) -> float:
	var phase := fposmod(clock,10.0)
	return deg_to_rad(10.0)*smoothstep(2,5,phase)*(1.0-smoothstep(6,9,phase))

# The two rear tyres must have entered the chute. Use its downhill
# tangent, even if the car is sliding sideways or the track is mirrored.
const CHUTE_STEER := 0.76
static func chute(level, slot: int) -> Vector3:
	if slot>=0:
		return Vector3.ZERO
	const FORK := 4*(SAWMILL-1)
	var index: int = -slot-level.forks[FORK]-2
	if index<2 or index>=level.forks[FORK+3]-3:
		return Vector3.ZERO
	var i: int = level.forks[FORK+2]+index
	var forward: Vector3 = level.side_route[i+1]-level.side_route[i-1]
	return forward.slide(Vector3.UP).normalized()

static func slide(velocity: Vector3, direction: Vector3, dt: float) -> Vector3:
	var pull := clampf(45.0-velocity.dot(direction),0.0,4.0)
	return velocity+direction*(pull*dt)

static func set_grip(fleet) -> void:
	var local := fleet.rules.surface_grip.duplicate() as PackedFloat32Array
	var asphalt: float = fleet.rules.surface_grip[1]
	for code in local.size():
		local[code] = GRIP[code]*asphalt
	fleet.handling.surfaces = local

const Circuit = preload("../../drive/circuit.gd")
const Grid = preload("../../tracks/surface_grid.gd")
const Scanner = preload("../../tracks/curve_grid.gd")

func build(level) -> void:
	var gates := _navigation(level)
	var scan := Scanner.new()
	scan.refined.slot_count = level.route.size()
	var sections := {}
	var surfaces := {}
	var bars := PackedVector3Array()
	var guides := PackedVector3Array()
	var splitters := PackedInt32Array()
	var bridge := PackedInt32Array()
	var slurry := PackedInt32Array()
	for branch in lengths.size():
		var s := stations(branch)
		var g: PackedFloat32Array = gates[branch]
		var fork := 4*(branch-1)
		for j in s.size()-1:
			var d := (s[j]+s[j+1])*0.5
			if gap(d,branch):
				continue
			var guided := not branch and _jump_zone(d)
			var k := g.bsearch(d)-1
			var slot: int = (k+1)%level.route.size()
			var sector := k
			if branch:
				slot = -(level.forks[fork]+1+k)
				sector = level.route.size()+level.forks[fork+2]+k-1 if k else level.forks[fork]
			var a := frame(s[j],branch)
			var b := frame(s[j+1],branch)
			var x := a.basis.x*width(s[j],branch)*0.5
			var z := b.basis.x*width(s[j+1],branch)*0.5
			var right := a.origin+x
			var next_right := b.origin+z
			if not branch:
				right += a.basis.x*(entry_margin(s[j])+exit_margin(s[j]))
				next_right += b.basis.x*(entry_margin(s[j+1])+exit_margin(s[j+1]))
			var face := PackedVector3Array([a.origin-x,right,next_right,
					a.origin-x,next_right,b.origin-z])
			var code: int = MATERIALS[material(s[j],branch)]
			var deck := not branch and d>=4136 and d<4152
			if not branch:
				if (d>=600 and d<652) or (d>=5928 and d<5996) or deck:
					code += 10
				elif (d>=796 and d<860) or (d>=20 and d<68):
					code += 20
			if not surfaces.has(code):
				surfaces[code] = PackedVector3Array()
				sections[code] = PackedInt32Array()
			surfaces[code].append_array(face)
			sections[code].append_array([sector,sector])
			var first := scan.refined.strips.size()
			if not branch and s[j]==LANDINGS[-1]:
				# Snap the first landing seam out by two raster units. An
				# oblique edge otherwise misses some exact wheel contacts.
				var lip := a.origin+a.basis.z*Grid.XZ*2
				_scan(scan,PackedVector3Array([lip-x,lip+x,b.origin+z,lip-x,b.origin+z,b.origin-z]),code,slot)
			elif not branch and d>=2268 and d<2276:
				# The tractor wets only the right lane. The dry half keeps
				# its original code even while the trailer is passing.
				var p := a.origin
				var q := b.origin
				var r := p+a.basis.x*5
				var t := q+b.basis.x*5
				_scan(scan,PackedVector3Array([p-x,p,q,p-x,q,q-z]),code,slot)
				_scan(scan,PackedVector3Array([r,p+x,q+z,r,q+z,t]),code,slot)
				var mark := scan.refined.strips.size()
				_scan(scan,PackedVector3Array([p,r,t,p,t,q]),code,slot)
				for i in range(mark,scan.refined.strips.size(),Grid.STRIDE):
					slurry.append(i+5)
			else:
				_scan(scan,face,code,slot)
			if deck:
				for i in range(first,scan.refined.strips.size(),Grid.STRIDE):
					bridge.append(i)
			for side: int in [-1,1]:
				var edge := rail_span(j,side,branch)
				if edge.is_empty():
					continue
				# Use the actual, clipped wall. Extending an uncut ribbon
				# through the castle fork would block the shortcut.
				if guided:
					guides.append_array(edge)
				var p := edge[0]
				var q := edge[1]
				# At the two open ends the car can overlap the edge with
				# only one axle supported. Continue the rail by a half
				# body so the Classic footprint still has two crossings.
				if not branch and s[j]==LANDINGS[-1]:
					p += a.basis.z*2.8
				if not branch and s[j+1]==RAMPS[-1]:
					q -= b.basis.z*2.8
				var rise := Vector3.UP*(4.2 if guided else 1.4)
				if deck:
					rise.y += (4152-4136)*MAP_SCALE*Y*tan(bridge_angle(5))
				# Signed one-based wall number. The sign selects the side
				# facing away from the driving lane, even on a left fork.
				if rail_reach(p)==0 or rail_reach(q)==0:
					splitters.append(side*(1+bars.size()/6))
				bars.append_array([p,q,p+rise,q,q+rise,p+rise])
				# The full tyre footprint sees the rail before the shorter
				# suspension probes do. Only the guardrail itself is solid.
				var u := p+a.basis.x*side*rail_reach(p)
				var v := q+b.basis.x*side*rail_reach(q)
				_scan(scan,PackedVector3Array([p,q,v,p,v,u]),80,slot)
	var empty := Grid.new()
	empty.offsets.resize(Grid.CELLS+1)
	scan._index(empty,PackedInt32Array())
	level.surface_grid = scan.refined
	level.set_meta("bridge_strips",bridge)
	level.set_meta("slurry_strips",slurry)
	level.set_meta("hinge",frame(4136).origin)
	for code in surfaces:
		var body := Circuit.collision(level,"Tarmac",surfaces[code],1,true)
		body.set_meta("surface_code",code)
		body.set_meta("sectors",sections[code])
		level.road.append_array(surfaces[code])
		level.sectors.append_array(sections[code])
		for i in sections[code].size():
			level.surfaces.append(code)
	var wall := Circuit.collision(level,"Bande",bars,4)
	wall.set_meta("splitter_edges",splitters)
	# Only the valley jump spans a real gap. Join its sides without
	# adding a floor, so a car still has to clear the chasm.
	for side: int in [-1,1]:
		guides.append(_edge(_stations[0].bsearch(RAMPS[-1]),side,0))
		guides.append(_edge(_stations[0].bsearch(LANDINGS[-1]),side,0))
	wall.set_meta("flight_edges",guides)
	level.guardrails.ramp_guides(guides)
	level.guardrails.configure(bars)
	register_splitters(level.guardrails,bars,splitters,false)

# A car can straddle the nose of a divider with a tyre on either arm.
# Clip those walls against the full footprint even when none of the
# four corner probes reports a barrier. The walls are already indexed.
static func register_splitters(rails, bars: PackedVector3Array, splitters: PackedInt32Array, mirrored: bool) -> void:
	for index in splitters:
		var i := (absi(index)-1)*6
		var p := bars[i]
		var q := bars[i+1]
		var side := signi(index)*(-1 if mirrored else 1)
		rails.add(p,q,rails.outward.size(),true)
		rails.repairs.append_array([p,q])
		rails.outward.append((q-p).cross(Vector3.UP).normalized()*side)

static func _scan(scan: Scanner, vertices: PackedVector3Array, code: int, slot: int) -> void:
	for i in [0,3]:
		var a := vertices[i]
		var b := vertices[i+1]
		var c := vertices[i+2]
		if a==b or b==c or c==a:
			continue
		for half in Scanner._triangle(a,b,c,Scanner.UNIT,true):
			half[5] = code
			half[6] = roundi((a.y+b.y+c.y)/(3*Grid.Y))
			scan._insert(half,slot)

func _navigation(level) -> Array[PackedFloat32Array]:
	# The Classic driver identifies a launch by a long gate pair ending
	# at Landing. Keep each pair at least 24 m apart in physical space.
	var main := PackedFloat32Array()
	for plan in range(0,LENGTH+EXTRA,GATE_STEP):
		var d := station(plan)
		var supported := true
		for i in RAMPS.size():
			if d>RAMPS[i]-RUN_UP and d<LANDINGS[i]:
				supported = false
		if supported:
			main.append(d)
			if plan>=STRETCH_FROM and plan<STRETCH_TO:
				main.append(station(plan+4))
	for i in RAMPS.size():
		var lip := frame(RAMPS[i])
		var landing := frame(LANDINGS[i])
		level.lips.append(lip.origin)
		level.landings.append(landing.origin)
		level.directions.append(landing.basis.get_euler().y)
		for d in [RAMPS[i]-RUN_UP,LANDINGS[i]]:
			if not main.has(d):
				main.append(d)
	# All bus axles must enter the final two timing sectors in sequence,
	# even at full boost. Keep the final 12 m clear, with the padded
	# sight gate less than 24 m from the previous target after rounding.
	main[main.find(float(LENGTH-64))] = LENGTH-62
	main.erase(float(LENGTH-24))
	main.erase(float(LENGTH-8))
	main.sort()
	var result: Array[PackedFloat32Array] = [main]
	for i in range(1,main.size(),2):
		var zone := _speed_limit(main[i])
		if zone:
			level.speed_zones.append_array([i+1,zone])
	main.append(LENGTH)
	for i in main.size()-1:
		_gate(level,0,main[i],main[i+1],(i+1)%(main.size()-1))
		level.route.append(frame(main[i]).origin)
	for branch in range(1,lengths.size()):
		var fork: Array = FORKS[branch-1]
		var first := main.find(fork[0])
		var end := main.find(fork[1])
		# Use shorter timing sectors instead of padding the faster arm.
		# Standing.score compares the absolute signed slot on the two
		# roads, including the instant a rival exits the shortcut.
		var count := end-first
		var offset: int = level.side_route.size()
		for j in range(first-2,first+1):
			level.gate_splits[j] = 1 if fork[2]<0 else 2
		# Decide before the divided gates enter the sight line. Leave
		# the two narrowest approaches to the player.
		var weight: int = [32,0,38,0,40,30][branch-1]
		if weight:
			level.decisions.append_array([first-9,weight,1,end+3,0,1])
		level.forks.append_array([first,end,offset,count-1])
		var gates := PackedFloat32Array([0])
		for i in range(1,count+1):
			gates.append(lengths[branch]*i/count)
			if branch==SERVICES and (first+i)%2==0:
				# Signed slots keep the limits on the slip road. Ease
				# into the split, accelerate past the pumps, then set
				# up for the curve around the lorry park and the merge.
				var limit := 150 if i<8 or gates[i]>305 else (162 if gates[i]>168 else 0)
				if limit:
					level.speed_zones.append_array([-(first+i),limit])
		for j in range(1,count):
			var next: int = end if j==count-1 else level.route.size()+offset+j
			level.side_route.append(frame(gates[j],branch).origin)
			_gate(level,branch,gates[j],gates[j+1],next)
		result.append(gates)
	# At 6 m per gate, aiming one gate ahead can alternate between
	# opposite shoulders every command. Keep at least two in view.
	level.lookahead = PackedInt32Array([2,3,4,5,7,10])
	# Model-specific willingness to take a shortcut and use the turbo.
	for risk: float in [0.62,0.89,0.52,0.84,0.66,0.38,0.54,0.72,0.48,0.8,0.95]:
		level.preferences.append(risk)
		level.driving_profiles.append_array([0.9,0.8,0.4,0.6,risk,0.5,5,0.6,0.6])
	return result

# Only lift off before a tight turn or a landing with a short exit.
# Other sections use the driver's view through the road gates.
static func _speed_limit(d: float) -> int:
	if d>=864 and d<880:
		var plan := plan_station(d)
		if plan>=2230 and plan<2420 or plan>=2510 and plan<2820:
			return 146
		return 0
	for zone: Array in [
		[490,565,141],[854,910,144],[1120,1192,117],[1356,1416,140],
		[1610,1688,128],[1904,1952,160],[2144,2208,140],[2512,2576,164],
		[2776,2856,160],[3064,3112,145],[3488,3560,129],
		[3592,3656,118],[3712,3776,118],[3840,3904,118],[3960,4024,118],
		[4176,4256,120],[4272,4352,113],[4616,4760,128],[4816,4864,156],
		[5080,5160,137],[5264,5312,135],[5504,5568,162],
		[5944,6008,116],[6512,6656,105],
		[6656,6712,98],[6728,6888,102],[6912,7024,100],[7064,7136,109],
		[7136,RAMP+8,86]
	]:
		if d>=zone[0] and d<zone[1]:
			return zone[2]
	return 0

func _gate(level, branch: int, start: float, end: float, next: int) -> void:
	var pose := frame(start,branch)
	var edge := pose.basis.x*(width(start,branch)*GATE_SCALE-GATE_INSET)
	edge.y = MATERIALS[material(start,branch)]
	level.gate_edges.append(edge)
	level.gate_splits.append(0)
	level.gate_mid_heights.append(roundi(pose.origin.y*3/Grid.Y))
	var d := (start+end)*0.5
	if not branch and gap(d):
		d = start+2
	var reset := frame(d,branch)
	level.centers.append(reset.origin)
	level.recovery_angles.append(reset.basis.get_euler().y)
	level.recovery_ids.append(next)
	level.camera_codes.append(0)
	level.points.append(pose.origin)
	level.angles.append(pose.basis.get_euler().y)

# Update only the drawbridge's two contact representations. The road
# scanner always reads the original X axis, even in a mirrored race.
static func update_bridge(level, clock: float) -> void:
	if not level.surface_grid or not level.has_meta("bridge_strips"):
		return
	var wet := preload("farm_drive.gd").wet(clock)
	if level.get_meta("last_slurry",false)!=wet:
		level.set_meta("last_slurry",wet)
		for index: int in level.get_meta("slurry_strips"):
			level.surface_grid.strips[index] = MATERIALS.slurry if wet else MATERIALS.asphalt
	var angle := bridge_angle(clock)
	if level.get_meta("last_bridge_angle",-1.0)==angle:
		return
	level.set_meta("last_bridge_angle",angle)
	var hinge: Vector3 = level.get_meta("hinge")
	var slope := tan(angle)
	for i: int in level.get_meta("bridge_strips"):
		var x: float = (level.surface_grid.strips[i+7]-Grid.ORIGIN)*Grid.XZ
		level.surface_grid.strips[i+8] = roundi((hinge.y+(x-hinge.x)*slope*Y)/Grid.Y)
		level.surface_grid.strips[i+10] = roundi(slope*level.surface_grid.strips[i+12])
	var deck := level.get_node_or_null("Surface_13") as StaticBody3D
	if deck:
		var tilt := atan(slope*Y)
		if level.reflected:
			hinge.x *= -1
			tilt *= -1
		var basis := Basis(Vector3.BACK,tilt).scaled_local(Vector3(1/cos(tilt),1,1))
		deck.transform = Transform3D(basis,hinge-basis*hinge)
