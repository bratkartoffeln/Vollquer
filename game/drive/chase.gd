extends Camera3D
## Pitch stays fixed relative to the horizon. Aim along the route in the ground plane.
const Eight = preload("eight.gd")
const PITCH := deg_to_rad(54.0)
var heading := 0.0
var height := 24.0
var ground_y := 0.0
var north := false
var look_distance := 6.0

func _ready() -> void:
	fov = 48
	current = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func reset(yaw: float) -> void:
	height = 24
	ground_y = 0
	heading = yaw if not north else 0.0

func follow(dt: float, center: Vector3, velocity: Vector3, backward: bool, path: Eight,
		on_ground: bool, rear_view: bool) -> void:
	var planar := Vector3(velocity.x,0,velocity.z)
	var blend := clampf(planar.length()/45.0,0,1)
	height = lerpf(height,24+14*blend,1-exp(-3*dt))
	look_distance = 6+18*blend
	if on_ground:
		ground_y = lerpf(ground_y,center.y,1-exp(-4*dt))
	var target := heading
	if north:
		target = 0.0
	elif not backward and planar.length() > 0.9:
		var aim := planar.normalized()
		if path and center.distance_to(path.point(path.index)) < 9:
			var tangent := (path.ahead(look_distance)-path.point(path.index)).normalized()
			if aim.dot(tangent) > 0:
				aim = aim.lerp(tangent,0.55)
		target = atan2(-aim.x,-aim.z)
	var damped := lerp_angle(heading,target,1-exp(-6*dt))
	heading = rotate_toward(heading,damped,PI*0.5*dt)
	var yaw := heading + (PI if rear_view else 0.0)
	var direction := Vector3.FORWARD.rotated(Vector3.UP,yaw)
	# At 62% image height the vehicle is 0.24 half-frames below the optical axis.
	var distance := height / tan(PITCH + atan(0.24*tan(deg_to_rad(fov/2))))
	position = Vector3(center.x,ground_y+height,center.z) - direction*distance
	rotation = Vector3(-PITCH,yaw,0)
