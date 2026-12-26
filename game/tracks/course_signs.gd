extends RefCounted
## Windows 0x43eea3 and 0x43fbc0. Keep both counters on the 36 Hz clock.
const Camera = preload("classic_camera.gd")
const Level = preload("level.gd")
var phase := 0.0
var current := -1
var previous := 0
var confirmed := -1
var wrong := 0
var blink := 0
var tile := -1

static func symbol(code: int, mirror: bool) -> int:
	var id := mini(code,16)-1
	# Class 3 interchanges only the directional pairs in H_signs.
	if mirror and (id in [10,11] or (id>=0 and id<8)):
		return id^1
	return id

static func road_slot(level: Level, sector: int) -> int:
	var side := sector-level.route.size()
	if side<0:
		return (sector+1)%level.route.size()
	# The second column starts one slot beyond the fork and uses negative IDs.
	for j in range(0,level.forks.size(),4):
		var offset := side-level.forks[j+2]
		if offset>=0 and offset<level.forks[j+3]:
			return -(level.forks[j]+2+offset)
	return sector+1

# 0x425097 compares the section fields of probes zero and one. Keep the
# last confirmed section while the rear corners straddle a boundary.
func contact_sector(level: Level, camera: Camera, points: PackedVector3Array) -> int:
	if points.size()==2:
		var first := camera.locate(level,points[0])
		if first>=0 and first==camera.locate(level,points[1]):
			confirmed = first
	return confirmed if confirmed>=0 else camera.sector

func advance(dt: float, level: Level, sector: int, yaw: float, camera: Camera = null,
		points := PackedVector3Array()) -> void:
	if sector<0 or sector>=level.sign_codes.size():
		tile = -1
		return
	phase += dt*36
	if camera and phase>=1-1e-8:
		sector = contact_sector(level,camera,points)
	while phase>=1-1e-8:
		phase -= 1
		var slot := road_slot(level,sector)
		if current!=slot:
			previous = slot if current==-1 else current
			current = slot
		var reversed := sector<level.recovery_angles.size() and absf(
			angle_difference(yaw,level.recovery_angles[sector]))>TAU/3
		wrong = clampi(wrong+(1 if reversed else -1),0,120)
		if wrong>25 and previous>current:
			tile = 15
			continue
		var code := level.sign_codes[sector]
		blink = mini(24,blink+1) if code else 0
		tile = symbol(code,level.reflected) if blink==24 or (blink&4)==0 else -1
