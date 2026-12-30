extends Node3D
## Loose roof snow lifted by the initial rush of air when nitro fires.
## One volume pass and one flake batch serve all drivers in this view.
const Volume = preload("volume_smoke.gd")
const EffectView = preload("effect_view.gd")
const LIFE := 0.72
const LIMIT := 8
const FLAKES := 40
const RIM := [Vector2(1,0),Vector2(0.35,0.94),Vector2(-0.74,0.8),
		Vector2(-0.92,-0.36),Vector2(0.18,-1),Vector2(1,0)]

class Burst:
	var shell: MeshInstance3D
	var roadside := false
	var age := 0.0
	var amount: float
	var centre: Vector3
	var previous: Vector3
	var right: Vector3
	var back: Vector3
	var width: float
	var length: float

var active: Array[Burst] = []
var powder := Volume.new()
var flakes := ImmediateMesh.new()
var seeds := PackedVector4Array()
var tint: Color

func setup(index: int, night: bool, material: ShaderMaterial) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(powder)
	powder.setup(index,night,material)
	var batch := MeshInstance3D.new()
	batch.mesh = flakes
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.render_priority = 1
	batch.material_override = paint
	add_child(batch)
	tint = Color("b4d2ff") if night else Color("f6fdff")
	# The same scatter in each viewport, independent of the race RNG.
	var rng := RandomNumberGenerator.new()
	rng.seed = 258
	for i in FLAKES:
		seeds.append(Vector4(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf(),rng.randf()))

func burst(shell: MeshInstance3D, amount: float) -> void:
	if amount<=0 or not is_instance_valid(shell) or not shell.is_visible_in_tree() or not shell.mesh:
		return
	var pose := shell.get_global_transform_interpolated()
	var box := shell.mesh.get_aabb()
	var roof := box.get_center()
	roof.y = box.end.y
	var cloud := Burst.new()
	cloud.shell = shell
	cloud.previous = pose.origin
	cloud.centre = pose*roof
	cloud.right = pose.basis.x.normalized()
	cloud.back = pose.basis.z.normalized()
	cloud.width = box.size.x*0.34
	cloud.length = box.size.z*0.21
	cloud.amount = minf(amount,1)
	_enqueue(cloud)

func drift(at: Vector3, heading: Vector3) -> void:
	var cloud := Burst.new()
	cloud.roadside = true
	cloud.centre = at
	cloud.back = -heading
	cloud.right = heading.cross(Vector3.UP)
	cloud.width = 1.65
	cloud.length = 1.20
	cloud.amount = 1.0
	_enqueue(cloud)

func _enqueue(cloud: Burst) -> void:
	if active.size()>=LIMIT:
		active.pop_front()
	active.append(cloud)

func advance(dt: float) -> void:
	if active.is_empty() or dt<=0:
		return
	var camera := get_viewport().get_camera_3d() if EffectView.active(get_viewport()) else null
	flakes.clear_surfaces()
	if camera:
		powder.begin(camera)
	else:
		powder.reset()
	var drawing := false
	for i in range(active.size()-1,-1,-1):
		var cloud := active[i]
		cloud.age += dt
		if cloud.age>=LIFE:
			active.remove_at(i)
			continue
		# The powder briefly carries the vehicle's momentum, then hangs
		# in the air. Never drag a released cloud to a respawn position.
		if cloud.age<0.42 and is_instance_valid(cloud.shell) and cloud.shell.is_visible_in_tree():
			var at := cloud.shell.get_global_transform_interpolated().origin
			var step := at-cloud.previous
			cloud.previous = at
			if step.length_squared()<36:
				cloud.centre += step*(1.0-smoothstep(0.06,0.42,cloud.age))
			else:
				cloud.shell = null
		if not camera or powder.eye.distance_squared_to(cloud.centre)>6400:
			continue
		# Include the wake trailing the roof, with room for powder puffs.
		var tail := cloud.age*4.9
		if not EffectView.sphere(powder.frustum,cloud.centre+cloud.back*tail,cloud.length+tail+5):
			continue
		if not drawing:
			flakes.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			drawing = true
		_scatter(cloud,camera.global_basis)
	if drawing:
		flakes.surface_end()
	if camera:
		powder.finish()

func _scatter(cloud: Burst, view: Basis) -> void:
	var age := cloud.age
	var phase := age/LIFE
	var count := ceili(FLAKES*cloud.amount)
	for i in count:
		var s := seeds[i]
		var side := cloud.right*s.x*(cloud.width+age*2.7)
		var aft := cloud.back*(s.y*cloud.length+age*(4.8+5.0*s.z))
		if cloud.roadside:
			# The nose splits a drift into two fans. Push the snow clear of
			# both front tyres before the grains fall back to the road.
			side += cloud.right*signf(s.x)*(0.65+age*1.65)
			aft *= 0.56
		var point := cloud.centre+side+aft
		if i%4==0:
			var lift := age*(1.8+s.w)
			var radius := (0.34+age*2.3)*sqrt(cloud.amount)
			var before := powder.entries.size()
			powder.puff(Volume.SNOW,point+Vector3.UP*lift,radius*(1.32 if cloud.roadside else 1.0),phase,Vector3(s.x,s.y,s.z))
			if cloud.roadside and powder.entries.size()>before:
				powder.entries[-1].tint.a *= 1.9
		# Heavier grains tumble and fall out of the softer airborne dust.
		point.y += 0.03+age*(2.2+3.4*s.w-4.905*age)
		var turn := Vector2.from_angle(s.y*PI+age*(6.0+9.0*s.z))
		var size := 0.025+0.057*s.z
		if cloud.roadside:
			size *= 1.64
		var edge := (view.x*turn.x+view.y*turn.y)*size
		var crosswise := (view.y*turn.x-view.x*turn.y)*size*(0.62+0.3*sin(24*age+s.x*PI))
		var alpha := 1.0-smoothstep(0.42,1.0,phase)
		var last := point+edge
		for j in range(1,RIM.size()):
			var next: Vector3 = point+edge*RIM[j].x+crosswise*RIM[j].y
			flakes.surface_set_color(Color(tint,alpha))
			flakes.surface_add_vertex(point)
			flakes.surface_set_color(Color(tint,alpha*0.23))
			flakes.surface_add_vertex(last)
			flakes.surface_add_vertex(next)
			last = next
