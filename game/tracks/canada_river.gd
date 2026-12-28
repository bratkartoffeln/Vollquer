extends RefCounted
## Display geometry only. Work in the original Terrain space, so the parent
## supplies the reflection and the shared paint supplies camera projection.
const Level = preload("level.gd")
const TIMBER := Color(0.39,0.225,0.122)
const IRON := Color(0.187,0.161,0.14)
var mesh := SurfaceTool.new()

static func add_to(level: Level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if terrain==null or terrain.has_node("RiverAndBridges"):
		return
	level.paint.set_shader_parameter("river_sign",-1.0 if level.reflected else 1.0)
	var builder := new()
	builder._build(terrain,level.paint)

func _build(terrain: MeshInstance3D, paint: ShaderMaterial) -> void:
	var arrays := terrain.mesh.surface_get_arrays(0)
	var p: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The original panels are pairs of consecutive triangles, with the
	# fourth corner at i+3. Ignore vertical faces sharing a deck texture.
	for i in range(0,p.size()-5,3):
		var tile := Vector2i(uv[i]*16)
		var id := tile.y*16+tile.x
		if id not in [1,19,29,199,248,249,250] or p[i]!=p[i+4] or p[i+2]!=p[i+5]:
			continue
		var a := p[i+1]
		var b := p[i]
		var c := p[i+3]
		var d := p[i+2]
		if id in [1,19] and a.distance_to(b)>7 and a.distance_to(d)>6 and absf(a.y-d.y)<0.2:
			_deck(a,b,c,d,id)
		elif id==199 and a.distance_to(b)>7:
			_rail((a+d)*0.5,(b+c)*0.5)
		elif id==29 and b.y> -1 and i+11<p.size():
			_falls(c,d,p[i+6],p[i+7])
		elif id==248:
			# The landing has a two-panel X. Follow each half to the
			# shared diagonal centre, so it remains on the curved slope.
			_brace(a,b,c,d,0)
		elif id==249:
			_brace(a,b,c,d,1)
		elif id==250:
			_brace(d,c,b,a,-1)
	var detail := MeshInstance3D.new()
	detail.name = "RiverAndBridges"
	detail.mesh = mesh.commit()
	detail.material_override = paint
	detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	terrain.add_child(detail)

func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,colour: Color,
		tile := -1, u := 0.0, v := 1.0, s := 0.0, t := 1.0) -> void:
	mesh.set_color(colour)
	mesh.set_uv2(Vector2(3,1) if tile<0 else Vector2.ZERO)
	var origin := Vector2(tile%16,floori(tile/16.0))+Vector2(0.03,0.03) if tile>=0 else Vector2.ONE*0.5
	var span := 0.94 if tile>=0 else 0.0
	var corners := [a,b,c,d]
	for k in [0,1,2,0,2,3]:
		var st := Vector2(u if k in [0,3] else v,s if k<2 else t)
		mesh.set_uv((origin+st*span)/16.0)
		mesh.add_vertex(corners[k])

func _deck(a: Vector3,b: Vector3,c: Vector3,d: Vector3,tile: int) -> void:
	for i in 16:
		# Three facets per slat. Sink the seam into the original board.
		var top := 0.039+0.006*sin(i*7.4)
		var l := Vector3.ZERO
		var r := Vector3.ZERO
		var last := 0.0
		for edge: float in [0.0,0.073,0.927,1.0]:
			var u := (i+edge)/16.0
			var lift := Vector3.UP*(top if edge>0 and edge<1 else -0.01)
			var left := a.lerp(b,u)+lift
			var right := d.lerp(c,u)+lift
			if edge>0:
				_quad(l,left,right,r,Color.WHITE,tile,last,u)
			l = left
			r = right
			last = u

func _beam(a: Vector3,b: Vector3,width: float,colour: Color) -> void:
	var tangent := (b-a).normalized()
	var side := tangent.cross(Vector3.UP if absf(tangent.y)<0.95 else Vector3.FORWARD).normalized()*width*0.5
	var up := side.cross(tangent)
	var ring := [up-side,up+side,-up+side,-up-side]
	for i in 4:
		var l: Vector3 = ring[i]
		var r: Vector3 = ring[(i+1)%4]
		var face := (l+r).normalized()
		var tone := 0.83+0.28*face.y+0.1*face.x
		_quad(a+l,b+l,b+r,a+r,Color(colour.r*tone,colour.g*tone,colour.b*tone))
	_quad(a+ring[0],a+ring[1],a+ring[2],a+ring[3],colour)
	_quad(b+ring[0],b+ring[1],b+ring[2],b+ring[3],colour)

func _brace(a: Vector3,b: Vector3,c: Vector3,d: Vector3,half: int) -> void:
	var out := (b-a).cross(d-a).normalized()*0.22
	if out.z<0:
		out = -out
	_beam(a+out,b+out,0.42,TIMBER)
	if half!=1:
		_beam(a+out,d+out,0.43,TIMBER)
	if half!=0:
		_beam(b+out,c+out,0.43,TIMBER)
	var left := (a+d)*0.5
	var right := (b+c)*0.5
	_beam((left if half==1 else a)+out,(right if half==0 else c)+out,0.34,TIMBER)
	_beam((left if half==1 else d)+out*1.9,(right if half==0 else b)+out*1.9,0.34,TIMBER)

func _rail(a: Vector3,b: Vector3) -> void:
	var lift := Vector3.UP*0.68
	_beam(a+lift,b+lift,0.25,TIMBER)
	for u: float in [0.028,0.50,0.972]:
		var foot := a.lerp(b,u)
		_beam(foot-Vector3.UP*0.055,foot+lift,0.31,TIMBER)
		_beam(foot+Vector3.UP*0.045,foot+Vector3.UP*0.145,0.34,IRON)

func _falls(a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	# The curtain accelerates over the lip and bows out towards the spray.
	var last := PackedVector3Array()
	for row in 17:
		var v := row/12.0
		var strip := PackedVector3Array()
		for col in 37:
			var u := col/36.0
			var start := a.lerp(b,u)
			var end := c.lerp(d,u)
			var edge := smoothstep(0.0,0.12,minf(u,1.0-u))
			var p := start.lerp(end,v)
			p.y = lerpf(start.y,end.y,v*v)
			p.z += edge*(0.9+0.17*sin(53.0*u))*sin(PI*v)
			if row>=12:
				# Fold the water into a ragged white ridge at impact.
				var foam := (row-12)/4.0
				p = end+Vector3(-0.74,0,1.58)*foam
				p.y += edge*sin(PI*foam)*(0.35+0.12*sin(69.0*u)+0.09*sin(28.0*u))-0.07*foam
			strip.append(p)
			if row and col:
				_quad(last[col-1],strip[col-1],p,last[col],Color.WHITE,29,
						(row-1)/16.0,row/16.0,(col-1)/36.0,u)
		last = strip
