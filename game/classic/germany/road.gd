extends RefCounted
## Build both road meshes from the same physical gates and fork tangents.
const M = preload("model.gd")
const Land = preload("land.gd")
const Parking = preload("parking.gd")
const Highway = preload("highway.gd")
const SURFACES := {
	"asphalt":[M.ASPHALT,"68676b"], "concrete":[M.ASPHALT,"a5a29b"],
	"cobbles":[M.SETTS,"afa693"], "wood":[M.BOARDS,"ad7548"],
	"gravel":[M.GRAVEL,"bc916a"], "wet_wood":[M.BOARDS,"786e61"], "damp_deck":[M.BOARDS,"71604e"],
	"sawdust":[M.STRAW,"dcaa64"], "mud":[M.GRAVEL,"70472b"],
	"grass":[M.PASTURE,"97ac49"]
}
const WHITE := Color("fff7de")
const RED := Color("de3324")
const CHROME := Color("cfd2cd")
const OAK := Color("99592e")
const RUBBER := Color("242126")
const TARMAC := Color("737479")
const SHOULDER := Color("595b61")
const LANE_DASH := 6.0
# Lateral positions and brightness of worn strips on one driving lane.
const TREAD := [Vector2(.16,.91),Vector2(.30,.81),Vector2(.50,.96),Vector2(.70,.81),Vector2(.84,.91),Vector2(1,1)]
# Classic shades the tyre bands in the shader. Keep the two vertices
# under each lane marking so it follows the grade even on sharp bends.
const CLASSIC_TREAD := [Vector2(1,.84)]
# Up to 18 m of roadway per panel. A tight bend gets shorter
# chords so the visible edge stays within half a metre of the tyre wall.
const CLASSIC_STEPS := 6
const CLASSIC_EDGE := .5
const CLASSIC_RISE := .045
var road := M.new()
var m := M.new()
var course
var landscape: Land
var motorway_distance := 0.0
var exit_x: float
var is_classic := false

func build(scene,layout,ground: Land,classic := false) -> Node3D:
	is_classic = classic
	landscape = ground
	course = layout
	motorway_distance = 0.0
	exit_x = course.frame(Highway.EXIT).origin.x
	var decks: Array[M] = []
	var verges: Array[M] = []
	for branch in layout.lengths.size():
		var stations: PackedFloat32Array = layout.stations(branch)
		var next := 0
		for i in stations.size()-1:
			if i<next:
				continue
			var d := stations[i]
			if layout.gap(d,branch) or (not branch and d>=4136 and d<4152):
				continue
			var steps := _classic_steps(stations,i) if is_classic and not branch else 1
			next = i+steps
			_span(branch,d,stations[next],i,steps)
			# Only split between complete spans. The two sides then share
			# exactly the same vertices, UV phase and boundary colours.
			if next%64==0 and not road.points.is_empty():
				decks.append(road)
				road = M.new()
			# Bound the kerbs and upright posts separately. The chase camera
			# normally sees only one or two of the strips.
			if next%32==0 and not m.points.is_empty():
				verges.append(m)
				m = M.new()
		if not road.points.is_empty():
			decks.append(road)
			road = M.new()
		if not m.points.is_empty():
			verges.append(m)
			m = M.new()
	_exit_island()
	_forecourt()
	_through_road(verges)
	# Keep the apron and the island at the root. Give the long ribbon
	# its own local bounds so Godot can reject hidden road sections.
	var parent := road.node(scene,"Terrain")
	for i in decks.size():
		var deck := decks[i].node(parent,"Deck_%02d" % i)
		# A road in the valley may also be visible from the summit.
		var box := deck.get_aabb()
		var scale_delta := 1.0/M.Y-1.0
		var low := box.position.y+minf(0,box.position.y-Highway.Course.SUMMIT*M.Y)*scale_delta
		var high := box.end.y+maxf(0,box.end.y)*scale_delta
		box.position.y = low
		box.size.y = high-low
		deck.custom_aabb = box.grow(1.0)
	for i in verges.size():
		verges[i].simplify(.24)
		var strip := verges[i].node(parent,"Roadside_%02d" % i)
		strip.custom_aabb = M.projected_bounds(strip.get_aabb(),16)
	return parent

# The service lanes and apron carry the exiting traffic. Their top
# lies exactly on both kerb lines, separate from the player's deck.
func _forecourt() -> void:
	road.tile = M.ASPHALT
	road.size = 9
	var asphalt := Color("747577")
	var west := Highway.FORECOURT.x
	var east := west+94
	road.quad(Vector3(west+2,0,51),Vector3(east,0,51),Vector3(east,0,67.75),Vector3(west+2,0,67.75),asphalt)
	road.quad(Vector3(west,0,76.25),Vector3(east,0,76.25),Vector3(east,0,116),Vector3(west,0,116),asphalt)
	var access := Highway.ACCESS_X
	var foot := Highway.ACCESS_END+6
	road.quad(Vector3(access-5,0,116),Vector3(access+5,0,116),Vector3(access+5,0,foot),Vector3(access-5,0,foot),asphalt)
	road.size = 3.2
	road.tile = M.PAINT
	road.transform = Transform3D.IDENTITY

# Grade the adjoining materials towards a common edge colour on the
# shared cross section. Each triangle has one texture and one depth.
func _surface_tint(d: float, base: Color) -> Color:
	const JOINS := [656,864,880,1440,1968,2040,2052,2136,4100,
			4136,4152,4656,5152,5312,5328,5464,5496,5520,5552,5944]
	for gate: int in JOINS:
		var reach := 6.0 if gate in [2040,2052,4136,4152,5312,5328] else 11.0
		if absf(d-gate)>=reach:
			continue
		var delta := Highway.Course.plan_station(d)-Highway.Course.plan_station(gate)
		if absf(delta)>=reach:
			continue
		var before := Color(SURFACES[course.material(gate-1)][1]) if gate!=656 else TARMAC
		var after := Color(SURFACES[course.material(gate)][1])
		return base.lerp(before.lerp(after,.5),1-smoothstep(0,reach,absf(delta)))
	return base

# Keep the joints shared with ramps, aprons and the slip roads. At a
# fork the clipped side deck extends inwards from the two junctions.
func _fixed_span(d: float) -> bool:
	if d<24 or d>=course.LENGTH-24 or (d>=288 and d<664) or (d>=Highway.RAMP and d<Highway.JOIN):
		return true
	if (d>=2220 and d<2308) or course.logging_access(d) or (d>=5788 and d<5816) or (d>=6500 and d<6532):
		return true
	for fork: Array in course.FORKS:
		if d>=fork[0]-12 and d<fork[0]+48 or d>=fork[1]-48 and d<fork[1]+12:
			return true
	for j in course.RAMPS.size():
		if d>=course.RAMPS[j]-course.RUN_UP and d<course.LANDINGS[j]+8:
			return true
	for bay: Vector3i in Parking.BAYS.values():
		if d>=bay.x and d<bay.y:
			return true
	return false

# Select the longest chord that fits both edges. End at the first
# protected station instead of subdividing the whole preceding bend.
func _classic_steps(stations: PackedFloat32Array,i: int) -> int:
	var d := stations[i]
	# All 32-station mesh boundaries must match Eigen for culling.
	var count := mini(CLASSIC_STEPS,mini(32-i%32,stations.size()-1-i))
	var bridge := Land.bridge(d)
	if bridge:
		count = mini(count,3-i%3) # Every pier remains on a cross section.
	var divided := d<Highway.LAST or d>=Highway.JOIN
	var kind: String = course.material(d)
	for j in range(i,i+count):
		var s := stations[j]
		# Keep the ends of painted stripes, retaining walls and pavements.
		if _fixed_span(s) or Land.bridge(s)!=bridge or course.material(s)!=kind or (j>i and int(s) in [
				668,688,724,836,848,2184,2480,2500,3580,3640,3704,3760,3832,
				3892,3912,4044,4092,4268,4556,4748,4816,5348,5364,5888,6184,
				course.HAMLET_START,course.HAMLET_END,course.LOOP]):
			count = j-i
			break
	for length in range(count,1,-1):
		if _fits_edges(i,length,divided):
			return length
	return 1

func _fits_edges(i: int,length: int,divided: bool) -> bool:
	for side: int in [-1,1]:
		var first: PackedVector3Array = course.rail_span(i,side)
		var last: PackedVector3Array = course.rail_span(i+length-1,side)
		# The motorway shares its median with the opposing carriageway.
		# One panel can show at most one dash and the gap beside it.
		if first.is_empty() or last.is_empty() or (divided and first[0].distance_to(last[1])>12.01):
			return false
		var limit := .22 if divided else CLASSIC_EDGE
		for j in range(1,length):
			var span: PackedVector3Array = course.rail_span(i+j,side)
			if span.is_empty():
				return false
			var delta := span[0]-Geometry3D.get_closest_point_to_segment(span[0],first[0],last[1])
			if absf(delta.y)>CLASSIC_RISE*M.Y or delta.length_squared()>limit*limit:
				return false
	return true

func _span(branch: int,d: float,end: float,i: int,steps: int) -> void:
	var a: Transform3D = course.frame(d,branch)
	var b: Transform3D = course.frame(end,branch)
	var w: float = course.width(d,branch)*0.5
	var v: float = course.width(end,branch)*0.5
	var kind: String = course.material(d,branch)
	# The splash zone at the waterfall retains its slippery grip code.
	var logging := not branch and Highway.Course.logging_access(d)
	if logging or not branch and (d>=3380 and d<3428 or d>=3320 and d<3332):
		kind = "asphalt"
	var surface: Array = SURFACES[kind]
	var la := a.origin-a.basis.x*w
	var lb := b.origin-b.basis.x*v
	var ra := a.origin+a.basis.x*w
	var rb := b.origin+b.basis.x*v
	if branch:
		la = course.merge_corner(la,d,branch)
		lb = course.merge_corner(lb,end,branch)
		ra = course.merge_corner(ra,d,branch)
		rb = course.merge_corner(rb,end,branch)
	var scale := 3.2 if kind in ["cobbles","wood","wet_wood","damp_deck"] else 5.2
	var color := Color(surface[1])
	var first_vertex := road.points.size()
	var services := branch==Highway.Course.SERVICES
	var bridge := not branch and Land.bridge(d)
	var motorway := not branch and (d<656 or d>=Highway.JOIN)
	var divided := not branch and (d<Highway.LAST or d>=Highway.JOIN)
	var rural := not branch and (d>=864 and d<880 or d>=2184 and d<4100 or d>=4656 and d<5152 or d>=5944 and not motorway)
	if branch and minf(d,course.lengths[branch]-end)<40 and _mouth(
			branch,d,end,la,ra,rb,lb,color,surface[0],scale):
		pass
	elif branch==4 and end>24 and d<42:
		_stairs(la,ra,rb,lb,color)
	elif kind in ["grass","mud"]:
		_pasture(la,ra,rb,lb,d,end,kind=="mud")
	elif divided:
		if d==Highway.JOIN:
			motorway_distance = Highway.FIRST*course.MAP_SCALE
		motorway_distance += _carriageway(a,b,motorway_distance,d,end)
	elif services:
		_asphalt(la,ra,rb,lb,d,end,TARMAC,2)
		if d>30 and end<course.lengths[branch]-29 and i%3==0:
			_line(a.origin,b.origin,a,b,.16,WHITE)
	elif not branch and d>=Highway.RAMP:
		# The boundaries are independent of the racing line. Keep the
		# carriageway continuous underneath the entire gore.
		ra += a.basis.x*Highway.Course.entry_margin(d)
		rb += b.basis.x*Highway.Course.entry_margin(end)
		_merge_surface(la,ra,rb,lb,TARMAC.darkened(.10))
		_line(_entry_edge(d),_entry_edge(end),a,b,.23,WHITE)
	elif motorway or kind=="asphalt" and rural:
		color = Color("737375") if rural and d<Highway.Course.LOOP+58 else TARMAC
		_asphalt(la,ra,rb,lb,Highway.Course.plan_station(d),Highway.Course.plan_station(end),color,2)
	else:
		road.panel(la,ra,rb,lb,color,surface[0],Vector2(w+v,end-d)/scale,Vector2(0,fposmod(d/scale,1.0)))
	# Keep rain, run-off and compacted snow in the road triangles.
	if not branch and d>=3000 and d<4940 and kind in ["cobbles","asphalt"]:
		for j in range(first_vertex,road.tags.size()):
			if road.tags[j].y==surface[0]:
				if logging:
					var local := landscape.logging_frame*road.points[j]
					road.uv[j] = Vector2(local.x,local.z)
					road.tags[j].y = 28
				else:
					road.tags[j].y = 25 if kind=="cobbles" else 24
	if not branch and d>=Highway.LAST and d<Highway.RAMP and not motorway:
		var start_tint := _surface_tint(d,color)
		var end_tint := _surface_tint(end,color)
		if start_tint!=color or end_tint!=color:
			for j in range(first_vertex,road.points.size(),4):
				for k in 4:
					var f := start_tint if k<2 else end_tint
					road.ink[j+k] *= f/color
	# Masonry beneath the castle shortcut spans the edge of the castle moat.
	if branch==4 and d>=course.lengths[4]*.53 and d<course.lengths[4]*.86:
		var base := Vector3.DOWN*18*M.Y
		m.panel(la,lb,lb+base,la+base,Color("968475"),M.STONE,Vector2(1,4))
		m.panel(ra,rb,rb+base,ra+base,Color("968475"),M.STONE,Vector2(1,4))
	if not branch and (d>=Highway.LAST and d<584 or d>=668 and d<688):
		_work_deck(la,lb,d,end)
	if rural and kind=="asphalt" and d<Highway.Course.LOOP and not logging:
		var solid := d>=3480 and d<4100 or d>=4748 and d<4816
		if solid or steps==1 and i%3==0:
			_line(a.origin,b.origin,a,b,.17,WHITE)
		elif steps>1:
			# Preserve the old dash spacing on the new straight chord.
			for j in steps:
				if (i+j)%3==0:
					var p := a.origin.lerp(b.origin,float(j)/steps)
					var q := a.origin.lerp(b.origin,float(j+1)/steps)
					_line(p,q,a,b,.17,WHITE)
	if not branch and d>=436 and d<836:
		for side: int in [-1,1]:
			if side<0 and d>=780 and d<796:
				continue
			var left := side<0 and d<552
			var start := 1.34+6.6*smoothstep(436,512,d)*(1-smoothstep(512,552,d)) if left else 1.34
			var finish := 1.34+6.6*smoothstep(436,512,end)*(1-smoothstep(512,552,end)) if left else 1.34
			_line(a.origin+a.basis.x*(w-start)*side,b.origin+b.basis.x*(v-finish)*side,a,b,.22,Color("ffbf16"))
		if d>=448 and d<532 and i%2==0:
			# Yellow diagonal hatching follows the narrowing left shoulder.
			var border := 1.34+6.6*smoothstep(436,512,d)*(1-smoothstep(512,552,d))
			var p := la+a.basis.x*1.35
			var q := lb+b.basis.x*(border-.55)
			_line(p,q,a,b,.56,Color("f7c134"))
		if d>=600 and d<724:
			_mud(la,ra,lb,rb,d,end)
	if not branch and d==0:
		for j in 28:
			for z in 2:
				var p := a*Vector3((j-13.5)*0.69,0.02,z*0.68)
				m.box(p,Vector3(0.69,0.015,0.68),WHITE if (j+z)%2 else Color("26272a"),a.basis)
	if not branch and (d>0 and d<24 or d>=Highway.Course.LENGTH-24) and i%2==0:
		for side: int in [-1,1]:
			var p := a*Vector3(side*3.4,0.02,0)
			m.box(p,Vector3(3.2,0.015,0.15),WHITE,a.basis)
			m.box(p+a.basis.x*side*1.52+a.basis.z*.75,Vector3(0.15,0.015,1.5),WHITE,a.basis)
	for side: int in [-1,1]:
		var span: PackedVector3Array = course.rail_span(i,side,branch)
		if span.is_empty():
			continue
		var x := span[0]
		var far_edge: Vector3 = span[1] if steps==1 else course.rail_span(i+steps-1,side,branch)[1]
		var z := far_edge
		if branch:
			x = course.merge_corner(x,d,branch)
			z = course.merge_corner(z,end,branch)
		# Like the farm access, retain the race boundary but leave the
		# crossing free of kerbs, rails and upright markers.
		if logging:
			var apron := a.basis.x*side*1.6-Vector3.UP*.14*M.Y
			m.panel(x,x+apron,z+apron,z,Color("805739"),M.GRAVEL,Vector2(.33,.6))
			continue
		# The on-ramp and parking apron meet flush with the road.
		if not branch and side<0 and d>=Highway.RAMP and d<Highway.JOIN:
			continue
		if not branch and d>=Highway.Course.HAMLET_START and d<Highway.Course.HAMLET_END:
			# The village pavement meets the carriageway directly.
			_line(x-a.basis.x*side*.17,z-b.basis.x*side*.17,a,b,.15,WHITE)
			continue
		if not branch and side==1 and d>=6500 and d<6532:
			# A raised platform instead of a guardrail across the bus doors.
			var up := Vector3.UP*.17*M.Y
			var edge := a.basis.x*2.85
			var next := b.basis.x*2.85
			m.panel(x+up,x+edge+up,z+next+up,z+up,Color("bab6ad"),M.SETTS,Vector2(.86,1))
			m.quad(x,x+up,z+up,z,WHITE)
			m.quad(x+edge+up,x+edge-Vector3.UP*2,z+next-Vector3.UP*2,z+next+up,Color("897464"))
			_line(x-a.basis.x*.23,z-b.basis.x*.23,a,b,.16,WHITE)
			continue
		if not branch and Parking.access(m,course,int(d),side,x,z):
			_line(x-a.basis.x*side*.2,z-b.basis.x*side*.2,a,b,.16,WHITE)
			continue
		if not branch and side==1 and d>=2220 and d<2308:
			# The farm lane shares this seam with the road.
			m.panel(x,a*Vector3(6.26,-.04,0),b*Vector3(6.26,-.04,0),z,Color("9b9079"),M.GRAVEL,Vector2(.09,1))
			continue
		if not branch and d>=5792 and d<5816:
			m.panel(x,a*Vector3(side*6.5,.04*M.Y,0),b*Vector3(side*6.5,.04*M.Y,0),z,Color("858481"),M.ASPHALT,Vector2(.17,1))
			continue
		if services and x.x>=Highway.FORECOURT.x and x.x<Highway.FORECOURT.x+94:
			_line(x-a.basis.x*side*.28,x.lerp(z,.52)-b.basis.x*side*.28,a,b,.26,WHITE)
			continue
		var first := a.basis.x*side
		var last := b.basis.x*side
		var urban := kind=="cobbles"
		var curb := not urban and not motorway and (d>=540 and d<848 or d>=3580 and d<4100)
		var edge := WHITE if not urban else Color("c4bca7")
		var rail := Color("796357") if urban else CHROME
		var timber := kind in ["wood","gravel","wet_wood","damp_deck","mud"] or d>=2950 and d<3376 or branch!=0 and not services
		if timber:
			rail = OAK
		if not branch and side<0 and d>=Highway.Course.LOOP and d<Highway.RAMP:
			# One-way loop ramp. Carry the left edge in from the verge
			# before the tight turn, leaving a paved inner margin.
			_line(_loop_edge(d),_loop_edge(end),a,b,.23,WHITE)
		elif not motorway and d<Highway.RAMP and kind not in ["grass","mud"]:
			var start := x-first*.23
			var finish := z-last*.23
			if curb and steps>1:
				# Alternate red and white on the chord, even when every
				# visible section joins an even number of tyre intervals.
				for j in steps:
					var t := float(j)/steps
					var u := float(j+1)/steps
					_line(start.lerp(finish,t),start.lerp(finish,u),
						a.interpolate_with(b,t),a.interpolate_with(b,u),.31,RED if (i+j)%2==0 else edge)
			else:
				_line(start,finish,a,b,.31,RED if curb and i%2==0 else edge)
		var shoulder := rural and not bridge and kind=="asphalt"
		var walk := (1.42 if urban else (.93 if shoulder else .5)) if not bridge else 0.23
		var up := Vector3.UP*M.Y
		var base := up*0.23
		var height := 1.15 if bridge else (0.32 if urban else 0.85)
		var lip := base if urban else 0.01*up
		# Taper the kerb where the two roads meet, just like the
		# collision strips. A full-width slab there crosses the other arm.
		var approach := not branch and (d>=5888 and d<5928 or d>=6012 and d<6184)
		var walk_a := .23 if approach and d==6012 else walk
		var walk_b := .23 if approach and end==5928 else walk
		var p := x+first*minf(walk_a,course.rail_reach(span[0]))
		var q := z+last*minf(walk_b,course.rail_reach(far_edge))
		if shoulder:
			m.panel(x+lip,p+lip,q+lip,z+lip,Color("9d998b"),M.GRAVEL,Vector2(.36,1))
			var bank := Color("958d6d")
			m.ink[-3] = bank
			m.ink[-2] = bank
		else:
			m.panel(x+lip,p+lip,q+lip,z+lip,Color("bbb09c") if urban else Color("928267"),M.SETTS,Vector2(walk/4,1))
		m.quad(x,x+lip,z+lip,z,Color("84634b"))
		var drop := up*(1.55 if bridge else 4.7)
		if approach:
			_retaining_wall(p+lip,q+lip)
		else:
			m.panel(p+lip,q+lip,q-drop,p-drop,Color("897464"),M.STONE,Vector2(1,1))
		if divided or services:
			_guardrail(x,z,first,last,a.basis)
			if _marker(d,i,side):
				_post(x+first*.54,a.basis,side)
		elif height>0.4 and not (branch==0 and (d>=2480 and d<2500 or d>=5348 and d<5364)):
			var lo := up*(height-0.36)
			var hi := up*height
			if is_classic:
				_classic_rail(x,z,first,last,lo,hi,rail)
			else:
				m.quad(x+lo,z+lo,z+hi,x+hi,rail.darkened(.22))
				m.quad(x+hi,z+hi,z+hi+last*.22,x+hi+first*.22,rail)
				m.quad(x+hi+first*.22,z+hi+last*.22,z+lo+last*.22,x+lo+first*.22,rail.darkened(.24))
				m.box(x+hi*.5+first*.11,Vector3(.17,hi.y,.20),rail.darkened(.35),a.basis)
			if (motorway or shoulder) and _marker(d,i,side):
				_post(x+first*(.65 if shoulder else .54),a.basis,side)
			elif not is_classic and not (motorway or shoulder) and i%3==0:
				m.box(x+hi+first*.1,Vector3(.22,.075,.29),RED if side>0 else WHITE,a.basis)
		if bridge and i%3==0 and not (d>609 and d<645 or d>=5928 or d>4920 and d<5016):
			# Seat the pier below the lowest terrain sample around its foot.
			var top := x-first*1.03-up*1.36
			var foot := landscape.ground(top)
			for k in 8:
				foot = minf(foot,landscape.ground(top+Vector3.RIGHT.rotated(Vector3.UP,k*PI*.25)*1.24))
			var depth := top.y-foot+1.3*M.Y
			if depth>0:
				var shaft := top-Vector3.UP*depth*.5
				var foot_center := top-Vector3.UP*(depth-.6*M.Y)
				if is_classic:
					m.box(shaft,Vector3(1.48,depth,1.48),Color("99958d"),a.basis)
				else:
					m.cylinder(shaft,.83,depth,Color("99958d"),12)
				m.box(top,Vector3(2.28,.6*M.Y,1.98),Color("aaa69e"),a.basis)
				if is_classic:
					m.box(foot_center,Vector3(2.2,1.4*M.Y,2.2),Color("777570"),a.basis)
				else:
					m.cylinder(foot_center,1.24,1.4*M.Y,Color("777570"),12)
	if not branch and (d==5928 or d==6012):
		# A solid transverse abutment closes the void behind the slab.
		for k in 6:
			var start := (w+.23)*(k/3.0-1)
			var stop := (w+.23)*((k+1)/3.0-1)
			_retaining_wall(a*Vector3(start,-1.53*M.Y,0),a*Vector3(stop,-1.53*M.Y,0))
	if bridge:
		var fall := Vector3.DOWN*1.55*M.Y
		m.quad(la+fall,ra+fall,rb+fall,lb+fall,Color("574643"))

func _retaining_wall(p: Vector3,q: Vector3) -> void:
	# Two neighbouring stations share the upper seam. Extend the lower
	# course through the lowest point on the sloping bank between them.
	var foot := minf(p.y,q.y)-1.5*M.Y
	for i in 9:
		foot = minf(foot,landscape.ground(p.lerp(q,i/8.0))-1.25*M.Y)
	var left := Vector3(p.x,foot,p.z)
	var right := Vector3(q.x,foot,q.z)
	var span := p.distance_to(q)/3.2
	var origin := floorf(foot/M.Y/3.2)
	var bottom := foot/M.Y/3.2-origin
	m._face(p,q,right,left,Color("938879"),M.STONE,
			Vector2(0,p.y/M.Y/3.2-origin),Vector2(span,q.y/M.Y/3.2-origin),
			Vector2(span,bottom),Vector2(0,bottom))

# The two physical tyre strips overlap at a merge. The visible side
# road stops at the main edge instead, including the corners on bends.
func _mouth(branch: int,d: float,end: float,a: Vector3,b: Vector3,c: Vector3,e: Vector3,
		colour: Color,tile: int,scale: float) -> bool:
	var gate: int = course.FORKS[branch-1][int(d>course.lengths[branch]*.5)]
	var boundary := PackedVector3Array()
	var mask := PackedVector2Array()
	var stations: PackedFloat32Array = course.stations()
	var first := stations.bsearch(gate)
	for side: int in [-1,1]:
		for i in range(-15,16):
			var t := stations[first+i*side]
			var section: Transform3D = course.frame(t)
			var extra := Highway.Course.exit_margin(t) if side>0 else 0.0
			var p: Vector3 = section.origin+section.basis.x*(course.width(t)*.5*side+extra)
			boundary.append(p)
			mask.append(Vector2(p.x,p.z))
	var panel := PackedVector2Array()
	for p: Vector3 in [a,b,c,e]:
		panel.append(Vector2(p.x,p.z))
	if Geometry2D.intersect_polygons(panel,mask).is_empty():
		return false
	# Clip the tread strips separately to retain tyre shading and the
	# same grain scale as the unclipped asphalt behind the splitter.
	var source := M.new()
	var join := colour
	if branch==Highway.Course.SERVICES:
		var parent := road
		road = source
		_asphalt(a,b,c,e,d,end,TARMAC,2)
		road = parent
		join = TARMAC.darkened(.07) if gate==Highway.EXIT else Color(SURFACES[course.material(gate)][1])
	else:
		source.panel(a,b,c,e,colour,tile,Vector2(a.distance_to(b),end-d)/scale,Vector2(0,fposmod(d/scale,1.0)))
	road.tile = tile
	for start in range(0,source.points.size(),4):
		_clip_strip(source,start,mask,boundary,join)
	road.tile = M.PAINT
	return true

func _clip_strip(source: M,start: int,mask: PackedVector2Array,boundary: PackedVector3Array,join: Color) -> void:
	var panel := PackedVector2Array()
	for i in range(start,start+4):
		var p := source.points[i]
		panel.append(Vector2(p.x,p.z))
	var along := (panel[2]+panel[3]-panel[0]-panel[1])*.5
	for polygon in Geometry2D.clip_polygons(panel,mask):
		var corners := PackedVector3Array()
		var uv := PackedVector2Array()
		var tints := PackedColorArray()
		for q: Vector2 in polygon:
			var t := clampf((q-panel[0]).dot(along)/along.length_squared(),0,1)
			var left := source.points[start].lerp(source.points[start+3],t)
			var right := source.points[start+1].lerp(source.points[start+2],t)
			var axis := Vector2(right.x-left.x,right.z-left.z)
			var u := clampf((q-Vector2(left.x,left.z)).dot(axis)/axis.length_squared(),0,1)
			var p := Vector3(q.x,lerpf(left.y,right.y,u),q.y)
			var distance := INF
			for i in mask.size():
				var j := (i+1)%mask.size()
				var tip := Geometry2D.get_closest_point_to_segment(q,mask[i],mask[j])
				distance = minf(distance,q.distance_to(tip))
				if distance<.002:
					p.y = lerpf(boundary[i].y,boundary[j].y,tip.distance_to(mask[i])/mask[i].distance_to(mask[j]))
					break
			corners.append(p)
			uv.append(source.uv[start]+(source.uv[start+2]-source.uv[start])*Vector2(u,t))
			var tint := source.ink[start].lerp(source.ink[start+1],u)
			tints.append(join.lerp(tint,smoothstep(0,4,distance)))
		var indices := Geometry2D.triangulate_polygon(polygon)
		for j in range(0,indices.size(),3):
			road.tri(corners[indices[j]],corners[indices[j+1]],corners[indices[j+2]],join)
			for k in 3:
				road.uv[-3+k] = uv[indices[j+k]]
				road.ink[-3+k] = tints[indices[j+k]]

# The dashed lines repeat every 18 metres even where the distance
# between two stations changes. The shoulder has no worn wheel tracks.
func _carriageway(a: Transform3D,b: Transform3D,phase: float,d: float,end := 0.0,opposing := false) -> float:
	var length := a.origin.distance_to(b.origin)
	var left := -Highway.RIGHT if opposing else Highway.LEFT
	var right := -Highway.LEFT if opposing else Highway.RIGHT
	var tint := Color("68696d") if opposing else TARMAC
	var la := a.origin+a.basis.x*left
	var lb := b.origin+b.basis.x*left
	var ra := a.origin+a.basis.x*right
	var rb := b.origin+b.basis.x*right
	_asphalt(la,ra,rb,lb,phase,phase+length,tint,3)
	var uv := Vector2(0,fposmod(phase/15,1))
	road.panel(a.origin-a.basis.x*Highway.HALF,la,lb,b.origin-b.basis.x*Highway.HALF,
			SHOULDER,M.ASPHALT,Vector2((Highway.HALF+left)/6,length/15),uv)
	var entry := not opposing and d>=Highway.JOIN and a.origin.x<Highway.ENTRY_END
	var leaving := not opposing and d<Highway.EXIT and b.origin.x>exit_x-Highway.EXIT_LENGTH
	if entry or leaving:
		_slip_lane(a,b,ra,rb,d,end,entry)
	else:
		var fork := not opposing and d>=Highway.EXIT and d<380
		var outer := Highway.HALF+(Highway.Course.exit_margin(d) if fork else 0.0)
		var next := Highway.HALF+(Highway.Course.exit_margin(end) if fork else 0.0)
		road.panel(ra,a.origin+a.basis.x*outer,b.origin+b.basis.x*next,rb,
				TARMAC.darkened(.07) if fork else SHOULDER,M.ASPHALT,Vector2((outer-right)/6,length/15),uv)
		if opposing or d<436 or d>=Highway.JOIN:
			_line(ra,rb,a,b,.25,WHITE)
	_line(la,lb,a,b,.22,WHITE)
	var start := -fposmod(phase,3*LANE_DASH)
	if start<=-LANE_DASH:
		start += 3*LANE_DASH
	if start<length and (opposing or d<436 or d>=Highway.JOIN):
		var u := maxf(start/length,0)
		var v := minf((start+LANE_DASH)/length,1)
		for j: int in [1,2]:
			var p := la.lerp(ra,j/3.0)
			var q := lb.lerp(rb,j/3.0)
			_line(p.lerp(q,u),p.lerp(q,v),a,b,.19,WHITE)
	return length

# Draw the opposing lanes in short culling batches. The western
# continuation carries the motorway up to the entry ramp.
func _through_road(verges: Array[M]) -> void:
	# Keep the six lanes visible beyond the traffic turnaround.
	var path := Highway.deck(course,Highway.WEST_EDGE-108)
	var primary := road
	road = m
	var phase := 0.0
	for i in path.size()-1:
		var a := path[i]
		var b := path[i+1]
		var edge := a.basis.x*Highway.HALF
		var next := b.basis.x*Highway.HALF
		var length := _carriageway(a,b,phase,0,0,true)
		var median := a.origin+a.basis.x*Highway.MEDIAN
		var other := b.origin+b.basis.x*Highway.MEDIAN
		m.panel(a.origin+edge,median,other,b.origin+next,Color("818b52"),M.PASTURE,Vector2(.38,1.14))
		for side: int in [-1,1]:
			var p := a.origin+edge*side
			var q := b.origin+next*side
			_verge(p,q)
			_guardrail(p,q,a.basis.x*side,b.basis.x*side,a.basis)
			if side<0 and i%4==0:
				_post(p-a.basis.x*.39,a.basis,-1)
		if a.origin.x<Highway.WEST:
			var first := Transform3D(a.basis,median+edge)
			var last := Transform3D(b.basis,other+next)
			var station := Highway.JOIN+roundi((a.origin.x-Highway.WEST)/Highway.STEP)*Highway.Course.STEP
			var p := first.origin+edge
			var q := last.origin+next
			if station+course.STEP<Highway.RAMP:
				_carriageway(first,last,phase,0)
			else:
				if station>=Highway.RAMP:
					p = _approach_edge(station)
				q = _approach_edge(station+course.STEP)
				_merge_surface(median,p,q,other,TARMAC.darkened(.10))
				if station+course.STEP==Highway.RAMP:
					_hatch(p,path,i)
				_line(first.origin+a.basis.x*Highway.RIGHT,last.origin+b.basis.x*Highway.RIGHT,a,b,.25,WHITE)
				_line(median+a.basis.x*.9,other+b.basis.x*.9,a,b,.22,WHITE)
				# Carry the dashed lines across the merge. The ramp and
				# the approach are coplanar beyond the end of the rail.
				if posmod(station-Highway.Course.LENGTH,24)<8:
					for j: int in [1,2]:
						var x := Highway.LEFT+j*Highway.LANE_WIDTH
						_line(first.origin+a.basis.x*x,last.origin+b.basis.x*x,a,b,.19,WHITE)
			if station<Highway.RAMP:
				_verge(p,q)
				_guardrail(p,q,a.basis.x,b.basis.x,a.basis)
				if i%4==0:
					_post(p+a.basis.x*.44,a.basis,1)
		elif a.origin.x>407+Highway.Course.EAST_SHIFT and a.origin.x<531+Highway.Course.EAST_SHIFT:
			var down := Vector3.DOWN*.64
			m.quad(a.origin-edge+down,a.origin+edge+down,b.origin+next+down,b.origin-next+down,Color("584d4a"))
		phase += length
		if i%32==31 or i==path.size()-2:
			verges.append(m)
			m = M.new()
			road = m
	road = primary

# Keep the grain at a fixed scale as the wedge narrows to a point.
func _merge_surface(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
	road.panel(a,b,c,d,tint,M.ASPHALT,Vector2.ONE)
	for i in range(-4,0):
		var p := road.points[i]
		road.uv[i] = Vector2((p.z-Highway.LEFT)/5.83,(p.x-Highway.Course.START_X)/15)

# Both slip lanes use the hard shoulder plus a narrow extension of
# the road edge. Split at the actual taper limits between samples.
func _slip_lane(a: Transform3D,b: Transform3D,ra: Vector3,rb: Vector3,d: float,end: float,entry: bool) -> void:
	var start := a.origin.x
	var last := b.origin.x
	var taper := Highway.ENTRY_END-Highway.TAPER if entry else exit_x-Highway.EXIT_LENGTH
	var extra := Highway.Course.entry_margin(d) if entry else Highway.Course.exit_margin(d)
	var next_extra := Highway.Course.entry_margin(end) if entry else Highway.Course.exit_margin(end)
	var outer := a.origin+a.basis.x*(Highway.HALF+extra)
	var next_outer := b.origin+b.basis.x*(Highway.HALF+next_extra)
	var x := start
	for gate: float in [taper,taper+Highway.TAPER,last]:
		var y := minf(last,gate)
		if y<=x:
			continue
		var u := inverse_lerp(start,last,x)
		var v := inverse_lerp(start,last,y)
		var p := ra.lerp(rb,u)
		var q := ra.lerp(rb,v)
		var width := Highway.entry_width(x) if entry else Highway.LANE_WIDTH*clampf((x-taper)/Highway.TAPER,0,1)
		var next := Highway.entry_width(y) if entry else Highway.LANE_WIDTH*clampf((y-taper)/Highway.TAPER,0,1)
		var edge := p+a.basis.x*width
		var corner := q+b.basis.x*next
		if width>0 or next>0:
			_merge_surface(p,edge,corner,q,TARMAC.darkened(.07))
		_merge_surface(edge,outer.lerp(next_outer,u),outer.lerp(next_outer,v),corner,SHOULDER)
		_line(edge,corner,a,b,.23,WHITE)
		x = y
	# Broad intermittent marking. Keep the final few metres clear
	# where the two lines would converge into the same strip of paint.
	var mark := Highway.ENTRY_MARK
	var solid := Highway.WEST+Highway.SOLID if entry else taper+4
	var limit := Highway.ENTRY_END-4 if entry else exit_x
	var inset := Vector3.BACK*.15
	if entry and start<solid:
		_line(ra+inset,ra.lerp(rb,minf((solid-start)/(last-start),1))+inset,a,b,.30,WHITE)
	var offset := start-fposmod(start-solid-mark,2*mark)
	while offset<last:
		var low := maxf(offset,maxf(solid,start))
		var high := minf(minf(offset+mark,last),limit)
		if high>low:
			_line(ra.lerp(rb,inverse_lerp(start,last,low))+inset,
					ra.lerp(rb,inverse_lerp(start,last,high))+inset,a,b,.30,WHITE)
		offset += 2*mark

# Follow the clipped rails to the exact shoulders of the slip road.
# The main carriageway keeps its solid right edge past the splitter.
func _exit_island() -> void:
	var branch := Highway.Course.SERVICES
	var pose: Transform3D = course.frame(Highway.EXIT)
	var tip := pose.origin+pose.basis.x*Highway.RIGHT
	for side: int in [-1,1]:
		var stations: PackedFloat32Array = course.stations(branch)
		for i in stations.size()-1:
			var span: PackedVector3Array = course.rail_span(i,side,branch)
			if span.is_empty():
				continue
			var arm: Transform3D = course.frame(stations[i],branch)
			var endpoint := span[0]-arm.basis.x*side*.23
			if side>0:
				_line(tip+pose.basis.x*Highway.LANE_WIDTH,endpoint,pose,arm,.23,WHITE)
				break
			# Curve the inner edge away from the straight using the
			# tangent of the service road, then hatch only inside it.
			var bend := endpoint+arm.basis.z*9.0
			var previous := tip
			for j in range(1,11):
				var t := j*.1
				var corner := tip.lerp(bend,t).lerp(bend.lerp(endpoint,t),t)
				_line(previous,corner,pose,pose,.23,WHITE)
				previous = corner
				var width := (corner-tip).dot(pose.basis.x)
				if width>1.0:
					var p := corner-pose.basis.x*.28
					var q := corner-pose.basis.x*(width-.28)+pose.basis.z*1.65
					var half := (q-p).cross(Vector3.UP).normalized()*.22
					var up := Vector3.UP*.016
					road.quad(p-half+up,p+half+up,q+half+up,q-half+up,WHITE)
			break

func _entry_edge(d: int) -> Vector3:
	var pose: Transform3D = course.frame(d)
	var margin := Highway.Course.entry_margin(d)
	return pose.origin+pose.basis.x*(course.width(d)*.5+margin-lerpf(.23,.65,smoothstep(Highway.RAMP,Highway.JOIN,d)))

func _loop_edge(d: int) -> Vector3:
	var pose: Transform3D = course.frame(d)
	var w: float = course.width(d)*.5
	return pose.origin+pose.basis.x*lerpf(.23-w,w-7.5,smoothstep(Highway.Course.LOOP,Highway.Course.LOOP+56,d))

# Join the two solid edge lines at the start of the acceleration lane.
# All hatched strokes lie inside the tapered island on the same plane.
func _hatch(outer: Vector3,path: Array[Transform3D],first: int) -> void:
	var bend := _loop_edge(Highway.RAMP)
	var tip := Vector3(Highway.WEST,0,Highway.RIGHT)
	# Project onto the real lane boundary. On the curved approach the
	# lateral normal also moves the end of each stroke in world X.
	var radius := Highway.MEDIAN+Highway.HALF+Highway.RIGHT
	var edge := first
	var up := Vector3.UP*.016
	for segment in [[outer,bend],[bend,tip]]:
		var span: Vector3 = (segment[1]-segment[0]).cross(Vector3.UP).normalized()*.115
		var a: Vector3 = segment[0]+up
		var b: Vector3 = segment[1]+up
		m.quad(a-span,a+span,b+span,b-span,WHITE)
	for i in 9:
		var t := float(i+1)/11
		var x := lerpf(outer.x,tip.x,t)
		var a := outer.lerp(bend,inverse_lerp(outer.x,bend.x,x)) if x<bend.x else bend.lerp(tip,inverse_lerp(bend.x,tip.x,x))
		var end_x := x+minf(4,(tip.x-x)*.47)
		while edge+2<path.size() and (path[edge+1]*Vector3(radius,0,0)).x<end_x:
			edge += 1
		var p := path[edge]*Vector3(radius,0,0)
		var q := path[edge+1]*Vector3(radius,0,0)
		var b := p.lerp(q,inverse_lerp(p.x,q.x,end_x))
		var thick := (b-a).cross(Vector3.UP).normalized()*.22
		var trim := (b-a).normalized()*.21
		m.quad(a+trim-thick+up,a+trim+thick+up,b-trim+thick+up,b-trim-thick+up,WHITE)

# Use every corner of the ramp so no thin wedges of grass show through.
func _approach_edge(d: int) -> Vector3:
	var ramp: Transform3D = course.frame(d)
	return ramp.origin-ramp.basis.x*course.width(d)*.5

func _verge(p: Vector3,q: Vector3) -> void:
	var up := Vector3.UP*M.Y
	m.panel(p,q,q-up*1.42,p-up*1.42,Color("88847b"),M.STONE,Vector2(1,.4))

# Double-sided strips retain the continuous edge and a bright top visible
# from above. Flat supports also survive the distance filter for fittings.
func _classic_rail(p: Vector3,q: Vector3,first: Vector3,last: Vector3,low: Vector3,high: Vector3,tint: Color) -> void:
	m.quad(p+low,q+low,q+high,p+high,tint.darkened(.22))
	m.quad(p+high,q+high,q+high+last*.22,p+high+first*.22,tint)
	var count := maxi(1,ceili(p.distance_to(q)/5.0))
	for i in count:
		var t := float(i)/count
		var outer := first.lerp(last,t)
		var base := p.lerp(q,t)+outer*.11
		var half := (outer+outer.cross(Vector3.UP))*.10
		m.quad(base-half,base+half,base+half+high,base-half+high,tint.darkened(.35))

# Rolled steel profile, posts and darker groove below the upper flange.
func _guardrail(p: Vector3,q: Vector3,first: Vector3,last: Vector3,axes: Basis) -> void:
	var low := Vector3.UP*.43*M.Y
	var mid := Vector3.UP*.65*M.Y
	var high := Vector3.UP*.89*M.Y
	if is_classic:
		_classic_rail(p,q,first,last,low,high,CHROME)
		return
	m.quad(p+low,q+low,q+mid+last*.12,p+mid+first*.12,Color("9fa6a9"))
	m.quad(p+mid+first*.12,q+mid+last*.12,q+high,p+high,Color("767f86"))
	m.quad(p+high,q+high,q+high+last*.22,p+high+first*.22,CHROME)
	m.box(p+high*.5+first*.16,Vector3(.16,high.y,.17),Color("8c909b"),axes)
	if p.distance_to(q)>5:
		m.box((p+q+high)*.5+(first+last)*.08,Vector3(.16,high.y,.17),Color("8c909b"),axes)

# As the race curves off to the right, the vacant strip between the
# course and the median ends at the red and white road closure.
func _work_deck(a: Vector3,b: Vector3,d: float,end: float) -> void:
	var z := Highway.extension(Highway.EAST).x+Highway.MEDIAN
	var p := Vector3(a.x,Highway.extension(maxf(Highway.EAST,a.x)).y*M.Y,z)
	var q := Vector3(b.x,Highway.extension(maxf(Highway.EAST,b.x)).y*M.Y,z)
	road.panel(p,a,b,q,Color("716359") if d<648 else Color("795734"),
			M.ASPHALT if d<648 else M.GRAVEL,Vector2(p.distance_to(a)/4,(end-d)*.2))
	if d>=552 and d<656:
		var axes := Transform3D(Basis.looking_at(Vector3.RIGHT),Vector3.ZERO)
		_line(p+Vector3.BACK*.65,q+Vector3.BACK*.65,axes,axes,.25,WHITE)

# Two pairs of lorry tracks bend with the road. Sample their ragged
# edges at shared stations so the wet ruts continue across road panels.
func _mud(la: Vector3,ra: Vector3,lb: Vector3,rb: Vector3,d: float,end: float) -> void:
	for wheel in 4:
		var lane := wheel>>1
		var prev := PackedVector3Array()
		for i in 5:
			var f := i*.25
			var t := lerpf(d,end,f)
			var seed := t*1.419+wheel*5.47
			var weight := smoothstep(600,638,t)*(1-smoothstep(674,724,t))
			if lane:
				weight = .76*smoothstep(614,657,t)*(1-smoothstep(669,703,t))
			var x := .33+.34*lane+.061*sin(.085*t+.39*lane)+.09*(1 if wheel%2 else -1)
			var left := la.lerp(lb,f)+Vector3.UP*.027
			var across := ra.lerp(rb,f)-la.lerp(lb,f)
			var center := left+across*x
			var width := (.022+.005*sin(seed))*weight
			var fringe := (.024+.011*cos(seed*1.53)+.009*sin(seed*.72))*weight
			var next := PackedVector3Array([center-across*(width+fringe),center-across*width,
					center+across*width,center+across*(width+fringe*(1+.43*sin(seed*3)))])
			if i and (weight>0 or prev[1]!=prev[2]):
				for strip in 3:
					var color := Color("66402b") if strip==1 else Color("905e39")
					road.panel(prev[strip],prev[strip+1],next[strip+1],next[strip],
							color,M.GRAVEL,Vector2(.25,.36),Vector2(.25*strip,.36*i))
				if weight>.34 and sin(seed)>.12:
					var p := prev[1].lerp(next[1],.13)+Vector3.UP*.006
					var q := prev[2].lerp(next[2],.54)+Vector3.UP*.006
					var step := (next[2]-prev[2])*.17
					road.quad(p,q,q+step,p+step,Color("48301e"))
				if weight>.17 and cos(seed*1.72)>.22:
					var side := 1 if sin(seed)>0 else -1
					var p := center+across*(side*(.064+.036*cos(seed))+.014)
					var r := across*(.009+.006*sin(seed))*weight
					var s := (next[1]-prev[1])*.35*weight
					road.quad(p-s*.48,p+r,p+s,p-r*.62,Color("845432"))
			prev = next

func _marker(d: float,i: int,side: int) -> bool:
	# Keep the mountain markers outside the retaining walls. The other
	# gaps are reserved for the SOS pillars, camera and the jump flags.
	if d>=3640 and d<4090:
		for bend: Vector3 in [Vector3(3640,3704,1),Vector3(3760,3830,-1),
				Vector3(3890,3966,1),Vector3(4010,4090,-1)]:
			if d>=bend.x and d<bend.y:
				return side==bend.z and i%3==1
	if side>0 and d in [200,208,300,496] or side<0 and d>65 and d<548 and i%12==0:
		return false
	if d>=4900 and d<5020 or d>=3376 and d<3432:
		return false
	return i%4==0

# The black diagonal wraps around both faces. On the approaching side
# the right marker has one tall strip, the left two round reflectors.
func _post(p: Vector3,axes: Basis,side: int) -> void:
	# All verges, including the opposing carriageway and the approach
	# outside the playable loop, share this builder.
	if is_classic:
		return
	var tilt := Basis(Vector3.UP,-side*.22)
	m.transform = Transform3D(axes*tilt*Basis.from_scale(Vector3(1,M.Y,1)),p)
	var lower := Vector3.DOWN*1.04
	var top := Vector3.UP*1.62
	var across := Vector3.RIGHT*.205
	var back := Vector3.BACK*.13
	var slash := Vector3.UP*.096*side
	for face: int in [-1,1]:
		var a := back*face-across
		var b := back*face+across
		var l := a+Vector3.UP*.85+slash
		var r := b+Vector3.UP*.85-slash
		var hi := Vector3.UP*.62
		m.quad(a+lower,b+lower,r,l,WHITE)
		m.quad(l,r,r+hi,l+hi,RUBBER)
		m.quad(l+hi,r+hi,b+top,a+top,WHITE)
		var c := across*face
		m.quad(c-back+lower,c+back+lower,c+back+top,c-back+top,CHROME)
		var pos := Vector3(0,1.17,.145*face)
		if face==side:
			var x := Vector3.RIGHT*.084
			var y := Vector3.UP*.217
			m.quad(pos-x-y,pos+x-y,pos+x+y,pos-x+y,M.glow(WHITE))
		else:
			for j: int in [-1,1]:
				var center := pos+Vector3.UP*j*.14
				var offset := Vector3.RIGHT*.095
				for k in 6:
					var next := offset.rotated(Vector3.BACK,PI/3)
					m.tri(center,center+offset,center+next,M.glow(WHITE))
					offset = next
	m.quad(top-across-back,top+across-back,top+across+back,top-across+back,WHITE)
	m.transform = Transform3D.IDENTITY

# Stretch the asphalt grain along the direction of travel. Interpolated
# colour keeps the wear pattern continuous at the joint of two panels.
func _asphalt(la: Vector3,ra: Vector3,rb: Vector3,lb: Vector3,d: float,end: float,tint: Color,lanes: int) -> void:
	var l := la
	var r := lb
	var start := 0.0
	var colour := tint.darkened(.16)
	var tiles := lanes*.84
	var pattern := CLASSIC_TREAD if is_classic else TREAD
	for lane in lanes:
		for groove: Vector2 in pattern:
			var f := (lane+groove.x)/lanes
			var x := la.lerp(ra,f)
			var z := lb.lerp(rb,f)
			var next := tint.darkened(.16 if f==1.0 else 1.0-groove.y)
			road.panel(l,x,z,r,colour,M.ASPHALT,Vector2((f-start)*tiles,(end-d)/15.0),Vector2(start*tiles,fposmod(d/15,1)))
			road.ink[-3] = next
			road.ink[-2] = next
			l = x
			r = z
			colour = next
			start = f

func _stairs(la: Vector3,ra: Vector3,rb: Vector3,lb: Vector3,stone: Color) -> void:
	for j in 4:
		var a := la.lerp(lb,j*.25)
		var b := ra.lerp(rb,j*.25)
		var c := ra.lerp(rb,(j+1)*.25)
		var d := la.lerp(lb,(j+1)*.25)
		var left := Vector3(d.x,a.y,d.z)
		var right := Vector3(c.x,b.y,c.z)
		road.panel(a,b,right,left,stone,M.STONE,Vector2(1.6,.24))
		road.panel(left,right,c,d,stone.darkened(.48),M.STONE,Vector2(1.6,.08))

# Widen the two wheel ruts in the mud. Shared edge samples keep the
# green strips continuous through the bend at the broken fence.
func _pasture(la: Vector3,ra: Vector3,rb: Vector3,lb: Vector3,d: float,end: float,mud: bool) -> void:
	var green := Color(SURFACES.grass[1])
	var brown := Color(SURFACES.mud[1])
	var a := la
	var b := lb
	for i in 5:
		var x := _rut(i,d)
		var z := _rut(i,end)
		var c := la.lerp(ra,x)
		var e := lb.lerp(rb,z)
		var grass := i%2==0 and (not mud or i!=2)
		var tint := green if grass else (brown if i%2 else brown.lightened(.13))
		road.panel(a,c,e,b,tint,M.PASTURE if grass else M.GRAVEL,
				Vector2(a.distance_to(c),end-d)/3.2,Vector2(0,fposmod(d/3.2,1.0)))
		a = c
		b = e

func _rut(i: int,d: float) -> float:
	if i==4:
		return 1.0
	var fraction: float = d/course.lengths[3]
	var width := .058+.017*sin(d*.73+i)+.09*smoothstep(.57,.68,fraction)*(1.0-smoothstep(.79,.92,fraction))
	return (.32 if i<2 else .68)+.037*sin(d*.28)+(-width if i%2==0 else width)

func _line(p: Vector3,q: Vector3,a: Transform3D,b: Transform3D,width: float,color: Color) -> void:
	var lift := Vector3.UP*0.016
	var x := a.basis.x*0.5*width
	var y := b.basis.x*0.5*width
	road.quad(p-x+lift,p+x+lift,q+y+lift,q-y+lift,color)
