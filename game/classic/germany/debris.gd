extends RefCounted
## Small, short-lived flecks behind tyres. These follow the same wheel probes,
## split-screen views and time base as Classic's tyre spray.
const EffectView = preload("../../tracks/effect_view.gd")
const LIMIT := 144
const LIFE := 0.89
const PETALS := 10
const STRAW := 11
const GRASS := 12
const TINTS := {
	4: [Color("c39569"),Color("e4c191")],
	5: [Color("b1efff"),Color("ecffff")],
	6: [Color("767228"),Color("88702f")],
	7: [Color("ffe189"),Color("e8a551")],
	8: [Color("69422b"),Color("8b5831")],
	9: [Color("ffb016"),Color("fff4bd")],
	PETALS: [Color("ffadc5"),Color("fff4f1")],
	STRAW: [Color("ffcf4f"),Color("fff18b")],
	GRASS: [Color("789239"),Color("bad355")]
}

class Fleck:
	var at: Vector3
	var velocity: Vector3
	var colour: Color
	var width: float
	var length: float
	var spin: float
	var time: float

var rng := RandomNumberGenerator.new()
var chips: Array[Fleck] = []
var spare: Array[Fleck] = []
var orchard: Vector3
var tedder: Vector3
var bale: Vector3
var fence: Vector3

func _init(level) -> void:
	var rigs := level.get_node("Attractions/Diorama") as Node3D
	var scale := Vector3(-1 if level.reflected else 1,rigs.scale.y,1)
	orchard = rigs.get_node("Birds").position*scale
	tedder = rigs.get_node("Tedder").position*scale
	bale = rigs.get_node("Hay").position*scale
	fence = rigs.get_node("Door3").position*scale

func scatter(code: int, point: Vector3, velocity: Vector3, time: float) -> void:
	if code==1:
		if point.distance_squared_to(orchard)<24*24:
			code = PETALS
		elif point.distance_squared_to(tedder)<16*16 or point.distance_squared_to(bale)<17*17:
			code = STRAW
	elif code==5 and point.distance_squared_to(fence)<55*55:
		code = GRASS
	if not TINTS.has(code):
		return
	var speed := velocity.length()
	if speed<2.1:
		return
	var loose := code==STRAW or code==PETALS or code==GRASS or code==7
	var liquid := code==5 or code==9 or code==6
	var scale := clampf(speed/31.0,0.44,1.0)
	if rng.randf()>scale*(0.39 if code==4 else 0.68 if loose else 1.0):
		return
	for i in (2 if liquid else 1):
		var chip: Fleck
		if chips.size()>=LIMIT:
			chip = chips.pop_front()
		elif spare:
			chip = spare.pop_back()
		else:
			chip = Fleck.new()
		chip.time = time
		chip.at = point+Vector3.UP*0.04
		chip.velocity = velocity.slide(Vector3.UP)*rng.randf_range(0.13,0.46)
		chip.velocity += Vector3(rng.randf_range(-4,4),rng.randf_range(1.3,3.8)*scale,rng.randf_range(-4,4))
		chip.colour = TINTS[code][rng.randi()%2]
		chip.width = rng.randf_range(0.038,0.095)
		chip.length = chip.width*(3.28 if code==STRAW else 1.74 if loose or liquid else 1.12)
		chip.spin = rng.randf_range(-15,15) if loose else 0.0
		chips.append(chip)

func advance(time: float) -> void:
	while chips and time-chips[0].time>=LIFE:
		spare.append(chips.pop_front())

func draw(batch: ImmediateMesh, material: Material, terrain: Transform3D, camera: Camera3D,
		time: float, planes: Array[Plane]) -> void:
	var drawing := false
	for chip in chips:
		var age := time-chip.time
		var point := chip.at+chip.velocity*age-Vector3.UP*4.25*age*age
		if point.y<chip.at.y-0.04:
			continue
		var p := terrain*point
		if p.distance_squared_to(camera.position)>55*55 or not EffectView.sphere(planes,p,.34):
			continue
		if not drawing:
			batch.surface_begin(Mesh.PRIMITIVE_TRIANGLES,material)
			drawing = true
		var theta := age*chip.spin
		var left := camera.basis.x*cos(theta)+camera.basis.y*sin(theta)
		var up := camera.basis.y*cos(theta)-camera.basis.x*sin(theta)
		batch.surface_set_color(Color(chip.colour,1.0-age/LIFE))
		batch.surface_add_vertex(p+up*chip.length)
		batch.surface_add_vertex(p-up*chip.length-left*chip.width)
		batch.surface_add_vertex(p-up*chip.length+left*chip.width)
	if drawing:
		batch.surface_end()
