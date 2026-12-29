extends Node3D
## Yodel Peaks. Three fan guns fitted to the original five-sided barrels.
## The source 353 spray, its timing and the associated sounds stay in place.
const Parts = preload("traffic_mesh.gd")
const TRIM = preload("canada_props.gd").TRIM
const Snow = preload("traffic_harbour.gd")
const START := 6612
const FACES := 28
const GUNS := 3
const X := Vector3.RIGHT
const UP := Vector3.UP
const Z := Vector3.BACK
const GOLD := Color("ffac12")
const STEEL := Color("98abbc")
const DARK := Color("273444")
const BLUE := Color("1764bf")
const ICE := Color("e8f4ff")
var track: Node
var rotors: Array[MeshInstance3D] = []
var axes: Array[Basis] = []

# All 84 triangles are consecutive solid faces. Check the steel uprights
# as well as both end caps before replacing the imported geometry.
static func _matches(uv: PackedVector2Array) -> bool:
	if uv.size()<3*(START+FACES*GUNS):
		return false
	for i in GUNS:
		var start := 3*(START+FACES*i)
		for j in FACES:
			var cell := Vector2i(uv[start+3*j]*16)
			if cell.x+16*cell.y!=(79 if j<10 else 93 if j<20 else 165):
				return false
	return true

static func trim(arrays: Array, solid: PackedInt32Array) -> PackedInt32Array:
	var first := solid.find(3*START)
	var count := 3*FACES*GUNS
	if first<0 or first+count>solid.size() or not _matches(arrays[Mesh.ARRAY_TEX_UV]):
		return solid
	for i in count:
		if solid[first+i]!=3*START+i:
			return solid
	var keep := solid.slice(0,first)
	keep.append_array(solid.slice(first+count))
	return keep

static func add_to(level) -> void:
	var terrain := level.get_node_or_null("Terrain") as MeshInstance3D
	if not terrain or not terrain.mesh or not level.shade or terrain.has_node("AlpineCannons"):
		return
	if terrain.mesh.get_surface_count()<2:
		return
	var arrays := terrain.mesh.surface_get_arrays(1)
	if not _matches(arrays[Mesh.ARRAY_TEX_UV]):
		return
	var xyz: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var group := new()
	group.name = "AlpineCannons"
	group.track = level
	for i in GUNS:
		var first := 3*(START+FACES*i)
		var nozzle := xyz[first+30]*Parts.SCALE
		var intake := xyz[first+45]*Parts.SCALE
		var ground := Vector2(xyz[first+61].y,xyz[first+73].y)*Parts.SCALE.y
		group._build(nozzle,intake,ground,i)
	terrain.add_child(group)

func _part(mesh: Parts, title: String) -> MeshInstance3D:
	mesh.tags.fill(TRIM)
	var part := MeshInstance3D.new()
	part.name = title
	part.mesh = mesh.build()
	part.material_override = track.paint
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.extra_cull_margin = 36.0
	return part

func _build(nozzle: Vector3, intake: Vector3, ground: Vector2, number: int) -> void:
	var mesh := Parts.new()
	var axis := (nozzle-intake).normalized()
	var top := X.cross(axis).normalized()
	var length := nozzle.distance_to(intake)
	var r := length*0.433
	# Rolled inlet lip, enamel housing, blue band, tapered outlet,
	# stainless manifold and dark inner duct. Distances along the fan axis.
	var previous := Vector2(0,0.87)
	for step: Vector3 in [Vector3(0,1.00,0),Vector3(0.055,1.04,0),Vector3(0.09,1.04,1),
			Vector3(0.12,1,1),Vector3(0.29,1,2),Vector3(0.41,1,3),Vector3(0.44,1,4),
			Vector3(0.62,1,2),Vector3(0.90,0.80,2),Vector3(0.91,0.86,1),
			Vector3(0.99,0.86,0),Vector3(1,0.69,1),Vector3(0.90,0.69,0),Vector3(0,0.87,0)]:
		var ink: Color = [DARK,STEEL,GOLD,BLUE,ICE][int(step.z)]
		mesh.band(intake+axis*length*previous.x,intake+axis*length*step.x,
				axis,previous.y*r,step.y*r,ink,28)
		previous = Vector2(step.x,step.y)
	# Nozzle ring, wire inlet guard and hub.
	for i in 16:
		var spoke := X*cos(i*TAU/16)+top*sin(i*TAU/16)
		var jet := nozzle+spoke*(r*0.776)
		mesh.rod(jet-axis*0.04,jet+axis*0.105,0.052,GOLD,7)
		mesh.rod(jet+axis*0.105,jet+axis*0.124,0.031,DARK,7)
		var guard := intake-axis*0.025
		mesh.rod(guard+spoke*0.15,guard+spoke*r*0.92,0.019,STEEL,5)
	for fraction: float in [0.46,0.73]:
		var p := intake-axis*0.035
		mesh.band(p,p,-axis,fraction*r-0.017,fraction*r+0.017,STEEL,28)
	mesh.rod(intake-axis*0.05,intake+axis*length*0.27,r*0.20,DARK,20)
	mesh.rod(intake-axis*0.068,intake-axis*0.05,r*0.155,GOLD,20)
	_mount(mesh,intake+axis*length*0.44,ground,axis,r)
	var body := _part(mesh,"SnowGun%d"%(number+1))
	add_child(body)
	var fan := _part(_impeller(r),"Impeller")
	fan.position = (intake+axis*0.24)/Parts.SCALE
	# The shaft is pitched uphill. Rotate in its own plane before mapping
	# the physical height back to the terrain's compressed Y coordinates.
	var plane := Basis.from_scale(Vector3.ONE/Parts.SCALE)*Basis(X,top,-axis)
	axes.append(plane)
	rotors.append(fan)
	fan.basis = plane
	body.add_child(fan)

static func _impeller(r: float) -> Parts:
	var mesh := Parts.new()
	for i in 8:
		var along := X.rotated(Z,i*TAU/8)
		var side := Z.cross(along)
		var root := along*r*0.16
		var tip := along*r*0.78+side*r*0.12
		mesh.face(root-side*r*0.044,root+side*r*0.05,tip+side*r*0.15-Z*0.067,tip-side*r*0.19+Z*0.067,STEEL)
	# Fan vertices are local metres here. The node basis applies SCALE.
	for i in mesh.points.size():
		mesh.points[i] *= Parts.SCALE
	return mesh

func _process(_delta: float) -> void:
	var angle: float = track.clock*17.0
	for i in rotors.size():
		rotors[i].basis = axes[i]*Basis(Z,angle+i*0.24)

static func _mount(mesh: Parts, pivot: Vector3, ground: Vector2, axis: Vector3, r: float) -> void:
	var base := Vector3(pivot.x,ground.y+0.52,pivot.z)
	var w := r+0.17
	for s: float in [-1,1]:
		var side := X*s
		var foot := base+side*w
		if s<0:
			foot.y = ground.x+0.34
		mesh.box(foot-UP*0.53,Vector3(0.43,1.06,1.85),DARK)
		mesh.box(foot,Vector3(0.49,0.16,1.96),STEEL)
		var post := pivot+side*w
		mesh.box(foot.lerp(post,0.5),Vector3(0.19,post.y-foot.y,0.29),BLUE)
		mesh.rod(post-side*0.27,post+side*0.16,0.22,DARK,14)
		mesh.rod(post+side*0.15,post+side*0.21,0.14,GOLD,12)
		for sign_z: float in [-1,1]:
			var anchor := foot+Z*sign_z*0.78
			mesh.rod(anchor,foot.lerp(post,0.66),0.065,STEEL,7)
			mesh.rod(anchor,anchor+UP*0.17,0.082,DARK,8)
	# Compressor, control panel and high-pressure feed hose.
	mesh.box(base,Vector3(2*w,0.21,0.37),DARK)
	var panel := base+X*(w+0.19)+UP*0.47
	mesh.box(panel,Vector3(0.41,0.82,0.68),GOLD)
	mesh.box(panel+Z*0.35,Vector3(0.32,0.37,0.045),DARK)
	mesh.box(panel+Z*0.38+UP*0.08,Vector3(0.23,0.11,0.023),Color("6bdece"))
	var cap := panel+UP*0.41
	Snow.snow_cap(mesh,cap-X*0.21-Z*0.34,cap+X*0.21-Z*0.34,cap+X*0.21+Z*0.34,cap-X*0.21+Z*0.34,0.11)
	# Join the hose to the outside of the nozzle ring. The inner duct
	# has to stay clear even on a view straight into the barrel.
	var port := pivot+axis*r*1.08+X*r*0.86
	var coupling := port+X*0.21
	mesh.rod(port-X*0.036,coupling,0.102,STEEL,10)
	var prev := panel-Z*0.3
	for k in range(1,9):
		var hose := (panel-Z*0.30).bezier_interpolate(panel-Z*1.35-UP*0.61,
				pivot+X*(w+0.46)-Z*1.47-UP*0.35,coupling,k/8.0)
		mesh.rod(prev,hose,0.068,BLUE,7)
		prev = hose
