extends Resource
## SRF strips in map coordinates. Each cell has an ordered list of candidates.
const SIDE := 101
const CELLS := SIDE*SIDE
const SUB_SHIFT := 6
const SUB_SIDE := 512>>SUB_SHIFT
const STRIDE := 13
const XZ := 0.045
const Y := 0.021
const ORIGIN := 25600.0
const EMPTY := -1
const NO_SLOT := 10000
@export_storage var slot_count := 0
@export_storage var slots := PackedInt32Array()
@export_storage var offsets := PackedInt32Array()
@export_storage var entries := PackedInt32Array()
@export_storage var strips := PackedInt32Array()
# Only the runtime grid for rounded roads subdivides the imported cells.
# Each base addresses SUB_SIDE rows of SUB_SIDE consecutive offset pairs.
@export_storage var bases := PackedInt32Array()

# A crossing wall catches cars on the lower road only. This gate
# is shared by the moving corner probes and the debug view.
static func blocks_car(code: int, upper: bool) -> bool:
	return code==80 or code==90 or (not upper and code in [110,131])

func read(path: String) -> bool:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<12:
		return false
	var version := file.get_buffer(4).get_string_from_ascii()
	if version not in ["VQH1","VQR1"]:
		return false
	var count := file.get_32()
	var size := file.get_32()
	var extra := count+1 if version=="VQR1" else 0
	if count<1 or count>100000 or size<1 or size>500000 or file.get_length()!=12+4*(CELLS+1+size+STRIDE*count+extra):
		return false
	var cells := file.get_buffer((CELLS+1)*4).to_int32_array()
	var ids := file.get_buffer(size*4).to_int32_array()
	var data := file.get_buffer(STRIDE*count*4).to_int32_array()
	if cells[0]!=0 or cells[-1]!=size:
		return false
	for i in CELLS:
		if cells[i]>cells[i+1]:
			return false
	for id in ids:
		if id<0 or id>=count:
			return false
	slot_count = 0
	slots.clear()
	if extra:
		slot_count = file.get_32()
		if slot_count<4 or slot_count>2048:
			return false
		slots = file.get_buffer(count*4).to_int32_array()
		for slot in slots:
			if slot!=NO_SLOT and absi(slot)>=slot_count:
				return false
	bases.clear()
	offsets = cells
	entries = ids
	strips = data
	return true

# Windows 0x412e70. Test the positive Z spans first, then the negative
# spans, both inclusive. The two X slopes are signed 16.16 fixed point.
func select(x: int, y: int, z: int, support := false) -> int:
	if x<0 or z<0 or x>=SIDE*512 or z>=SIDE*512:
		return EMPTY
	var cell := (z>>9)*SIDE+(x>>9)
	if not bases.is_empty():
		cell = bases[cell]+((z>>SUB_SHIFT)&(SUB_SIDE-1))*SUB_SIDE+((x>>SUB_SHIFT)&(SUB_SIDE-1))
	var chosen := EMPTY
	var best := INF
	var scenery := true
	for k in range(offsets[cell],offsets[cell+1]):
		var i := entries[k]*STRIDE
		var dz := z-strips[i+1]
		var span := strips[i+4]
		if dz<mini(span,0) or dz>maxi(span,0):
			continue
		var dx := x-strips[i]
		if dx<((dz*strips[i+2])>>16) or dx>((dz*strips[i+3])>>16):
			continue
		var code := strips[i+5]
		# A vertical lip can share the deck code but has no height at X/Z.
		# Keep it for raw lookups and let the next face support the car.
		if support and code<30 and strips[i+12]==0:
			continue
		var backdrop := code>=40 and code<=79
		if not scenery and backdrop:
			continue
		# Compare the mean face height, with a quadratic penalty above
		# the probe. Road and obstacle faces take priority over scenery.
		var gap := strips[i+6]-y
		var score := -gap if gap<0 else gap*gap
		if backdrop==scenery and score>=best:
			continue
		best = score
		scenery = backdrop
		chosen = i
	return chosen

# X and Z come from the unrounded body corner, Y from the car centre.
# Flip X before truncating to preserve the same seam on mirrored courses.
func probe(point: Vector3, mirrored: bool) -> Vector2:
	var sample := contact(point,mirrored)
	return Vector2(sample.x,sample.y)

# Windows 0x42a2ba truncates Y before adding 150. A car probe with
# an extra 100 units would select a different deck for -150 < Y < 0.
static func prop_probe_y(y: float) -> int:
	# Restore exact map heights only if converting back to a float32
	# position yields the same value. Preserve fractional heights.
	var raw := y/Y
	var nearest := roundi(raw)
	return (nearest if Vector3(0,nearest*Y,0).y==y else int(raw))+150

func prop_face(point: Vector3, mirrored: bool) -> int:
	var x := ORIGIN+(-point.x if mirrored else point.x)/XZ
	return select(int(x),prop_probe_y(point.y),int(ORIGIN+point.z/XZ))

# In original map units the slope numerators are dY/dX and dY/dZ
# times the common divisor. Reflect only the horizontal normal.
func face_normal(i: int, mirrored: bool) -> Vector3:
	if i==EMPTY or not strips[i+12]:
		return Vector3.UP
	var n := Vector3(strips[i+10] if mirrored else -strips[i+10],strips[i+12],-strips[i+11])
	return n.normalized()

func contact(point: Vector3, mirrored: bool, support := false) -> Vector3:
	var x := ORIGIN+(-point.x if mirrored else point.x)/XZ
	var z := ORIGIN+point.z/XZ
	var i := select(int(x),int(point.y/Y+50),int(z),support)
	if i==EMPTY:
		return Vector3(EMPTY,NAN,NO_SLOT)
	return Vector3(strips[i+5],_height(x,z,i),slots[i/STRIDE] if slot_count else NO_SLOT)

func face_height(point: Vector3, mirrored: bool, i: int) -> float:
	return _height(ORIGIN+(-point.x if mirrored else point.x)/XZ,ORIGIN+point.z/XZ,i)

func _height(x: float, z: float, i: int) -> float:
	var numerator := (x-strips[i+7])*strips[i+10]+(z-strips[i+9])*strips[i+11]
	var divisor := strips[i+12]
	var height := strips[i+8]+(numerator/divisor if divisor else numerator)
	return height*Y
