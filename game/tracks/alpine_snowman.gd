extends Node3D
## A roadside prop in four pieces, each with its own pivot for the impact.
## Its motion is cosmetic, independent of the original traffic and physics RNG.
const Parts = preload("traffic_mesh.gd")
const SNOW := Color("f4faff")
const COAL := Color("24212c")
const SCARF := Color("ec2a15")
const WOOL := Color("ffd632")
const TWIG := Color("60371e")
const FRONT := Vector3.BACK
const UP := Vector3.UP
const HEIGHTS := [1.18,3.20,4.96,5.74]
const LIMIT := 1.16
var age := -1.0
var direction := Vector3.FORWARD

static func _ball(mesh: Parts, p: Vector3, r: float, ink: Color, rings := 10) -> void:
	var start := mesh.points.size()
	var a := p-UP*r
	var radius := 0.0
	for k in range(1,rings+1):
		var angle := k*PI/rings
		var b := p-UP*(cos(angle)*r)
		var next := 0.0 if k==rings else r*sin(angle)
		mesh.band(a,b,UP,radius,next,ink,rings*2)
		a = b
		radius = next
	# Both copies of a latitude share its exact radial normal and tint.
	# Parts stores positions in map units and normals in the inverse scale.
	for i in range(start,mesh.points.size()):
		var radial := (mesh.points[i]*Parts.SCALE-p).normalized()
		mesh.normals[i] = (radial*Parts.SCALE).normalized()
		if ink==SNOW:
			mesh.colors[i] = Color(ink*(1.0-0.18*absf(radial.y)),ink.a)

# Trace one closed profile from the bottom centre to the top centre.
# Each colour change shares a ring instead of covering another surface.
static func _hat(mesh: Parts) -> void:
	var axis := Vector3(-0.17,1,-0.18).normalized()
	mesh.band(-axis*0.04,-axis*0.04,axis,0,1.12,COAL,32)
	mesh.band(-axis*0.04,axis*0.09,axis,1.12,1.12,COAL,32)
	mesh.band(axis*0.09,axis*0.09,axis,1.12,0.70,COAL,32)
	mesh.band(axis*0.09,axis*0.14,axis,0.70,0.74,COAL,32)
	mesh.band(axis*0.14,axis*0.42,axis,0.74,0.76,SCARF,32)
	mesh.band(axis*0.42,axis*0.94,axis,0.76,0.80,COAL,32)
	mesh.band(axis*0.94,axis,axis,0.80,0.80,COAL,32)
	mesh.band(axis,axis,axis,0.80,0.72,COAL,32)
	mesh.band(axis,axis*1.08,axis,0.72,0.67,SNOW,32)
	mesh.band(axis*1.08,axis*1.08,axis,0.67,0,SNOW,32)

static func _scarf(mesh: Parts) -> void:
	mesh.band(UP*0.68,UP*0.68,UP,0,1.015,SCARF)
	mesh.band(UP*0.68,UP*0.79,UP,1.015,1.027,SCARF)
	mesh.band(UP*0.79,UP*0.88,UP,1.027,1.027,WOOL)
	mesh.band(UP*0.88,UP*1.07,UP,1.027,0.99,SCARF)
	mesh.band(UP*1.07,UP*1.07,UP,0.99,0,SCARF)
	# A single ribbon follows the round chest. Only its two ends have caps.
	var previous := PackedVector3Array()
	for j in 7:
		var y := 0.85-0.18*j
		var outward := FRONT.rotated(UP,0.63+0.045*j)
		var half_width := UP.cross(outward)*0.19
		var center := UP*y+outward*(sqrt(1.23*1.23-y*y)+0.04)
		var front := center+outward*0.075
		var back := center-outward*0.075
		var ring := PackedVector3Array([front-half_width,front+half_width,back+half_width,back-half_width])
		if j==0:
			mesh.face(ring[3],ring[2],ring[1],ring[0],SCARF)
		else:
			for i in 4:
				var k := (i+1)%4
				mesh.face(previous[i],previous[k],ring[k],ring[i],WOOL if j==5 else SCARF)
		previous = ring
	mesh.face(previous[0],previous[1],previous[2],previous[3],SCARF)

func _piece(mesh: Parts, paint: ShaderMaterial, label: String) -> void:
	mesh.tags.fill(Vector2(3,1.375))
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = mesh.build()
	part.material_override = paint
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.extra_cull_margin = 30
	add_child(part)

func build(paint: ShaderMaterial) -> void:
	name = "Snowman"
	var mesh := Parts.new()
	_ball(mesh,Vector3.ZERO,1.58,SNOW,14)
	_ball(mesh,Vector3(0,0.42,1.51),0.145,COAL,5)
	_piece(mesh,paint,"Base")
	mesh = Parts.new()
	_ball(mesh,Vector3.ZERO,1.23,SNOW,13)
	for h: float in [-0.38,0.28]:
		_ball(mesh,Vector3(0,h,1.18),0.14,COAL,5)
	for sign_x: float in [-1,1]:
		var elbow := Vector3(1.93*sign_x,0.35,0)
		var glove := Vector3(2.51*sign_x,1.04,0.14)
		mesh.rod(Vector3(sign_x,0,0),elbow,0.10,TWIG)
		mesh.rod(elbow,glove,0.077,TWIG)
		mesh.rod(elbow,elbow+Vector3(0,0.43,-0.17),0.06,TWIG)
		mesh.rod(elbow.lerp(glove,0.56),elbow.lerp(glove,0.78),0.25,WOOL)
		_ball(mesh,glove,0.32,SCARF,7)
		_ball(mesh,glove+Vector3(-0.25*sign_x,0.04,0.13),0.145,SCARF,5)
	_scarf(mesh)
	_piece(mesh,paint,"Scarf")
	mesh = Parts.new()
	_ball(mesh,Vector3.ZERO,1.0,SNOW,16)
	# Tilt the face towards the elevated chase camera.
	var tilt := Basis(Vector3.RIGHT,-0.48)
	for sign_x: float in [-1,1]:
		var eye := tilt*Vector3(0.34*sign_x,0.24,0.90)
		_ball(mesh,eye,0.142,COAL,6)
		_ball(mesh,eye+tilt*Vector3(-0.038,0.058,0.115),0.037,Color.WHITE,4)
	for k in range(-3,4):
		var x := k*0.171
		var y := 0.76*x*x-0.425
		_ball(mesh,tilt*Vector3(x,y,sqrt(1-x*x-y*y)),0.081,COAL,5)
	var nose := tilt*FRONT
	mesh.band(nose*0.93,nose*1.92,nose,0.205,0.0,Color("ff7300"),13)
	_piece(mesh,paint,"Carrot")
	mesh = Parts.new()
	_hat(mesh)
	_piece(mesh,paint,"Hat")
	reset()

func reset() -> void:
	age = -1
	show()
	_pose()

func advance(dt: float) -> void:
	if age<0 or not visible:
		return
	age += dt
	if age>=LIMIT:
		hide()
	else:
		_pose()

func _pose() -> void:
	var t := maxf(0,age)
	var side := direction.cross(UP)
	for i in 4:
		var piece := get_child(i) as MeshInstance3D
		var roll := (1.0 if i%2 else -1.0)
		var lift := t*(3.0+1.6*i-14.2*t)
		var offset := direction*(2.0+1.5*i)+side*roll*(2.3+0.68*i)
		piece.position = offset*t+UP*((HEIGHTS[i]+lift)/Parts.SCALE.y)
		var shrink := 1.0-0.33*smoothstep(0.25+0.12*i,LIMIT,t)
		var spin := Basis(side,t*(3.1+i))*Basis(FRONT,roll*t*4.0)
		piece.basis = spin.scaled_local(Parts.SCALE*shrink)
