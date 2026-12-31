extends "traffic_mesh.gd"
## Cape Thor. Assemble each vessel in metres, port to +X and bow to +Z.
## The quay and water have holes cut for the hulls. Use their exact edges
## for the bottom strake and the two navigation lights for the local frame.
const Parts = preload("traffic_mesh.gd")
const IVORY := Color("e6e3d3")
const NAVY := Color("20374a",0.75)
const RED := Color("b33e24")
const OCHRE := Color("e0a12a")
const IRON := Color("353f45",0.25)
const ROPE := Color("b2a380",0.25)
const ORANGE := Color("fa5d1e")
const DECK := Color("547363",0.25)

# One half of the gunwale from transom to stem. Each cubic ends over
# a corner of the original waterline, with a much finer entry at the bow.
const CUTTER := [
	Vector3(0,2.52,-3.78),Vector3(1.7,2.52,-3.78),Vector3(2.6,2.50,-3.75),Vector3(3.21,2.46,-3.01),
	Vector3(3.83,2.41,-2.27),Vector3(4.10,2.36,-1.23),Vector3(4.10,2.36,0),
	Vector3(4.10,2.36,1.8),Vector3(4.15,2.41,3.33),Vector3(3.80,2.57,4.76),
	Vector3(3.45,2.73,6.19),Vector3(2.71,2.92,7.23),Vector3(1.73,3.09,8.16),
	Vector3(1.10,3.20,8.76),Vector3(0.35,3.31,9.34),Vector3(0,3.33,9.34)
]
const FREIGHTER := [
	Vector3(0,6.98,-15.08),Vector3(3.54,6.98,-15.08),Vector3(5.77,6.98,-15.08),Vector3(5.92,6.98,-13.02),
	Vector3(6.07,6.98,-10.96),Vector3(6.03,6.96,-5),Vector3(6.03,6.96,0),
	Vector3(6.03,6.96,5),Vector3(6.03,6.96,10),Vector3(5.98,7.00,13.3),
	Vector3(5.82,7.13,23.86),Vector3(4.81,8.25,32.20),Vector3(0,8.63,34.80)
]

var frame: Transform3D

# Small-angle roll and pitch about the waterline. Each plane gives the
# vertical offset in metres at (world X, world Z). Both the light sprites
# and the material read the same three planes, including in split screen.
const CENTERS := [Vector2(68,105),Vector2(47,123),Vector2(63,137)]

static func swell(clock: float, mirrored: bool) -> PackedVector3Array:
	var planes := PackedVector3Array()
	for i in CENTERS.size():
		var center: Vector2 = CENTERS[i]
		var a := center.dot(Vector2(0.19,0.16))-1.42*clock
		var b := center.dot(Vector2(0.08,-0.095))-0.85*clock
		var lift := 0.058*sin(a)+0.029*sin(b)
		var tilt := Vector2(0.76,0.65)*cos(a)*0.018+Vector2(0.65,-0.76)*cos(b)*0.006
		if i==2:
			tilt *= 0.37
			lift *= 0.57
		planes.append(Vector3(-tilt.x if mirrored else tilt.x,tilt.y,lift-center.dot(tilt)))
	return planes

static func afloat(point: Vector3, plane: Vector3) -> Vector3:
	var height := (point.y+15.665)*SCALE.y
	return point+Vector3(-plane.x*height,plane.dot(Vector3(point.x,point.z,1))/SCALE.y,-plane.y*height)

# The broken ice in the atlas has no free edges. Give some slabs their
# own freeboard and tilt, batching them by basin for frustum culling.
static func pack_ice() -> Array[Parts]:
	var batches: Array[Parts] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 340
	# Centres on the water triangles, with room for the underwater skirt.
	for basin in [
		[Vector3(75.1,-15.64,125),Vector3(78.5,-15.65,109.5),Vector3(39,-15.64,143.3),
			Vector3(31.2,-15.63,137.9),Vector3(27.1,-15.67,156.5),Vector3(35.7,-15.63,166.5),
			Vector3(7,-15.72,168.9),Vector3(28,-15.67,199.5),Vector3(45.4,-15.66,187.2)],
		[Vector3(-183.3,-19.53,198.3),Vector3(-197.8,-19.62,184.2),
			Vector3(-202.1,-19.52,205.3),Vector3(-235.8,-19.53,186.5)],
		[Vector3(-153.7,-29.23,-14.4),Vector3(-184.8,-29.23,-27.2),
			Vector3(-201.9,-29.23,-48.8),Vector3(-221.6,-29.23,-40),Vector3(-275.9,-29.23,-72.9)]
	]:
		var sheet := new()
		for p: Vector3 in basin:
			sheet._floe(p*SCALE,rng)
		batches.append(sheet)
	return batches

func _floe(center: Vector3, rng: RandomNumberGenerator) -> void:
	var first := points.size()
	var base := PackedVector3Array()
	var rim := PackedVector3Array()
	var top := PackedVector3Array()
	var width := rng.randf_range(0.9,1.7) if center.x>0 else rng.randf_range(1.6,2.8)
	var angle := rng.randf_range(0,TAU)
	var sides := rng.randi_range(10,15)
	var freeboard := rng.randf_range(0.17,0.27)
	for i in sides:
		var a := TAU*(i+rng.randf_range(-0.2,0.2))/sides
		var r := Vector3(cos(a),0,0.68*sin(a)).rotated(Vector3.UP,angle)*width*rng.randf_range(0.55,1.0)
		base.append(center+r*1.04-Vector3.UP*0.52)
		rim.append(center+r+Vector3.UP*freeboard*rng.randf_range(0.29,0.7))
		top.append(center+r*rng.randf_range(0.73,0.95)+Vector3.UP*freeboard*rng.randf_range(0.83,1.19))
	_strip(base,rim,Color("79afc2"))
	_strip(rim,top,Color("bbd9e5"))
	_cap(top,Color("d4e4ee"))
	for i in range(first,points.size()):
		tags[i] = Vector2(3.0,1.25)
		uv[i] = Vector2(points[i].x-center.x,points[i].z-center.z)

func append_to(batch: Parts, raw: PackedVector3Array, roof: int) -> void:
	var cargo := roof==350
	var port := raw[3*roof]
	var starboard := raw[3*roof+5]
	var left := (port-starboard).slide(Vector3.UP).normalized()
	var origin := (port+starboard)*0.5
	var h := 3*(821 if roof==900 else 947)
	var corners := [h+29,h+42,h,h+10,h+18,h+5,h+4,h+30]
	if cargo:
		corners = [307*3+1,307*3,389*3,425*3+1,387*3+2,309*3+2,309*3+1]
	origin.y = raw[corners[0]].y
	frame = Transform3D(Basis(left,Vector3.UP,left.cross(Vector3.UP)),origin)
	var water := PackedVector3Array()
	for i in corners:
		water.append((frame.inverse()*raw[i])*SCALE)
	water.insert(0,(water[0]+water[-1])*0.5)
	if not cargo:
		water.insert(5,(water[4]+water[5])*0.5)
	var yellow := roof==1058
	_hull(water,cargo,yellow)
	if cargo:
		_freighter()
	else:
		_cutter(yellow)
	# Keep all three vessels in the harbour's single existing draw surface.
	var start := batch.points.size()
	var vessel := 3 if cargo else (2 if yellow else 1)
	for i in points.size():
		points[i] = frame*points[i]
		normals[i] = frame.basis*normals[i]
		# Preserve the integer material class (panel or metal).
		tags[i].x += vessel*0.125
	for i in indices.size():
		indices[i] += start
	batch.points.append_array(points)
	batch.normals.append_array(normals)
	batch.colors.append_array(colors)
	batch.tags.append_array(tags)
	batch.uv.append_array(uv)
	batch.indices.append_array(indices)

func _hull(water: PackedVector3Array, cargo: bool, yellow: bool) -> void:
	var curve := FREIGHTER if cargo else CUTTER
	var edge := PackedVector3Array()
	var bottom := PackedVector3Array()
	for i in water.size():
		var side := 1 if i<water.size()/2 else -1
		var k := 3*(i if side>0 else water.size()-i-1)
		var steps := 9 if cargo and k==9 else 4
		for j in steps:
			var t := float(j)/steps
			var a: Vector3 = curve[k]
			var p := a.bezier_interpolate(curve[k+1],curve[k+2],curve[k+3],t if side>0 else 1.0-t)
			p.x *= side
			edge.append(p)
			bottom.append(water[i].lerp(water[(i+1)%water.size()],t))
	# Flared sides. Shade continuously along the hull, with crisp paint
	# boundaries and a projecting rubber rubbing strake just below the rail.
	var paint := Color("95402a") if cargo else (OCHRE if yellow else IVORY)
	var stripe := OCHRE if cargo else (IVORY if yellow else RED)
	# Submerged lip behind the long, unsubdivided edges of the sea mesh.
	var keel := bottom.duplicate()
	var fair := bottom.duplicate()
	for i in keel.size():
		keel[i].y -= 0.25
		# Ease the chines above the fixed (polygonal) contact with the sea.
		fair[i] = bottom[i]*0.4+(bottom[i-1]+bottom[(i+1)%bottom.size()])*0.24 \
				+(bottom[i-2]+bottom[(i+2)%bottom.size()])*0.06
	_strip(keel,bottom,IRON)
	var last := bottom
	for band_data in [[0.13,0.22,IRON],[0.48,0.55,paint],[0.58,0.64,stripe],
			[0.78,0.79,paint],[0.81,0.88,BLACK],[0.87,0.91,BLACK],[0.89,0.87,BLACK],[1.0,1.0,NAVY]]:
		var row := PackedVector3Array()
		for i in edge.size():
			var p := fair[i].lerp(edge[i],band_data[1])
			p.y = lerpf(bottom[i].y,edge[i].y,band_data[0])
			row.append(p)
		_strip(last,row,band_data[2])
		last = row
	var lip := PackedVector3Array()
	var deck := PackedVector3Array()
	var floor_y := 6.46 if cargo else 2.08
	for i in edge.size():
		var p := edge[i]
		var q := p.lerp(Vector3(0,p.y,9 if cargo else 2),0.028)
		lip.append(q)
		# Follow the flare inside the bow. A vertical inner wall would
		# stick through the paint where the deck meets the stem.
		var inset := q.lerp(fair[i],0.85*(1.0-floor_y/p.y))
		deck.append(Vector3(inset.x,floor_y,inset.z))
	_strip(edge,lip,STEEL)
	_strip(lip,deck,DECK if cargo else NAVY)
	_cap(deck,DECK if cargo else Color("8a7455",0.25))
	_rail(lip,0.79 if cargo else 0.53,2.45 if cargo else 1.65)
	if not cargo:
		for side: int in [-1,1]:
			for i in [8,10,12]:
				var tie := lip[i*side]+Vector3.UP*0.53
				var at := Vector3(tie.x+0.31*side,1.17,tie.z)
				_pipe(tie,at+Vector3.UP*0.71,0.035,ROPE)
				rod(at,at+Vector3.UP*0.77,0.21,BLACK,8)
				_pipe(at+Vector3.UP*0.60,at+Vector3.UP*0.68,0.218,ROPE,8)

func _strip(low: PackedVector3Array, high: PackedVector3Array, ink: Color) -> void:
	var start := points.size()
	for i in low.size():
		var j := (i+1)%low.size()
		var n := (high[i]-low[i]).cross(low[j]-low[i-1]+high[j]-high[i-1]).normalized()
		_point(low[i],n,ink,tile,Vector2(METAL,0))
		_point(high[i],n,ink,tile,Vector2(METAL,0))
		var a := start+2*i
		var b := start+2*j
		indices.append_array(PackedInt32Array([a,b,a+1,b,b+1,a+1]))

func _cap(row: PackedVector3Array, ink: Color) -> void:
	var center := Vector3.ZERO
	var start := points.size()
	for p in row:
		center += p
		_point(p,Vector3.UP,ink,tile,Vector2(METAL,0))
	_point(center/row.size(),Vector3.UP,ink,tile,Vector2(METAL,0))
	for i in row.size():
		indices.append_array(PackedInt32Array([start+i,start+(i+1)%row.size(),start+row.size()]))

# Slender fittings share their end rings with the adjoining structure.
func _pipe(a: Vector3, b: Vector3, r: float, ink: Color, sides := 5) -> void:
	band(a,b,(b-a).normalized(),r,r,ink,sides)

func _rail(row: PackedVector3Array, height: float, spacing: float) -> void:
	var up := Vector3.UP*height
	var gap := 0.0
	for i in row.size():
		var a := row[i-1]
		var b := row[i]
		_pipe(a+up,b+up,0.037,CHROME)
		var length := a.distance_to(b)
		while gap<length:
			var p := a.lerp(b,gap/length)
			_pipe(p,p+up,0.032,STEEL)
			gap += spacing
		gap -= length

# A radiused deckhouse. Keep its long faces flat so the window mullions
# sit on the glass even where the bridge flares out above the walkway.
func _rim(center: Vector3, width: float, length: float, radius: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i in 4:
		var x := 1 if i<2 else -1
		var z := 1 if i in [1,2] else -1
		var corner := center+Vector3(x*(width*0.5-radius),0,z*(length*0.5-radius))
		for j in 4:
			var angle := (i-1)*PI/2+j*PI/6
			ring.append(corner+radius*Vector3(cos(angle),0,sin(angle)))
	return ring

func _bridge(cargo: bool, accent: Color) -> void:
	var y := 6.46 if cargo else 2.08
	var sill := 12.02 if cargo else 3.17
	var top := 14.13 if cargo else 4.12
	var width := 10.36 if cargo else 4.96
	var length := 8.6 if cargo else 3.18
	var r := 1.24 if cargo else 0.63
	var center := Vector3(0,0,-0.5*length)
	var foot := _rim(center+Vector3.UP*y,width,length,r)
	if cargo:
		# Two storeys of crew quarters beneath the projecting bridge wings.
		var block := Vector3(0,y,-6.7)
		var lower := _rim(block,9.12,12.25,1.03)
		var upper := _rim(block+Vector3.UP*5.12,8.7,11.86,1.03)
		_strip(lower,upper,IVORY)
		_cap(upper,STEEL)
		for level in [7.85,10.36]:
			for side: int in [-1,1]:
				for i in 6:
					var window := Vector3(side*(4.6-(level-y)*0.041),level,-2.16-i*1.76)
					box(window,Vector3(0.13,0.82,1.02),NAVY)
		foot = _rim(Vector3(0,11.57,-6.7),11.48,13.97,1.26)
		var walk := _rim(Vector3(0,11.82,-6.7),11.48,13.97,1.26)
		_strip(foot,walk,NAVY)
		_cap(walk,DECK)
		_rail(walk,0.86,2.4)
		foot = _rim(center+Vector3.UP*11.82,width,length,r)
	var low := _rim(center+Vector3.UP*sill,width,length,r)
	var high := _rim(center+Vector3.UP*top,width+0.38,length+0.42,r)
	_strip(foot,low,IVORY)
	# Use the same glass cells and night mask as the original windows.
	var pane := Vector2(11*64+19,5*64+15) if cargo else Vector2(5*64+13,9*64+18)
	for i in low.size():
		var start := points.size()
		face(low[i-1],low[i],high[i],high[i-1],Color.WHITE)
		for k in range(start,start+4):
			uv[k] = pane/Vector2(1024,1280) if i%4==0 else Vector2.ZERO
			tags[k] = Vector2(PANEL,Finish.GLASS)
		var count := ceili(low[i].distance_to(low[i-1])/(1.57 if cargo else 1.22))
		for j in count:
			var f := float(j)/count
			_pipe(low[i-1].lerp(low[i],f),high[i-1].lerp(high[i],f),0.076 if cargo else 0.048,IVORY)
	var eave := _rim(center+Vector3.UP*top,width+1.23,length+0.92,r)
	var roof := _rim(center+Vector3.UP*(top+0.18),width+1.19,length+0.86,r)
	_strip(high,eave,IRON)
	_strip(eave,roof,accent)
	var crown := _rim(center+Vector3.UP*(top+0.25),width+0.83,length+0.57,r)
	_strip(roof,crown,IVORY)
	_cap(crown,IVORY)
	for side: int in [-1,1]:
		var base := Vector3(side*(5.75 if cargo else 2.62),top,0)
		rod(base,base+Vector3.UP*0.26,0.17,IRON,8)
		rod(base+Vector3.UP*0.26,base+Vector3.UP*0.43,0.124,RED if side>0 else Color("239754"),8)

func _lifebelt(center: Vector3, side: int) -> void:
	var last := center+Vector3.BACK*0.38
	for i in range(1,17):
		var angle := TAU*i/16
		var p := center+Vector3(0,sin(angle),cos(angle))*0.38
		_pipe(last,p,0.109,IVORY if i%4==0 else ORANGE,6)
		last = p
	var pin := center+Vector3.UP*0.38
	_pipe(pin-Vector3.RIGHT*side*0.19,pin,0.068,STEEL)

func _cutter(yellow: bool) -> void:
	_bridge(false,NAVY if yellow else RED)
	for side: int in [-1,1]:
		_lifebelt(Vector3(2.64*side,2.62,-1.62),side)
	# Timber hatch, steel cheeks and a drum of wound seine net.
	box(Vector3(0,2.21,3.55),Vector3(3.54,0.26,2.63),IRON)
	for i in 8:
		box(Vector3((i-3.5)*0.405,2.36,3.55),Vector3(0.38,0.085,2.42),Color("946d49",0.25))
	var drum := Vector3(0,3.02,6.12)
	rod(drum-Vector3.RIGHT*1.32,drum+Vector3.RIGHT*1.32,0.68,DECK if yellow else ROPE,14)
	for i in 7:
		var coil := drum+Vector3.RIGHT*(i-3)*0.32
		_pipe(coil,coil+Vector3.RIGHT*0.066,0.71,IRON,12)
	for side: int in [-1,1]:
		var hub := drum+Vector3.RIGHT*side*1.31
		rod(hub,hub+Vector3.RIGHT*side*0.12,0.84,NAVY,16)
		rod(hub,hub+Vector3.RIGHT*side*0.31,0.22,STEEL)
		_pipe(hub+Vector3.RIGHT*side*0.2,Vector3(1.51*side,2.08,6.12),0.146,STEEL)
	var mast := Vector3(0,2.08,1.17)
	var head := mast+Vector3.UP*(6.55 if yellow else 7.18)
	band(mast,head,Vector3.UP,0.158,0.073,IVORY,10)
	rod(head-Vector3(1.64,1,0),head+Vector3(1.64,-1,0),0.068,STEEL)
	rod(head,head+Vector3.UP*0.25,0.28,IVORY)
	for side: int in [-1,1]:
		_pipe(head-Vector3.UP*0.4,Vector3(3.96*side,2.39,1.92),0.028,IRON)
		_pipe(Vector3(2.1*side,2.08,5.02),Vector3(1.69*side,6.74,5.72),0.106,OCHRE if yellow else STEEL)
		_pipe(head-Vector3.UP*1.0,Vector3(1.69*side,6.74,5.72),0.031,IRON)
	var boom := Vector3(0,6.74,5.72)
	rod(boom-Vector3.RIGHT*1.74,boom+Vector3.RIGHT*1.74,0.113,STEEL)
	_pipe(boom,drum,0.038,BLACK)
	box(Vector3(0,4.49,-1.61),Vector3(1.42,0.24,0.93),STEEL)
	rod(Vector3(0,4.61,-1.61),Vector3(0,4.89,-1.61),0.37,IVORY,12)

func _freighter() -> void:
	_bridge(true,NAVY)
	# Two holds with low coamings and individually corrugated containers.
	var paint := [Color("965039"),Color("617681"),Color("667c74"),Color("cf8e35"),Color("38627a"),Color("ad6443")]
	for hold in 2:
		var z := 6.41+12.48*hold
		box(Vector3(0,6.72,z),Vector3(9.42,0.52,11.04),IRON)
		for i in 3:
			var x := (i-1)*2.87
			var ink: Color = paint[3*hold+i]
			box(Vector3(x,8.18,z),Vector3(2.73,2.4,10.65),ink)
			for rib in 16:
				box(Vector3(x,9.41,z+(rib-7.5)*0.64),Vector3(2.53,0.067,0.135),ink.darkened(0.22))
			for s in [-1,1]:
				box(Vector3(x+0.97*s,8.18,z+5.34),Vector3(0.06,2.29,0.065),STEEL)
	# A ventilated funnel with twin uptakes, antenna and radar scanner.
	for side: int in [-1,1]:
		var stack := Vector3(2.79*side,11.82,-11.22)
		rod(stack,stack+Vector3.UP*4.54,1.04,RED,16)
		rod(stack+Vector3.UP*3.23,stack+Vector3.UP*3.64,1.06,IVORY,16)
		rod(stack+Vector3.UP*4.54,stack+Vector3.UP*5.34,1.07,IRON,16)
		_lifebelt(Vector3(5.83*side,12.30,-5.24),side)
		var capstan := Vector3(1.85*side,6.46,28.17)
		rod(capstan,capstan+Vector3.UP*1.4,0.56,STEEL,14)
		rod(capstan+Vector3.UP*1.4,capstan+Vector3.UP*1.61,0.71,NAVY,14)
	var mast := Vector3(0,14.38,-4.64)
	rod(mast,mast+Vector3.UP*5.1,0.19,STEEL)
	for j in 2:
		var center := mast+Vector3.UP*(2.42+j*1.58)
		var arm := Vector3.RIGHT*(2.87-j)
		rod(center-arm,center+arm,0.116,IVORY)
	var base := Vector3(0,6.46,12.64)
	var head := base+Vector3.UP*10.4
	band(base,head,Vector3.UP,0.37,0.17,OCHRE,10)
	for side: int in [-1,1]:
		var tip := Vector3(0,13.75,12.64+side*7.45)
		rod(base+Vector3.UP*3.23,tip,0.173,OCHRE)
		_pipe(head,tip,0.048,IRON)
		_pipe(tip,tip-Vector3.UP*2.7,0.052,IRON)
		rod(tip-Vector3.UP*2.7,tip-Vector3.UP*3.14,0.19,STEEL)
