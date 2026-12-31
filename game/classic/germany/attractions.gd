extends "../../tracks/moving.gd"
## A single Classic actor owns traffic, machinery and the factory. Joints and
## contact boxes are sampled from the same clock, including on LAN clients.
const Course = preload("course.gd")
const Convoy = preload("convoy.gd")
const Traffic = preload("traffic.gd")
const Weather = preload("../../tracks/weather.gd")
const Level = preload("../../tracks/level.gd")
const Reaction = preload("reaction.gd")
const ACTIONS := {
	&"MarketCart":3,&"Door1":4,&"Delivery":7,&"Tanker":10,
	&"Herd":12,&"Tedder":13,&"Loader":17,&"Portcullis":19,&"Rockfall":21,
	&"Grapple":24,&"Production":27,&"Wash":29
}
const SURFACES := {Course.MATERIALS.damp_deck:9,Course.MATERIALS.slurry:11,
		Course.MATERIALS.wet_wood:16,Course.MATERIALS.mud:16,Course.MATERIALS.sawdust:26}
const Workshop = preload("workshop.gd")
const Y := Workshop.Model.Y
const Paint = preload("spray.gd")
const Mist = preload("mist.gd")
const Rail = preload("railway.gd")
const Sailing = preload("sailboats.gd")
const EffectView = preload("../../tracks/effect_view.gd")
const Sound = preload("whistle.gd")
const KIND := 400
const CHANNELS := 55 # LAN timestamps, one per loose prop or startled cow
const FAR := 190.0
# The sample precedes the centre by up to 4.5 m. Include the outer
# lane, the lorry nose, the full headlight cone and the halo at its tip.
const ONCOMING_REACH := 48.0
const REST := -20.0

class Site:
	var obstacle := 0
	var rig: Node3D
	var width: float
	var period: float
	var warning: float
	var key: int
	var station: Vector3
	var size: Vector3
	var side: float
	var probe := true
	var flying := false
	var reach := FAR*FAR
	var flash: Node3D
	var clock := -1.0
	var poses: Array
	var bends := PackedFloat32Array()
	var traffic_area: AABB
	var corridor: AABB
	var oncoming: Array[Node3D] = []
	var spacing := PackedFloat64Array()
	var lanes := PackedVector3Array()
	var lead := 0.0
	var speed := 0.0

	func _init(node: Node3D, channel: int, path: Array = []) -> void:
		rig = node
		obstacle = ACTIONS.get(node.name,0)
		if node.name.begins_with("Marker"):
			obstacle = 1
		elif node.name.begins_with("Bin"):
			obstacle = 2
		elif node.name.begins_with("Crate"):
			obstacle = 8
		station = rig.position
		width = node.get_meta("width")
		period = node.get_meta("period")
		warning = node.get_meta("warning")
		flash = node.get_node_or_null("Warning")
		size = node.get_meta("loose",Vector3.ZERO)
		side = node.get_meta("side",0.0)
		if node.name in [&"Traffic",&"Motorists",&"Haulage",&"LineBus"]:
			poses = rig.get_meta("poses") if path.is_empty() else path
			lead = rig.get_meta("lead")
			# Signed curvature in the direction of travel. Average over
			# two samples to avoid snapping at the start of each curve.
			for i in poses.size():
				var a: Vector3 = poses[maxi(0,i-1)].basis.z
				var b: Vector3 = poses[mini(i+1,poses.size()-1)].basis.z
				var angle := a.slide(Vector3.UP).signed_angle_to(b.slide(Vector3.UP),Vector3.UP)
				bends.append(angle/(2*Traffic.Highway.STEP)*(-1 if node.name==&"Traffic" else 1))
			speed = (poses.size()-1)*Traffic.Highway.STEP/period
			# The motorway is a long, narrow corridor. A sphere around
			# its midpoint would update all vehicles up at the castle.
			corridor = AABB(poses[0].origin,Vector3.ZERO)
			for pose: Transform3D in poses:
				corridor = corridor.expand(pose.origin)
			traffic_area = corridor.grow(FAR)
			if node.name==&"Traffic":
				var cars := rig.get_child_count()
				for i in cars:
					oncoming.append(rig.get_child(i))
					spacing.append((i+.29*sin(i*1.72))/cars)
					lanes.append(Vector3.RIGHT*Traffic.Highway.lane(2-i%3,true))
		elif node.name==&"Railway":
			reach = 650*650
		elif size!=Vector3.ZERO:
			reach = 115*115
		key = channel

	func passing_lane(gate: Vector3) -> Site:
		return Site.new(rig,key,Traffic.passing_lane(poses,gate))

	func sample_pose(p: float) -> Transform3D:
		var j := mini(floori(p),poses.size()-2)
		var a: Transform3D = poses[j]
		var b: Transform3D = poses[j+1]
		# Straight motorway segments need no rotation decomposition.
		if a.basis==b.basis:
			return Transform3D(a.basis,a.origin.lerp(b.origin,p-j))
		return a.interpolate_with(b,p-j)

	# Use absolute route distance, including for network snapshots,
	# so a stopped vehicle holds its angle and seeking is repeatable.
	func wheels(node: GeometryInstance3D, p: float, distance: float, truck: bool, bus := false) -> void:
		var j := clampi(floori(p),0,bends.size()-2)
		var bend := lerpf(bends[j],bends[j+1],p-j)
		var roll := distance/(.51 if truck else .331)
		var steering := bend*(6.09 if bus else (7.81 if truck else 2.8))
		node.set_instance_shader_parameter(&"wheel_travel",Vector2(fposmod(roll,TAU),clampf(steering,-.7,.7)))

class Contact:
	var site: Site
	var motor: Convoy.Vehicle
	var separation := Vector3.ZERO
	var vehicle: Node3D
	var inverse: Transform3D
	var inverse_ready: bool
	var half: Vector3
	var response: Vector3 # speed factor, side thrust, yaw impulse
	var channel: int

	# Match the speed of a rear bumper and separate on a sideswipe.
	# Limit the relative velocity instead of adding an impulse each tick.
	func deflect(velocity: Vector3, mirror: bool) -> Vector3:
		var forward := vehicle.basis.z.slide(Vector3.UP).normalized()
		if mirror:
			forward.x *= -1
		var side := forward.cross(Vector3.UP)*(-response.y if mirror else response.y)
		var closing := velocity.dot(forward)-motor.speed
		if response.z<0 and closing>0:
			velocity -= forward*closing*1.08
		return velocity+side*maxf(0,3.8-velocity.dot(side))

class Passage:
	var site: Site
	var origin := Vector3.INF
	var surface := 0
	var damp_deck := Vector3.INF
	var slurry := Vector3.INF
	var until := {}

var sites: Array[Site] = []
var nearby: Array[Site] = []
var last_positions := PackedVector3Array()
var events := PackedFloat64Array()
var blocks: Array[Contact] = []
var anchors := PackedVector3Array()
var count := 0
var cooldown := {}
var reaction := Reaction.new()
var washing: Site
var booths: Array[Mist] = []
var opposite: Site
var railway: Site
var sailing: Sailing
var gantries: Array[Node] = []
var hidden_gantry: Node3D
var projected := false
var previous_time := 0.0
var convoy := Convoy.new()
var drivers := PackedVector3Array()
var spans := PackedVector3Array()
var widths := PackedVector3Array()

var elapsed := 0.0
var traffic_time := -1.0
var enabled := true
var weather: Weather
var guest := false
# Stagger distant wheel uploads across physics steps. Wheel angles are
# absolute, so the first close-up is exact even after a camera switch.
var wheel_phase := 0
var focus := Vector3.INF
var wash := Paint.new()
var whistle_sound := Sound.new()
var shared
var root: Node3D
const FLASH_TIME := .19
var flash_until := REST
var radar_inside: Site
var flash_lens: Node3D
var welders: Array[Node3D] = []
var focus_kmh := 0.0
var driftwood := preload("driftwood.gd").new()
var loader := preload("log_loader.gd").new()
var loader_night := false
var farm_drive := preload("farm_drive.gd").new()
var classic_art := false

func use_classic_art() -> void:
	classic_art = true
	preload("classic_traffic.gd").apply($Diorama)
	for rig in [$Diorama/Paint/Mist,$Diorama/Wash/Mist]:
		rig.use_classic_art()

func build(level, course) -> void:
	name = "Attractions"
	kind = KIND
	level.add_child(self)
	var frame := Workshop.pivot(self,"Diorama")
	frame.scale.y = Y
	preload("street.gd").new(frame,course).build()
	preload("country.gd").new(frame,course).build()
	preload("industry.gd").new(frame,course).build()
	# The shader projects elevation relative to the car on steep slopes.
	for model: MeshInstance3D in frame.find_children("*","MeshInstance3D",true,false):
		model.extra_cull_margin = maxf(model.extra_cull_margin,18)
	# Also pose the joints in the saved editor scene.
	setup_model()
	move(0.0,0.0)

func setup_model() -> void:
	root = $Diorama
	cooldown.clear()
	reaction.clear()
	sites.clear()
	welders.clear()
	booths.clear()
	projected = false
	nearby.clear()
	last_positions.clear()
	var channels := 0
	for rig: Node3D in root.get_children():
		var site := Site.new(rig,channels)
		sites.append(site)
		if rig.name==&"Traffic":
			opposite = site
		elif rig.name==&"Railway":
			railway = site
		if rig.name in [&"Paint",&"Wash"]:
			booths.append(rig.get_node("Mist"))
		if site.obstacle==27:
			for i in 6:
				welders.append(rig.get_node("Arm%d/Elbow/Sparks"%i))
		if site.obstacle==29:
			washing = site
		if site.size!=Vector3.ZERO:
			channels += 1
		elif rig.name==&"Herd":
			channels += 4
	convoy.setup(sites)
	events.resize(channels)
	assert(channels==CHANNELS)
	events.fill(REST)

func _local(p: Vector3) -> Vector3:
	return Vector3(-p.x if mirror else p.x,p.y/Y,p.z)

func _driver(node: Node3D, box: AABB) -> void:
	var reflect := Vector3(-1 if mirror else 1,1,1)
	var axes := planar(node.transform)
	drivers.append(_local(node.position)+axes*box.get_center().slide(Vector3.UP)*reflect)
	spans.append(axes.z*reflect*(box.size.z*.5))
	widths.append(axes.x*reflect*(box.size.x*.5))

func driver_extent(i: int, side: Vector3, along: Vector3) -> Vector2:
	if i>=spans.size():
		return Vector2(1,2.4)
	return Vector2(absf(spans[i].dot(side))+absf(widths[i].dot(side)),
			absf(spans[i].dot(along))+absf(widths[i].dot(along)))

func prepare_view(drive) -> void:
	loader_night = drive.german_lights!=null
	weather = drive.weather
	enabled = weather.enabled
	guest = weather.replicated
	var race = drive.race
	# The scenery clock holds its last grid sample until race time
	# catches up. Keep road traffic moving from the instant of green.
	traffic_time = -1.0
	if race.state==race.RUNNING or race.state==race.RESULTS:
		traffic_time = race.grid_motion+race.time+race.finish_age
	var field = race.field
	focus = _local(drive.car.position)
	focus_kmh = absf(drive.car.classic_speed() if drive.car.handling else drive.car.linear_velocity.length())*3.6
	drivers.clear()
	widths.clear()
	spans.clear()
	_driver(drive.car,drive.footprint)
	if field and field.course==get_parent():
		if field.duel_car:
			var body = field.duel_field.bodies[0] if field.duel_field else field.bodies[1]
			_driver(field.duel_car,body.bounds)
		if field.duel_field:
			field = field.duel_field
		for i in range(field.first_cpu,field.cars.size()):
			_driver(field.cars[i],field.bodies[i].bounds)
		if race.focus>0 and race.focus<field.cars.size():
			focus = _local(field.cars[race.focus].position)
			focus_kmh = absf(field.effects[race.focus].measured_speed)*3.6
	# Paint is calculated from the cab's actual occupancy, independently
	# of invulnerability, finish parades or who controls the steering.
	var end: bool = race.state==race.RESULTS or race.state==race.MENU
	wash.apply(drive.car.shell,_local(drive.car.position),root,elapsed,end,guest)
	if field and field.course==get_parent():
		for i in range(field.first_cpu,field.cars.size()):
			wash.apply(field.cars[i].get_child(0),_local(field.cars[i].position),root,elapsed,end,guest)

# The race can switch obstacles off after loading the scene and before
# the next animation frame. Ignore any traffic boxes from the old frame.
func traffic_active() -> bool:
	return enabled and not guest and weather and weather.enabled and not weather.replicated

func project_spray(camera: Camera3D, view: Transform3D, night: bool) -> void:
	for booth in booths:
		booth.project(camera,view,elapsed,night)

# The opposite carriageway and the trains have no contacts or network
# state. Once a race camera takes over, sample them at display time only.
# A camera cut can then reveal the current pose even between two ticks.
func project_scenery(camera: Camera3D, view: Transform3D, planes: Array[Plane], fraction: float) -> void:
	if not projected:
		projected = true
		sailing = get_node_or_null("../Terrain/Sailing") as Sailing
		gantries = get_node("../Terrain/Environment").find_children("Schilderbruecke_*","MeshInstance3D",false,false)
		if sailing:
			sailing.set_process(false)
		opposite.rig.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		railway.rig.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_clear_view(camera)
	if not camera:
		opposite.rig.hide()
		railway.rig.hide()
		return
	if planes.is_empty():
		planes = camera.get_frustum()
	var frame := view*root.global_transform
	var clock := lerpf(previous_time,elapsed,fraction)
	if sailing:
		sailing.project(frame,planes,clock)
	var corridor := frame*opposite.corridor
	opposite.rig.visible = EffectView.intersects(planes,corridor.grow(ONCOMING_REACH))
	if opposite.rig.visible:
		_oncoming(opposite,clock,frame,planes)
	railway.rig.show()
	_trains(railway,clock,frame,planes)

# Hide only the overhead span between the chase camera and the car.
# All gantries cross the eastbound carriageway at right angles.
func _clear_view(camera: Camera3D) -> void:
	var blocked: Node3D
	if camera and absf(focus.z-18)<34 and camera.position.y-focus.y*Y>6:
		var eye := camera.position.x*(-1 if mirror else 1)
		for span: MeshInstance3D in gantries:
			var x := span.get_aabb().get_center().x
			if (x-eye)*(x-focus.x)<=0:
				blocked = span
				break
	if blocked!=hidden_gantry:
		if hidden_gantry:
			hidden_gantry.show()
		if blocked:
			blocked.hide()
		hidden_gantry = blocked

func move(time: float, _dt: float, _contact_time := NAN) -> void:
	if time<elapsed:
		cooldown.clear()
		flash_until = REST
		radar_inside = null
	previous_time = elapsed if time>=elapsed and time-elapsed<.3 else time
	elapsed = time
	count = 0
	var clock := time if enabled else 0.0
	Course.update_bridge(get_parent(),clock)
	var beat := floori(time*8)
	# Only animate contact rigs near racers. The two purely visual
	# fleets use the camera independently of this proximity check.
	# The smallest range exceeds the maximum hit distance by 77 metres.
	# Rebuild immediately on a reset, teleport or change of field.
	if _changed():
		nearby.clear()
		for site in sites:
			var distance := 0.0 if drivers.is_empty() else INF
			for driver in drivers:
				if site.speed>0:
					if site.traffic_area.has_point(driver):
						distance = 0.0
						break
				else:
					distance = minf(distance,driver.distance_squared_to(site.station))
			# Allow 36 m before rebuilding this list plus the 38 m
			# broad-phase radius used by _hit.
			site.probe = distance<75*75
			if distance<site.reach:
				nearby.append(site)
		# A reset or a spectator cut can skip the frame on which a car
		# leaves the speed trap. Re-arm it when it leaves the active set.
		if radar_inside and not nearby.has(radar_inside):
			radar_inside = null
		last_positions = drivers.duplicate()
	wheel_phase = (wheel_phase+1)%6
	var moved := false
	for site in nearby:
		if site.speed>0 and site!=opposite:
			site.rig.visible = enabled
			if enabled and not moved:
				moved = true
				convoy.advance(self,traffic_time if traffic_time>=0 else time)
				if not guest:
					for v in convoy.vehicles:
						_box(v.site,v.node.transform,Vector3.UP*v.size.y*.5,v.size,Vector3.ZERO,-1,v.node,v)
			continue
		var t := fposmod(time,site.period)
		if site.size!=Vector3.ZERO:
			_loose(site)
			continue
		if site.flash:
			site.flash.visible = enabled and t<site.warning and beat%2==0
		_animate(site,time,t,clock)
		site.clock = t

func update_wheels(slot: int, position: Vector3) -> bool:
	return drivers.is_empty() or slot%6==wheel_phase or position.distance_squared_to(focus)<120*120

func _changed() -> bool:
	# Empty stretches of the lakeshore are valid cached results too.
	if drivers.size()!=last_positions.size() or (drivers.is_empty() and nearby.is_empty()):
		return true
	for i in drivers.size():
		if drivers[i].distance_squared_to(last_positions[i])>36*36:
			return true
	return false

func _animate(site: Site, time: float, t: float, clock: float) -> void:
	var rig := site.rig
	var f := t/site.period
	var hw := site.width*0.5
	match rig.name:
		&"Traffic":
			if not projected:
				_oncoming(site,time)
		&"Radar",&"TownRadar":
			if focus.is_finite():
				var p := rig.transform.inverse()*focus
				var town := rig.name==&"TownRadar"
				var inside := absf(p.x)<hw and absf(p.z-(0 if town else 8))<2
				if inside and radar_inside!=site:
					radar_inside = site
					# Ignore float roundoff when projecting exactly 55 km/h.
					if time>flash_until+2 and (not town or (focus_kmh>55 and not is_equal_approx(focus_kmh,55.0))):
						flash_lens = rig.get_node("Flash")
						flash_until = time+FLASH_TIME
				elif not inside and radar_inside==site:
					radar_inside = null
			var lens := rig.get_node("Flash") as Node3D
			lens.visible = lens==flash_lens and time<flash_until
		&"Excavator":
			rig.get_node("Boom").rotation.x = 0.32*sin(TAU*f)
			rig.get_node("Boom/Bucket").rotation.x = 0.51*cos(TAU*f)
		&"TownHall":
			rig.get_child(0).rotation.z = -1.05-time*TAU/(site.period*12)
			rig.get_child(1).rotation.z = 0.53-TAU*f
		&"Delivery":
			for i in 4:
				var keg := rig.get_node("Keg%d"%i) as Node3D
				var dt := t-site.warning-i*0.64
				keg.visible = enabled and dt>=0 and dt<3
				if keg.visible:
					keg.position = Vector3(lerpf(-hw-2,hw+3,dt/3),0.96,i*2.85-4.1)
					keg.basis = Basis(Vector3.BACK,-keg.position.x)*Workshop.FACE
					_box(site,keg.transform,Vector3.ZERO,Vector3(1.82,1.98,1.82),Vector3(0.86,5.1,-0.45))
		&"Tanker":
			var poses := farm_drive.pose(t if enabled else 11.0)
			var tractor := rig.get_node("Tractor") as Node3D
			var trailer := rig.get_node("Trailer") as Node3D
			tractor.transform = poses[0]
			trailer.transform = poses[1]
			var blink := enabled and (t<1.6 or t>24 or t>3.7 and t<7.7) and fposmod(t,.76)<.38
			preload("tanker.gd").animate(rig,poses[4],poses[3],blink)
			var push := Vector3(.58,-4.5,.43)
			_box(site,tractor.transform,Vector3(0,1.72,1.58),Vector3(2.64,3.45,5.35),push)
			_box(site,trailer.transform,Vector3(0,1.56,-.4),Vector3(2.8,3.12,6.1),push)
			_box(site,trailer.transform,Vector3(0,.8,3.72),Vector3(.55,.45,2.16),push)
			var pool := rig.get_node("Slurry") as Node3D
			pool.visible = enabled and farm_drive.wet(t)
			pool.position = Vector3(2.5,.153,-1.5)
			pool.rotation.x = .068
			pool.scale.z = Course.MAP_SCALE
		&"Birds":
			var distance := 32.0
			for driver in drivers:
				distance = minf(distance,driver.distance_to(site.station))
			preload("hens.gd").move(rig,time,distance)
		&"Herd":
			for i in 4:
				var cow := rig.get_node("Cow%d"%i) as Node3D
				var age := time-_event(site.key+i)
				preload("cattle.gd").cross(cow,i,time,t-site.warning,age,hw,enabled)
				if age>4:
					_box(site,cow.transform,Vector3(.26,.9,0),Vector3(2.83,1.63,.93),Vector3(.68,0,0),site.key+i)
		&"Tedder":
			var rotor := rig.get_node("Rotor") as Node3D
			rotor.rotation.y = f*TAU
			rotor.position.y = 1.31 if enabled else 3.91
			for i in 4:
				var tine := rotor.transform*Transform3D(Basis(Vector3.UP,PI*i/2),Vector3.ZERO)
				_box(site,tine,Vector3(4.21,-0.45,0),Vector3(3.12,1.21,0.48),Vector3(0.88,-1.2,2.4))
		&"Logs":
			var trunk := driftwood.move(rig,time,enabled,hw)
			if trunk:
				_box(site,trunk.transform,Vector3.ZERO,Vector3(1.61,6.82,1.61),Vector3(.81,-4.23,.67))
		&"Hay":
			var prop := rig.get_child(0) as Node3D
			var a := clampf((t-site.warning)/4.3,0,1) if enabled else 0.0
			prop.position = Vector3(lerpf(hw+3,-hw-3,a),1.39,0)
			prop.basis = Basis(Vector3.BACK,-prop.position.x/prop.position.y)*Workshop.FACE
			_box(site,prop.transform,Vector3.ZERO,Vector3(2.78,2.35,2.78),Vector3(.81,-4.23,.67))
		&"Loader":
			var machine := rig.get_node("Machine") as Node3D
			var loaded := loader.move(rig,t,enabled,loader_night,focus)
			var fork := machine.get_node("Fork") as Node3D
			# Include the outer tyre treads and the linkage between the
			# chassis and fork. Only the timber projects beyond the tines.
			_box(site,machine.transform,Vector3(0,1.83,0),Vector3(5.3,3.66,2.92),Vector3.ZERO)
			_box(site,machine.transform,Vector3(-3,1.24,0),Vector3(.88,1.1,1.72),Vector3.ZERO)
			var carriage := machine.transform*fork.transform
			_box(site,carriage,Vector3(-4.1,1.2,0),Vector3(1.74,1.94,2.16),Vector3.ZERO)
			if loaded:
				_box(site,carriage,loader.LOAD+Vector3.UP*.33,Vector3(1.52,1.42,4.55),Vector3.ZERO)
		&"Bridge":
			# Rotate around the hinge without shortening the contact plane.
			var angle := Course.bridge_angle(clock)
			rig.get_node("Deck").basis = Basis(Vector3.RIGHT,angle).scaled_local(Vector3(1,1,1/cos(angle)))
		&"Portcullis":
			var grid := rig.get_node("Grid") as Node3D
			var drop := smoothstep(site.warning,site.warning+0.63,t)*(1-smoothstep(3,4.1,t)) if enabled else 0.0
			grid.position.y = 6.61-6.12*drop
			_box(site,grid.transform,Vector3.UP*2,Vector3(site.width,4,0.6),Vector3(0.48,0,0))
		&"Rockfall":
			_rockfall(site,t if enabled else 0.0)
		&"Railway":
			_train(site,time,f)
		&"Waterwheel":
			rig.get_node("Rotor").rotation.x = TAU*f
			rig.get_node("Spray").position = Vector3(0,-6.47+0.51*sin(27*time),3.16)
		&"Grapple":
			var load := rig.get_node("Load") as Node3D
			var a := smoothstep(site.warning,site.warning+4,t)*(1-smoothstep(7,11,t)) if enabled else 0.0
			load.position = Vector3(lerpf(-hw-2,hw+2,a),1.33+4.46*smoothstep(6,7,t)*(1-smoothstep(10.3,11,t)),0)
			load.rotation.z = sin(a*TAU)*0.14
			var point := load.transform*Vector3.UP*5
			rig.get_node("Cable").position = point.lerp(Vector3(point.x,12,0),0.5)
			rig.get_node("Cable").scale.y = 12-point.y
			rig.get_node("Shadow").position.x = load.position.x
			_box(site,load.transform,Vector3.ZERO,Vector3(3.93,1.59,10.36),Vector3(0.64,4,0.45))
		&"Production":
			_factory(site,time,t)
		&"Wash",&"CowBrushes":
			for side: int in [-1,1]:
				rig.get_node("Brush%d"%side).rotation.y = side*time*8.1
		&"Inspection":
			for i in Workshop.SIGNS.size():
				rig.get_node("Message%d"%i).visible = i==floori(time/site.period)%Workshop.SIGNS.size()

func _rockfall(site: Site, t: float) -> void:
	var rock := site.rig.get_node("Boulder") as Node3D
	var mark := site.rig.get_node("Shadow") as Node3D
	var fall := maxf(0,t-site.warning)
	var rebound := clampf((fall-1.52)/.67,0,1)
	var height := maxf(0,11.3-4.9*fall*fall)+4*2.15*rebound*(1-rebound)
	rock.visible = fall>0 and fall<3.96
	mark.visible = rock.visible
	if not rock.visible:
		return
	rock.position = Vector3(-8.1+4.16*fall,.97+height,0)
	rock.rotation.z = -4.16*fall
	mark.position.x = rock.position.x
	mark.scale = Vector3.ONE*clampf(1-height*.07,.23,1)
	# After the first bounce it rolls clear without a second impact.
	if fall<1.52:
		_box(site,rock.transform,Vector3.ZERO,Vector3.ONE*2,Vector3.ZERO)

func _oncoming(site: Site, time: float, frame := Transform3D.IDENTITY, planes: Array[Plane] = []) -> void:
	var progress := time/site.period
	for i in site.oncoming.size():
		# Bounded variation keeps every lane in order, even after
		# many laps. Vehicle zero still reaches the radar at 8 s.
		var drift := 6.0*sin((time-8)*.26+i*2.37)
		var phase := site.lead-progress*(1.0+.29*(i%3))-site.spacing[i]+drift/(site.period*site.speed)
		var p := fposmod(phase,1.0)*(site.poses.size()-1)
		var vehicle := site.oncoming[i]
		if not planes.is_empty():
			var sample: Transform3D = site.poses[floori(p)]
			vehicle.visible = EffectView.sphere(planes,frame*sample.origin,ONCOMING_REACH)
			if not vehicle.visible:
				continue
		var tr := site.sample_pose(p).translated_local(site.lanes[i])
		var previous := vehicle.position
		vehicle.transform = tr
		if projected or update_wheels(i,tr.origin):
			site.wheels(vehicle,p,-p*Traffic.Highway.STEP,i%3==0)
		if not projected and previous.distance_squared_to(tr.origin)>30*30 and vehicle.is_inside_tree():
			vehicle.reset_physics_interpolation()

func _trains(site: Site, time: float, frame := Transform3D.IDENTITY, planes: Array[Plane] = []) -> void:
	Rail.run(site.rig.get_meta("rail_path"),site.rig,time,site.period,false,frame,planes)
	Rail.run(site.rig.get_meta("return_path"),site.rig,time,site.period,true,frame,planes)

func _train(site: Site, time: float, f: float) -> void:
	if not projected:
		_trains(site,time)
	var path: Curve3D = site.rig.get_meta("rail_path")
	var gap := (path.get_baked_length()+Rail.TAIL)/Rail.FLEET
	var whistle := fposmod(Rail.CROSSING-Rail.START,gap)*site.period/gap
	if site.clock>=0 and site.clock<whistle and f*site.period>=whistle \
			and focus.distance_squared_to(path.sample_baked(Rail.CROSSING))<148*148:
		whistle_sound.play(self,site.rig.get_meta("rail_sound",null))

func _factory(site: Site, time: float, t: float) -> void:
	for i in 6:
		var arm := site.rig.get_node("Arm%d"%i) as Node3D
		var side := 1 if i>=3 else -1
		var cycle := fposmod(t+site.period-0.48*(i%3),site.period)
		var out := smoothstep(site.warning,site.warning+0.88,cycle)*(1-smoothstep(2.52,3.54,cycle))
		if not enabled or i%3!=1:
			out = 0.0
		# Aim at the roof on the roller bed. Blend back to the original
		# sweep before the welding head reaches the edge of the road.
		var sweep := smoothstep(0,.45,out)
		arm.rotation.y = side*lerpf(.475,1.42-2.87*out,sweep)
		var elbow := arm.get_node("Elbow") as Node3D
		var pitch := 0.31+sin(cycle*TAU/site.period)*0.19+0.32*out
		elbow.rotation.x = lerpf(.17,pitch,sweep)
		var tip := arm.transform*elbow.transform*welders[i].position
		var roof := wrapf(tip.z-time*3.4+.27,-4.5,4.5)
		welders[i].visible = out<=0 and absf(roof)<.76 and int(29*time+i*3)%9<=3
		_box(site,arm.transform*elbow.transform,Vector3(0,-0.8,4.15),Vector3(1.11,1.62,1.24),Vector3(0.84,side*-4.36,side*0.42))
	for i in 12:
		var row := site.rig.get_node("Chassis%d"%i) as Node3D
		var before := row.position.z
		row.position.z = fposmod(i*9+time*3.4,54)-27
		if absf(row.position.z-before)>30 and row.is_inside_tree():
			row.reset_physics_interpolation()

func _event(channel: int) -> float:
	return shared.events[channel] if shared else events[channel]

# Pivot about the front edge of the rubber foot. At rest the foot and
# the lens touch the asphalt. No new bodies or replicated transforms:
# the event timestamp also reproduces a settled board for a late view.
func _fallen_marker(prop: Node3D,site: Site,age: float) -> void:
	var road := Basis(Vector3.RIGHT,prop.get_meta("pitch",0.0))
	var t := minf(age/.43,1.0)
	var bounce := clampf((age-.43)/.23,0,1)
	var angle := (PI*.5+atan2(.425-.19,2.71))*(.62*t+.38*t*t)
	angle -= .12*4*bounce*(1-bounce)
	var slide := 1.0-pow(1.0-minf(age/.83,1.0),2)
	var skew := site.side*(.21+.047*(site.key%4))*slide
	var heading := Basis(Vector3.UP,skew)
	var offset := heading*Vector3.FORWARD*(.88*slide)
	var turn := Basis(Vector3.RIGHT,-angle)
	var toe := Vector3.FORWARD*.425
	var pivot := offset+heading*(toe-turn*toe)
	prop.transform = Transform3D(road*heading*turn,road*pivot)

func _loose(site: Site) -> void:
	var stamp := _event(site.key)
	var age := elapsed-stamp
	var rig := site.rig
	var prop := rig.get_child(0) as Node3D
	if not enabled:
		if not rig.visible:
			return
		rig.visible = false
		return
	rig.visible = true
	if site.obstacle==1:
		if stamp!=REST and age>=0:
			# Stationary panels need no transform notification to their
			# children. Seeking backwards still restores any earlier pose.
			var phase := minf(age,.83)
			if site.clock!=phase:
				_fallen_marker(prop,site,phase)
				site.clock = phase
			return
		if site.clock!=REST:
			prop.transform = Transform3D(Basis(Vector3.RIGHT,prop.get_meta("pitch",0.0)),Vector3.ZERO)
			site.clock = REST
	if rig.name==&"Door1":
		var flour := rig.get_node("Flour") as Node3D
		flour.visible = age>0 and age<0.92
		if flour.visible:
			flour.position = Vector3(0,1.4+age*2.6,-age*6)
			flour.scale = Vector3.ONE*(0.78+age*3.1)
	if age>=0 and age<5:
		site.flying = true
		if age>=1.13:
			prop.hide()
			return
		for i in prop.get_child_count():
			var joint := prop.get_child(i) as Node3D
			var a := age*(1+0.077*i)
			var side := site.side if site.side else signf(i-3.5)
			joint.position = Vector3(side*a*5,12*a*(1.22-a),-a*9)
			joint.rotation = Vector3(a*(3+i),a*3,a*side*1.9)
		return
	if site.flying:
		site.flying = false
		prop.show()
		for piece in prop.get_children():
			piece.transform = Transform3D.IDENTITY
	if rig.name.begins_with("Bin"):
		prop.position.z = 2.71*sin(elapsed+site.key)
	_box(site,prop.transform,Vector3.UP*site.size.y*0.5,site.size,
		Vector3(0.97,0.73*site.side,0.12*site.side),site.key)

# Contact geometry is given in model space, before mirroring or the
# vertical map compression. Reuse boxes; no rigid bodies or extra raycasts.
func _box(site: Site, pose: Transform3D, at: Vector3, size: Vector3, impulse: Vector3,
		channel := -1, vehicle: Node3D = null, motor: Convoy.Vehicle = null) -> void:
	if not enabled or guest or not site.probe:
		return
	if count==blocks.size():
		blocks.append(Contact.new())
		anchors.append(Vector3.ZERO)
	# The broad phase runs once per racing car. Read the traffic
	# centre once per simulation tick, before any contact responses.
	anchors[count] = pose.origin if vehicle else site.station
	var block := blocks[count]
	block.site = site
	block.vehicle = vehicle
	block.motor = motor
	block.inverse_ready = vehicle==null
	if block.inverse_ready:
		block.inverse = (site.rig.transform*pose.translated_local(at)).affine_inverse()
	block.half = size*0.5
	block.response = impulse
	block.channel = channel
	count += 1

# Sphere against the roof rectangle in the car's local coordinates.
func _on_roof(local: Transform3D, hull: AABB) -> bool:
	var center := local.affine_inverse().origin
	var nearest := center.clamp(hull.position,hull.end)
	return center.y>=hull.end.y and center.distance_squared_to(nearest)<=1.0

func _hit(body: Node3D, at: Vector3, hull: AABB) -> Contact:
	var point := _local(at)
	var body_id := body.get_instance_id()
	if not cooldown.has(body_id):
		cooldown[body_id] = Passage.new()
	var visit: Passage = cooldown[body_id]
	if at.distance_squared_to(visit.origin)>100:
		visit.site = null
	if at.distance_squared_to(visit.damp_deck)>25*25:
		visit.damp_deck = Vector3.INF
	var orientation := Basis.IDENTITY
	var oriented := false
	for i in count:
		if point.distance_squared_to(anchors[i])>38*38:
			continue
		var block := blocks[i]
		var site := block.site
		if block.channel>=0 and elapsed-_event(block.channel)<4:
			continue
		if not oriented:
			orientation = planar(body.transform)
			if mirror:
				orientation = orientation.scaled(Vector3(-1,1,1))
			oriented = true
		# The AI needs dimensions and speeds even for distant traffic.
		# Only construct its collision transform near an actual racer.
		if not block.inverse_ready:
			var pose := block.vehicle.transform.translated_local(Vector3.UP*block.half.y)
			block.inverse = (site.rig.transform*pose).affine_inverse()
			block.inverse_ready = true
		var local := block.inverse*Transform3D(orientation,point)
		if site.obstacle==21:
			if not _on_roof(local,hull):
				continue
		elif not (local*hull).intersects(AABB(-block.half,block.half*2)):
			continue
		if site.obstacle==17:
			# Test the car axes too, so a diagonal near miss is not a hit.
			if not (local.affine_inverse()*AABB(-block.half,block.half*2)).intersects(hull):
				continue
			# The loader can return to a stationary car. Its timed guard
			# covers all parts of one crossing without requiring a drive-away.
			if elapsed<visit.until.get(site,REST):
				continue
			visit.until[site] = elapsed+4
			visit.surface = Course.MATERIALS.mud
			hits += 1
			return block
		if block.vehicle:
			if not traffic_active():
				continue
			# The mesh faces +Z, so local +X points towards the median.
			var bounds := local*hull
			var center := bounds.get_center()
			var depth := block.half+bounds.size*.5-center.abs()
			var side := -1.0 if center.x>=0 else 1.0
			var longitudinal := depth.z<depth.x
			var shift := Vector3(0,0,signf(center.z)*depth.z) if longitudinal else Vector3(-side*depth.x,0,0)
			block.separation = (block.vehicle.basis*shift).slide(Vector3.UP)
			if mirror:
				block.separation.x *= -1
			if not longitudinal:
				if shared:
					var slot := convoy.vehicles.find(block.motor)
					shared.convoy.shove(shared.convoy.vehicles[slot],side)
				else:
					convoy.shove(block.motor,side)
			block.response = Vector3(0,side,-1 if longitudinal and center.z<0 else 0)
			if elapsed>=visit.until.get(block.vehicle,REST):
				hits += 1
			visit.until[block.vehicle] = elapsed+1.82
			return block
		var until: float = visit.until.get(site,REST)
		if not site.obstacle:
			visit.until[site] = elapsed+1.82
		if visit.site==site:
			continue
		if site.obstacle:
			visit.site = site
			visit.origin = at
		if elapsed<until:
			continue
		if site.obstacle==27:
			visit.until[site] = elapsed+10
		elif site.obstacle in [10,13,19,24]:
			visit.until[site] = elapsed+4
		if block.channel>=0:
			if shared:
				shared.events[block.channel] = elapsed
			else:
				events[block.channel] = elapsed
		hits += 1
		return block
	return null

func _start(action: Reaction, body: Node3D, site: Site, velocity: Vector3) -> void:
	var reflect := Vector3(-1 if mirror else 1,1,1)
	var axes := site.rig.basis
	action.start(site.obstacle,body.transform,axes.x*reflect,site.width)
	if site.obstacle==27:
		var local := site.rig.transform.affine_inverse()*_local(body.position)
		action.skid(velocity,-axes.z*reflect,local)

func _zone(level: Level, body: Node3D, at: Vector3, action: Reaction) -> bool:
	var visit: Passage = cooldown[body.get_instance_id()]
	var sample := level.surface_grid.contact(at,mirror,true)
	var code := int(sample.x) if absf(at.y-sample.y)<.8 else -1
	var id: int = SURFACES.get(code,0)
	if at.distance_squared_to(washing.station*Vector3(-1 if mirror else 1,Y,1))<14*14:
		var p := washing.rig.transform.inverse()*_local(at)
		if absf(p.x)<7 and absf(p.z)<6 and absf(p.y)<4:
			id = 29
			code = 29
	var previous := visit.surface
	if id==11:
		visit.slurry = at
	elif previous==Course.MATERIALS.slurry and at.distance_squared_to(visit.slurry)<1:
		# The pool may dry up and reappear underneath a parked car.
		return false
	visit.surface = code
	if not id or previous==code:
		return false
	if id==9:
		if visit.damp_deck.is_finite() or elapsed<visit.until.get(9,REST):
			return false
		visit.damp_deck = at
		visit.until[9] = elapsed+10
	# None of the surface or wash effects needs a sideways push.
	action.start(id,body.transform,Vector3.ZERO,0)
	hits += 1
	return true

func contact(car: Car, box: AABB, _axle_step := Vector3.INF) -> bool:
	var level := get_parent() as Level
	if not enabled or guest or reaction.active() or not level or not level.surface_grid \
			or car.systems.tick<car.systems.shield_until or car.systems.wrecked:
		return false
	var at := car.position-Vector3.UP*car.height
	var block := _hit(car,at,box)
	if not block:
		return _zone(level,car,at,reaction)
	if block.site.obstacle:
		_start(reaction,car,block.site,car.linear_velocity)
		return true
	if block.vehicle:
		car.position += block.separation
		car.linear_velocity = block.deflect(car.linear_velocity,mirror)
		return true
	var push := block.response
	var side := block.site.rig.basis.x
	if mirror:
		side.x *= -1
	car.linear_velocity = car.linear_velocity*Vector3(push.x,1,push.x)+side*push.y
	car.angular_velocity.y += -push.z if mirror else push.z
	return true

func rival(field, i: int, box: AABB) -> void:
	var level := get_parent() as Level
	if not enabled or guest or not level or not level.surface_grid or field.course!=level or field.guard[i]>0:
		return
	var action: Reaction = field.effects[i].reaction
	if not action or action.active():
		return
	var node: Node3D = field.cars[i]
	var block := _hit(node,node.position,box)
	if not block:
		_zone(level,node,node.position,action)
		return
	if block.site.obstacle:
		var axes: Basis = field._lane_axes(i)
		var velocity: Vector3 = -axes.z*field.speed[i]*field.motion_scale+axes.x*field.lateral[i]
		_start(action,node,block.site,velocity)
		return
	if block.vehicle:
		var axes: Basis = field._lane_axes(i)
		var forward := -axes.z.slide(Vector3.UP).normalized()
		field.lane[i] += block.separation.dot(axes.x)
		field.travel(i,block.separation.dot(forward))
		var velocity := block.deflect(forward*field.speed[i]*field.motion_scale+axes.x*field.lateral[i],mirror)
		field.speed[i] = velocity.dot(forward)/field.motion_scale
		field.lateral[i] = velocity.dot(axes.x)
		return
	var push := block.response
	field.speed[i] *= push.x
	field.lateral[i] += -push.y if mirror else push.y
	field.bodies[i].spin += -push.z if mirror else push.z

func _exit_tree() -> void:
	wash.restore_all()
