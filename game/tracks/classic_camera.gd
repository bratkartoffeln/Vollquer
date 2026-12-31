extends "../drive/chase.gd"
## The imported courses use a 36 Hz chase camera with a moving pivot.
const Handling = preload("handling.gd")
const Level = preload("level.gd")
const Wheels = preload("eigen_wheels.gd")
const EffectView = preload("effect_view.gd")
const UNIT := 0.045
const MAP_Y := 0.021
const LIFTOFF := preload("flight.gd").CLEARANCE
# Vertical focal lengths and image heights from 0x43dfac, 0x43e0df and
# 0x43e213. Keep the vertical framing in wide and split viewports.
const FOCAL_Y := [164.0,425.0,550.0]
const VERTICAL_FOV := [
	2.0*rad_to_deg(atan(100.0/FOCAL_Y[0])),
	2.0*rad_to_deg(atan(240.0/FOCAL_Y[1])),
	2.0*rad_to_deg(atan(300.0/FOCAL_Y[2])),
]
const DEPTH := [25,10,10]
const FINISH_GLIDE := 0.48
var finish_from := Transform3D.IDENTITY
var finish_fov := 0.0
const CELL := 12.0
const SUB := 4
const TREAD_CELL := CELL/SUB
var resolution := 2
var sector := -1
var timer := 0.0
var elevation := 400.0
var adjustment := 0.0
var tilt := 0.0
var last_pitch := 0.0
var accident := 0.0
var distance_units := 400
var pivot := 0.0
var arm := 0.0
var azimuth := 0.0
var angle := 42.0
var behind := 200.0
const Tunnel = preload("../classic/germany/tunnel.gd")
const Germany = preload("../classic/germany/course.gd")
var tunnel: Curve3D
var bridge_clearance := 0.0
var crossing_side := 1.0
var frame_step := 0.0
var older := Vector3.ZERO
var older_arm := 0.0
var older_yaw := 0.0
var previous := Vector3.ZERO
var prior_arm := 0.0
var prior_yaw := 0.0
var cells := {}
var tread_cells := {}
var terrain := Transform3D.IDENTITY

# Keep physics in its existing map coordinates. Project scenery vertically
# around this driver's wheels and move the other vehicle models as a unit.
func scenery(enabled: bool) -> void:
	terrain = Transform3D.IDENTITY
	if enabled:
		terrain.basis.y.y = UNIT/MAP_Y
		terrain.origin.y = ground_y*(1-UNIT/MAP_Y)

# A wheel can straddle two faces even when the centre probe hits a
# barrier. For display only, blend road slopes using the signed distance
# to each of their edges. Never sample the pitch of a guardrail.
const RADIUS := 2.6 # Blend over roughly half a bus length.
const MAX_SLOPE_CHANGE := 0.1
var edges := PackedVector3Array()
var planes := PackedVector3Array()
var limits := PackedVector4Array()
var ramp_edges := PackedInt32Array()
const MAX_STEP_TILT := 0.125 # Limit deviation from the sampled tyre angles, in radians.
const DROP_GRADE := 0.6 # About 52 degrees at display scale.
var drops := PackedInt32Array()

func _index_plane(road: PackedVector3Array, j: int) -> void:
	var a := road[j]
	var normal := (road[j+1]-a).cross(road[j+2]-a)
	# Ignore near-vertical lips just as the four wheel rays do.
	if absf(normal.normalized().y)<=0.45:
		return
	var plane := Vector3(-normal.x,-normal.z,normal.dot(a))/normal.y
	planes[j/3] = plane
	for i in 3:
		var p := road[j+i]
		var side := road[j+(i+1)%3]-p
		var inward := Vector2(side.z,-side.x).normalized()*signf(normal.y)
		edges[j+i] = Vector3(inward.x,inward.y,-inward.dot(Vector2(p.x,p.z)))

# A hollow can sit entirely below both axles. Find the road at each
# visible tread, avoiding the other deck of a crossing. Use the same
# triangle index as the centre probe, also outside the physics step.
func _tread_delta(level: Level, deck: int, center: Vector3, foot: Vector3) -> float:
	var point := Vector3(center.x+foot.x,center.z+foot.z,1)
	var size := CELL if tread_cells.is_empty() else TREAD_CELL
	var index := cells if tread_cells.is_empty() else tread_cells
	var key := Vector2i(floori(point.x/size),floori(point.y/size))
	var best := INF
	if not index.has(key):
		return INF
	for i: int in index[key]:
		var j := i*3
		if edges[j]==Vector3.ZERO or edges[j].dot(point)<-0.001 \
				or edges[j+1].dot(point)<-0.001 or edges[j+2].dot(point)<-0.001:
			continue
		if deck==1 and level.surfaces[i]/10==2 or deck==2 and level.surfaces[i]/10==1:
			continue
		var delta := (planes[i].dot(point)-center.y)*UNIT/MAP_Y-foot.y
		if absf(delta)<absf(best):
			best = delta
	return best

func _tread_rise(level: Level, deck: int, center: Vector3, foot: Vector3) -> float:
	var best := _tread_delta(level,deck,center,foot)
	if not is_finite(best):
		return 0.0
	# A large step under just one wheel can be the side of another road.
	return maxf(0,best)*(1.0-smoothstep(LIFTOFF,2*LIFTOFF,best))

# A steep step can put the centre over the lower road while the rear
# axle is still above the upper lip. Blend over a vehicle length.
func _drop_weight(level: Level, deck: int, point: Vector3, gap: float) -> float:
	var nearest := 5.0
	for i in drops:
		var rect := limits[i]
		var dx := maxf(rect.x-point.x,point.x-rect.z)
		var dz := maxf(rect.y-point.y,point.y-rect.w)
		if maxf(dx,dz)>5 or level.surfaces[i]/10!=deck:
			continue
		var j := i*3
		var outside := -minf(edges[j].dot(point),minf(edges[j+1].dot(point),edges[j+2].dot(point)))
		nearest = minf(nearest,maxf(outside,maxf(dx,dz)))
	return (1.0-smoothstep(3,5,nearest))*(1.0-smoothstep(2*LIFTOFF,3*LIFTOFF,absf(gap)))

# Sample chords spanning the step instead of extending its near-vertical
# face under the whole car. Missing pairs cannot bias the slope.
func _drop_grade(level: Level, deck: int, road: Vector3, axis: Vector3) -> float:
	var slope := 0.0
	var length := 0.0
	# Average over wheelbases from 2.4 to 5.6 metres.
	for k in range(3,8):
		var span := k*0.4
		var a := _tread_delta(level,deck,road,axis*span)
		var b := _tread_delta(level,deck,road,-axis*span)
		if is_finite(a) and is_finite(b):
			slope += a-b
			length += 2*span
	return slope/length if length>0 else 0.0

# Follow the lip over a short stretch of road. A single high tread
# would otherwise raise the entire car and release it in one tick.
# X is the weighted support for pitch, Y the height needed for clearance.
func _step_support(level: Level, deck: int, center: Vector3, foot: Vector3, axis: Vector3) -> Vector2:
	var mean := 0.0
	var peak := 0.0
	for k in range(-4,5):
		var z := k*0.45
		var delta := _tread_delta(level,deck,center,foot+axis*z)
		if not is_finite(delta) or delta<=0:
			continue
		delta *= 1.0-smoothstep(2.5,3.5,delta)
		# Triangular weights sum to 25. Distant points can guide the
		# angle, but their influence on clearance falls off faster.
		mean += delta*(5-absi(k))/25.0
		peak = maxf(peak,delta-0.1*absf(z)-0.25*z*z)
	return Vector2(mean,peak)

func _drop_pose(level: Level, deck: int, center: Vector3, axes: Basis, gap: float, lift: float,
		treads: PackedVector3Array, tracked: bool) -> Transform3D:
	var flat := -axes.z.slide(Vector3.UP).normalized()
	var side := flat.cross(Vector3.UP)
	var road := center-Vector3.UP*gap
	var forward := flat+Vector3.UP*_drop_grade(level,deck,road,flat)
	var right := side+Vector3.UP*_drop_grade(level,deck,road,side)
	var target := Basis.looking_at(forward,right.cross(forward).normalized())
	# A step can support just one axle. Favour the moving hubs over
	# the slope there. Static previews have no tyre history.
	var support := 1.0-smoothstep(0,LIFTOFF,maxf(lift,gap-LIFTOFF))
	var wheels := axes.slerp(target,support*0.3 if tracked else support)
	# The body already follows its flight arc. The mean under the
	# physics probes can fall by a whole step before the last tyre
	# leaves the lip. Adding that distance again would kick the car up.
	var rise := maxf(0,-gap*UNIT/MAP_Y)
	var span := treads[2].z-treads[0].z
	if tracked and span>0:
		# Sample halfway between the current wheel plane and horizontal
		# so that a tilted axle still sees the upper side of the lip.
		var axis := flat.lerp(-wheels.z,0.5)
		var front := Vector2.ZERO
		var rear := Vector2.ZERO
		for i in treads.size():
			var contact := _step_support(level,deck,center,wheels*treads[i],axis)
			if i<2:
				front = front.max(contact)
			else:
				rear = rear.max(contact)
		# Pitch first, then raise only the remaining height. Include
		# both rear axles in the final check at the rotated positions.
		var pitch := clampf((front.x-rear.x)/span,-0.15,0.15)
		var corrected := wheels*Basis(Vector3.RIGHT,atan(pitch*wheels.y.y))
		var angle := axes.get_rotation_quaternion().angle_to(corrected.get_rotation_quaternion())
		if angle>MAX_STEP_TILT:
			corrected = axes.slerp(corrected,MAX_STEP_TILT/angle)
		var slope_change := wheels.z.y-corrected.z.y
		wheels = corrected
		rise = maxf(rise,maxf(front.y+slope_change*treads[0].z,rear.y+slope_change*treads[2].z))
	for tread in treads:
		var delta := _tread_delta(level,deck,center,wheels*tread)
		if is_finite(delta):
			# The drops can be over two metres tall in display space.
			rise = maxf(rise,delta*(1.0-smoothstep(2.5,3.5,delta)))
	return Transform3D(axes.transposed()*wheels,axes.transposed().y*rise)

# The chassis in the physics scene uses compressed heights. After
# projection the wheel plane can rotate sharply at the foot of a hill,
# pulling even the delayed shell into its travel stop. Give each visible
# vehicle its own sprung pitch, roll and vertical mesh correction.
class Suspension:
	var pose := Vector3.ZERO
	var rate := Vector3.ZERO
	var last := Vector3.INF
	var deck := 0
	var support := 0.0

	func follow(target: Vector3, center: Vector3, dt: float) -> Vector3:
		if not last.is_finite() or center.distance_squared_to(last)>100 or dt>0.15:
			pose = target
			rate = Vector3.ZERO
		last = center
		# Exact step of x'' + 2*d*x' + w²*(x-target) = 0 for constant
		# support over dt. Retain velocity through changes of slope.
		const W := 29.0
		const D := 0.68*W
		const F := sqrt(W*W-D*D)
		var decay := exp(-D*dt)
		var s := sin(F*dt)/F
		var c := cos(F*dt)
		var offset := pose-target
		pose = target+decay*((c+D*s)*offset+s*rate)
		rate = decay*((c-D*s)*rate-W*W*s*offset)
		return pose

func sprung_alignment(level: Level, center: Vector3, axes: Basis, lift: float,
		treads: PackedVector3Array, tyres: Vector2, node: Node3D, dt: float) -> Transform3D:
	if dt<=0 or not tyres.is_finite() or axes.y.y<0.45 or treads.is_empty() or not level.surface_grid:
		if node.has_meta("suspension"):
			node.remove_meta("suspension")
		return alignment(level,center,axes,lift,treads,tyres)
	if not node.has_meta("suspension"):
		node.set_meta("suspension",Suspension.new())
	var spring: Suspension = node.get_meta("suspension")
	spring.support = 0.0
	var raw := alignment(level,center,axes,lift,treads,tyres,spring)
	axes = axes.orthonormalized()
	var angles := (axes*raw.basis).orthonormalized().get_euler()
	var rise := (axes*raw.origin).y
	var target := Vector3(angles.x,rise,angles.z)
	var response := spring.follow(target,center,dt)
	var wheels := Basis.from_euler(Vector3(response.x,angles.y,response.z))
	var height := maxf(0,response.y)
	# Enforce one-sided contact at the new wheel positions. Keep the
	# existing deck separation, including when flying over another road.
	if spring.support>0:
		# Preserve a small visible gap when the suspension unloads over
		# a crest. The damped wheel plane can still trail the front axle.
		var free_travel := minf(0.06,maxf(0,lift)*UNIT/MAP_Y)
		for point in treads:
			var delta := _tread_delta(level,spring.deck,center,wheels*point)
			if not is_finite(delta) or delta+free_travel<=height:
				continue
			# Test the remaining step above the *projected* axle. Using
			# map-space heights here fades the front stop too early.
			var limit := LIFTOFF*UNIT/MAP_Y
			var weight := 1.0-smoothstep(limit,2*limit,delta-rise)
			height = maxf(height,spring.support*(delta+free_travel)*weight)
	if height>response.y:
		spring.pose.y = height
		spring.rate.y = maxf(0,spring.rate.y)
	return Transform3D(axes.transposed()*wheels,axes.transposed().y*height)

func alignment(level: Level, center: Vector3, axes: Basis, lift := 0.0,
		treads := PackedVector3Array(), tyres := Vector2.INF, spring: Suspension = null) -> Transform3D:
	if not level.surface_grid or axes.y.y<0.45 or edges.size()!=level.road.size():
		return Transform3D.IDENTITY
	if tyres.is_finite():
		# Keep the physical heading, even when Jolt snaps the other two
		# angles to the landing triangle before the next tyre sample.
		axes = axes.orthonormalized()
		var free := Basis.from_euler(Vector3(-tyres.x,axes.get_euler().y,-tyres.y))
		return Transform3D(axes.transposed()*free,Vector3.ZERO)*_align_road(level,center,free,lift,treads,true,spring)
	return _align_road(level,center,axes,lift,treads,false)

func _align_road(level: Level, center: Vector3, axes: Basis, lift: float,
		treads: PackedVector3Array, tracked: bool, spring: Suspension = null) -> Transform3D:
	# The four-probe mean falls away before the visible lip. Fade its
	# extra clearance there. While the rear axle is still passing over
	# the edge, ease out the remaining mesh correction at the lip height.
	var support := 1.0
	var axle_weight := 1.0
	for edge in ramp_edges:
		var inward := Vector3(edges[edge].x,0,edges[edge].y)
		var a := level.road[edge]
		var distance := inward.dot(center-a)
		if absf(distance)>=RADIUS:
			continue
		var at := center-inward*distance
		var b := level.road[_next_corner(edge)]
		var span := (b-a).slide(Vector3.UP)
		var t := (at-a).dot(span)/span.length_squared()
		if t<0 or t>1 or absf(center.y-lerpf(a.y,b.y,t))>35*MAP_Y:
			continue
		axle_weight = smoothstep(0,RADIUS,distance)
		lift *= axle_weight
		if distance<0:
			center = at
			support = smoothstep(-RADIUS,0,distance)
		break
	var key := Vector2i(floori(center.x/CELL),floori(center.z/CELL))
	var point := Vector3(center.x,center.z,1)
	var gap := INF
	# The SRF raster truncates X/Z to whole map units at a seam.
	var margin := UNIT*sqrt(2.0)
	var deck := 0
	var layered := level.surfaces.size()==level.sectors.size()
	var faces: Array = cells.get(key,[])
	for i: int in faces:
		var j := i*3
		if edges[j]==Vector3.ZERO:
			continue
		var outside := -minf(edges[j].dot(point),minf(edges[j+1].dot(point),edges[j+2].dot(point)))
		if outside>margin:
			continue
		var distance := center.y-planes[i].dot(point)
		if absf(distance)<absf(gap) or (outside<=0 and margin>0):
			gap = distance
			margin = maxf(outside,0)
			deck = level.surfaces[i]/10 if layered else 0
	var drop := Transform3D.IDENTITY
	var drop_weight := 0.0
	if gap< -35*MAP_Y or gap>=3*LIFTOFF:
		return Transform3D.IDENTITY
	if spring:
		spring.deck = deck
		spring.support = axle_weight*(1.0-smoothstep(2*LIFTOFF,3*LIFTOFF,gap))
	if not drops.is_empty() and layered and treads.size()>=4 and axle_weight==1:
		drop_weight = _drop_weight(level,deck,point,gap)
		if drop_weight>0:
			drop = _drop_pose(level,deck,center,axes.orthonormalized(),gap,lift,treads,tracked)
			if drop_weight==1:
				return drop
	if gap>=LIFTOFF:
		return Transform3D.IDENTITY.interpolate_with(drop,drop_weight) if drop_weight>0 else Transform3D.IDENTITY
	var sum := Vector2.ZERO
	var total := 0.0
	for i: int in faces:
		var j := i*3
		if edges[j]==Vector3.ZERO:
			continue
		if deck==1 and level.surfaces[i]/10==2 or deck==2 and level.surfaces[i]/10==1:
			continue
		var a := edges[j].dot(point)
		if a<=-RADIUS:
			continue
		var b := edges[j+1].dot(point)
		var c := edges[j+2].dot(point)
		if minf(b,c)<=-RADIUS:
			continue
		# Two extended edges can meet far beyond the actual tip of
		# a thin triangle. Fade it before its index cell ends.
		var rect := limits[i]
		var dx := maxf(rect.x-center.x,center.x-rect.z)
		var dz := maxf(rect.y-center.z,center.z-rect.w)
		var plane := planes[i]
		var height := center.y-gap-plane.dot(point)
		var weight := smoothstep(-RADIUS,RADIUS,a)*smoothstep(-RADIUS,RADIUS,b)*smoothstep(-RADIUS,RADIUS,c)
		# Fade out a surface on another level using distance to its plane.
		var slope := Vector2(plane.x,plane.y)
		var cosine := 1.0/sqrt(1+slope.length_squared())
		weight *= 1.0-smoothstep(0.0,RADIUS,maxf(dx,dz))
		weight *= cosine*(1.0-smoothstep(1.0,2.0,absf(height)*cosine))
		total += weight
		sum += weight*slope
	if total<=0:
		return Transform3D.IDENTITY
	axes = axes.orthonormalized()
	var grade := sum*(UNIT/(MAP_Y*total))
	var normal := Vector3(-grade.x,1,-grade.y).normalized()
	var forward := -axes.z.slide(Vector3.UP).normalized()
	forward.y = forward.x*grade.x+forward.z*grade.y
	var target := Basis.looking_at(forward,normal)
	# Release the pitch and roll during small hops, before the flight
	# controller takes over. Never pull a lifted car down to the road.
	# The road at the centre of a crest can be above the four-probe
	# mean. Preserve the measured lift when correcting penetration.
	# Any clearance already visible above the mesh counts towards it.
	var clearance := maxf(gap,minf(lift,LIFTOFF))
	var amount := 1.0-smoothstep(0.0,LIFTOFF,clearance)
	var inverse := axes.transposed()
	var rise := (clearance-gap)*UNIT/MAP_Y
	var wheels := axes.slerp(target,amount*support)
	if treads.size()>=4 and axle_weight>0 and treads[2].z>treads[0].z:
		# Resolve only penetration. Never draw the wheels back down
		# during a hop or move them independently of the wheel arches.
		var front := 0.0
		var pitch := MAX_SLOPE_CHANGE
		var extra := 0.0
		axle_weight *= 1.0-smoothstep(0.8*LIFTOFF,LIFTOFF,clearance)
		var offset := Vector3.UP*(rise-lift*UNIT/MAP_Y)
		for i in treads.size():
			var foot := wheels*treads[i]+offset
			var height := _tread_rise(level,deck,center,foot)*axle_weight
			if i<2:
				front = maxf(front,height)
			else:
				# Pivot about the front axle until every rear tyre clears.
				var span := treads[i].z-treads[0].z
				if span<=0:
					continue
				pitch = minf(pitch,(front-height)/span)
				extra = maxf(extra,height-front-MAX_SLOPE_CHANGE*span)
		pitch = maxf(-MAX_SLOPE_CHANGE,pitch)
		var correction := front+extra+pitch*treads[0].z
		wheels *= Basis(Vector3.RIGHT,atan(pitch*wheels.y.y))
		# Pitch changes the X/Z under the tread, especially on the truck's
		# last axle. Check the actual contact points after a large rotation.
		if absf(pitch)>0.01 and axle_weight==1.0:
			for point_local in treads:
				correction = maxf(correction,_tread_rise(level,deck,center,wheels*point_local+offset))
		rise += correction
	var base := Transform3D(inverse*wheels,inverse.y*rise*support)
	return base.interpolate_with(drop,drop_weight) if drop_weight>0 else base

# 0x43d65f/0x43d6b1 use the delayed angles for the shell. The hubs
# at 0x43da24/0x43da70 follow the current road. Limit their relative
# travel at sharp seams, where the projected mesh and grid can disagree.
static func shell_pose(tyres: Basis, grade: Vector2, treads: PackedVector3Array, shell: Node3D) -> Transform3D:
	if not grade.is_finite() or tyres.y.y<0.45:
		return Transform3D.IDENTITY
	tyres = tyres.orthonormalized()
	var angles := tyres.get_euler()
	var lag := Vector2(angles.x,angles.z)+grade
	# Bound the arc at each wheel instead of clipping the angle equally
	# on a short car and a truck. Pitch and roll add on one diagonal.
	if treads.is_empty():
		lag = lag.limit_length(0.1)
	var stroke := 0.0
	for point in treads:
		stroke = maxf(stroke,absf(lag.x*point.z-lag.y*point.x))
	const LIMIT := Handling.SUSPENSION_TRAVEL
	const SOFT := LIMIT*0.2
	# Keep room for a small lift at low arches. The tightest one (Vegas,
	# rear) has only half a model unit to spare at rest.
	var tops: PackedVector4Array = shell.get_meta("wheel_tops",PackedVector4Array())
	if not tops.is_empty():
		var extension := stroke
		var headroom := 0.01
		for point in tops:
			var gap := point.w-point.y
			var allowance := UNIT if gap<UNIT else 0.01
			headroom = maxf(headroom,allowance)
			var compression := lag.y*point.x-lag.x*point.z
			stroke = maxf(stroke,compression*LIMIT/(gap+allowance))
		stroke = maxf(stroke,extension*LIMIT/(LIMIT-headroom))
	if stroke>LIMIT-SOFT:
		# Ease into the stop with continuous slope.
		lag *= (LIMIT-SOFT*exp((LIMIT-SOFT-stroke)/SOFT))/stroke
	var tilt := tyres.transposed()*Basis.from_euler(Vector3(angles.x-lag.x,angles.y,angles.z-lag.y))
	if shell.has_meta("arch_hubs"):
		return preload("eigen_body.gd").suspension(tilt,shell.get_meta("arch_hubs"))
	# Project the actual tyre corners onto the rotated shell's vertical.
	var rise := 0.0
	for point in tops:
		rise = maxf(rise,tilt.y.dot(Vector3(point.x,point.y,point.z))-point.w)
	return Transform3D(tilt,Vector3.UP*(rise/tilt.y.y))

func vehicle(node: Node3D, center := Vector3.INF, level: Level = null,
		motor: Handling = null, fraction := 1.0, lift := 0.0, dt := 0.0,
		planes: Array[Plane] = []) -> void:
	if not is_instance_valid(node):
		return
	var roll := Wheels.Roll.of(node)
	if not node.visible:
		if roll:
			roll.reset()
		if node.has_meta("suspension"):
			node.remove_meta("suspension")
		return
	var pose := node.get_global_transform_interpolated()
	if not center.is_finite():
		center = pose.origin
	if roll:
		roll.sample(center,pose.basis,true)
	var projected := terrain*center
	# Keep wheel travel continuous. Skip only the visual tyre probes and
	# part transforms, with room for headlights and the last altitude
	# correction (a camera cut can reveal either side of a stacked road).
	if not planes.is_empty() and not EffectView.sphere(planes,projected,44) \
			and not EffectView.sphere(planes,pose*node.get_child(0).position,44):
		if node.has_meta("suspension"):
			node.remove_meta("suspension")
		return
	var delta := pose.basis.inverse()*(projected-pose.origin)
	var adjustment := Transform3D.IDENTITY
	var treads: PackedVector3Array = node.get_meta("tread_points",PackedVector3Array())
	if level and terrain.basis.y.y>1 and node.get_child(0).scale.y>0.5:
		var tyres := motor.tyres_at(fraction) if motor else Vector2.INF
		adjustment = sprung_alignment(level,center,pose.basis,lift,treads,tyres,node,dt)
	elif node.has_meta("suspension"):
		node.remove_meta("suspension")
	var shell := node.get_child(0)
	var grade := motor.shell_at(fraction) if motor else Vector2.INF
	var tilt := shell_pose(pose.basis*adjustment.basis,grade,treads,shell)
	for part: Node3D in node.get_children():
		if part.has_meta("mount"):
			var mount: Vector3 = part.get_meta("mount")
			part.position = adjustment*mount+delta
			var steering: Basis = part.get_meta("steering",Basis.IDENTITY)
			var shape := preload("squash.gd").SCALE if part.scale.y<0.5 else Vector3.ONE
			part.basis = adjustment.basis*steering*Basis.from_scale(shape)
			if roll and part!=shell:
				roll.apply(part,mount,steering)
			if part==shell and shape==Vector3.ONE and terrain.basis.y.y>1:
				part.position += adjustment.basis*tilt.origin
				part.basis *= tilt.basis

# 0x44a3eb adds the mode's depth offset before dividing X and Y.
# Moving the eye back along local Z gives the same projection in front.
func _view(origin: Vector3, angles: Vector3) -> void:
	rotation = angles
	position = origin+basis.z*(DEPTH[resolution]*UNIT)
	fov = VERTICAL_FOV[resolution]

func reset(yaw: float) -> void:
	super.reset(yaw)
	finish_fov = 0.0
	timer = 0
	sector = -1
	adjustment = 0
	accident = 0
	tilt = 0
	last_pitch = 0
	distance_units = 400
	azimuth = yaw
	arm = yaw
	pivot = 400
	behind = 200+bridge_clearance
	angle = 42
	_restart_blend()

func grid() -> void:
	pivot = 1400
	tilt = 450
	angle = 87
	_restart_blend()

func _restart_blend() -> void:
	frame_step = 0
	_snapshot()
	older = previous
	older_yaw = prior_yaw
	older_arm = prior_arm

func _snapshot() -> void:
	older = previous
	older_yaw = prior_yaw
	older_arm = prior_arm
	previous = Vector3(pivot,behind,angle)
	prior_yaw = azimuth
	prior_arm = arm

# Index wheel contacts locally. A nearest-centre lookup would switch camera
# settings under a bridge or on the adjacent arm of a fork.
# On rounded roads the 12 m slope-blending cells contain many triangles.
# For each tyre we only need faces that can contain the contact point.
# Test the most favourable corner of each subcell against every edge.
# Retain the original order at seams and both decks of a crossing.
func _index_treads() -> void:
	const HALF := TREAD_CELL*0.5
	for key: Vector2i in cells:
		for i: int in cells[key]:
			var j := 3*i
			var a := edges[j]
			if a==Vector3.ZERO:
				continue
			var b := edges[j+1]
			var c := edges[j+2]
			# Include the 1 mm contact tolerance and float rounding.
			var u := -HALF*(absf(a.x)+absf(a.y))-0.002
			var v := -HALF*(absf(b.x)+absf(b.y))-0.002
			var w := -HALF*(absf(c.x)+absf(c.y))-0.002
			for x in SUB:
				for z in SUB:
					var cell := key*SUB+Vector2i(x,z)
					var center := Vector3(cell.x*TREAD_CELL+HALF,cell.y*TREAD_CELL+HALF,1)
					if a.dot(center)<u or b.dot(center)<v or c.dot(center)<w:
						continue
					if not tread_cells.has(cell):
						tread_cells[cell] = []
					tread_cells[cell].append(i)

func bind_course(level: Level) -> void:
	# Leave the rear of the bus in frame on the long valley descent.
	tunnel = level.get_meta("castle_tunnel") if level.has_meta("castle_tunnel") else null
	bridge_clearance = 80.0 if level.course_index==Level.GERMANY else 0.0
	crossing_side = -1.0 if level.reflected else 1.0
	cells.clear()
	tread_cells.clear()
	edges.clear()
	ramp_edges.clear()
	drops.clear()
	planes.clear()
	limits.clear()
	if level.sectors.size()*3!=level.road.size():
		return
	edges.resize(level.road.size())
	planes.resize(level.sectors.size())
	limits.resize(level.sectors.size())
	for i in level.sectors.size():
		if level.sectors[i]<0:
			continue
		var j := i*3
		_index_plane(level.road,j)
		# Over 50 degrees in display space along the course.
		# Side walls can have the same gradient across the road.
		var sector := level.sectors[i]
		if sector<level.centers.size()-1:
			var dir := (level.centers[sector+1]-level.centers[sector]).slide(Vector3.UP).normalized()
			if absf(planes[i].x*dir.x+planes[i].y*dir.z)>DROP_GRADE:
				drops.append(i)
		var lo := level.road[j].min(level.road[j+1]).min(level.road[j+2])/CELL
		var hi := level.road[j].max(level.road[j+1]).max(level.road[j+2])/CELL
		if hi.x-lo.x>32 or hi.z-lo.z>32:
			continue
		limits[i] = Vector4(lo.x,lo.z,hi.x,hi.z)*CELL
		var margin := RADIUS/CELL
		for x in range(floori(lo.x-margin),floori(hi.x+margin)+1):
			for z in range(floori(lo.z-margin),floori(hi.z+margin)+1):
				var key := Vector2i(x,z)
				if not cells.has(key):
					cells[key] = []
				cells[key].append(i)
	if level.rounded_roads:
		_index_treads()
	# Markers can be offset from the mesh or span two triangles.
	for k in level.lips.size():
		var lip := level.lips[k]
		var key := Vector2i(floori(lip.x/CELL),floori(lip.z/CELL))
		var forward := (level.landings[k]-lip).slide(Vector3.UP).normalized()
		var nearby: Array = cells.get(key,[])
		for i: int in nearby:
			for side in 3:
				var j := i*3+side
				var inward := Vector3(edges[j].x,0,edges[j].y)
				if inward.dot(forward)>-0.85:
					continue
				var a := level.road[j]
				var b := level.road[_next_corner(j)]
				if Geometry3D.get_closest_point_to_segment(lip,a,b).distance_to(lip)<RADIUS*0.5 \
						and not _shared_edge(level.road,nearby,j):
					ramp_edges.append(j)

static func _next_corner(j: int) -> int:
	return j+1 if j%3<2 else j-2

# Exclude internal diagonals near a split takeoff edge.
static func _shared_edge(road: PackedVector3Array, nearby: Array, edge: int) -> bool:
	var a := road[edge]
	var b := road[_next_corner(edge)]
	for i: int in nearby:
		for j in range(3*i,3*i+3):
			if road[j]==b and road[_next_corner(j)]==a:
				return true
	return false

func locate(level: Level, point: Vector3) -> int:
	if not point.is_finite():
		return -1
	var key := Vector2i(floori(point.x/CELL),floori(point.z/CELL))
	var probe := Vector3.UP*0.12
	for i: int in cells.get(key,[]):
		var j := i*3
		if Geometry3D.segment_intersects_triangle(point+probe,point-probe,
				level.road[j],level.road[j+1],level.road[j+2])!=null:
			return level.sectors[i]
	return -1

static func offset(code: int) -> float:
	if code<0 or code>20:
		return 0
	return (code-10)*50 if code>10 else -code*50

# Height and distance are in original map units, tilt in tenths of a degree.
# The arm uses the old heading. Only then does the view turn toward the car.
func step(yaw: float, y: float, nose: float, kmh: float, road: float, code: int,
		starting: bool, crash: bool) -> void:
	_snapshot()
	last_pitch = nose
	arm = azimuth
	behind = distance_units*0.5+bridge_clearance
	azimuth = lerp_angle(azimuth,yaw,0.125)
	accident = lerpf(accident,150,1.0/30) if crash else accident*0.98
	var across := sin(azimuth-road)
	var side := 100*across*across
	var delay := 25.0 if starting else 10.0
	var body := y/MAP_Y+5
	var old_height := elevation-body
	tilt += (0.5*(old_height-400)+3*side+rad_to_deg(nose)*2-tilt)/delay
	angle = 42+(tilt+accident)*0.1
	# Both tests are intentional. The original corrects an overshoot on
	# the way up immediately, and one on the way down on the next step.
	var target := offset(code)
	if adjustment<target:
		adjustment += kmh/3
	if adjustment>target:
		adjustment -= kmh/3
	pivot = maxf(200,old_height+(400+2*side-adjustment-old_height)/delay)
	elevation = body+pivot
	distance_units = int(distance_units+0.1*(400-2*side-distance_units))

func advance(dt: float, level: Level, contact: Vector3, yaw: float, y: float,
		nose: float, kmh: float, starting: bool, crash: bool) -> void:
	if sector<0:
		sector = locate(level,contact)
		if sector<0:
			sector = level.route.size()-1
		elevation = y/MAP_Y+5+pivot
	frame_step = dt*36
	timer += frame_step
	while timer>=1-1e-8:
		timer -= 1
		var found := locate(level,contact)
		if found>=0:
			sector = found
		var road := level.recovery_angles[sector] if sector>=0 and sector<level.recovery_angles.size() else yaw
		var code := level.camera_codes[sector] if sector>=0 and sector<level.camera_codes.size() else 0
		step(yaw,y,nose,kmh,road,code,starting,crash)

# The timing probes cross from the last road section to slot zero at
# the banner. Keep the eye fixed relative to it, even when the height
# projection follows the player's wheels down the next slope.
func finish_line(grid_pose: Transform3D, gate: Vector3, ground: float, elapsed: float) -> void:
	if finish_fov==0:
		finish_from = transform
		finish_from.origin -= terrain*gate
		finish_fov = fov
	ground_y = ground
	scenery(true)
	var yaw := grid_pose.basis.get_euler().y
	var point := terrain*gate
	_view(point+Vector3(0,15,10).rotated(Vector3.UP,yaw),Vector3(-deg_to_rad(32),yaw,0))
	if elapsed<FINISH_GLIDE:
		var t := 1.0-pow(1.0-elapsed/FINISH_GLIDE,3)
		transform = finish_from.translated(point).interpolate_with(transform,t)
		fov = lerpf(finish_fov,fov,t)

func retry(grid_pose: Transform3D) -> void:
	# State 7 leaves the fixed points views. Frame the gate from behind.
	ground_y = grid_pose.origin.y
	scenery(true)
	var yaw := grid_pose.basis.get_euler().y
	_view(terrain*grid_pose.origin+Vector3(0,400,480).rotated(Vector3.UP,yaw)*UNIT,
			Vector3(-deg_to_rad(54),yaw,0))

func results(grid_pose: Transform3D, level: Level, ground: float, data: PackedFloat32Array, page := 0) -> void:
	ground_y = ground
	var side := -1.0 if level.reflected else 1.0
	if level.course_index==Level.GERMANY and level.lips.size()>=7 and level.landings.size()>=7:
		# Follow edits to the grid, drawbridge and valley jump, including
		# their mirrored positions. Keep the table clear of the main subject.
		scenery(true)
		var point := grid_pose.origin
		var eye := Vector3(-19*side,22,16)
		if page==1:
			point = level.lips[5]+Vector3(-5*side,9,-56)
			eye = Vector3(96*side,83,98)
		elif page==2:
			point = level.lips[6].lerp(level.landings[6],0.5)
			eye = Vector3(-32*side,36,-55)
		eye.y += 0.36*sin(level.clock*1.8)
		_view(terrain*point+eye,Basis.looking_at(-eye).get_euler())
		return
	var j := level.course_index*5
	if data.size()==105:
		j = j*3+5*page
	if j>=0 and j+5<=data.size():
		# 0x4371ec. Project the whole scene about the same wheel height.
		scenery(true)
		var bob := 8*sin(level.clock*36*0.05)
		_view(terrain*Vector3((data[j]-25600)*UNIT*side,(data[j+1]+bob)*MAP_Y,(data[j+2]-25600)*UNIT),
				Vector3(-data[j+3],(data[j+4]-PI)*side,0))
		return
	# Older projects without an imported camera table frame the line.
	var narrow := level.course_index in [1,3,4]
	var offset := Vector3(-5*side,26,13) if narrow else Vector3(-16*side,40,21)
	var arm_yaw := grid_pose.basis.get_euler().y+side*0.18
	_view(grid_pose.origin+offset.rotated(Vector3.UP,arm_yaw),Vector3(-deg_to_rad(63),arm_yaw,0))

func present(center: Vector3, rear: bool, lift_units := 0.0, fraction := 1.0) -> void:
	# The interpolated vehicle is up to one physics tick behind the
	# simulation. That tick can straddle a 36 Hz camera boundary.
	var phase := timer-(1-fraction)*frame_step
	var early := phase<0
	var t := clampf(phase+1 if early else phase,0,1)
	var values := older.lerp(previous,t) if early else previous.lerp(Vector3(pivot,behind,angle),t)
	var turn := PI if rear else 0.0
	var bearing := lerp_angle(older_arm,prior_arm,t) if early else lerp_angle(prior_arm,arm,t)
	var direction := Vector3.BACK.rotated(Vector3.UP,bearing+turn)
	heading = lerp_angle(older_yaw,prior_yaw,t) if early else lerp_angle(prior_yaw,azimuth,t)
	ground_y = center.y
	# Vehicle meshes use uniform units. Keep the arm in their scale even
	# though road elevations use a separate scale in the physics scene.
	height = values.x*UNIT
	# Lower the boom for the two motorway crossings. Work in the
	# unreflected carriageway footprint and keep the vehicle at the
	# same screen height as the arm passes below each deck.
	var lakeside := 0.0
	if bridge_clearance>0:
		var low := _underpass(center,direction*values.y*UNIT)
		# Ease the boom down through the open lakeside bends. The road
		# remains centred even when mirrored or looking behind.
		var x := center.x*crossing_side
		lakeside = smoothstep(478,561,x)*smoothstep(70,167,-center.z)*(1-smoothstep(316,386,-center.z))
		if lakeside>0:
			var pitch := atan2(height-.8,values.y*UNIT)
			height = lerpf(height,minf(height,13.3),lakeside)
			values.z += rad_to_deg(atan2(height-.8,values.y*UNIT)-pitch)
		if low>0:
			var pitch := atan2(height-.8,values.y*UNIT)
			height = lerpf(height,minf(height,5.25),low)
			values.y = lerpf(values.y,minf(values.y,222),low)
			values.z += rad_to_deg(atan2(height-.8,values.y*UNIT)-pitch)
	# Keep the eye below the vault until the whole boom clears the exit.
	# Clamp it inside the bend even when the car skids against a rail.
	var yaw := heading+turn
	var panorama := 0.0
	if tunnel:
		var metre := Tunnel.distance_along(tunnel,center,crossing_side)
		var low := smoothstep(-44,-14,metre)*(1.0-smoothstep(136,169,metre))
		if low>0:
			var reveal := smoothstep(94,117,metre)
			panorama = reveal*(1.0-smoothstep(121,149,metre)) if not rear else 0.0
			var boom := direction*9.5
			var eye := center+boom
			eye.x *= crossing_side
			var road := tunnel.get_closest_point(eye)
			road.x *= crossing_side
			road.y = center.y
			eye = road+(center+boom-road).limit_length(5.8)
			var offset := (direction*values.y*UNIT).lerp(eye-center,low)
			values.y = offset.length()/UNIT
			direction = offset.normalized()
			yaw = lerp_angle(yaw,atan2(direction.x,direction.z),low)
			height = lerpf(height,4.7-reveal*1.35,low)
			values.z = lerpf(values.z,14.0-reveal*8-panorama*9.0,low)
			# The angle to the car changes faster than the boom height.
			values.z += 18.0*low*(1.0-low)
	# 0x436db6 / 0x436dfc add the explosion offset to the eye only.
	_view(center+Vector3.UP*(height+(5+lift_units)*UNIT)+direction*values.y*UNIT,
			Vector3(-deg_to_rad(values.z),yaw,0))
	if panorama>0:
		fov += 18*panorama
	elif lakeside>0:
		fov += 4*lakeside

func _underpass(center: Vector3, arm_offset: Vector3) -> float:
	var p := center+arm_offset*.5
	var x := p.x*crossing_side
	# On the west crossing the road above runs north to south.
	var west := maxf(absf(x-33)-15,absf(p.z-10)-13)
	var east := maxf(absf(x-(465+Germany.EAST_SHIFT))-18,absf(p.z-27)-29)
	var ramp := 1.0-smoothstep(0,39,minf(west,east))
	if west<east:
		return ramp*(1.0-smoothstep(1.0,4.7,center.y))
	return ramp*(1.0-smoothstep(4.21,6.12,center.y))
