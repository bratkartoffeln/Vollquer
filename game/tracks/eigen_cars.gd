extends RefCounted
## Passenger-car bodywork in the 45 mm units of the original shells.
## A single spatial deformation per model keeps duplicated UV edges welded.
const CHROME := Color(0.82,0.86,0.91,0.5)
const STEEL := Color(0.44,0.49,0.57,0.75)
const BLACK := Color(0.075,0.085,0.105,0.25)
const MIRROR := Color(0.53,0.71,0.87,0.5)

# Centre, nose and tail, allowing for the asymmetry in the imported body.
const ENDS := {
	0:Vector3(-0.5,-36,30), 1:Vector3(0,-39,43), 3:Vector3(-0.8,-40,37),
	9:Vector3(-0.5,-40,36), 10:Vector3(0,-45,36)
}

static func form(p: Vector3, model: int) -> Vector3:
	var ends: Vector3 = ENDS[model]
	var x := (p.x-ends.x)/18.0
	var y := p.y
	var z := p.z
	var front := 1.0-smoothstep(ends.y-1,ends.y+11,z)
	var rear := smoothstep(ends.z-11,ends.z+1,z)
	# Roll the upper corners in plan view. Keep the lower panel tucked
	# under the original bumper, especially on the snub-nosed Mini.
	var corner := smoothstep(0.52,1.10,absf(x))*smoothstep(-10,1,y)
	var rounding := 2.45 if model in [0,1] else 1.55
	p.x -= x*(front+rear)*corner*rounding
	p.z += (front-rear)*corner*rounding
	var crown := 1.0-x*x
	var roof := smoothstep(3,16,y)
	var bonnet := smoothstep(-3,5,y)*(1.0-smoothstep(-21,-10,z))
	match model:
		0:
			# High, gently domed roof, upright pillars and a short snout.
			p.z += roof*(z-6.0)*0.18
			p.x += x*(smoothstep(-4,7,y)+roof*1.35)
			p.y += roof*(2.55-3.1*x*x-0.007*(z-6)*(z-6))
			p.y += bonnet*(1.45*crown-1.05*front)
		1:
			# Low bonnet between raised lamp pods, full rear haunches
			# and a continuous arc from the windscreen into the tail.
			var hips := smoothstep(3,24,z)*(1.0-smoothstep(25,41,z))*smoothstep(-4,6,y)
			p.x += x*(1.35*hips-1.15*roof)
			p.z += roof*(1.1-0.12*(z-4))
			p.y += roof*(1.6-2.1*x*x-0.005*(z-5)*(z-5))
			p.y += bonnet*(1.8*smoothstep(0.41,0.97,absf(x))-0.8)+0.75*hips*x*x
		3:
			# Wide saloon. Keep the centre of the light bar in place.
			var cab := smoothstep(2,11,y)
			p.z += cab*(z-3)*0.19
			p.x += x*(1.0*smoothstep(-4,3,y)-0.55*cab)
			p.y += bonnet*1.35*crown+cab*(0.78-1.45*x*x)*(1.0-smoothstep(11,14,y))
			p.y += rear*smoothstep(-3,4,y)*0.7*crown
		9:
			# Raised centre of the long hood and swept-back C pillars.
			var scoop := (1.0-smoothstep(0.29,0.54,absf(x)))*smoothstep(-40,-31,z)
			p.y += bonnet*(0.8*crown+1.55*scoop)
			p.x += x*(1.35*smoothstep(-3,17,z)*smoothstep(-3,6,y)-1.2*roof)
			p.y += roof*(1.8-1.9*x*x-0.011*(z-4)*(z-4))
			p.z += roof*2.35
		10:
			# Compact rally car with a forward cabin and tucked-in nose.
			p.z -= roof*(2.25-0.10*(z-4))
			p.x += x*(1.15*smoothstep(-3,7,y)-1.7*roof)
			p.y += roof*(1.8-2.4*x*x-0.01*(z-4)*(z-4))
			p.y += bonnet*(1.25*crown-1.25*front)
	return p

static func details(body, model: int) -> void:
	var x: float = ENDS[model].x
	for s: float in [-1,1]:
		var z := -10.0 if model in [0,10] else -7.0
		var y := 2.3 if model==3 else 4.65
		var foot := Vector3(x+s*14,y,z)
		var mirror := Vector3(x+s*21,y+1.2,z-0.6)
		var turn := Basis(Vector3.UP,s*0.26)
		var housing := CHROME if model in [0,9] else BLACK
		body._rail(foot,mirror,0.56,housing)
		body._oval(mirror,Vector3(2.42,1.78,1.26),housing,turn)
		body._oval(mirror+turn.z*0.93,Vector3(1.95,1.41,0.55),MIRROR,turn)
	match model:
		0: _mini(body,x)
		1: _coupe(body)
		3: _police(body,x)
		9: _muscle(body,x)
		10: _rally(body)

static func _mini(body, x: float) -> void:
	for s: float in [-1,1]:
		body._lamp(Vector3(x+12.6*s,-0.65,-35.3),4.6,Basis(Vector3.UP,-s*0.15))
		var v := Vector3(x+s*7.7,-8.7,-36.7)
		body._box(v,Vector3(0.84,2.1,1.04),CHROME)
		body._box(v+Vector3.FORWARD,Vector3(0.55,1.65,0.35),BLACK)
	# The original grille slats sit inside this chrome surround.
	for y: float in [-4.7,0.6]:
		body._rail(Vector3(x-6.5,y,-36.6),Vector3(x+6.5,y,-36.6),0.38,CHROME)
	for s: float in [-1,1]:
		body._rail(Vector3(x+s*6.5,-4.7,-36.6),Vector3(x+s*6.5,0.6,-36.6),0.38,CHROME)

static func _coupe(body) -> void:
	for s: float in [-1,1]:
		body._lamp(Vector3(15.05*s,1.45,-34.9),4.18,Basis(Vector3.UP,-s*0.18)*Basis(Vector3.RIGHT,0.29))
		# Short twin tailpipes below the rear valance.
		var at := Vector3(9.4*s,-9.6,42)
		body._rail(at-Vector3.BACK*5,at,1.42,CHROME)
		body._oval(at+Vector3.BACK*0.42,Vector3(1.1,1.1,0.4),BLACK)
	body._box(Vector3(0,-4.25,-39.15),Vector3(8,1.0,0.6),BLACK)

static func _police(body, x: float) -> void:
	body._box(Vector3(x,-4.8,-40.0),Vector3(7.7,2.3,0.72),BLACK)
	for y: float in [-5.8,-4.55,-3.3]:
		body._rail(Vector3(x-7,y,-40.8),Vector3(x+7,y,-40.8),0.27,STEEL)
	for s: float in [-1,1]:
		for t: float in [-1,1]:
			body._lamp(Vector3(x+s*(12.5+t*2.26),-4.1,-39.95),2.18)
		var guard := Vector3(x+s*6.1,-5.7,-41.8)
		body._box(guard,Vector3(0.62,4.0,1.1),BLACK)
		body._box(guard+Vector3.FORWARD,Vector3(0.42,3.8,0.24),STEEL)
	body._rail(Vector3(x-6,-3.5,-42.4),Vector3(x+6,-3.5,-42.4),0.56,BLACK)

static func _muscle(body, x: float) -> void:
	body._box(Vector3(x,-2.5,-40.1),Vector3(16,2.8,0.7),BLACK)
	for s: float in [-1,1]:
		for t: float in [-1,1]:
			body._lamp(Vector3(x+s*(12.1+t*2.7),-2.5,-40.7),2.63)
	# A split grille with vertical chrome teeth between the round lamps.
	for i in range(-5,6):
		var mid := Vector3(x+i*1.28,-2.5,-40.9)
		body._rail(mid-Vector3.UP*1.75,mid+Vector3.UP*1.75,0.27,STEEL)

static func _rally(body) -> void:
	for s: float in [-1,1]:
		body._lamp(Vector3(13.45*s,0.58,-42.0),3.7,Basis(Vector3.UP,-s*0.12)*Basis(Vector3.RIGHT,0.43))
		# A high-mounted wing leaves the rear lenses and boot graphics clear.
		body._box(Vector3(10*s,7.25,31),Vector3(0.69,2.55,1.9),BLACK,Basis(Vector3.RIGHT,0.25))
	body._box(Vector3(0,9.74,31.8),Vector3(17.6,0.67,2.45),Color(0.05,0.38,0.69,0.75))
	body._box(Vector3(0,-4.3,-44.3),Vector3(8.7,2.75,0.6),BLACK)
	for y: float in [-5.7,-4.2,-2.7]:
		body._rail(Vector3(-8,y,-44.95),Vector3(8,y,-44.95),0.28,STEEL)
