extends RefCounted
## Physical units in the source are undocumented. Keep the original curve
## knots and relative coefficients separate from Vollquer's SI conversion.
const Turbo = preload("turbo.gd")
var surfaces := PackedFloat32Array()
var rows: Array[PackedFloat32Array] = []
var slot := 0
var bus_reference := PackedFloat32Array()
var speed_scales := PackedFloat32Array()
var acceleration_scales := PackedFloat32Array()

var rival_engine := PackedFloat32Array()
var class_speed := 1.0
var class_grip := 1.0

func set_rivals(values: PackedFloat32Array) -> bool:
	if values.size()!=25 or values[0]<1 or values[0]>1000:
		return false
	for value in values:
		if not is_finite(value):
			return false
	for k in [1,9]:
		if values[k]!=0 or values[k+2]<=0 or values[k+2]>=values[k+4] or values[k+4]>=199 or values[k+6]!=199:
			return false
		if values[k+1]<=0 or values[k+1]>250 or values[k+3]<=0 or values[k+3]>250 \
				or values[k+5]!=0 or values[k+7]< -100 or values[k+7]>=0:
			return false
	for k in range(17,25):
		if values[k]<0.5 or values[k]>2:
			return false
	rival_engine = values
	return true

func select_class(skill: int) -> void:
	class_speed = 1 if rival_engine.is_empty() else rival_engine[17+skill]
	class_grip = 1 if rival_engine.is_empty() else rival_engine[21+skill]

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
	return class_grip*surfaces[code]*rows[slot][0]/(surfaces[1]*reference_row()[0])

# Metres per second per table unit, calibrated at the two speed plateaus.
const LOW_UNIT := 0.38
const HIGH_UNIT := 0.37

func scale() -> float:
	return class_speed*(1.0 if speed_scales.is_empty() else speed_scales[slot])

func low_speed() -> float:
	return scale()*rows[slot][7]*LOW_UNIT

func max_speed() -> float:
	return scale()*rows[slot][15]*HIGH_UNIT

func boost() -> float:
	return 90.0*rows[slot][2]/rows[slot][1]

func turbo_pull(speed: float, turbo: Turbo, gas: bool) -> float:
	var row := rows[slot]
	return turbo.pull(speed,gas,row[2],row[1])

func refill_rate() -> float:
	return Turbo.RATE*rows[slot][27] if rows[slot].size() == 28 else 20.0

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
