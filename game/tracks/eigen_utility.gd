extends RefCounted
## Coachwork for the five utility vehicles. Coordinates here use the same
## 45 mm units as the lamp positions, bumpers and original panel corners.
const CHROME := Color(0.84,0.89,0.93,0.5)
const STEEL := Color(0.42,0.48,0.54,0.75)
const RUBBER := Color(0.065,0.069,0.075,0.25)
const MIRROR := Color(0.52,0.70,0.82,0.5)
const AMBER := Color(1.0,0.46,0.02,0.75)
# Rake of each windscreen (longitudinal setback divided by pane height).
const RAKE := [0,0,0.37,0,0.86,0.12,0.63,0,0.23]

# Keep the glazing taut inside the softly rounded pillars.
static func glazing(p: Vector3, n: Vector3, normal: Vector3, model: int) -> Vector3:
	var pane: Vector3
	if absf(n.z)>absf(n.x):
		var rake: float = RAKE[model]
		if n.z>0:
			rake = 1.0 if model==4 else 0.1
		pane = Vector3(0.005*p.x,rake,signf(n.z))
	else:
		pane = Vector3(signf(n.x),0.23 if model==4 else 0.08,0)
	return pane.normalized().lerp(normal,0.20).normalized()

# The soft return at each end of the roof rounds both the side windows and
# the windscreen. A shallow transverse crown keeps the top markings legible.
static func _canopy(p: Vector3, centre: float, half: float, front: float, back: float,
		sill: float, roof: float, lift: float, tuck: float) -> Vector3:
	var t := smoothstep(sill,roof,p.y)
	var x := (p.x-centre)/half
	var edge := smoothstep(0.70,1.04,absf(x))
	var width := minf(8.0,(back-front)*0.28)
	var fore := 1.0-smoothstep(front-2,front+width,p.z)
	var aft := smoothstep(back-width,back+2,p.z)
	p.y += t*(lift*(1.0-0.64*x*x)-1.12*edge-0.85*(fore+aft))
	p.x -= t*x*(tuck+1.25*(fore+aft))
	p.z += t*(fore-aft)*(0.85+1.45*edge)
	return p

static func form(p: Vector3, model: int) -> Vector3:
	var q := p
	match model:
		2:
			# Evac's canvas cap bows between its hoops, above the upright cab.
			q = _canopy(p,-0.5,19.5,4,38,5.8,19.0,2.45,2.1)
			var hood := smoothstep(1.7,5.0,p.y)*(1.0-smoothstep(-7,1,p.z))
			q.y += hood*(1.44-0.012*(p.x+1)*(p.x+1))*smoothstep(-25,-17,p.z)
			q.z += 1.5*smoothstep(6,18,p.y)*(1.0-smoothstep(4,17,p.z))
		4:
			# Pickup. A short, tall cab, rolled bonnet and a sunken load bed.
			q = _canopy(p,0.5,13.5,-10,12,4.7,14,2.95,0.18)
			var hood := smoothstep(1.7,3.8,p.y)*(1.0-smoothstep(-24,-17,p.z))
			q.y += hood*(1.7-0.006*p.x*p.x)
			q.z -= 2.7*smoothstep(5,14,p.y)*smoothstep(1,11,p.z)
			var bed := smoothstep(19.8,23.2,p.z)*(1.0-smoothstep(32,35,p.z))
			q.y -= 2.25*bed*smoothstep(1.7,4.8,p.y)*(1.0-smoothstep(12,16,absf(p.x)))
		5:
			# The bus has a barrel roof and a separate gently domed engine cover.
			q = _canopy(p,0.5,20.5,-20,83,12,27,3.8,0.1)
			var hood := smoothstep(2,7,p.y)*(1.0-smoothstep(-26,-19,p.z))
			var x := p.x-0.5
			q.y += (2.1-0.010*x*x)*hood*smoothstep(-47,-38,p.z)
			q.z += 1.4*smoothstep(7,27,p.y)*(1.0-smoothstep(-20,-8,p.z))
		6:
			# Monster's high, sweeping roof falls away towards the tailgate.
			q = _canopy(p,0,18,-23,43,12,26,3.7,1.05)
			q.y += (2.4-0.006*p.x*p.x)*smoothstep(5,12,p.y)*(1.0-smoothstep(-29,-22,p.z))
			q.z += 2.1*smoothstep(14,28,p.y)*(1.0-smoothstep(-23,-4,p.z))
		8:
			# Smoke keeps its stacked radiator and exposed tandem chassis.
			q = _canopy(p,0.5,24.5,-8,28,12,30,3.25,1.85)
			var hood := smoothstep(3,10,p.y)*(1.0-smoothstep(-15,-8,p.z))
			q.y += (2.75-0.007*p.x*p.x)*hood*smoothstep(-38,-28,p.z)
			q.z += 2.35*smoothstep(12,29,p.y)*(1.0-smoothstep(-8,8,p.z))
	return q

static func details(body, model: int) -> void:
	match model:
		2:
			_mirrors(body,-1.0,17,7,2,1.9)
			_jeep(body)
		4:
			_mirrors(body,0.5,16.5,5.2,-13,1.75)
			_pickup(body)
		5:
			_mirrors(body,0.5,21.5,10,-20,2.4)
			_bus(body)
		6:
			_mirrors(body,-0.5,20,13,-24,2.15)
			_monster(body)
		8:
			_mirrors(body,0.5,24,13.4,-5,2.45)
			_tractor(body)

static func _mirrors(body, centre: float, half: float, y: float, z: float, size: float) -> void:
	for side: float in [-1,1]:
		var foot := Vector3(centre+side*(half-1.6),y,z)
		var mirror := foot+Vector3(side*size*2.35,size*0.91,0.2)
		var turn := Basis(Vector3.UP,side*0.27)
		body._rail(foot,mirror,0.25*size,STEEL)
		var height := 1.35 if size>2.3 else 1.0
		body._oval(mirror,Vector3(1,height,0.6)*size,RUBBER,turn)
		body._oval(mirror+turn.z*size*0.4,Vector3(0.82,0.84*height,0.24)*size,MIRROR,turn)

static func _jeep(body) -> void:
	for side: float in [-1,1]:
		body._lamp(Vector3(-0.83+side*7.5,1.39,-24.3),2.85)
	# Vertical slots between the round headlights, plus a tailgate spare.
	for j in range(-3,4):
		var x := -1.0+j*1.35
		body._rail(Vector3(x,-4.7,-24.28),Vector3(x,3,-24.28),0.51,RUBBER)
	var spare := Vector3(-1,4.5,44)
	body._oval(spare,Vector3(7.7,7.7,3.8),RUBBER)
	body._oval(spare+Vector3.BACK*3.1,Vector3(4.7,4.7,0.94),STEEL)
	body._oval(spare+Vector3.BACK*3.93,Vector3(2.15,2.15,0.62),CHROME)
	for i in 16:
		var r := Vector2.from_angle(i*TAU/16)*7.22
		var at := spare+Vector3(r.x,r.y,0)
		body._rail(at-Vector3.BACK*1.45,at+Vector3.BACK*1.45,0.71,Color(0.12,0.13,0.14,0.25),1.2)

static func _pickup(body) -> void:
	# Side steps and rolled rails around the short pickup bed.
	for side: float in [-1,1]:
		body._lamp(Vector3(side*14.44,-0.56,-45),3.12)
		var x := side*18.6
		body._rail(Vector3(x,-9.6,-21),Vector3(x,-9.6,7),0.76,CHROME,1.8)
		var edge := side*15.25
		body._rail(Vector3(edge,5.2,19),Vector3(edge,5.2,34.2),0.69,CHROME)
		body._rail(Vector3(edge,4.7,21),Vector3(edge,10,19.5),0.78,STEEL)
	body._rail(Vector3(-15.25,10,19.5),Vector3(15.25,10,19.5),0.78,STEEL)
	body._box(Vector3(0,4.27,27.5),Vector3(13.9,0.44,6.53),RUBBER)
	for j in range(-3,4):
		body._rail(Vector3(3.9*j,4.71,21.4),Vector3(3.9*j,4.71,33.5),0.29,Color(0.19,0.20,0.21,0.25))

static func _bus(body) -> void:
	var ochre := Color(0.93,0.59,0.08,0.75)
	for j in range(-2,3):
		var x := 0.5+j*7.0
		var p := form(Vector3(x,27,-14),5)
		for z in [-9,27,74,78]:
			var next := form(Vector3(x,27,z),5)
			body._rail(p,next,0.49,ochre,1.5)
			p = next
	for side: float in [-1,1]:
		body._lamp(Vector3(0.56+side*10.28,-0.83,-47.4),3.2)
		for x in [12,16]:
			var at := form(Vector3(0.5+side*float(x),24.8,-20),5)
			body._oval(at,Vector3(2.05,2.05,1.08),RUBBER)
			body._oval(at+Vector3.FORWARD*0.65,Vector3(1.48,1.48,0.84),AMBER if x==12 else Color(0.84,0.04,0.025,0.75))

static func _monster(body) -> void:
	# Two oversize driving lights on a short crossbar.
	body._rail(Vector3(-12,30,-15),Vector3(12,30,-15),0.83,STEEL)
	for side: float in [-1,1]:
		body._lamp(Vector3(-0.56+side*17.5,5.56,-42.9),3.1)
		body._rail(Vector3(side*11,26.8,-15),Vector3(side*11,30,-15),0.85,STEEL)
		var lens := Vector3(side*6.8,33,-15)
		body._oval(lens,Vector3(4,4,2.3),RUBBER)
		body._oval(lens+Vector3.FORWARD*1.3,Vector3(3.6,3.6,1.55),CHROME)
		body._oval(lens+Vector3.FORWARD*2.2,Vector3(2.96,2.96,1.05),Color(1.0,0.86,0.42,0.75))

static func _tractor(body) -> void:
	# The exhaust stacks and their outlets are fitted separately by Nitro.
	body._oval(Vector3(0.5,-7.3,63),Vector3(11,1.7,11),STEEL)
	body._oval(Vector3(0.5,-6.2,63),Vector3(6,1,6),RUBBER)
	for side: float in [-1,1]:
		for spacing in [15.55,20.0]:
			body._lamp(Vector3(0.56+side*spacing,-3.33,-37.95),2.21)
		var x := 0.5+side*24.8
		for height in [1,21]:
			var clamp_at := Vector3(side*22.0,height,33)
			body._rail(clamp_at-Vector3.BACK*9,clamp_at,0.92,STEEL)
			body._rail(clamp_at-Vector3.UP*0.52,clamp_at+Vector3.UP*0.52,3.35,CHROME)
		body._rail(Vector3(x,-11,-5),Vector3(x,-11,11),0.98,CHROME,1.8)
		body._rail(Vector3(x,-7,-5),Vector3(x,-7,11),0.68,STEEL,1.38)
		# Rounded chrome tanks with dark retaining bands beside the cab.
		var cylinder := Vector3(0.5+side*25,-8.5,19)
		body._rail(cylinder-Vector3.BACK*5.7,cylinder+Vector3.BACK*5.7,4.3,CHROME)
		for z in [-3.6,3.6]:
			var band := cylinder+Vector3.BACK*float(z)
			body._rail(band-Vector3.BACK*0.6,band+Vector3.BACK*0.6,4.48,STEEL)
