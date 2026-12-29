extends Resource
## Project-wide tuning. Individual vehicle parameters live in cars/*.tscn.
@export var game_title := "Vollquer Klassik"
@export_range(1,9) var default_laps := 3
const START_SECONDS := 200.0/36
@export_range(0.5,8,0.001) var countdown_seconds := START_SECONDS
@export var places := PackedInt32Array([10,7,5,3,2,1])
@export_range(0.4,1.8,0.01) var rival_speed := 1.0
@export var surface_grip := PackedFloat32Array()
@export_range(0,3) var selected_class := 0
@export_range(0,3) var unlocked_class := 0
@export var rival_steering := Vector2(40,90)
## Use the Windows pivot test for projected traffic and area hazards.
@export var original_obstacle_centres := true
## Preserve the Windows turn and the repeated gate heading near the finish.
@export var original_return_heading := true
@export var rival_grip := PackedFloat32Array()
@export var rival_pull := PackedInt32Array()
@export var rival_order := PackedByteArray()
@export var return_curve := PackedByteArray()
@export var rival_engine := PackedFloat32Array()
@export var drivers := PackedFloat32Array()
const TRACK_NAMES := ["Moosejaw Falls","Gold Rush","Snake Island","Lost Ruins","Yodel Peaks","Cape Thor","Tokyo Bullet","Bratwurst Blitz"]
@export var track_names := PackedStringArray(TRACK_NAMES)
@export var car_scenes: Array[PackedScene] = []
@export_storage var bus_reference: PackedFloat32Array
@export_storage var widths: PackedInt32Array
