extends RefCounted
## Market fountain in the square's static mesh. The two water tags use the
## same race material as the stonework, including shadows and headlamps.
const M = preload("model.gd")
const WATER := 26
const JET := 27
const SURFACE := 1.01
const SANDSTONE := Color("b8a88e")
const COPING := Color("d3c7b1")
const BRONZE := Color("547167")
const BRASS := Color("bd9758")
const STREAM := Color("a6e2eb")
const UP := Vector3.UP
const SPOUTS := 8
const SIDES := 32

static func build(m: M,r: float) -> void:
	var tile := m.tile
	var inner := r-.46
	var impact := r*.70
	m.tile = M.STONE
	# One continuous section around the hollow basin, with a projecting
	# foot, recessed wall, bevelled coping and a dark wet inner face.
	_turn(m,[Vector2(r+.12,-.84),Vector2(r+.12,.18),Vector2(r,.31),
			Vector2(r-.09,.31),Vector2(r-.09,.89),Vector2(r+.09,.98),
			Vector2(r+.09,1.18),Vector2(r+.02,1.26),Vector2(inner+.058,1.26),
			Vector2(inner,1.19),Vector2(inner,SURFACE)],SANDSTONE,COPING)
	_turn(m,[Vector2(1.13,SURFACE),Vector2(1.13,1.31),Vector2(.94,1.46),
			Vector2(.76,1.46),Vector2(.62,2.77),Vector2(.92,3.04),Vector2(.92,3.2),
			Vector2(.77,3.23),Vector2(.77,3.76),Vector2(.99,3.81),
			Vector2(.99,3.97),Vector2(.43,4.16)],SANDSTONE,COPING)
	m.tile = M.PAINT
	_turn(m,[Vector2(.43,4.16),Vector2(.39,4.29),Vector2(.22,4.34),
			Vector2(.4,4.52),Vector2(.45,4.73),Vector2(.39,4.97),Vector2(.17,5.13),
			Vector2(.0,5.16)],BRONZE,BRONZE)
	for i in SIDES:
		var a := Vector3.RIGHT.rotated(UP,TAU*i/SIDES)
		var b := Vector3.RIGHT.rotated(UP,TAU*(i+1)/SIDES)
		var last := a*1.13+UP*SURFACE
		var next := b*1.13+UP*SURFACE
		var p := b*inner+UP*SURFACE
		var q := a*inner+UP*SURFACE
		# Re-centre each wedge on its nearest impact. The ripple envelope
		# fades out before the midline, so adjoining sectors meet cleanly.
		var axis := Vector3.RIGHT.rotated(UP,TAU*roundf((i+.5)*SPOUTS/SIDES)/SPOUTS)
		var origin := Vector2(axis.x,axis.z)*impact
		m._face(last,next,p,q,Color("3c8586"),WATER,Vector2(last.x,last.z)-origin,
				Vector2(next.x,next.z)-origin,Vector2(p.x,p.z)-origin,Vector2(q.x,q.z)-origin)
	for i in SPOUTS:
		var axis := Vector3.RIGHT.rotated(UP,TAU*i/SPOUTS)
		var socket := axis*.77+UP*3.48
		var source := axis*1.04+UP*3.61
		m.bar(socket-axis*.04,socket+axis*.084,.187,BRONZE,10)
		m.bar(socket+axis*.044,source,.103,BRASS,8)
		var target := axis*impact+UP*SURFACE
		_arc(m,source,target,1.52,.083,14,i*.29)
		for j in 5:
			var splash := axis.rotated(UP,TAU*j/5+i*.47)
			var size := .38+.135*sin(i*7+j*3.5)
			_arc(m,target+splash*.094,target+splash*size,size*.53,.032,4,-1.0-i*.87-j*.25)
	m.tile = tile

static func _turn(m: M, profile: Array[Vector2], stone: Color, cap: Color) -> void:
	for i in SIDES:
		var a := Vector3.RIGHT.rotated(UP,TAU*i/SIDES)
		var b := Vector3.RIGHT.rotated(UP,TAU*(i+1)/SIDES)
		for j in range(1,profile.size()):
			var lo := profile[j-1]
			var hi := profile[j]
			var left := a*lo.x+UP*lo.y
			var right := b*lo.x+UP*lo.y
			var top := a*hi.x+UP*hi.y
			var tint := cap if j in [2,6,7,8,9] else stone
			if hi.x==0:
				m.tri(left,right,top,tint)
			else:
				m.quad(left,right,b*hi.x+UP*hi.y,top,tint.darkened(.036*(i%3)))

# Uncapped tubes share their rings. Their local normals follow the
# analytic tangent of a ballistic jet even at the apex.
static func _arc(m: M,source: Vector3,target: Vector3,lift: float,radius: float,steps: int,phase: float) -> void:
	var span := target-source
	var side := span.cross(UP).normalized()
	var count := 6 if phase>=0 else 3
	var previous := PackedVector3Array()
	for i in steps+1:
		var t := float(i)/steps
		var center := source+span*t+UP*(4*lift*t*(1-t))
		var tangent := (span+UP*(4*lift*(1-2*t))).normalized()
		var ring := PackedVector3Array()
		for j in count:
			ring.append(center+side.rotated(tangent,TAU*j/count)*radius*(1.0-.33*t))
		if i:
			for j in count:
				var k := (j+1)%count
				m.panel(previous[j],previous[k],ring[k],ring[j],STREAM,JET,
						Vector2(0,1.0/steps),Vector2(phase,float(i-1)/steps))
		previous = ring
