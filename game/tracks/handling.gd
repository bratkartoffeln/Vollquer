extends RefCounted
## Physical units in the source are undocumented. Keep the original curve
## knots and relative coefficients separate from Vollquer's SI conversion.
var surfaces := PackedFloat32Array()
var rows: Array[PackedFloat32Array] = []
var slot := 0
var bus_reference := PackedFloat32Array()
var speed_scales := PackedFloat32Array()
var acceleration_scales := PackedFloat32Array()

func load_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path,FileAccess.READ)
	if not file:
		return false
	var version := file.get_buffer(4).get_string_from_ascii()
	if not ((version == "VQH1" and file.get_length() == 880) or (version == "VQH2" and file.get_length() == 1276)):
		return false
	surfaces = file.get_buffer(40).to_float32_array()
	for value in surfaces:
		if not is_finite(value) or value < 0.009 or value > 10:
			return false
	rows.clear()
	for i in 11:
		file.seek(44+76*i)
		var row := file.get_buffer(76).to_float32_array()
		if version == "VQH2":
			file.seek(880+36*i)
			row.append_array(file.get_buffer(36).to_float32_array())
			if row[27] <= 0 or row[27] > 5:
				return false
		for value in row:
			if not is_finite(value) or absf(value) > 4000:
				return false
		if row[0] < 0.25 or row[0] > 3 or row[1] < 100 or row[2] <= 0 or row[2] > 1000:
			return false
		for k in range(3,row.size()-7,8):
			if not (row[k] == 0 and row[k+2] > 0 and row[k+2] < row[k+4] and row[k+4] < 199 \
					and row[k+6] == 199 and row[k+1] > 0 and row[k+1] <= 250 and row[k+3] > 0 \
					and row[k+3] <= 250 and row[k+5] == 0 and row[k+7] < 0):
				return false
		rows.append(row)
	return true

func reference_row() -> PackedFloat32Array:
	return rows[5] if bus_reference.is_empty() else bus_reference

func grip(code: int) -> float:
	return surfaces[code]*rows[slot][0]/(surfaces[1]*reference_row()[0])

# Metres per second per table unit, calibrated at the two speed plateaus.
const LOW_UNIT := 0.38
const HIGH_UNIT := 0.37

func scale() -> float:
	return 1.0 if speed_scales.is_empty() else speed_scales[slot]

func low_speed() -> float:
	return scale()*rows[slot][7]*LOW_UNIT

func max_speed() -> float:
	return scale()*rows[slot][15]*HIGH_UNIT

func boost() -> float:
	return 90.0*rows[slot][2]/rows[slot][1]

func refill_rate() -> float:
	return 50.0*rows[slot][27] if rows[slot].size() == 28 else 20.0

func acceleration(speed: float, high := false, reverse := false) -> float:
	var row := rows[slot]
	if reverse and row.size() == 19:
		return clampf((9.0-speed)*3,-15,12)
	var k := 19 if reverse else (11 if high else 3)
	var unit := HIGH_UNIT if high else LOW_UNIT
	var x := clampf(speed/(unit*scale()),0,row[k+6])
	if x > row[k+4]:
		k += 4
	elif x > row[k+2]:
		k += 2
	var pull := remap(x,row[k],row[k+2],row[k+1],row[k+3])
	var force := pull*1000.0/row[1]
	# Limit wheelspin at launch without normalising every engine to the bus.
	var launch := 30.0 if reverse else 12.0+78.0*smoothstep(4,10,speed)
	var result := minf(launch,force)
	if not acceleration_scales.is_empty():
		result *= acceleration_scales[slot]
	return result
