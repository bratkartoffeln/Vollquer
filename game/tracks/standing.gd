extends RefCounted
## Windows race state, independent of the path length used for steering.
const Grid = preload("surface_grid.gd")
const GRID_TICKS := 100 # 250 minus 200 on the 36 Hz start clock, at 72 Hz.
var count: int
var section := Grid.NO_SLOT
var last_probe := Grid.NO_SLOT
var age := 0
var quarters := 0
var laps := 0
var finished := 0

func _init(slots: int) -> void:
	count = slots

# 0x424965 checks every corner before the two rear probes confirm the
# next section at 0x425097. The front can cross while the rear still trails.
func observe(probes: PackedInt32Array, tick: bool, airborne := false) -> void:
	if finished or probes.size()!=4:
		return
	for slot in probes:
		if slot==Grid.NO_SLOT:
			continue
		if quarters==3 and slot==0 and absi(last_probe)==count-1:
			laps += 1
			quarters = 0
		last_probe = slot
	# 0x4250bc retains the grounded section while flying. The finish
	# transition at 0x424965 has already run for every corner.
	if airborne:
		return
	if probes[0]!=Grid.NO_SLOT and probes[0]==probes[1] and probes[0]!=section:
		section = probes[0]
		age = 0
	elif tick:
		age = mini(29,age+1)
	var width := count>>2
	var lower := (quarters+1)*width
	if quarters<3 and absi(section)>=lower and absi(section)<lower+width:
		quarters += 1

# 0x440d5b. Time in a section breaks ties, but can never outweigh a
# section. Returning across the line cannot put a fresh lap in the lead.
func section_progress() -> int:
	var slot := absi(section)
	if slot==Grid.NO_SLOT or (quarters==0 and slot>=(count>>2)):
		slot = 0
	return (count+10)*laps+slot

func score() -> int:
	return 30*section_progress()+age
