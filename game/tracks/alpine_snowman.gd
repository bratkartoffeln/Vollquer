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
	var a := p-UP*r
	var radius := 0.0
	for k in range(1,rings+1):
		var angle := k*PI/rings
		var b := p-UP*(cos(angle)*r)
		var next := 0.0 if k==rings else r*sin(angle)
		var shade := 1.0-0.18*absf(cos(angle)) if ink==SNOW else 1.0
		mesh.band(a,b,UP,radius,next,ink*shade,rings*2)
		a = b
		radius = next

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
	mesh.rod(UP*0.68,UP*1.07,1.015,SCARF,24)
	mesh.rod(UP*0.79,UP*0.88,1.027,WOOL,24)
	for j in 6:
		var p := Vector3(0.67+0.07*j,0.76-0.18*j,0.79)
		mesh.box(p,Vector3(0.38,0.21,0.22),WOOL if j==4 else SCARF)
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
	var axis := Vector3(-0.17,1,-0.18).normalized()
	mesh.rod(-axis*0.04,axis*0.09,1.12,COAL,26)
	mesh.band(axis*0.07,axis*0.98,axis,0.70,0.79,COAL,24)
	mesh.rod(axis*0.14,axis*0.42,0.76,SCARF,24)
	mesh.rod(axis*0.94,axis,0.80,COAL,24)
	mesh.rod(axis,axis*1.08,0.72,SNOW,24)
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
