extends "volume_smoke.gd"
## Yodel Peaks, Eigen. The original 19 POS tracks run down a common chute.
## Only replace their render models. The 14 contact meshes, five decorative
## actors, timed ride and original dust emitters continue to run as before.
const Moving = preload("moving.gd")
const Level = preload("level.gd")
const EffectView = preload("effect_view.gd")
const CROSSING := Vector3(0,0,205)
const SNOW_TAG := Vector2(3,1)
const ICE := Color("c3d7ed")
const POWDER := Color("f5fcff")
const LOWER_WIDTH := 117 # the long wall extends from -54 to +92 m across the run
const LOWER_ROWS := 77
const THROW := 41.0/Moving.FPS
const GRAVITY := 9.81*0.021/0.045
const DENSE_DAY := Color("a5bfd4")
const DENSE_NIGHT := Color("354f77")
const SPRAY_DAY := Color("f5fcff")
const SPRAY_NIGHT := Color("85a6ce")
var downhill := Vector3(0.8,0,0.6)
var across := Vector3(-0.6,0,0.8)
var tracks: Array[Moving] = []
var clumps: Array[MeshInstance3D] = []
var visible_clumps := 0

static func add_to(level: Level):
	var slide := new()
	slide.name = "AlpineAvalanche"
	if level.reflected:
		slide.downhill.x *= -1
		slide.across.x *= -1
	for actor in level.actors:
		if actor.kind not in [304,357] or actor.route.is_empty():
			continue
		slide.tracks.append(actor)
		if actor.get_child_count():
			actor.get_child(0).hide()
	if slide.tracks.is_empty():
		slide.free()
		return null
	level.add_child(slide)
	slide.setup(4,level.paint.get_shader_parameter("night")==true,level.paint)
	slide._build()
	return slide

func _build() -> void:
	var drifts := SurfaceTool.new()
	drifts.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bank(drifts,false,0)
	_bank(drifts,true,LOWER_ROWS*LOWER_WIDTH)
	# Encode smooth normals just like the adjoining alpine terrain. The
	# shader applies slope-dependent powder, light and fine grain in metres.
	drifts.generate_normals()
	var arrays := drifts.commit_to_arrays()
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var ink := PackedColorArray()
	for n in normals:
		var axis := n*(0.5 if n.y>0 else -0.5)+Vector3.ONE*0.5
		ink.append(Color(axis.x,axis.y,axis.z,0.25))
	arrays[Mesh.ARRAY_COLOR] = ink
	var ridge := ArrayMesh.new()
	ridge.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var bank := MeshInstance3D.new()
	bank.name = "SnowBanks"
	bank.mesh = ridge
	bank.material_override = road
	bank.extra_cull_margin = 42
	bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bank)

	# Use the same terrain program as the banks and moving actors. A
	# MultiMesh would link a second, instanced variant on first sight.
	var mesh := _clump()
	for i in 3*tracks.size():
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		piece.material_override = road
		piece.extra_cull_margin = 42
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.hide()
		add_child(piece)
		clumps.append(piece)

func _show_clumps(count: int) -> void:
	while visible_clumps>count:
		visible_clumps -= 1
		clumps[visible_clumps].hide()
	while visible_clumps<count:
		clumps[visible_clumps].show()
		visible_clumps += 1

# Along the fall line the piste is flat between -7 and 11 m. The two
# aprons meet the upper lip at -43 and the foot of the far wall at +55.
static func _floor_y(s: float, t: float) -> float:
	return -26.6-0.017*t+maxf(-s-7,0)*0.245-maxf(s-11,0)*0.155

# Round the straight ends of the run with wind-loaded cornices. The outer
# rows sink under the existing banks. No new surface enters the road grid.
func _bank(mesh: SurfaceTool, source: bool, start: int) -> void:
	var grain := FastNoiseLite.new()
	grain.frequency = 0.067
	grain.fractal_octaves = 2
	grain.seed = 285 if source else 286
	var width := 61 if source else LOWER_WIDTH
	var rows := 49 if source else LOWER_ROWS
	for row in rows:
		var d := row*0.75 if source else float(row)
		for col in width:
			var t := float(col-30) if source else col*1.5-72.0
			var s := -30-d if source else 14+d
			var n := grain.get_noise_2d(s,t)
			var spur := grain.get_noise_2d(s*0.26,t*0.86)
			var drift := 0.24*n+0.11*sin(t*0.58+0.13*s)+0.64*spur
			# Fingers of the deposit run out at different distances. Keep
			# the ridge broad and low, meeting the original crest at s=62.
			var finger := 5.6*spur+1.8*sin(0.22*t)
			var ridge := d+finger*(1.0-smoothstep(20,46,d))
			var front := smoothstep(3,22,d+spur) if source else smoothstep(6,54,ridge)
			var back := smoothstep(24,36,d) if source else smoothstep(56,76,d)
			var rim := 1.0-smoothstep(18,30,absf(t)) if source else 1.0-smoothstep(75,87,absf(t-15))
			var lift := (6.2 if source else 16.3)*front
			var height := _floor_y(s,t)+lift+drift-2.0*(1.0-smoothstep(0,14,ridge))
			# The runoff sits between two higher spurs of wind-packed snow.
			if not source:
				height += smoothstep(4,26,absf(t))*(1.6+1.2*sin(t*0.2))*smoothstep(9,26,d)
			height = lerpf(-46.0,height,rim*(1.0-back))
			var point := CROSSING+downhill*s+across*t+Vector3.UP*height
			# Mirror-repeat the snow tile of the lower run without crossing
			# atlas boundaries or introducing another texture/material.
			mesh.set_uv((Vector2(0.5,2.5)+0.41*Vector2(cos(0.19*s),cos(0.17*t)))/16.0)
			mesh.add_vertex(point)
			if row and col:
				var i := start+row*width+col
				for k in [i-width-1,i-1,i,i-width-1,i,i-width]:
					mesh.add_index(k)

# A rough, lobed mass of packed snow. Use a small local radius so even the
# loose fragments have a moving model's Y axis in projected_height().
static func _clump() -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 24
	sphere.rings = 15
	sphere.radius = 1.0
	sphere.height = 2.0
	var arrays := sphere.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var ink := PackedColorArray()
	var tags := PackedVector2Array()
	var noise := FastNoiseLite.new()
	noise.frequency = 1.2
	noise.fractal_octaves = 2
	noise.seed = 41
	for i in points.size():
		var p := points[i]
		var curl := noise.get_noise_3dv(p)
		var crust := noise.get_noise_3dv(3.0*p)
		var roll := 1.0+curl*0.09+crust*0.015
		points[i] = p*Vector3(1.13,0.85,1.05)*roll/8.0
		ink.append(ICE.lerp(POWDER,clampf(0.68+0.33*curl+0.21*crust,0,1)))
		tags.append(SNOW_TAG)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = ink
	arrays[Mesh.ARRAY_TEX_UV2] = tags
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

# Use the existing depth-clipped snow volumes. Optical depth controls how
# much of the road shows through, independently of the colour of the snow.
func _billow(at: Vector3, radius: float, lift: float, depth: float, light: float,
		age: float, seed_point: Vector3) -> void:
	if depth<0.015:
		return
	var previous := entries.size()
	puff(SNOW,at,radius,age,seed_point,110.0)
	if previous==entries.size():
		return
	var cloud := entries[-1]
	var ink := DENSE_NIGHT.lerp(SPRAY_NIGHT,light) if night else DENSE_DAY.lerp(SPRAY_DAY,light)
	cloud.tint = Color(ink,depth)
	cloud.pose.basis.y *= lift

func project(camera: Camera3D, view: Transform3D, motion: float, overview: bool, dust: bool) -> void:
	if overview or not camera or camera.global_position.distance_squared_to(view*(CROSSING+Vector3.DOWN*26))>155*155:
		_show_clumps(0)
		reset()
		return
	begin(camera)
	var count := 0
	var phase := tracks[0].route_phase(motion)
	for i in tracks.size():
		var actor := tracks[i]
		if not actor.visible:
			continue
		var p := actor.route_position(phase)
		var s := downhill.dot(p-CROSSING)
		var t := across.dot(p-CROSSING)
		if s< -51 or s>60:
			continue
		# Fold the leading edge down under the drift. The last 51 samples
		# stay parked behind the wall until the next complete POS cycle.
		var runout := 24.0+2.7*sin(t*0.26)+1.4*sin(i*1.72)
		var sink := smoothstep(runout,runout+17,s)
		var reveal := smoothstep(-50,-37,s)
		var radius := 0.5*actor.bounds.size.x
		var buried := 3.0*(1.0-reveal+sink)
		p.y = _floor_y(s,t)+0.06*radius-buried
		var angle := phase*0.17+i*2.4
		var axes := Basis(downhill,Vector3.UP,across)*Basis(Vector3.BACK,-angle)
		# Most of the front is airborne powder. Small, denser rolls are
		# only visible through the gaps at its foot.
		var roll := radius*(0.29+0.07*sin(i*2.6))
		# Only the pivot is elevated by the terrain shader. The widest
		# clump axis including noise is 1.13 * 1.105 times its radius.
		if EffectView.sphere(frustum,view*p,roll*1.25):
			clumps[count].transform = Transform3D(axes.scaled_local(Vector3.ONE*roll*8),p)
			count += 1
		var center := view*(p-downhill*0.55)
		var strength := reveal*(1.0-sink)
		var roll_up := 0.5+0.5*sin(angle)
		var age := 0.36+0.31*cos(angle)
		# Dense snow hugs the slope. A taller rolling head rises above
		# it as the slide compresses on entering the flat crossing.
		center.y += radius*(0.26+0.35*roll_up)
		_billow(center,radius*1.67,1.18+0.38*roll_up,10.5*strength,
				0.19+0.23*roll_up,age,Vector3(i,0,2))
		if i%3==0:
			var surge := smoothstep(-30,0,s)*(1.0-smoothstep(12,40,s))
			var crest := center-downhill*(radius+2.3*roll_up)+across*1.7*cos(angle)
			crest.y += radius*(0.58+surge*(0.48+0.55*roll_up))
			_billow(crest,radius*(1.02+0.38*surge),1.27+0.45*surge,4.7*strength,
					0.64+0.3*roll_up,1.0-age,Vector3(i,3,1))
		if not dust:
			continue
		# Loose slabs skip out of the sides and fall back under gravity.
		# Both ends of the arc lie under the surface to hide the reset.
		for j in 2:
			var u := fposmod(motion/THROW+i*0.73+j*0.5,1.0)
			var side := (1.0 if j else -1.0)*(0.86+u*0.78)*radius
			var lag := (0.85-1.7*u)*radius
			var bit := p+downhill*lag+across*side
			bit.y = _floor_y(s+lag,t+side)-0.25-buried+0.5*GRAVITY*THROW*THROW*u*(1.0-u)
			var size := 0.31+0.085*sin(i*7.0+j)
			if EffectView.sphere(frustum,view*bit,size*1.25):
				clumps[count].transform = Transform3D(axes.scaled_local(Vector3.ONE*size*8),bit)
				count += 1
		# A second billow breaks upward at the wall and lingers after
		# the solid front disappears. Never feed this back into gameplay.
		if s>runout and i%2==0:
			var progress := (s-runout)/32.0
			var spray := CROSSING+downhill*(runout+progress*15)+across*(t+3*sin(angle*0.4))
			spray.y = -28.6+7.0*progress
			var force := smoothstep(0,0.2,progress)*(1.0-smoothstep(0.35,1,progress))
			_billow(view*spray,2.1+progress*7.8,1.85-0.65*progress,5.6*force,
					0.4+0.5*progress,progress,Vector3(i,1,0))
	_show_clumps(count)
	finish()
