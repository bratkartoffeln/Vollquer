extends RefCounted
## The paved deck reuses every physical gate, including fork tangents.
const M = preload("model.gd")
const Land = preload("land.gd")
const SURFACES := {
	"asphalt":[M.ASPHALT,"68676b"], "concrete":[M.ASPHALT,"a5a29b"],
	"cobbles":[M.SETTS,"afa693"], "wood":[M.BOARDS,"ad7548"],
	"gravel":[M.GRAVEL,"bc916a"], "wet_wood":[M.BOARDS,"6a787f"],
	"sawdust":[M.STRAW,"dcaa64"], "beer":[M.BOARDS,"e9a945"], "mud":[M.GRAVEL,"70472b"]
}
const WHITE := Color("fff7de")
const RED := Color("de3324")
const CHROME := Color("cfd2cd")
const OAK := Color("99592e")
var road := M.new()
var m := M.new()
var course

func build(scene,layout) -> Node3D:
	course = layout
	var verges: Array[M] = []
	for branch in layout.lengths.size():
		var stations: PackedFloat32Array = layout.stations(branch)
		for i in stations.size()-1:
			var d := stations[i]
			if layout.gap(d,branch) or (not branch and d>=4136 and d<4152):
				continue
			_span(branch,d,stations[i+1],i)
			# Bound the kerbs and upright posts separately. The chase camera
			# normally sees only one or two of the 128 metre strips.
			if (i+1)%32==0:
				verges.append(m)
				m = M.new()
		if not m.points.is_empty():
			verges.append(m)
			m = M.new()
	# The single road surface remains inspectable in the level editor.
	var parent := road.node(scene,"Terrain")
	for i in verges.size():
		var strip := verges[i].node(parent,"Roadside_%02d" % i)
		strip.extra_cull_margin = 16
	return parent

func _span(branch: int,d: float,end: float,i: int) -> void:
	var a: Transform3D = course.frame(d,branch)
	var b: Transform3D = course.frame(end,branch)
	var w: float = course.width(d,branch)*0.5
	var v: float = course.width(end,branch)*0.5
	var kind: String = course.material(d,branch)
	var surface: Array = SURFACES[kind]
	var y := -0.024 if branch else 0.0
	a.origin.y += y
	b.origin.y += y
	var la := a.origin-a.basis.x*w
	var lb := b.origin-b.basis.x*v
	var ra := a.origin+a.basis.x*w
	var rb := b.origin+b.basis.x*v
	if branch:
		la = course.merge_corner(la,d,branch)
		lb = course.merge_corner(lb,end,branch)
		ra = course.merge_corner(ra,d,branch)
		rb = course.merge_corner(rb,end,branch)
	var scale := 3.2 if kind in ["cobbles","wood","wet_wood","beer"] else 5.2
	var color := Color(surface[1])
	var covered := not branch and ((d>=1976 and d<2104) or (d>=4760 and d<4800) or (d>=5672 and d<5864) \
			or (d>=816 and d<832) or (d>=36 and d<52))
	if covered or (branch in [1,2] and d>=20 and end<course.lengths[branch]-20) or (branch==4 and d>=22 and end<104):
		color = color.darkened(0.28)
	road.panel(la,ra,rb,lb,color,surface[0],Vector2(w+v,end-d)/scale,Vector2(0,fposmod(d/scale,1.0)))
	# Masonry beneath the dungeon exit spans the edge of the castle moat.
	if branch==4 and d>=76 and d<122:
		var base := Vector3.DOWN*18*M.Y
		m.panel(la,lb,lb+base,la+base,Color("968475"),M.STONE,Vector2(1,4))
		m.panel(ra,rb,rb+base,ra+base,Color("968475"),M.STONE,Vector2(1,4))
	var bridge := not branch and Land.bridge(d)
	var motorway := not branch and (d<560 or d>=6176)
	if motorway:
		var outer := a.basis.x*16
		var other := b.basis.x*16
		road.panel(la-outer,la-a.basis.x,lb-b.basis.x,lb-other,Color("63646c"),M.ASPHALT,Vector2(3,0.8))
		road.quad(la,la-outer*.065,lb-other*.065,lb,Color("8ca34e"))
		for j: float in [0.375,0.625]:
			if i%2==0:
				_line(la.lerp(ra,j),lb.lerp(rb,j),a,b,0.20,WHITE)
				var lane := .375 if j<.5 else .6875
				_line(la-outer*lane,lb-other*lane,a,b,0.18,WHITE)
		_line(la-outer*.96,lb-other*.96,a,b,0.22,WHITE)
	if kind=="asphalt" and i%3==0 and not motorway and (d>=2250 or d<1480):
		_line(a.origin,b.origin,a,b,0.145,WHITE)
	if not branch and d==0:
		for j in 28:
			for z in 2:
				var p := a*Vector3((j-13.5)*0.69,0.02,z*0.68)
				m.box(p,Vector3(0.69,0.015,0.68),WHITE if (j+z)%2 else Color("26272a"),a.basis)
	if not branch and (d<24 or (d>=6176 and d<=6196)) and i%2==0:
		for side: int in [-1,1]:
			var p := a*Vector3(side*3.4,0.02,0)
			m.box(p,Vector3(3.2,0.015,0.15),WHITE,a.basis)
			m.box(p+a.basis.x*side*1.52+a.basis.z*.75,Vector3(0.15,0.015,1.5),WHITE,a.basis)
	for side: int in [-1,1]:
		var x := la if side<0 else ra
		var z := lb if side<0 else rb
		var first := a.basis.x*side
		var last := b.basis.x*side
		var open: bool = not course.rail(d,side,branch)
		if open:
			continue
		var urban := kind=="cobbles" or covered
		var curb := (i%2==0 and not urban and not motorway and (d>=540 and d<848 or d>=3580 and d<4100))
		var edge := WHITE if not urban else Color("e1c08c")
		var rail := Color("796357") if urban else CHROME
		var timber := kind in ["wood","gravel","wet_wood","mud"] or d>=2950 and d<3600 or branch!=0
		if timber:
			rail = OAK
		var wide := 0.48 if motorway else 0.23
		_line(x-first*wide,z-last*wide,a,b,0.2 if motorway else 0.31,RED if curb else edge)
		var walk := (1.42 if urban else 0.5) if not bridge else 0.23
		var up := Vector3.UP*M.Y
		var base := up*0.23
		var height := 1.15 if bridge else (0.32 if urban or branch or covered else 0.78)
		if not urban and not bridge:
			height = 0.85
		var lip := base if urban else 0.01*up
		var p := x+first*walk
		var q := z+last*walk
		m.panel(x+lip,p+lip,q+lip,z+lip,Color("dbbe97") if urban else Color("928267"),M.SETTS,Vector2(walk/4,1))
		m.quad(x,x+lip,z+lip,z,Color("84634b"))
		var drop := up*(1.55 if bridge else 4.7)
		m.panel(p+lip,q+lip,q-drop,p-drop,Color("897464"),M.STONE,Vector2(1,1))
		if height>0.4:
			var lo := up*(height-0.36)
			var hi := up*height
			m.quad(x+lo,z+lo,z+hi,x+hi,rail.darkened(.22))
			m.quad(x+hi,z+hi,z+hi+last*.22,x+hi+first*.22,rail)
			m.quad(x+hi+first*.22,z+hi+last*.22,z+lo+last*.22,x+lo+first*.22,rail.darkened(.24))
			m.box(x+hi*.5+first*.11,Vector3(.17,hi.y,.20),rail.darkened(.35),a.basis)
			if i%2==0:
				m.box(x+hi+first*.1,Vector3(.22,.075,.29),RED if side>0 else WHITE,a.basis)
		if bridge and i%3==0 and not (d>609 and d<645 or d>5945 and d<6004 or d>4920 and d<5016):
			m.cylinder(x-up*11,0.79,22*M.Y,Color("968877"),8)
	if bridge:
		var fall := Vector3.DOWN*1.55*M.Y
		m.quad(la+fall,ra+fall,rb+fall,lb+fall,Color("574643"))

func _line(p: Vector3,q: Vector3,a: Transform3D,b: Transform3D,width: float,color: Color) -> void:
	var lift := Vector3.UP*0.016
	var x := a.basis.x*0.5*width
	var y := b.basis.x*0.5*width
	road.quad(p-x+lift,p+x+lift,q+y+lift,q-y+lift,color)
