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
	if not file or file.get_length() != 880 or file.get_buffer(4).get_string_from_ascii() != "VQH1":
		return false
	surfaces = file.get_buffer(40).to_float32_array()
	for value in surfaces:
		if not is_finite(value) or value < 0.009 or value > 10:
			return false
	for i in 11:
		var row := file.get_buffer(76).to_float32_array()
		for value in row:
			if not is_finite(value) or absf(value) > 4000:
				return false
		if row[0] < 0.25 or row[0] > 3 or row[1] < 100 or row[2] <= 0 or row[2] > 1000:
			return false
		for k in [3,11]:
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

func curve(index: int, speed: float, high: bool) -> float:
	var row := reference_row() if index<0 else rows[index]
	var k := 11 if high else 3
	var x := clampf(speed,0,199)
	while k < (15 if high else 7) and x > row[k+2]:
		k += 2
	return remap(x,row[k],row[k+2],row[k+1],row[k+3])

func max_speed() -> float:
	var factor := 1.0 if speed_scales.is_empty() else speed_scales[slot]
	return factor*rows[slot][15]*(171.0/reference_row()[15])/3.6

func boost() -> float:
	return 19.0*rows[slot][2]/reference_row()[2]

func acceleration(speed: float) -> float:
	var top := max_speed()
	var fraction := clampf(speed/top,0,1)
	var low := fraction*rows[slot][7]
	var high := fraction*rows[slot][15]
	var shift := smoothstep(0.52,0.65,fraction)
	var pull := lerpf(curve(slot,low,false),curve(slot,high,true),shift)
	var reference := lerpf(curve(-1,fraction*reference_row()[7],false),curve(-1,fraction*reference_row()[15],true),shift)
	# Scale the measured two-stage bus acceleration by force per unit mass.
	var ratio := (pull+1)/(reference+1)*reference_row()[1]/rows[slot][1]
	var thrust := lerpf(9.5,47,smoothstep(4,8,speed))
	thrust *= 1.0-0.86*smoothstep(27,32,speed)+0.34*smoothstep(34,37,speed)
	if not acceleration_scales.is_empty():
		thrust *= acceleration_scales[slot]
	return thrust*clampf(sqrt(ratio),0.84,1.14)*(1-smoothstep(top-5,top,speed))
