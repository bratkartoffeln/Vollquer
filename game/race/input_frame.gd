extends RefCounted
## A single driver's commands for one physics tick, independent of the source.
const Car = preload("../drive/kiesel.gd")
var tick: int
var slot: int
var sequence: int
var gas := 0.0
var brake := 0.0
var steer := 0.0
var handbrake := false
var boost := false
var item := false
var reset := false

func _init(at_tick: int, seat: int) -> void:
	tick = at_tick
	sequence = at_tick
	slot = seat

func valid(at_tick: int, seat: int) -> bool:
	return slot == seat and tick == at_tick and sequence == tick and gas >= 0 and gas <= 1 \
		and brake >= 0 and brake <= 1 and absf(steer) <= 1 and not (item and reset)

func apply(car: Car, dt: float) -> void:
	var input := car.systems.steering_for(steer) if car.systems else steer
	car.drive_input(dt,gas,brake,input,handbrake)
	for i in car.rims.size():
		var w := car.wheels[i]
		var rim := car.rims[i]
		rim.position.y = -w.spring_current_length if w is Car.Easy else -w.spring_curr_length
		# The classic renderer steers the front meshes without axle rotation.
		if not car.handling:
			rim.rotate_x(-w.spin*dt)
