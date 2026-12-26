extends Resource
## SRF strips in map coordinates. Each cell has an ordered list of candidates.
const SIDE := 101
const CELLS := SIDE*SIDE
const STRIDE := 13
const XZ := 0.045
const Y := 0.021
const ORIGIN := 25600.0
const EMPTY := -1
@export_storage var offsets := PackedInt32Array()
@export_storage var entries := PackedInt32Array()
@export_storage var strips := PackedInt32Array()

func read(path: String) -> bool:
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<12 or file.get_buffer(4).get_string_from_ascii()!="VQH1":
		return false
	var count := file.get_32()
	var size := file.get_32()
	if count<1 or count>100000 or size<1 or size>500000 or file.get_length()!=12+4*(CELLS+1+size+STRIDE*count):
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
	offsets = cells
	entries = ids
	strips = data
	return true

# Windows 0x412e70. Test the positive Z spans first, then the negative
# spans, both inclusive. The two X slopes are signed 16.16 fixed point.
func select(x: int, y: int, z: int) -> int:
	if x<0 or z<0 or x>=SIDE*512 or z>=SIDE*512:
		return EMPTY
	var cell := (z>>9)*SIDE+(x>>9)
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
	var x := ORIGIN+(-point.x if mirrored else point.x)/XZ
	var z := ORIGIN+point.z/XZ
	var i := select(int(x),int(point.y/Y+50),int(z))
	if i==EMPTY:
		return Vector2(EMPTY,NAN)
	var numerator := (x-strips[i+7])*strips[i+10]+(z-strips[i+9])*strips[i+11]
	var divisor := strips[i+12]
	var height := strips[i+8]+(numerator/divisor if divisor else numerator)
	return Vector2(strips[i+5],height*Y)
