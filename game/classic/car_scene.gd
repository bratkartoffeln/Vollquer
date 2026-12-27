extends Node3D
## Edit the five mesh children in local space. The origin is at axle height.
@export var display_name := ""
@export_range(100,4000) var mass_kg := 1000
@export_range(0.25,3,0.01) var grip := 1.0
@export_range(1,1000) var turbo := 100
@export_range(0.25,2.5,0.01) var acceleration_scale := 1.0
@export_range(0.25,2.5,0.01) var speed_scale := 1.0
@export_range(1,200,1) var steering_knee_kmh := 40.0
@export_range(1,500,1) var steering_span_kmh := 90.0
@export_range(2,100,1) var steering_delay := 10
@export var idle: AudioStreamWAV
@export var revs: AudioStreamWAV
@export var engine_curve := PackedByteArray()
@export_range(0.01,5,0.01) var turbo_charge := 0.4
## Use this vehicle's forward curves for power and automatic shifts in every race.
## Off keeps the original shared engine and model 0 shift comparison.
@export var use_vehicle_gears := false
## Number of 36 Hz requests to wait before shifting. Zero shifts on the first request.
@export_range(0,180,1) var shift_delay_ticks := 30
@export var reverse_gear := PackedVector2Array()
@export var low_gear := PackedVector2Array()
@export var high_gear := PackedVector2Array()

func _ready() -> void:
	# F6 on a standalone asset opens that scene in the driving environment.
	if get_tree().current_scene==self and ResourceLoader.exists("res://classic/rules.tres"):
		get_tree().set_meta("preview_scene",scene_file_path)
		get_tree().change_scene_to_file.call_deferred("res://classic/main.tscn")

func driving_row() -> PackedFloat32Array:
	var row := PackedFloat32Array([grip,mass_kg,turbo])
	var gears := [low_gear,high_gear]
	if not reverse_gear.is_empty():
		gears.append(reverse_gear)
	for curve: PackedVector2Array in gears:
		if curve.size()!=4 or curve[0].x != 0:
			return PackedFloat32Array()
		for i in curve.size():
			if not curve[i].is_finite() or (i>0 and curve[i].x<=curve[i-1].x):
				return PackedFloat32Array()
			row.append(curve[i].x)
			row.append(curve[i].y)
	if not reverse_gear.is_empty():
		row.append(turbo_charge)
	return row
