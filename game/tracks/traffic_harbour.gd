extends RefCounted
## Parked vehicles are part of Terrain. Triangle numbers refer to the unmirrored
## input, before road repairs or other render-only changes. Check the texture
## at each anchor so a replacement map need not share the original topology.
const STEEL := Color(0.35,0.42,0.47,0.75)
const BRIGHT := Color(0.79,0.85,0.88,0.5)
const DARK := Color(0.105,0.114,0.129,0.25)
const SAFETY := Color(0.99,0.56,0.07)
const Finish = preload("traffic_mesh.gd").Finish

static func detail(mesh, course: int, points: PackedVector3Array, uv: PackedVector2Array) -> Dictionary:
	var surfaces := {}
	if points.size()!=uv.size():
		return surfaces
	match course:
		4:
			for start: int in [6100,7407]:
				var last := 6173 if start==6100 else 7501
				if _tile(uv,start+32)==106 and _tile(uv,start+28)==123 and _tile(uv,last) in [5,58]:
					_snowcat(mesh,points,surfaces,start,6166 if start==6100 else 7490)
		5:
			if (_tile(uv,1059,20)==88 and _tile(uv,985,20)==149 and _tile(uv,813,20)==149
					and _tile(uv,648,20)==74 and _tile(uv,321,20)==91):
				_trawler(mesh,points,surfaces,803,821,841,900)
				_trawler(mesh,points,surfaces,975,947,993,1058)
				_freighter(mesh,points,surfaces)
				_crane(mesh,points,surfaces)
		6:
			# Cab and cargo box may be separated by two road triangles.
			for pair in [[2148,2134],[2172,2188],[2317,2303],[2901,2887],[2971,2957],
					[6392,6378],[6440,6456],[6543,6529],[6565,6579]]:
				if _tile(uv,pair[0]+13) in [125,147] and _tile(uv,pair[1]+13)==128:
					_truck(mesh,points,surfaces,pair[0],pair[1])
	return surfaces

static func _tile(uv: PackedVector2Array, triangle: int, rows := 16) -> int:
	if 3*triangle+2>=uv.size():
		return -1
	var at := uv[3*triangle]
	return floori(at.x*16)+16*floori(at.y*rows)

static func _mark(surfaces: Dictionary, start: int, count: int, finish: int) -> void:
	for i in range(start,start+count):
		surfaces[i] = finish

# Opposite corners of the shared diagonal give the centre of a quad.
static func _centre(p: PackedVector3Array, t: int) -> Vector3:
	var centre := Vector3.ZERO
	for i in 3:
		var v := p[3*t+i]
		if v==p[3*t+3] or v==p[3*t+4] or v==p[3*t+5]:
			centre += v*0.5
	return centre

static func _truck(mesh, p: PackedVector3Array, surfaces: Dictionary, cab: int, cargo: int) -> void:
	var front := _centre(p,cab+2)
	var rear := _centre(p,cargo+2)
	if front.distance_to(rear)<7.0 or front.distance_to(rear)>8.0:
		return
	_mark(surfaces,cab,8,Finish.PAINT)
	_mark(surfaces,cab+8,2,Finish.GLASS)
	_mark(surfaces,cab+10,4,Finish.SIDE_GLASS)
	_mark(surfaces,cargo,14,Finish.METAL)
	var length_axis := (rear-front).normalized()
	var side := length_axis.cross(Vector3.UP).normalized()
	var up := Vector3.UP
	var bumper := front-length_axis*0.11-up*0.19
	mesh.rod(bumper-side*1.93,bumper+side*1.93,0.14,BRIGHT)
	mesh.rod(rear-side*1.93,rear+side*1.93,0.105,STEEL)
	for sign_x: float in [-1.0,1.0]:
		var out := side*sign_x
		for axle: float in [0.285,0.785]:
			var hub := front.lerp(rear,axle)+out*1.90-up*0.055
			mesh.wheel(hub,out,0.795,0.54)
		var lamp := front+out*1.48-up*0.04
		mesh.rod(lamp,lamp-length_axis*0.14,0.23,BRIGHT,14)
		mesh.rod(lamp-length_axis*0.14,lamp-length_axis*0.18,0.18,Color(1.0,0.88,0.53,0.5),14)
		var tail := rear+out*1.36
		mesh.rod(tail,tail+length_axis*0.15,0.15,Color(0.82,0.07,0.04))
		var mirror := front+length_axis*0.67+up*0.84+out*2.35
		mesh.rod(mirror-out*0.55,mirror,0.05,BRIGHT,6)
		mesh.rod(mirror-up*0.145,mirror+up*0.145,0.127,STEEL)
		var seam := front.lerp(rear,0.5)+out*1.97
		mesh.rod(seam+up*0.38,seam+up*1.36,0.069,BRIGHT)
		mesh.rod(seam+up*1.36,rear+out*1.97+up*1.36,0.074,STEEL)
	var brow := front+length_axis*0.59+up*1.326
	mesh.rod(brow-side*1.91,brow+side*1.91,0.089,BRIGHT)
	for i in 5:
		var light := brow+side*(i-2)*0.71+up*0.061
		mesh.rod(light-length_axis*0.14,light+length_axis*0.14,0.091,SAFETY,8)

# A slightly scalloped overhang, on the physical plane of the roof or tread.
# Recess the rim into the body to seal the edge even on a banked slope.
static func snow_cap(mesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, depth: float) -> void:
	var first: int = mesh.points.size()
	var centre := (a+b+c+d)*0.25
	var corners := PackedVector3Array([a,b,c,d])
	var last := PackedVector3Array()
	for ring: Vector2 in [Vector2(1.0,-0.16),Vector2(1.042,0.42),Vector2(0.95,0.82),Vector2(0.7,1.0)]:
		var row := PackedVector3Array()
		for i in 16:
			var j := i/4
			var edge := corners[j].lerp(corners[(j+1)%4],float(i%4)/4.0)
			var wave := sin(4.7*i+a.x)*0.08
			var reach := ring.x*(0.952 if i%4==0 else 1.0)+0.16*wave
			row.append(centre.lerp(edge,reach)+Vector3.UP*depth*(ring.y+wave))
		if not last.is_empty():
			var snow := Color("b4cfe5",0.25).lerp(Color("f4faff",0.25),ring.y)
			for k in row.size():
				mesh.face(last[k-1],last[k],row[k],row[k-1],snow)
		last = row
	for i in range(0,16,2):
		mesh.face(last[i],last[i+1],last[(i+2)%16],centre+Vector3.UP*depth*1.16,Color("f7fbff",0.25))
	for i in range(first,mesh.points.size()):
		mesh.tags[i] = Vector2(3,1)

static func _snowcat(mesh, p: PackedVector3Array, surfaces: Dictionary, start: int, ends: int) -> void:
	_mark(surfaces,start,32,Finish.REPLACED)
	_mark(surfaces,start+32,2,Finish.PAINT)
	_mark(surfaces,start+34,8,Finish.WINDOWS)
	_mark(surfaces,start+42,4,Finish.PAINT)
	_mark(surfaces,ends,8 if start==6100 else 7,Finish.REPLACED)
	if start==7407:
		surfaces[7501] = Finish.REPLACED
	var roof := 3*(start+32)
	var a := p[roof]
	var b := p[roof+1]
	var c := p[roof+2]
	var d := p[roof+5]
	snow_cap(mesh,a*mesh.units,b*mesh.units,c*mesh.units,d*mesh.units,0.86)
	var rail := a.lerp(d,0.2)+Vector3.UP*0.42
	var far := b.lerp(c,0.2)+Vector3.UP*0.42
	mesh.rod(rail,far,0.105,STEEL)
	for f: float in [0.14,0.86]:
		var lamp := rail.lerp(far,f)
		mesh.rod(lamp,lamp+Vector3.UP*0.16,0.16,SAFETY)
	# The original track blocks also hid the open floor of the cab.
	var chassis := p.slice(3*(start+42),3*(start+46))
	for i in chassis.size():
		chassis[i] *= mesh.units
	mesh.face(chassis[1],chassis[2],chassis[7],chassis[8],DARK)
	mesh.face(chassis[0],chassis[1],chassis[8],chassis[11],STEEL)
	mesh.face(chassis[5],chassis[6],chassis[7],chassis[2],STEEL)
	# Pack the ledges below the two windscreens. Let the snow lap up
	# against the panes, overlapping the banks above both tracks.
	var sill := (a-d).slide(Vector3.UP).normalized()*0.22
	for i: int in [34,38]:
		var j := 3*(start+i)
		var left: Vector3 = p[j+1]*mesh.units
		var right: Vector3 = p[j+2]*mesh.units
		snow_cap(mesh,left-sill,right-sill,right+sill,left+sill,0.29)
		sill = -sill
	# Work in physical space. The two machines have different pitch and roll.
	# The original top corners define the length and width of each track.
	var edge := 3*(start+28)
	for i in 2:
		var outer := p[edge] if i==0 else p[edge+8]
		var tip := p[edge+5] if i==0 else p[edge+9]
		var inner := p[3*(start+34)+2] if i==0 else p[3*(start+34)+1]
		var end := p[3*(start+38)+1] if i==0 else p[3*(start+38)+2]
		var span := (inner-outer+end-tip)*0.5
		_track(mesh,outer*mesh.units,tip*mesh.units,span*mesh.units)

static func _track(mesh, a: Vector3, b: Vector3, width: Vector3) -> void:
	const RADIUS := 0.63
	const HEIGHT := 0.135
	var along := (b-a).normalized()
	var up := along.cross(width).normalized()
	if up.y<0:
		var swap := a
		a = b
		b = swap
		along = -along
		up = -up
	width -= along*along.dot(width)
	var axis := width.normalized()
	snow_cap(mesh,a,b,b+width,a+width,0.64)
	a -= up*RADIUS
	b -= up*RADIUS
	# Each semicircle wraps a drive wheel. The straight runs between them
	# carry two smaller road rollers and transverse steel grousers.
	var belt := PackedVector3Array()
	var radial := PackedVector3Array()
	for side in 2:
		var origin := b if side==0 else a
		var finish := a if side==0 else b
		var sign_y := 1.0 if side==0 else -1.0
		for i in 8:
			var angle := PI*i/8
			belt.append(origin)
			radial.append(sign_y*(up*cos(angle)+along*sin(angle)))
		for i in 13:
			belt.append(origin.lerp(finish,i/13.0))
			radial.append(-sign_y*up)
	for i in belt.size():
		var u := belt[i-1]+radial[i-1]*RADIUS
		var v := belt[i]+radial[i]*RADIUS
		var s := u-radial[i-1]*HEIGHT
		var t := v-radial[i]*HEIGHT
		mesh.face(u,u+width,v+width,v,DARK)
		mesh.face(t,t+width,s+width,s,DARK)
		mesh.face(u,v,t,s,DARK)
		mesh.face(v+width,u+width,s+width,t+width,DARK)
		var shoe := (u+v)*0.5
		mesh.rod(shoe/mesh.units,(shoe+width)/mesh.units,0.063,STEEL,6)
	# The chassis and double-sided drums are visible through the open belt.
	var axle := width*0.49
	mesh.rod((a+axle)/mesh.units,(b+axle)/mesh.units,0.24,STEEL)
	for i in 4:
		var centre := a.lerp(b,i/3.0)
		var radius := RADIUS-HEIGHT
		if i in [1,2]:
			radius -= 0.094
			centre -= up*0.094
		var outer := centre+axis*0.045
		var inner := centre+width-axis*0.045
		mesh.band(outer,inner,axis,radius,radius,DARK,20)
		mesh.band(inner,inner,axis,radius,0,STEEL,20)
		var hub := outer-axis*0.066
		mesh.band(outer,outer,-axis,radius,radius*0.83,DARK,20)
		mesh.band(outer,hub,-axis,radius*0.83,radius*0.74,SAFETY,20)
		mesh.band(hub,hub,-axis,radius*0.74,radius*0.47,SAFETY,20)
		mesh.band(hub,outer,-axis,radius*0.47,radius*0.35,STEEL,16)
		mesh.band(outer,hub-axis*0.07,-axis,radius*0.35,radius*0.31,BRIGHT,16)
		mesh.band(hub-axis*0.07,hub-axis*0.07,-axis,radius*0.31,0,STEEL,16)

static func _bulwark(mesh, line: Array, height: float) -> void:
	var lift := Vector3.UP*height
	for i in line.size():
		var a: Vector3 = line[i]
		var b: Vector3 = line[(i+1)%line.size()]
		mesh.rod(a,b,0.107,DARK,8)
		mesh.rod(a+lift,b+lift,0.062,BRIGHT,8)
		var spans := ceili(a.distance_to(b)/2.65)
		for j in spans:
			var post := a.lerp(b,float(j)/spans)
			mesh.rod(post,post+lift,0.055,STEEL,6)

static func _trawler(mesh, p: PackedVector3Array, surfaces: Dictionary, mast: int, hull: int, deck: int, roof: int) -> void:
	_mark(surfaces,mast,10,Finish.METAL)
	_mark(surfaces,mast+10,8,Finish.TRAWLER_GLASS)
	_mark(surfaces,hull,16,Finish.PAINT)
	_mark(surfaces,deck,4,Finish.PAINT)
	_mark(surfaces,roof-6,8,Finish.PAINT)
	var h := 3*hull
	var line := [p[h+27],p[h+1],p[h+2],p[h+9],p[h+15],p[h+16],p[h+3],p[h+32]]
	_bulwark(mesh,line,0.294)
	var m := 3*mast
	var main := p[m+20]
	mesh.rod(p[m+18],main,0.11,STEEL)
	mesh.rod(p[m],p[m+2],0.09,STEEL)
	mesh.rod(p[m+2],p[m+8],0.045,DARK,6)
	var arm := (p[h+15]-p[h+9]).normalized()*1.41
	var radar := main-Vector3.UP*0.28
	mesh.rod(radar-arm,radar+arm,0.087,BRIGHT)
	for i in [2,5]:
		mesh.rod(main,line[i],0.031,STEEL,6)
	var r := 3*roof
	for i in [0,5]:
		mesh.rod(p[r+i],p[r+i]+Vector3.UP*0.095,0.155,STEEL)

static func _freighter(mesh, p: PackedVector3Array, surfaces: Dictionary) -> void:
	for span in [[307,6],[350,2],[367,2],[387,4],[407,2],[425,4],[447,2],[465,3]]:
		_mark(surfaces,span[0],span[1],Finish.PAINT)
	_mark(surfaces,313,16,Finish.WINDOWS)
	_mark(surfaces,369,6,Finish.METAL)
	_bulwark(mesh,[p[1050],p[1051],p[1052],p[1055]],0.44)
	_bulwark(mesh,[p[1102],p[1101],p[1221],p[1341],p[1346],p[1226],p[1106],p[1103]],0.46)
	var base := _centre(p,350)
	var top := base+Vector3.UP*3.35
	var across := (p[1055]-p[1050]).normalized()
	mesh.rod(base,top,0.16,STEEL)
	for i in 2:
		var at := top-Vector3.UP*(0.6+i*1.3)
		var arm := across*(1.9+i)
		mesh.rod(at-arm,at+arm,0.125,BRIGHT)
	for side in [-1,1]:
		var stack := base+across*float(side)*3.25
		mesh.rod(stack,stack+Vector3.UP*1.41,0.69,STEEL)
		mesh.rod(stack+Vector3.UP*1.41,stack+Vector3.UP*1.65,0.73,DARK)
	mesh.rod(p[1107],p[1111],0.137,STEEL)
	mesh.rod(p[1111],p[1115],0.055,BRIGHT)

static func _crane(mesh, p: PackedVector3Array, surfaces: Dictionary) -> void:
	_mark(surfaces,648,8,Finish.CRANE_GLASS)
	_mark(surfaces,656,7,Finish.METAL)
	_mark(surfaces,672,2,Finish.PAINT)
	var apex := p[659*3]
	var tip := p[659*3+1]
	var base := _centre(p,672)
	mesh.rod(base-Vector3.UP*1.44,base-Vector3.UP*2.95,0.88,STEEL)
	for i in 2:
		var foot := p[3*(656+i)+(2 if i==0 else 0)]
		var head := p[3*(656+i)+(0 if i==0 else 2)]
		var joint := p[3*659+2] if i==0 else p[3*660]
		mesh.rod(foot,head,0.093,STEEL)
		mesh.rod(head,apex,0.126,SAFETY)
		mesh.rod(foot,joint,0.126,SAFETY)
		mesh.rod(joint,tip,0.108,SAFETY)
		var last := head
		for j in range(1,7):
			var t := j/6.0
			var next := foot.lerp(joint,t) if j%2 else head.lerp(apex,t)
			mesh.rod(last,next,0.07,STEEL,6)
			last = next
	mesh.rod(apex,tip,0.12,SAFETY)
	var block := tip-Vector3.UP*1.55
	mesh.rod(tip,block,0.049,DARK)
	mesh.box(block,Vector3(0.53,0.30,0.46),SAFETY)
	mesh.rod(block,block+Vector3.DOWN*0.36,0.09,STEEL)
	mesh.rod(block+Vector3.DOWN*0.36,block+Vector3(0.32,-0.23,0),0.09,STEEL)
