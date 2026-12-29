extends "../../tracks/moving.gd"
## A single Classic actor owns the fair, clockwork and factory. Joints and
## contact boxes are sampled from the same clock, including on LAN clients.
const Course = preload("course.gd")
const Level = preload("../../tracks/level.gd")
const Reaction = preload("reaction.gd")
const ACTIONS := {
	&"SausageCart":3,&"Door1":4,&"Ship":5,&"ChairSwing":6,&"Beer":7,&"Tanker":10,
	&"Herd":12,&"Tedder":13,&"Clock":17,&"Portcullis":19,&"Catapult":21,
	&"Knights":22,&"Grapple":24,&"Production":27,&"Wash":29
}
const SURFACES := {Course.MATERIALS.beer:9,Course.MATERIALS.slurry:11,
		Course.MATERIALS.wet_wood:16,Course.MATERIALS.mud:16,Course.MATERIALS.sawdust:26}
const Workshop = preload("workshop.gd")
const Fair = preload("fair.gd")
const Y := Workshop.Model.Y
const Paint = preload("spray.gd")
const Sound = preload("whistle.gd")
const KIND := 400
const CHANNELS := 55 # LAN timestamps, one per loose prop or startled cow
const FAR := 190.0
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

	func _init(node: Node3D, channel: int) -> void:
		rig = node
		obstacle = ACTIONS.get(node.name,0)
		if node.name.begins_with("Marker"):
			obstacle = 1
		elif node.name.begins_with("Bin"):
			obstacle = 2
		elif node.name.begins_with("Bench"):
			obstacle = 8
		station = rig.position
		width = node.get_meta("width")
		period = node.get_meta("period")
		warning = node.get_meta("warning")
		flash = node.get_node_or_null("Warning")
		size = node.get_meta("loose",Vector3.ZERO)
		side = node.get_meta("side",0.0)
		if node.name in [&"Traffic",&"FerrisWheel",&"Coaster",&"Railway"]:
			reach = 650*650
		elif size!=Vector3.ZERO:
			reach = 115*115
		key = channel

class Contact:
	var site: Site
	var inverse: Transform3D
	var half: Vector3
	var response: Vector3 # speed factor, side thrust, yaw impulse
	var channel: int

class Passage:
	var site: Site
	var origin := Vector3.INF
	var surface := 0
	var beer := Vector3.INF
	var slurry := Vector3.INF
	var until := {}

var sites: Array[Site] = []
var nearby: Array[Site] = []
var last_positions := PackedVector3Array()
var events := PackedFloat64Array()
var blocks: Array[Contact] = []
var count := 0
var cooldown := {}
var reaction := Reaction.new()
var washing: Site
var drivers := PackedVector3Array()
var elapsed := 0.0
var enabled := true
var guest := false
var focus := Vector3.INF
var wash := Paint.new()
var chimes := Sound.new()
var shared
var root: Node3D
var last_beat := -1
var flash_until := REST

func build(level, course) -> void:
	name = "Attractions"
	kind = KIND
	level.add_child(self)
	var frame := Workshop.pivot(self,"Diorama")
	frame.scale.y = Y
	preload("street.gd").new(frame,course).build()
	Fair.new(frame,course).build()
	preload("country.gd").new(frame,course).build()
	preload("industry.gd").new(frame,course).build()
	# Also pose the joints in the saved editor scene.
	setup_model()
	move(0.0,0.0)

func setup_model() -> void:
	root = $Diorama
	cooldown.clear()
	reaction.clear()
	sites.clear()
	nearby.clear()
	var channels := 0
	for rig: Node3D in root.get_children():
		var site := Site.new(rig,channels)
		sites.append(site)
		if site.obstacle==29:
			washing = site
		if site.size!=Vector3.ZERO:
			channels += 1
		elif rig.name==&"Herd":
			channels += 4
	events.resize(channels)
	assert(channels==CHANNELS)
	events.fill(REST)

func _local(p: Vector3) -> Vector3:
	return Vector3(-p.x if mirror else p.x,p.y/Y,p.z)

func prepare_view(drive) -> void:
	enabled = drive.weather.enabled
	guest = drive.weather.replicated
	var race = drive.race
	var field = race.field
	focus = _local(drive.car.position)
	drivers.clear()
	drivers.append(focus)
	if field and field.course==get_parent():
		if field.duel_car:
			drivers.append(_local(field.duel_car.position))
		if field.duel_field:
			field = field.duel_field
		for i in range(field.first_cpu,field.cars.size()):
			drivers.append(_local(field.cars[i].position))
		if race.focus>0 and race.focus<field.cars.size():
			focus = _local(field.cars[race.focus].position)
	# Paint is calculated from the cab's actual occupancy, independently
	# of invulnerability, finish parades or who controls the steering.
	var end: bool = race.state==race.RESULTS or race.state==race.MENU
	wash.apply(drive.car.shell,drivers[0],root,elapsed,end,guest)
	if field and field.course==get_parent():
		for i in range(field.first_cpu,field.cars.size()):
			wash.apply(field.cars[i].get_child(0),_local(field.cars[i].position),root,elapsed,end,guest)

func move(time: float, _dt: float, _contact_time := NAN) -> void:
	if time<elapsed:
		cooldown.clear()
	elapsed = time
	count = 0
	var clock := time if enabled else 0.0
	Course.update_bridge(get_parent(),clock)
	var beat := floori(time*8)
	# All scenery is visible, but only animate moving joints near racers.
	# The smallest range exceeds the maximum hit distance by 77 metres.
	# Rebuild immediately on a reset, teleport or change of field.
	if _changed():
		nearby.clear()
		for site in sites:
			var distance := 0.0 if drivers.is_empty() else INF
			for driver in drivers:
				distance = minf(distance,driver.distance_squared_to(site.station))
			# Allow 36 m before rebuilding this list plus the 38 m
			# broad-phase radius used by _hit.
			site.probe = distance<75*75
			if distance<site.reach:
				nearby.append(site)
		last_positions = drivers.duplicate()
	for site in nearby:
		var t := fposmod(time,site.period)
		if site.size!=Vector3.ZERO:
			_loose(site,beat)
			continue
		if site.flash:
			site.flash.visible = enabled and t<site.warning and beat%2==0
		_animate(site,time,t,clock)
		site.clock = t
	last_beat = beat

func _changed() -> bool:
	if nearby.is_empty() or drivers.size()!=last_positions.size():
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
			var poses: Array = rig.get_meta("poses")
			var lead: float = rig.get_meta("lead",1.0)
			var cars := rig.get_child_count()
			for i in rig.get_child_count():
				# Faster traffic passes in the lane beside the median.
				# Use elapsed time so a wrap never resets both lanes.
				var phase := time/site.period*(1.26 if i%2 else 1.0)
				var p := fposmod(lead-phase-(i+.29*sin(i*1.72))/cars,1.0)*(poses.size()-1)
				var j := floori(p)
				var tr: Transform3D = poses[j].interpolate_with(poses[j+1],p-j)
				var vehicle := rig.get_child(i) as Node3D
				var previous := vehicle.position
				vehicle.transform = tr.translated_local(Vector3(3.52 if i%2 else -4.37,0,0))
				if previous.distance_squared_to(vehicle.position)>30*30 and vehicle.is_inside_tree():
					vehicle.reset_physics_interpolation()
		&"Radar":
			if focus.is_finite():
				var p := rig.transform.inverse()*focus
				if absf(p.x)<hw and absf(p.z-8)<2 and time>flash_until+2:
					flash_until = time+0.12
			rig.get_node("Flash").visible = time<flash_until
		&"Excavator":
			rig.get_node("Boom").rotation.x = 0.32*sin(TAU*f)
			rig.get_node("Boom/Bucket").rotation.x = 0.51*cos(TAU*f)
		&"TownHall":
			rig.get_child(0).rotation.z = -1.05-time*TAU/(site.period*12)
			rig.get_child(1).rotation.z = 0.53-TAU*f
		&"FerrisWheel":
			var axle := rig.get_node("Base/Axle") as Node3D
			axle.rotation.z = TAU*f
			for i in 16:
				axle.get_child(i).rotation.z = -TAU*f
			axle.get_node("Star").visible = int(time*5)%4!=0
		&"Dodgems":
			rig.get_node("Pavilion/Circuit").rotation.y = -TAU*f
		&"Strongman":
			rig.get_node("Weight").position.y = 1+8.8*sin(PI*minf(1.0,t*0.7))
		&"Ship":
			var boat := rig.get_node("Longship") as Node3D
			boat.rotation.z = -1.12*cos(TAU*(t-site.warning)/site.period+PI/2) if enabled else -1.18
			# Two passes per cycle. The second descent also gets a full warning.
			if enabled and t>=site.period/2 and t<site.period/2+site.warning:
				site.flash.visible = floori(time*8)%2==0
			rig.get_node("Shadow").position.x = (boat.transform*Vector3.DOWN*13).x
			_box(site,boat.transform,Vector3.DOWN*13,Vector3(8.7,2.38,4.1),Vector3(0.46,-3.8,0.45))
		&"ChairSwing":
			var rotor := rig.get_node("Base/Rotor") as Node3D
			rotor.rotation.y = TAU*f
			rotor.position.y = 8.84 if enabled else 12.0
			if not site.probe:
				return
			for i in 16:
				var seat: Transform3D = rig.get_node("Base").transform*rotor.transform*rotor.get_child(i).transform
				if seat.origin.x> -hw-5:
					_box(site,seat,Vector3.DOWN*8.46,Vector3(1.82,1.12,1.64),Vector3(0.93,6,0.27))
		&"Carousel":
			rig.get_node("Stand/Horses").rotation.y = TAU*f
		&"Dragon":
			rig.get_node("Jaw").rotation.x = 0.31*cos(TAU*f)
		&"Coaster":
			for i in 4:
				var phase := f-i*0.017
				var p := Fair.coaster_point(phase)
				rig.get_node("Cart%d"%i).transform = Transform3D(Basis.looking_at(p-Fair.coaster_point(phase+0.001)),p)
		&"Beer":
			for i in 4:
				var keg := rig.get_node("Keg%d"%i) as Node3D
				var dt := t-site.warning-i*0.64
				keg.visible = enabled and dt>=0 and dt<3
				if keg.visible:
					keg.position = Vector3(lerpf(-hw-2,hw+3,dt/3),0.96,i*2.85-4.1)
					keg.basis = Basis(Vector3.BACK,-keg.position.x)*Workshop.FACE
					_box(site,keg.transform,Vector3.ZERO,Vector3(1.82,1.98,1.82),Vector3(0.86,5.1,-0.45))
		&"Tanker":
			var tractor := rig.get_node("Tractor") as Node3D
			var x := 2.5
			var z := ((t-5)*4+5)*Course.MAP_SCALE
			x += 9*(1-smoothstep(1,3,t)+smoothstep(8.8,11.8,t)) if enabled else 10.0
			tractor.position = Vector3(x,-0.108*z,z)
			tractor.rotation.x = 0.108
			_box(site,tractor.transform,Vector3(0,1.71,-2.62),Vector3(3.43,3.54,12.95),Vector3(0.58,-4.5,0.43))
			var pool := rig.get_node("Slurry") as Node3D
			pool.visible = enabled and t>=5 and t<10.8
			pool.position = Vector3(2.5,0.21,-1.5)
			pool.rotation.x = 0.108
			pool.scale.z = Course.MAP_SCALE
		&"Birds":
			var distance := 32.0
			for driver in drivers:
				distance = minf(distance,driver.distance_to(site.station))
			for i in rig.get_child_count():
				var bird := rig.get_child(i) as Node3D
				var lift := 1-smoothstep(7,25-i,distance)
				bird.position.y = -0.07*bird.position.z+(2.2+0.4*sin(time*11+i))*lift
				var wing := lerpf(-1.2,0.6*sin(time*20+i)-0.25,lift)
				bird.get_child(0).rotation.z = -wing
				bird.get_child(1).rotation.z = wing
		&"Herd":
			for i in 4:
				var cow := rig.get_node("Cow%d"%i) as Node3D
				var a := clampf((t-site.warning-i*0.78)/5,0,1) if enabled else 0.0
				var age := time-_event(site.key+i)
				var leap := clampf(age/0.85,0,1)
				cow.get_child(0).visible = age>=0 and age<1.6
				var x := lerpf(-hw-3.5,hw+3.5,a)+9.5*smoothstep(0,1,leap)*(1-smoothstep(2.4,4,age))
				var z := i*3.1-4.64
				cow.position = Vector3(x,0.06-0.09*z+3.46*sin(PI*leap),z)
				cow.rotation.z = 0.41*sin(TAU*leap)+0.05*sin(time*11+i)
				if age>4:
					_box(site,cow.transform,Vector3(0.24,1.34,0),Vector3(3.51,2,1.49),Vector3(0.68,0,0),site.key+i)
		&"Tedder":
			var rotor := rig.get_node("Rotor") as Node3D
			rotor.rotation.y = f*TAU
			rotor.position.y = 1.31 if enabled else 3.91
			for i in 4:
				var tine := rotor.transform*Transform3D(Basis(Vector3.UP,PI*i/2),Vector3.ZERO)
				_box(site,tine,Vector3(4.21,-0.45,0),Vector3(3.12,1.21,0.48),Vector3(0.88,-1.2,2.4))
		&"Hay",&"Logs":
			var hay := rig.name==&"Hay"
			var prop := rig.get_child(0) as Node3D
			var a := clampf((t-site.warning)/4.3,0,1) if enabled else 0.0
			prop.position = Vector3(lerpf(hw+3,-hw-3,a),1.39 if hay else 0.83,0)
			prop.basis = Basis(Vector3.BACK,-prop.position.x/prop.position.y)*Workshop.FACE
			var size := Vector3(2.78,2.35,2.78) if hay else Vector3(1.61,6.82,1.61)
			_box(site,prop.transform,Vector3.ZERO,size,Vector3(0.81,-4.23,0.67))
		&"Clock":
			_clock(site,t if enabled else 0.0,time)
		&"Bridge":
			# Rotate around the hinge without shortening the contact plane.
			var angle := Course.bridge_angle(clock)
			rig.get_node("Deck").basis = Basis(Vector3.RIGHT,angle).scaled_local(Vector3(1,1,1/cos(angle)))
		&"Portcullis":
			var grid := rig.get_node("Grid") as Node3D
			var drop := smoothstep(site.warning,site.warning+0.63,t)*(1-smoothstep(3,4.1,t)) if enabled else 0.0
			grid.position.y = 6.61-6.12*drop
			_box(site,grid.transform,Vector3.UP*2,Vector3(site.width,4,0.6),Vector3(0.48,0,0))
		&"Catapult":
			_catapult(site,t if enabled else 0.0)
		&"Armour":
			# The helmet lands last and bounces while the greaves stay put.
			var drop := clampf((t-2.6)/0.88,0,1)
			var rise := smoothstep(5.4,6.51,t)
			var spill := drop*(1-rise)
			var chest := rig.get_node("Chest") as Node3D
			chest.position = Vector3(0,2.52-1.42*spill*drop,-1.92*spill)
			chest.rotation.x = -1.6*spill
			for sign_x: int in [-1,1]:
				var arm := rig.get_node("Arm%d"%sign_x) as Node3D
				arm.position = Vector3(sign_x*(1.17+1.02*spill),2.43-1.95*spill*drop,spill)
				arm.rotation.z = sign_x*(0.1+4.57*spill)
			var helm := rig.get_node("Helmet") as Node3D
			var fall := clampf((t-2.78)/1.01,0,1)
			var roll := fall*(1-rise)
			var bounce := clampf((t-3.79)/0.71,0,1)
			helm.position = Vector3(0,3.84-3.13*roll*fall+sin(PI*bounce)*0.78,2.48*roll)
			helm.rotation.x = TAU*roll
		&"Knights":
			for i in 2:
				var knight := rig.get_child(i) as Node3D
				# Lean into the attack so the point can also reach the
				# lowest cars, without sinking the pedestal into the road.
				var yaw := (TAU*f+0.88*i)*(1 if i else -1) if enabled else 0.0
				knight.rotation = Vector3(.15,yaw,0)
				_box(site,knight.transform,Vector3(0.81,1.78,3),Vector3(0.53,0.71,6.59),Vector3(0.89,0.0,2.5 if i else -2.5))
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
			if rig.name==&"Wash":
				rig.get_node("Spray0").position.y = 0.32*sin(time*23)
		&"Paint":
			for i in 5:
				var jet := rig.get_node("Spray%d"%i) as Node3D
				jet.visible = i==Paint.index_at(time)
				jet.position.y = 0.43*sin(time*22)
		&"Inspection":
			for i in Workshop.SIGNS.size():
				rig.get_node("Message%d"%i).visible = i==floori(time/site.period)%Workshop.SIGNS.size()
		_:
			if rig.name.begins_with("Crypt"):
				var side := signf(rig.get_node("Lid").position.x)
				rig.get_node("Lid").rotation.y = side*-0.65*(1+sin(TAU*f))
				rig.get_node("Skeleton").rotation.z = 0.56*cos(TAU*f)

func _clock(site: Site, t: float, time: float) -> void:
	var house := site.rig.get_node("House") as Node3D
	var open := smoothstep(0,site.warning,t)*(1-smoothstep(2.4,2.9,t))
	for i in 2:
		house.get_node("Hand%d"%i).rotation.z = -time*(0.62 if i else 0.051)
		house.get_node("Gallery/Hand%d"%i).rotation.z = -time*(0.62 if i else 0.051)
		house.get_node("Gear%d"%i).rotation.z = time*(1.9 if i else -1.9)
		house.get_node("Door%d"%i).rotation.y = (1 if i else -1)*1.59*open
	house.get_node("Pendulum").rotation.z = 0.52*sin(PI*time)
	var bird := house.get_node("Bird") as Node3D
	var reach := smoothstep(site.warning,site.warning+0.32,t)*(1-smoothstep(1.76,2.41,t))
	bird.position = Vector3(0,1.56,lerpf(-2.78,site.width*0.70-1.11,reach))
	_box(site,house.transform*bird.transform,Vector3(0,0,-0.36*site.width+2.72),
		Vector3(2.28,1.78,site.width*0.71),Vector3(0.86,-7.65,0.69))
	if enabled and site.clock>t and focus.distance_squared_to(site.station)<110*110:
		chimes.play(self,true)

func _catapult(site: Site, t: float) -> void:
	var rig := site.rig
	var spoon := rig.get_node("Base/Spoon") as Node3D
	var link := rig.get_node("Bratwurst") as Node3D
	var launch := site.warning
	spoon.rotation.z = 0.27-2.37*smoothstep(launch-0.31,launch,t)*(1-smoothstep(4,6,t))
	if t<launch:
		link.position = rig.get_node("Base").transform*spoon.transform*Vector3(-6,1.83,0)
		link.rotation = Vector3.ZERO
	else:
		var a := clampf((t-launch)/1.52,0,1)
		var b := clampf((t-launch-1.52)/0.82,0,1)
		var c := clampf((t-launch-2.34)/0.54,0,1)
		var u := clampf(t-launch-2.88,0,1)
		var y := 0.85+7.13*(1-a)+28*a*(1-a)+2.32*sin(PI*b)+0.91*sin(PI*c)
		link.position = Vector3(-site.width*0.5-1.37+(site.width*0.5-0.6)*a+2.44*b+1.52*c+u*7,y,0)
		link.rotation = Vector3(a*TAU*1.35+2.7*(b+c+u),1.2*a,0.54*(1-a))
	var mark := rig.get_node("Shadow") as Node3D
	mark.visible = t>=launch and t<launch+3.86
	link.visible = t<launch+3.86 or t>=6.9
	mark.position.x = link.position.x
	mark.scale = Vector3.ONE*clampf(1.2-link.position.y/15,0.18,1)
	mark.rotation.y = link.rotation.y
	# Only the first descent can flatten a roof. The later hops and the
	# sausage rolling off the lane remain visible and harmless.
	if t>launch+1.52*(28-7.13)/56 and t<launch+1.52:
		_box(site,link.transform,Vector3.ZERO,Vector3(7,1.61,1.56),Vector3(0.75,4.76,-1.34))

func _train(site: Site, time: float, f: float) -> void:
	if site.rig.has_meta("rail_path"):
		const Rail = preload("railway.gd")
		var path: Curve3D = site.rig.get_meta("rail_path")
		Rail.run(path,site.rig,time,site.period)
		var gap := (path.get_baked_length()+Rail.TAIL)/Rail.FLEET
		var whistle := fposmod(Rail.CROSSING-Rail.START,gap)*site.period/gap
		if site.clock>=0 and site.clock<whistle and f*site.period>=whistle \
				and focus.distance_squared_to(path.sample_baked(Rail.CROSSING))<148*148:
			chimes.play(self,false)
		return
	# Existing exports predating the curved railway have a single rigid train.
	var train := site.rig.get_node("Train") as Node3D
	var x := lerpf(-78,125,f)
	var wrapped := absf(train.position.x-x)>30
	train.position.x = x
	if wrapped and train.is_inside_tree():
		train.reset_physics_interpolation()
	for i in 8:
		train.get_node("Wheel%d"%i).rotation.z = -x
	train.get_node("Coupling").position = Vector3.UP+Vector3.RIGHT.rotated(Vector3.BACK,-x)*0.63
	for i in 10:
		var puff := train.get_node("Steam%d"%i) as Node3D
		var age := fposmod(time*0.52+i*0.1,1.0)
		var nozzle := Vector3(3.41,5.61,0) if i<8 else Vector3(4.2,0.7,1.8)
		puff.position = nozzle+Vector3(-24*age,8*age-1.7*age*age,sin(i*2.35)*age)
		puff.scale = Vector3.ONE*(0.54+0.84*sin(PI*age))
	if site.clock<3.12 and site.clock>=0 and f*site.period>=3.12 and focus.distance_squared_to(site.station)<148*148:
		chimes.play(self,false)

func _factory(site: Site, time: float, t: float) -> void:
	for i in 6:
		var arm := site.rig.get_node("Arm%d"%i) as Node3D
		var side := 1 if i>=3 else -1
		var cycle := fposmod(t+site.period-0.48*(i%3),site.period)
		var out := smoothstep(site.warning,site.warning+0.88,cycle)*(1-smoothstep(2.52,3.54,cycle))
		if not enabled or i%3!=1:
			out = 0.0
		arm.rotation.y = side*(1.42-2.87*out)
		var elbow := arm.get_node("Elbow") as Node3D
		elbow.rotation.x = 0.31+sin(cycle*TAU/site.period)*0.19+0.32*out
		elbow.get_node("Sparks").visible = out<=0 and int(29*time+i*3)%9<=3
		_box(site,arm.transform*elbow.transform,Vector3(0,-0.8,4.15),Vector3(1.11,1.62,1.24),Vector3(0.84,side*-4.36,side*0.42))
	for i in 12:
		var row := site.rig.get_node("Chassis%d"%i) as Node3D
		var before := row.position.z
		row.position.z = fposmod(i*9+time*3.4,54)-27
		if absf(row.position.z-before)>30 and row.is_inside_tree():
			row.reset_physics_interpolation()

func _event(channel: int) -> float:
	return shared.events[channel] if shared else events[channel]

func _loose(site: Site, beat: int) -> void:
	var age := elapsed-_event(site.key)
	var rig := site.rig
	var prop := rig.get_child(0) as Node3D
	if not enabled:
		if not rig.visible:
			return
		rig.visible = false
		return
	rig.visible = true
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
	if beat!=last_beat and rig.name.begins_with("Marker"):
		prop.get_node("Beacon").visible = (beat+site.key/2)%3!=0
	if rig.name.begins_with("Bin"):
		prop.position.z = 2.71*sin(elapsed+site.key)
	_box(site,prop.transform,Vector3.UP*site.size.y*0.5,site.size,
		Vector3(0.97,0.73*site.side,0.12*site.side),site.key)

# Contact geometry is given in model space, before mirroring or the
# vertical map compression. Reuse boxes; no rigid bodies or extra raycasts.
func _box(site: Site, pose: Transform3D, at: Vector3, size: Vector3, impulse: Vector3, channel := -1) -> void:
	if not enabled or guest or not site.probe:
		return
	if count==blocks.size():
		blocks.append(Contact.new())
	var block := blocks[count]
	block.site = site
	block.inverse = (site.rig.transform*pose.translated_local(at)).affine_inverse()
	block.half = size*0.5
	block.response = impulse
	block.channel = channel
	count += 1

# Test the curved centreline from Workshop.sausage against the roof
# expanded by the sausage radius. A tilted enclosing box alone can hit
# the side of a car that never passes underneath the falling sausage.
func _on_roof(local: Transform3D, hull: AABB) -> bool:
	const SIZE := 3.48
	var link := local.affine_inverse()
	if link.origin.y<hull.end.y:
		return false
	var roof := hull
	roof.position.y = hull.end.y
	roof.size.y = 0
	roof = roof.grow(SIZE*.22)
	var a := link*(Vector3.LEFT*SIZE)
	for i in range(1,9):
		var x := i*.25-1
		var b := link*(Vector3(x,.35*(1-x*x),0)*SIZE)
		if roof.intersects_segment(a,b)!=null:
			return true
		a = b
	return false

func _hit(body: Node3D, at: Vector3, hull: AABB) -> Contact:
	var point := _local(at)
	var body_id := body.get_instance_id()
	if not cooldown.has(body_id):
		cooldown[body_id] = Passage.new()
	var visit: Passage = cooldown[body_id]
	if at.distance_squared_to(visit.origin)>100:
		visit.site = null
	if at.distance_squared_to(visit.beer)>25*25:
		visit.beer = Vector3.INF
	var orientation := planar(body.transform)
	if mirror:
		orientation = orientation.scaled(Vector3(-1,1,1))
	for i in count:
		var block := blocks[i]
		var site := block.site
		if point.distance_squared_to(site.station)>38*38 or (block.channel>=0 and elapsed-_event(block.channel)<4):
			continue
		var local := block.inverse*Transform3D(orientation,point)
		if site.obstacle==21:
			if not _on_roof(local,hull):
				continue
		elif not (local*hull).intersects(AABB(-block.half,block.half*2)):
			continue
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
		if site.obstacle in [6,17,22,27]:
			visit.until[site] = elapsed+10
		elif site.obstacle in [5,10,13,19,24]:
			visit.until[site] = elapsed+4
		if block.channel>=0:
			if shared:
				shared.events[block.channel] = elapsed
			else:
				events[block.channel] = elapsed
		hits += 1
		return block
	return null

func _start(action: Reaction, body: Node3D, site: Site) -> void:
	var side := site.rig.basis.x
	if mirror:
		side.x *= -1
	action.start(site.obstacle,body.transform,side.normalized(),site.width)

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
		if visit.beer.is_finite() or elapsed<visit.until.get(9,REST):
			return false
		visit.beer = at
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
		_start(reaction,car,block.site)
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
		_start(action,node,block.site)
		return
	var push := block.response
	field.speed[i] *= push.x
	field.lateral[i] += -push.y if mirror else push.y
	field.bodies[i].spin += -push.z if mirror else push.z

func _exit_tree() -> void:
	wash.restore_all()
