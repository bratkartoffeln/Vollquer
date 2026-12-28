extends RefCounted
## Bug's one-piece roof, coachwork and separate wings. Coordinates in
## 45 mm artwork units. The same shell runs in the showroom and the race.
const BLUE := Color(0.035,0.445,0.695,1)
const CHROME := Color(0.9,0.93,0.96,0.5)
const RUBBER := Color(0.044,0.052,0.064,0.25)
const AMBER := Color(0.99,0.4,0.012,0.75)
const GLASS := 4
const PAINT := 3
const WING := 2

static func build(body, hubs: PackedVector4Array) -> void:
	_patch(body,32,56,PAINT,_tub)
	for end: float in [0.0,1.0]:
		var start: int = body.points.size()
		var normal := Vector3.BACK*(2.0*end-1.0)
		body._vertex((_tub(0,end)+_tub(0.5,end))*0.5,normal,BLUE,PAINT)
		for j in 33:
			body._vertex(_tub(j/32.0,end),normal,BLUE,PAINT)
			if j:
				body.indices.append_array(PackedInt32Array([start,start+j,start+j+1]))
	_patch(body,24,24,PAINT,_roof)
	for rear in [false,true]:
		_patch(body,24,10,GLASS,_screen.bind(rear),BLUE,2 if rear else 0)
		_bumper(body,rear)
	for side in [-1,1]:
		_patch(body,24,10,GLASS,_side.bind(side),BLUE,1)
		_trim(body,side)
	for hub in hubs:
		_wing(body,hub)
	_lids(body)

# Generate indexed grids. Neighbouring samples give a continuous normal
# through the crown, so the sky rolls across it as the camera moves.
static func _patch(body, cols: int, rows: int, surface: int, sample: Callable,
		ink := BLUE, panel := 0) -> void:
	var start: int = body.points.size()
	var stride := cols+1
	for row in rows+1:
		for col in cols+1:
			var u := float(col)/cols
			var v := float(row)/rows
			body.points.append(sample.call(u,v)*body.UNIT)
			body.uv.append(Vector2(u,v))
			body.colors.append(ink)
			body.finish.append(Vector2(surface,panel))
			if row and col:
				body._quad(body.points.size()-1,stride)
	var points: PackedVector3Array = body.points
	for row in rows+1:
		for col in cols+1:
			var k := start+row*stride+col
			var du := points[k+int(col<cols)]-points[k-int(col>0)]
			var dv := points[k+stride*int(row<rows)]-points[k-stride*int(row>0)]
			body.normals.append(du.cross(dv).normalized())

# Nose, bonnet, waist and engine cover. Each station gives longitudinal
# position, half-width, crown height and floor height.
const SECTIONS := [
	Vector4(-35.6,0.4,-5.7,-6.1), Vector4(-34.4,6,-2.5,-8.2),
	Vector4(-31,10.5,0.9,-8.6), Vector4(-24,13.3,4.2,-8.6),
	Vector4(-15,15.2,5.9,-8.6), Vector4(-8,15.9,6.1,-8.6),
	Vector4(3,16,6.1,-8.6), Vector4(12,15.7,5.9,-8.6),
	Vector4(20,14.4,5.6,-8.6), Vector4(26,13.1,4.4,-8.6),
	Vector4(31,11.4,1.7,-8.6), Vector4(35,8.5,-2.5,-8.6),
	Vector4(36.8,5.5,-4.8,-8.4), Vector4(37.25,0.3,-6.7,-7.2)
]

static func _section(v: float) -> Vector4:
	var t := v*(SECTIONS.size()-1)
	var j := mini(floori(t),SECTIONS.size()-2)
	var s: Vector4 = SECTIONS[j]
	return s.cubic_interpolate(SECTIONS[j+1],SECTIONS[maxi(j-1,0)],SECTIONS[mini(j+2,SECTIONS.size()-1)],t-j)

static func _tub(u: float, v: float) -> Vector3:
	var section := _section(v)
	var arc := Vector2.from_angle(TAU*u)
	var x := section.y*signf(arc.y)*pow(absf(arc.y),0.60)
	var y := lerpf(section.w,section.z,0.5+0.5*signf(arc.x)*pow(absf(arc.x),0.65))
	# Recess the sills into the inboard edge of the inner wing. Keep
	# the lower body out of both the steering sweep and the wide rear tyres.
	var dz := minf(absf(section.x+23),absf(section.x-22))
	var outside := smoothstep(9.05,11.7,Vector2(dz,y+10.5).length())
	x *= lerpf(minf(1.0,9.2/section.y),1.0,outside)
	return Vector3(x,y,section.x)

# One shared boundary for the four panes and the domed roof. Sweep the
# rear pillars farther back than the windscreen, over the engine cover.
static func _cabin(x: float, s: float, t: float) -> Vector3:
	var bow := 4*s*(1-s)
	var edge := 1-x*x
	var front := -14.5+6.6*t-2.2*(1-x*x*x*x)
	var rear := 25.8-9.5*t+2.9*edge
	var width := 14.3-2.3*t*t+1.35*bow
	var y := lerpf(1.85-3.1*pow(s,5),14.1-1.6*s*s,t)+1.15*edge+1.38*bow
	return Vector3(x*width,y,lerpf(front,rear,s))

static func _screen(u: float, v: float, rear: bool) -> Vector3:
	return _cabin(u*2-1,float(rear),v)

static func _side(u: float, v: float, side: int) -> Vector3:
	return _cabin(side,u,v)

static func _roof(u: float, v: float) -> Vector3:
	var x := u*2-1
	var p := _cabin(x,v,1.0)
	p.y += 3.75*pow((1-x*x*x*x)*4*v*(1-v),0.62)
	return p

# The rolled edge is part of the wing itself. No original wheel cutout
# or extra trim arch lies underneath. X and radius describe one section
# from the bonnet through the crown to the inside of the wheel well.
const PROFILE := [Vector2(8.4,11.4),Vector2(11.9,13.2),Vector2(15.8,13.6),
	Vector2(19.1,13.0),Vector2(21.6,11.85),Vector2(22.95,10.2),
	Vector2(23.1,9.4),Vector2(22.55,8.98)]

static func _wing_point(u: float, v: float, sign_x: float, z: float, inner: bool) -> Vector3:
	var theta := lerpf(0.11,PI-0.11,v)
	var p: Vector2
	if inner:
		p = PROFILE[-1].lerp(Vector2(9.85,8.98),u)
	else:
		var t := u*(PROFILE.size()-1)
		var j := mini(floori(t),PROFILE.size()-2)
		p = PROFILE[j].cubic_interpolate(PROFILE[j+1],PROFILE[maxi(j-1,0)],PROFILE[mini(j+2,PROFILE.size()-1)],t-j)
	var flare := smoothstep(10,22.55,p.x)
	# Pull the crown in above the tread, keeping the inner liner fixed.
	p.x += flare*lerpf(-0.75 if z>0 else -2.7,-3.15,pow(cos(theta),4))
	return Vector3(sign_x*p.x,-10.5+p.y*sin(theta),z+p.y*cos(theta))

static func _wing(body, hub: Vector4) -> void:
	var side := signf(hub.x)
	var z: float = hub.z/body.UNIT
	var outer := _wing_point.bind(side,z,false)
	_patch(body,14,24,WING,outer)
	_patch(body,1,24,WING,_wing_point.bind(side,z,true),RUBBER)
	# A dark backing follows the exact inner edge of the liner. Looking
	# through the suspension gap should never reveal the opposite wing.
	var centre: int = body.points.size()
	body._vertex(Vector3(side*9.85,-10.5,z),Vector3.RIGHT*side,RUBBER)
	for i in 25:
		body._vertex(_wing_point(1,i/24.0,side,z,true),Vector3.RIGHT*side,RUBBER)
		if i:
			body.indices.append_array(PackedInt32Array([centre,centre+i,centre+i+1]))
	for edge in [0.0,1.0]:
		var root: int = body.points.size()
		body._vertex(_wing_point(1,edge,side,z,true),Vector3.DOWN,RUBBER)
		for j in 15:
			body._vertex(outer.call(j/14.0,edge),Vector3.DOWN,BLUE)
			if j:
				body.indices.append_array(PackedInt32Array([root,root+j,root+j+1]))

static func _trim(body, side: int) -> void:
	# Chrome-edged black running boards, door handles and round mirrors.
	body._box(Vector3(side*16.8,-8,-0.5),Vector3(3,0.55,12.65),RUBBER)
	body._rail(Vector3(side*19.7,-8,-13),Vector3(side*19.7,-8,12),0.35,CHROME)
	body._rail(Vector3(side*16.15,2.1,1),Vector3(side*16.15,2.1,4.55),0.38,CHROME)
	body._rail(Vector3(side*14.75,6.2,-11.2),Vector3(side*18.6,8.25,-11.2),0.27,CHROME)
	body._oval(Vector3(side*18.9,8.6,-11.2),Vector3(1.65,1.53,0.54),CHROME)
	# Tilt the round lamps up slightly, following the crest of each wing.
	var lens := Vector3(side*16.4,-2.55,-32.1)
	var rake := Basis(Vector3.RIGHT,0.48)
	body._oval(lens,Vector3(3.47,3.47,1.9),CHROME,rake)
	body._oval(lens-rake.z*0.98,Vector3(2.94,2.94,1.26),Color(0.81,0.9,0.97,0.75),rake,5)
	body._oval(Vector3(side*15.8,2.87,-24.3),Vector3(1.02,0.73,2.01),AMBER)
	var tail := Vector3(side*17,-2.65,32.15)
	var slope := Basis(Vector3.RIGHT,-0.48)
	body._oval(tail,Vector3(2.11,2.8,1.3),CHROME,slope)
	body._oval(tail+slope.z*0.65,Vector3(1.79,2.37,1.05),Color(0.85,0.034,0.016,0.75),slope)
	body._oval(tail+Vector3(0,-1.7,1.78),Vector3(1.38,0.56,0.42),CHROME,slope)

static func _bumper(body, rear: bool) -> void:
	var d := 1.0 if rear else -1.0
	var z := 38.2 if rear else -36.7
	for i in range(-4,4):
		var a := Vector3(i*4,-7.6,z-d*i*i*0.132)
		var b := Vector3((i+1)*4,-7.6,z-d*(i+1)*(i+1)*0.132)
		body._rail(a,b,0.68,CHROME,1.35)
	for side in [-1,1]:
		body._box(Vector3(side*10,-7.5,z-d*0.6),Vector3(0.75,1.82,0.85),CHROME)

static func _lids(body) -> void:
	# Central rib on the luggage lid, a handle and rear cooling slots.
	for i in range(6,16):
		var a := _tub(0,i/56.0)
		var b := _tub(0,(i+1)/56.0)
		body._rail(a,b,0.18,CHROME)
	body._oval(Vector3(0,-1.55,-34.06),Vector3(0.65,1.5,0.6),CHROME,Basis(Vector3.RIGHT,0.62))
	for i in range(2,7):
		for side in [-1,1]:
			var p := _tub(side*i/90.0,0.755)
			var q := _tub(side*i/90.0,0.787)
			body._rail(p,q,0.16,RUBBER)
	body._box(Vector3(0,-4.2,36.55),Vector3(4.5,1.63,0.35),RUBBER,Basis(Vector3.RIGHT,-0.36))
	body._oval(Vector3(0,-2.35,35.27),Vector3(3.35,0.95,1.12),BLUE,Basis.IDENTITY,PAINT)
